"""Prepare the illustrated volume-one textures from the original Image PNGs."""
from pathlib import Path
from xml.etree import ElementTree
import numpy as np
from PIL import Image, ImageOps
from scipy.ndimage import gaussian_filter1d

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "art_sources/volume1"
OUT = ROOT / "assets/illustrated"
RESAMPLE = Image.Resampling.LANCZOS
HEROES = ("nerisya", "livia", "noa")
NAMED = ("roland", "marco", "gareth", "ailin")
COMMON = ("guard", "marshal", "water", "linen", "cook", "guest", "visitor", "clerk")
OBJECTS = ("cake", "throne", "well", "desk", "dummy", "rack")


def source(name):
    return Image.open(SOURCE / (name + ".png")).convert("RGBA")


def trim(image):
    alpha = image.getchannel("A")
    box = alpha.point(lambda a: 255 if a > 64 else 0).getbbox()
    if not box:
        raise ValueError("Empty cell")
    return image.crop((max(0, box[0]-2), max(0, box[1]-2),
                       min(image.width, box[2]+2), min(image.height, box[3]+2)))


def cuts(projection, count):
    """Find gutters near regular grid boundaries without cutting off hair or feet."""
    size = len(projection)
    step = size / count
    density = gaussian_filter1d(projection.astype(float), 2)
    boundaries = [0]
    for index in range(1, count):
        center = index * step
        span = np.arange(int(center-step*.28), int(center+step*.28))
        score = density[span] + np.abs(span-center) / step * .05
        boundaries.append(int(span[np.argmin(score)]))
    return boundaries + [size]


def cells(name, cols, rows):
    sheet = source(name)
    mask = np.asarray(sheet.getchannel("A")) > 64
    ys = cuts(mask.sum(axis=1), rows)
    for top, bottom in zip(ys, ys[1:]):
        xs = cuts(mask[top:bottom].sum(axis=0), cols)
        for left, right in zip(xs, xs[1:]):
            yield trim(sheet.crop((left, top, right, bottom)))


def save(image, name, max_size=None):
    if max_size:
        image.thumbnail(max_size, RESAMPLE)
    image.save(OUT / (name + ".webp"), quality=93, method=4)


def standing(name, image):
    image = trim(image)
    # Frame the head independently of the figure's dress width.
    side = int(image.height*.31)
    x = image.width//2 - side//2
    head = image.crop((x, 0, x+side, side))
    save(head.resize((256,256), RESAMPLE), name+"_face")
    save(image, name+"_stand", (800,1152))


def walking(name):
    frames = list(cells(name+"_walk", 3, 4))
    atlas = Image.new("RGBA", (192*3, 224*4))
    for index, frame in enumerate(frames):
        frame = ImageOps.contain(frame, (186,214), RESAMPLE)
        x = (index%3)*192 + (192-frame.width)//2
        y = (index//3+1)*224 - 4 - frame.height
        atlas.alpha_composite(frame, (x,y))
    atlas.save(ROOT / "assets/characters" / (name+".webp"), quality=94, method=4)


def world_textures():
    # Legacy fixtures store collision and interaction rectangles in texture pixels.
    # Keep their authored canvas sizes and ground the new silhouettes at the base.
    aliases = {"palace_hall":"gate_palace", "barrack":"gate_knights",
               "school":"gate_orphanage", "residence":"gate_courtyard"}
    root = OUT / "world"
    root.mkdir(exist_ok=True)
    for name in ("bed bookcase table clothes lantern flowers wash rug "
                 "desk throne dummy rack cedar elm fountain gate_palace gate_knights "
                 "gate_orphanage gate_courtyard palace_hall barrack school residence "
                 "rocker bench banner column seedbed board crate hay horse medical privy stove screen target bath climber planter pond").split():
        old = ElementTree.parse(ROOT / "world/art" / (name+".svg")).getroot()
        size = (int(old.get("width")), int(old.get("height")))
        sprite = Image.open(OUT / (aliases.get(name,name)+".webp")).convert("RGBA")
        canvas = Image.new("RGBA", size)
        sprite = ImageOps.contain(sprite,size,RESAMPLE)
        canvas.alpha_composite(sprite, ((size[0]-sprite.width)//2,size[1]-sprite.height))
        canvas.save(root / (name+".webp"), lossless=True)
    tile_sheet = source("tiles").convert("RGB")
    for i,name in enumerate("grass meadow paving sand slate brick oak wood wall".split()):
        col,row = i%3,i//3
        tile = tile_sheet.crop((col*tile_sheet.width//3+3,row*tile_sheet.height//3+3,
                                (col+1)*tile_sheet.width//3-3,(row+1)*tile_sheet.height//3-3))
        old = ElementTree.parse(ROOT / "world/art" / (name+".svg")).getroot()
        size = (int(old.get("width")),int(old.get("height")))
        size = (size[0]*3, size[1]*3)
        half = tile.resize((size[0]//2,size[1]//2),RESAMPLE)
        tiled = Image.new("RGB", size)
        tiled.paste(half,(0,0))
        tiled.paste(ImageOps.mirror(half),(half.width,0))
        tiled.paste(ImageOps.flip(tiled.crop((0,0,size[0],half.height))),(0,half.height))
        tiled.save(root / (name+".webp"), quality=94)


def main():
    OUT.mkdir(exist_ok=True)
    for name in HEROES:
        standing(name, source(name))
        walking(name)
    walking("queen")
    for name in ("queen", "nerisya_sad", "livia_smile", "noa_smile", "nerisya_shy", "noa_confused",
                 "ailin_relief", "marco_stern", "gareth_respect", "roland_worried"):
        standing(name, source(name))
    for name, pose in zip(NAMED, cells("people", 4, 1)):
        standing(name, pose)
    for group, names, cols, rows in (("named_map",NAMED,4,1), ("common",COMMON,4,2),
                                    ("objects",OBJECTS,3,2)):
        for name, image in zip(names, cells(group,cols,rows)):
            save(image, name, (480,480))
    for group, names, cols, rows in (
        ("attack_sprites","noa_strike noa_hit gareth_guard",3,1),
        ("story_props","kite gift air terminal ribbon ledger",3,2),
        ("village_props","board crate hay horse medical privy stove screen target",3,3),
        ("garden_props","bath climber planter pond",3,2),
        ("decor","rocker bench banner column seedbed canal laundry clock lectern",3,3),
        ("furnish","bed bookcase table clothes lantern flowers wash rug basket",3,3),
        ("facades","gate_palace gate_knights gate_orphanage gate_courtyard",2,2),
        ("trees","deciduous cedar elm fountain",2,2),
        ("extras","caretaker courier merchant stranger orphan dog",3,2),
        ("court_faces","guard_face marshal_face water_face linen_face cook_face guest_face visitor_face clerk_face",4,2),
        ("market_faces","merchant_face stranger_face orphan_face",3,1),
    ):
        for name, image in zip(names.split(), cells(group, cols, rows)):
            save(image, name, (512,512))
    save(trim(source("divider")), "divider", (768,128))
    save(trim(source("spark")), "spark", (256,128))
    for name in ("title","garden","hall","suite","yard","well_land","office","house","gallery","corridor","sickroom","quarters","private_room"):
        save(source(name).convert("RGB"), name)

    world_textures()


if __name__ == "__main__":
    main()
