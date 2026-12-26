"""Looks through a finished app file for folders of the computer it was built on, and prints its checksum.

    python scripts/check_release.py app-release.apk

Flutter writes the path of the project into the app. So releases are built from a neutral folder, see docs/technical.md.
"""

import hashlib
import re
import sys
import zipfile
from pathlib import Path

# The folder for releases, and the build servers of GitHub, on which ready-made libraries such as MapLibre were built.
NEUTRAL = (b"file:///C:/src/", b"/home/runner/")
PATHS = re.compile(rb"(?i)(?:file:///[a-z]:/|[a-z]:[\\/]+users[\\/]+|/home/|/users/)[\x20-\x7e]{3,120}")


def main():
    file = Path(sys.argv[1])
    found = set()
    with zipfile.ZipFile(file) as archive:
        for name in archive.namelist():
            for match in PATHS.finditer(archive.read(name)):
                if not match[0].startswith(NEUTRAL):
                    found.add(f"{name}: {match[0].decode()}")
    print("\n".join(sorted(found)) or "No folders of this computer in the file.")
    print(f"{file.stat().st_size / 1e6:.1f} MB, SHA-256 {hashlib.sha256(file.read_bytes()).hexdigest()}")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
