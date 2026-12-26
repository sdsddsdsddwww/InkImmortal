"""Compose hero25d preview renders (E:/GODOT/temp/hero25d) into contact sheets under docs/design/actions/."""
import os
import sys

sys.path.insert(0, r"E:\GODOT\pylibs")
from PIL import Image, ImageDraw

ROOT = "E:/GODOT/InkImmortal"
TMP = "E:/GODOT/temp/hero25d"
OUT = ROOT + "/docs/design/actions"
os.makedirs(OUT, exist_ok=True)

ORDER = ["Idle", "Walk", "Run", "Punch1", "Punch2", "Kick3", "DrawSword", "Sheathe",
         "Attack1", "Attack2", "Attack3", "Heavy", "Cast", "Dash", "Hit", "Death", "Meditate", "Victory"]
COLS = {"Idle": 4, "Walk": 8, "Run": 8, "Punch1": 6, "Punch2": 6, "Kick3": 7, "DrawSword": 6, "Sheathe": 5,
        "Attack1": 6, "Attack2": 6, "Attack3": 6, "Heavy": 6,
        "Cast": 6, "Dash": 5, "Hit": 4, "Death": 6, "Meditate": 4, "Victory": 5}
CELL = 200
LABEL_W = 92


def compose_direction(sheet):
    rows = []
    for an in ORDER:
        n = COLS[an]
        files = [os.path.join(TMP, "act_%s_%s_%d.png" % (an, sheet, i)) for i in range(n)]
        if not all(os.path.exists(f) for f in files):
            continue
        rows.append((an, files))
    if not rows:
        return None
    cols = max(len(r[1]) for r in rows)
    W = LABEL_W + CELL * cols
    H = CELL * len(rows)
    img = Image.new("RGB", (W, H), (18, 16, 24))
    dr = ImageDraw.Draw(img)
    for r, (an, files) in enumerate(rows):
        dr.text((8, r * CELL + CELL // 2 - 6), an, fill=(230, 220, 200))
        for c, f in enumerate(files):
            im = Image.open(f).convert("RGB")
            img.paste(im, (LABEL_W + c * CELL, r * CELL))
            dr.rectangle([LABEL_W + c * CELL, r * CELL, LABEL_W + c * CELL + CELL - 1, r * CELL + CELL - 1], outline=(40, 36, 52))
    out = os.path.join(OUT, "hero25d_actions_%s.png" % sheet)
    img.save(out)
    return out


def compose_q():
    """游戏机位（45° 斜俯视 42°）下的新动作：行走 / 奔跑 / 拳脚三连 / 拔剑收剑。"""
    order = ["Walk", "Run", "Punch1", "Punch2", "Kick3", "DrawSword", "Sheathe"]
    rows = []
    for an in order:
        n = COLS[an]
        files = [os.path.join(TMP, "act_%s_q_%d.png" % (an, i)) for i in range(n)]
        if not all(os.path.exists(f) for f in files):
            continue
        rows.append((an, files))
    if not rows:
        return None
    cols = max(len(r[1]) for r in rows)
    W = LABEL_W + CELL * cols
    H = CELL * len(rows)
    img = Image.new("RGB", (W, H), (18, 16, 24))
    dr = ImageDraw.Draw(img)
    for r, (an, files) in enumerate(rows):
        dr.text((8, r * CELL + CELL // 2 - 6), an, fill=(230, 220, 200))
        for c, f in enumerate(files):
            im = Image.open(f).convert("RGB")
            img.paste(im, (LABEL_W + c * CELL, r * CELL))
            dr.rectangle([LABEL_W + c * CELL, r * CELL, LABEL_W + c * CELL + CELL - 1, r * CELL + CELL - 1], outline=(40, 36, 52))
    out = os.path.join(OUT, "hero25d_actions_q45.png")
    img.save(out)
    return out


def compose_turn():
    files = [os.path.join(TMP, "turn_%d.png" % i) for i in range(8)]
    if not all(os.path.exists(f) for f in files):
        return None
    img = Image.new("RGB", (CELL * 8, CELL), (18, 16, 24))
    for i, f in enumerate(files):
        img.paste(Image.open(f).convert("RGB"), (i * CELL, 0))
    out = os.path.join(OUT, "hero25d_turnaround_8dir.png")
    img.save(out)
    return out


if __name__ == "__main__":
    for s in ("front", "side"):
        p = compose_direction(s)
        print("SHEET", s, p)
    print("SHEET q", compose_q())
    print("TURN", compose_turn())