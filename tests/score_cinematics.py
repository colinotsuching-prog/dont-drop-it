"""Check the Blender deliverables without a graphics device."""
import json
import re
import struct
import wave
import zlib
from pathlib import Path

root = Path(__file__).resolve().parents[1]
reel = root / "art/score-v2"


def rgba_size(path):
    with path.open("rb") as stream:
        assert stream.read(8) == b"\x89PNG\r\n\x1a\n", path
        while True:
            size, kind = struct.unpack(">I4s", stream.read(8))
            payload = stream.read(size)
            crc = struct.unpack(">I", stream.read(4))[0]
            assert zlib.crc32(kind + payload) == crc, path
            if kind == b"IHDR":
                width, height, depth, color = struct.unpack(">IIBB", payload[:10])
                assert depth == 8 and color == 6, path
            if kind == b"IEND":
                return width, height


def check(name):
    directory = root / "art/black-hole" if name == "BlackHole" else reel / name
    assert (directory / (name + ".blend")).stat().st_size > 100000
    assert (directory / "meshes" / (name + ".fbx")).read_bytes().startswith(b"Kaydara FBX Binary")
    assert (directory / "Preview.mp4").stat().st_size > 50000
    with wave.open(str(reel / "audio" / (name + ".wav"))) as sound:
        assert sound.getnchannels() == 2 and sound.getframerate() == 48000
        assert sound.getnframes() == 120000
    frames = sorted((directory / "frames").glob("*.png"))
    assert len(frames) == 150
    for index, frame in enumerate(frames, 1):
        assert frame.name == f"{index:04}.png" and rgba_size(frame) == (1280, 720)
    folder = directory / "flipbooks"
    data = json.loads((folder / "layout.json").read_text())
    assert (data["shot"], data["frames"], data["source_fps"], data["seconds"]) == (name, 150, 60, 2.5)
    pages = sorted((folder / "full").glob("*.png"))
    assert len(pages) == 10
    for page in pages:
        assert rgba_size(page) == (1024, 1024)
    for n in (4, 8):
        assert rgba_size(folder / f"{name}-{n}x{n}.png") == (256*n, 256*n)
    motion = (root / "src/client" / (name + "Motion.lua")).read_text()
    assert len(motion.encode()) < 196000 and not re.search(r"\b(?:inf|nan)\b", motion)
    tracks = motion.count("V={{") if name != "BlackHole" else motion.count("Color=")
    assert tracks >= 12
    print(name, tracks, "animated tracks, 150 transparent frames, 12 sheets, stereo WAV")


if __name__ == "__main__":
    for name in ("SolarVerdict", "GlacierChoir", "Riptide", "Stormforge", "BlackHole"):
        check(name)
    assert (reel / "ScoreReel.mp4").stat().st_size > 100000
