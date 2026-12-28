"""Draw the original white interface glyphs as 32x32 TGA files. The add-on tints them with theme colours."""
import math
from pathlib import Path
import struct

OUT = Path(__file__).resolve().parents[1]/'addon'/'ForeverNexus'/'Media'


def circle(x, y, r):
    return lambda a, b: math.hypot(a-x, b-y) - r


def polygon(*p):
    def inside(a, b):
        hit = False
        for (x1, y1), (x2, y2) in zip(p, p[1:]+p[:1]):
            if (y1 > b) != (y2 > b) and a < (x2-x1)*(b-y1)/(y2-y1)+x1:
                hit = not hit
        return -1 if hit else 1
    return inside


def line(x1, y1, x2, y2, w):
    def dist(a, b):
        t = max(0, min(1, ((a-x1)*(x2-x1)+(b-y1)*(y2-y1))/((x2-x1)**2+(y2-y1)**2)))
        return math.hypot(a-x1-t*(x2-x1), b-y1-t*(y2-y1)) - w
    return dist


def rect(x1, y1, x2, y2):
    return polygon((x1, y1), (x2, y1), (x2, y2), (x1, y2))


def star(x, y, r, inner=.42):
    return polygon(*[(x+math.sin(k*math.pi/5)*(r if k % 2 == 0 else r*inner),
                      y-math.cos(k*math.pi/5)*(r if k % 2 == 0 else r*inner)) for k in range(10)])


# name: (added shapes, removed shapes) on a 32 by 32 canvas, y downwards
ICONS = {
    'pin': ([circle(16, 12, 9), polygon((8, 16), (24, 16), (16, 30))], [circle(16, 12, 4)]),
    'star': ([star(16, 17, 14)], []),
    'left': ([line(20, 7, 11, 16, 2.2), line(11, 16, 20, 25, 2.2)], []),
    'right': ([line(12, 7, 21, 16, 2.2), line(21, 16, 12, 25, 2.2)], []),
    'close': ([line(9, 9, 23, 23, 2.2), line(23, 9, 9, 23, 2.2)], []),
    'check': ([line(7, 17, 13, 24, 2.4), line(13, 24, 25, 8, 2.4)], []),
    'search': ([circle(13, 13, 9), line(20, 20, 27, 27, 2.6)], [circle(13, 13, 5.6)]),
    'vendor': ([circle(16, 19, 10), rect(11, 4, 21, 9), rect(13, 8, 19, 12)], [line(16, 14, 16, 24, 1.2), line(12.5, 19, 19.5, 19, 1.2)]),
    'npc': ([circle(16, 10, 6.5), polygon((5, 29), (8, 20), (13, 17.5), (19, 17.5), (24, 20), (27, 29))], []),
    'quest': ([polygon((13, 3), (19, 3), (18, 20), (14, 20)), circle(16, 26, 3)], []),
    'dungeon': ([rect(5, 14, 27, 29), circle(16, 14, 11)], [rect(11, 17, 21, 29), circle(16, 17, 5)]),
    'boss': ([circle(16, 13, 10), rect(11, 19, 21, 28)], [circle(12, 14, 2.8), circle(20, 14, 2.8), rect(14, 24, 15, 28), rect(17, 24, 18, 28)]),
    'node': ([polygon((16, 3), (25, 12), (16, 29), (7, 12))], [line(16, 9, 16, 24, .9)]),
    'recipe': ([rect(7, 4, 25, 28)], [rect(10, 9, 22, 11), rect(10, 14, 22, 16), rect(10, 19, 18, 21)]),
    'item': ([polygon((16, 3), (28, 9), (28, 23), (16, 29), (4, 23), (4, 9))], [line(5, 10, 16, 16, .9), line(27, 10, 16, 16, .9), line(16, 16, 16, 28, .9)]),
    'map': ([polygon((3, 7), (11, 4), (21, 8), (29, 5), (29, 25), (21, 28), (11, 24), (3, 27))], [line(11, 5, 11, 24, .8), line(21, 8, 21, 27, .8)]),
    'gear': ([circle(16, 16, 9)]+[line(16, 16, 16+13*math.cos(k*math.pi/4), 16+13*math.sin(k*math.pi/4), 2.4) for k in range(8)], [circle(16, 16, 4)]),
}


def draw(add, cut):
    rows = []
    for y in range(31, -1, -1):
        for x in range(32):
            hits = 0
            for sy in range(4):
                for sx in range(4):
                    a, b = x+(sx+.5)/4, y+(sy+.5)/4
                    hits += any(f(a, b) <= 0 for f in add) and not any(f(a, b) <= 0 for f in cut)
            rows.append(bytes((255, 255, 255, round(hits*255/16))))
    return struct.pack('<BBBHHBHHHHBB', 0, 0, 2, 0, 0, 0, 0, 0, 32, 32, 32, 8) + b''.join(rows)


def main():
    OUT.mkdir(exist_ok=True)
    for name, shapes in ICONS.items():
        (OUT/(name+'.tga')).write_bytes(draw(*shapes))
    print(len(ICONS), 'icons')


if __name__ == '__main__':
    main()
