"""Generate the original FocusLens aperture icon (Pillow)."""
from PIL import Image, ImageDraw, ImageFilter
import math
from pathlib import Path

N = 1024
root = Path(__file__).resolve().parent
im = Image.new('RGBA', (N, N))
mask = Image.new('L', (N, N)); ImageDraw.Draw(mask).rounded_rectangle((60,60,964,964), radius=220, fill=255)
# Deep sapphire glass with luminous turquoise reflections.
bg = Image.new('RGBA', (N,N)); pix = bg.load()
for y in range(N):
    for x in range(N):
        a = math.exp(-((x-250)**2+(y-180)**2)/245000)
        b = math.exp(-((x-790)**2+(y-815)**2)/145000)
        pix[x,y] = (int(12+24*a+12*b),int(31+95*a+48*b),int(71+120*a+90*b),255)
bg.putalpha(mask); im.alpha_composite(bg)
shine=Image.new('RGBA',(N,N)); d=ImageDraw.Draw(shine)
d.rounded_rectangle((63,63,961,961),radius=217,outline=(199,238,255,170),width=6)
d.rounded_rectangle((80,80,944,944),radius=205,outline=(111,186,255,45),width=3)
d.ellipse((135,140,889,894),fill=(0,8,30,110))
im.alpha_composite(shine.filter(ImageFilter.GaussianBlur(1)))
# A layered optic: chrome ring, glass inner ring, aperture blades.
d=ImageDraw.Draw(im)
d.ellipse((151,151,873,873),fill=(7,24,54,255),outline=(171,219,253,230),width=9)
d.ellipse((171,171,853,853),outline=(53,110,184,255),width=11)
d.ellipse((190,190,834,834),fill=(15,46,87,255),outline=(101,191,238,190),width=5)
center=(512,512)
def pt(r,a):
    return (center[0]+r*math.cos(a), center[1]+r*math.sin(a))
colors=[(112,226,250,255),(65,186,246,255),(61,142,234,255),(72,108,214,255),(81,150,235,255),(99,204,245,255)]
for i in range(6):
    a=math.radians(-90+i*60)
    outer=[pt(305,a+math.radians(t)) for t in range(0,61,3)]
    polygon=outer+[pt(145,a+math.radians(112)),pt(145,a+math.radians(52))]
    d.polygon(polygon,fill=colors[i],outline=(13,45,95,255),width=5)
    d.line([outer[0],*outer[1:],pt(145,a+math.radians(112))],fill=(190,241,255,160),width=3)
d.ellipse((374,374,650,650),fill=(4,27,64,255),outline=(104,201,245,230),width=6)
# Highlight and a tiny central focus point.
d.ellipse((390,390,634,634),outline=(48,111,173,255),width=4)
d.ellipse((428,427,596,595),fill=(16,67,113,255),outline=(71,159,212,255),width=4)
d.ellipse((477,477,547,547),fill=(190,245,255,255))
d.ellipse((491,491,533,533),fill=(237,255,255,255))
# Optical glass reflection.
glaze=Image.new('RGBA',(N,N)); g=ImageDraw.Draw(glaze)
g.arc((165,165,859,859),210,301,fill=(229,252,255,225),width=13)
g.arc((197,197,827,827),206,275,fill=(239,254,255,100),width=5)
g.arc((165,165,859,859),30,94,fill=(77,194,249,150),width=8)
im.alpha_composite(glaze)
im.save(root/'FocusLens.png')
im.save(root/'FocusLens.icns',format='ICNS')
