"""Check the public entry points without installing plugins or touching user state."""

import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
UPSTREAM = "thecristopher/yggdrasil"


class DistributionTests(unittest.TestCase):
    def test_trial_links_and_clone_match(self):
        trial = (ROOT / "scripts/try.sh").read_text()
        self.assertIn(f'url="https://github.com/{UPSTREAM}.git"', trial)
        for path in ("README.md", "docs/index.html", "docs/guide.md"):
            page = (ROOT / path).read_text()
            self.assertIn(f"raw.githubusercontent.com/{UPSTREAM}/main/scripts/try.sh", page)
            for asset in re.findall(r'images/demo/[\w.-]+', page):
                self.assertTrue((ROOT / asset).is_file(), asset)

    def test_tour_links_to_local_media_and_guide_sections(self):
        readme = (ROOT / "README.md").read_text()
        guide = (ROOT / "docs/guide.md").read_text()
        anchors = {re.sub(r"[^\w -]", "", heading.lower()).replace(" ", "-")
                   for heading in re.findall(r"^#+ (.+)$", guide, re.MULTILINE)}
        for target in re.findall(r"docs/guide.md#([\w-]+)", readme):
            self.assertIn(target, anchors)
        trailer = "images/demo/yggdrasil.mp4"
        self.assertIn(f"]({trailer}?raw=true)", readme)
        self.assertIn(trailer, (ROOT / "docs/index.html").read_text())
        with (ROOT / trailer).open("rb") as video:
            self.assertEqual(video.read(8)[4:], b"ftyp")

    def test_reload_follows_the_checkout(self):
        hooks = json.loads((ROOT / ".claude/settings.json").read_text())["hooks"]
        command = hooks["PostToolUse"][0]["hooks"][0]["command"]
        with tempfile.TemporaryDirectory() as folder:
            project = Path(folder) / "Claire workspace"
            project.symlink_to(ROOT, target_is_directory=True)
            subprocess.run(["bash", "-c", command], cwd=folder, input=b"{}",
                           env=dict(os.environ, CLAUDE_PROJECT_DIR=str(project)), check=True)

    def test_trial_keeps_the_default_profile(self):
        with tempfile.TemporaryDirectory() as folder:
            env = dict(os.environ, HOME=folder, NVIM_LOG_FILE=str(Path(folder) / "nvim.log"))
            for name in ("CONFIG", "DATA", "CACHE", "STATE"):
                env[f"XDG_{name}_HOME"] = folder
            existing = Path(folder) / "nvim"
            existing.mkdir()
            trial = ROOT / "scripts/try.sh"
            subprocess.run([trial, "--headless", "-u", "NONE", "-i", "NONE",
                            "+if $NVIM_APPNAME != 'yggdrasil-try' | cquit | endif", "+qa!"],
                           cwd=folder, env=env, check=True, timeout=15)
            profile = Path(folder) / "yggdrasil-try"
            self.assertEqual(profile.resolve(), ROOT)
            subprocess.run([trial, "--clean"], env=env, check=True)
            self.assertFalse(profile.is_symlink())
            self.assertTrue(existing.is_dir())
