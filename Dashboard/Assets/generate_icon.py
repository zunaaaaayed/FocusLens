"""Generate the original FocusLens glass-book icon (Pillow)."""
from PIL import Image, ImageDraw, ImageFilter
import math
from pathlib import Path

N = 1024
root = Path(__file__).resolve().parent
im = Image.new('RGBA', (N, N))
mask = Image.new('L', (N, N)); ImageDraw.Draw(mask).rounded_rectangle((60,60,964,964), radius=220, fill=255)
bg = Image.new('RGBA', (N,N)); pix = bg.load()
for y in range(N):
    for x in range(N):
        a = math.exp(-((x-210)**2+(y-120)**2)/245000)
        b = math.exp(-((x-820)**2+(y-850)**2)/170000)
        pix[x,y] = (int(18+25*a+9*b),int(39+110*a+54*b),int(94+135*a+76*b),255)
bg.putalpha(mask); im.alpha_composite(bg)
d = ImageDraw.Draw(im)
d.rounded_rectangle((63,63,961,961), radius=217, outline=(209,242,255,190), width=7)
d.rounded_rectangle((83,83,941,941), radius=197, outline=(134,199,255,60), width=3)
# Curves for the spread of two open pages.
def bezier(p0,p1,p2,p3,n=35):
    return [((1-t)**3*p0[0]+3*(1-t)**2*t*p1[0]+3*(1-t)*t*t*p2[0]+t**3*p3[0],(1-t)**3*p0[1]+3*(1-t)**2*t*p1[1]+3*(1-t)*t*t*p2[1]+t**3*p3[1]) for t in (i/n for i in range(n+1))]
def page(left=True):
    top=bezier((205,282),(323,232),(433,252),(505,318))
    bottom=bezier((505,724),(410,658),(310,649),(205,692))
    pts=top+bottom
    return pts if left else [(1024-x,y) for x,y in pts]
shadow = Image.new('RGBA',(N,N)); sd=ImageDraw.Draw(shadow)
for left in [True,False]: sd.polygon([(x+5,y+22) for x,y in page(left)],fill=(2,10,40,190))
im.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(25)))
# A layered frosted page surface and soft shadow at the spine.
for left in [True, False]:
    pts=page(left); pm=Image.new('L',(N,N)); ImageDraw.Draw(pm).polygon(pts,fill=255)
    lay=Image.new('RGBA',(N,N)); px=lay.load()
    for y in range(230,750):
        for x in range(180,845):
            shade=math.exp(-((x-512)/80)**2)*.16
            tt=(y-230)/520
            px[x,y]=(int(245-37*tt-30*shade),int(251-25*tt-22*shade),int(255-8*tt),255)
    lay.putalpha(pm); im.alpha_composite(lay)
    d=ImageDraw.Draw(im); d.line(pts+[pts[0]],fill=(228,251,255,245),width=6,joint='curve')
# Lines lean with the pages to suggest notes and revision.
d=ImageDraw.Draw(im)
for n in range(3):
    yy=365+n*72
    line=bezier((253,yy-15),(326,yy-36),(397,yy-20),(459,yy+11))
    d.line(line,fill=(57,115,180,210),width=16,joint='curve')
    if n<2:
        d.line([(1024-x,y) for x,y in line],fill=(57,115,180,200),width=16,joint='curve')
# Small check mark on a frosted teal rounded square, distinct from a camera lens.
shadow=Image.new('RGBA',(N,N)); sd=ImageDraw.Draw(shadow);sd.rounded_rectangle((661,566,872,777),radius=62,fill=(0,12,35,155));im.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(16)))
badge_mask=Image.new('L',(N,N));ImageDraw.Draw(badge_mask).rounded_rectangle((652,546,861,755),radius=58,fill=255)
badge=Image.new('RGBA',(N,N));bp=badge.load()
for y in range(546,756):
    for x in range(652,862):
        t=(y-546)/210;bp[x,y]=(int(31+7*t),int(213-43*t),int(184+20*t),255)
badge.putalpha(badge_mask);im.alpha_composite(badge);d=ImageDraw.Draw(im)
d.rounded_rectangle((655,549,858,752),radius=55,outline=(180,255,244,240),width=5)
points=[(705,645),(742,682),(812,610)];d.line(points,fill=(248,255,255,255),width=26,joint='curve')
for x,y in [points[0],points[-1]]: d.ellipse((x-13,y-13,x+13,y+13),fill=(248,255,255,255))
# Match the optical size of adjoining Dock icons with a wider transparent margin.
artwork = im.resize((922, 922), Image.Resampling.LANCZOS)
im = Image.new('RGBA', (N, N))
im.alpha_composite(artwork, ((N-922)//2, (N-922)//2))
im.save(root/'FocusLens.png',optimize=True)
im.save(root/'FocusLensStudy.icns',format='ICNS')
