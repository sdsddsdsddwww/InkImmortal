import os
import json
import urllib.request
import urllib.parse
from concurrent.futures import ThreadPoolExecutor, as_completed

TOKEN = os.environ.get("GH_TOKEN") or ""
if not TOKEN:
    import subprocess
    # fallback: read User env via powershell (not needed if passed)
    raise SystemExit("GH_TOKEN not set")

DEST = r"E:\GODOT\InkImmortal\assets\audio\lib"
LIC_DIR = r"E:\GODOT\InkImmortal\docs\licenses"
os.makedirs(DEST, exist_ok=True)
os.makedirs(LIC_DIR, exist_ok=True)

tasks = []  # (repo, src_path, out_name)

def add(repo, src, name):
    tasks.append((repo, src, name))

K_IMP = "Boyquotes/kenney-impact-sounds-for-godot"
p = "addons/kenney impact sounds"
for i in range(5):
    add(K_IMP, f"{p}/impact_punch_medium_00{i}.ogg", f"punch_med_{i}.ogg")
    add(K_IMP, f"{p}/impact_punch_heavy_00{i}.ogg", f"punch_heavy_{i}.ogg")
    add(K_IMP, f"{p}/footstep_concrete_00{i}.ogg", f"step_stone_{i}.ogg")
for i in range(3):
    add(K_IMP, f"{p}/impact_soft_heavy_00{i}.ogg", f"heavy_thud_{i}.ogg")
    add(K_IMP, f"{p}/impact_metal_medium_00{i}.ogg", f"metal_med_{i}.ogg")

K_RPG = "Boyquotes/kenney-rpg-audio-for-godot"
p = "addons/kenney rpg audio"
for i in (1, 2, 3):
    add(K_RPG, f"{p}/draw_knife_{i}.ogg", f"knife_draw_{i}.ogg")
add(K_RPG, f"{p}/knife_slice.ogg", "slice_1.ogg")
add(K_RPG, f"{p}/knife_slice_2.ogg", "slice_2.ogg")
add(K_RPG, f"{p}/chop.ogg", "chop.ogg")
for i in range(1, 5):
    add(K_RPG, f"{p}/cloth_{i}.ogg", f"cloth_{i}.ogg")
add(K_RPG, f"{p}/handle_coins.ogg", "coins_1.ogg")
add(K_RPG, f"{p}/handle_coins_2.ogg", "coins_2.ogg")

Z1 = "zuujis-cc0/opengameart-sound-effect"
p = "150-combat-sound-effects/150gameeffectsounds"
for i in range(1, 5):
    add(Z1, f"{p}/04_magic_spells/Fire Spell Impact {i}_s06.wav", f"fire_imp_{i}.wav")
    add(Z1, f"{p}/04_magic_spells/Ice Spell Impact {i}_s06.wav", f"ice_imp_{i}.wav")
    add(Z1, f"{p}/04_magic_spells/Lightning Spell Impact {i}_s06.wav", f"light_imp_{i}.wav")
    add(Z1, f"{p}/04_magic_spells/Earth Spell Impact {i}_s07.wav", f"earth_imp_{i}.wav")
    add(Z1, f"{p}/04_magic_spells/Plant Spell Impact {i}_s07.wav", f"plant_imp_{i}.wav")
add(Z1, f"{p}/04_magic_spells/ElectroZap_s01.wav", "zap_1.wav")
add(Z1, f"{p}/04_magic_spells/PowerZap_01_s01.wav", "zap_2.wav")
add(Z1, f"{p}/04_magic_spells/HeavyZap_s01.wav", "zap_3.wav")
add(Z1, f"{p}/03_explosions_destruction/BlastImpact_01_s01.wav", "blast_1.wav")
add(Z1, f"{p}/03_explosions_destruction/BlastImpact_02_s01.wav", "blast_2.wav")
add(Z1, f"{p}/01_combat_melee/Impact_01_s01.wav", "impact_01.wav")
add(Z1, f"{p}/01_combat_melee/Impact_02_s01.wav", "impact_02.wav")
for i in range(1, 5):
    add(Z1, f"fresh-meat/fresh_meat_audio_0/Fresh Meat Audio/fresh_meat_00{i}.ogg", f"meat_{i}.ogg")
add(Z1, "fresh-meat/fresh_meat_audio_0/Fresh Meat Audio/credits.txt", "_fresh_meat_credits.txt")

Z8 = "zuujis-cc0/opengameart-sound-effect-8"
t1 = "medieval-sound-effects-weapon-textures/medieval_sfx_textures_1_of_2"
t2 = "medieval-sound-effects-weapon-textures/medieval_sfx_textures_2_of_2"
add(Z8, f"{t1}/Katana Swing.wav", "katana_swing_1.wav")
add(Z8, f"{t1}/Katana Draw Fast.wav", "katana_draw_fast.wav")
add(Z8, f"{t1}/Katana Draw Slow.wav", "katana_draw_slow.wav")
add(Z8, f"{t2}/Sabre Swing.wav", "sabre_swing_1.wav")
add(Z8, f"{t2}/Axe Swing.wav", "axe_swing_1.wav")
w1 = "medieval-sound-effects-weapon-impacts/medieval_sfx_weapon_on_weapon_1_of_2"
w2 = "medieval-sound-effects-weapon-impacts/medieval_sfx_weapon_on_weapon_2_of_2"
add(Z8, f"{w1}/Norse Sword Katana Blade on Blade.wav", "clash_steel_1.wav")
add(Z8, f"{w1}/Sabre Katana Blade on Blade.wav", "clash_steel_2.wav")
add(Z8, f"{w2}/Sabre Norse Sword Blade on Blade.wav", "clash_steel_3.wav")
add(Z8, "potion-master/potionmaster.mp3", "potion_1.mp3")
add(Z8, "potion-master/potionmaste3daudio_0.mp3", "potion_2.mp3")

Z9 = "zuujis-cc0/opengameart-sound-effect-9"
for i in range(1, 7):
    add(Z9, f"20-sword-sound-effects-attacks-and-clashes/sword_-_starninjas_1/sword - StarNinjas/sword.{i}.ogg", f"sword_atk_{i}.ogg")
for i in range(1, 5):
    add(Z9, f"20-sword-sound-effects-attacks-and-clashes/sword_clash_-_starninjas_0/sword_clash.{i}.ogg", f"sword_clash_{i}.ogg")
    add(Z9, f"10-impactshield-blocks/impact_-_starninjas/impact.{i}.ogg", f"shield_blk_{i}.ogg")
    add(Z9, f"100-cc0-sfx-2/sfx_100_v2/sfx100v2_{'air_0' if False else ''}", "_unused") if False else None
sfx100 = "100-cc0-sfx-2/sfx_100_v2"
add(Z9, f"{sfx100}/sfx100v2_thunder_01.ogg", "thunder_real_1.ogg")
for i in range(1, 4):
    add(Z9, f"{sfx100}/sfx100v2_air_0{i}.ogg", f"air_whoosh_{i}.ogg")
    add(Z9, f"{sfx100}/sfx100v2_hit_0{i}.ogg", f"sfx100_hit_{i}.ogg")
    add(Z9, f"{sfx100}/sfx100v2_stones_0{i}.ogg", f"stones_{i}.ogg")
    add(Z9, f"{sfx100}/sfx100v2_metal_0{i}.ogg", f"metal_{i}.ogg")
add(Z9, "fabric-rustling/rustling.ogg", "cloth_rustle.ogg")
add(Z9, "air-woosh-move/air_move.wav", "air_move.wav")

Z3 = "zuujis-cc0/opengameart-sound-effect-3"
add(Z3, "air-whoosh/whoosh2_0.wav", "whoosh_extra_1.wav")


def download(task):
    repo, src, name = task
    url = f"https://api.github.com/repos/{repo}/contents/{urllib.parse.quote(src, safe='/')}"
    req = urllib.request.Request(url, headers={
        "Authorization": f"Bearer {TOKEN}",
        "Accept": "application/vnd.github.raw",
        "User-Agent": "InkImmortal-SFX-Downloader",
    })
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=45) as resp:
                data = resp.read()
            out_path = os.path.join(DEST, name)
            with open(out_path, "wb") as f:
                f.write(data)
            return (name, len(data), None)
        except Exception as e:
            err = str(e)
    return (name, 0, err)


results = []
with ThreadPoolExecutor(max_workers=6) as ex:
    futs = {ex.submit(download, t): t for t in tasks}
    for fu in as_completed(futs):
        results.append(fu.result())

ok = [r for r in results if r[1] > 0]
bad = [r for r in results if r[1] == 0]
print(f"Downloaded {len(ok)}/{len(tasks)} files, total {sum(r[1] for r in ok)/1024/1024:.1f} MB")
for b in bad:
    print("FAIL:", b)

# Save LICENSE files and MANIFEST attribution slices
def fetch_text(repo, path):
    url = f"https://api.github.com/repos/{repo}/contents/{urllib.parse.quote(path, safe='/')}"
    req = urllib.request.Request(url, headers={
        "Authorization": f"Bearer {TOKEN}",
        "Accept": "application/vnd.github.raw",
        "User-Agent": "InkImmortal-SFX-Downloader",
    })
    with urllib.request.urlopen(req, timeout=30) as resp:
        return resp.read().decode("utf-8", errors="replace")

lic_map = {
    K_IMP: "CC0_kenney_impact_sounds.txt",
    K_RPG: "CC0_kenney_rpg_audio.txt",
    Z1: "CC0_zuujis_oga_1.txt",
    Z3: "CC0_zuujis_oga_3.txt",
    Z8: "CC0_zuujis_oga_8.txt",
    Z9: "CC0_zuujis_oga_9.txt",
}
for repo, fname in lic_map.items():
    try:
        txt = fetch_text(repo, "LICENSE")
        with open(os.path.join(LIC_DIR, fname), "w", encoding="utf-8") as f:
            f.write(txt)
        print("saved license", fname)
    except Exception as e:
        print("license err", repo, e)

# Extract MANIFEST.tsv lines for packs we used
packs_of_interest = [
    "150-combat-sound-effects", "fresh-meat", "medieval-sound-effects-weapon",
    "potion-master", "20-sword-sound-effects", "10-impactshield-blocks",
    "100-cc0-sfx-2", "fabric-rustling", "air-woosh-move", "air-whoosh",
]
manifest_out = []
for repo in [Z1, Z3, Z8, Z9]:
    try:
        tsv = fetch_text(repo, "MANIFEST.tsv")
        for line in tsv.splitlines():
            if any(p in line for p in packs_of_interest):
                manifest_out.append(f"[{repo}] {line[:600]}")
    except Exception as e:
        print("manifest err", repo, e)

# move fresh meat credits out of audio lib into docs/licenses
fm_src = os.path.join(DEST, "_fresh_meat_credits.txt")
if os.path.exists(fm_src):
    os.replace(fm_src, os.path.join(LIC_DIR, "fresh_meat_credits.txt"))

with open(os.path.join(LIC_DIR, "audio_github_sources.txt"), "w", encoding="utf-8") as f:
    f.write("GitHub CC0 Audio Sources for Ink Immortal\n")
    f.write("=========================================\n\n")
    f.write("1. Boyquotes/kenney-impact-sounds-for-godot (Kenney Impact Sounds, CC0 1.0)\n")
    f.write("2. Boyquotes/kenney-rpg-audio-for-godot (Kenney RPG Audio, CC0 1.0)\n")
    f.write("3. zuujis-cc0/opengameart-sound-effect & -3, -8, -9 (OpenGameArt CC0 sound packs mirror, CC0 1.0)\n")
    f.write("   - 150 Game Effects Sounds (fire/ice/lightning/earth/plant impacts, electro zaps, blasts)\n")
    f.write("   - Fresh Meat Audio (fleshy impact)\n")
    f.write("   - Medieval Weapon Textures & Impacts (Katana/Sabre swing & draw, blade-on-blade)\n")
    f.write("   - StarNinjas 20 Sword SFX & Impact Shield Blocks\n")
    f.write("   - 100 CC0 SFX v2 (thunder, air whoosh, hit, stones, metal)\n")
    f.write("   - air-woosh-move, air-whoosh, fabric-rustling, potion-master\n\n")
    f.write("Relevant MANIFEST.tsv provenance lines:\n")
    f.write("\n".join(manifest_out))
print("provenance lines:", len(manifest_out))
