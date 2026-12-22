"""Generate the iPhone project from an immutable Meta CameraAccess revision."""
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parent
SDK = "https://github.com/meta/meta-wearables-dat-ios.git"


def main():
    project = ROOT / ".meta"
    if project.exists():
        sys.exit("Existing .meta directory left intact. Rename it before regenerating.")
    revision = (ROOT / "MetaRevision").read_text().strip()
    if not re.fullmatch("[a-f0-9]{40}", revision):
        sys.exit("Invalid MetaRevision.")
    env = os.environ.copy()
    if env.get("PRACTICE_FEATURES"):
        data = Path(env["PRACTICE_FEATURES"]).expanduser().resolve(strict=True)
        if not data.is_file() or not data.stat().st_size or data.stat().st_size % 469:
            sys.exit("Invalid calibration file.")
        env["PRACTICE_FEATURES"] = str(data)
    with tempfile.TemporaryDirectory(dir=ROOT, prefix=".restore-") as temp:
        checkout = Path(temp) / "upstream"
        subprocess.run(["git", "init", "-q", str(checkout)], check=True)
        subprocess.run(["git", "fetch", "--depth=1", SDK, revision], cwd=checkout, check=True)
        subprocess.run(["git", "checkout", "-q", "--detach", revision], cwd=checkout, check=True)
        subprocess.run([sys.executable, "integrate.py", str(checkout)], cwd=ROOT, env=env, check=True)
        checkout.rename(project)
    print("Ready. Open .meta/samples/CameraAccess/CameraAccess.xcodeproj")


if __name__ == "__main__":
    main()
