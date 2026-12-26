"""InkImmortal world/enemy builder -> assets/models/*.glb

All designs follow docs/design/concept/{hero_turnaround,arena_scene,enemies_sheet}.png:
  enemies : wolf.glb  wisp.glb  puppet.glb  boss.glb
  scenery : gate_paifang.glb  bamboo.glb  maple.glb  stone_lantern.glb  censer.glb
            rock.glb  pine.glb  cloud.glb  sword.glb
Run:
  blender.exe --background --python E:/GODOT/InkImmortal/tools/world_build.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import ink_lib as L
from ink_lib import (add_box, add_cone, add_cyl, add_ico, add_sphere, add_strip,
                     add_torus, finish_static)

TAU = math.pi * 2.0


# ============================================================================
# ENEMIES
# ============================================================================
def build_wolf():
    L.reset()
    add_sphere("Body", (0, 0.05, 0.74), (0.40, 0.80, 0.44), "inkwolf", segs=16, rings=10)
    add_sphere("Chest", (0, -0.42, 0.80), (0.42, 0.46, 0.46), "inkwolf", segs=16, rings=10)
    add_sphere("Rump", (0, 0.48, 0.76), (0.36, 0.38, 0.40), "inkwolf")
    add_sphere("Belly", (0, 0.02, 0.58), (0.33, 0.62, 0.22), "ink_soft", segs=12, rings=8)
    add_cyl("Neck", (0, -0.58, 0.88), (0, -0.82, 1.02), 0.30, 0.24, "inkwolf", verts=12)
    add_sphere("Head", (0, -0.90, 1.02), (0.27, 0.30, 0.26), "inkwolf", segs=16, rings=10)
    add_sphere("Snout", (0, -1.13, 0.94), (0.155, 0.22, 0.14), "inkwolf")
    add_sphere("Nose", (0, -1.335, 0.975), (0.065, 0.05, 0.055), "ink")
    add_sphere("Jaw", (0, -1.10, 0.845), (0.125, 0.18, 0.06), "ink_soft")
    for s in (1.0, -1.0):
        add_cone("Fang", (s * 0.07, -1.20, 0.885), (s * 0.068, -1.22, 0.775), 0.032, "bone", verts=6)
        add_sphere("Eye", (s * 0.135, -1.075, 1.055), (0.058, 0.035, 0.045), "red_glow")
        add_box("Brow", (s * 0.15, -1.055, 1.115), (0.17, 0.09, 0.055), "inkwolf", rot=(0, s * 24, 0))
        add_cyl("Ear", (s * 0.19, -0.82, 1.16), (s * 0.28, -0.75, 1.50), 0.12, 0.02, "inkwolf", verts=8)
        add_cyl("EarIn", (s * 0.20, -0.865, 1.20), (s * 0.265, -0.80, 1.42), 0.06, 0.01, "red_dark", verts=6)
        # legs
        add_cyl("FShoulder", (s * 0.25, -0.50, 0.66), (s * 0.28, -0.50, 0.34), 0.13, 0.085, "inkwolf", verts=8)
        add_cyl("FLeg", (s * 0.28, -0.50, 0.34), (s * 0.28, -0.54, 0.10), 0.08, 0.085, "inkwolf", verts=8)
        add_sphere("FPaw", (s * 0.28, -0.60, 0.10), (0.125, 0.175, 0.095), "inkwolf")
        add_cyl("Hip", (s * 0.23, 0.52, 0.70), (s * 0.28, 0.60, 0.42), 0.15, 0.10, "inkwolf", verts=8)
        add_cyl("HLeg", (s * 0.28, 0.60, 0.42), (s * 0.28, 0.50, 0.10), 0.09, 0.08, "inkwolf", verts=8)
        add_sphere("HPaw", (s * 0.28, 0.46, 0.10), (0.12, 0.16, 0.09), "inkwolf")
        # crimson rune strokes on shoulders / flank
        add_box("RuneSh", (s * 0.41, -0.36, 0.92), (0.035, 0.20, 0.055), "red_glow", rot=(18, 0, s * 12))
        add_box("RuneSh2", (s * 0.40, -0.28, 0.78), (0.035, 0.13, 0.045), "red_glow", rot=(28, 0, s * -10))
        add_box("RuneFlank", (s * 0.385, 0.22, 0.84), (0.03, 0.26, 0.06), "red_glow", rot=(-8, 0, 0))
        add_box("RuneFlank2", (s * 0.385, 0.30, 0.72), (0.03, 0.12, 0.045), "red_glow", rot=(10, 0, 0))
        # ink flame wisps off the back
        add_cyl("WispShoulder", (s * 0.26, -0.42, 1.04), (s * 0.46, -0.18, 1.44), 0.13, 0.01, "ink_soft", verts=7)
        add_cyl("WispRump", (s * 0.24, 0.52, 0.98), (s * 0.38, 0.82, 1.32), 0.12, 0.01, "ink_soft", verts=7)
    add_cyl("Mane1", (0, -0.62, 1.10), (0.02, -0.42, 1.52), 0.16, 0.02, "ink", verts=8)
    add_cyl("Mane2", (0, -0.42, 1.12), (0.0, -0.16, 1.44), 0.14, 0.02, "ink_soft", verts=8)
    add_cyl("Mane3", (0, -0.22, 1.08), (0.0, 0.04, 1.36), 0.13, 0.02, "ink", verts=8)
    # tail
    add_cyl("Tail1", (0, 0.80, 0.86), (0.04, 1.02, 1.06), 0.13, 0.10, "inkwolf", verts=8)
    add_cyl("Tail2", (0.04, 1.02, 1.06), (0.10, 1.20, 1.32), 0.10, 0.065, "inkwolf", verts=8)
    add_cyl("TailTip", (0.10, 1.20, 1.32), (0.14, 1.30, 1.70), 0.09, 0.01, "ink", verts=7)
    finish_static("wolf.glb", "InkWolf", outline=0.014)


def build_wisp():
    L.reset()
    add_sphere("Core", (0, 0, 1.05), (0.26, 0.26, 0.32), "cyan", segs=16, rings=10)
    add_cyl("FlameTip", (0, 0.02, 1.22), (0.02, 0.10, 1.92), 0.25, 0.012, "cyan_light", verts=12)
    add_cyl("FlameTip2", (0, 0.02, 1.22), (-0.11, 0.16, 1.68), 0.18, 0.012, "cyan", verts=10)
    add_sphere("InnerCore", (0, -0.08, 1.03), (0.14, 0.13, 0.18), "core_white")
    add_cyl("FlameLow", (0.0, 0.06, 0.84), (0.10, 0.28, 0.42), 0.15, 0.012, "cyan", verts=10)
    add_cyl("FlameLow2", (0.14, 0.02, 0.86), (0.30, 0.18, 0.50), 0.10, 0.012, "cyan_light", verts=9)
    add_cyl("FlameLow3", (-0.14, 0.02, 0.86), (-0.28, 0.20, 0.52), 0.10, 0.012, "cyan", verts=9)
    for s in (1.0, -1.0):
        add_sphere("Eye", (s * 0.085, -0.245, 1.08), (0.042, 0.03, 0.072), "ink")
        add_box("Brow", (s * 0.09, -0.262, 1.135), (0.085, 0.03, 0.028), "ink", rot=(0, s * 22, 0))
        add_cyl("Arm", (s * 0.22, -0.04, 1.00), (s * 0.42, -0.12, 0.86), 0.07, 0.012, "cyan_light", verts=7)
    add_sphere("OrbitSpark1", (0.38, 0.10, 1.36), (0.055, 0.055, 0.055), "core_white")
    add_sphere("OrbitSpark2", (-0.34, -0.04, 0.72), (0.05, 0.05, 0.05), "core_white")
    add_sphere("OrbitSpark3", (0.16, 0.30, 0.66), (0.04, 0.04, 0.04), "cyan_light")
    finish_static("wisp.glb", "GhostFire", outline=0.012)


def build_puppet():
    L.reset()
    for s in (1.0, -1.0):
        add_cyl("Leg", (s * 0.12, 0, 0.08), (s * 0.13, 0, 0.40), 0.07, 0.055, "paper_dark", verts=8)
        add_box("Foot", (s * 0.13, -0.05, 0.05), (0.16, 0.30, 0.09), "ink_soft", bevel=0.02)
        add_box("ShoulderPad", (s * 0.29, 0.0, 1.26), (0.22, 0.26, 0.12), "paper_dark", rot=(0, s * 18, 0), bevel=0.02)
        add_cyl("UpperArm", (s * 0.27, 0, 1.24), (s * 0.35, 0, 0.99), 0.065, 0.055, "paper", verts=8)
        add_sphere("Elbow", (s * 0.35, 0, 0.99), (0.062, 0.062, 0.062), "paper_dark")
        add_cyl("ForeArm", (s * 0.35, 0, 0.99), (s * 0.35, -0.10, 0.76), 0.055, 0.06, "paper", verts=8)
        add_sphere("Hand", (s * 0.35, -0.13, 0.72), (0.07, 0.07, 0.07), "paper_dark")
    kilt = add_cyl("Kilt", (0, 0, 0.40), (0, 0, 0.86), 0.34, 0.215, "paper", verts=8)
    kilt.scale = (1.0, 0.62, 1.0)
    ktrim = add_cyl("KiltTrim", (0, 0, 0.385), (0, 0, 0.43), 0.35, 0.335, "ink_soft", verts=8)
    ktrim.scale = (1.0, 0.62, 1.0)
    add_box("Torso", (0, 0, 1.02), (0.42, 0.19, 0.46), "paper", bevel=0.025)
    add_box("ChestPlate", (0, -0.105, 1.06), (0.34, 0.05, 0.28), "paper_dark", bevel=0.018)
    add_box("Belt", (0, 0, 0.83), (0.46, 0.23, 0.07), "ink_soft", bevel=0.015)
    add_box("BeltSeal", (0, -0.125, 0.83), (0.09, 0.03, 0.075), "seal")
    add_box("ChestSeal", (0.0, -0.135, 1.09), (0.10, 0.025, 0.10), "seal", rot=(0, 45, 0))
    add_box("Talisman", (0.15, -0.12, 0.64), (0.10, 0.025, 0.32), "paper", rot=(-4, 6, 0))
    add_box("TalismanInk1", (0.15, -0.136, 0.72), (0.055, 0.02, 0.02), "seal", rot=(-4, 6, 0))
    add_box("TalismanInk2", (0.15, -0.138, 0.63), (0.03, 0.02, 0.12), "seal", rot=(-4, 6, 0))
    # folded paper head (diamond silhouette)
    add_box("Head", (0, 0, 1.50), (0.27, 0.15, 0.27), "paper", rot=(0, 45, 0), bevel=0.02)
    add_cone("Crown", (0, 0.02, 1.64), (0, 0.05, 1.92), 0.17, "paper_dark", verts=6)
    for s in (1.0, -1.0):
        add_cone("Horn", (s * 0.16, 0.02, 1.63), (s * 0.35, 0.04, 1.94), 0.075, "paper", verts=6)
        add_box("Eye", (s * 0.07, -0.108, 1.52), (0.075, 0.025, 0.026), "ink", rot=(0, s * 20, 0))
    add_box("HeadSeal", (0, -0.112, 1.615), (0.055, 0.025, 0.055), "seal")
    add_box("Mouth", (0, -0.105, 1.45), (0.05, 0.02, 0.022), "seal")
    # brush spear
    add_cyl("SpearPole", (-0.44, -0.16, 0.06), (-0.44, -0.16, 2.06), 0.036, 0.032, "wood", verts=8)
    for z in (0.72, 1.34):
        add_cyl("SpearBand", (-0.44, -0.16, z), (-0.44, -0.16, z + 0.07), 0.048, 0.048, "gold", verts=8)
    add_cyl("SpearBrush", (-0.44, -0.16, 2.04), (-0.44, -0.16, 2.32), 0.105, 0.05, "ink", verts=10)
    add_cyl("SpearTip", (-0.44, -0.16, 2.32), (-0.44, -0.16, 2.50), 0.05, 0.008, "ink", verts=10)
    add_cyl("SpearTassel", (-0.44, -0.20, 1.88), (-0.44, -0.19, 2.03), 0.022, 0.085, "red", verts=8)
    add_cyl("SpearGrip", (-0.44, -0.16, 0.58), (-0.44, -0.16, 0.86), 0.044, 0.044, "red", verts=8)
    finish_static("puppet.glb", "PaperPuppet", outline=0.012)


def build_boss():
    L.reset()
    for s in (1.0, -1.0):
        add_box("Foot", (s * 0.26, -0.07, 0.12), (0.27, 0.50, 0.24), "iron_dark", bevel=0.04)
        add_box("ToeCap", (s * 0.26, -0.31, 0.13), (0.25, 0.10, 0.20), "iron", bevel=0.03)
        add_cyl("Shin", (s * 0.26, 0, 0.22), (s * 0.27, 0, 0.88), 0.145, 0.175, "iron_dark", verts=10)
        add_cyl("ShinPlate", (s * 0.27, -0.10, 0.42), (s * 0.275, -0.13, 0.86), 0.10, 0.12, "iron", verts=8)
        add_sphere("Knee", (s * 0.27, -0.09, 0.89), (0.17, 0.17, 0.15), "iron")
        add_cone("KneeSpike", (s * 0.27, -0.16, 0.94), (s * 0.27, -0.40, 1.16), 0.10, "gold", verts=8)
        add_cyl("Thigh", (s * 0.27, 0, 0.88), (s * 0.24, 0, 1.34), 0.185, 0.20, "ink", verts=10)
        add_box("Tasset", (s * 0.36, 0.0, 1.08), (0.28, 0.36, 0.52), "iron", rot=(0, s * 10, 0), bevel=0.04)
        add_box("TassetTrim", (s * 0.385, 0.0, 0.82), (0.29, 0.37, 0.07), "gold", rot=(0, s * 10, 0), bevel=0.02)
        # pauldrons
        add_sphere("Pauldron", (s * 0.64, 0.0, 1.96), (0.31, 0.33, 0.27), "ink")
        add_sphere("PauldronPlate", (s * 0.67, 0.0, 2.03), (0.27, 0.29, 0.20), "iron")
        add_cone("PauldronSpike1", (s * 0.68, -0.02, 2.12), (s * 0.92, -0.10, 2.56), 0.085, "iron_dark", verts=8)
        add_cone("PauldronSpike2", (s * 0.72, 0.10, 2.08), (s * 0.94, 0.22, 2.40), 0.075, "iron_dark", verts=8)
        add_cone("PauldronSpike3", (s * 0.62, -0.16, 2.06), (s * 0.78, -0.36, 2.36), 0.07, "iron_dark", verts=8)
        add_torus("PauldronRim", (s * 0.64, 0.0, 1.86), 0.26, 0.042, "gold", rot=(0, s * 14, 0), maj_seg=16, min_seg=6)
        # arms
        add_cyl("UpperArm", (s * 0.62, 0, 1.92), (s * 0.76, -0.02, 1.52), 0.17, 0.15, "ink", verts=10)
        add_sphere("Elbow", (s * 0.76, -0.04, 1.50), (0.17, 0.17, 0.16), "iron")
        add_cyl("ForeArm", (s * 0.76, -0.04, 1.50), (s * 0.65, -0.22, 1.16), 0.16, 0.185, "iron_dark", verts=10)
        add_torus("GauntletCuff", (s * 0.665, -0.20, 1.22), 0.19, 0.045, "gold", rot=(0, s * -24, 0), maj_seg=14, min_seg=6)
        add_sphere("Hand", (s * 0.64, -0.27, 1.08), (0.16, 0.17, 0.16), "ink")
        add_cone("KnuckleSpike", (s * 0.68, -0.34, 1.14), (s * 0.84, -0.44, 1.42), 0.06, "iron_dark", verts=6)
        # ink aura claws behind shoulders
        add_cone("AuraSpike", (s * 0.46, 0.32, 2.08), (s * 0.74, 0.62, 2.64), 0.11, "ink", verts=7)
        add_cone("AuraSpike2", (s * 0.24, 0.38, 2.0), (s * 0.36, 0.72, 2.56), 0.10, "ink_soft", verts=7)
    # fauld + front cloth
    add_sphere("Fauld", (0, 0, 1.34), (0.44, 0.30, 0.28), "iron_dark")
    add_box("FrontCloth", (0, -0.29, 1.0), (0.26, 0.05, 0.66), "red_dark", bevel=0.02)
    add_box("FrontClothTrim", (0, -0.30, 0.68), (0.27, 0.06, 0.07), "gold")
    # torso
    add_sphere("Chest", (0, 0, 1.72), (0.56, 0.40, 0.46), "ink", segs=16, rings=10)
    add_sphere("Cuirass", (0, -0.10, 1.74), (0.50, 0.36, 0.40), "iron", segs=16, rings=10)
    add_torus("ChestRing", (0, -0.44, 1.74), 0.14, 0.04, "gold", rot=(90, 0, 0), maj_seg=16, min_seg=6)
    add_sphere("ChestGem", (0, -0.455, 1.74), (0.085, 0.05, 0.085), "red_glow")
    for s in (1.0, -1.0):
        add_cyl("ChestLine", (s * 0.12, -0.425, 1.98), (s * 0.34, -0.33, 1.62), 0.028, 0.028, "gold", verts=6)
    add_torus("Gorget", (0, 0.0, 2.04), 0.30, 0.095, "iron_dark", scale=(1.0, 0.82, 1.0), maj_seg=18, min_seg=7)
    # head
    add_cyl("Neck", (0, 0, 2.06), (0, 0, 2.20), 0.15, 0.14, "ink", verts=10)
    add_sphere("Helm", (0, -0.02, 2.34), (0.235, 0.235, 0.245), "iron_dark", segs=16, rings=10)
    add_box("FacePlate", (0, -0.20, 2.31), (0.23, 0.09, 0.22), "iron", bevel=0.025)
    add_box("Jaw", (0, -0.17, 2.19), (0.21, 0.13, 0.09), "iron_dark", bevel=0.025)
    for s in (1.0, -1.0):
        add_sphere("Eye", (s * 0.082, -0.255, 2.36), (0.055, 0.032, 0.032), "red_glow")
        add_box("Brow", (s * 0.09, -0.252, 2.41), (0.13, 0.04, 0.04), "iron", rot=(0, s * -26, 0))
        add_cone("Fang", (s * 0.085, -0.225, 2.22), (s * 0.085, -0.24, 2.10), 0.03, "bone", verts=6)
        add_cyl("HornBase", (s * 0.14, -0.02, 2.50), (s * 0.24, -0.01, 2.68), 0.09, 0.065, "ink", verts=8)
        add_cyl("HornTip", (s * 0.24, -0.01, 2.68), (s * 0.38, 0.05, 2.88), 0.065, 0.012, "ink", verts=8)
    add_cone("CrestSpike", (0, 0.0, 2.56), (0, 0.08, 2.96), 0.095, "iron_dark", verts=8)
    add_sphere("PlumeKnot", (0, 0.10, 2.62), (0.08, 0.20, 0.16), "red")
    add_cyl("PlumeTail", (0, 0.27, 2.60), (0, 0.46, 2.02), 0.075, 0.03, "red", verts=8)
    # cape
    add_box("CapeUpper", (0, 0.42, 1.50), (1.02, 0.07, 1.34), "ink_soft", rot=(-9, 0, 0), bevel=0.03)
    add_box("CapeLower", (0, 0.57, 0.74), (1.16, 0.06, 0.56), "red_dark", rot=(-15, 0, 0), bevel=0.03)
    add_box("CapeTrim", (0, 0.645, 0.47), (1.17, 0.07, 0.07), "gold", rot=(-15, 0, 0))
    add_cone("AuraBack", (0, 0.38, 1.92), (0, 0.74, 2.46), 0.12, "ink", verts=7)
    # giant brush glaive (stands at his right side)
    gx, gy = -0.86, -0.30
    add_cyl("Pole", (gx, gy, 0.06), (gx, gy, 2.76), 0.058, 0.05, "wood_dark", verts=10)
    add_cone("PoleButt", (gx, gy, 0.34), (gx, gy, 0.0), 0.07, "steel", verts=8)
    for z in (0.98, 1.62, 2.24):
        add_cyl("PoleBand", (gx, gy, z), (gx, gy, z + 0.09), 0.072, 0.072, "gold", verts=10)
    add_cyl("GripWrap", (gx, gy, 1.08), (gx, gy, 1.48), 0.066, 0.066, "red", verts=10)
    add_cyl("BrushBase", (gx, gy, 2.74), (gx, gy, 3.02), 0.15, 0.25, "ink", verts=12)
    add_cyl("BrushTip", (gx, gy, 3.02), (gx + 0.03, gy, 3.44), 0.25, 0.02, "ink", verts=12)
    add_cyl("BrushBand", (gx, gy, 2.70), (gx, gy, 2.80), 0.19, 0.19, "gold", verts=12)
    add_cyl("BrushTassel", (gx, gy - 0.02, 2.44), (gx, gy - 0.02, 2.72), 0.035, 0.11, "red", verts=8)
    add_box("CrescentBlade", (gx + 0.26, gy, 3.02), (0.17, 0.06, 0.74), "steel", rot=(0, 24, 0), bevel=0.04)
    add_cone("CrescentTip", (gx + 0.10, gy, 3.36), (gx + 0.06, gy, 3.78), 0.13, "steel", verts=8)
    add_box("BladeSpine", (gx + 0.24, gy, 3.02), (0.06, 0.075, 0.80), "gold", rot=(0, 24, 0))
    finish_static("boss.glb", "InkGeneral", outline=0.016)


# ============================================================================
# SCENERY
# ============================================================================
def chinese_roof(cx, cy, base_z, width, depth, height, tile="tile", trim="tile_dark", accent="gold"):
    half = depth * 0.5
    ridge_z = base_z + height
    for sy in (-1.0, 1.0):
        p_ridge = (cx, cy, ridge_z + 0.02)
        p_eave = (cx, cy + sy * half, base_z - 0.02)
        add_strip("RoofSlab", p_ridge, p_eave, width, 0.16, tile, bevel=0.02)
    add_box("RoofRidge", (cx, cy, ridge_z + 0.10), (width + 0.10, 0.26, 0.24), trim, bevel=0.04)
    for sx in (-1.0, 1.0):
        # upturned ridge ends
        add_box("RidgeHorn", (cx + sx * (width * 0.5 + 0.10), cy, ridge_z + 0.26), (0.34, 0.22, 0.24), trim, rot=(0, -sx * 28, 0), bevel=0.04)
        add_sphere("RidgeHornTip", (cx + sx * (width * 0.5 + 0.26), cy, ridge_z + 0.40), (0.095, 0.095, 0.095), accent)
        for sy in (-1.0, 1.0):
            # upturned eave tips
            add_box("EaveTip", (cx + sx * (width * 0.5 + 0.06), cy + sy * (half + 0.02), base_z + 0.07), (0.34, 0.16, 0.13), trim, rot=(sy * -24, -sx * 20, 0), bevel=0.03)
            add_sphere("EaveTipKnob", (cx + sx * (width * 0.5 + 0.20), cy + sy * (half + 0.06), base_z + 0.16), (0.07, 0.07, 0.07), accent)


def build_gate():
    L.reset()
    # main pillars
    for s in (1.0, -1.0):
        x = s * 2.1
        add_cyl("PillarBase", (x, 0, 0.0), (x, 0, 0.52), 0.48, 0.42, "stone_dark", verts=12)
        add_cyl("PillarBase2", (x, 0, 0.52), (x, 0, 0.68), 0.36, 0.33, "stone", verts=12)
        add_cyl("Pillar", (x, 0, 0.68), (x, 0, 4.45), 0.31, 0.28, "stone", verts=12)
        for z in (3.32, 4.26):
            add_cyl("PillarBand", (x, 0, z), (x, 0, z + 0.1), 0.335, 0.335, "gold", verts=12)
        add_box("Bracket", (x, 0, 4.40), (0.62, 0.62, 0.20), "stone_dark", bevel=0.04)
        # outer short pillars
        ox = s * 3.62
        add_cyl("SideBase", (ox, 0, 0.0), (ox, 0, 0.42), 0.38, 0.34, "stone_dark", verts=12)
        add_cyl("SidePillar", (ox, 0, 0.42), (ox, 0, 3.18), 0.24, 0.22, "stone", verts=12)
        add_cyl("SideBand", (ox, 0, 2.92), (ox, 0, 3.0), 0.255, 0.255, "gold", verts=12)
        add_box("SideBracket", (ox, 0, 3.12), (0.5, 0.5, 0.16), "stone_dark", bevel=0.03)
        # hanging lanterns
        lx = s * 1.25
        add_cyl("LanternCord", (lx, -0.36, 4.36), (lx, -0.36, 4.02), 0.022, 0.022, "ink_soft", verts=6)
        add_cyl("LanternCap", (lx, -0.36, 3.97), (lx, -0.36, 4.02), 0.15, 0.12, "gold", verts=10)
        add_sphere("Lantern", (lx, -0.36, 3.79), (0.21, 0.21, 0.23), "red", segs=14, rings=9)
        add_torus("LanternRib", (lx, -0.36, 3.79), 0.21, 0.018, "gold", rot=(90, 0, 0), maj_seg=16, min_seg=5)
        add_cyl("LanternTail", (lx, -0.36, 3.44), (lx, -0.36, 3.58), 0.02, 0.075, "red", verts=8)
    # beams
    add_box("MainBeam", (0, 0, 4.64), (6.4, 0.44, 0.44), "stone_dark", bevel=0.05)
    add_box("TopBeam", (0, 0, 5.02), (7.3, 0.52, 0.30), "stone", bevel=0.05)
    add_box("TopBeamTrim", (0, -0.27, 5.02), (5.6, 0.04, 0.12), "gold")
    for s in (1.0, -1.0):
        add_box("SideBeam", (s * 3.32, 0, 3.26), (1.75, 0.34, 0.30), "stone_dark", bevel=0.04)
        add_box("SideBeamTrim", (s * 3.32, -0.175, 3.26), (1.25, 0.03, 0.09), "gold")
        add_cyl("Couplet", (s * 2.1, -0.30, 1.55), (s * 2.1, -0.30, 3.15), 0.02, 0.02, "ink_soft", verts=6)
        add_box("CoupletBoard", (s * 2.1, -0.30, 2.35), (0.30, 0.05, 1.55), "red_dark", bevel=0.02)
        for k in range(5):
            add_box("CoupletGlyph", (s * 2.1, -0.335, 1.78 + k * 0.285), (0.14, 0.03, 0.17), "gold", rot=(0, 0, 0))
    # plaque + abstract calligraphy
    add_box("Plaque", (0, -0.26, 4.22), (2.05, 0.14, 0.86), "ink", bevel=0.03)
    add_box("PlaqueTop", (0, -0.28, 4.68), (2.22, 0.16, 0.09), "gold", bevel=0.02)
    add_box("PlaqueBottom", (0, -0.28, 3.76), (2.22, 0.16, 0.09), "gold", bevel=0.02)
    for s in (1.0, -1.0):
        add_box("PlaqueSide", (s * 1.07, -0.28, 4.22), (0.09, 0.16, 0.92), "gold", bevel=0.02)
    for gx in (-0.56, 0.0, 0.56):
        add_box("GlyphV", (gx, -0.345, 4.22), (0.065, 0.035, 0.46), "gold")
        add_box("GlyphH1", (gx - 0.055, -0.345, 4.34), (0.20, 0.035, 0.065), "gold")
        add_box("GlyphH2", (gx + 0.05, -0.345, 4.12), (0.19, 0.035, 0.065), "gold")
    add_box("PlaqueSeal", (0.86, -0.35, 4.0), (0.11, 0.03, 0.11), "red")
    # roofs
    chinese_roof(0, 0, 5.14, 7.1, 1.55, 0.56)
    chinese_roof(-3.55, 0, 3.32, 2.05, 1.15, 0.42)
    chinese_roof(3.55, 0, 3.32, 2.05, 1.15, 0.42)
    # stone steps
    add_box("Step1", (0, -0.9, 0.09), (4.4, 1.0, 0.18), "stone", bevel=0.03)
    add_box("Step2", (0, -0.55, 0.26), (4.4, 0.7, 0.18), "stone_dark", bevel=0.03)
    finish_static("gate_paifang.glb", "GatePaifang", outline=0.02)


def build_bamboo():
    L.reset()
    stalks = [
        ((0.0, 0.0), 5.2, (0.06, 0.03)), ((0.55, 0.32), 4.3, (0.10, 0.05)),
        ((-0.52, 0.26), 4.7, (-0.10, 0.05)), ((0.26, -0.52), 3.9, (0.04, -0.10)),
        ((-0.34, -0.46), 4.5, (-0.06, -0.09)), ((0.74, -0.30), 3.6, (0.13, -0.05)),
    ]
    segs = 5
    for si, ((bx, by), height, (lx, ly)) in enumerate(stalks):
        r0 = 0.060
        pts = []
        for i in range(segs + 1):
            t = i / float(segs)
            pts.append((bx + lx * t * t * 1.9, by + ly * t * t * 1.9, height * t))
        for i in range(segs):
            ra = r0 * (1.0 - 0.10 * i)
            rb = r0 * (1.0 - 0.10 * (i + 1))
            add_cyl("Stalk%d_%d" % (si, i), pts[i], pts[i + 1], ra, rb, "bamboo" if i % 2 == 0 else "bamboo_dark", verts=8)
            if i > 0:
                add_cyl("Node%d_%d" % (si, i), pts[i], (pts[i][0], pts[i][1], pts[i][2] + 0.035), ra + 0.014, ra + 0.014, "bamboo_dark", verts=8)
        # leaf fans at upper nodes
        for i in (2, 3, 4):
            px, py, pz = pts[i]
            n = 5 if i == 4 else 4
            for k in range(n):
                ang = TAU * (k / float(n)) + si * 0.7 + i * 0.4
                dx, dy = math.cos(ang), math.sin(ang)
                drop = 0.16 + 0.10 * (k % 2)
                length = 0.62 + 0.14 * ((k + si) % 3)
                base = (px + dx * 0.04, py + dy * 0.04, pz + 0.10)
                tip = (px + dx * length, py + dy * length, pz + 0.10 + 0.10 - length * drop)
                leaf = add_cyl("Leaf", base, tip, 0.050, 0.004, "leaf" if (k + i) % 2 == 0 else "leaf_light", verts=5)
                leaf.scale = (1.0, 0.34, 1.0)
    finish_static("bamboo.glb", "BambooCluster", outline=0.009)


def build_maple():
    L.reset()
    add_cyl("Trunk1", (0, 0, 0), (0.08, 0.02, 1.10), 0.24, 0.17, "wood", verts=10)
    add_cyl("Trunk2", (0.08, 0.02, 1.10), (0.18, 0.05, 1.92), 0.17, 0.13, "wood", verts=10)
    add_cyl("BranchA", (0.18, 0.05, 1.90), (0.78, 0.10, 2.52), 0.11, 0.05, "wood_dark", verts=8)
    add_cyl("BranchB", (0.18, 0.05, 1.90), (-0.50, -0.08, 2.56), 0.11, 0.05, "wood_dark", verts=8)
    add_cyl("BranchC", (0.18, 0.05, 1.92), (0.14, 0.36, 2.72), 0.10, 0.05, "wood", verts=8)
    for ang in (30, 120, 210, 300):
        a = math.radians(ang)
        add_cone("Root", (math.cos(a) * 0.12, math.sin(a) * 0.12, 0.16), (math.cos(a) * 0.52, math.sin(a) * 0.52, 0.02), 0.11, "wood_dark", verts=7)
    pads = [
        ((0.72, 0.10, 2.68), (0.55, 0.50, 0.30), "maple"),
        ((-0.52, -0.08, 2.72), (0.56, 0.52, 0.32), "maple_dark"),
        ((0.15, 0.34, 2.96), (0.62, 0.54, 0.34), "maple_light"),
        ((0.10, -0.40, 2.86), (0.52, 0.48, 0.28), "maple"),
        ((1.16, 0.20, 2.42), (0.44, 0.42, 0.24), "maple_light"),
        ((-0.98, 0.00, 2.42), (0.46, 0.42, 0.24), "maple"),
        ((0.38, 0.62, 2.56), (0.46, 0.42, 0.26), "maple_dark"),
        ((0.12, 0.06, 3.14), (0.44, 0.42, 0.26), "maple_light"),
        ((-0.30, -0.50, 2.42), (0.36, 0.34, 0.2), "maple_dark"),
    ]
    for loc, sc, key in pads:
        add_sphere("Pad", loc, sc, key, segs=12, rings=8)
    finish_static("maple.glb", "RedMaple", outline=0.014)


def build_lantern():
    L.reset()
    add_cyl("Base", (0, 0, 0.0), (0, 0, 0.18), 0.44, 0.40, "stone_dark", verts=8)
    add_cyl("BaseTop", (0, 0, 0.18), (0, 0, 0.32), 0.32, 0.26, "stone", verts=8)
    add_cyl("Post", (0, 0, 0.32), (0, 0, 1.28), 0.14, 0.12, "stone", verts=8)
    add_torus("PostRing", (0, 0, 0.78), 0.17, 0.045, "stone_dark", maj_seg=14, min_seg=6)
    add_cyl("Platform", (0, 0, 1.26), (0, 0, 1.40), 0.36, 0.40, "stone_dark", verts=8)
    add_cyl("LightBox", (0, 0, 1.40), (0, 0, 1.86), 0.26, 0.26, "glow_warm", verts=6)
    for i in range(6):
        a = TAU * i / 6.0 + TAU / 12.0
        add_box("Frame", (math.cos(a) * 0.27, math.sin(a) * 0.27, 1.63), (0.075, 0.075, 0.47), "stone_dark", rot=(0, 0, math.degrees(a)))
    add_cyl("Lid", (0, 0, 1.86), (0, 0, 1.93), 0.42, 0.42, "stone_dark", verts=6)
    add_cyl("Roof", (0, 0, 1.93), (0, 0, 2.18), 0.55, 0.15, "stone_dark", verts=6)
    add_sphere("Cap", (0, 0, 2.22), (0.085, 0.085, 0.07), "stone")
    add_cyl("Finial", (0, 0, 2.24), (0, 0, 2.44), 0.06, 0.015, "stone", verts=6)
    finish_static("stone_lantern.glb", "StoneLantern", outline=0.015)


def build_censer():
    L.reset()
    for i in range(3):
        a = math.radians(90 + i * 120)
        cx, cy = math.cos(a), math.sin(a)
        add_cyl("Leg", (cx * 0.40, cy * 0.40, 0.0), (cx * 0.30, cy * 0.30, 0.56), 0.085, 0.115, "bronze", verts=8)
        add_sphere("LegKnee", (cx * 0.36, cy * 0.36, 0.46), (0.115, 0.115, 0.10), "bronze")
    add_sphere("Bowl", (0, 0, 0.76), (0.50, 0.50, 0.38), "bronze", segs=16, rings=10)
    add_torus("BowlBand", (0, 0, 0.78), 0.485, 0.05, "patina", maj_seg=20, min_seg=6)
    add_cyl("Rim", (0, 0, 1.0), (0, 0, 1.08), 0.42, 0.44, "bronze", verts=16)
    add_cyl("EmberBed", (0, 0, 1.04), (0, 0, 1.085), 0.35, 0.35, "ember", verts=14)
    for (x, y, sx) in ((0.14, 0.06, 0.09), (-0.12, 0.12, 0.075), (-0.04, -0.16, 0.085), (0.10, -0.10, 0.06)):
        add_sphere("Charcoal", (x, y, 1.10), (sx, sx, sx * 0.6), "ink_soft")
    for s in (1.0, -1.0):
        add_torus("Handle", (s * 0.40, 0, 1.04), 0.15, 0.045, "bronze", rot=(90, 0, 0), maj_seg=14, min_seg=6)
    for (sx, sy) in ((0.06, 0.05), (-0.07, 0.04), (0.0, -0.08)):
        add_cyl("Incense", (sx, sy, 1.04), (sx * 1.2, sy * 1.2, 1.52), 0.016, 0.016, "wood_dark", verts=6)
        add_sphere("IncenseEmber", (sx * 1.2, sy * 1.2, 1.53), (0.03, 0.03, 0.03), "amber")
    finish_static("censer.glb", "BronzeCenser", outline=0.013)


def build_rock():
    L.reset()
    add_ico("RockMain", (0, 0, 0.55), (0.95, 0.82, 0.64), "stone_blue", rot=(8, 12, 20), subdiv=1)
    add_ico("RockSide", (0.66, 0.26, 0.28), (0.52, 0.46, 0.36), "stone", rot=(0, 25, 50), subdiv=1)
    add_ico("RockSmall", (-0.62, -0.30, 0.20), (0.36, 0.32, 0.26), "stone_dark", rot=(12, 5, 35), subdiv=1)
    add_sphere("MossCap", (0.0, 0.0, 1.06), (0.64, 0.54, 0.15), "moss", segs=12, rings=8)
    add_sphere("MossSide", (0.64, 0.26, 0.50), (0.30, 0.27, 0.09), "leaf", segs=10, rings=6)
    finish_static("rock.glb", "MountainRock", outline=0.018)


def build_pine():
    L.reset()
    add_cyl("Trunk1", (0, 0, 0), (0.10, 0.05, 1.6), 0.27, 0.21, "wood_dark", verts=10)
    add_cyl("Trunk2", (0.10, 0.05, 1.6), (0.58, 0.08, 2.92), 0.21, 0.14, "wood", verts=10)
    add_cyl("Trunk3", (0.58, 0.08, 2.92), (1.18, 0.10, 3.52), 0.14, 0.075, "wood", verts=8)
    add_cyl("BranchA", (0.30, 0.06, 2.2), (0.08, 0.20, 2.66), 0.11, 0.05, "wood_dark", verts=8)
    add_cyl("BranchB", (0.08, 0.20, 2.66), (-0.84, 0.0, 3.24), 0.09, 0.045, "wood_dark", verts=8)
    add_cyl("BranchC", (0.58, 0.08, 2.92), (1.92, 0.15, 3.34), 0.09, 0.04, "wood", verts=8)
    for ang in (20, 110, 200, 300):
        a = math.radians(ang)
        add_cone("Root", (math.cos(a) * 0.14, math.sin(a) * 0.14, 0.18), (math.cos(a) * 0.6, math.sin(a) * 0.6, 0.02), 0.12, "wood_dark", verts=7)
    pads = [
        ((0.55, 0.08, 3.58), (0.98, 0.82, 0.25), "pine"),
        ((1.18, 0.10, 3.98), (0.88, 0.74, 0.23), "pine_light"),
        ((1.95, 0.15, 3.58), (0.84, 0.68, 0.22), "pine"),
        ((-0.22, 0.15, 3.02), (0.88, 0.72, 0.21), "pine_light"),
        ((-0.88, 0.02, 3.52), (0.78, 0.64, 0.23), "pine"),
        ((0.22, -0.42, 3.32), (0.62, 0.52, 0.19), "pine_light"),
        ((0.66, -0.44, 3.88), (0.58, 0.5, 0.19), "pine"),
        ((0.10, 0.52, 3.42), (0.58, 0.5, 0.19), "pine"),
        ((0.72, 0.10, 3.14), (0.66, 0.56, 0.20), "pine_light"),
    ]
    for loc, sc, key in pads:
        add_sphere("Pad", loc, sc, key, segs=12, rings=8)
    finish_static("pine.glb", "WelcomePine", outline=0.014)


def build_cloud():
    L.reset()
    add_sphere("C1", (0, 0, 0), (1.65, 1.0, 0.55), "cloud", segs=16, rings=10)
    add_sphere("C2", (1.22, 0.10, 0.12), (1.1, 0.8, 0.45), "cloud")
    add_sphere("C3", (-1.12, -0.10, 0.05), (1.0, 0.76, 0.42), "cloud")
    add_sphere("C4", (0.45, -0.26, 0.34), (0.8, 0.66, 0.42), "cloud")
    add_sphere("C5", (-0.42, 0.2, 0.32), (0.76, 0.62, 0.4), "cloud")
    add_sphere("C6", (1.9, -0.2, -0.02), (0.62, 0.5, 0.3), "cloud")
    add_sphere("C7", (-1.78, 0.15, -0.05), (0.6, 0.5, 0.28), "cloud")
    finish_static("cloud.glb", "CloudPuff", outline=0.018)


def build_sword():
    L.reset()
    add_strip("Blade", (0, 0, -0.14), (0, 0, 0.86), 0.10, 0.032, "steel")
    add_cone("BladeTip", (0, 0, 0.86), (0, 0, 1.10), 0.052, "steel", verts=4)
    add_strip("Glow", (0, -0.02, -0.10), (0, -0.02, 0.84), 0.034, 0.012, "sword_glow")
    add_strip("GlowBack", (0, 0.02, -0.10), (0, 0.02, 0.84), 0.034, 0.012, "sword_glow")
    add_box("Guard", (0, 0, -0.15), (0.26, 0.07, 0.055), "gold", bevel=0.015)
    add_cyl("Grip", (0, 0, -0.16), (0, 0, -0.40), 0.034, 0.03, "red", verts=8)
    add_torus("GripRing", (0, 0, -0.42), 0.045, 0.018, "gold", maj_seg=12, min_seg=6)
    add_sphere("Pommel", (0, 0, -0.46), (0.048, 0.048, 0.048), "gold")
    finish_static("sword.glb", "FlyingSword", outline=0.008)


def build_pillar():
    """幽冥地宫/妖将殿的镇殿石柱：须弥座 + 柱身 + 赤蚀符环 + 斗栱柱头。"""
    L.reset()
    add_box("Plinth", (0, 0, 0.16), (1.30, 1.30, 0.32), "stone_dark", bevel=0.04)
    add_box("Plinth2", (0, 0, 0.44), (1.04, 1.04, 0.26), "stone", bevel=0.04)
    add_cyl("Shaft", (0, 0, 0.55), (0, 0, 4.30), 0.40, 0.34, "stone", verts=10)
    for z in (1.05, 2.55, 3.95):
        add_torus("Ring%d" % int(z * 10), (0, 0, z), 0.40, 0.065, "stone_dark", maj_seg=14, min_seg=6)
    # 赤蚀符环（自发光，暗处如血纹流转）
    add_cyl("RuneBand", (0, 0, 1.95), (0, 0, 2.15), 0.412, 0.412, "red_glow", verts=10)
    add_cyl("RuneBand2", (0, 0, 3.25), (0, 0, 3.35), 0.40, 0.40, "ember", verts=10)
    add_box("Cap", (0, 0, 4.44), (1.28, 1.28, 0.28), "tile_dark", bevel=0.04)
    add_box("Cap2", (0, 0, 4.66), (1.56, 1.56, 0.18), "tile", bevel=0.04)
    for sx in (1.0, -1.0):
        for sy in (1.0, -1.0):
            add_box("Bracket", (sx * 0.62, sy * 0.62, 4.66), (0.24, 0.24, 0.34), "stone_dark")
    finish_static("pillar.glb", "PalacePillar", outline=0.02)


def build_brazier():
    """赤焰火盆：三足铜盆 + 炭火 + 三簇自发光焰芯（山门/地宫照明）。"""
    L.reset()
    for i in range(3):
        a = math.radians(90 + i * 120)
        cx, cy = math.cos(a), math.sin(a)
        add_cyl("Leg", (cx * 0.52, cy * 0.52, 0.0), (cx * 0.36, cy * 0.36, 0.66), 0.075, 0.10, "iron_dark", verts=8)
    add_sphere("Bowlc", (0, 0, 0.86), (0.56, 0.56, 0.30), "iron", segs=16, rings=10)
    add_torus("Rim", (0, 0, 1.02), 0.54, 0.06, "bronze", maj_seg=18, min_seg=6)
    add_cyl("Coal", (0, 0, 1.02), (0, 0, 1.10), 0.46, 0.44, "ember", verts=14)
    for (x, y, sx, key) in ((0.0, 0.0, 0.30, "amber"), (0.20, 0.08, 0.17, "ember"), (-0.18, 0.10, 0.16, "amber"),
                            (0.04, -0.20, 0.15, "glow_warm")):
        add_cone("Flame", (x, y, 1.06), (x * 1.4, y * 1.4, 1.52 + sx), sx, key, verts=7)
    finish_static("brazier.glb", "Brazier", outline=0.013)


def main():
    build_wolf()
    build_wisp()
    build_puppet()
    build_boss()
    build_gate()
    build_bamboo()
    build_maple()
    build_lantern()
    build_censer()
    build_rock()
    build_pine()
    build_cloud()
    build_sword()
    build_pillar()
    build_brazier()
    print("ALL_WORLD_ASSETS_DONE")


if __name__ == "__main__":
    main()
