"""Run from any directory. Python 3.9+ and Godot 4.7.2, no Python packages."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import re

ROOT = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", "godot")
def run(*args):
    print("+", *args, flush=True)
    result = subprocess.run(args, cwd=ROOT, text=True, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, timeout=240)
    text = re.sub(r"\x1b\[[0-9;]*m", "", result.stdout)
    errors = [line for line in text.splitlines() if any(marker in line for marker in
              ("ERROR:", "SCRIPT ERROR", "Assertion failed", "FAIL ", "Leaked instance"))]
    if result.returncode or errors:
        print(text[-3500:], *errors[:3], sep="\n")
        raise SystemExit(result.returncode or 1)
    print("\n".join(line for line in text.splitlines() if line and
          not line.startswith(("Godot Engine", "[", "   ")))[:1400], flush=True)

def gd(script, *args, fps=0):
    options = ["--fixed-fps", str(fps)] if fps else []
    run(GODOT, "--headless", *options, "--script", "res://"+script+".gd", *args)

with tempfile.TemporaryDirectory(prefix="nexus-test-") as folder:
    if "--import" in sys.argv:
        run(GODOT, "--headless", "--import")
    rail = str(Path(folder)/"rail.json")
    vault = str(Path(folder)/"vault.json")
    for name in ["tests/ProfileTest", "tests/RadioTest", "boot/tests/BootTest",
                 "life/tests/PlantTest", "net/tests/AllocationTest", "docs/verification/Keys"]:
        gd(name)
    gd("rail/Test","--","--out="+rail)
    gd("vault/Verify","--",vault)
    run(sys.executable, "docs/verification/verify.py", rail, vault, "--workbooks")
    for name in ["life/tests/BoardPlaybackTest", "vault/GameTest", "tests/WalkerTest",
                 "tests/FacilityTest", "tests/ReelTest", "tests/CloseTest", "tests/StoryTest"]:
        gd(name, fps=10 if name.endswith("StoryTest") else 15)
    print("All Nexus regression groups passed.")
