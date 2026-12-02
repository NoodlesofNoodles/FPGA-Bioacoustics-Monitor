# png2mif.py  — usage: python png2mif.py cat.png img0.mif
import sys
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
img = Image.open(src).convert("RGB").resize((160, 120))
with open(dst, "w") as f:
    f.write("WIDTH=9;\nDEPTH=19200;\nADDRESS_RADIX=DEC;\nDATA_RADIX=HEX;\nCONTENT BEGIN\n")
    for i, (r, g, b) in enumerate(img.getdata()):
        v = ((r >> 5) << 6) | ((g >> 5) << 3) | (b >> 5)
        f.write(f"  {i} : {v:X};\n")
    f.write("END;\n")