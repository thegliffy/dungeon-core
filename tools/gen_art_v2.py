#!/usr/bin/env python3
"""Generate v2 art for Dungeon Core: tiles 96, icons 64, tokens 40, ui 192.

Draws at low logical resolution and upscales with NEAREST so every asset is
crisp pixel art on one shared palette. Re-runnable and deterministic (seeded
per name). Output goes to a staging dir; swap into art/ when approved.

v2b: after vision review — quieter stone, solid plates under emblems, thicker
linework, bigger core/UI gems, redrawn spike/net/glyph, larger token figures.
"""
import os
import random
from PIL import Image, ImageDraw

SCALE = 4

P = {
    '.':  None,
    '#':  (13, 11, 16),
    '1':  (28, 26, 36),
    '2':  (42, 39, 51),
    '3':  (58, 54, 70),
    '4':  (77, 72, 96),
    '5':  (97, 91, 120),
    't':  (201, 168, 106),
    'd':  (138, 111, 63),
    'T':  (232, 207, 154),
    'w':  (107, 74, 47),
    'p':  (123, 63, 191),
    'P':  (181, 123, 238),
    'q':  (74, 36, 112),
    'Q':  (217, 184, 255),
    'm':  (110, 36, 48),
    'r':  (194, 59, 59),
    'g':  (79, 191, 79),
    'G':  (46, 125, 50),
    'l':  (143, 232, 143),
    'o':  (90, 160, 44),
    'O':  (59, 107, 28),
    'b':  (59, 107, 194),
    'B':  (36, 67, 126),
    'n':  (122, 163, 232),
    'k':  (232, 224, 204),
    'K':  (176, 168, 144),
    'y':  (232, 184, 74),
    'e':  (255, 140, 66),
    's':  (154, 164, 184),
    'S':  (92, 100, 120),
    'f':  (224, 176, 136),
    'c':  (79, 216, 216),
    'h':  (255, 255, 255),
}


def px(img, x, y, ch):
    col = P.get(ch)
    if col:
        img.putpixel((x, y), col)


def upscale(img, factor):
    return img.resize((img.width * factor, img.height * factor), Image.NEAREST)


def save(logical, path, factor=SCALE):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    upscale(logical, factor).save(path)


def stamp(img, grid, ox, oy):
    for gy, row in enumerate(grid):
        for gx, ch in enumerate(row):
            px(img, gx + ox, gy + oy, ch)


def plate(img, cx, cy, r, fill='1', ring='d'):
    """Solid dark backing plate so emblems never fight the stone noise."""
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            d2 = dx * dx + dy * dy
            if d2 <= (r - 1) * (r - 1):
                px(img, cx + dx, cy + dy, fill)
            elif d2 <= r * r:
                px(img, cx + dx, cy + dy, ring)


# ---------------------------------------------------------------- tiles
def stone_base(size=24, seed='', base='3', lite='4', dark='2', noise=0.07):
    rnd = random.Random(hash(seed) % 100000)
    img = Image.new('RGBA', (size, size), P[base])
    for y in range(size):
        for x in range(size):
            r = rnd.random()
            if r > 1 - noise:
                px(img, x, y, lite)
            elif r < noise * 0.7:
                px(img, x, y, dark)
    return img


def tile_flagstone(seed):
    """24x24 flagstones with mortar lines and mild block tonal variation."""
    img = stone_base(24, seed, noise=0.05)
    rnd = random.Random(hash(seed) % 100000 + 7)
    for y in range(24):
        for x in range(24):
            vx = (x % 12 == 0) if (y % 16) < 8 else (x % 12 == 6)
            hy = (y % 8 == 0)
            if vx or hy:
                px(img, x, y, '1')
    for by in range(3):
        ox = 0 if (by % 2 == 0) else 6
        for bx in range(-1, 3):
            tone = rnd.choice([None, '4', '2'])
            if not tone:
                continue
            x0, y0 = bx * 12 + ox, by * 8
            for y in range(y0 + 1, min(y0 + 8, 24)):
                for x in range(x0 + 1, min(x0 + 11, 24)):
                    if rnd.random() > 0.55:
                        px(img, x, y, tone)
    return img


def tile_empty():
    img = stone_base(24, 'empty', base='2', lite='3', dark='1', noise=0.09)
    for (cx, cy) in [(5, 6), (17, 4), (9, 18), (20, 15)]:
        px(img, cx, cy, '1')
        px(img, cx + 1, cy + 1, '1')
    for i in range(24):
        px(img, i, 0, '#'); px(img, i, 23, '#')
        px(img, 0, i, '#'); px(img, 23, i, '#')
    return img


def tile_hallway():
    img = tile_flagstone('hall')
    # distinct worn flagstone route: solid lighter band, clearly above empty
    for y in range(24):
        for x in range(7, 17):
            px(img, x, y, '5')
    # mortar seams across the path so it reads as paving, not a glow
    for y in range(0, 24, 6):
        for x in range(7, 17):
            px(img, x, y, '3')
    # dark kerb stones framing the corridor
    for y in range(24):
        px(img, 6, y, '1'); px(img, 17, y, '1')
    return img


def tile_room():
    img = tile_flagstone('room')
    # tan trim border
    for i in range(1, 23):
        px(img, i, 1, 'd'); px(img, i, 22, 'd')
        px(img, 1, i, 'd'); px(img, 22, i, 'd')
        px(img, i, 2, 't'); px(img, i, 21, 't')
        px(img, 2, i, 't'); px(img, 21, i, 't')
    # big solid maroon rug with gold center
    for dy in range(-6, 7):
        for dx in range(-6, 7):
            if abs(dx) + abs(dy) <= 6:
                px(img, 12 + dx, 12 + dy, 'm')
            elif abs(dx) + abs(dy) <= 7:
                px(img, 12 + dx, 12 + dy, 'd')
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            if abs(dx) + abs(dy) <= 2:
                px(img, 12 + dx, 12 + dy, 'r')
    px(img, 12, 12, 'y')
    return img


def tile_entrance():
    img = stone_base(24, 'ent', noise=0.05)
    # wall with thick arched door
    for y in range(24):
        for x in range(24):
            if 5 <= x <= 18 and 3 <= y <= 22:
                px(img, x, y, 't')
    for y in range(24):
        for x in range(24):
            if 8 <= x <= 15:
                arch_top = 13 - int(max(0, (7 - abs(x - 11.5))) ** 0.5 * 2.6)
                if y >= max(arch_top, 6) and y <= 21:
                    px(img, x, y, '#')
    # gold keystone + threshold light
    stamp(img, ['TTT', 'TTT'], 11, 2)
    for x in range(8, 16):
        px(img, x, 22, 'y')
    return img


def tile_stairs():
    img = stone_base(24, 'stairs', noise=0.04)
    for i, y0 in enumerate(range(2, 22, 4)):
        shade = ['5', '4', '3', '2', '1'][i]
        for y in range(y0, min(y0 + 4, 22)):
            for x in range(3, 21):
                px(img, x, y, shade)
        for x in range(3, 21):
            px(img, x, y0, 'k' if i < 2 else 's')
            px(img, x, min(y0 + 3, 21), '#')
    for y in range(24):
        px(img, 0, y, '2'); px(img, 1, y, '1')
        px(img, 22, y, '2'); px(img, 23, y, '1')
    return img


def tile_landing():
    img = tile_flagstone('land')
    # solid platform with FAT carved down arrow (gold on near-black)
    plate(img, 12, 12, 9, fill='#', ring='t')
    for y in range(5, 16):
        px(img, 10, y, 'y'); px(img, 11, y, 'y')
        px(img, 12, y, 'y'); px(img, 13, y, 'y')
    for i in range(5):
        for x in range(11 - i, 14 + i):
            px(img, x, 12 + i, 'y')
    return img


def tile_boss():
    img = stone_base(24, 'boss', base='2', lite='3', dark='1', noise=0.05)
    for y in range(24):
        for x in range(24):
            if (x + y // 2) % 8 == 0 or (y + x // 2) % 8 == 0:
                px(img, x, y, '#')
    # lava cracks
    for (sx, sy, path) in [(3, 3, [(0, 0), (1, 1), (2, 1), (3, 2), (4, 5), (3, 6), (2, 8)]),
                            (18, 2, [(0, 0), (-1, 2), (-1, 4), (0, 6), (1, 8)]),
                            (6, 18, [(0, 0), (2, 1), (4, 0), (6, 1), (8, 2)])]:
        for (dx, dy) in path:
            px(img, sx + dx, sy + dy, 'm')
    # solid emblem plate + fat double diamond
    plate(img, 12, 12, 8, fill='#', ring='d')
    for dy in range(-6, 7):
        for dx in range(-6, 7):
            s = abs(dx) + abs(dy)
            if s in (6, 5):
                px(img, 12 + dx, 12 + dy, 't')
            elif s in (3, 2):
                px(img, 12 + dx, 12 + dy, 'r')
    px(img, 12, 12, 'e')
    px(img, 11, 10, 'k'); px(img, 13, 10, 'k')
    return img


def tile_core():
    img = stone_base(24, 'core', noise=0.05)
    # pedestal
    for y in range(16, 22):
        w = 3 + (y - 16)
        for x in range(12 - w, 12 + w):
            px(img, x, y, '4' if y < 20 else '3')
        px(img, 12 - w, y, '2'); px(img, 12 + w - 1, y, '2')
    # glow ring behind gem
    plate(img, 12, 10, 9, fill='q', ring='p')
    # big gem
    gem = [
        '.....QQ......',
        '....QQPQQ....',
        '...QQPPPQQ...',
        '..QQPpPpPQQ..',
        '.QQPpppppPQQ.',
        'QQPpppQpppPQQ',
        'QQPpppQpppPQQ',
        '.QQPpppppPQQ.',
        '..QQPpPpPQQ..',
        '...QQPPPQQ...',
        '....QQPQQ....',
        '.....QQQ.....',
    ]
    stamp(img, gem, 6, 3)
    return img


# ---------------------------------------------------------------- icons
def icon_frame(inner_grid):
    """16x16 badge: tan-edged slate frame, solid dark center."""
    img = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
    for y in range(16):
        for x in range(16):
            corner = (x < 2 or x > 13) and (y < 2 or y > 13)
            edge = x == 0 or y == 0 or x == 15 or y == 15
            near = x == 1 or y == 1 or x == 14 or y == 14
            if corner and (edge or near):
                continue
            if edge:
                px(img, x, y, 'd')
            elif near:
                px(img, x, y, 't')
            else:
                px(img, x, y, '1')
    stamp(img, inner_grid, 2, 2)
    return img


ICONS = {
    'spike': [
        '............',
        '.....s......',
        '....sss.....',
        '....shs.....',
        '...ssSss....',
        '..s..s..s...',
        '..s.sss.s...',
        '.s..shs..s..',
        '.s.sssss.s..',
        's...shs...s.',
        'ssssssssssss',
        '............',
    ],
    'net': [
        '............',
        '.t..t..t..t.',
        '..#.#..#.#..',
        '.t..t..t..t.',
        '..#.#..#.#..',
        '.t..t..t..t.',
        '..#.#..#.#..',
        '.t..t..t..t.',
        '..#.#..#.#..',
        '.t..t..t..t.',
        '............',
        '............',
    ],
    'glyph': [
        '..cccccccc..',
        '.cc......cc.',
        'cc...yy...cc',
        'cc..yyyy..cc',
        'cc..yccy..cc',
        'c...yccy...c',
        'c...yyyy...c',
        'c....cc....c',
        'cc..cccc..cc',
        'cc.cchcc.cc.',
        '.cc.cc.cc...',
        '..cccccc....',
    ],
    'slime': [
        '............',
        '....gggg....',
        '..gglggggg..',
        '.gglggggggg.',
        '.ggkkgggkkg.',
        'gggkkgggkkgg',
        'gggggggggggg',
        'gggggggggggg',
        'gGgggggggGgg',
        '.GGggggggGG.',
        '..GGGGGGGG..',
        '.#..#..#..#.',
    ],
    'skeleton': [
        '..kkkkkkkk..',
        '.kkkkkkkkkk.',
        '.k##kkkk##k.',
        '.k##kkkk##k.',
        '.kkkk##kkkkk',
        '..kkkkkkkk..',
        '..k#k#k#k#..',
        '...kkkkkk...',
        '.kk..kk..kk.',
        '..kk.kk.kk..',
        '...kkkkkk...',
        '..kk..kk..kk',
    ],
    'goblin': [
        '..o......o..',
        '.oo.ooolo.oo',
        '.ooooooooooo',
        'oo##oooo##oo',
        'oo##oooo##oo',
        'oooooooooooo',
        'ooooo##ooooo',
        'oooo####oooo',
        '.ooooooooo..',
        '..oooooooo..',
        '...oOooOo...',
        '............',
    ],
    'golem': [
        '..55555555..',
        '.5555555555.',
        '.55ee55ee55.',
        '.55ee55ee55.',
        '.5555555555.',
        '..55555555..',
        '.554555555 5',
        '.5555##5555.',
        '.555####555.',
        '.5555##5555.',
        '.4444444444.',
        '.44.4444.44.',
    ],
    'warden': [
        '.....rr.....',
        '....rrrr....',
        '...rrrrrr...',
        '..rrrrrrrr..',
        '..hh####hh..',
        '..h####h##..',
        '..hhhhhhhh..',
        '...hmmmmh...',
        '..hhmmmhhh..',
        '..h.mmm..h..',
        '..y.mm.yy...',
        '............',
    ],
}


# ---------------------------------------------------------------- tokens
def token_frame(inner_grid):
    """20x20 round badge: white rim, dark solid interior, big figure."""
    img = Image.new('RGBA', (20, 20), (0, 0, 0, 0))
    cx = cy = 9.5
    for y in range(20):
        for x in range(20):
            d2 = (x - cx) ** 2 + (y - cy) ** 2
            if d2 <= 90:
                px(img, x, y, 'h')
            elif d2 <= 74:
                px(img, x, y, '1')
    stamp(img, inner_grid, 3, 3)
    return img


TOKENS = {
    # 14x14 chibi adventurers, big heads, class color dominant
    'warrior': [
        '.....ss.....',
        '....sbb s....',
        '...sbbbbS...',
        '...sbbbbS...',
        '...ffffffff.',
        '...f#ff#f...',
        '....ffff....',
        '..bbbbbbbb..',
        '.bbbb44bbbb.',
        '.sb.bbbb.bs.',
        '....bbbb....',
        '....b..b....',
        '...BB..BB...',
        '............',
    ],
    'mage': [
        '......p.....',
        '.....ppp....',
        '.....ppp....',
        '....ppppp...',
        '...ppppppp..',
        '..ppppppppp.',
        '..ffffffff..',
        '..f#ff#ff...',
        '...sffff..c.',
        '....ff....c.',
        '...ppppp..c.',
        '..ppppppp.y.',
        '..ppppppp...',
        '...p...p....',
    ],
    'rogue': [
        '....wwww....',
        '...wwwwww...',
        '..wwwwwwww..',
        '..w##ff##w..',
        '..w.ffff.w..',
        '..s.ffff.s..',
        '..sdddddds..',
        '.dddd33dddd.',
        '.s.dddddd.s.',
        '.s.dd..dd.s.',
        '....dddd....',
        '....d..d....',
        '...ww..ww...',
        '............',
    ],
}


def ui_icon():
    img = Image.new('RGBA', (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, 47, 47], radius=10, fill=(20, 14, 32, 255),
                        outline=P['P'], width=2)
    d.rounded_rectangle([3, 3, 44, 44], radius=8, outline=P['q'], width=1)
    # glow behind
    for dy in range(-14, 15):
        for dx in range(-14, 15):
            d2 = dx * dx + dy * dy
            if d2 <= 196:
                px(img, 24 + dx, 23 + dy, 'q')
            elif d2 <= 240:
                px(img, 24 + dx, 23 + dy, 'p')
    gem = [
        '......QQQ......',
        '.....QQPQQ.....',
        '....QQPPPQQ....',
        '...QQPpPpPQQ...',
        '..QQPpppppPQQ..',
        '.QQPpppQpppPQQ.',
        'QQPpppQQQpppPQQ',
        'QQPpppQQQpppPQQ',
        '.QQPpppQpppPQQ.',
        '..QQPpppppPQQ..',
        '...QQPpPpPQQ...',
        '....QQPPPQQ....',
        '.....QQPQQ.....',
        '......QQQ......',
    ]
    stamp(img, gem, 17, 17)
    return img


def main():
    out = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'art_new'))
    tiles = {
        'empty': tile_empty(), 'hallway': tile_hallway(), 'room': tile_room(),
        'entrance': tile_entrance(), 'stairs': tile_stairs(),
        'landing': tile_landing(), 'boss': tile_boss(), 'core': tile_core(),
    }
    for name, g in tiles.items():
        save(g, f'{out}/tiles/{name}.png')
    for name, grid in ICONS.items():
        save(icon_frame(grid), f'{out}/icons/{name}.png')
    for name, grid in TOKENS.items():
        save(token_frame(grid), f'{out}/tokens/{name}.png', factor=2)
    save(ui_icon(), f'{out}/ui/icon.png')
    print('wrote', out)


if __name__ == '__main__':
    main()
