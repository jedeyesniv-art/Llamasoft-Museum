"""Phone screens side by side: montage.py OUT.png COLUMNS IN.png ... (logs/android/shots; tools/android/phone.sh)"""
import os, sys
from PIL import Image, ImageDraw
out, cols, files = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
W, H = 1600 // cols, 1600 // cols * 9 // 20
sheet = Image.new('RGB', (W * cols, (H + 14) * -(-len(files) // cols)))
draw = ImageDraw.Draw(sheet)
for i, f in enumerate(files):
    x, y = i % cols * W, i // cols * (H + 14)
    sheet.paste(Image.open(f).convert('RGB').resize((W, H)), (x, y + 14))
    draw.text((x + 4, y + 1), os.path.basename(f)[:-4], fill=(255, 255, 0))
sheet.save(out)
