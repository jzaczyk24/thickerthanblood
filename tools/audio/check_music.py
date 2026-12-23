#!/usr/bin/env python3
"""Checks the soundtrack against its manifest and register. Standard library only.

    tools/ttb.sh audio validate          check
    tools/ttb.sh audio validate --pin    record the current approved files (only after
                                         James has approved a new or changed one)

assets/music/v3/cues.json says what each cue is. source/audio/register.json adds what
the manifest can't: the Logic project behind each cue, the recordings reserved for a
story moment, and the hashes of the approved files.
"""

import hashlib
import json
import plistlib
import struct
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
V3 = ROOT / "assets/music/v3"
REGISTER = ROOT / "source/audio/register.json"
RUNTIME = ("src", "data")


def ogg_info(path: Path) -> tuple[int, int]:
    """(sample rate, length in samples) of an Ogg Vorbis file."""
    data = path.read_bytes()
    head = data.find(b"\x01vorbis")
    last = data.rfind(b"OggS")
    if head < 0 or last < 0:
        raise ValueError("not an Ogg Vorbis file")
    return struct.unpack_from("<I", data, head + 12)[0], struct.unpack_from("<q", data, last + 6)[0]


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def approved_files(cues: list, register: dict) -> list[str]:
    files = [cue["ogg"] for cue in cues]
    files += [s["project"] for s in register["sessions"]]
    files += [r["file"] for r in register["reserved"]]
    return sorted(files)


def check_session(session: dict, cue: dict, errors: list) -> None:
    name = session["project"]
    path = V3 / name
    if not path.is_file():
        errors.append(f"{name}: missing")
        return
    with zipfile.ZipFile(path) as archive:
        for entry in archive.namelist():
            if "/Media/" in entry and not entry.endswith("/"):
                errors.append(f"{name}: carries audio ({entry}); library samples can't be committed")
        meta = [n for n in archive.namelist() if n.endswith("Alternatives/000/MetaData.plist")]
        if not meta:
            errors.append(f"{name}: no Logic metadata inside")
            return
        info = plistlib.loads(archive.read(meta[0]))
    for label, found, wanted in (("tempo", info.get("BeatsPerMinute"), cue["bpm"]),
                                 ("sample rate", info.get("SampleRate"), cue["rate"])):
        if found != wanted:
            errors.append(f"{name}: {label} is {found}, cue {cue['id']:02d} says {wanted}")


def main() -> int:
    cues = json.loads((V3 / "cues.json").read_text())
    register = json.loads(REGISTER.read_text())
    errors: list[str] = []
    by_id = {cue["id"]: cue for cue in cues}
    if len(by_id) != len(cues):
        errors.append("cues.json: duplicate cue ids")

    for cue in cues:
        label = f"cue {cue['id']:02d} {cue['title']}"
        for key in ("ogg", "midi"):
            if not (V3 / cue[key]).is_file():
                errors.append(f"{label}: {cue[key]} is missing")
        if not (V3 / cue["ogg"]).is_file():
            continue
        rate, frames = ogg_info(V3 / cue["ogg"])
        if (rate, frames) != (cue["rate"], cue["frames"]):
            errors.append(f"{label}: render is {frames} samples at {rate} Hz, "
                          f"manifest says {cue['frames']} at {cue['rate']}")

    listed = {cue["ogg"] for cue in cues}
    for path in sorted((V3 / "OGG").glob("*.ogg")):
        if f"OGG/{path.name}" not in listed:
            errors.append(f"OGG/{path.name}: not in cues.json")

    registered = {s["project"] for s in register["sessions"]}
    for path in sorted((V3 / "Logic").glob("*.zip")):
        if f"Logic/{path.name}" not in registered:
            errors.append(f"Logic/{path.name}: not in source/audio/register.json")
    for session in register["sessions"]:
        if session["cue"] not in by_id:
            errors.append(f"{session['project']}: no cue {session['cue']}")
            continue
        check_session(session, by_id[session["cue"]], errors)

    for reserved in register["reserved"]:
        stem = Path(reserved["file"]).stem
        for folder in RUNTIME:
            for path in (ROOT / folder).rglob("*"):
                if path.suffix in (".gd", ".tscn", ".tres", ".json", ".txt") \
                        and stem in path.read_text(errors="ignore") \
                        and path.relative_to(ROOT).as_posix() not in reserved.get("used_by", []):
                    errors.append(f"{path.relative_to(ROOT)}: uses {stem}, reserved for "
                                  f"{reserved['reserved_for']}")

    if "--pin" in sys.argv:
        register["approved_sha256"] = {
            name: digest(V3 / name) for name in approved_files(cues, register) if (V3 / name).is_file()}
        REGISTER.write_text(json.dumps(register, indent=2) + "\n")
    pinned = register.get("approved_sha256", {})
    for name in approved_files(cues, register):
        if not (V3 / name).is_file():
            errors.append(f"{name}: missing")
        elif pinned.get(name) != digest(V3 / name):
            errors.append(f"{name}: not the approved file (see docs/production/logic.md)")

    for error in errors:
        print("audio:", error)
    print(f"audio: {len(cues)} cues, {len(register['sessions'])} Logic projects, {len(errors)} problems")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
