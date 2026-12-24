"""Validate the pinned Grid launcher inputs before starting an estate scenario."""
import json
import sys
from pathlib import Path


def main():
    if len(sys.argv) != 2:
        print("usage: check_dependencies.py REPO_ROOT", file=sys.stderr)
        return 64
    root = Path(sys.argv[1]).resolve() / "packages"
    lock = json.loads(Path(__file__).with_name("dependencies.json").read_text())
    missing = []
    for package, paths in lock["packages"].items():
        for path in paths:
            if not (root / package / path).exists():
                missing.append(f"{package}/{path}")
    if missing:
        print("FAIL Grid estate dependencies missing:", file=sys.stderr)
        for path in missing:
            print(f"  {path}", file=sys.stderr)
        return 69
    print(f"PASS Grid estate dependencies: {len(lock['packages'])} pinned packages")
    return 0


if __name__ == "__main__":
    sys.exit(main())
