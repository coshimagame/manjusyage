"""Rebuild the Stage 4 pixel-art scenery. Requires Pillow."""
from math import pi, sin, cos
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "art/active/stage04/sky"
OUT.mkdir(parents=True, exist_ok=True)
WIDTH, HEIGHT = 400, 176

def bank(file, seed, colors, slope, amp, height):
    rng = Random(seed)
    pic = Image.new("RGBA", (WIDTH, HEIGHT))
    ink = ImageDraw.Draw(pic)
    def ridge(x):
        a = x * (2*pi/WIDTH)
        return int(height + amp*sin(a+slope) + 3*sin(2*a+slope))
    # Draw every stamp on the three adjacent copies for a seamless loop.
    puffs = [(i, rng.randint(7,29), rng.randint(3,14), rng.randint(-5,5))
             for i in range(0,WIDTH,7)]
    for layer, color in enumerate(colors):
        dy = layer*4
        for x in range(WIDTH):
            y = ridge(x) + dy + 6
            ink.line((x,y,x,HEIGHT-1), fill=color)
        for i, w, h, j in puffs:
            for x in (i-WIDTH,i,i+WIDTH):
                y = ridge(x) + dy + j + 4
                ink.ellipse((x-w,y-h,x+w,y+h+3),fill=color)
    for _ in range(115):
        x = rng.randrange(WIDTH)
        y = ridge(x) + rng.randrange(74)
        w = rng.randrange(2,29)
        c = colors[1] if rng.random() < .45 else colors[2]
        if pic.getpixel((x, y))[3] > 0:
            for start in (x,x-WIDTH):
                ink.line((start,y,start+w,y), fill=c)
    pic.save(OUT / file, optimize=True)

bank("far.png", 63, [(122,130,172,170),(89,100,147,220),(64,77,122,244),(43,58,100,245)], .38, 18, 58)
bank("near.png", 716, [(175,151,177,223),(134,128,166,245),(90,101,150,252),(57,74,119,255)], 3.0, 18, 91)

im = Image.new("RGBA", (228, 93))
d = ImageDraw.Draw(im)
dark, blue, lit, amber = "#28304c","#414562","#625e79","#9e776c"
d.polygon([(4,28),(20,25),(207,25),(221,32),(210,38),(33,38),(14,34)],fill=dark)
d.line((20,25,207,25),fill=lit,width=2)
d.line((30,34,207,34),fill=blue,width=2)
for x in (28,67,143,184):
    d.polygon([(x,34),(x+14,34),(x+10,57),(x+7,66),(x+3,58)],fill=dark)
    d.line((x+5,40,x+5,54),fill=lit)
for x in (37,62,87,112,137,162,187):
    d.line((x,31,x+14,44,x+25,31),fill=blue,width=2)
    d.rectangle((x+6,30,x+9,31),fill=amber)
for x in (37,181):
    d.polygon([(x-8,26),(x-7,13),(x-3,13),(x-3,7),(x+4,7),(x+4,13),(x+9,13),(x+10,26)],fill=dark)
    d.line((x,6,x,2),fill=lit)
    d.rectangle((x-2,17,x+3,20), fill=amber)
# Surviving viaduct arches and the thin hanging cables have no collision.
for x in (31,82,133):
    d.arc((x,32,x+64,75),200,337,fill=dark,width=3)
for x,y in ((47,63),(76,68),(157,65),(190,67)):
    d.line((x,y-20,x+1,y),fill=blue)
    d.point((x+1,y),fill=amber)
im.save(OUT / "bridge.png", optimize=True)
