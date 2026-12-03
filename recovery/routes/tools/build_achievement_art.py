"""Achievement badges from approved4x3 source; import-safe production builder."""
from pathlib import Path
from PIL import Image
import argparse, hashlib, json, math, shutil

def rendered(root, scale=1):
    root=Path(root);im=Image.open(root/'art/raw/ACHIEVEMENT_BADGES.png').convert('RGBA')
    size=max(1,int(math.floor(128*scale+.5)))
    for i in range(12):
        c,r=i%4,i//4;box=(round(c*im.width/4),round(r*im.height/3),round((c+1)*im.width/4),round((r+1)*im.height/3))
        tile=im.crop(box);tile.putalpha(tile.getchannel('A').point(lambda v:0 if v<24 else v));tile=tile.resize((size,size),Image.Resampling.LANCZOS)
        yield f'ACHE{i+1:02d}',tile

def build(B):
    for name,im in rendered(B.ROOT):
        B.write(str(Path(B.MOD)/'graphics'/(name+'.png')),B.png_bytes(im))
    print('Achievements:12 drawn badges')

def install_hires(mod,scale=1.5):
    mod=Path(mod).resolve();dest=mod/'hires';dest.mkdir(exist_ok=True)
    for name,im in rendered(mod.parent,scale):
        for suffix in ('.png','.webp','.jpg','.jpeg'):
            old=dest/(name+suffix)
            if old.is_file():old.unlink()
        im.save(dest/(name+'.webp'),format='WEBP',lossless=True)
    return 12

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--root',type=Path,default=Path(__file__).resolve().parents[1]);parser.add_argument('--output',type=Path);args=parser.parse_args();root=args.root.resolve();out=(args.output or root).resolve();records=[]
    for name,im in rendered(root):
        target=out/'mod/graphics'/(name+'.png');target.parent.mkdir(parents=True,exist_ok=True);im.save(target);records.append({'file':str(target.relative_to(out)),'sha256':hashlib.sha256(target.read_bytes()).hexdigest()})
    for directory in ['web/engine/prompts','site_publish/prompts']:
        target=out/directory/'finish.png';target.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(root/'art/raw/PROMPT_FINISH.png',target);records.append({'file':str(target.relative_to(out)),'sha256':hashlib.sha256(target.read_bytes()).hexdigest()})
    report=out/'build/achievement-art.json';report.parent.mkdir(parents=True,exist_ok=True);report.write_text(json.dumps(records,indent=2));print(report)

if __name__=='__main__':main()
