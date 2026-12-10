"""Rebuild the original 1x RGBA garden scenery; requires Pillow."""
from math import cos, pi, sin
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "art/active/stage03/roots"
SHADOW = "#11202f"
BARK = "#243a45"
EDGE = "#405963"
METAL = "#526a65"
MOSS = "#3c6763"
RUST = "#624957"
AMBER = "#805e57"

def new(size):
    image = Image.new("RGBA", size)
    return image, ImageDraw.Draw(image)

def cable(draw, path, width, color):
    draw.line(path, SHADOW, width=width+2, joint="curve")
    draw.line(path, color, width=width, joint="curve")
    draw.line([(x, y-1) for x, y in path], EDGE, width=1)

def trunk():
    image, d = new((124, 178))
    d.polygon([(57,170),(66,152),(67,114),(58,95),(53,82),(31,76),
               (12,62),(10,51),(25,60),(49,62),(38,38),(22,31),(24,24),
               (46,31),(62,48),(65,24),(79,6),(83,9),(76,33),(82,58),
               (98,43),(109,39),(113,45),(95,58),(88,78),(98,112),
               (97,143),(118,170),(103,176),(45,176)], fill=SHADOW)
    d.polygon([(60,169),(71,147),(73,116),(67,96),(57,75),(34,70),
               (22,62),(55,65),(51,53),(45,42),(33,34),(46,36),(61,52),
               (67,65),(70,37),(75,26),(75,49),(80,68),(92,59),
               (86,80),(91,104),(94,124),(91,145),(106,167),(101,172)], fill=BARK)
    d.polygon([(79,78),(85,95),(88,119),(84,146),(96,167),(75,165),
               (77,148),(76,116),(73,101)], fill="#2d464b")
    cable(d, [(74,156),(80,133),(79,110),(68,88),(62,73),(51,68),(35,67)], 2,MOSS)
    cable(d, [(91,162),(86,142),(88,118),(82,94),(83,79),(94,64),(104,47)], 2,RUST)
    cable(d, [(76,97),(68,70),(69,51),(73,35),(77,23)], 2,EDGE)
    for x,y in [(66,95),(76,118),(82,137),(62,74),(89,113),(97,163),(72,155)]:
        d.rectangle((x-3,y,x+5,y+3),fill=SHADOW)
        d.line([(x-2,y),(x+4,y)],fill=EDGE)
        d.point((x+2,y+1), fill=AMBER)
    for x,y in [(33,65),(47,64),(44,34),(75,18),(92,67),(99,54),(72,152)]:
        d.point((x,y-1),fill=METAL)
        d.point((x-1,y),fill=MOSS)
    return image

def roots():
    image,d = new((186,55))
    for path,w,c in [
        ([(173,5),(151,12),(135,13),(110,29),(82,31),(54,43),(27,40),(5,49)],6,BARK),
        ([(179,9),(152,15),(131,28),(109,29),(87,20),(64,21),(44,30),(15,30)],4,MOSS),
        ([(172,12),(151,24),(141,33),(112,37),(100,44),(83,48),(62,48)],5,RUST),
        ([(181,5),(164,10),(144,18),(131,17),(113,9),(94,10),(65,16)],3,BARK),
        ([(121,32),(105,35),(88,33),(64,37),(47,45),(33,46)],2,EDGE),
    ]:
        cable(d,path,w,c)
    for x,y in [(173,6),(152,17),(132,24),(111,29),(85,31),(52,41),(21,29),(95,10)]:
        d.rectangle((x-2,y-2,x+2,y+2),fill=SHADOW)
        d.line([(x-1,y-1),(x+1,y-1)],fill=METAL)
    return image

def gear():
    image,d = new((36,36))
    def polygon(radii):
        return [(round(17.5+cos(a*pi/20)*r),round(17.5+sin(a*pi/20)*r))
                for a,r in enumerate(radii)]
    d.polygon(polygon([13,16,16,13]*10), fill=SHADOW)
    d.polygon(polygon([11,14,14,11]*10), fill=EDGE)
    d.ellipse((7,7,28,28),fill=BARK)
    d.ellipse((10,10,25,25),fill=SHADOW)
    for x,y in [(18,11),(24,18),(18,24),(11,18)]:
        d.line([(18,18),(x,y)],fill=RUST,width=3)
    d.ellipse((15,15,20,20),fill=MOSS)
    d.rectangle((17,17,18,18),fill=AMBER)
    return image

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name, make in (("trunk",trunk),("cable_roots",roots),("gear",gear)):
        make().save(OUT / (name+".png"))
