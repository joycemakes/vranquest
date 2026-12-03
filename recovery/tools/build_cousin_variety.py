"""Two drawn friendly cousin billboards, imported safely by production builders."""
from pathlib import Path
from PIL import Image, ImageDraw
import argparse

SHEETS = [('COUSIN_NAVY', 'CSN2'), ('COUSIN_RUST', 'CSN3')]

def frames(root, scale=1):
    for source, prefix in SHEETS:
        sheet = Image.open(Path(root) / 'art/raw' / (source + '.png')).convert('RGBA')
        sheet.putalpha(sheet.getchannel('A').point(lambda a: 0 if a < 12 else a))
        # The approved sheets put the row gaps at435/880, slightly below exact thirds.
        # Cut in those transparent gaps so no neighbouring shoes enter the next pose.
        rows = [0, round(sheet.height*435/1254), round(sheet.height*880/1254), sheet.height]
        tiles = [sheet.crop((c*sheet.width//3, rows[r],
                            (c+1)*sheet.width//3, rows[r+1]))
                 for r in range(3) for c in range(3)]
        boxes = [tile.getchannel('A').getbbox() for tile in tiles]
        assert all(boxes), source
        # One scale for every pose preserves body size through the knock-out.
        ratio = 112 * scale / max(box[3]-box[1] for box in boxes[:3])
        for i, (tile, box) in enumerate(zip(tiles, boxes)):
            body = tile.crop(box)
            body = body.resize((max(1, round(body.width*ratio)), max(1, round(body.height*ratio))), Image.Resampling.LANCZOS)
            canvas = Image.new('RGBA', (round(128*scale), round(120*scale)))
            assert body.width <= canvas.width and body.height <= canvas.height, (source, i, body.size)
            canvas.alpha_composite(body, ((canvas.width-body.width)//2, canvas.height-body.height))
            yield prefix + chr(65+i) + '0', canvas, (64, 120)

def build(B):
    for name, im, origin in frames(B.ROOT):
        B.write(str(Path(B.MOD)/'sprites'/(name+'.png')), B.png_bytes(im, origin))

def install_hires(mod, scale=1.5):
    mod = Path(mod).resolve()
    out = mod/'hires'
    out.mkdir(exist_ok=True)
    for name, im, _ in frames(mod.parent, scale):
        im.save(out/(name+'.webp'), format='WEBP', lossless=True)
    return 18

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--root', type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    from build_pk3 import png_bytes
    for scale, folder in [(1, 'sprites'), (1.5, 'hires')]:
        out = args.output/folder
        out.mkdir(parents=True, exist_ok=True)
        for name, im, origin in frames(args.root, scale):
            if scale == 1:
                (out/(name+'.png')).write_bytes(png_bytes(im, origin))
            else:
                im.save(out/(name+'.webp'), format='WEBP', lossless=True)
    review = Image.new('RGB', (9*128, 2*144), '#30343a')
    draw = ImageDraw.Draw(review)
    for n, (name, im, _) in enumerate(frames(args.root)):
        x, y = (n%9)*128, (n//9)*144
        review.paste(im, (x, y), im)
        draw.text((x+4, y+124), name, fill='white')
    review.save(args.output/'cousin-review.png')
    print('18 standard sprites and 18 true 1.5x sprites built from raw sheets')

if __name__ == '__main__':
    main()
