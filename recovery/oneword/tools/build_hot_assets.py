"""dev28: the VranChat hotline's pictures (batch 25, drawn 3 Dec 2026), cut from art/raw on magenta into the pk3.
Called by tools/build_pk3.py after the other art (one line, see dev28/MERGE.md); also runs on its own:

    python -I tools/build_hot_assets.py [mod folder]

  UI_HOTLINE_PHONE  -> graphics/HOTPHONE.png   the call card's handset (the face and name are drawn into its screen)
  UI_SOMMER_EMBLEM  -> graphics/HOTSOMR.png    Sommer's card (she is never drawn as a person)
  JEFF_FACE         -> graphics/HOTJEF0.png, HOTJEF1.png   Jeff on the phone (listening, talking)
  FX_AIRHORN        -> sprites/HOTAA0..D0      the air horn's blast (VrkHotHorn)
  AUDREY_CLIPBOARD  -> sprites/AUCLA1..A8      Audrey asking this week's question (VrkHotAudrey)
  JAKE_SOUNDBOARD_PRESS -> sprites/P3JKO1..O8  Jake pressing the soundboard during a call
A picture that is not in art/raw is simply skipped; the game falls back to the stand-ins it had before.
The source PNGs are never changed.
"""
import os, sys, io, struct, zlib
from PIL import Image
import numpy as np

T = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(T)
RAW = os.path.join(ROOT, 'art', 'raw')


def png_bytes(img, grab=None):
    buf = io.BytesIO(); img.save(buf, 'PNG', optimize=True); data = buf.getvalue()
    if grab is None: return data
    body = b'grAb' + struct.pack('>ii', int(round(grab[0])), int(round(grab[1])))
    chunk = struct.pack('>I', 8) + body + struct.pack('>I', zlib.crc32(body) & 0xffffffff)
    e = 8 + 4 + 4 + 13 + 4
    return data[:e] + chunk + data[e:]


def keyed(path):
    """the picture with its magenta background made transparent (and the pink fringe round the drawing)"""
    a = np.array(Image.open(path).convert('RGBA')).astype(np.int16)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    bg = (r > 200) & (b > 200) & (g < 80)
    fringe = (r > 150) & (b > 150) & (g < 110) & (np.abs(r - b) < 70)
    # anti-aliased edges mixed with the magenta: only next to the background (so purple inside a drawing stays)
    near = bg.copy()
    for dy in (-2, -1, 0, 1, 2):
        for dx in (-2, -1, 0, 1, 2):
            near |= np.roll(np.roll(bg, dy, 0), dx, 1)
    fringe |= near & (r > 120) & (b > 100) & (g < np.minimum(r, b) - 55)
    a[..., 3] = np.where(bg | fringe, 0, 255)
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def trim(im):
    bb = im.getchannel('A').point(lambda v: 255 if v > 0 else 0).getbbox()
    return im.crop(bb) if bb else im


def cells(im, cols, rows):
    w, h = im.size
    out = []
    for j in range(rows):
        for i in range(cols):
            out.append(trim(im.crop((i * w // cols, j * h // rows, (i + 1) * w // cols, (j + 1) * h // rows))))
    return out


def fit_h(im, h):
    out = im.resize((max(1, round(im.width * h / im.height)), h), Image.LANCZOS)
    a = out.getchannel('A').point(lambda v: 255 if v > 127 else 0)
    out.putalpha(a)
    return out


def fit_box(im, s):
    k = s / max(im.size)
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)


def write(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as f: f.write(data)


def main(mod):
    made = []
    def src(n):
        p = os.path.join(RAW, n + '.png')
        return p if os.path.exists(p) else None
    p = src('UI_HOTLINE_PHONE')
    if p:
        im = fit_h(trim(keyed(p)), 480)
        write(os.path.join(mod, 'graphics', 'HOTPHONE.png'), png_bytes(im)); made.append('HOTPHONE')
    p = src('UI_SOMMER_EMBLEM')
    if p:
        im = fit_box(trim(keyed(p)), 192)
        write(os.path.join(mod, 'graphics', 'HOTSOMR.png'), png_bytes(im)); made.append('HOTSOMR')
    p = src('JEFF_FACE')
    if p:
        for k, c in enumerate(cells(keyed(p), 2, 1)):
            write(os.path.join(mod, 'graphics', f'HOTJEF{k}.png'), png_bytes(fit_box(c, 192))); made.append(f'HOTJEF{k}')
    p = src('FX_AIRHORN')
    if p:
        for k, c in enumerate(cells(keyed(p), 4, 1)):
            c = fit_box(c, 96)
            write(os.path.join(mod, 'sprites', f'HOTA{chr(65 + k)}0.png'), png_bytes(c, (c.width / 2, c.height / 2))); made.append(f'HOTA{chr(65 + k)}0')
    p = src('AUDREY_CLIPBOARD')
    if p:
        for k, c in enumerate(cells(keyed(p), 4, 2)):
            c = fit_h(c, 112)
            write(os.path.join(mod, 'sprites', f'AUCLA{k + 1}.png'), png_bytes(c, (c.width / 2, c.height))); made.append(f'AUCLA{k + 1}')
    # The front, left, back and right views are in the same rotation order as P3JK.
    sheet = keyed(os.path.join(RAW, 'JAKE_SOUNDBOARD_PRESS.png'))
    for rotation, cell in enumerate(cells(sheet, 4, 2), start=1):
        pose = fit_h(cell, 112)
        feet = pose.getchannel('A').crop((0, pose.height - 8, pose.width, pose.height)).getbbox()
        name = f'P3JKO{rotation}'
        write(os.path.join(mod, 'sprites', name + '.png'),
              png_bytes(pose, ((feet[0] + feet[2]) / 2, pose.height)))
        made.append(name)
    print('hotline pictures: ' + (' '.join(made) if made else 'none found in art/raw (stand-ins stay)'))
    return made


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'mod'))
