#!/usr/bin/env python3
"""Canonical AI sender for Alchemy Autobuild Git submissions.

Creates an immutable submission branch containing:

  autobuild/inbox/<submission-id>/package/...
  autobuild/inbox/<submission-id>/ready.json

The package body and ready marker are separate commits, but both are transferred in
one push. The caller's current checkout is never switched: a temporary worktree is
used from the current remote-tracking base branch.

Withdrawing (added with Autobuild v0.5.5; Architecture: Tom Dyer, code: Claude
(Fable 5.2), 2026-12-29). A submission that still waits can be taken out of the
line by the producer that sent it:

  --list-waiting                    what this producer has waiting
  --withdraw ID [ID ...]            take these out
  --withdraw-older                  with --package or --package-name: take out every
                                    waiting version of that package but the newest.
                                    Together with a submission: send it, then take out
                                    the ones it replaces.

Withdrawing adds one commit to the submission's own branch, with
autobuild/inbox/<id>/withdrawn.json. Nothing is deleted. Autobuild v0.5.5 or later
then writes a receipt with status WITHDRAWN and does not build it. A submission
that is already being built is finished, and its result stands.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from datetime import datetime, timezone
from pathlib import Path
from secrets import token_hex

READY_SCHEMA = "alchemy.autobuild.git-submission/0.1"
WITHDRAWN_SCHEMA = "alchemy.autobuild.git-withdrawal/0.1"
SUBMIT_PREFIX = "autobuild-submit/"
TOOL_REFS = "refs/alchemy-submit-tool/"
SUPPORTED_INTEGRATION_SCHEMAS = {
    "alchemy.autobuild.integration/0.1",
    "alchemy.autobuild.integration/0.2",
    "alchemy.autobuild.integration/0.3",
}
_SAFE = re.compile(r"[^A-Za-z0-9._-]+")


class SubmitError(RuntimeError):
    pass


def run(argv, *, cwd=None, capture=True):
    try:
        cp = subprocess.run(
            argv,
            cwd=cwd,
            text=True,
            check=True,
            stdout=subprocess.PIPE if capture else None,
            stderr=subprocess.PIPE if capture else None,
        )
    except subprocess.CalledProcessError as e:
        detail = (e.stderr or e.stdout or "").strip()
        raise SubmitError(
            f"command failed ({e.returncode}): {' '.join(argv)}"
            + (f"\n{detail}" if detail else "")
        ) from e
    return (cp.stdout or "").strip()


def slug(value: str, *, fallback: str = "submission", limit: int = 80) -> str:
    out = _SAFE.sub("-", value.strip()).strip("-._")
    if not out:
        out = fallback
    return out[:limit]


def validate_package(package: Path) -> dict:
    package = package.resolve()
    if not package.is_dir():
        raise SubmitError(f"package directory does not exist: {package}")
    manifest_path = package / "integration.json"
    if not manifest_path.is_file():
        raise SubmitError("package must contain integration.json at its root")
    try:
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    except Exception as e:
        raise SubmitError(f"invalid integration.json: {e}") from e
    if manifest.get("schema") not in SUPPORTED_INTEGRATION_SCHEMAS:
        raise SubmitError(
            f"unsupported integration schema: {manifest.get('schema')!r}"
        )
    pkg = manifest.get("package")
    if not isinstance(pkg, dict) or not pkg.get("name") or not pkg.get("version"):
        raise SubmitError("integration.json requires package.name and package.version")
    tests = manifest.get("tests")
    if not isinstance(tests, list) or not tests:
        raise SubmitError("integration.json requires at least one declared test")
    for path in package.rglob("*"):
        if path.is_symlink():
            raise SubmitError(
                "symlinks are not allowed in submission packages: "
                + str(path.relative_to(package))
            )
    return manifest


def copy_package(src: Path, dst: Path) -> None:
    def ignore(directory, names):
        # Nested Git metadata is not package source. Everything else is copied
        # byte-for-byte; there is intentionally no source-file heuristic.
        return {".git"} if ".git" in names else set()

    shutil.copytree(src, dst, symlinks=False, ignore=ignore)


def ensure_repo(repo: Path) -> None:
    if run(["git", "-C", str(repo), "rev-parse", "--is-inside-work-tree"]) != "true":
        raise SubmitError(f"not a Git worktree: {repo}")


def build_ids(
    manifest: dict,
    submitted_by: str,
    label: str | None,
    submission_id: str | None,
):
    now = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    producer = slug(submitted_by, fallback="AI", limit=24).upper()
    pkg = manifest["package"]
    base_label = label or f"{pkg['name']}-v{pkg['version']}"
    task = slug(base_label, fallback="package", limit=64)
    sid = submission_id or f"{now}-{producer}-{task}-{token_hex(3)}"
    sid = slug(sid, fallback="submission", limit=120)
    branch = f"autobuild-submit/{sid}"
    return sid, branch


def submit(
    *,
    repo: Path,
    package: Path,
    submitted_by: str,
    remote: str,
    base: str,
    label: str | None = None,
    submission_id: str | None = None,
    dry_run: bool = False,
) -> dict:
    repo = repo.resolve()
    package = package.resolve()
    ensure_repo(repo)
    manifest = validate_package(package)
    sid, branch = build_ids(manifest, submitted_by, label, submission_id)
    inbox_rel = Path("autobuild/inbox") / sid
    package_rel = inbox_rel / "package"
    ready_rel = inbox_rel / "ready.json"
    remote_ref = f"refs/remotes/{remote}/{base}"
    refspec = f"+refs/heads/{base}:{remote_ref}"

    if dry_run:
        return {
            "status": "DRY_RUN",
            "submission_id": sid,
            "branch": branch,
            "package": manifest["package"],
            "package_path": package_rel.as_posix(),
            "ready_path": ready_rel.as_posix(),
            "pushes": 0,
            "planned_pushes": 1,
        }

    # Fetch one exact base ref. Do not use git pull or FETCH_HEAD.
    run(["git", "-C", str(repo), "fetch", remote, refspec])
    run(["git", "-C", str(repo), "rev-parse", "--verify", remote_ref])

    temp_root = Path(tempfile.mkdtemp(prefix="alchemy-submit-"))
    worktree = temp_root / "worktree"
    local_branch = f"alchemy-submit-{slug(sid, limit=80)}"
    added_worktree = False
    try:
        run(
            [
                "git",
                "-C",
                str(repo),
                "worktree",
                "add",
                "--detach",
                str(worktree),
                remote_ref,
            ]
        )
        added_worktree = True
        run(["git", "-C", str(worktree), "switch", "-c", local_branch])

        target_pkg = worktree / package_rel
        target_pkg.parent.mkdir(parents=True, exist_ok=False)
        copy_package(package, target_pkg)
        run(["git", "-C", str(worktree), "add", "--", package_rel.as_posix()])
        run(
            [
                "git",
                "-C",
                str(worktree),
                "commit",
                "-m",
                f"autobuild submission: stage {sid}",
            ]
        )
        package_commit = run(["git", "-C", str(worktree), "rev-parse", "HEAD"])

        ready = {
            "schema": READY_SCHEMA,
            "submission_id": sid,
            "submitted_by": submitted_by,
            "package_path": "package",
        }
        ready_path = worktree / ready_rel
        ready_path.write_text(
            json.dumps(ready, indent=2, sort_keys=True) + "\n", encoding="utf-8"
        )
        run(["git", "-C", str(worktree), "add", "--", ready_rel.as_posix()])
        run(
            [
                "git",
                "-C",
                str(worktree),
                "commit",
                "-m",
                f"autobuild submission: ready {sid}",
            ]
        )
        ready_commit = run(["git", "-C", str(worktree), "rev-parse", "HEAD"])

        # One push transfers both commits and all package objects in one pack.
        run(
            [
                "git",
                "-C",
                str(worktree),
                "push",
                remote,
                f"HEAD:refs/heads/{branch}",
            ]
        )

        return {
            "status": "SUBMITTED",
            "submission_id": sid,
            "branch": branch,
            "submitted_by": submitted_by,
            "package": manifest["package"],
            "package_path": package_rel.as_posix(),
            "ready_path": ready_rel.as_posix(),
            "package_commit": package_commit,
            "ready_commit": ready_commit,
            "base_ref": remote_ref,
            "pushes": 1,
        }
    finally:
        if added_worktree:
            try:
                run(
                    [
                        "git",
                        "-C",
                        str(repo),
                        "worktree",
                        "remove",
                        "--force",
                        str(worktree),
                    ]
                )
            except Exception:
                pass
        shutil.rmtree(temp_root, ignore_errors=True)
        try:
            run(["git", "-C", str(repo), "branch", "-D", local_branch])
        except Exception:
            pass


def _producer(submitted_by: str) -> str:
    return slug(submitted_by, fallback="AI", limit=24).upper()


def _show(repo: Path, spec: str):
    try:
        return run(["git", "-C", str(repo), "show", spec])
    except SubmitError:
        return None


def waiting(
    *,
    repo: Path,
    remote: str = "origin",
    base: str = "main",
    submitted_by: str | None = None,
    package_name: str | None = None,
    only_ids=None,
    receipts: str = "autobuild/receipts",
    inbox: str = "autobuild/inbox",
) -> list[dict]:
    """Submissions on the remote that have no receipt, oldest first.

    With submitted_by, only that producer's. Each entry says whether it is already
    withdrawn. Branches are read through temporary refs that are removed again.
    """
    repo = repo.resolve()
    ensure_repo(repo)
    remote_ref = f"refs/remotes/{remote}/{base}"
    shallow = run(["git", "-C", str(repo), "rev-parse", "--is-shallow-repository"]) == "true"
    depth = ["--depth", "1"] if shallow else []      # never make a complete clone shallow
    run(["git", "-C", str(repo), "fetch", *depth, remote, f"+refs/heads/{base}:{remote_ref}"])
    done = set()
    for name in run(["git", "-C", str(repo), "ls-tree", "--name-only", remote_ref, receipts + "/"]).splitlines():
        if name.endswith(".json"):
            done.add(name.rsplit("/", 1)[-1][:-5])
    heads = {}
    for line in run(["git", "-C", str(repo), "ls-remote", "--heads", remote, f"refs/heads/{SUBMIT_PREFIX}*"]).splitlines():
        commit, ref = line.split("\t", 1)
        heads[ref.removeprefix("refs/heads/" + SUBMIT_PREFIX)] = commit
    wanted = sorted(sid for sid in heads if sid not in done)
    if only_ids is not None:
        wanted = [sid for sid in wanted if sid in set(only_ids)]
    elif submitted_by:
        wanted = [sid for sid in wanted if f"-{_producer(submitted_by)}-" in sid]
    out = []
    try:
        for i in range(0, len(wanted), 50):
            part = wanted[i:i + 50]
            run(["git", "-C", str(repo), "fetch", *depth, remote,
                 *[f"+refs/heads/{SUBMIT_PREFIX}{sid}:{TOOL_REFS}{sid}" for sid in part]])
        for sid in wanted:
            tip = run(["git", "-C", str(repo), "rev-parse", TOOL_REFS + sid])
            try:
                ready = json.loads(_show(repo, f"{tip}:{inbox}/{sid}/ready.json") or "")
                manifest = json.loads(_show(repo, f"{tip}:{inbox}/{sid}/{ready.get('package_path', 'package')}/integration.json") or "")
                pkg = manifest["package"]
            except Exception:
                continue                               # not a submission this tool can read
            entry = {
                "submission_id": sid,
                "submitted_by": ready.get("submitted_by"),
                "package": {"name": pkg.get("name"), "version": pkg.get("version")},
                "commit": tip,
                "withdrawn": _show(repo, f"{tip}:{inbox}/{sid}/withdrawn.json") is not None,
            }
            if submitted_by and only_ids is None and entry["submitted_by"] != submitted_by:
                continue
            if package_name and entry["package"]["name"] != package_name:
                continue
            out.append(entry)
    finally:
        for sid in wanted:
            try:
                run(["git", "-C", str(repo), "update-ref", "-d", TOOL_REFS + sid])
            except SubmitError:
                pass
    built = [sid for sid in (only_ids or []) if sid in done]
    if built:
        raise SubmitError("already built, nothing to withdraw: " + ", ".join(built))
    missing = [sid for sid in (only_ids or []) if sid not in {e["submission_id"] for e in out}]
    if missing:
        raise SubmitError("no such waiting submission: " + ", ".join(missing))
    return out


def _withdraw_one(repo: Path, remote: str, entry: dict, submitted_by: str, reason: str, inbox: str) -> str:
    """Add withdrawn.json to the submission's branch as one new commit. No checkout is touched."""
    sid, tip = entry["submission_id"], entry["commit"]
    doc = {
        "schema": WITHDRAWN_SCHEMA,
        "submission_id": sid,
        "withdrawn_by": submitted_by,
        "withdrawn_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "reason": reason,
    }
    with tempfile.TemporaryDirectory(prefix="alchemy-withdraw-") as td:
        note = Path(td) / "withdrawn.json"
        note.write_text(json.dumps(doc, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        env = dict(os.environ, GIT_INDEX_FILE=str(Path(td) / "index"))

        def g(*args):
            cp = subprocess.run(["git", "-C", str(repo), *args], env=env, text=True,
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            if cp.returncode != 0:
                raise SubmitError(f"command failed ({cp.returncode}): git {' '.join(args)}\n{cp.stderr.strip()}")
            return cp.stdout.strip()

        blob = g("hash-object", "-w", str(note))
        g("read-tree", tip)
        g("update-index", "--add", "--cacheinfo", f"100644,{blob},{inbox}/{sid}/withdrawn.json")
        tree = g("write-tree")
        commit = g("-c", "user.name=" + submitted_by, "-c", "user.email=" + slug(submitted_by).lower() + "@alchemy-submit",
                   "commit-tree", tree, "-p", tip, "-m", f"autobuild submission: withdrawn {sid}")
        g("push", remote, f"{commit}:refs/heads/{SUBMIT_PREFIX}{sid}")
    return commit


def withdraw(
    *,
    repo: Path,
    submitted_by: str,
    remote: str = "origin",
    base: str = "main",
    ids=None,
    older_of: str | None = None,
    keep: str | None = None,
    reason: str = "",
    any_owner: bool = False,
    dry_run: bool = False,
    inbox: str = "autobuild/inbox",
) -> dict:
    """Withdraw the named submissions, or (older_of) every waiting version of a package but the newest.

    keep names a submission that stays whatever its age (the one just sent).
    """
    repo = repo.resolve()
    if ids:
        entries = waiting(repo=repo, remote=remote, base=base, only_ids=list(ids), inbox=inbox)
        foreign = [e["submission_id"] for e in entries if e["submitted_by"] != submitted_by]
        if foreign and not any_owner:
            raise SubmitError("not submitted by " + submitted_by + " (use --any-owner if you were told to): " + ", ".join(foreign))
    elif older_of:
        entries = waiting(repo=repo, remote=remote, base=base, submitted_by=submitted_by, package_name=older_of, inbox=inbox)
        live = [e for e in entries if not e["withdrawn"]]
        stays = keep or (live[-1]["submission_id"] if live else None)
        entries = [e for e in live if e["submission_id"] != stays]
    else:
        raise SubmitError("say which: --withdraw ID, or --withdraw-older with --package or --package-name")
    done, already = [], []
    for e in entries:
        if e["withdrawn"]:
            already.append(e["submission_id"])
            continue
        if not dry_run:
            _withdraw_one(repo, remote, e, submitted_by, reason, inbox)
        done.append({"submission_id": e["submission_id"], "package": e["package"]})
    return {
        "status": "DRY_RUN" if dry_run else "WITHDRAWN",
        "withdrawn": done,
        "already_withdrawn": already,
        "submitted_by": submitted_by,
    }


def main(argv=None) -> int:
    p = argparse.ArgumentParser(
        description="Submit one Alchemy Autobuild package through a durable Git branch, "
        "or withdraw submissions that still wait"
    )
    p.add_argument(
        "--package",
        type=Path,
        help="package directory containing root integration.json",
    )
    p.add_argument("--list-waiting", action="store_true", help="list this producer's waiting submissions")
    p.add_argument("--withdraw", nargs="+", metavar="ID", help="withdraw these waiting submissions")
    p.add_argument("--withdraw-older", action="store_true",
                   help="withdraw every waiting version of the package but the newest")
    p.add_argument("--package-name", help="package name for --withdraw-older or --list-waiting")
    p.add_argument("--reason", default="", help="why, for the receipt")
    p.add_argument("--any-owner", action="store_true", help="withdraw a submission another producer sent")
    p.add_argument(
        "--submitted-by",
        required=True,
        help="producer identity, e.g. CHATGPT or CLAUDE",
    )
    p.add_argument(
        "--repo",
        type=Path,
        default=Path.cwd(),
        help="local clone of animatedads/alchemy (default: cwd)",
    )
    p.add_argument("--remote", default="origin")
    p.add_argument("--base", default="main")
    p.add_argument("--label", help="short label used in generated submission id")
    p.add_argument(
        "--submission-id", help="explicit globally unique id (normally omit)"
    )
    p.add_argument("--dry-run", action="store_true")
    p.add_argument("--json", action="store_true", help="emit machine-readable result")
    ns = p.parse_args(argv)
    if ns.list_waiting or ns.withdraw or (ns.withdraw_older and not ns.package):
        return _queue_command(ns)
    if not ns.package:
        p.error("--package is required to submit")
    try:
        result = submit(
            repo=ns.repo,
            package=ns.package,
            submitted_by=ns.submitted_by,
            remote=ns.remote,
            base=ns.base,
            label=ns.label,
            submission_id=ns.submission_id,
            dry_run=ns.dry_run,
        )
    except SubmitError as e:
        if ns.json:
            print(json.dumps({"status": "ERROR", "error": str(e)}, sort_keys=True))
        else:
            print(f"ERROR: {e}", file=sys.stderr)
        return 2
    if ns.withdraw_older and result["status"] == "SUBMITTED":
        # The new one is on the remote. Now take out the versions it replaces.
        try:
            w = withdraw(repo=ns.repo, submitted_by=ns.submitted_by, remote=ns.remote, base=ns.base,
                         older_of=result["package"]["name"], keep=result["submission_id"],
                         reason=ns.reason or ("replaced by " + result["submission_id"]))
            result["withdrawn"] = [x["submission_id"] for x in w["withdrawn"]]
        except SubmitError as e:
            result["withdraw_error"] = str(e)
    if ns.json:
        print(json.dumps(result, sort_keys=True))
    else:
        print(
            f"{result['status']} submission_id={result['submission_id']} "
            f"branch={result['branch']} pushes={result.get('pushes', 0)}"
        )
        for sid in result.get("withdrawn", []):
            print(f"WITHDRAWN submission_id={sid}")
        if result.get("withdraw_error"):
            print(f"ERROR withdrawing older versions: {result['withdraw_error']}", file=sys.stderr)
    return 3 if result.get("withdraw_error") else 0


def _queue_command(ns) -> int:
    try:
        if ns.list_waiting:
            result = {"status": "WAITING", "waiting": waiting(
                repo=ns.repo, remote=ns.remote, base=ns.base,
                submitted_by=ns.submitted_by, package_name=ns.package_name)}
        elif ns.withdraw:
            result = withdraw(repo=ns.repo, submitted_by=ns.submitted_by, remote=ns.remote, base=ns.base,
                              ids=ns.withdraw, reason=ns.reason, any_owner=ns.any_owner, dry_run=ns.dry_run)
        else:
            if not ns.package_name:
                raise SubmitError("--withdraw-older needs --package-name NAME (or --package DIR to submit first)")
            result = withdraw(repo=ns.repo, submitted_by=ns.submitted_by, remote=ns.remote, base=ns.base,
                              older_of=ns.package_name, reason=ns.reason, dry_run=ns.dry_run)
    except SubmitError as e:
        if ns.json:
            print(json.dumps({"status": "ERROR", "error": str(e)}, sort_keys=True))
        else:
            print(f"ERROR: {e}", file=sys.stderr)
        return 2
    if ns.json:
        print(json.dumps(result, sort_keys=True))
    elif result["status"] == "WAITING":
        for e in result["waiting"]:
            print(f"{'withdrawn' if e['withdrawn'] else 'waiting  '} {e['submission_id']} "
                  f"{e['package']['name']} {e['package']['version']}")
        print(f"{len([e for e in result['waiting'] if not e['withdrawn']])} waiting")
    else:
        for x in result["withdrawn"]:
            print(f"{result['status']} submission_id={x['submission_id']}")
        for sid in result["already_withdrawn"]:
            print(f"ALREADY_WITHDRAWN submission_id={sid}")
        print(f"{len(result['withdrawn'])} withdrawn")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
