#!/usr/bin/env python3
"""Generate swappable placeholder art for Dungeon Core v0."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1] / "art"
TILE = 96


def new(size, color):
    return Image.new("RGBA", (size, size), color)


def save(img, rel):
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)


def tile_base(fill, edge):
    img = new(TILE, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((4, 4, 91, 91), 10, fill=fill, outline=edge, width=4)
    return img, d


def hallway():
    img, d = tile_base((92, 78, 64, 255), (48, 38, 32, 255))
    d.rectangle((40, 12, 56, 84), fill=(168, 148, 118, 255))
    d.rectangle((12, 40, 84, 56), fill=(148, 128, 100, 255))
    save(img, "tiles/hallway.png")


def room():
    img, d = tile_base((62, 92, 74, 255), (28, 48, 36, 255))
    d.ellipse((22, 22, 74, 74), outline=(210, 196, 150, 255), width=3)
    d.rectangle((14, 14, 26, 26), fill=(40, 58, 46, 255))
    d.rectangle((70, 14, 82, 26), fill=(40, 58, 46, 255))
    d.rectangle((14, 70, 26, 82), fill=(40, 58, 46, 255))
    d.rectangle((70, 70, 82, 82), fill=(40, 58, 46, 255))
    save(img, "tiles/room.png")


def boss():
    img, d = tile_base((112, 42, 52, 255), (64, 18, 28, 255))
    d.ellipse((24, 24, 72, 72), fill=(168, 64, 72, 255), outline=(255, 214, 160, 255), width=3)
    d.polygon([(48, 30), (58, 48), (48, 66), (38, 48)], fill=(255, 220, 170, 255))
    save(img, "tiles/boss.png")


def core():
    img, d = tile_base((58, 36, 86, 255), (32, 18, 52, 255))
    d.polygon([(48, 16), (74, 40), (64, 78), (32, 78), (22, 40)], fill=(186, 120, 255, 255), outline=(255, 236, 255, 255))
    d.polygon([(48, 28), (60, 42), (48, 68), (36, 42)], fill=(244, 220, 255, 255))
    save(img, "tiles/core.png")


def entrance():
    img, d = tile_base((54, 68, 92, 255), (24, 32, 52, 255))
    d.arc((22, 18, 74, 78), 200, 340, fill=(232, 214, 170, 255), width=5)
    d.rectangle((30, 46, 66, 80), fill=(28, 24, 36, 255), outline=(232, 214, 170, 255), width=3)
    save(img, "tiles/entrance.png")


def stairs():
    img, d = tile_base((70, 78, 70, 255), (32, 40, 36, 255))
    for i, y in enumerate((28, 42, 56, 70)):
        inset = 10 + i * 4
        d.rectangle((inset, y, 96 - inset, y + 10), fill=(214, 206, 180, 255), outline=(60, 52, 44, 255))
    save(img, "tiles/stairs.png")


def landing():
    img, d = tile_base((54, 68, 92, 255), (24, 32, 52, 255))
    d.polygon([(48, 62), (30, 40), (40, 40), (40, 24), (56, 24), (56, 40), (66, 40)], fill=(232, 214, 170, 255))
    save(img, "tiles/landing.png")


def empty():
    img = new(TILE, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((6, 6, 89, 89), 8, outline=(92, 80, 104, 180), width=2)
    save(img, "tiles/empty.png")


def spike():
    img = new(64, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for x in (8, 26, 44):
        d.polygon([(x, 52), (x + 8, 12), (x + 16, 52)], fill=(220, 224, 232, 255), outline=(60, 64, 78, 255))
    save(img, "icons/spike.png")


def net():
    img = new(64, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((6, 6, 58, 58), outline=(212, 176, 96, 255), width=4)
    for i in range(14, 54, 10):
        d.line((10, i, 54, i), fill=(232, 208, 140, 255), width=2)
        d.line((i, 10, i, 54), fill=(232, 208, 140, 255), width=2)
    save(img, "icons/net.png")


def glyph():
    img = new(64, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((8, 8, 56, 56), outline=(120, 230, 230, 255), width=4)
    d.polygon([(32, 14), (46, 44), (18, 44)], outline=(190, 255, 255, 255))
    d.line((32, 22, 32, 40), fill=(230, 255, 255, 255), width=3)
    save(img, "icons/glyph.png")


def slime():
    img = new(64, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((8, 20, 56, 56), fill=(88, 196, 96, 255), outline=(24, 72, 36, 255), width=3)
    d.ellipse((18, 12, 46, 36), fill=(120, 220, 110, 255), outline=(24, 72, 36, 255), width=3)
    d.ellipse((22, 22, 28, 28), fill=(20, 40, 24, 255))
    d.ellipse((36, 22, 42, 28), fill=(20, 40, 24, 255))
    save(img, "icons/slime.png")


def skeleton():
    img = new(64, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((16, 8, 48, 40), fill=(236, 230, 214, 255), outline=(70, 64, 58, 255), width=3)
    d.ellipse((24, 18, 30, 26), fill=(40, 36, 32, 255))
    d.ellipse((34, 18, 40, 26), fill=(40, 36, 32, 255))
    d.arc((26, 24, 38, 34), 20, 160, fill=(40, 36, 32, 255), width=2)
    d.line((32, 40, 32, 56), fill=(236, 230, 214, 255), width=4)
    d.line((20, 46, 44, 46), fill=(236, 230, 214, 255), width=4)
    save(img, "icons/skeleton.png")


def goblin():
    img = new(64, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(8, 28), (18, 10), (28, 24)], fill=(92, 150, 64, 255))
    d.polygon([(56, 28), (46, 10), (36, 24)], fill=(92, 150, 64, 255))
    d.ellipse((12, 20, 52, 56), fill=(118, 176, 72, 255), outline=(36, 64, 24, 255), width=3)
    d.ellipse((22, 30, 28, 38), fill=(20, 24, 16, 255))
    d.ellipse((36, 30, 42, 38), fill=(20, 24, 16, 255))
    d.polygon([(32, 40), (28, 48), (36, 48)], fill=(40, 48, 24, 255))
    save(img, "icons/goblin.png")


def golem():
    img = new(64, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((14, 8, 50, 28), 4, fill=(150, 154, 162, 255), outline=(50, 52, 60, 255), width=3)
    d.rounded_rectangle((10, 30, 54, 58), 4, fill=(128, 132, 142, 255), outline=(50, 52, 60, 255), width=3)
    d.rectangle((22, 16, 28, 22), fill=(255, 196, 80, 255))
    d.rectangle((36, 16, 42, 22), fill=(255, 196, 80, 255))
    save(img, "icons/golem.png")


def warden():
    img = new(64, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((16, 8, 48, 36), 6, fill=(72, 78, 96, 255), outline=(230, 210, 160, 255), width=3)
    d.rectangle((20, 22, 44, 30), fill=(20, 22, 32, 255))
    d.polygon([(32, 4), (44, 14), (20, 14)], fill=(180, 48, 58, 255))
    d.rounded_rectangle((22, 36, 42, 58), 3, fill=(90, 42, 52, 255), outline=(230, 210, 160, 255), width=2)
    save(img, "icons/warden.png")


def token(letter, fill, rel):
    img = new(40, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((2, 2, 38, 38), fill=fill, outline=(255, 255, 255, 255), width=3)
    font = ImageFont.truetype(str(ROOT / "fonts" / "DejaVuSans-Bold.ttf"), 18)
    box = d.textbbox((0, 0), letter, font=font)
    tw, th = box[2] - box[0], box[3] - box[1]
    d.text(((40 - tw) / 2 - box[0], (40 - th) / 2 - box[1]), letter, font=font, fill=(255, 255, 255, 255))
    save(img, rel)


def icon():
    img = new(192, (22, 16, 32, 255))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((16, 16, 176, 176), 28, fill=(58, 36, 86, 255), outline=(186, 120, 255, 255), width=8)
    d.polygon([(96, 36), (148, 84), (128, 156), (64, 156), (44, 84)], fill=(186, 120, 255, 255), outline=(255, 236, 255, 255))
    d.polygon([(96, 58), (120, 86), (96, 140), (72, 86)], fill=(244, 220, 255, 255))
    save(img, "ui/icon.png")


def main():
    hallway()
    room()
    boss()
    core()
    entrance()
    stairs()
    landing()
    empty()
    spike()
    net()
    glyph()
    slime()
    skeleton()
    goblin()
    golem()
    warden()
    token("W", (48, 110, 190, 255), "tokens/warrior.png")
    token("M", (150, 80, 190, 255), "tokens/mage.png")
    token("R", (196, 120, 48, 255), "tokens/rogue.png")
    icon()
    print("art written to", ROOT)


if __name__ == "__main__":
    main()
