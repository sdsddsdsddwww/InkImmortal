# 墨仙途 Ink Immortal

中国仙侠版《哈迪斯》：**手绘写实、暗夜地牢色调、45° 斜俯视 2.5D 修仙肉鸽（Roguelike）**。Godot 4.8（Forward+ / Vulkan）制作，Blender 4.5.2 建模与动画，技能特效取自网络 CC0 资源库。

十年前血夜，血蚀魔宗宗主墨渊麾下的**墨甲妖将**血洗青云剑宗满门三百一十七口，师父玄清真人燃魂封山、把小徒弟云逸送下山。十年后云逸归来——**先在山门闲逛**（参拜师魂、静修台打坐修炼、铸剑炉淬炼兵刃），准备妥当再踏入古传送阵直入妖渊，五重妖潮一路打到妖将殿，**斩杀墨甲妖将，雪这笔血仇**。

> **关于「《哈迪斯》那种 2.5D」**：Hades 不是纯 2D 也不是自由视角 3D，而是「手绘设定 → 3D 建模 + 手绘贴图 + 黑色描边 → 实时 3D 渲染 + 固定 45° 斜俯视镜头」。本作按同一路线：正常比例（7.5 头身、1.80 m）3D 立体角色 + 3D 场景（三面围墙、壁柱、垛口、角楼、前景框景柱），**战斗镜头 45° 斜俯视（俯角 ≈ 43°，水平距离 15.6 m / 高 14.6 m）**，山门镜头更广（俯角 ≈ 39°），镜头随主角平滑跟随、Boss 在场时焦点向妖将偏移。

> 全流程：**手绘设定图设计 → Blender 建模/绑定/烘焙动作 → 网络 CC0 特效资源库 → Godot 实机 → 实机回归截图验收 → GitHub 版本管理**。全部产物在 `E:\GODOT\InkImmortal`（运行期临时与用户目录均重定向到 E 盘）。此前一轮「纯 2D 俯视精灵版」保留在分支 `2d-topdown` 作备份。

## 直接运行

- Windows：双击 **`启动墨仙途-独显.bat`**（`build/` 里也放了一份）——用 Forward+ (Vulkan) 在独显 NVIDIA GTX 1650 上跑（实测垂直同步 60 帧锁满）。
- `build/InkImmortal.exe` 是单文件可执行（已内嵌 pck，~161 MB，无需安装）；直接双击时引擎在本机会默认挑到核显 Intel UHD 630（Forward+ 下只有 15~25 帧），所以建议走上面的独显启动器。换到别的电脑若 0 号设备不是独显，直接双击 `InkImmortal.exe` 让引擎自选即可。
- 渲染管线：**Forward+（Vulkan 1.x）**，需显卡支持 Vulkan；详见下文「渲染管线（Forward+）」。
- 从源码运行：`Godot_v4.8-stable_win64_console.exe --gpu-index 0 --path E:\GODOT\InkImmortal`

## 操作

| 场景 | 按键 | 作用 |
| --- | --- | --- |
| 菜单 | 点击「踏 入 山 门」 | 进入三页序章（血夜 / 归山 / 复仇）后进入山门 |
| 移动（山门 / 战斗） | `W` `A` `S` `D` 或方向键 | **屏幕相对移动**（画面上=画面上方，镜头为 45° 斜俯视）；角色自动面向鼠标 |
| 交互（山门） | `F` | 在师魂 / 静修台 / 铸剑炉 / 古传送阵旁触发面板 |
| 瞄准（战斗） | 鼠标移动 | 决定出拳朝向、剑气方向、天雷落点 |
| 拳脚三连（平时） | 鼠标左键 | 左刺拳 → 右重拳 → 鞭腿侧踹；**平时只能用拳脚**，不出剑气；命中积攒**剑意**（命中 1 层，一拳同时打中 ≥2 妖则 2 层，满 3 层） |
| 拔剑出鞘 | `R` 或 鼠标右键（剑意满 3 层） | 探手拔剑（0.30 s，短无敌）→ 手剑出鞘、背鞘隐藏；**出鞘持续 9 秒**（剑三连每次 +0.5 秒，上限 11 秒），倒计时归零自动收剑入鞘 |
| 剑三连（出鞘后） | 鼠标左键 | 斜劈 → 反撩 → 突刺，每段激荡远程剑气（剑罡） |
| 天雷诀 | `Q` | 准星处（12 m 内）标记 0.42 s 后落雷：范围 3.0 m、42 伤害、3.6 s 冷却 |
| 万剑归宗 | `E` | 8 柄飞剑环绕剑阵 5 s，每 0.34 s 斩击环带内妖物 11 伤害，9 s 冷却 |
| 御风步 | `空格` | 向移动方向（静止时面向）瞬移 6.4 m，0.34 s 无敌，1.5 s 冷却 |
| 顿悟（三选一） | 点击卡牌 或 `1` `2` `3` | 择一神通，卡牌品阶越高越稀有 |
| 暂歇 | `Esc` | 暂停 / 继续（继续、重新入世、返回山门） |

## 玩法

### 一、山门（开局先在这里闲逛，不直接进战斗）

山门是一座暗夜石台：四角楼、三面围墙与垛口、壁柱火盆、牌坊、竹枫松、石灯香炉、云海远山。可去之处：

| 地点 | 交互 | 作用 |
| --- | --- | --- |
| 师魂 · 玄清真人（西北） | `F` 参拜 | 听师父残魂讲复仇往事；**斩杀墨甲妖将后台词更新** |
| 静修台（中偏西） | `F` 打坐修炼 | 打坐 `Meditate`，花灵石提升「山门修炼」重数（10 重：初入山门 → 引气入体 → 炼气小成 → … → 化神一线）；花费 40 + 30 × 当前重数。每重：气血 +12、剑罡 +1.4、天雷 +2 / 范围 +0.12、移速 +0.05；≥3 重再 +8% 出招体积 |
| 铸剑炉（东） | `F` 炼器升级 | 三件装备各 5 重：**青锋剑**（60 起，每重 +45；每重 剑罡 +4、气劲 ×1.05，≥3 重穿透 +1）、**玄墨道袍**（55 起，每重 +40；每重 气血 +16、金钟护盾 +6）、**护心玉**（50 起，每重 +40；每重 天雷 +5、调息 +0.25/s、修为 +0.06） |
| 古传送阵（南） | `F` 入妖渊 | 启程进入战斗（五重妖潮） |

山门成长**跨局永久保留**（写入存档 `hub` 段）；每次入渊/阵亡带回的灵石入库。

### 二、妖渊五重

1. 第一重 · 妖潮初现（八卦玄台）：6 只墨妖狼
2. 第二重 · 纸傀夜行（八卦玄台）：狼 + 纸傀儡 + 鬼火
3. 第三重 · 血月竹林（血月竹林）：狼群 + 纸傀儡 + 鬼火
4. 第四重 · 竹海伏兵（血月竹林）：妖将·纸傀儡（精英）+ 狼 / 鬼火
5. 第五重 · 妖将殿（赤红大殿）：**墨甲妖将**（Boss，680 气血）+ 鬼火

清空一重后调息 2.2 秒：气血 +18、灵石 +12，随后下一重压境。妖物陨落掉灵韵（7.5 m 内自动吸附），攒满修为提升境界名（炼气一层 → …），每次突破必定三选一「顿悟」神通。

**Boss 机制**：气血 <67% 召 2 只鬼火；<34% 再召 3 只并**狂怒**（移速 +18%、冷却缩短）；近身砸地（3.35 m 预警圈）与远距冲锋（蓄力条 + 墨烟突进）均有地面预警。

**结算星级**：渡劫成功且气血 ≥55% ★★★ 天仙；渡劫成功 ★★ 真仙；身陨于第三重及以后 ★ 散仙；前两重 ☆ 凡夫。

### 三、十八种神通（四档品阶）

抽取权重：凡品 10 · 灵品 7 · 玄品 4.5 · 天品 2；已满级神通不再进池；三张卡不重复。

| 品阶 | 神通 | 效果 | 上限 |
| --- | --- | --- | --- |
| 凡 | 剑心通明 | 剑气 / 剑罡伤害 +20% | 5 |
| 凡 | 踏风诀 | 移动速度 +10% | 4 |
| 凡 | 淬体诀 | 气血上限 +25 并立刻恢复 25 | 5 |
| 凡 | 聚气术 | 灵韵修为 +20% | 3 |
| 凡 | 春生诀 | 每秒恢复 1.2 气血 | 3 |
| 灵 | 剑气纵横 | 剑气 / 剑罡 +1 道（扇形展开） | 2 |
| 灵 | 雷法精通 | 天雷冷却 -20%、范围 +15% | 3 |
| 灵 | 剑阵扩张 | 飞剑 +2 柄 | 3 |
| 灵 | 御风凝气 | 御风步冷却 -25% | 3 |
| 灵 | 荆棘 | 受击反震四周 16 伤害 | 2 |
| 灵 | 踏风破 | 御风步穿过的妖物受 26 伤害 | 2 |
| 玄 | 雷链 | 天雷向附近妖物弹射 1 道连锁雷（50%） | 2 |
| 玄 | 剑阵噬灵 | 飞剑伤害 +35% | 3 |
| 玄 | 金钟罩 | +30 护盾，碎裂 12 秒后自行重凝 | 3 |
| 玄 | 星陨 | 每 6 秒星雷轰击最近妖物；再选间隔 -25% | 2 |
| 玄 | 雷罚 | 天雷落点追加 2 道余雷（60%） | 2 |
| 天 | 杀意 | 每击杀 +3% 伤害，最多 10 层 | 1 |
| 天 | 太虚剑意 | 剑气穿透 +2、体积/判定 +25% | 2 |

### 四、存档

- 导出版 `InkImmortal.exe`：存档写在 exe 同目录 `InkImmortal_save.cfg`（便携）。
- 编辑器 / 回归测试：`user://save.cfg`（回归时 APPDATA 指向 `E:\GODOT\appdata`）。
- `best`：最高境界 / 星数 / 用时 / 入妖渊次数；`hub`：灵石、修炼重数、三件装备等级、复仇进度 `boss_slain`、次数 `runs`。

## 主角动画与「去滑步」武打系统

模型 `assets/models/hero.glb`（1.88 MB）：主角 `Hero` + 手部剑 `HeroSword` + 背鞘 `HeroSheath` 三个网格共享 20 根骨骼（含马尾摆骨），每网格各自套墨线描边壳；`tools/hero25d_build.py` 程序化建模 + 关键姿态插值烘焙出 **18 段动画**：

| 类别 | 动作 | 说明 |
| --- | --- | --- |
| 移动 | `Idle`(48f 循环) / `Walk`(24f) / `Run`(16f) | 按 8 相位步态表插值（脚跟着地→承重→支撑→提踵→蹬离→屈膝提脚→前摆→伸膝）；叠加骨盆/胸反向扭转、反相摆臂、肘屈曲、马尾披风滞后、髋侧移 |
| 拳脚 | `Punch1`(12f 左刺拳) / `Punch2`(14f 右重拳) / `Kick3`(20f 右鞭腿侧踹) | 起手式 `GUARD` 侧身双拳护颌 → 拧腰蓄势 → 直出 / 蹬地转胯爆冲 / 提膝拧胯侧踹 → 回架 |
| 拔剑 | `DrawSword`(16f) / `Sheathe`(12f) | 右臂横过胸前探向左肩剑柄 → 抽出 → 向右下挥洒成持剑架势；收剑按入鞘口 |
| 剑招 | `Attack1`(14f 斜劈) / `Attack2`(14f 反撩) / `Attack3`(20f 突刺) / `Heavy`(26f) | 出鞘后使用 |
| 其他 | `Cast`(22f) / `Dash`(10f) / `Hit`(10f) / `Death`(28f) / `Meditate`(48f 循环) / `Victory`(40f) | |

**自动贴地**：每个姿态设置完骨骼后 `view_layer.update()`，取双脚鞋底 9 个采样点的最低 z，把髋骨沿世界 Z 修正到 0 → 鞋底永远踩在地面（死亡动作除外）。

**实测步幅（Blender 内测量）**：Walk 单步步幅 0.775 m / 周期 1.0 s → 自然步速 **1.55 m/s**（24 帧中 13 帧有脚着地）；Run 步幅 1.162 m / 周期 0.667 s → 自然步速 **3.485 m/s**（16 帧中 9 帧着地）。

**Godot 侧不打滑的做法（`scripts/hero.gd`）**：
- 移动是速度矢量加减速（加速 34 / 减速 42 m/s²），不是贴图平移：起步蹬地、松键带惯性刹停、出招硬直里刹步，御风步才瞬移。
- 奔跑播放速率 = **实际地面速度 / 自然步速**（`speed_scale = spd / NAT_RUN`，限幅 0.55–2.35）→ 迈步频率与真实位移严格匹配；山门闲逛（2.9 m/s）同样用 `Walk` 速率对齐，并保留加减速。
- 战斗移动 6.3 m/s 时 Run 快放约 1.8 倍，脚不打滑。

**打击感（拳拳到肉）**：
- 拳脚出招带**垫步进身**（lunge 0.075–0.12 s），命中：顿帧 0.105 s（重击） / 0.062 s、镜头震屏、FOV punch、暖金冲击 `vfx.impact` + 火星 + 墨滴、`sfx_hit` 降调闷响、伤害数字暖白色放大；`Punch2` 额外 punch(0.14)。拳脚**不产生刀光**，只有拳风；`Kick3` 才有金色腿风弧。
- 剑招才有青白月牙刀光 / 突刺残影 / 剑气弹道；`DrawSword` 完成瞬间剑鸣 + 青环 + 14 号 flipbook 爆发 +「剑出鞘！」浮动字。

**多角度动作设定图**（Blender 三机位渲染后拼图）：`docs/design/actions/hero25d_actions_front.png`、`hero25d_actions_side.png`、`hero25d_actions_q45.png`（45° 斜俯视机位）、`hero25d_turnaround_8dir.png`（8 方向转面）。

## 美术与特效管线

1. **先设计图**：`docs/design/concept/hero_turnaround.png`（初版四视图）、`hero_turnaround_v2.png`（7.5 头身三视图，菜单主角图来源）、`arena_scene.png` / `arena_topdown_v2.png`（八卦台俯视图，菜单背景）、`enemies_sheet.png` / `enemies_sheet_v2.png`（墨妖狼 / 鬼火 / 纸傀儡 / 墨甲妖将）、`vfx_sheet.png`（技能特效板）。
2. **Blender 建模**：`tools/ink_lib.py` 共享图元/材质/描边/导出；`tools/hero25d_build.py` 当前主角（暗色写实：黑底红纹道袍、红披风、马尾、背后剑鞘），`tools/world_build.py` 建 4 妖物 + 9 场景道具。
3. **网络资源库特效**（OpenGameArt CC0，zip 原件在 `assets/vfx/raw/` 不入库）：14 套 8×8 flipbook（`particlefx_01..14.png`）+ 16 张白色 RGBA 光晕/星芒贴图（`sprites/*_a.png`）；`scripts/vfx.gd` 里组合程序化锯齿闪电、剑气、法阵、预警圈、落地冲击、死亡爆散等。
4. **墨金·书法斩（自研近战刀光卡）**：`tools/gen_slash_vfx.py` 用 Pillow 程序化绘制 6 张 512 贴图输出到 `assets/vfx/slash/`——`slash_gold`（墨金横斩：金边 + 墨体 + 飞白干笔 + 溅墨）、`slash_cyan`（青霜剑弧）、`slash_heavy`（火焰橙宽弧，鞭腿/重击）、`slash_ring`（回旋 310° 环）、`slash_thrust`（竖直枪芒）、`ink_burst`（命中墨爆：墨色放射芒 + 金环 + 金屑）。`vfx.gd` 的 `slash_card()` 以相机朝向的 quad 贴卡（哈迪斯式 2D 刀光感，贴图“上”方向自动对齐出招方向，0.62→1.12 缩放缓动 + alpha 淡出，**MIX alpha 混合**而非加色，避免在暗场景里过曝发白），已接入拳脚第三击（`slash_heavy`）、剑连招斜劈/反撩（`slash_gold`，反手镜像）、突刺（`slash_thrust`）、拔剑出鞘（`slash_ring` + `slash_cyan`）、重击回旋（`slash_ring`）与拳脚命中（`ink_burst`）。
   - 关于 **Mythic Slash VFX（566 Sword Strikes）**：这是 Unity Asset Store 付费资源（$59.99，作者 Livi3d，29 流派含 Ink & Gold / Calligraphy / Spirit / Dragon 等），无免费版/开源版、本机无该包文件，也未使用任何来源不明的搬运资源；因此按其“墨金 · 书法笔触斩”的气质在工程内自研了上述刀光卡替代。若日后购买了该资源包，把其贴图/序列帧放入 `assets/vfx/` 后可复用 `slash_card()` 直接替换贴图路径。
5. **VFX 大包（50 张 1024×1024）**：`tools/gen_vfx_pack.py`（纯 Pillow，约 47 秒生成）输出到 `assets/vfx/pack/`，是原来的 6 张刀光卡的“加大加大版”素材库：
   - `slash_*`（20 张）：gold_wide / gold_thin / gold_cross / crimson / blood_moon / violet_bolt / thunder_arc / frost / jade / ember / wind / double_ring / spiral / ink_crescent / feather / dragon_jade / petal / thrust_cyan / thrust_crimson / trident；
   - `magic_*`（19 张）：bagua_gold / bagua_cyan / bagua_crimson / hexagram / talisman_thunder / talisman_fire / ice_lotus / flame_swirl / poison_cloud / ghost_flame / star_rain / ink_swirl / sword_array / spirit_orb / moon_halo / smoke_curtain / petal_storm / thunder_storm / taiji_ink；
   - `melee_*`（11 张）：punch_burst / punch_ring / palm_qi / ground_crack / dust_dash / shockwave / fist_impact / kick_arc / guard_spark / parry_flash / ink_splat；
   - 总览拼图 `_pack_sheet.png`。`vfx.gd` 的 `pack_card(kind, pos, dir, size, dur, tint, spin, lift, fwd)` 直接贴卡（`magic_*` 自动正对镜头竖直陈列，其余沿出手方向展开）；已接入：拔剑出鞘（`magic_bagua_gold`）、鞭腿（`melee_kick_arc`）、万剑归宗（`magic_sword_array`）、天雷诀（`magic_thunder_storm` + `magic_talisman_thunder`）、妖将砸地（`magic_bagua_crimson` + `melee_shockwave`）、Boss 伏诛（`magic_hexagram` + `melee_guard_spark`）、小妖溃散（`melee_ink_splat`）、御风步（`slash_wind`）、升级（`magic_spirit_orb` + `magic_bagua_gold`）。其余贴图已入库，可随时在 `hero.gd` / `vfx.gd` 里用 `pack_card("名字", ...)` 调用。
6. **Hovl 风格 · 写实加色特效（26 张 1024×1024）**：`tools/gen_real_vfx.py` 输出到 `assets/vfx/real/`，`vfx.gd` 的 `add_card(kind, pos, dir, size, dur, tint, spin, lift, fwd)` 以 **ADD 加色混合** 贴卡（纯光色 + 白热核心 + 柔光晕，无黑体）：
   - 柔光 `real_glow_{white,gold,cyan,violet}`；星芒 `real_star_flare` / `real_star_flare_cyan`；冲击环 `real_shock_ring` / `real_shock_ring_thick`；刀光拖尾 `real_slash_trail` / `real_slash_trail_cyan`；
   - 火花 `real_spark_burst` / `real_spark_burst_cyan` / `real_spark_dots`；能量球 `real_energy_orb` / `real_energy_orb_fire`；雷电 `real_lightning_bolt` / `real_lightning_arc`；火焰 `real_fire_burst`；烟团 `real_smoke_puff`；
   - 光柱 `real_light_pillar`；符文环 `real_rune_ring`；冰系 `real_ice_shards` / `real_ice_lotus`；紫涡 `real_plasma_swirl`；命中星爆 `real_impact_burst`；余烬地裂 `real_ember_cracks`。
   - 已接入：拳脚/重击命中（`real_impact_burst` + 大命中 `real_spark_burst`）、鞭腿（`real_slash_trail`）、拔剑出鞘（`real_star_flare_cyan` + `real_shock_ring`）、万剑归宗（`real_rune_ring`）、天雷诀（`real_lightning_bolt` + `real_shock_ring`）、妖将砸地（`real_fire_burst` + `real_shock_ring_thick` + `real_smoke_puff`）、Boss 伏诛（`real_spark_burst` + `real_star_flare`）、小妖溃散（`real_smoke_puff` + `real_spark_dots`）、御风步（`real_smoke_puff`）、升级（`real_light_pillar` + `real_star_flare`）、剑气（`real_slash_trail_cyan`）、回血（`real_glow_cyan`）。
   - 关于 **RPG VFX Bundle**：这是 Unity Asset Store 上 **Hovl Studio** 的付费资源（$48，Unity 预制体/粒子/着色器，URP/HDRP），无免费/开源版；本机 E 盘与用户目录均未搜到已购的 `.unitypackage`，也未使用任何来源不明的搬运资源。因此按其「写实 ARPG 加色粒子」观感，用 Pillow 自研了上述 26 张加色贴图替代；若日后拿到正版包（贴图/序列帧），放入 `assets/vfx/real/` 后同样可用 `add_card()` 直接调用。
7. **程序化贴图与音效**：`tools/gen_textures.py`、`tools/gen_audio.py`（Pillow + Python 合成 18 个音效）。
8. **光影分层（“Nano Banana 3 × Godot”夜景重打光管线落地）**：参考 2026-12 社区流行的 Nano Banana 3 分层管线（反照率 → 深度/夜景重打光 → 法线 → 前景/远景分层 → Godot 实时合成），在本项目 3D 斜俯视场景里落了四层光：
   - **远景重打光层**：4 张 1024×1024 夜景云海绘景 `assets/textures/light/cloud_{hub,bagua,bamboo,palace}.png`（清冷月照云海 / 紫夜妖雾 / 血月赤云 / 妖殿焰云；总览 `_cloud_sheet.png`），由图像生成模型按“夜景重打光”提示绘制（本机没有 Nano Banana 3 / Gemini 接口，用可用图像模型替代同一环节），替换原来平铺的浅色 `cloud_sea.png`，自发光铺在平台外 280×200 的云海面上，雾把远处压进夜色。
   - **法线层**：`tools/gen_light_layers.py` 对 `stone_floor.png` / `bagua_disc.png` 求亮度高度场 + Sobel 梯度，烘焙切线空间法线 `light/stone_floor_n.png`、`light/bagua_disc_n.png`（石缝/阵纹刻槽为凹），接到石地（`normal_scale 1.6`、粗糙度 0.74、金属高光 0.5）与八卦盘贴花（`normal_scale 1.35`）——月光与火光会在砖缝、卦纹边缘打出高光与暗槽。
   - **体积光层**：`light/light_pool.png`（地面暖光池，每个火盆/炉/阵脚下加色平铺）、`light/light_shaft.png`（丁达尔光柱，火源处向下散开的加色 billboard，`_fire_light(shaft=…)`）、`light/mist_band.png`（左右羽化的雾带：`_ground_mist()` 贴地流动雾条 3 条 + `_mist_walls()` 墙外低空雾带 3 片）。
   - **实时阴影与辉光层**：每个场景的 1 盏主火光开 `OmniLight3D` 实时阴影（Compatibility 只支持 `SHADOW_CUBE`；多开掉帧，故限 1 盏），山门/三战斗场景环境光下调（0.42/0.36/0.36/0.40 → 0.26/0.25/0.30/0.28）、月光主光上调、`Environment` 开 `glow_enabled`（强度 0.45、阈值 1.1、加色），让焰心/符阵/加色特效自然溢出柔光，暗部沉黑；对比度 1.16、饱和 1.04；主角随身灯收紧（范围 9.2→8.2、衰减 1.45、能量 2.15/1.95）以让出火盆光池。
   - 脚本 `tools/gen_light_layers.py`（纯 Pillow，约 13 秒）输出到 `assets/textures/light/`，总览 `_light_sheet.png`。

## 工程结构

```
E:\GODOT\InkImmortal
├─ 启动墨仙途-独显.bat             独显启动器：InkImmortal.exe --gpu-index 0（build/ 内有副本）
├─ build/InkImmortal.exe            导出 Windows 单文件可执行（~161 MB，Forward+ 版）
├─ scenes/main.tscn                  主场景
├─ scripts/
│   ├─ main.gd                       主控：状态机（menu/story/hub/playing/draft/paused/dying/ending/result）、45° 镜头、山门面板与成长、妖潮与 Boss、神通、弹道、顿悟、存档、HUD 推送、hitstop/punch/shake
│   ├─ hero.gd                       Hero：加减速移动、屏幕相对输入、拳脚三连→剑意→拔剑→剑三连、天雷/剑阵/御风步、护盾/荆棘、持久成长、动画速率匹配
│   ├─ enemy.gd                      Enemy：墨妖狼 / 纸傀儡 / 鬼火 / 墨甲妖将 AI
│   ├─ arena.gd                      场景：山门 / 八卦玄台 / 血月竹林 / 妖将殿（围墙、壁柱垛口、角楼徽记、火焰、前景框景柱、远山云海月亮、暗色环境光 MOODS、光影分层：光池/光柱/雾带/法线/主火光阴影）
│   ├─ vfx.gd                        特效：CC0 flipbook、粒子爆散、法阵/预警、闪电带、刀光丝带、墨金书法斩 slash_card / hit_burst、VFX 大包 pack_card、写实加色 add_card、拳脚冲击
│   ├─ fx_util.gd                    贴图/材质缓存、billboard/贴地 quad
│   ├─ ui.gd                         菜单、序章、山门 HUD、面板、战斗 HUD（技能槽徽标）、顿悟、暂歇、结算、暗黑后处理
│   └─ star_row.gd                   星级控件
├─ tools/
│   ├─ ink_lib.py                    共享 Blender 库
│   ├─ hero25d_build.py              主角建模 + 18 动作 + 自动贴地 + 步幅测量 + 预览机位（front/side/q45）
│   ├─ compose_hero25d_sheets.py     动作预览拼图
│   ├─ hero2d_build.py / hero_glb_export.py / hero_build.py   上一代主角脚本（备份）
│   ├─ world_build.py                妖物与场景 GLB
│   ├─ gen_textures.py / gen_audio.py / gen_slash_vfx.py（墨金书法斩 6 张）/ gen_vfx_pack.py（VFX 大包 50 张 1024×1024）/ gen_real_vfx.py（Hovl 风格写实加色特效 26 张）/ gen_light_layers.py（法线 2 + 光池/光柱/雾带 3 张）
├─ assets/  models/*.glb · vfx/flip/* · vfx/sprites/* · vfx/slash/*（墨金刀光卡 6 张） · vfx/pack/*（VFX 大包 50 张 + _pack_sheet.png） · vfx/real/*（写实加色 26 张 + _real_sheet.png） · textures/light/*（光影分层：4 张重打光云海 + _cloud_sheet.png、2 张法线、光池/光柱/雾带 + _light_sheet.png） · textures/* · audio/*.wav · fonts/*
├─ docs/design/concept/*.png         设定图（7 张）
├─ docs/design/actions/*.png         主角 18 动作多角度拼图（front/side/q45 + 8 向转面）
├─ docs/shots/*.png                  实机回归截图（38 张）
└─ tests/smoke_runner.gd             实机冒烟回归（109 项断言）
```

## UI 设计参考（GamRef MCP）

- 远程 MCP 已配置（`https://gamref.com/api/mcp`，需 Pro + OAuth，本地未授权时返回 401），界面模式按 GamRef 公开的成熟 HUD 模式落地：
- **HUD 稳定落角**：左上玩家信息（「逸」字徽记、境界 + Lv、修为条、气血条、金钟护盾条）；顶部中央波次题字 + 余妖计数，Boss 战才展开 Boss 名、血条（400 px 宽，含 67% / 34% 刻度）与形态；右上是 用时/斩妖/连斩；底部四个技能槽大字「拳(剑)·雷·阵·风」+ 冷却遮罩 + 剩余秒数，**第 0 槽内嵌状态徽标**：平时显示「剑意 n/3」，满层金色「满 · R 拔剑」，出鞘后变「剑」并显示「出鞘 Ns」，底部键位标签不再重叠。
- **层级与主次**：结算按「结果标题（妖 将 伏 诛 / 魂 归 山 门）→ 副题 → 星级逐颗点亮 → 称号 → 明细 → 主按钮 + 次按钮」。
- **三选一卡牌**：品阶印章（凡/灵/玄/天）、品阶色描边、象形大字、神通名、说明、〔1〕〔2〕〔3〕键位。
- **暗色主题**：全屏暗黑后处理着色器（墨角暗角、颗粒、低血红边），山门卷轴与面板统一黑金朱砂。

## 资源署名

- 粒子序列帧：OpenGameArt **“Animated particle effects #1” by para**（CC0 1.0）。
- 光晕贴图：OpenGameArt **“Lens-Flares and Particles” by hackcraft.de**（CC0 1.0）。
- 字体（SIL OFL 1.1）：Ma Shan Zheng、ZCOOL XiaoWei、ZCOOL KuaiLe、Lilita One。
- 墨金·书法斩刀光卡（`assets/vfx/slash/`，6 张）、VFX 大包（`assets/vfx/pack/`，50 张）、写实加色特效（`assets/vfx/real/`，26 张）：`tools/gen_slash_vfx.py` / `tools/gen_vfx_pack.py` / `tools/gen_real_vfx.py` 原创程序化绘制（未使用 Mythic Slash VFX、RPG VFX Bundle 等任何付费素材）。
- 光影分层贴图（`assets/textures/light/`）：法线图、光池、光柱、雾带由 `tools/gen_light_layers.py` 原创程序化绘制；4 张夜景重打光云海绘景由本项目用图像生成模型原创生成（未使用任何第三方素材）。
- 模型、绑定动画、程序化贴图、音效：本项目脚本原创生成；设定图由图像生成模型按本项目设定绘制。

## 重新生成资源

```powershell
$env:APPDATA='E:\GODOT\appdata'; $env:LOCALAPPDATA='E:\GODOT\cache'
$env:TMP='E:\GODOT\temp'; $env:TEMP='E:\GODOT\temp'; $env:PYTHONPATH='E:\GODOT\pylibs'

python 'E:\GODOT\InkImmortal\tools\gen_textures.py'; python 'E:\GODOT\InkImmortal\tools\gen_audio.py'; python 'E:\GODOT\InkImmortal\tools\gen_slash_vfx.py'; python 'E:\GODOT\InkImmortal\tools\gen_vfx_pack.py'; python 'E:\GODOT\InkImmortal\tools\gen_real_vfx.py'; python 'E:\GODOT\InkImmortal\tools\gen_light_layers.py'

$blender = 'E:\GODOT\tools\blender\blender-4.5.2-windows-x64\blender.exe'
& $blender --background --factory-startup --python 'E:\GODOT\InkImmortal\tools\hero25d_build.py'      # 当前主角 hero.glb（18 动作）
& $blender --background --factory-startup --python 'E:\GODOT\InkImmortal\tools\world_build.py'      # 妖物/场景
& $blender --background --factory-startup --python 'E:\GODOT\InkImmortal\tools\preview_render.py'
python 'E:\GODOT\InkImmortal\tools\compose_hero25d_sheets.py'                                         # 动作拼图

& 'E:\GODOT\Godot_v4.8-stable_win64_console.exe' --headless --path 'E:\GODOT\InkImmortal' --import
```

（动作预览：`$env:H25_PREVIEW='1'; $env:H25_ONLY='Walk,Run,Punch1,Punch2,Kick3,DrawSword,Sheathe'` 再跑 `hero25d_build.py`，帧输出到 `E:\GODOT\temp\hero25d\act_*_{front,side,q}_*.png`。）

## 冒烟回归测试

```powershell
$env:APPDATA='E:\GODOT\appdata'; $env:LOCALAPPDATA='E:\GODOT\cache'; $env:TMP='E:\GODOT\temp'; $env:TEMP='E:\GODOT\temp'
& 'E:\GODOT\Godot_v4.8-stable_win64_console.exe' --gpu-index 0 --path 'E:\GODOT\InkImmortal' --script res://tests/smoke_runner.gd
```

- 运行前自动清理存档；实机渲染 1280×720，截图写 `docs/shots/`。
- 覆盖：菜单暗夜环境与后处理 → 序章三页 → 山门闲逛（模型、WASD 实走、Walk 动画、师魂对话、静修台打坐、铸剑炉三件装备、传送阵面板）→ 进战斗（45° 镜头、围墙模型）→ **初始拳脚态（手剑隐藏、背鞘可见）→ 拳脚三连 Punch1/Punch2/Kick3 + 命中扣血 + 不出剑气 + 攒剑意 → 剑意满拔剑 DrawSword → 手剑可见/背鞘隐藏 → 剑三连 Attack1/Attack2/Attack3 + 剑气** → 天雷诀 → 万剑归宗 → 御风步 → 顿悟三选一 → 暂停 → 五重波次（玄台 / 竹林 / 妖将殿）→ Boss 两阶段（<34% 狂怒）→ 胜利结算 → 重开保留山门成长 → 阵亡 → 回山门师魂新台词 → 回主菜单。
- 最近结果：**109 PASS / 0 FAIL（Forward+ / Vulkan 1.4.357 / NVIDIA GeForce GTX 1650 · Device #0）**，含 6 项光影分层断言（辉光层、光池、光柱、雾带、主火光实时阴影、石地法线）；38 张实机截图已用 Forward+ 重新实拍（`docs/shots/01_menu.png … 35_menu_after.png`）。

## 导出 Windows 版

```powershell
$env:APPDATA='E:\GODOT\editor_data'; $env:LOCALAPPDATA='E:\GODOT\editor_data\cache'
& 'E:\GODOT\Godot_v4.8-stable_win64_console.exe' --headless --path 'E:\GODOT\InkImmortal' --export-release "Windows Desktop" 'E:\GODOT\InkImmortal\build\InkImmortal.exe'
```

导出后把根目录的 `启动墨仙途-独显.bat` 复制一份进 `build/`；验收：`build\启动墨仙途-独显.bat` 双击即玩（或 `InkImmortal.exe --gpu-index 0 --write-movie <目录>/frame.png --fixed-fps 6 --quit-after 16` 抓帧核对画面）。

## 渲染管线（Forward+）

- `project.godot`：`renderer/rendering_method="forward_plus"`、`config/features=("4.8","Forward Plus")`（mobile 覆盖保留 `gl_compatibility`）。
- **辉光重调**（`scripts/main.gd::_build_world`）：Forward+ 的 HDR 辉光比 Compatibility 更亮更散，原参数会把竹林红雾、香炉烟团吹成白块；现为 `glow_intensity 0.30 / glow_strength 0.95 / glow_bloom 0.02 / glow_hdr_threshold 1.25`，火盆焰心、符阵、加色刀光溢出柔光而雾气不再过曝。
- **SSAO 环境光遮蔽**：`ssao_enabled=true、radius 1.4、intensity 1.8、power 1.5`，墙根、柱脚、石缝有接触阴影，立体感更强（Compatibility 下该设置自动忽略）。
- **帧率**（本机 i5-9300H + GTX 1650 4GB + Intel UHD 630）：Forward+ 初测关 vsync 吞吐 GTX 1650（`--gpu-index 0`）菜单 224 / 山门 181 / 玄台 213 / 竹林 157 / 妖将殿 208 fps，开 vsync 60.0 锁满；本次加 SSAO 后冒烟实拍各场景 40~60 fps。核显 UHD 630 跑 Forward+ 只有 15~25 fps，故提供独显启动器。
- 需要 Vulkan 显卡；老机器/无独显可把 `renderer/rendering_method` 改回 `gl_compatibility`（旧版核显 24~35 fps）。

## 镜头与取景（45° 斜俯视）

- 镜头容器绕 Y 轴**固定在 +45° 方位**，位置 = `cam_focus + (R·0.7071, H, R·0.7071)`：战斗 `R=15.6, H=14.6`（俯角 ≈ 43.1°）；山门/剧情 `R=20.6, H=16.6`（俯角 ≈ 38.9°）。菜单为缓慢环绕机位 `(17+sin·3.4, 16.8, 7+cos·3.4)`。
- 因为镜头是 45° 斜俯视，**WASD 是屏幕相对**：输入向量投影到镜头右轴 / 前轴后换算成世界方向。
- 场景为方形围墙院落（`arena.gd::_build_walls`）：四面围墙 + 墙基 + 压顶 + 7 根向场内凸出的壁柱（柱顶垛口、柱础、柱顶火焰）+ 四角楼（基座、塔身、檐口、塔帽、攒尖塔刹、面向场内发光徽记）；另有两根前景框景柱压在镜头近侧角外（可行走半径 13.2 m 之外），强化立体纵深。
- 主角带一盏暖色随身灯（`hero_light`，战斗 1.95 / 山门 2.15 能量，flicker），让暗色道袍在暗夜地牢里依然清晰可读，同时收窄范围与衰减、把地面让给火盆光池。
- 场景色调 MOODS：山门冷蓝紫 / 八卦玄台紫 / 血月竹林青绿 / 妖将殿赤红。

## 设计取舍与已知说明

- **为什么是 2.5D**：Hades 是 3D 模型实时渲染 + 固定斜俯视镜头 + 手绘描边；纯 2D 精灵版保留在分支 `2d-topdown`，需要时可回退。
- **拔剑触发方式**（拳脚命中攒 3 层剑意 → 按 R / 右键出鞘，持续 9 秒）是本作自定的节奏设计：保证「平时只能用拳脚，特定准备（蓄满剑意）才拔剑」，也让拳脚三连有明确的正反馈。
- 角色为分段刚性蒙皮（每部件一个顶点组）+ 关键姿态插值 + 程序化摆动；在暗色写实低多边形风格下轮廓清晰，便于 Blender 脚本稳定重建与批量烘焙。
- 顿悟、暂歇、结算期间世界完全冻结（实体由 `main.gd` 手动 `tick(dt)` 驱动）。
- 渲染器为 **Forward+（Vulkan）**：本机独显 GTX 1650（`--gpu-index 0`）开垂直同步稳定 60 fps；核显 Intel UHD 630 跑 Forward+ 只有 15~25 fps，所以入口是 `启动墨仙途-独显.bat`。命中顿帧时画面会短暂停住属刻意设计。