"""Inspect every blob in the Git index, including paths added with git add -f."""
import io
import re
import subprocess
import sys

ALLOWED = frozenset("""
.gitignore
.gitattributes
.githooks/pre-commit
LICENSE
README.md
project.godot
ai/AIState.gd
ai/AIStateMachine.gd
combat/HitBox.gd
combat/HurtBox.gd
combat/CombatCamera.gd
combat/CombatLayers.gd
common/ConfigStore.gd
common/Cooldowns.gd
common/WalkBoundary.gd
examples/Field.gd
examples/Field.tscn
tests/smoke.gd
tools/check_public.py
""".split())

RISK = re.compile(
    r"PackedByteArray\s*\(|base64[,]|[A-Za-z0-9+/]{512,}|"
    r"(?<![a-z])[a-z]:[/\\](?:users|program files|[^/\\\s]+[/\\])|"
    r"-----BEGIN [A-Z ]*PRIVATE KEY|gh[pousr]_[A-Za-z0-9]{25,}|github_pat_\w{25,}|"
    r"(?:res|user)://[^\s\"']+\.(?:png|svg|ogg|wav|glb|tres|res|npk|pvf)\b|"
    r"^\s*\[sub_resource\b|^\s*\[ext_resource\s+type=\"(?!Script\")",
    re.IGNORECASE | re.MULTILINE,
)


def git(*args):
    return subprocess.check_output(["git", *args])


def main():
    checked = set()
    entries = git("ls-files", "--stage", "-z").split(b"\0")
    ids = [entry.split(b" ", 2)[1] for entry in entries if entry]
    query = b"".join(oid + b"\n" for oid in ids)
    sizes = subprocess.check_output(["git", "cat-file", "--batch-check"], input=query)
    for row in sizes.splitlines():
        if int(row.split()[-1]) > 128 * 1024:
            sys.exit("A staged file exceeds the 128 KiB source limit.")
    blobs = io.BytesIO(subprocess.check_output(["git", "cat-file", "--batch"], input=query))
    for entry in entries:
        if not entry:
            continue
        meta, name = entry.split(b"\t", 1)
        mode, oid, stage = meta.decode("ascii").split()
        path = name.decode("utf8")
        if path not in ALLOWED or stage != "0" or mode not in {"100644", "100755"}:
            sys.exit(f"Unexpected path, conflict or non-file: {path}")
        actual, kind, size = blobs.readline().decode("ascii").split()
        if (actual, kind) != (oid, "blob"):
            sys.exit(f"Unexpected object: {path}")
        data = blobs.read(int(size))
        blobs.read(1)  # LF separator
        if b"\0" in data or RISK.search(data.decode("utf-8")):
            sys.exit(f"Check for binary data, assets or private configuration: {path}")
        checked.add(path)
    if checked != ALLOWED:
        sys.exit(f"Review missing files: {sorted(ALLOWED - checked)}")
    print(f"Source check passed for {len(checked)} staged files.")


if __name__ == "__main__":
    main()
