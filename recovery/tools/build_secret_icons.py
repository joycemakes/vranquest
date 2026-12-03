"""Deterministic code-native 64px curio pickups. No downloaded or generated image inputs."""
from pathlib import Path
from PIL import Image, ImageDraw
import io, json, struct, zlib, hashlib

BASE = Path(__file__).resolve().parents[1]
INK = '#171422'
GOLD = '#c18a32'
LIGHT = '#ffe4a0'
SHADE = '#674323'

def canvas():
    im = Image.new('RGBA', (64, 64))
    return im, ImageDraw.Draw(im)

def prism():
    im, d = canvas()
    d.line([(6, 32), (3, 25), (9, 20)], fill=INK, width=5)
    d.line([(57, 32), (60, 25), (54, 20)], fill=INK, width=5)
    d.line([(6, 31), (4, 25), (9, 22)], fill=GOLD, width=2)
    d.line([(57, 31), (59, 25), (54, 22)], fill=LIGHT, width=2)
    for x in (8, 36):
        d.polygon([(x, 27), (x+5, 23), (x+15, 23), (x+20, 27), (x+20, 39), (x+15, 44), (x+5, 44), (x, 39)], fill=GOLD, outline=INK, width=2)
        d.polygon([(x+3, 28), (x+7, 26), (x+14, 26), (x+17, 29), (x+17, 38), (x+13, 41), (x+7, 41), (x+3, 37)], fill='#412b75')
        d.polygon([(x+3, 28), (x+11, 33), (x+3, 37)], fill='#59d7d0')
        d.polygon([(x+7, 26), (x+11, 33), (x+17, 29)], fill='#d89cf7')
        d.polygon([(x+11, 33), (x+17, 38), (x+13, 41)], fill='#f1b94c')
        d.polygon([(x+3, 37), (x+11, 33), (x+7, 41)], fill='#ca537d')
        d.line([(x+6, 27), (x+10, 28)], fill='#f8eeff', width=2)
    d.line([(28, 30), (31, 28), (35, 30)], fill=INK, width=5)
    d.line([(28, 29), (31, 27), (35, 29)], fill=LIGHT, width=2)
    return im

def boots():
    im, d = canvas()
    for x, y in ((7, 13), (31, 17)):
        d.polygon([(x+3,y), (x+18,y), (x+17,y+24), (x+24,y+31), (x+24,y+37), (x,y+37), (x,y+28), (x+4,y+23)], fill='#633e31', outline=INK, width=2)
        d.polygon([(x+6,y+3), (x+13,y+3), (x+12,y+25), (x+18,y+31), (x+3,y+31), (x+4,y+24)], fill='#a46b43')
        d.rectangle((x+3,y+1,x+18,y+6), fill='#d9b36b', outline=INK)
        d.line([(x+5,y+7),(x+15,y+7)], fill=GOLD, width=2)
        for oy in (12,17,22):
            d.line([(x+6,y+oy),(x+14,y+oy)], fill='#d7bd85', width=1)
        d.rectangle((x,y+34,x+23,y+38), fill=INK)
        d.line([(x+2,y+35),(x+21,y+35)], fill='#6bc9d9', width=2)
        d.ellipse((x+7,y+9,x+13,y+15), fill=LIGHT)
        d.ellipse((x+10,y+8,x+15,y+13), fill='#a46b43')
    return im

def thunder():
    im, d = canvas()
    d.polygon([(13,20),(46,20),(52,27),(52,52),(46,57),(13,57),(9,52),(9,27)], fill='#31516b', outline=INK, width=2)
    d.rectangle((13,25,46,52), fill='#436f8f')
    d.rectangle((14,28,18,49), fill='#639db7')
    d.rectangle((47,28,50,51), fill='#203c53')
    d.rectangle((9,18,52,25), fill=GOLD, outline=INK, width=2)
    d.line([(13,20),(47,20)], fill=LIGHT, width=2)
    d.line([(13,54),(46,54)], fill=GOLD, width=2)
    d.polygon([(32,28),(22,42),(31,42),(26,52),(42,35),(33,35),(38,28)], fill=LIGHT, outline=SHADE)
    d.line([(25,11),(22,5)], fill='#a7ecff', width=2)
    d.line([(36,10),(40,5)], fill='#a7ecff', width=2)
    d.line([(29,12),(30,6)], fill='#f3ffff', width=2)
    return im

def bell():
    im, d = canvas()
    d.ellipse((26,6,38,19), fill=GOLD, outline=INK, width=2)
    d.ellipse((30,9,34,14), fill='#386c56', outline=INK)
    d.rectangle((28,17,36,23), fill=SHADE, outline=INK)
    d.ellipse((27,48,37,59), fill=GOLD, outline=INK, width=2)
    d.polygon([(25,22),(39,22),(44,29),(46,40),(53,49),(51,53),(13,53),(11,49),(18,40),(20,29)], fill=GOLD, outline=INK, width=2)
    d.polygon([(25,25),(29,25),(24,41),(18,48),(21,34)], fill=LIGHT)
    d.polygon([(37,25),(41,30),(43,42),(49,49),(40,49),(37,40)], fill='#876027')
    d.rectangle((14,49,50,52), fill='#e9bb57', outline=INK)
    d.line([(18,50),(44,50)], fill=LIGHT)
    d.rectangle((28,29,36,37), fill='#3f9874', outline=SHADE)
    d.line([(30,30),(33,30)], fill='#b9eed1')
    return im

def png_with_origin(im):
    buffer = io.BytesIO(); im.save(buffer, 'PNG')
    data = buffer.getvalue()
    payload = b'grAb' + struct.pack('>ii', 32, 60)
    chunk = struct.pack('>I', 8) + payload + struct.pack('>I', zlib.crc32(payload) & 0xffffffff)
    return data[:33] + chunk + data[33:]



def main(mod_dir=None, review=None):
    out=Path(mod_dir or BASE/'mod')/'sprites'
    out.mkdir(parents=True,exist_ok=True)
    review=Path(review) if review else None
    report=[]
    sheet=Image.new('RGB',(800,238),'#24232d'); draw=ImageDraw.Draw(sheet)
    for index, (stem, name, make) in enumerate([
        ('PRSMA0','Prism Spectacles',prism), ('MOONA0','Moonstep Boots',boots),
        ('THCLA0','Pocket Thunderclap',thunder), ('MRBLA0','Mercy Bell',bell)
    ]):
        im=make(); content=png_with_origin(im); dest=out/(stem+'.png'); dest.write_bytes(content)
        assert all(im.getpixel(p)[3]==0 for p in ((0,0),(63,0),(0,63),(63,63)))
        preview=im.resize((192,192),Image.Resampling.NEAREST)
        sheet.paste(preview,(index*200+4,4),preview)
        draw.text((index*200+8,207),name,fill='#ffe4a0')
        report.append({'path':str(dest).replace('\\','/'),'size':[64,64],'bounds':im.getbbox(),'sha256':hashlib.sha256(content).hexdigest()})
    if review:
        sheet.save(review/'secret-icons-review.png')
    if review:
        (review/'secret-icons.json').write_text(json.dumps(report,indent=2)+'\n')
    print('Built four transparent 64px icons and review sheet')
    

def build(builder):
    main(builder.MOD)

if __name__=='__main__':
    main(BASE/'mod',BASE)
