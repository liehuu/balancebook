import math
from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024

# 渐变背景（深红 -> 橙红），对角线方向
grad = Image.new("RGB", (SIZE, SIZE))
px = grad.load()
c1 = (178, 32, 40)    # 深红
c2 = (228, 87, 46)    # 橙红
for y in range(SIZE):
    t = y / (SIZE - 1)
    r = int(c1[0] + (c2[0] - c1[0]) * t)
    g = int(c1[1] + (c2[1] - c1[1]) * t)
    b = int(c1[2] + (c2[2] - c1[2]) * t)
    for x in range(SIZE):
        px[x, y] = (r, g, b)

# 圆角遮罩（iOS 图标约 22% 圆角）
mask = Image.new("L", (SIZE, SIZE), 0)
md = ImageDraw.Draw(mask)
radius = int(SIZE * 0.2237)
md.rounded_rectangle([0, 0, SIZE, SIZE], radius=radius, fill=255)

# 柔和光斑
glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
gd.ellipse([-200, -250, 700, 500], fill=(255, 255, 255, 40))
glow = glow.filter(ImageFilter.GaussianBlur(60))

base = grad.convert("RGBA")
base.paste(glow, (0, 0), glow)

# 画 ¥ 符号（居中，白色，带轻微阴影）
draw = ImageDraw.Draw(base)

# 阴影层
shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
sd = ImageDraw.Draw(shadow)

def yen_geom(draw, color, lw, y_shift=0):
    """绘制 ¥ 几何：两条上斜线 + 一条竖线 + 两条下短斜线"""
    cx = SIZE // 2
    cy = SIZE // 2 + y_shift
    # 两条上斜线，构成 V 形（y 顶宽约 420，底宽约 120）
    top_y = cy - 190
    bottom_y = cy - 60
    half_top = 200
    half_bottom = 70
    draw.line([cx - half_top, top_y, cx, bottom_y], fill=color, width=lw)
    draw.line([cx + half_top, top_y, cx, bottom_y], fill=color, width=lw)
    # 中间竖线
    draw.line([cx, cy - 190, cx, cy + 190], fill=color, width=lw)
    # 两条下短斜线（支脚）
    foot_half = 90
    draw.line([cx, cy + 120, cx - foot_half, cy + 190], fill=color, width=lw)
    draw.line([cx, cy + 120, cx + foot_half, cy + 190], fill=color, width=lw)
    # 两条横杠
    bar_half = 170
    draw.line([cx - bar_half, cy - 90, cx + bar_half, cy - 90], fill=color, width=int(lw*0.85))
    draw.line([cx - bar_half, cy + 120, cx + bar_half, cy + 120], fill=color, width=int(lw*0.85))

lw = 66
yen_geom(sd, (0, 0, 0, 60), lw, y_shift=10)   # 阴影
shadow = shadow.filter(ImageFilter.GaussianBlur(8))
base.paste(shadow, (0, 0), shadow)
yen_geom(draw, (255, 255, 255, 255), lw)

# 应用圆角 + 轻微内边距（图标四边留白）
final = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
final.paste(base, (0, 0), mask)

out = r"C:/Users/fengb/WorkBuddy/2026-10-08-17-54-10/BalanceBook/BalanceBook/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
final.save(out, "PNG")
print("saved:", out)
print("size:", final.size)