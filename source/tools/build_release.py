#!/usr/bin/env python3
"""Build the Windows installer shell, or package a fully validated release."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def main():
    os.chdir(ROOT)
    desktop_only = "--desktop-only" in sys.argv[1:]
    if not desktop_only:
        subprocess.run([sys.executable, "tools/stage_payload.py", "--check"], check=True)
    else:
        print("DESKTOP-ONLY MODE: QNX SDK and staged ARM payload validation are skipped.")
        print("The EXE is a UI/connection build, NOT a complete app deployment package.")

    os.environ.update(GOOS="windows", GOARCH="amd64", CGO_ENABLED="0")
    dest = Path(sys.argv[sys.argv.index("--out") + 1]).resolve() if "--out" in sys.argv else ROOT / "dist"
    dest.mkdir(parents=True, exist_ok=True)
    name = os.environ.get("ID6_INSTALLER_NAME", "ID6 App Installer")
    label = os.environ.get("ID6_BUILD_LABEL", "")
    if desktop_only and not label:
        label = "Desktop Only - No QNX Payload"
    ldflags = "-s -w -H windowsgui" + (f" -X 'main.buildLabel={label}'" if label else "")
    binary = dest / f"{name}.exe"
    subprocess.run(["go", "build", "-mod=vendor", "-trimpath", "-ldflags=" + ldflags, "-o", str(binary), "."], check=True)
    print("Built", binary)

    if desktop_only:
        print("NOTE: Native BMW/QNX application binaries are not included or validated.")
        print("Use this build for UI and connection workflow checks only.")
        return

    archive = dest / (name.replace(" - ", "-").replace(" ", "-") + "-Windows-x64.zip" if os.environ.get("ID6_BUILD_LABEL") else "ID6-App-Installer-Windows-x64.zip")
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as z:
        z.write(binary, binary.name)
        z.write(ROOT / "README.md", "Quick Start.md")
        z.write(ROOT / "LICENSE", "LICENSE")
        for file in sorted((ROOT / "third-party").rglob("*")):
            if file.is_file():
                z.write(file, file.relative_to(ROOT))
    files = sorted(p for p in (ROOT / "payload").rglob("*") if p.is_file())
    hashes = {p.relative_to(ROOT).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest() for p in files}
    hashes[binary.name] = hashlib.sha256(binary.read_bytes()).hexdigest()
    hashes[archive.name] = hashlib.sha256(archive.read_bytes()).hexdigest()
    (dest / "SHA256SUMS.json").write_text(json.dumps(hashes, indent=2) + "\n")
    print("Packaged", archive)


if __name__ == "__main__":
    main()
