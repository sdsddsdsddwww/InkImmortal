# 墨仙途 Ink Immortal

手绘水墨风 **2.5D**（《哈迪斯》式）修仙肉鸽（Roguelike）游戏：Godot 4.8 制作，剑修「云逸」独守山门八卦台，迎战五重妖潮与墨甲妖将；拾取灵韵提升境界，每次突破三选一领悟神通（18 种 · 四档品阶），以剑气、天雷诀、万剑归宗、御风步斩妖渡劫，按战果结算 1–3 颗星并记入山门志。

> **关于「2.5D」**：《哈迪斯》（Hades）并非纯 2D，也不是自由视角 3D——它是「手绘 2D 设定图 → 3D 建模 + 手绘贴图 + 黑色描边 → 实时 3D 渲染 + 固定斜俯视镜头」的 2.5D。本作按同一路线实现：正常比例（7.5 头身、1.80 m）的 3D 立体角色与 3D 场景，固定约 52° 俯角斜俯视镜头跟随主角，所有模型套手绘墨线描边壳，菜单/立绘使用手绘水墨设定图。

> 全流程使用 **手绘设定图设计 → Blender 建模/绑定/烘焙动作 → 网络 CC0 特效资源库 → Godot 实机 → 实机回归 → GitHub 版本管理** 的管线，全部产物位于 `E:\GODOT\InkImmortal`（运行期临时与用户目录均重定向到 E 盘，不占用 C 盘）。此前一轮「纯 2D 俯视精灵版」完整保留在分支 `2d-topdown` 作备份。

## 直接运行

- Windows：双击 `build/InkImmortal.exe`（单文件，已内嵌 pck，无需安装）。
- 从源码运行：Godot 4.8 打开本目录按 F5，或
  `Godot_v4.8-stable_win64_console.exe --path E:\GODOT\InkImmortal`

## 工具链运用

| 工具 | 在本项目中的实际用途 | 产物 |
| --- | --- | --- |
| 概念设计（图像生成） | 先出设计图定风格：主角四视图、山门场景、妖物设定、技能特效板；2.5D 改造轮补出「正常比例」主角三视图、俯视八卦台、妖物设定 v2，并直接用作游戏内菜单背景/主角图/妖物图 | `docs/design/concept/*.png`（7 张：v1 四图 + `*_v2` 三图） |
| Blender 4.5.2 | 按设定图程序化建模；**正常比例主角** `hero2d_build.py`（1.80 m / 7.5 头身 / 19 骨骼 / 7 段手作关键姿态动作）建模 + 逐帧烘焙姿态，`hero_glb_export.py` 把烘焙姿态写成 GLB 动画轨道（Idle 49f / Run 17f / Attack 12f / Cast 22f / Dash 10f / Hit 8f / Death 24f）；`hero_build.py` 为 v1 Q 版主角（保留备份）；`world_build.py` 建 4 妖物 + 9 场景道具；全模型套 Solidify 翻法线墨线描边壳 | `tools/ink_lib.py`、`tools/hero2d_build.py`、`tools/hero_glb_export.py`、`tools/hero_build.py`、`tools/world_build.py`、`tools/preview_render.py`；`assets/models/*.glb`（14 个） |
| 网络资源库（OpenGameArt CC0） | 技能特效：14 套 8×8 flipbook 粒子序列（金环、墨爆、墨烟、青环、紫环、金焰环…）与 16 张光晕/星芒贴图 | `assets/vfx/flip/particlefx_01..14.png`、`assets/vfx/sprites/*_a.png` |
| Godot 4.8（GL Compatibility） | 全部玩法、状态机、AI、弹道/定时结算、HUD/顿悟/暂歇/结算 UI、水墨后处理着色器、存档、Windows 导出 | `scripts/*.gd`、`scenes/main.tscn`、`build/InkImmortal.exe` |
| 实机回归 | 带渲染驱动真实主场景：模拟键鼠、走完 菜单→战斗→顿悟→四技能→暂停→五波→Boss→胜利→重开→失败→回菜单 全流程 | `tests/smoke_runner.gd`、`docs/shots/*.png`（17 张） |
| GitHub | 版本管理，源码 + 素材 + 设计图 + 回归截图入库（`.godot/`、`build/`、`assets/vfx/raw/` 不入库） | 本仓库 |
| GamRef MCP（UI 参考） | 远程端点 `https://gamref.com/api/mcp` 已写入 `~/.workbuddy/mcp.json`；该服务需 Pro + OAuth，本地未授权时返回 401，故本轮按 GamRef 公开的成熟游戏 UI 模式落地（见下文「UI 设计参考」） | `scripts/ui.gd` |

## 操作

| 场景 | 按键 | 作用 |
| --- | --- | --- |
| 菜单 | 鼠标点击「踏 入 山 门」 | 开始一局 |
| 移动 | `W` `A` `S` `D` 或方向键 | 御风走位（角色自动面向鼠标） |
| 瞄准 | 鼠标移动 | 决定剑气方向、天雷落点 |
| 剑气 | 鼠标左键（可按住连发） | 向瞄准方向斩出月牙剑气，0.36 s 间隔、15 伤害、穿透 2 |
| 天雷诀 | `Q` | 在准星处（12 m 内）标记 0.42 s 后落雷：范围 3.0 m、42 伤害、3.6 s 冷却 |
| 万剑归宗 | `E` | 召 8 柄飞剑环绕剑阵 5 s，每 0.34 s 斩击环带内妖物 11 伤害，9 s 冷却 |
| 御风步 | `空格` | 向移动方向（静止时面向）瞬移 6.4 m，0.34 s 无敌，1.5 s 冷却 |
| 顿悟（三选一） | 点击卡牌 或 `1` `2` `3` | 择一神通，卡牌品阶越高越稀有 |
| 暂歇 | `Esc` | 暂停 / 继续（暂停面板可继续、重新入世、返回山门） |
| 结算 | 点击「再入轮回」/「返回山门」 | 重开一局或回菜单（山门志记录更新） |

## 玩法

### 一局流程

1. **五重妖潮**（每重妖潮有开场题字与「余妖」计数）：
   - 第一重 · 妖潮初现：6 只墨妖狼
   - 第二重 · 纸傀夜行：墨妖狼 + 纸傀儡 + 鬼火（远程鬼火弹）
   - 第三重 · 群妖环伺：狼群 + 2 纸傀儡 + 3 鬼火
   - 第四重 · 妖将压境：妖将·纸傀儡（精英：2.2× 气血、1.22× 体型、1.25× 伤害）
   - 第五重 · 斩将渡劫：**墨甲妖将**（Boss，680 气血）+ 鬼火
2. **妖潮暂退**：清空一重后调息 2.2 秒，回复 18 点气血，随后下一重压境。
3. **灵韵与境界**：妖物陨落掉落灵韵（青色星珠），7.5 m 内自动吸附；攒满修为提升境界（炼气一层 → … → 化神初期，共 18 个境界名），**每次突破必定三选一领悟神通**；一次拾取连升多级会连续顿悟。
4. **Boss 机制**：墨甲妖将血量低于 **67%** 时召来 2 只鬼火；低于 **34%** 时再召 3 只并进入**狂怒**（移速 +18%、砸地/冲锋冷却缩短）；近身砸地（3.35 m 预警圈）与远距冲锋（蓄力条 + 墨烟突进）均有地面预警。
5. **结算星级**：

| 战果 | 星级 | 称号 |
| --- | --- | --- |
| 渡劫成功且剩余气血 ≥ 55% | ★★★ | 天仙 |
| 渡劫成功但气血未复 | ★★ | 真仙 |
| 身陨于第三重及以后 | ★ | 散仙 |
| 身陨于前两重 | ☆ | 凡夫 |

### 十八种神通（四档品阶）

抽取权重：凡品 10 · 灵品 7 · 玄品 4.5 · 天品 2；已达上限的神通不再进入卡池；三张卡不重复。

| 品阶 | 神通 | 效果 | 上限 |
| --- | --- | --- | --- |
| 凡 | 剑心通明 | 剑气伤害 +20% | 5 |
| 凡 | 踏风诀 | 移动速度 +10% | 4 |
| 凡 | 淬体诀 | 气血上限 +25 并回复 25 | 5 |
| 凡 | 聚气术 | 灵韵修为 +20% | 3 |
| 凡 | 回春术 | 每秒回复 1.2 气血 | 3 |
| 灵 | 剑气纵横 | 剑气 +1 道（扇形展开） | 2 |
| 灵 | 雷法精通 | 天雷冷却 -20%、范围 +15% | 3 |
| 灵 | 剑阵扩张 | 飞剑 +2 柄 | 3 |
| 灵 | 御风回气 | 御风步冷却 -25% | 3 |
| 灵 | 荆棘 | 受击反震四周 16 伤害 | 2 |
| 灵 | 踏风破 | 御风步穿过的妖物受 26 伤害 | 2 |
| 玄 | 雷链 | 天雷向 6.2 m 内妖物弹射连锁雷（50% 伤害） | 2 |
| 玄 | 剑阵噬灵 | 飞剑伤害 +35% | 3 |
| 玄 | 金钟罩 | +30 护盾，碎裂 12 秒后回充 | 3 |
| 玄 | 星陨 | 每 6 秒自动星雷轰击最近妖物；再选间隔 -25%（最低 2.6 秒） | 2 |
| 玄 | 雷罚 | 天雷落点追加 2 道余雷（60% 伤害） | 2 |
| 天 | 杀意 | 每击杀 +3% 伤害，最多 10 层 | 1 |
| 天 | 太虚剑意 | 剑气穿透 +2、体积/判定 +25% | 2 |

### 存档

- 导出版 `InkImmortal.exe`：存档写在 exe 同目录 `InkImmortal_save.cfg`（便携）。
- 编辑器 / 回归测试：`user://save.cfg`（本轮 APPDATA 指向 `E:\GODOT\appdata`）。
- 记录：`best_level` 最高境界、`best_stars` 最高星数、`best_time` 最佳渡劫用时、`runs` 入世次数；菜单「山门志」展示并随结算即时保存。

## 美术与特效管线

1. **先设计图**：`docs/design/concept/hero_turnaround.png`（云逸剑修四视图：斗笠红飘带、白袍墨纹、青玉腰带、背后长剑、红葫芦）、`arena_scene.png`（山巅八卦台、山门牌坊、竹林红枫、石灯香炉、云海远山）、`enemies_sheet.png`（墨妖狼 / 鬼火 / 纸傀儡 / 墨甲妖将）、`vfx_sheet.png`（青白剑气 / 金色天雷 / 飞剑剑阵 / 御风残影）。
   - **2.5D 改造轮的「正常比例」设定图**：`hero_turnaround_v2.png`（7.5 头身、1.80 m 的云逸三视图，直接用作游戏菜单主角图与 `assets/textures/hero_sheet.jpg`）、`arena_topdown_v2.png`（斜俯视八卦台，用作 `assets/textures/menu_bg.jpg`）、`enemies_sheet_v2.png`（墨妖狼/鬼火/纸傀儡/墨甲妖将，用作 `assets/textures/enemies_sheet.jpg`）。
2. **Blender 建模**（`tools/ink_lib.py` 共享调色板与图元；`tools/hero2d_build.py`、`tools/hero_glb_export.py`、`tools/hero_build.py`、`tools/world_build.py`）：
   - **当前角色 `hero.glb`（正常比例，2.5D 版）**：由 `tools/hero2d_build.py` 的 `build_hero()` 按 v2 设定图建模——身高 1.80 m、7.5 头身、19 根骨骼（含马尾摆骨）、单网格分段刚性蒙皮 + `M_InkOutline` 描边壳；`tools/hero_glb_export.py` 逐帧烘焙手作关键姿态，写成 GLB 动画：`Idle(49f loop)` / `Run(17f loop)` / `Attack(12f)` / `Cast(22f)` / `Dash(10f)` / `Hit(8f)` / `Death(24f)`。3D 模型实时转向任意方向（不再受 8 固定朝向帧限制）。
   - **v1 Q 版主角备份**：`tools/hero_build.py`（大头 Q 版，同 19 骨骼 7 动作），已不再作为游戏角色使用。
   - 妖物：`wolf.glb`（朱砂符纹红眼墨狼）、`wisp.glb`（青焰鬼火）、`puppet.glb`（黄纸符人持毛笔长枪）、`boss.glb`（重甲墨甲妖将 + 偃月巨笔 + 披风 + 双角）。
   - 场景：`gate_paifang.glb`（飞檐牌坊 + 匾额 + 对联 + 红灯笼）、`bamboo.glb`、`maple.glb`、`pine.glb`、`stone_lantern.glb`、`censer.glb`（青铜香炉插香）、`rock.glb`、`cloud.glb`、`sword.glb`（飞剑）。
   - `tools/preview_render.py` 在 Blender 内并排渲染全部 GLB 做建模验收。
3. **多角度帧图（v1 备份）**：`hero_build.py` 曾以 8 个水平方向渲染 Idle / Run / Attack / Cast 转面帧与 64 张 35° 序列帧，拼合为 `docs/design/frames/hero_turnaround_8dir.png`、`hero_action_strips.png`；2D 精灵版的 8 方向×7 动作帧图在分支 `2d-topdown`（`docs/design/frames/hero2d_*.png`）。2.5D 主线由 3D 骨骼动画实时渲染，无需预烘焙帧图。
4. **网络资源库特效**：从 OpenGameArt 下载 CC0 素材并整理进工程（zip 原件在 `assets/vfx/raw/`，已排除导出与 Git）：
   - `particlefx_01..14.png`：8×8 帧、每帧 128px 的 64 帧 flipbook（01 金环、02 墨爆、03 墨烟、04 灰烟、05 灰爆、06 金焰环、07 冰青环、08 紫环、09 蓝环、10 橙环、11 橙烟爆、12 橙爆、13 青蓝爆发、14 青蓝环），在 `scripts/vfx.gd` 中由 `flip(idx, …)` 逐帧播放。
   - `sprites/*_a.png`：由灰度光斑转为白色 RGBA 的光晕/星芒/波纹贴图（aura、corona、divine、extendring、iris、nova、pearl、pearlring、pollen、ring、sparkle、star、starring、sun、tunel、wave），用于剑气光晕、鬼火、拾取物、粒子爆散。
   - 资源与自研结合：`thunder_strike()` 组合程序化锯齿闪电带（ImmediateMesh 三角带）+ CC0 flipbook 金环/青环/橙环 + 点光源闪光；`sword_qi` 用程序化月牙墨痕贴地飞行；`boss_slam()` 用 09/10/02/03 flipbook + 墨滴；`death_burst()` 按妖物种类区分墨爆/青焰/大型墨烟。
5. **程序化贴图与音效**（`tools/gen_textures.py`、`tools/gen_audio.py`，纯 Python + Pillow）：宣纸纹理、石砖地面、八卦太极阵盘、月牙剑气、墨点、光晕环、云海、菜单/概念缩略图；18 个合成音效（剑气、命中、天雷蓄力/落雷、剑阵起手/飞剑命中、御风、受伤、陨落、拾取、突破、选牌、Boss 咆哮/砸地、胜利、失败、界面、妖潮题字）。

## 工程结构

```
E:\GODOT\InkImmortal
├─ build/InkImmortal.exe            导出的 Windows 可执行文件（单文件，资源内嵌）
├─ scenes/main.tscn                  主场景（Node3D + main.gd）
├─ scripts/
│   ├─ main.gd                       主控：状态机、妖潮与 Boss 波次、18 神通卡池与顿悟、弹道、天雷/连锁/余雷/星陨定时结算、拾取、镜头、存档、HUD 推送、结算星级
│   ├─ hero.gd                       Hero 类：属性、移动/瞄准、剑气/天雷/剑阵/御风步、受击护盾/荆棘、动画状态切换、神通数值应用
│   ├─ enemy.gd                      Enemy 类：墨妖狼/纸傀儡/鬼火/墨甲妖将 AI（追击、蓄力、砸地预警、冲锋、召唤、狂怒）
│   ├─ arena.gd                      InkArena 类：浮空八卦台、八卦阵盘、山门/竹/枫/松/灯/炉/石/云、远山、花瓣灵光香烟粒子
│   ├─ vfx.gd                        GameVFX 类：CC0 flipbook、粒子爆散、地面法阵/预警、程序化闪电带、各类技能合成效
│   ├─ fx_util.gd                    FxUtil 类：调色板、贴图/材质缓存、billboard 与贴地 quad 工厂
│   ├─ ui.gd                         GameUI 类：水墨菜单卷轴、HUD、三选一「顿悟」、暂歇、结算（星级逐颗点亮）、宣纸颗粒/暗角/低血危境后处理
│   └─ star_row.gd                   StarRow 控件：手绘五角星行（星级逐颗点亮）
├─ tools/
│   ├─ ink_lib.py                    共享 Blender 建模/材质/描边/导出库
│   ├─ hero2d_build.py               正常比例主角建模（1.80 m/19 骨骼/7 段关键姿态/描边）——当前主线角色来源
│   ├─ hero_glb_export.py            把 hero2d_build 的烘焙姿态写成 hero.glb 的 7 条动画轨道
│   ├─ hero_build.py                 v1 Q 版角色建模 + 8 方向转面/动作帧渲染（保留备份）
│   ├─ world_build.py                妖物与场景 13 个 GLB
│   ├─ preview_render.py             GLB 并排验收渲染
│   ├─ gen_textures.py               程序化贴图 + 缩略图
│   └─ gen_audio.py                  18 个音效合成
├─ assets/
│   ├─ models/*.glb                  14 个模型（角色/4 妖物/9 场景）
│   ├─ vfx/flip/*.png                CC0 14 套 64 帧 flipbook
│   ├─ vfx/sprites/*_a.png           CC0 16 张光晕贴图（白色 RGBA）
│   ├─ vfx/raw/                      原始 zip 与解压目录（不入库、不导出）
│   ├─ textures/                     程序化贴图 + 概念缩略图
│   ├─ audio/*.wav                   合成音效
│   └─ fonts/                        Ma Shan Zheng / ZCOOL XiaoWei / ZCOOL KuaiLe / Lilita One（均 OFL）
├─ docs/
│   ├─ design/concept/*.png          7 张概念设计图（v1 四图 + 正常比例 v2 三图）
│   ├─ design/frames/*.png           多角度转面图与动作序列帧拼图
│   └─ shots/*.png                   实机回归截图（17 张）
└─ tests/smoke_runner.gd             实机冒烟回归（79 项断言 + 17 张截图）
```

## UI 设计参考（GamRef MCP）

- 远程 MCP 已配置于 `~/.workbuddy/mcp.json`（`https://gamref.com/api/mcp`）；该服务需 Pro + OAuth 登录，本地未授权时返回 401，因此本轮 UI 依据 GamRef 公开的成熟游戏界面模式落地：
- **HUD 稳定落角、情境化呈现**：左上角常驻玩家信息（朱砂「逸」字境界徽记、境界名 + Lv、青玉修为条、赤红气血条、金钟护盾条仅在获得金钟罩后出现）；顶部中央为波次题字 + 余妖计数，Boss 战才展开 Boss 名、血条（含 67% / 34% 阶段刻度）与「狂怒」状态；右上角为用时/斩妖/灵韵；底部中央四个技能槽以大字「剑·雷·阵·风」+ 冷却遮罩与剩余秒数呈现；键位提示 9 秒后淡出。
- **层级与主次**：结算面板按「结果标题 → 副题 → 星级逐颗点亮 → 称号（天仙/真仙/散仙/凡夫，金色强调）→ 分隔线 → 数据明细 → 新纪录提示 → 主按钮『再入轮回』+ 次按钮『返回山门』」排列，主按钮显著大于次按钮；星级揭晓先于操作按钮出现。
- **三选一卡牌**：每卡包含品阶印章（凡/灵/玄/天）、品阶色边框与光晕、大字象形符（剑/雷/阵/风…）、神通名、说明与〔 1 〕〔 2 〕〔 3 〕键位提示，悬停放大；卡牌边框色与品阶一致。
- **页游式时空一致性**：菜单、HUD、顿悟、暂歇、结算共用同一套宣纸底、墨色描边、朱砂强调、圆角与阴影令牌；全屏宣纸颗粒 + 暗角 + 低血危境红边的后处理层统一整体色调。

## 资源署名

- 粒子序列帧：OpenGameArt **“Animated particle effects #1” by para**（CC0 1.0）— 14 套 8×8 flipbook。
- 光晕贴图：OpenGameArt **“Lens-Flares and Particles” by hackcraft.de**（CC0 1.0）— 16 张光斑转白色 RGBA 贴图。
- 字体（SIL OFL 1.1）：Ma Shan Zheng（马善政体）、ZCOOL XiaoWei（站酷小薇体）、ZCOOL KuaiLe（站酷快乐体）、Lilita One；OFL 文本见 `assets/fonts/*-OFL.txt`。
- 模型、绑定动画、程序化贴图、音效：本项目脚本原创生成。
- 概念设计图：由图像生成模型按本项目设定绘制，再交由 Blender 人工/程序化建模。

## 重新生成资源

```powershell
$env:APPDATA='E:\GODOT\appdata'; $env:LOCALAPPDATA='E:\GODOT\cache'
$env:TMP='E:\GODOT\temp'; $env:TEMP='E:\GODOT\temp'
$env:PYTHONPATH='E:\GODOT\pylibs'   # Pillow

python 'E:\GODOT\InkImmortal\tools\gen_textures.py'
python 'E:\GODOT\InkImmortal\tools\gen_audio.py'

$blender = 'E:\GODOT\tools\blender\blender-4.5.2-windows-x64\blender.exe'
& $blender --background --factory-startup --python 'E:\GODOT\InkImmortal\tools\hero_glb_export.py'   # 当前主线主角 hero.glb（正常比例 + 7 动作）
& $blender --background --factory-startup --python 'E:\GODOT\InkImmortal\tools\hero_build.py'          # v1 Q 版主角（备份，会覆盖 hero.glb，慎用）
& $blender --background --factory-startup --python 'E:\GODOT\InkImmortal\tools\world_build.py'
& $blender --background --factory-startup --python 'E:\GODOT\InkImmortal\tools\preview_render.py'

& 'E:\GODOT\Godot_v4.8-stable_win64_console.exe' --headless --path 'E:\GODOT\InkImmortal' --import
```

## 冒烟回归测试

```powershell
$env:APPDATA='E:\GODOT\appdata'; $env:LOCALAPPDATA='E:\GODOT\cache'; $env:TMP='E:\GODOT\temp'; $env:TEMP='E:\GODOT\temp'
& 'E:\GODOT\Godot_v4.8-stable_win64_console.exe' --path 'E:\GODOT\InkImmortal' --script res://tests/smoke_runner.gd
```

- 运行前自动清理 `user://save.cfg`，保证存档断言确定；实机渲染窗口 1280×720，截图写入 `docs/shots/`。
- 断言覆盖：菜单与山门场景构建、角色 7 段动作导入与循环设置、18 神通 / 4 品阶 / 5 波次表合法性、点击开始、第一重刷新墨妖狼、左键剑气（弹道生成/击杀/连斩）、WASD 移动与灵韵吸附、突破顿悟弹窗与键盘 `2` 选牌 + 属性变化、天雷诀冷却/定时结算/命中伤害、万剑归宗召剑与环带伤害、御风步位移与无敌帧、金钟罩护盾吸收→破盾扣血、Esc 暂停/世界冻结/恢复、自动清完四重并遭遇 Boss、Boss 血量/阶段文字/HUD、67% 与 34% 阈值召唤与狂怒、Boss 击杀进入结算、三星「天仙」/新纪录/山门志星级逐颗点亮、存档文件落盘、重开归零、阵亡→身陨道消→`runs` 累计且历史最佳保留、返回山门并显示最佳境界。
- 最近结果（2.5D 版，正常比例主角 + 近距斜俯视镜头）：**79 PASS / 0 FAIL**（连续 3 次重跑一致），17 张实机截图已更新。

## 导出 Windows 版

```powershell
$env:APPDATA='E:\GODOT\editor_data'; $env:LOCALAPPDATA='E:\GODOT\editor_data\cache'
& 'E:\GODOT\Godot_v4.8-stable_win64_console.exe' --headless --path 'E:\GODOT\InkImmortal' --export-release "Windows Desktop" 'E:\GODOT\InkImmortal\build\InkImmortal.exe'
```

导出预设排除 `tests/*, tools/*, docs/*, build/*, assets/vfx/raw/*`，资源包内嵌单文件；构建约 135 MB。

## 2.5D（《哈迪斯》式）镜头与取景

- 相机 `fov 38`，固定俯角 52.3°，正北朝上；偏移 `cam_focus + (0, 11.0, 8.5)`，注视 `cam_focus + (0, 0.6, 0)`，平滑跟随主角（`main.gd::_update_camera`），主角约占画面 1/5 高，看得清白色道袍、背后长剑与七段动作。
- Boss 在场时镜头焦点向墨甲妖将偏移（偏移量 = 距离限幅 3.4 m × 0.45），保证主角与 Boss 同框。
- 妖物与主角尺寸关系重调：主角 1.80 m（1.0 倍），墨妖狼 `base_scale` 1.24 → 1.1，避免普通小怪高过主角。
- 地面石材压暗到 `Color(0.44, 0.45, 0.48)`，提高白袍主角在浅色八卦阵盘上的可读性。
- 屏幕空间 UI 全部沿用原水墨卷轴体系（HUD 稳定落角、Boss 战才展开血条、底部四技能槽、宣纸颗粒 + 暗角 + 低血危境后处理）。

## 设计取舍与已知说明

- **为什么选 2.5D 而不是纯 2D 精灵**：《哈迪斯》是 3D 模型实时渲染 + 固定斜俯视镜头 + 手绘描边，而不是 2D 序列帧。本作 3D 角色可实时转向任意方向、可套用任意方向打光与镜头震动；此前一轮「纯 2D 俯视精灵版」保留在分支 `2d-topdown`（含 8 方向 7 动作渲染脚本与 2D 版 Godot 工程），需要时可整体回退。
- 角色为单网格刚性蒙皮（每个部件一个顶点组）而非平滑权重，动作为手工关键姿态插值 + 程序化摆动（斗笠飘带、披风、裙摆、步态）；在水墨手绘低多边形风格下轮廓清晰，也便于用 Blender 脚本稳定重建与批量烘焙动画。
- 灵韵星珠在 7.5 m 内自动吸附，超出距离的会留在原地，需要御风走位靠近拾取——这是刻意的风险/收益选择。
- 顿悟期间、暂歇与结算时世界完全冻结（所有实体由 `main.gd` 手动 `tick(dt)` 驱动），不会出现后台掉血或冷却偷偷流逝。
- 菜单背景使用概念图做缓慢推拉；3D 山门场景在进入游戏后呈现。GamRef 远程 MCP 需完成 OAuth 授权后，可在 WorkBuddy 中继续调 `get_pattern_summary` / `get_screen_spec` 做第二轮 UI 像素级对齐。
