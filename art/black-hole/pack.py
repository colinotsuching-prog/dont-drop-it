"""Build score previews and sprite sheets inside Blender 5.2.

Run in a new Blender process:
  blender -b -t 8 --factory-startup -P pack.py -- /absolute/project/directory
  blender -b -t 8 --factory-startup -P pack.py -- /absolute/art/score-v2 --reel

Inputs: 150 numbered, straight-alpha, sRGB PNGs under frames/.
The production .blend and all numbered source images are left untouched.
Only --reel synthesizes stereo stems in score-v2/audio/ and adds sound.
"""
import bpy
import json
import numpy as np
from pathlib import Path
import sys
import tempfile

N, FPS, TILE = 150, 60, 256
ARGS = sys.argv[sys.argv.index("--") + 1:]
SRC = Path(next(a for a in ARGS if a != '--reel')).expanduser().resolve()
REEL = '--reel' in ARGS
CENTER = .635  # contact point as a fraction of frame height from the top
# Wide reflected light, tight highlight and center attenuation in sRGB.
PALETTES = {
    'BlackHole':    ((64,15,96), (47,9,50),   (18,5,23)),
    'SolarVerdict': ((105,54,9), (56,43,18),  (21,14,3)),
    'GlacierChoir': ((22,69,112),(45,60,53),  (10,18,27)),
    'Riptide':      ((6,88,97),  (16,59,51),  (4,18,19)),
    'Stormforge':   ((55,25,120),(41,28,51),  (16,9,26)),
}
NAME = SRC.name if SRC.name in PALETTES else 'BlackHole'


def frame_paths(directory):
    return [directory / "frames" / f"{n:04d}.png" for n in range(1, N + 1)]


FRAMES = frame_paths(SRC)
SHEETS = SRC / "flipbooks"


def save_png(path, data):
    """Unmanaged Blender byte texture. Rows in the buffer start at bottom left."""
    h, w, _ = data.shape
    im = bpy.data.images.new(path.stem, width=w, height=h, alpha=True, float_buffer=False)
    try:
        im.pixels.foreach_set(np.ascontiguousarray(data, dtype='f').ravel())
        im.file_format = 'PNG'
        im.filepath_raw = str(path)
        im.save()
    finally:
        bpy.data.images.remove(im)


def read_source(path):
    im = bpy.data.images.load(str(path), check_existing=False)
    try:
        w, h = im.size
        if not w or not h or im.channels != 4:
            raise ValueError(f"Cannot read {path.name} as RGBA")
        image = np.empty((h, w, 4), dtype='f')
        im.pixels.foreach_get(image.ravel())
        # Blender provides byte PNGs as straight sRGB. High-bit-depth PNGs
        # are exposed as premultiplied scene-linear pixels instead.
        if not im.is_float:
            rgb = image[..., :3]
            rgb[:] = SRGB_TO_LINEAR[np.rint(rgb * 255).astype('u1')] * image[..., 3:]
        return image
    finally:
        bpy.data.images.remove(im)


def area(data, num, axis):
    """Integrate the source coverage over each destination pixel."""
    src = data.shape[axis]
    if src == num:
        return data
    a = data.swapaxes(0, axis)
    if src % num == 0:
        result = a.reshape(num, src // num, *a.shape[1:]).mean(axis=1)
    else:
        edge = np.linspace(0, src, num + 1)
        idx = np.minimum(edge.astype(int), src - 1)
        frac = (edge - idx).astype('f')[:, None, None]
        integral = np.zeros((src + 1, *a.shape[1:]), 'f')
        np.cumsum(a, axis=0, out=integral[1:])
        result = np.diff(integral[idx] + a[idx] * frac, axis=0) * (num / src)
    return result.swapaxes(0, axis)


s = np.linspace(0, 1, 256, dtype='f')
SRGB_TO_LINEAR = np.where(s <= .04045, s / 12.92, ((s + .055) / 1.055)**2.4)


def reduce_tile(raw):
    h, w = raw.shape[:2]
    # Alpha-weight in linear light to keep thin white edges from darkening.
    sw, sh = max(1, round(TILE * w / max(w,h))), max(1, round(TILE * h / max(w,h)))
    im = area(area(raw, sh, 0), sw, 1)
    # Request a two-pixel inset for the entire animation if any frame
    # touches the boundary. Identical placement prevents a pulsing scale.
    touches = max(im[:, :2, 3].max(), im[:, -2:, 3].max()) if sw >= sh else max(im[:2, :, 3].max(), im[-2:, :, 3].max())
    return im, bool(touches > .002)


def straight_texture(im, inset):
    h, w = im.shape[:2]
    if inset:
        h, w = round(h * .984375), round(w * .984375)
        im = area(area(im, h, 0), w, 1)
    alpha = im[..., 3:]
    linear = np.clip(im[..., :3] / np.maximum(alpha, 1e-7), 0, 1)
    im[..., :3] = np.where(linear < .0031308, 12.92 * linear, 1.055*linear**(1/2.4) - .055)
    out = np.zeros((TILE, TILE, 4), 'f')
    left, bottom = (TILE-w)//2, (TILE-h)//2
    out[bottom:bottom+h, left:left+w] = im
    # Extend edge color one pixel into clear areas. Alpha remains zero there.
    visible = out[..., 3] >= .5/255
    for axis, shift in [(0,1), (0,-1), (1,-1), (1,1)]:
        fill = np.roll(visible, shift, axis) & ~visible
        if fill.any():
            out[fill, :3] = np.roll(out[..., :3], shift, axis=axis)[fill]
    return np.rint(np.clip(out, 0, 1)*255).astype('u1')


def atlas(path, tiles, indices, side):
    sheet = np.zeros((TILE * side, TILE * side, 4), 'f')
    for pos, index in enumerate(indices):
        row, col = divmod(pos, side)
        x, y = col*TILE, (side-1-row)*TILE
        sheet[y:y+TILE, x:x+TILE] = tiles[index]/np.float32(255)
    save_png(path, sheet)


def flipbooks():
    (SHEETS / 'full').mkdir(parents=True, exist_ok=True)
    source_size = None
    cells, inset = [], False
    for path in FRAMES:
        data = read_source(path)
        if source_size is None:
            source_size = data.shape[:2]
        if source_size != data.shape[:2]:
            raise ValueError(f"{path.name} resolution differs from first frame")
        block, touches = reduce_tile(data)
        inset |= touches
        cells.append(block.copy())
    tiles = [straight_texture(cell, inset) for cell in cells]
    manifest = dict(shot=NAME, source_fps=FPS, frames=N, seconds=N/FPS, cell_size=TILE,
                    source_width=source_size[1], source_height=source_size[0],
                    rows='Top left to bottom right', alpha='straight', color='sRGB',
                    cell_border=2 if inset else 0, sheets={})
    def emit(name, indices, side, fps):
        atlas(SHEETS / name, tiles, indices, side)
        manifest['sheets'][name] = dict(grid=side, ideal_fps=fps, source_frames=[i+1 for i in indices])
    for side in (4, 8):
        count = side*side
        # Sample the middle of each equal-duration time slice.
        indices = [int((i+.5)*N/count) for i in range(count)]
        emit(f"{NAME}-{side}x{side}.png", indices, side, count*FPS/N)
    for i in range(0, N, 16):
        emit(f"full/{NAME}-{1+i//16:02d}.png", list(range(i, min(i+16,N))), 4, FPS)
    (SHEETS / 'layout.json').write_text(json.dumps(manifest, indent=2) + '\n')
    return source_size


def plates(directory, width, height, names):
    """Two full-color floor plates composited in linear light by the Sequencer."""
    y, x = np.mgrid[:height, :width].astype('f')
    y = (y + .5)/height - (1 - CENTER)
    x = (x + .5 - width*.5)/height
    # The virtual floor compresses toward the top. Widths are in screen pixels.
    perspective = np.maximum(.2, 1 - .78*y)
    u, v = x / perspective, y / perspective
    def seam(q, thickness):
        pixel = np.abs(q - np.round(q)) * .118 * height * perspective
        return np.clip(thickness + .60 - pixel, 0, 1)
    gx = seam(u/.118, .27)
    gy = seam(v/.066, .35)
    grid = np.maximum(gx,gy)
    bright = np.maximum(seam(u/.472, .084), seam(v/.264, .12))
    ambient = np.exp(-1.62*(x*x + (y-.07)**2))
    fade = np.clip(.98-y, 0, 1)
    specular = np.exp(-2.85*(u**2 + ((v+.065)*2.05)**2))
    rng = np.random.default_rng(129)
    grain = rng.standard_normal(x.shape, dtype='f') * .63
    base = np.ones((height,width,4), 'f')
    light = base.copy()
    pool = np.exp(-4.0*(u*u + (v*1.86)**2))
    caustic = np.exp(-13.2*(u*u + (v*2.12)**2))
    contact = np.exp(-30*(u*u + (v*2.29)**2))
    for c in range(3):
        base[..., c] = ( (9,11,18)[c] + ambient*(16,17,22)[c] + specular*(2.3,2.7,4)[c]
                         + (grid*12 + bright*5)*(.13 + .87*ambient)*fade + grain )/255
    save_png(directory / "Floor.png", base)
    for name in names:
        glow, accent, attenuation = PALETTES[name]
        for c in range(3):
            light[..., c] = (pool * glow[c] + caustic * accent[c] - contact * attenuation[c]
                             + grid * fade * pool * (20,13,19)[c]) / 255
        save_png(directory / f"{name}-Reflection.png", light)


def preview(directory, width, height, shots, output):
    scene = bpy.context.scene
    length = N*len(shots)
    scene.frame_start, scene.frame_end = 1, length
    scene.view_settings.view_transform = 'Standard'
    scene.sequencer_colorspace_settings.name = 'Linear Rec.709'
    render = scene.render
    render.resolution_x, render.resolution_y, render.resolution_percentage = width, height, 100
    render.use_sequencer = True
    render.fps, render.fps_base = FPS, 1
    render.film_transparent = False
    render.use_file_extension = True
    render.dither_intensity = .7
    seq = scene.sequence_editor_create()
    if REEL:
        import runpy
        synthesize = runpy.run_path(str(Path(__file__).with_name("soundtrack.py")))["synthesize"]
        for i, name in enumerate(shots):
            path = synthesize(output.parent / "audio", name)
            sound = seq.strips.new_sound(name + ' sound', str(path), 5, 1+i*N)
            if sound.duration != N:
                raise ValueError(f"{path.name} audio is {sound.duration} frames, expected {N}")
    def composite(label, path, channel, blend, start=1):
        strip = seq.strips.new_image(label, str(path), channel, start)
        strip.blend_type = blend
        strip.alpha_mode = 'STRAIGHT'
        strip.use_float = True
        strip.colorspace_settings.name = 'sRGB'
        return strip
    composite('Slate',directory / 'Floor.png',1,'REPLACE').duration = length
    for i, (name, frames) in enumerate(shots.items()):
        offset = N*i
        plate = directory / f"{name}-Reflection.png"
        reflected = composite(f'{name} bounce',plate,2,'ADD',offset+1)
        reflected.duration = N
        for frame, level in [(1,0.), (12,.065), (19,.14), (35,.92), (47,.68), (62,.93),
                             (78,.82), (93,.96), (106,.62), (123,.16), (126,.09),
                             (129,1.), (136,.22), (146,.02), (N,0.)]:
            reflected.blend_alpha = level
            reflected.keyframe_insert(data_path="blend_alpha", frame=frame+offset)
        subject = composite(name,frames[0],3,'ALPHA_OVER',offset+1)
        for image in frames[1:]:
            subject.elements.append(image.name)
        assert subject.duration == N and subject.channel == 3
    if not REEL:
        scene.frame_set(73)
        render.image_settings.media_type = 'IMAGE'
        render.image_settings.file_format = 'PNG'
        render.image_settings.color_mode = 'RGB'
        render.filepath = str(SRC / 'Poster.png')
        bpy.ops.render.render(write_still=True)
    render.image_settings.media_type = 'VIDEO'
    render.image_settings.file_format = 'FFMPEG'
    video = render.ffmpeg
    video.format = 'MPEG4'
    video.codec = 'H264'
    video.constant_rate_factor = 'CUSTOM'
    video.custom_constant_rate_factor = 10
    video.ffmpeg_preset = 'BEST'
    video.audio_codec = 'AAC' if REEL else 'NONE'
    if REEL:
        video.audio_channels = 'STEREO'
        video.audio_mixrate = 48000
        video.audio_bitrate = 320
    video.gopsize = 30
    render.filepath = str(output)
    bpy.ops.render.render(animation=True)
    verify = seq.strips.new_movie('Preview QA', str(output), 4, 1)
    if verify.duration != length or abs(verify.fps-FPS) > .001:
        raise ValueError(f"Preview stream mismatch: {verify.duration} frames, {verify.fps} fps")
    print(f"Verified {output.name}: {verify.duration} frames, {verify.fps} fps")
    seq.strips.remove(verify)
    scene.sequence_editor_clear()


def main():
    if REEL:
        parent = SRC if SRC.name == 'score-v2' else SRC / 'score-v2'
        output = parent / 'ScoreReel.mp4'
        shots = {name: frame_paths(parent.parent/'black-hole' if name == 'BlackHole' else parent/name)
                 for name in PALETTES}
    else:
        shots = {NAME: FRAMES}
        output = SRC / 'Preview.mp4'
    missing = [str(f) for frames in shots.values() for f in frames if not f.is_file()]
    if missing:
        raise FileNotFoundError(f"Missing {len(missing)} frames, beginning with {missing[0]}")
    if REEL:
        sizes = {read_source(frames[0]).shape[:2] for frames in shots.values()}
        if len(sizes) != 1:
            raise ValueError(f"Reel shots have mismatched dimensions: {sizes}")
        height, width = sizes.pop()
    else:
        height, width = flipbooks()
    with tempfile.TemporaryDirectory(prefix="BlackHole-preview-") as temp:
        plates(Path(temp), width, height, shots)
        preview(Path(temp), width, height, shots, output)


if __name__ == "__main__":
    main()
