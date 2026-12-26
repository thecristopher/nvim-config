"""Short-lived, local Campaign worker. One JSON request on stdin, one reply on stdout."""

import json
import os
from pathlib import Path
import re
import sqlite3
import sys
import time

DAY = 86400
SCHEMA = """
CREATE TABLE IF NOT EXISTS quests(
 id INTEGER PRIMARY KEY, chain INTEGER REFERENCES quests, project TEXT NOT NULL, ticket TEXT NOT NULL, ref TEXT NOT NULL,
 role TEXT NOT NULL, stage TEXT NOT NULL, branch TEXT NOT NULL, head TEXT NOT NULL, previous TEXT,
 summary TEXT NOT NULL DEFAULT '', owner TEXT NOT NULL DEFAULT '', pinned INTEGER DEFAULT 0,
 created INTEGER, updated INTEGER, closed INTEGER, rev INTEGER NOT NULL DEFAULT 1,
 UNIQUE(project,ticket,role,ref));
CREATE INDEX IF NOT EXISTS by_chain ON quests(chain,updated DESC);
CREATE INDEX IF NOT EXISTS by_ticket ON quests(project,ticket,updated DESC);
CREATE INDEX IF NOT EXISTS attention ON quests(project,closed,updated DESC);
CREATE INDEX IF NOT EXISTS listing ON quests(project,(closed IS NULL) DESC,updated DESC,id DESC);
CREATE INDEX IF NOT EXISTS expiry ON quests(pinned,closed);
CREATE TABLE IF NOT EXISTS active(project TEXT PRIMARY KEY, quest INTEGER REFERENCES quests);
CREATE TABLE IF NOT EXISTS events(id INTEGER PRIMARY KEY, quest INTEGER REFERENCES quests,
 at INTEGER, kind TEXT, detail TEXT);
CREATE INDEX IF NOT EXISTS timeline ON events(quest,id DESC);
CREATE INDEX IF NOT EXISTS age ON events(at);
CREATE TABLE IF NOT EXISTS rewards(quest INTEGER REFERENCES quests, kind TEXT, at INTEGER,
 xp INTEGER, hero TEXT, PRIMARY KEY(quest,kind));
CREATE TABLE IF NOT EXISTS tasks(id INTEGER PRIMARY KEY, project TEXT, name TEXT,
 at INTEGER, status TEXT, ms INTEGER);
CREATE INDEX IF NOT EXISTS task_project ON tasks(project,id DESC);
CREATE TABLE IF NOT EXISTS maintenance(key TEXT PRIMARY KEY, stamp INTEGER);
PRAGMA user_version=1;
"""
# Additive on purpose, so a version of the editor without it still opens the same database.
MEMORY = """
CREATE TABLE IF NOT EXISTS memory(space TEXT NOT NULL, key TEXT NOT NULL, value TEXT NOT NULL,
 rev INTEGER NOT NULL, expires INTEGER, PRIMARY KEY(space,key)) WITHOUT ROWID;
CREATE INDEX IF NOT EXISTS memory_expiry ON memory(expires);
"""
MEMORY_LIMIT = 512 * 1024
ROLES = {"implementation", "investigation", "triage", "review", "support"}
TRANSITIONS = {
    "analyzed": ({"analyze", "plan", "implement"}, "plan", 10),
    "implement": ({"plan", "verify", "commit", "publish"}, "implement", 0),
    "implemented": ({"implement"}, "verify", 10),
    "tested": ({"verify", "commit"}, "commit", 12),
    "failed": ({"verify", "commit"}, "verify", 0),
    "committed": ({"commit", "verify", "implement", "publish"}, "publish", 5),
    "published": ({"publish"}, "delivered", 15),
    # QA has the ticket, however far the local steps got. It pays nothing, nobody recorded the work here
    "handed": (
        {"analyze", "plan", "implement", "verify", "commit", "publish", "blocked"},
        "delivered",
        0,
    ),
    "delegated": ({"plan"}, "delegated", 8),
    "reviewed": ({"review"}, "reviewed", 15),
    "resolved": ({"plan", "support"}, "resolved", 5),
}
DONE = {"delivered", "delegated", "reviewed", "resolved"}
FINISHED = "Already completed. Open history or create a linked follow-up with another reference."


def clean(text, limit=200):
    return " ".join(str(text or "").split())[:limit]


def connect(folder):
    folder.mkdir(mode=0o700, parents=True, exist_ok=True)
    db = sqlite3.connect(folder / "campaign.db", timeout=10)
    db.row_factory = sqlite3.Row
    db.execute("PRAGMA foreign_keys=ON")
    version = db.execute("PRAGMA user_version").fetchone()[0]
    if version > 1:
        raise ValueError("Newer database format. Update Campaign before writing.")
    if not version:
        db.execute("PRAGMA auto_vacuum=INCREMENTAL")
        db.execute("PRAGMA journal_mode=WAL")
        db.executescript("BEGIN IMMEDIATE;" + SCHEMA + "COMMIT;")
    # What expires holds drafts, so its bytes are cleared and not only unlinked.
    db.execute("PRAGMA secure_delete=ON")
    if not db.execute(
        "SELECT 1 FROM sqlite_master WHERE name='memory_expiry'"
    ).fetchone():
        db.executescript("BEGIN IMMEDIATE;" + MEMORY + "COMMIT;")
    return db


def backup(folder):
    # A separate reader takes a coherent snapshot while the writer reserves maintenance.
    target = folder / ("snapshot-" + str(time.time_ns()) + ".db")
    tmp = target.with_suffix(".partial")
    src = sqlite3.connect(folder / "campaign.db")
    dst = sqlite3.connect(tmp)
    try:
        src.backup(dst, pages=512)
        # A snapshot outlives any time to live, so it never takes what has one.
        dst.execute("DELETE FROM memory WHERE expires IS NOT NULL")
        dst.commit()
        dst.execute("VACUUM")
        if dst.execute("PRAGMA integrity_check").fetchone()[0] != "ok":
            raise ValueError("Backup failed integrity check")
    finally:
        src.close()
        dst.close()
    tmp.replace(target)
    for old in sorted(folder.glob("snapshot-*.db"), reverse=True)[3:]:
        if re.fullmatch(r"snapshot-[0-9]+\.db", old.name):
            old.unlink()
    return target.name


def forget_expired(db, now):
    db.execute("DELETE FROM memory WHERE expires<=?", (now,))


def write_memory(db, item, now):
    if len(item["value"]) > MEMORY_LIMIT:
        raise ValueError("Too large to remember")
    # One counter for all, so a thing removed and written again never repeats a revision.
    db.execute("INSERT OR IGNORE INTO maintenance VALUES('memory',0)")
    db.execute("UPDATE maintenance SET stamp=stamp+1 WHERE key='memory'")
    rev = db.execute("SELECT stamp FROM maintenance WHERE key='memory'").fetchone()[0]
    days = item.get("days")
    db.execute(
        "INSERT OR REPLACE INTO memory VALUES(?,?,?,?,?)",
        (item["space"], item["key"], item["value"], rev, days and now + days * DAY),
    )
    return rev


def use_memory(db, args, now):
    op = args["op"]
    if op == "recall":
        rows = db.execute(
            "SELECT space,key,value,rev FROM memory WHERE expires IS NULL OR expires>?",
            (now,),
        )
        return dict(rows=[dict(row) for row in rows])
    forget_expired(db, now)
    find = "SELECT value,rev FROM memory WHERE space=? AND key=?"
    if op == "adopt":
        for item in args["items"]:
            if not db.execute(find, (item["space"], item["key"])).fetchone():
                write_memory(db, item, now)
        return {}
    place = (args["space"], args["key"])
    row = db.execute(find, place).fetchone()
    if (row["rev"] if row else 0) != args["rev"]:
        return dict(row or dict(value=None, rev=0), kept=False)
    if args.get("value") is None:
        db.execute("DELETE FROM memory WHERE space=? AND key=?", place)
        return dict(kept=True, rev=0)
    return dict(kept=True, rev=write_memory(db, args, now))


def storage(db, folder, args, now):
    op = args["op"]
    stamps = dict(db.execute("SELECT key,stamp FROM maintenance"))
    if op == "idle" and now - stamps.get("daily", 0) < DAY:
        return {}

    def mark(key):
        db.execute("INSERT OR REPLACE INTO maintenance VALUES(?,?)", (key, now))

    def days(name, default):
        return max(1, int(args.get(name, default))) * DAY

    # All permanent facts live in quests and rewards. Only transient rows can expire.
    events = """SELECT e.id FROM events e JOIN quests q ON q.id=e.quest
        WHERE q.pinned=0 AND q.closed IS NOT NULL AND q.closed<?
        AND e.at<? AND e.kind IN ('note','reported','tested','failed','snapshot')"""
    cutoff = (now - days("event_days", 30), now - days("event_days", 30))
    tasks = "SELECT id FROM tasks WHERE at<?"
    task_cut = (now - days("task_days", 30),)
    result = {}
    due = now - stamps.get("monthly", 0) >= 30 * DAY
    if op in ("clean", "idle", "backup"):
        if op in ("backup", "clean") or due or not stamps.get("backup"):
            result["backup"] = backup(folder)
            mark("backup")
        if op != "backup":
            if due:
                if db.execute("PRAGMA quick_check").fetchone()[0] != "ok":
                    raise ValueError("Database check failed, cleanup stopped")
                db.execute("PRAGMA optimize")
                mark("monthly")
            forget_expired(db, now)
            result["removed"] = 0
            for table, query, params in (
                ("events", events, cutoff),
                ("tasks", tasks, task_cut),
            ):
                result["removed"] += db.execute(
                    f"DELETE FROM {table} WHERE id IN ({query} LIMIT 500)", params
                ).rowcount
            if now - stamps.get("weekly", 0) >= 7 * DAY:
                db.execute("PRAGMA incremental_vacuum(256)")
                mark("weekly")
            mark("daily")
    if op == "idle":
        return result
    audio = Path(args["audio_root"]) if args.get("audio_root") else None
    size = 0
    if audio and audio.is_dir() and not audio.is_symlink():
        for directory in audio.iterdir():
            if directory.is_symlink() or not directory.is_dir():
                continue
            for file in directory.glob("*.mp3"):
                try:
                    if file.is_file() and not file.is_symlink():
                        size += file.stat().st_size
                except FileNotFoundError:
                    pass
    result.update(
        audio=size,
        active=db.execute(
            "SELECT count(*) FROM quests WHERE closed IS NULL"
        ).fetchone()[0],
        closed=db.execute(
            "SELECT count(*) FROM quests WHERE closed IS NOT NULL"
        ).fetchone()[0],
        eligible=sum(
            db.execute("SELECT count(*) FROM (" + sql + ")", params).fetchone()[0]
            for sql, params in ((events, cutoff), (tasks, task_cut))
        ),
        snapshots=sum(p.stat().st_size for p in folder.glob("snapshot-*.db")),
        size=sum(p.stat().st_size for p in folder.glob("campaign.db*") if p.is_file()),
        reusable=db.execute("PRAGMA freelist_count").fetchone()[0]
        * db.execute("PRAGMA page_size").fetchone()[0],
        last=dict(db.execute("SELECT key,stamp FROM maintenance")).get("daily", 0),
    )
    return result


def implementation_beside(db, row):
    """The implementation a ticket already has when another of its quests is about to become one."""
    ready, _, _ = TRANSITIONS["implement"]
    if row["role"] == "implementation" or row["stage"] not in ready:
        return None
    other = db.execute(
        "SELECT * FROM quests WHERE project=? AND ticket=? AND ref=? "
        "AND role='implementation'",
        (row["project"], row["ticket"], row["ref"]),
    ).fetchone()
    if other and other["closed"] is not None:
        raise ValueError(FINISHED)
    return other


def execute(db, folder, args, now):
    op = args["op"]
    if op in ("idle", "stats", "clean", "backup"):
        return storage(db, folder, args, now)
    if op in ("recall", "remember", "adopt"):
        return use_memory(db, args, now)
    if op == "overview":
        # Resolve only roots the editor already knows. Paths never cross this boundary.
        projects = args["projects"]
        if len(projects) > 12 or any(
            not re.fullmatch("[0-9a-f]{64}", key) for key in projects
        ):
            raise ValueError("Invalid project list")
        if not projects:
            return dict(active=[], memory=False)
        slots = ",".join("?" for _ in projects)
        active = db.execute(
            f"""SELECT q.project,q.ticket,q.stage,q.branch,q.role,q.id FROM active a
          JOIN quests q ON q.id=a.quest WHERE a.project IN ({slots}) AND q.closed IS NULL
          ORDER BY q.updated DESC,q.id DESC""",
            projects,
        )
        # Look back only within the retention window. A recovery requires a later successful run.
        last = db.execute(
            f"""SELECT q.id,q.ticket,q.stage,r.hero,q.project FROM quests q
            JOIN rewards r ON r.quest=q.id AND r.kind='published'
            WHERE q.project IN ({slots}) AND q.closed>=? AND q.stage='delivered'
            ORDER BY q.closed DESC,q.id DESC LIMIT 1""",
            [*projects, now - 7 * DAY],
        ).fetchone()
        memory = False
        if last:
            failures = db.execute(
                """SELECT count(*) FROM events WHERE quest=? AND kind='failed'
                AND id<(SELECT max(id) FROM events WHERE quest=? AND kind='tested')""",
                (last["id"], last["id"]),
            ).fetchone()[0]
            memory = dict(last, failures=failures)
        return dict(active=[dict(q) for q in active], memory=memory)
    project = args["project"]
    if not re.fullmatch("[0-9a-f]{64}", project):
        raise ValueError("Invalid project")

    def rows(sql, params):
        return [dict(r) for r in db.execute(sql, params)]

    if op == "profile":
        return dict(
            rewards=rows(
                "SELECT kind,count(*) AS n,sum(xp) AS xp FROM rewards GROUP BY kind ORDER BY kind",
                (),
            ),
            companions=rows(
                "SELECT hero,sum(xp) AS xp FROM rewards GROUP BY hero ORDER BY xp DESC",
                (),
            ),
            roles=rows(
                "SELECT role,count(*) AS n FROM quests WHERE closed IS NOT NULL GROUP BY role ORDER BY role",
                (),
            ),
            returns=db.execute(
                """SELECT count(DISTINCT a.chain) FROM quests a
                 WHERE a.stage='delegated' AND EXISTS (SELECT 1 FROM quests b
                 WHERE b.chain=a.chain AND b.stage='reviewed' AND b.id>a.id)"""
            ).fetchone()[0],
            first=db.execute("SELECT coalesce(min(at),0) FROM rewards").fetchone()[0],
        )
    if op == "task":
        db.execute(
            "INSERT INTO tasks(project,name,at,status,ms) VALUES(?,?,?,?,?)",
            (
                project,
                clean(args["name"], 80),
                now,
                clean(args["status"], 60),
                args["ms"],
            ),
        )
        db.execute(
            "DELETE FROM tasks WHERE id <= (SELECT id FROM tasks ORDER BY id DESC LIMIT 1 OFFSET 200)"
        )
        return {}
    if op == "tasks":
        return rows("SELECT * FROM tasks WHERE project=? ORDER BY id DESC", (project,))
    if op == "implementation":
        item = db.execute(
            "SELECT id,stage FROM quests WHERE project=? AND ticket=? "
            "AND role='implementation' AND ref=''",
            (project, args["ticket"]),
        ).fetchone()
        return dict(item) if item else {}
    if op == "list":
        query = clean(args.get("query"), 64)
        sql = "SELECT id,ticket,role,stage,ref FROM quests WHERE project=?"
        params = [project]
        if query:
            sql += " AND (instr(ticket,upper(?)) OR instr(lower(summary),lower(?)))"
            params.extend([query, query])
        return rows(
            sql + " ORDER BY closed IS NULL DESC,updated DESC,id DESC LIMIT 60", params
        )
    if op == "create":
        ticket, role, ref = args["ticket"], args["role"], clean(args.get("ref"), 120)
        if (
            not re.fullmatch(r"[A-Z][A-Z0-9_]{0,29}-[1-9][0-9]{0,14}", ticket)
            or role not in ROLES
        ):
            raise ValueError("Use a ticket key like DEV-1842 and a valid role")
        stage = role if role in {"review", "support"} else "analyze"
        if role == "review" and not ref:
            raise ValueError("Enter a PR number or URL")
        parent = db.execute(
            "SELECT chain FROM quests WHERE project=? AND ticket=? LIMIT 1",
            (project, ticket),
        ).fetchone()
        chain = parent["chain"] if parent else None
        if args.get("link"):
            source = db.execute(
                "SELECT chain FROM quests WHERE id=? AND ticket=?",
                (args["link"], ticket),
            ).fetchone()
            if not source or (chain and chain != source["chain"]):
                raise ValueError(
                    "The target ticket already belongs to another campaign"
                )
            chain = source["chain"]
        db.execute(
            """INSERT INTO quests(chain,project,ticket,ref,role,stage,branch,head,summary,created,updated)
            VALUES(?,?,?,?,?,?,?,?,?,?,?) ON CONFLICT(project,ticket,role,ref) DO NOTHING""",
            (
                chain,
                project,
                ticket,
                ref,
                role,
                stage,
                args["branch"],
                args["head"],
                clean(args.get("summary"), 2048),
                now,
                now,
            ),
        )
        row = db.execute(
            "SELECT * FROM quests WHERE project=? AND ticket=? AND role=? AND ref=?",
            (project, ticket, role, ref),
        ).fetchone()
        if row["closed"] is not None:
            raise ValueError(FINISHED)
        args["id"] = row["id"]
        if not row["chain"]:
            db.execute("UPDATE quests SET chain=id WHERE id=?", (row["id"],))
    if op in ("create", "select"):
        row = db.execute(
            "SELECT * FROM quests WHERE project=? AND id=? AND closed IS NULL",
            (project, args["id"]),
        ).fetchone()
        if not row:
            raise ValueError("This quest is no longer active")
        db.execute("INSERT OR REPLACE INTO active VALUES(?,?)", (project, args["id"]))
    if op == "pause":
        db.execute(
            "DELETE FROM active WHERE project=? AND quest=?", (project, args["id"])
        )
    if op == "detail":
        item = db.execute(
            "SELECT * FROM quests WHERE project=? AND id=?", (project, args["id"])
        ).fetchone()
        if not item:
            raise ValueError("Unknown quest")
        return dict(
            item,
            history=rows(
                "SELECT * FROM events WHERE quest=? ORDER BY id DESC LIMIT 30",
                (item["id"],),
            ),
            linked=rows(
                "SELECT project,role,stage,ref,summary FROM quests WHERE chain=? AND id<>? ORDER BY updated DESC LIMIT 8",
                (item["chain"], item["id"]),
            ),
        )
    xp = 0
    if op == "event":
        row = db.execute(
            "SELECT * FROM quests WHERE project=? AND id=?", (project, args["id"])
        ).fetchone()
        if not row or row["rev"] != args["rev"]:
            raise ValueError(
                "Quest changed in another window. Refresh before continuing."
            )
        kind = args["kind"]
        if kind != "pin" and row["closed"] is not None:
            raise ValueError("Quest already completed")
        other = implementation_beside(db, row) if kind == "implement" else None
        if other:
            db.execute(
                "INSERT OR REPLACE INTO active VALUES(?,?)", (project, other["id"])
            )
    if op == "event" and not other:
        data = dict(row)
        detail = clean(args.get("detail"), 2048)
        if kind == "pin":
            data["pinned"] = 1 - row["pinned"]
        elif kind == "summary":
            data["summary"] = detail
        elif kind == "block" and row["stage"] != "blocked":
            data.update(previous=row["stage"], stage="blocked")
        elif kind == "resume" and row["stage"] == "blocked":
            data.update(stage=row["previous"], previous=None)
        elif kind == "bind":
            data["branch"] = args["branch"]
            if data["stage"] == "blocked" and data["previous"] in ("publish", "commit"):
                data["previous"] = "verify"
            if data["stage"] in ("publish", "commit"):
                data["stage"] = "verify"
        elif kind in TRANSITIONS:
            if (
                kind
                in (
                    "committed",
                    "published",
                    "handed",
                    "tested",
                    "failed",
                    "implemented",
                    "implement",
                )
                and row["role"] != "implementation"
                and kind != "implement"
            ):
                raise ValueError("Only an implementation can be shipped")
            allowed, stage, points = TRANSITIONS[kind]
            if row["stage"] not in allowed:
                raise ValueError("Unexpected step for this quest")
            if kind == "analyzed":
                data["summary"] = detail
            if kind == "implemented":
                data["summary"] = clean(data["summary"] + " / " + detail, 2048)
            if kind == "delegated":
                if not detail:
                    raise ValueError("Enter the confirmed owner")
                data["owner"] = detail
            if kind == "implement":
                data["role"] = "implementation"
            data.update(stage=stage, head=args.get("head", row["head"]))
            if stage in DONE:
                data["closed"] = now
                db.execute("DELETE FROM active WHERE quest=?", (row["id"],))
            if (
                points
                and db.execute(
                    "INSERT OR IGNORE INTO rewards VALUES(?,?,?,?,?)",
                    (row["id"], kind, now, points, args.get("hero", "")),
                ).rowcount
            ):
                xp = points
        elif kind not in ("note", "reported", "snapshot"):
            raise ValueError("Unknown action")
        data.update(updated=now)
        db.execute(
            """UPDATE quests SET previous=:previous,stage=:stage,role=:role,head=:head,branch=:branch,
          owner=:owner,summary=:summary,pinned=:pinned,closed=:closed,updated=:updated,rev=rev+1 WHERE id=:id""",
            data,
        )
        db.execute(
            "INSERT INTO events(quest,at,kind,detail) VALUES(?,?,?,?)",
            (row["id"], now, kind, detail),
        )
    if op not in ("create", "current", "select", "pause", "event"):
        raise ValueError("Unknown operation")
    current = db.execute(
        "SELECT q.* FROM active a JOIN quests q ON q.id=a.quest WHERE a.project=?",
        (project,),
    ).fetchone()
    return dict(
        current=dict(current) if current else False,
        xp=xp,
        pending=rows(
            "SELECT id,ticket,role,stage,branch,ref FROM quests WHERE project=? AND closed IS NULL ORDER BY updated DESC LIMIT 3",
            (project,),
        ),
    )


def run(folder, args, now=None):
    db = connect(folder)
    try:
        with db:
            if args["op"] not in (
                "overview",
                "recall",
                "list",
                "detail",
                "stats",
                "tasks",
                "current",
                "profile",
            ):
                db.execute("BEGIN IMMEDIATE")
            return execute(db, folder, args, int(time.time()) if now is None else now)
    finally:
        db.close()


if __name__ == "__main__":
    os.umask(0o077)
    try:
        print(json.dumps(run(Path(sys.argv[1]), json.load(sys.stdin))))
    except (ValueError, KeyError, OSError, sqlite3.Error) as exc:
        print(json.dumps({"error": str(exc)}))
        sys.exit(1)
