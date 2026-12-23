"""Pack Blender renders for VisualAssetLoader using Blender's bundled Python modules."""
import base64
import hashlib
import math
from pathlib import Path

import bpy
import numpy as np
import OpenImageIO as oi
import zstandard as zstd

PROJECT = Path(__file__).resolve().parents[1]
MAX_CHUNK = 108_000


def pixels(path, max_width):
    # Read the original sRGB bytes, including straight alpha on the emblem.
    image = bpy.data.images.load(str(path), check_existing=False)
    try:
        image.colorspace_settings.name = 'Non-Color'
        width, height = image.size
        samples = np.empty(width * height * 4, dtype=np.float32)
        image.pixels.foreach_get(samples)
        rgba = np.clip(samples.reshape(height, width, 4)[::-1] * 255 + .5, 0, 255).astype(np.uint8)
    finally:
        bpy.data.images.remove(image)

    if width > max_width:
        # Only the opaque, oversize camera renders need resampling. Filter the
        # original still in one pass to keep fine court lines and railings.
        assert rgba[:, :, 3].min() == 255, path
        size = oi.ROI(0, max_width, 0, round(max_width * height / width), 0, 1, 0, 4)
        dest = oi.ImageBufAlgo.resize(oi.ImageBuf(rgba), filtername='lanczos3', roi=size)
        assert not dest.has_error, dest.geterror()
        rgba = dest.get_pixels(oi.UINT8)
    h, w, channels = rgba.shape
    assert channels == 4 and 0 < max(w, h) <= 1024
    assert rgba[:, :, :3].std() > 15 and rgba[:, :, 3].max() == 255
    return rgba


def pack(name, path, max_width=1024):
    rgba = pixels(path, max_width)
    height, width = rgba.shape[:2]
    raw = rgba.tobytes()
    compressed = zstd.ZstdCompressor(level=12, write_content_size=True).compress(raw)
    encoded = base64.b64encode(compressed).decode('ascii')
    folder = PROJECT / 'src/shared/VisualTextureData' / name
    folder.mkdir(exist_ok=True)
    # Incremental sync updates existing children in place. Reuse them even
    # when a new render compresses into fewer chunks than its predecessor.
    count = max(len(list(folder.glob('Part*.lua'))), math.ceil(len(encoded) / MAX_CHUNK))
    size = math.ceil(len(encoded) / count)
    parts = []
    for i in range(count):
        part = f'Part{i+1:02d}'
        parts.append(f'require(script.{part})')
        chunk = encoded[i * size:(i + 1) * size]
        assert chunk and len(chunk) <= MAX_CHUNK
        (folder / f'{part}.lua').write_text(f'return "{chunk}"\n')
    (folder / 'init.lua').write_text(
        'local service=game:GetService("EncodingService")\n'
        'local chunks={' + ','.join(parts) + '}\n'
        'local compressed=service:Base64Decode(buffer.fromstring(table.concat(chunks)))\n'
        'local rgba=service:DecompressBuffer(compressed,Enum.CompressionAlgorithm.Zstd)\n'
        f'assert(buffer.len(rgba)=={len(raw)},"{name} invalid image size")\n'
        f'return {{Width={width},Height={height},RGBA=rgba}}\n'
    )
    chunks = sorted(folder.glob('Part*.lua'))
    assert len(chunks) == count
    recovered = base64.b64decode(''.join(f.read_text().split('"')[1] for f in chunks), validate=True)
    assert zstd.ZstdDecompressor().decompress(recovered) == raw
    print(name, width, height, count, len(compressed), 'packed bytes')
    return dict(sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
                width=width, height=height, chunks=count, bytes=len(raw),
                rawSha256=hashlib.sha256(raw).hexdigest(), zstdBytes=len(compressed))
