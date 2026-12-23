#!/usr/bin/env python3
"""Writes the OBS profiles and scene collections in source/obs/ from the table below.

    tools/ttb.sh obs configs            rewrite them
    tools/ttb.sh obs validate           fail if the committed files differ

Import them in OBS with Profile > Import and Scene Collection > Import.
Setting names are taken from the obs-studio source (mac-capture, mac-videotoolbox).
"""

import json
import sys
import uuid
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "source/obs"
GODOT_APP = "org.godotengine.godot"  # tools/ttb.sh obs play runs the game through Godot
TITLE_BAR = 56  # pixels cropped from the top of the window: 28 pt on a Retina display

# name: (width, height, microphone, audio tracks recorded as a bit mask, quality 1-100)
PROFILES = {
    "TTB Controller Test": (1280, 720, False, 0b001, 55),
    "TTB Commentary": (1920, 1080, True, 0b111, 65),
    "TTB Clean": (1920, 1080, False, 0b001, 70),
    "TTB Promo": (1920, 1080, False, 0b001, 85),
    "TTB Bug Repro": (1280, 720, True, 0b111, 60),
}


def stable_id(*parts: str) -> str:
    return str(uuid.uuid5(uuid.NAMESPACE_URL, "ttb-obs/" + "/".join(parts)))


def profile(name: str, width: int, height: int, tracks: int) -> str:
    return "\n".join([
        "[General]", f"Name={name}", "",
        "[Video]", f"BaseCX={width}", f"BaseCY={height}", f"OutputCX={width}",
        f"OutputCY={height}", "FPSType=0", "FPSCommon=60", "ScaleType=point",
        "ColorFormat=NV12", "ColorSpace=709", "ColorRange=Partial", "",
        "[Audio]", "SampleRate=48000", "ChannelSetup=Stereo", "",
        "[Output]", "Mode=Advanced", "FilenameFormatting=%CCYY-%MM-%DD %hh-%mm-%ss " + name, "",
        "[AdvOut]", "RecType=Standard", "RecFormat2=hybrid_mp4",
        "RecEncoder=com.apple.videotoolbox.videoencoder.ave.avc",
        f"RecTracks={tracks}", "Track1Name=Mix", "Track2Name=Game", "Track3Name=Microphone",
        "Track1Bitrate=192", "Track2Bitrate=192", "Track3Bitrate=160", "",
    ])


def source(name: str, kind: str, source_id: str, settings: dict, mixers: int) -> dict:
    return {"name": source_id, "uuid": stable_id(name, source_id), "id": kind,
            "versioned_id": kind, "settings": settings, "mixers": mixers, "volume": 1.0,
            "enabled": True, "muted": False}


def collection(name: str, width: int, height: int, mic: bool) -> str:
    window = source(name, "screen_capture", "Game window",
                    {"type": 1, "show_cursor": False, "hide_obs": True}, 0)
    # Track 1 is the mix, track 2 the game alone, track 3 the microphone alone.
    sources = [window, source(name, "sck_audio_capture", "Game audio",
                              {"type": 1, "application": GODOT_APP}, 0b011)]
    if mic:
        sources.append(source(name, "coreaudio_input_capture", "Microphone",
                              {"device_id": "default"}, 0b101))
    items = []
    for index, child in enumerate(sources, start=1):
        item = {"id": index, "name": child["name"], "source_uuid": child["uuid"],
                "visible": True, "locked": True, "pos": {"x": 0.0, "y": 0.0},
                "scale": {"x": 1.0, "y": 1.0}, "align": 5}
        if child is window:
            item |= {"bounds_type": 2, "bounds_align": 0, "scale_filter": "point",
                     "bounds": {"x": float(width), "y": float(height)}, "crop_top": TITLE_BAR}
        items.append(item)
    scene = source(name, "scene", "Game", {"items": items, "id_counter": len(items)}, 0)
    return json.dumps({"name": name, "current_scene": "Game", "current_program_scene": "Game",
                       "scene_order": [{"name": "Game"}], "sources": sources + [scene]},
                      indent=2) + "\n"


def files() -> dict[Path, str]:
    out: dict[Path, str] = {}
    for name, (width, height, mic, tracks, quality) in PROFILES.items():
        folder = OUT / "profiles" / name
        out[folder / "basic.ini"] = profile(name, width, height, tracks)
        out[folder / "recordEncoder.json"] = json.dumps(
            {"rate_control": "CRF", "quality": quality, "keyint_sec": 2, "profile": "high"}) + "\n"
        out[OUT / "scenes" / f"{name}.json"] = collection(name, width, height, mic)
    return out


def main() -> int:
    check = "--check" in sys.argv
    stale = []
    for path, text in files().items():
        if check:
            if not path.is_file() or path.read_text() != text:
                stale.append(path)
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
    for path in stale:
        print("obs: out of date:", path.relative_to(OUT.parent.parent))
    print(f"obs: {len(PROFILES)} profiles, {len(stale)} problems")
    return 1 if stale else 0


if __name__ == "__main__":
    sys.exit(main())
