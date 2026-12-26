import sqlite3
import tempfile
import unittest
from pathlib import Path

from scripts import campaign


class CampaignTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.dir = Path(tmp.name)
        self.now = campaign.DAY * 100

    def call(self, op, project="a", **kw):
        return campaign.run(self.dir, dict(op=op, project=project * 64, **kw), self.now)

    def test_find_the_exact_implementation_even_when_paused(self):
        q = self.start()
        self.event(q, "analyzed")
        self.call("pause", id=q["id"])
        self.start("triage")
        self.assertEqual(
            self.call("implementation", ticket="DEV-42"),
            {"id": q["id"], "stage": "plan"},
        )
        self.assertEqual(self.call("implementation", ticket="DEV-4"), {})
        self.assertEqual(self.call("implementation", project="b", ticket="DEV-42"), {})

    def start(self, role="implementation", ticket="DEV-42", **kw):
        return self.call(
            "create", role=role, ticket=ticket, head="123", branch="main", **kw
        )["current"]

    def event(self, q, kind, detail="ok", **kw):
        result = self.call(
            "event",
            id=q["id"],
            rev=q["rev"],
            kind=kind,
            detail=detail,
            hero="Aelith",
            **kw,
        )
        self.xp = result["xp"]
        return result["current"]

    def test_handoff_review_and_link(self):
        q = self.event(self.start("triage"), "analyzed", "criteria")
        self.assertFalse(self.event(q, "delegated", "Hakim"))
        self.assertFalse(self.call("current")["current"])
        self.assertRaises(ValueError, self.start, "triage")
        review = self.start("review", ref="https://example.org/pull/1")
        self.assertFalse(self.event(review, "reviewed"))
        self.assertEqual(self.call("profile")["returns"], 1)
        linked = self.start(project="b", link=q["id"])
        self.assertEqual(linked["chain"], q["id"])
        self.assertRaises(ValueError, self.call, "detail", project="b", id=q["id"])
        self.assertNotEqual(self.start(project="c")["chain"], q["id"])
        info = self.call("detail", id=q["id"])
        self.assertEqual(
            (info["owner"], info["summary"], len(info["linked"])),
            ("Hakim", "criteria", 2),
        )

    def test_a_ticket_with_qa_closes_early_without_xp(self):
        self.assertFalse(self.event(self.start(), "handed"))
        self.assertEqual(self.xp, 0)
        self.assertEqual(
            self.call("implementation", ticket="DEV-42")["stage"], "delivered"
        )
        review = self.start("review", ref="https://example.org/pull/1")
        self.assertRaises(ValueError, self.event, review, "handed")

    def test_implement_goes_to_the_implementation_it_already_has(self):
        first = self.event(self.start(), "analyzed", "criteria")
        triage = self.event(self.start("triage"), "analyzed")
        found = self.event(triage, "implement")
        self.assertEqual((found["id"], found["stage"]), (first["id"], "plan"))
        self.assertEqual(self.call("detail", id=triage["id"])["role"], "triage")

    def test_implement_says_when_that_implementation_is_done(self):
        self.event(self.start(), "handed")
        triage = self.event(self.start("triage"), "analyzed")
        with self.assertRaisesRegex(ValueError, "Already completed"):
            self.event(triage, "implement")

    def test_implement_still_needs_an_analysis(self):
        self.start()
        self.assertRaises(ValueError, self.event, self.start("triage"), "implement")

    def test_delivery_and_stale_window(self):
        first = self.start()
        q = self.event(first, "analyzed")
        self.assertRaises(ValueError, self.event, first, "analyzed")
        self.assertRaises(ValueError, self.event, q, "published")
        q = self.event(q, "analyzed", head="456")
        self.assertEqual(self.xp, 0)
        self.assertEqual(q["head"], "456")
        for step in (
            "implement",
            "implemented",
            "block",
            "resume",
            "tested",
            "failed",
            "tested",
        ):
            q = self.event(q, step)
        self.assertEqual(self.xp, 0)
        q = self.event(q, "committed")
        other = self.start(ticket="DEV-43")
        self.assertEqual(self.event(q, "published"), other)
        self.assertEqual(sum(r["xp"] for r in self.call("profile")["rewards"]), 52)
        self.call("pause", id=other["id"])
        self.assertFalse(self.call("current")["current"])

    def test_retention(self):
        for i in range(1, 4):
            q = self.event(
                self.start("support", ticket=f"DEV-{i}"), "note", "transient"
            )
            if i == 2:
                q = self.event(q, "pin")
            if i != 3:
                self.event(q, "resolved", "decision")
        self.call("task", name="unit", status="ok", ms=75)
        self.now += 31 * campaign.DAY
        self.assertEqual(self.call("stats")["eligible"], 2)
        result = self.call("idle")
        self.assertEqual(result["removed"], 2)
        self.assertEqual(self.call("idle"), {})
        with sqlite3.connect(self.dir / result["backup"]) as db:
            self.assertEqual(db.execute("SELECT count(*) FROM tasks").fetchone()[0], 1)
        self.assertEqual(self.call("tasks"), [])
        for i in range(1, 4):
            kinds = [r["kind"] for r in self.call("detail", id=i)["history"]]
            self.assertEqual("note" in kinds, i != 1)
            self.assertEqual("resolved" in kinds, i != 3)
        for _ in range(4):
            self.call("backup")
        self.assertEqual(len(list(self.dir.glob("snapshot-*.db"))), 3)

    def test_global_landing(self):
        q = self.start()
        for kind in (
            "analyzed",
            "implement",
            "implemented",
            "failed",
            "failed",
            "tested",
            "committed",
            "published",
        ):
            q = self.event(q, kind, "private evidence")
        self.start("support", ticket="DEV-99", project="b")
        self.start("support", ticket="DEV-98", project="c")
        snapshot = self.call("overview", projects=["a" * 64, "b" * 64])
        self.assertEqual([r["ticket"] for r in snapshot["active"]], ["DEV-99"])
        self.assertNotIn("private evidence", str(snapshot))
        self.assertEqual(snapshot["memory"]["hero"], "Aelith")
        self.assertEqual(snapshot["memory"]["failures"], 2)
        self.assertFalse(self.call("overview", projects=["c" * 64])["memory"])
        self.now += 8 * campaign.DAY
        self.assertFalse(self.call("overview", projects=["a" * 64])["memory"])
        self.assertRaises(ValueError, self.call, "overview", projects=["a" * 64] * 13)

    def remember(self, value, rev=0, space="draft", key="k", **kw):
        return self.call(
            "remember", space=space, key=key, value=value, rev=rev, **kw
        )

    def recalled(self):
        return {row["key"]: row["value"] for row in self.call("recall")["rows"]}

    def test_memory_expires_since_its_last_change(self):
        rev = self.remember("a", days=30)["rev"]
        self.remember("kept", key="quest")
        self.now += 20 * campaign.DAY
        self.assertTrue(self.remember("b", rev=rev, days=30)["kept"])
        self.now += 20 * campaign.DAY
        self.assertEqual(self.recalled(), {"k": "b", "quest": "kept"})
        self.now += 11 * campaign.DAY
        self.assertEqual(self.recalled(), {"quest": "kept"})
        self.call("idle")
        with sqlite3.connect(self.dir / "campaign.db") as db:
            self.assertEqual(db.execute("SELECT count(*) FROM memory").fetchone()[0], 1)

    def test_memory_refuses_a_stale_writer(self):
        first = self.remember("a")
        second = self.remember("b", rev=first["rev"])
        lost = self.remember("c", rev=first["rev"])
        self.assertEqual(
            lost, dict(kept=False, value="b", rev=second["rev"])
        )
        self.assertTrue(self.remember(None, rev=second["rev"])["kept"])
        # Written again after a removal, an old revision still does not match.
        self.remember("d")
        self.assertFalse(self.remember("e", rev=first["rev"])["kept"])
        self.assertRaises(ValueError, self.remember, "x" * (campaign.MEMORY_LIMIT + 1), key="big")

    def test_snapshots_leave_out_what_expires(self):
        self.remember("secret draft", days=30)
        self.remember("kept", key="quest")
        name = self.call("backup")["backup"]
        with sqlite3.connect(self.dir / name) as db:
            self.assertEqual(
                [row[0] for row in db.execute("SELECT key FROM memory")], ["quest"]
            )
        self.assertNotIn(b"secret draft", (self.dir / name).read_bytes())
        self.assertEqual(list(self.dir.glob("*.partial*")), [])

    def test_memory_joins_an_older_database(self):
        db = campaign.connect(self.dir)
        with db:
            db.execute("DROP TABLE memory")
        db.close()
        q = self.start()
        self.call(
            "adopt",
            items=[dict(space="quest", key="HAL-1", value="1", days=None)] * 2,
        )
        self.assertEqual(self.recalled(), {"HAL-1": "1"})
        self.assertEqual(self.call("current")["current"], q)
        with sqlite3.connect(self.dir / "campaign.db") as db:
            self.assertEqual(db.execute("PRAGMA user_version").fetchone()[0], 1)

    def test_large_history(self):
        q = self.start()
        db = campaign.connect(self.dir)
        with db:
            db.executemany(
                """INSERT INTO quests(project,ticket,role,stage,ref,head,branch,updated,closed)
              VALUES(?,?,'support','resolved','','','',?,?)""",
                (("a" * 64, f"OLD-{i}", i, i) for i in range(1, 25001)),
            )
        db.close()
        self.assertEqual(self.call("current")["current"], q)
        self.assertEqual(len(self.call("list")), 60)
        self.assertEqual(len(self.call("list", query="OLD-25000")), 1)
        self.assertEqual(self.call("stats")["closed"], 25000)
