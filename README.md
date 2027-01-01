# 墨仙途 Ink Immortal

中国仙侠版《哈迪斯》：**手绘写实、暗夜地牢色调、45° 斜俯视 2.5D 修仙肉鸽（Roguelike）**。Godot 4.8 制作，Blender 4.5.2 建模与动画，技能特效取自网络 CC0 资源库。构筑与局内流转参照国产水墨动作肉鸽《墨境》（Realm of Ink）做了「墨境化」改造：**墨宝（2 槽 · 五行 · 被动 + 主动技）· 墨灵（21 种化形 · 自动墨弹 · 灵技）· 奇珍 · 丹药 · 异常状态 · 清场择路 · 墨铺 · 丹房 · 渡劫 · 山门墨宝阁**。

十年前血夜，血蚀魔宗宗主墨渊麾下的**墨甲妖将**血洗青云剑宗满门三百一十七口，师父玄清真人燃魂封山、把小徒弟云逸送下山。十年后云逸归来——**先在山门闲逛**（参拜师魂、静修台打坐修炼、铸剑炉淬炼兵刃、墨宝阁装配墨宝），准备妥当再踏入古传送阵直入妖渊，五重妖潮一路打到妖将殿，**斩杀墨甲妖将，雪这笔血仇**。

> **关于「《哈迪斯》那种 2.5D」**：Hades 不是纯 2D 也不是自由视角 3D，而是「手绘设定 → 3D 建模 + 手绘贴图 + 黑色描边 → 实时 3D 渲染 + 固定 45° 斜俯视镜头」。本作按同一路线：正常比例（7.5 头身、1.80 m）3D 立体角色 + 3D 场景（三面围墙、壁柱、垛口、角楼、前景框景柱），**战斗镜头 45° 斜俯视（俯角 ≈ 43°，水平距离 15.6 m / 高 14.6 m）**，山门镜头更广（俯角 ≈ 39°），镜头随主角平滑跟随、Boss 在场时焦点向妖将偏移。

> 全流程：**手绘设定图设计 → Blender 建模/绑定/烘焙动作 → 网络 CC0 特效资源库 → Godot 实机 → 实机回归截图验收 → GitHub 版本管理**。全部产物在 `E:\GODOT\InkImmortal`（运行期临时与用户目录均重定向到 E 盘）。此前一轮「纯 2D 俯视精灵版」保留在分支 `2d-topdown` 作备份。


> ## 当前版本：P9 赛博武侠 · 暗黑地牢 · 四职业 BD（双击即玩最新版）
>
> 在原有修仙复仇主线与山门基础上，新增**赛博武侠 + 西方元素（机甲等）+ 暗黑破坏神式随机多房间地牢 + 四职业多流派构筑**（保留 `gl_compatibility` 渲染与 45° 斜俯视拉远暗色地牢镜头）：
>
> - **四职业（正常比例 3D 骨骼模型 + Blender 20 骨骼多段动作）**：剑仙（高频光刃/磁暴飞剑）、法师（秘法执政官/紫晶法杖/弹幕与星陨）、灵魂摆渡人（引魂灯笼/幽绿巨镰/魂域召唤）、武士（鬼面热能太刀/近身连斩）。菜单点击「职业 / 换装」或山门「天机碑」均可自由切换转职，造型、主武器、普攻与 4 个主动技能各不相同。
> - **暗黑式地牢玩法**：南侧古传送阵按 `F` → 选四大区域（霓虹赛博义庄 / 机械剑冢工坊 / 冥河灵魂渡场 / 血蚀西方圣殿）→ 踏入赛博暗黑地牢。每层程序化生成 7–14 个多房间连通地图（战斗房/精英房/宝箱房/圣坛房/镇守妖王 Boss 房），带迷雾探索小地图、新 Boss（圣裁机甲骑士 / 赤霄双刀魔 / 幽冥渡主）与奥钢魔像、机甲骑士等怪物。
> - **鼠标点击移动与攻击 + 看得清的出招节奏**：左键点地自动寻路移动、点怪追击普攻；WASD 随时接管；出招与敌人动作降速且面朝目标，不做纸片滑步。`Q` `E` `R` `Shift` 释放四职业技能、`Space` 闪避、`F` 开宝箱/圣坛/传送门。
> - **战斗中绝不弹选卡界面**：升级自动顿悟并给属性点；所有职业切换、四围属性加点（臂力/灵识/体魄/身法）、6 枚功法符文三槽搭配（暴击流/灵能连发/血魔续航/剑气多重/钢铁坦克/雷灵极速）与词缀装备穿戴出售，统一在山门按 `B` 打开【天机碑 · 赛博修仙功法阁】（或靠近天机碑按 F）完成，铸剑炉可强化词缀装备。
> - **暗黑风 UI 与赛博 BGM/音效**：屏幕左下大红血球 + 蓝法球、底部 8 槽暗铁技能栏、右上迷雾小地图、右下装备拾取词缀列表；战斗音乐替换为 5 首暗黑电子国风合成器 BGM（义庄/熔城/冥河/圣殿/ Boss 战）与 29 个新刀剑/能量/机械/魂啸音效池。击败 Boss 掉落高稀有词缀装备并激活深渊传送门，按 `F` 抉择「继续下一层」或「凯旋归山」。

## 直接运行

- Windows：双击 `build/InkImmortal.exe`（单文件，已内嵌 pck，无需安装）。
- 从源码运行：`Godot_v4.8-stable_win64_console.exe --path E:\GODOT\InkImmortal`

## 操作

| 场景 | 按键 | 作用 |
| --- | --- | --- |
| 菜单 | 点击「踏 入 山 门」 | 进入三页序章（血夜 / 归山 / 复仇）后进入山门 |
| 移动（山门 / 战斗） | `W` `A` `S` `D` 或方向键 | **屏幕相对移动**（画面上=画面上方，镜头为 45° 斜俯视）；**自由移动时身体自动转向移动方向**（不倒走滑步），静止时面向鼠标戒备 |
| 交互（山门） | `F` | 在师魂 / 静修台 / 铸剑炉 / **墨宝阁** / 古传送阵旁触发面板 |
| 瞄准（战斗） | 鼠标移动 | 出手瞬间朝鼠标目标甩招（前摇微追踪、命中后锁朝向收势），决定剑气方向与天雷落点 |
| 拳脚三连（平时） | 鼠标左键 | 左刺拳（0.18s 前摇命中）→ 右重拳（0.23s）→ 鞭腿侧踹（0.24s 脚速峰值帧）；**平时只能用拳脚**，不出剑气；命中积攒**剑意**（命中 1 层，一拳同时打中 ≥2 妖则 2 层，满 3 层） |
| 拔剑出鞘 | `R` 或 鼠标右键（剑意满 3 层） | 探手拔剑（0.33s 拔刃出鞘帧，真实拔刀金属声，短无敌）→ 手剑出鞘、背鞘隐藏；**出鞘持续 9 秒**（剑三连每次 +0.5 秒，上限 11 秒），倒计时归零自动收剑入鞘 |
| 剑三连（出鞘后） | 鼠标左键 | 斜劈（0.35s 落刀帧）→ 反撩（0.21s 翻腕前摇）→ 突刺（0.28s 弓步突刺帧），每段在命中帧才激荡远程剑气（剑罡） |
| 天雷诀 | `Q` | 扬手甩诀前摇后，准星处（12 m 内）法阵标记 0.50 s 落雷：范围 3.0 m、42 伤害、3.6 s 冷却 |
| 万剑归宗 | `E` | 掐诀起势后 8 柄飞剑环绕剑阵 5 s，每 0.34 s 斩击环带内妖物 11 伤害，9 s 冷却 |
| 御风步 | `空格` | 向移动方向（面朝闪避方向）翻滚/突进 **3.6 m**（0.30 s），0.36 s 无敌，1.5 s 冷却 |
| 墨宝主动技 | `1` / `2` | 释放第 1 / 第 2 槽墨宝的主动技（各自独立冷却，槽上显示倒计时与「就绪」徽标） |
| 择路（清场后） | 点击卡牌 或 `1` `2` | 二选一决定前路：深入 / 精英妖潮 / 墨铺 / 丹房 / 渡劫 |
| 顿悟（三选一） | 点击卡牌 或 `1` `2` `3` | 择一神通 / 墨宝 / 奇珍，卡牌品阶越高越稀有 |
| 暂歇 | `Esc` | 暂停 / 继续（继续、重新入世、返回山门）；在墨铺 / 丹房按 `Esc` 直接离开入下一重 |

## 玩法

### 一、山门（开局先在这里闲逛，不直接进战斗）

山门是一座暗夜石台：四角楼、三面围墙与垛口、壁柱火盆、牌坊、竹枫松、石灯香炉、云海远山。可去之处：

| 地点 | 交互 | 作用 |
| --- | --- | --- |
| 师魂 · 玄清真人（西北） | `F` 参拜 | 听师父残魂讲复仇往事；**斩杀墨甲妖将后台词更新** |
| 静修台（中偏西） | `F` 打坐修炼 | 打坐 `Meditate`，花灵石提升「山门修炼」重数（10 重：初入山门 → 引气入体 → 炼气小成 → … → 化神一线）；花费 40 + 30 × 当前重数。每重：气血 +12、剑罡 +1.4、天雷 +2 / 范围 +0.12、移速 +0.05；≥3 重再 +8% 出招体积 |
| 铸剑炉（东） | `F` 炼器升级 | 三件装备各 5 重：**青锋剑**（60 起，每重 +45；每重 剑罡 +4、气劲 ×1.05，≥3 重穿透 +1）、**玄墨道袍**（55 起，每重 +40；每重 气血 +16、金钟护盾 +6）、**护心玉**（50 起，每重 +40；每重 天雷 +5、调息 +0.25/s、修为 +0.06） |
| 墨宝阁（西南） | `F` 装配墨宝 | 5 件墨宝（朱雀墨·火 / 白虎墨·金 / 青木墨·木 / 玄冥墨·水 / 镇岳墨·土）二槽装配：默认已带朱雀 + 白虎，其余开光解锁（80 / 100 / 120 灵石）；面板实时显示「两件五行 → 墨灵化形」与被动 / 主动说明，入妖渊即生效（装配进存档） |
| 古传送阵（南） | `F` 入妖渊 | 启程进入战斗（五重妖潮 + 局内择路） |

山门成长**跨局永久保留**（写入存档 `hub` 段）；每次入渊/阵亡带回的灵石入库。

### 二、妖渊五重

1. 第一重 · 妖潮初现（八卦玄台）：6 只墨妖狼
2. 第二重 · 纸傀夜行（八卦玄台）：狼 + 纸傀儡 + 鬼火
3. 第三重 · 血月竹林（血月竹林）：狼群 + 纸傀儡 + 鬼火
4. 第四重 · 竹海伏兵（血月竹林）：妖将·纸傀儡（精英）+ 狼 / 鬼火
5. 第五重 · 妖将殿（赤红大殿）：**墨甲妖将**（Boss，680 气血）+ 鬼火

清空一重后：气血 +18、灵石 +12（精英妖潮 +26），1.05 秒后弹出**「择路」**（2 张路线卡，按 `1` / `2` 自择），不再是自动进下一重：

| 清场节点 | 路线一 | 路线二 |
| --- | --- | --- |
| 第一重后 | 深入 · 第二重（稳妥） | **险途 · 精英妖潮**：第二重刷怪表追加 2 只精英（`elite`：更快、更远、更痛），清场灵石 +26 |
| 第二重后 | 深入 · 第三重（稳妥） | **墨铺 · 荒墟集市**：以灵石换 3 件货（墨宝 / 墨宝升重 / 奇珍 / 丹药）+ 调息回春（气血 +30%，18 灵石）+ 换一批货（15 灵石）+ 离开 |
| 第三重后 | **渡劫 · 天雷试炼**：原地撑过 7 秒，天雷追身落地（红圈预警 0.85 s，命中 16 伤害）；功成得 30 灵石 + 随机奇珍一件 + 回血 15，自动入第四重 | 稳妥 · 直入第四重 |
| 第四重后 | **墨铺 · 荒墟集市**（决战前最后补给） | **丹房 · 五行丹炉**：三枚丹药免费择一服下（本局有效） |

妖物陨落掉灵韵（7.5 m 内自动吸附），攒满修为提升境界名（炼气一层 → …），每次突破必定三选一「顿悟」——牌池除 18 种神通外，还混入**新墨宝**（空槽时）/ **墨宝升重** / **奇珍**。

**Boss 机制**：气血 <67% 召 2 只鬼火；<34% 再召 3 只并**狂怒**（移速 +18%、冷却缩短）；近身砸地（3.35 m 预警圈）与远距冲锋（蓄力条 + 墨烟突进）均有地面预警。

**结算星级**：渡劫成功且气血 ≥55% ★★★ 天仙；渡劫成功 ★★ 真仙；身陨于第三重及以后 ★ 散仙；前两重 ☆ 凡夫。

### 三、《墨境》式构筑（墨宝 · 墨灵 · 奇珍 · 丹药 · 异常）

参考《墨境》的乘区联动做的整套构筑层（数据集中在 `scripts/mojing.gd`，纯静态表；墨灵 3D 节点在 `scripts/ink_pet.gd`）：

| 系统 | 内容 |
| --- | --- |
| **墨宝**（2 槽） | 5 件：朱雀墨（火）· 白虎墨（金）· 青木墨（木）· 玄冥墨（水）· 镇岳墨（土）。每件 = 五行 + 〔被动〕 + 〔主动 · 1/2 键〕，可升至三重（顿悟 / 墨铺），满槽再装会替换第一槽 |
| 朱雀墨 · 火 | 被动：攻击 30%/40%/50% 概率点燃（灼烧 4 s，每秒 6×层数，可叠 5 层）。主动「雀火燎原」（CD 9 s，每重 -8%）：吞噬 6 码内全部灼烧，每层引爆 150%/210%/270% 剑罡 |
| 白虎墨 · 金 | 被动：暴击率 +10%/15%/20%、暴击伤害 +20%/30%/40%。主动「白虎啸风」（CD 8 s）：向前连斩 3 道金风，每道 100%/125%/150% 剑罡 |
| 青木墨 · 木 | 被动：击杀补血 2%/3%/4%，调息 +0.5/1.0/1.5 每秒。主动「青藤缚」（CD 10 s）：缠缚 6.5 码内妖物 2.2 秒并染毒（每秒 15%/23%/31% 剑罡） |
| 玄冥墨 · 水 | 被动：命中令妖物减速 25%/33%/41%，持续 1.8 s。主动「玄冥潮」（CD 9 s）：5.2 码水潮 110%/140%/170% 剑罡，击退并令其易伤 +25%（6 s） |
| 镇岳墨 · 土 | 被动：得护盾 20/30/40 点，破碎 12 秒后重凝。主动「镇岳印」（CD 12 s）：鼠标落点 3.3 码，140%/175%/210% 剑罡并眩晕 1.2 秒（Boss 0.8 秒） |
| **墨灵**（21 形态） | 常随主角身侧的墨核小精灵：每 1.7 秒自动向最近妖物吐**墨弹**（90% 剑罡 × 墨灵倍率），每 13 秒自动放**灵技**（240% 剑罡 × 倍率，范围 4.8 码，命中附带对应五行异常）。形态由两件墨宝的五行决定：**初形 1**（无墨宝）· **单系形态 5** · **同系真形 5**（×1.5 伤害）· **相生 5**（青鸾 / 麒麟 / 白泽 / 玄武 / 青龙，×1.35、灵技范围 +25%）· **相克 5**（穷奇 / 饕餮 / 混沌 / 腾蛇 / 毕方，×1.35、暴击率 +15%）。默认 火 + 金 相克 → **毕方墨灵**（灵技「毕方灼金」） |
| **奇珍**（8 件） | 织光梭（对同一妖物每累计 3 次异常追加 30 真伤）· 同心锁（墨灵伤害 +40%）· 拨浪鼓（墨灵出手间隔 -28%）· 双鱼佩（灵技冷却 -25%）· 朱砂笔（灼烧上限 +3 层、灼烧伤害 +50%）· 玄铁镇纸（护盾 +25 并立满、反震 +12）· 铜钱剑穗（灵石获取 ×1.25）· 龟甲（承受伤害 -12%）。来源：顿悟、渡劫、墨铺 |
| **丹药**（5 种） | 虎骨丹（全能伤害 +15%）· 龙眼丹（暴击率 +10%、暴伤 +25%）· 通灵丹（墨灵伤害 +30%、灵技冷却 -15%）· 龟息丹（气血上限 +25 并立刻恢复 25）· 聚灵丹（天雷 / 万剑冷却 -20%）。局内一次性强化，来源：丹房、墨铺 |
| **异常状态** | 灼烧（层数 × 6/秒，每 0.5 秒结算一次，橙字跳字）· 中毒（每秒固定伤害，绿字）· 易伤（受到伤害 ×1.25，红字）· 减速（有效移速 ×(1-减速量)，眩晕归零）；由墨宝被动 / 主动、墨灵、奇珍触发，与暴击（白虎墨 / 墨灵相克）、墨宝倍率、丹药、神通构成多层乘区 |

### 四、十八种神通（四档品阶）

抽取权重：凡品 10 · 灵品 7 · 玄品 4.5 · 天品 2；同时墨宝（新墨宝 w9 / 升重 w6）与奇珍（w4.5）也进池；已满级神通 / 已三重墨宝不再进池；三张卡不重复。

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

### 五、存档

- 导出版 `InkImmortal.exe`：存档写在 exe 同目录 `InkImmortal_save.cfg`（便携）。
- 编辑器 / 回归测试：`user://save.cfg`（回归时 APPDATA 指向 `E:\GODOT\appdata`）。
- `best`：最高境界 / 星数 / 用时 / 入妖渊次数；`hub`：灵石、修炼重数、三件装备等级、复仇进度 `boss_slain`、次数 `runs`、**墨宝阁 `relic_eq`（已装配，默认 `zhuque,baihu`）与 `relic_unlocked`（已开光，默认 `zhuque,baihu`）**（旧存档缺这两个键时自动按默认装配）。

## 主角动画与「去滑步」武打系统

模型 `assets/models/hero.glb`（1.88 MB，脚本硬摆底稿）：主角 `Hero` + 手部剑 `HeroSword` + 背鞘 `HeroSheath` 三个网格共享 20 根骨骼（含马尾摆骨），`tools/hero25d_build.py` 程序化建模 + 关键姿态插值烘焙出 18 段动画。**游戏实际加载 `assets/models/hero_ml.glb`（2.04 MB，20 段动作）**：由 `tools/mocap_retarget.py` 把 Cosindra 真人动捕（UE Manny 骨架）世界空间旋转差重定向到云逸骨架，并按动作峰值帧切成循环/招式；同名覆盖 `Walk / Run / Punch1 / Punch2 / Attack1` 五段，其余沿用脚本动作：

| 类别 | 动作 | 说明 |
| --- | --- | --- |
| 移动 | `Idle`(48f 循环·脚本) / **`Walk`(30f 动捕循环)** / **`Run`(21f 动捕循环)** | Walk = walk_forward f94..f124（1.25s 双步循环）、Run = jog_forward f65..f86（0.875s 双步循环）：真人重心起伏、蹬地、摆臂、腾空相 |
| 拳脚 | **`Punch1`(10f 动捕左刺拳)** / **`Punch2`(14f 动捕右重拳)** / `Kick3`(20f 脚本鞭腿侧踹) | Punch1 = punch_combo f8..f18、Punch2 = f16..f30（护架→出拳→收拳，第 7 帧 = 0.25s 为完全伸展命中帧）；Kick3 仍为脚本动作 |
| 拔剑 | `DrawSword`(16f) / `Sheathe`(12f) | 右臂横过胸前探向左肩剑柄 → 抽出 → 向右下挥洒成持剑架势；收剑按入鞘口 |
| 剑招 | **`Attack1`(22f 动捕斜劈)** / `Attack2`(14f 反撩·脚本) / `Attack3`(20f 突刺·脚本) / `Heavy`(26f) | Attack1 = sword_slash f10..f32（举剑过顶→侧身斜劈→收势，0.458s 落点），出鞘后使用 |
| 其他 | `Cast`(22f) / `Dash`(10f) / `Hit`(10f) / `Death`(28f) / `Meditate`(48f 循环) / `Victory`(40f) | |

**自动贴地**：每个姿态设置完骨骼后 `view_layer.update()`，取双脚鞋底 9 个采样点的最低 z，把髋骨沿世界 Z 修正到 0 → 鞋底永远踩在地面（死亡动作除外）。

**实测步速（动捕源根位移 ÷ 循环时长）**：Walk 循环 1.25 s 前移 1.52 m → **1.22 m/s**；Run 循环 0.875 s 前移 2.35 m → **2.68 m/s**（`hero.gd` 的 `NAT_WALK / NAT_RUN`）。

**Godot 侧不打滑的做法（`scripts/hero.gd`）**：
- 移动是速度矢量加减速（加速 34 / 减速 42 m/s²），不是贴图平移：起步蹬地、松键带惯性刹停、出招硬直里刹步，御风步才瞬移。
- 播放速率 = **实际地面速度 / 动捕实测步速**（`speed_scale = spd / NAT_*`）：地面速度 ≤1.83 m/s 播 `Walk`、以上切 `Run` → 迈步频率与真实位移严格匹配，脚不打滑；山门闲逛 2.9 m/s 播 Run 约 1.08 倍（真人慢跑节奏），战斗 6.3 m/s 播 Run 约 2.35 倍。
- 循环动捕的关键帧从第 0 帧起写（`mocap_retarget.py`），Godot 里 `Walk = 1.25s / Run = 0.88s`，循环首尾无 1 帧停顿。

**打击感（拳拳到肉）**：
- **三段式出招**：按下 = 前摇起手 + 垫步（lunge 0.075–0.12 s），**命中帧**（Punch1 0.128 s / Punch2 0.139 s / Kick3 0.12 s / Attack1 0.248 s）才生成拳风刀光并结算 melee_arc 伤害，之后收招。
- **输入缓冲 + 取消窗口**：冷却/收招中按下的左键保留 0.20 s（INPUT_BUFFER_TIME），tk_t 降到 0.06 s 取消窗口内立刻接下一段（连招不吞键）。
- **P2 打击感 8 件套（`main.gd / enemy.gd / vfx.gd / ui.gd`）**：
  1. **分级顿帧（hitstop）+ 慢动作收尾**：拳 0.07 s / 重拳 0.115 s / 剑 0.055 s / 重剑 0.105 s，**暴击额外 +0.028 s**；暴击重击与首领伏诛后再接 0.08 s / 0.16 s 的 0.35× 慢动作尾（`slowmo_t`，真实时间计时）。
  2. **受击硬直（hitstun）+ 击退**：普通妖物每次被打中至少 `0.085–0.24 s` 僵直（随 knock 加权），僵直中身体后仰、AI 中断；首领不吃短僵直（霸体）。
  3. **受击白闪材质**：`enemy.setup` 给模型下所有 MeshInstance3D 挂加色半透明白色 `material_overlay`，0.15 s 内由 0.92 衰减到 0；同时纵向压扁、横向微胀的「肉感」弹缩取代单纯放大。
  4. **方向性冲击粒子**：`vfx.impact` 沿击打方向额外叠一张 `real_spark_burst` 星爆卡 + 定向火星（被拳头“打飞”出去）。
  5. **trauma² 震屏 + 方向 punch + FOV 收缩**：轻/重/暴击分别叠 `trauma` 0.34/0.52/+0.16，幅度按 `trauma²` 衰减（1.35/s），三轴多频正弦 + 滚转；`punch(amount, dir)` 沿出拳方向压近镜头，并带 `fov_kick`（BASEFOV 38 → 瞬收约 1.5–2.3° 回弹）。
  6. **分层音效 + 暴击金环**：拳击 `sfx_hit` 降调闷响（重击叠 0.62 低八度 `sfx_slash` 低频层），剑招 `sfx_sword_hit` 多音高；**暴击**叠 1.75 倍 `sfx_sword_ring` 金属泛音 + 1.8 m 金色 `ring_pulse`。
  7. **暴击飘字**：暖金放大 + `!`（既有逻辑，`hit_was_crit` 标记贯通整段判定）。
  8. **Impact Frame 顿帧定格**：`ui.screen_impact(dur)` 用独立 CanvasLayer 30 + `hint_screen_texture` shader 做整屏**黑白反相 + 径向速度线**，仅 1–3 帧（重击暴击 0.05 s + 慢动作 0.08 s；首领伏诛 0.07 s + 0.16 s）；GL 兼容下已实机验证可编译、可见、自动隐藏。
- **P3a 3D 剑光拖尾（`scripts/sword_trail.gd` + `hero.gd:_tick_trail`）**：不再只靠 2D 贴卡 —— 挥剑（Attack1/2/3/Heavy）时每帧从骨架 `hand_R` 骨骼取剑身内缘与剑尖的世界坐标，用 ImmediateMesh 三角带拼出真实 3D 剑光（内缘淡、剑尖亮，0.17 s 内二次方衰减淡出，加色混合，`top_level` 直接写世界空间），剑意 0 层青白 → 1 层霜白 → ≥2 层鎏金；收剑/移动即停止采样让残影自然消散。静止姿态剑尖/剑柄偏移由 `get_bone_global_rest(hand_R)` 反推（hero_ml.glb 剑尖 y≈0、剑柄 y≈0.80）。
- 命中反馈其余部分：暖金冲击 `vfx.impact` + 火星 + 墨滴、伤害数字暖白色放大；Punch2 额外 punch(0.14)。拳脚**不产生刀光**，只有拳风；Kick3 才有金色腿风弧。
- 剑招才有青白月牙刀光 / 突刺残影 / 剑气弹道；`DrawSword` 完成瞬间剑鸣 + 青环 + 14 号 flipbook 爆发 +「剑出鞘！」浮动字。

**动捕切片联系表**（重定向后逐帧渲染验收）：docs/design/mocap/mocap_walk_cycle.png、mocap_run_cycle.png、mocap_punch1_jab.png、mocap_punch2_cross.png、mocap_attack1_slash.png。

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
9. **WorkBuddy《九泉引灯录》设定图 → Blender 模型 → 入游戏**（2026-12-28 晚）：把 WorkBuddy 设计会话 `E:\WorkBuddyData\WorkBuddy\2026-12-28-20-26-24\design-assets\` 的 6 张设定图（主角晏昭 / 酆都司命 / 归墟门庭 / 黄泉芦野 / 骨瓷窑坊 / 星槎玉京）逐个建成 3D 模型并接入《墨仙途》：
   - **晏昭 · 执灯人（可玩主角皮肤）**：`tools/yanzhao_build.py`（沿用云逸 20 骨骼骨架与 18 段烘焙动作，重写 `build_parts`：米白道袍朱红镶边、黑内领、墨腰带金云扣 + 朱红垂带、乌纱高冠金焰徽 + 簪、右胯青玉灯（自发光 yx_lantern）红穗、护腕、海水江崖下摆、墨裤黑靴红绳、黑鞘长剑）→ `assets/models/hero_yz.glb`（1.85 MB）；`tools/mocap_retarget.py` 支持 `MOCAP_SRC / MOCAP_OUT` 环境变量，把 25 段 Cosindra 动捕动作重定向到晏昭骨架 → `assets/models/hero_ml_yz.glb`（1.9 MB，动作名与云逸完全一致：Idle/Walk/Run/Punch1/Punch2/Kick3/DrawSword/Attack1-3/…）。
   - **启用方式**：主菜单「主角换装」按钮（`ui.gd: skin_pressed` → `main.gd: _on_skin_pressed()` → `hero.apply_skin("yanzhao")`，写存档 `hub/hero_skin`，下次启动保持）；换肤只替换模型节点，`AnimationPlayer / Skeleton3D / hand_R / HeroSword / HeroSheath` 引用与 `SwordTrail` 剑光拖尾随之重绑，动作库 / 打击感 / 特效全部共用。
   - **酆都司命组像**：`tools/gen_workbuddy_models.py`（ink_lib 程序化：`finish_static` 合并 + 墨线描边 + 自发光材质）→ `assets/models/siming.glb`（冕旒玄黑司命坐宝座 + 三途判使：青玉笏判使 / 执笔判使 / 牛角面具提灯判使），摆在妖将殿牌坊后、Boss 殿正中（`arena.gd: _build_palace`）。
   - **四套场景布景**（每个 ~1.1–1.4 MB，`tools/gen_workbuddy_models.py -- <name>` 可单独重建）：
     - `scene_guixu.glb` 归墟门庭（雕龙石门大殿重檐、朱柱水榭、渡船、石栏灯柱、红彼岸花、浮岛楼阁）→ 山门墙外云海北海；
     - `scene_yujing.glb` 星槎玉京（八角白玉台 + 星纹法阵、望柱石栏、白玉牌坊、钟亭铜钟、云帆星槎、云松、灯楼）→ 八卦玄台墙外（与暗殿暖冷对撞）；
     - `scene_huangquan.glb` 黄泉芦野（石碑群 + 碑顶青火、石拱桥、垂柳、芦草、暖黄提灯、青绿鬼火、纸钱）→ 血月竹林墙外；
     - `scene_yaofang.glb` 骨瓷窑坊（红柱瓦檐厂房 + 檐下青铜面具、两座陶窑炉火、陶俑架、三座熔炉 + 熔浆沟、货架陶罐、染缸）→ 妖将殿墙外（与赤雾同色系）。
   - 因 45° 斜俯视近景取景框盖不到 20 m 外，同步把四个场景墙外挡住远景的大块低模 `cloud.glb` 云团撤掉，让 WorkBuddy 巨型背景在牌坊北侧露出来；实机验收图见 `docs/shots/wb_*.png`（含 `wb_02_hub_yanzhao` / `wb_04_arena_bagua|bamboo|palace`）与 exe 实拍 `docs/shots/wb_exe_*.png`，抓图脚本 `tests/photo_workbuddy.gd`。
10. **质感升级 · P4（混合材质 / 布料模拟 / 动态光影 / 粒子 / 表面附着 / 置换贴图 / 重心转移）**（2026-12-31）：
   - **混合材质 + 置换贴图**：新着色器 `shaders/surface_blend.gdshader`（三向投影，`albedo_a=stone_floor.png` × `albedo_b=light/moss_dirt.png`，由 `light/floor_disp.png` 的 R 高度 / G 积水 / B 尘垢掩膜驱动；`disp_amp>0` 时按高度做顶点位移，并按高度梯度算程序化法线，积水处降粗糙度）。`tools/gen_surface_tex.py`（纯 Pillow，无 numpy）生成掩膜贴图；`arena.gd` 的 `_blend_mat()` / `_displaced_disc()` 把每个战斗平台/山门的石地换成一整块极坐标细分圆盘（38 环 × 84 扇区 = 3315 顶点，节点 `DisplacedFloor`，y 位移 ±0.05 m 石面起伏），底层保留原圆柱石地作垫层；`_build_walls()` 墙体主面也改用混合材质（青苔从墙脚向上爬）。
   - **布料模拟**：`scripts/cloth_sim.gd`（`ClothRibbon`，Verlet 2 列 × 10 行、1/90 s 固定步长、4 轮约束、身体球碰撞、地面碰撞、双频阵风 + 恒定微风 `breeze`、出拳/挥剑/闪避/受击冲量 `kick()`）+ `shaders/cloth_ribbon.gdshader`（根→梢渐变、背光、梢部自发光）。主角云逸与晏昭各挂 2 条披帛飘带（钉在 hips 骨骼上背肩胛处，长约 1.1 m），跑动/出招/闪避时会向后甩卷。另有 `shaders/banner_wind.gdshader`（顶点风摆旗幡），`arena.gd: _banner()` 在山门牌坊两侧与三个战斗场景北墙挂旗幡（红底金边 / 随场景配色）。
   - **动态光影**：`vfx.flash_light()` 瞬时 OmniLight（命中重击 4.4 / 普攻 2.5、天雷 11.0 / 18 m、Boss 砸地 8.0 / 14 m，自动衰减销毁）；`main.gd` 新增 `blade_light` 跟随剑身（挥砍时亮到 5.4、拔剑/蓄力 0.55、平时熄灭）；`arena.gd: _roam_glow()` 四场景各悬一盏「巡游引魂灯」（发光球 + 光晕 + OmniLight + 拖尾星屑，沿李萨如轨迹缓慢巡游呼吸：山门青蓝 / 八卦紫 / 竹林青 / 妖殿赤）。
   - **粒子系统**：`vfx.footstep()`（脚步软圆尘团 + 快步星屑 + 尘印贴花，`hero.gd: _tick_steps()` 按行走距离/步幅触发）；`vfx.dust_wave()`（贴地扩张气浪 + 尘团，用于御风步、Boss 砸地）；三个战斗场景各有主题飘落粒子（竹叶 / 余烬）。
   - **表面附着**：`vfx.ground_decal()` 地面贴花（上限 16 条，独立淡出）——拳脚/重击命中留墨渍（大命中留地裂）、天雷留焦痕 + 地裂、Boss 砸地留放射地裂、小妖死亡留墨团、脚步留尘印。
   - **重心转移**：`hero.gd: _weight_shift()`——加速度驱动前倾/侧倾、闪避与出拳蓄力下蹲（二阶弹簧）、按步幅相位上下起伏与左右微摆，写到 `model.rotation/position`；与动画层的拔剑/出拳姿势叠加，角色有真实的压重心与回正。
   - 自检 `tests/compile_check.gd`（脚本/着色器/贴图加载）、实机抓图 `tests/photo_p4.gd` → `docs/shots/p4_*.png`（20 张），smoke 新增 4 项 P4 断言（`passes=160 fails=0`）。

## 工程结构

```
E:\GODOT\InkImmortal
├─ build/InkImmortal.exe            导出 Windows 单文件可执行（~130 MB）
├─ scenes/main.tscn                  主场景
├─ scripts/
│   ├─ main.gd                       主控：状态机（menu/story/hub/playing/draft/route/shop/elixir/paused/dying/ending/result）、45° 镜头、山门面板与成长、墨宝阁、妖潮与 Boss、神通、弹道、顿悟、择路/墨铺/丹房/渡劫、墨宝主动技与乘区（暴击/易伤/异常）、墨灵调度、墨灵墨弹、存档、HUD 推送、hitstop/punch/shake
│   ├─ mojing.gd                     MoJing（纯数据层）：五行与相生相克表、5 件墨宝（被动/主动文案按重数生成）、8 件奇珍、5 种丹药、异常颜色、墨灵 21 形态（pet_form / pet_form_count）、关系判定 relation
│   ├─ ink_pet.gd                    InkPet（Node3D）：墨灵 3D 表现（乌墨核 + 元素自发光 + 光晕 + 星芒 + 灵光 OmniLight）、环绕跟随、自动墨弹 / 灵技计时、按形态换色缩放
│   ├─ hero.gd                       Hero：加减速移动、屏幕相对输入、拳脚三连→剑意→拔剑→剑三连、天雷/剑阵/御风步、护盾/荆棘、持久成长、动画速率匹配；暴击（crit_rate / crit_dmg）、final_mult、墨灵倍率（pet_mult / pet_cd_mult / pet_rate_mult）、承伤倍率 dmg_taken_mult
│   ├─ enemy.gd                      Enemy：墨妖狼 / 纸傀儡 / 鬼火 / 墨甲妖将 AI；异常状态（灼烧 / 中毒 / 易伤 / 减速）与每 0.5 秒持续伤害结算、eff_speed() 有效移速
│   ├─ arena.gd                      场景：山门 / 八卦玄台 / 血月竹林 / 妖将殿（围墙、壁柱垛口、角楼徽记、火焰、前景框景柱、远山云海月亮、暗色环境光 MOODS、光影分层：光池/光柱/雾带/法线/主火光阴影）
│   ├─ vfx.gd                        特效：CC0 flipbook、粒子爆散、法阵/预警、闪电带、刀光丝带、墨金书法斩 slash_card / hit_burst、VFX 大包 pack_card、写实加色 add_card、拳脚冲击
│   ├─ fx_util.gd                    贴图/材质缓存、billboard/贴地 quad
│   ├─ ui.gd                         菜单、序章、山门 HUD（含随身墨宝行）、面板（多按钮自动紧凑）、战斗 HUD（6 槽：拳/剑·雷·阵·风·墨宝 1·墨宝 2 + 墨灵条）、择路 / 顿悟卡牌（长文案自动紧凑）、暂歇、结算、暗黑后处理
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
├─ docs/shots/*.png                  实机回归截图（56 张）
└─ tests/smoke_runner.gd             实机冒烟回归（156 项断言） · tests/font_check.gd 字体缺字扫描
```

## UI 设计参考（GamRef MCP）

- 远程 MCP 已配置（`https://gamref.com/api/mcp`，需 Pro + OAuth，本地未授权时返回 401），界面模式按 GamRef 公开的成熟 HUD 模式落地：
- **HUD 稳定落角**：左上玩家信息（「逸」字徽记、境界 + Lv、修为条、气血条、金钟护盾条）；顶部中央波次题字 + 副题（余妖 / 灵石 / 天劫倒计时 / 墨铺·丹房提示），Boss 战才展开 Boss 名、血条（400 px 宽，含 67% / 34% 刻度）与形态；右上是 用时/斩妖/连斩；底部**六个技能槽**「拳(剑)·雷·阵·风·墨宝 1·墨宝 2」+ 冷却遮罩 + 剩余秒数，**第 0 槽内嵌状态徽标**：平时显示「剑意 n/3」，满层金色「满 · R 拔剑」，出鞘后变「剑」并显示「出鞘 Ns」；第 4/5 槽显示墨宝五行字（雀/虎/木/冥/岳）与「就绪」/ 倒计时；技能槽上方一行「墨灵 · 毕方墨灵〔相克形态〕 灵技「毕方灼金」· 4.0 秒」。
- **面板层级**：对话 / 墨铺 / 丹房 / 墨宝阁浮层始终压在战斗 HUD 之上（z 80）；按钮 ≥5 个或正文 ≥5 行时自动切换紧凑排版（标题 46、按钮 46 高、行距收紧），保证 1280×720 不溢出。
- **层级与主次**：结算按「结果标题（妖 将 伏 诛 / 魂 归 山 门）→ 副题 → 星级逐颗点亮 → 称号 → 明细 → 主按钮 + 次按钮」。
- **三选一卡牌**：品阶印章（凡/灵/玄/天、墨宝用五行字、择路用 稳妥/风险/墨铺/丹房/渡劫 标签）、品阶色描边、象形大字、名称、说明、〔1〕〔2〕〔3〕键位；墨宝 / 奇珍长文案自动切换紧凑卡（字 60 / 名 38 / 说明 19，卡高 446），择路标题为「择 路」。三选一 / 择路 / 墨铺 / 丹房 / 渡劫 / 墨宝阁均沿用同一套黑金朱砂暗色主题。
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
& 'E:\GODOT\Godot_v4.8-stable_win64_console.exe' --path 'E:\GODOT\InkImmortal' --script res://tests/smoke_runner.gd
```

- 运行前自动清理存档；实机渲染 1280×720，截图写 `docs/shots/`。
- 覆盖：菜单暗夜环境与后处理 → 序章三页 → 山门闲逛（模型、WASD 实走、Walk 动画、师魂对话、静修台打坐、铸剑炉三件装备、**墨宝阁：墨灵化形毕方墨灵 / 开光解锁青木墨 / 装配替换第一槽 → 穷奇墨灵 / 还原**、传送阵面板）→ 进战斗（45° 镜头、围墙模型）→ **墨宝墨灵：《墨境》数据层（21 形态 / 五行生克 / 被动暴击计入）· 按 1 雀火燎原 / 按 2 白虎啸风进入冷却 · 墨灵自动墨弹 · 灵技「毕方灼金」自动释放 · 灼烧/中毒/易伤/减速挂载与持续伤害结算** → **初始拳脚态（手剑隐藏、背鞘可见）→ 拳脚三连 Punch1/Punch2/Kick3 + 命中扣血 + 不出剑气 + 攒剑意 → 剑意满拔剑 DrawSword → 手剑可见/背鞘隐藏 → 剑三连 Attack1/Attack2/Attack3 + 剑气** → 天雷诀 → 万剑归宗 → 御风步 → 顿悟三选一 → 暂停 → **清场择路：精英妖潮（刷怪表 +2 精英、is_elite 生效、灵石 +26）→ 墨铺（6 键、买货、调息回春 +30%、换货 -15、离开）→ 血月竹林 → 渡劫（7 秒天雷、HUD 提示、+30 灵石与奇珍、自动入第四重）→ 丹房（三丹 + 不取、服丹属性强化）→ 妖将殿** → Boss 两阶段（<34% 狂怒）→ 胜利结算（墨宝墨灵入结算、灵石入库）→ 重开保留山门成长 → 阵亡 → 回山门师魂新台词 → 回主菜单。
- 最近结果：**156 PASS / 0 FAIL**（新增墨宝 / 墨灵 / 奇珍 / 丹药 / 异常状态 / 择路 / 墨铺 / 丹房 / 渡劫 / 墨宝阁 共 47 项断言），实机截图 51 张已更新（`docs/shots/01_menu.png … 35_menu_after.png`，新增 `12b_hub_relics` / `12c_relics_panel` / `12d_relics_qingmu` / `15b_relic_zhuque` / `15c_relic_baihu` / `15d_pet_ult` / `15e_status_dots` / `24_route_1` / `25_elite_bagua` / `26_route_2` / `27_shop` / `27b_shop_after` / `28_battle_bamboo` / `29_route_tribulation` / `30_tribulation` / `31_route_elixir` / `32_elixir_room` 等）。
- 字体小坑：正文书法字体 ZCOOL XiaoWei 的「回」字字形是个实心方块（`tests/font_check.gd` 用 `Font.has_char` 查不出，需肉眼验收），正文文案已改用「恢复 / 补血 / 机缘」等替代。

## 导出 Windows 版

```powershell
$env:APPDATA='E:\GODOT\editor_data'; $env:LOCALAPPDATA='E:\GODOT\editor_data\cache'
& 'E:\GODOT\Godot_v4.8-stable_win64_console.exe' --headless --path 'E:\GODOT\InkImmortal' --export-release "Windows Desktop" 'E:\GODOT\InkImmortal\build\InkImmortal.exe'
```

## 镜头与取景（45° 斜俯视）

- 镜头容器绕 Y 轴**固定在 +45° 方位**，位置 = `cam_focus + (R·0.7071, H, R·0.7071)`：战斗 `R=15.6, H=14.6`（俯角 ≈ 43.1°）；山门/剧情 `R=20.6, H=16.6`（俯角 ≈ 38.9°）。菜单为缓慢环绕机位 `(17+sin·3.4, 16.8, 7+cos·3.4)`。
- 因为镜头是 45° 斜俯视，**WASD 是屏幕相对**：输入向量投影到镜头右轴 / 前轴后换算成世界方向。
- 场景为方形围墙院落（`arena.gd::_build_walls`）：四面围墙 + 墙基 + 压顶 + 7 根向场内凸出的壁柱（柱顶垛口、柱础、柱顶火焰）+ 四角楼（基座、塔身、檐口、塔帽、攒尖塔刹、面向场内发光徽记）；另有两根前景框景柱压在镜头近侧角外（可行走半径 13.2 m 之外），强化立体纵深。
- 主角带一盏暖色随身灯（`hero_light`，战斗 1.95 / 山门 2.15 能量，flicker），让暗色道袍在暗夜地牢里依然清晰可读，同时收窄范围与衰减、把地面让给火盆光池。
- 场景色调 MOODS：山门冷蓝紫 / 八卦玄台紫 / 血月竹林青绿 / 妖将殿赤红。

## 设计取舍与已知说明

- **为什么是 2.5D**：Hades 是 3D 模型实时渲染 + 固定斜俯视镜头 + 手绘描边；纯 2D 精灵版保留在分支 `2d-topdown`，需要时可回退。
- **《墨境》化改造的取舍**：只借《墨境》的玩法骨架（墨宝 2 槽五行被动 + 主动、墨灵随五行化形自动助战、奇珍 / 丹药 / 异常乘区、清场择路、墨铺、丹房、渡劫、山门装配），美术仍是本作自己的暗夜写实 2.5D 仙侠皮；12 张路线 / 结算截图里的新界面沿用原有黑金朱砂配色，没有改成《墨境》的水墨白底，以免和暗色地牢场景割裂。
- **拔剑触发方式**（拳脚命中攒 3 层剑意 → 按 R / 右键出鞘，持续 9 秒）是本作自定的节奏设计：保证「平时只能用拳脚，特定准备（蓄满剑意）才拔剑」，也让拳脚三连有明确的正反馈。
- 角色为分段刚性蒙皮（每部件一个顶点组）+ 关键姿态插值 + 程序化摆动；在暗色写实低多边形风格下轮廓清晰，便于 Blender 脚本稳定重建与批量烘焙。
- 顿悟、暂歇、结算期间世界完全冻结（实体由 `main.gd` 手动 `tick(dt)` 驱动）。
- 本机核显 Intel UHD 630 下帧率约 22–42 fps；命中顿帧时画面会短暂停住属刻意设计。


## P5 大型更新：GitHub 场景与技能特效资源库 + 19 段 UAL 动作重定向 + 山门两大秘境

### 1. GitHub 开源素材来源与授权（均 CC0 / MIT 可商用，许可证全文见 `docs/licenses/`）

| 素材库 | GitHub 仓库 | 许可证 | 在本作中的用途 |
| --- | --- | --- | --- |
| KayKit Dungeon Remastered 1.0 | `KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0` | CC0 1.0 | 石柱、神龛石碑、石拱门、宝箱、酒坛、木箱、长桌烛台、金币、武器架、断剑、战旗等 3D 场景道具（`assets/models/kaykit/kk_*.glb`，已合并内嵌贴图并统一底面 y=0 与 XY 居中） |
| KayKit Halloween Bits 1.0 | `KayKit-Game-Assets/KayKit-Halloween-Bits-1.0` | CC0 1.0 | 黄泉陵墓与陵墓入口的石墓陵寝（crypt）、墓碑、棺木、骷髅烛、枯树、骸骨、矮围栏等道具 |
| Kenney Particle Pack | `Calinou/kenney-particle-pack` | CC0 1.0 | 34 张高清粒子/火星/火焰/烟雾/魔法贴图（`assets/vfx/kenney/*.png`），用于刀光刃口火星、命中飞溅火星、尘土碎屑、灵技与丹药爆发等 |
| Quaternius Universal Animation Library（UAL1 / UAL2） | `J-Ponzo/gltf-universal-animation-library`、`IAFahim/humanoid-clips` | CC0 1.0 | 19 段高细节人体动作经 Blender 参考姿态重定向（`tools/ual_retarget.py`）到云逸（`hero_ml.glb`）与晏昭（`hero_ml_yz.glb`）骨架，每模型共 39 段动画 |
| EDGEFLUX / ARCFLUX / PYROLUX / GLACILUX | `kai777123/godot-4-free-vfx`（作者 gennai） | MIT | 3D 弯月刀光与十字裂空斩（EDGEFLUX）、分叉天雷与地面雷痕（ARCFLUX）、火焰冲击环（PYROLUX）、GPU 冰刺新星（GLACILUX），着色器在 `shaders/vfx_lib/` |
| Magic Cast VFX Lite | `seloc0des/godot-magic-cast-vfx-lite`（Sean Elovirta） | MIT | 施法冲击环 `magic_ring` 与溶解爆发 `magic_burst` 着色器 |
| VFX Shaders Lite | `dimensionalmios/godot-vfx-shaders-lite`（Dimension Almios） | MIT | 3D 地面符文法阵 `magic_circle.gdshader`（由 canvas_item 改编为 spatial 地面旋转绘制） |

转换工具：`tools/convert_kaykit.py`（KayKit GLB/贴图合并与枢轴规范化），`tools/ual_retarget.py`（参考姿态匹配 + 动作烘焙 + Blender 预览拼图输出）。
**GL Compatibility 兼容适配**（必须保持 GL Compatibility 渲染器）：
- EDGEFLUX `.gdshaderinc` 的 `#include` 原仓库路径已改为工程内 `res://shaders/vfx_lib/edgeflux_common.gdshaderinc`。
- ARCFLUX 条带原 `skip_vertex_transform` 在 GL Compatibility 下会跳过投影矩阵导致雷带被裁碎，已改为世界空间面向镜头计算宽度再经 `inverse(MODEL_MATRIX)` 走标准管线。
- PYROLUX 火环与 ARCFLUX 地面雷痕改为 `blend_add` 且 `ALPHA = 1.0`（Godot `blend_add` 公式为 `ALBEDO * ALPHA + 背景`，原 `blend_premul_alpha` 下 `ALPHA=0` 会导致加色混合不可见）。
- PYROLUX 火环通过 `em_origin` 传环心世界坐标、`em_x/y/z` 传单位轴，避免引擎内部缩放系数二次放大半径。

### 2. 19 段新增 `U_*` 动作分配（丰富技能释放体态）

| 触发 | 动作名 | 表现 |
| --- | --- | --- |
| `Q` 天雷诀 | `U_Throw` | 扬手甩出引雷诀，目标点浮现青色引雷法阵，落下 ARCFLUX 分叉天雷与余烬雷痕；雷链改为敌间真实分叉电弧 |
| `E` 万剑归宗 | `U_Spell_Enter` + 循环 `U_Spell_Idle` | 掐诀起势，脚下展开八角符文阵，剑阵持续期间角色保持掐剑诀站姿 |
| `Space` 御风步 | 徒手 `U_Roll` / 持剑 `U_Sword_Dash` | 徒手贴地翻滚、持剑低身突进（原位移无敌参数不变） |
| `Shift` / `V` 重击 | 徒手 `U_Melee_Hook` / 持剑 `U_Sword_Heavy` | 徒手蓄力拧腰勾拳（金色拳风火环 + 2.45 倍伤害）；持剑裂空十字斩（EDGEFLUX 十字刀光 + 2.5 倍伤害） |
| `C` 格挡架招 | `U_Sword_Block` | 提臂架剑/架掌，短时无敌 + 护体气环震开近身敌人 |
| 拔剑后站桩 | 循环 `U_IdleArms` | 持剑戒备站姿（替代徒手待机） |
| 晏昭在山门闲逛 | 循环 `U_Lantern_Idle` | 提灯夜游站姿 |
| `1`/`2` 朱雀燎原 | `U_Spell_Shoot` | 双掌前推神火 + PYROLUX 双层火环 + 火焰粒子 |
| `1`/`2` 白虎啸风 | `U_Sword_RegA/B/C` 三段连斩 | 临时亮剑连斩三刀 + 3 道金色 EDGEFLUX 刀光（末段金色冲击环），结束后收剑 |
| `1`/`2` 青木缚 | `U_Spell_Enter` | 结印 + 内外双层反向绿色符文法阵 |
| `1`/`2` 玄冥潮 | `U_Throw` | 挥袖掀寒潮 + GLACILUX GPU 冰刺新星环绕刺出 |
| `1`/`2` 镇岳山印 | `U_Ninja_Start` → `U_Ninja_Land` | 跃身蓄势 → 山印落地震拳（火土冲击环 + 地面雷纹 + 碎土飞溅） |
| 服丹 | `U_Consume` | 仰头吞服丹药 + 丹香金色星芒与灵环 |
| 墨灵灵技 | `U_Interact` | 扬臂引导灵力 + 墨灵脚下灵力法阵与爆发 |
| 秘境通关 | `U_ChestOpen` | 开启宝匣动作 + 金色八角法阵庆祝 |

- 原 `Punch1/Punch2/Kick3`（拳脚三连）、`Attack1/Attack2/Attack3`（剑三连）、`DrawSword` 保持不变，稳定兼容原战斗节奏与回归测试；在其上叠加 EDGEFLUX 3D 刀光、命中火星粒子与披帛甩动。
- 披帛物理（承诺①）：布料受击冲量系数 `22 → 30`，拳脚/剑招出招与命中反冲的披帛甩动向量同步放大；妖将 Boss 砸地新增火环、地面雷纹、碎土，并按玩家相对震中的方向给披帛一记向外掀飞的气浪风压（实测峰值布料加速度冲量 `extra ≈ 113`，正常拳招 `≈ 76`）。
- 特效层带并发上限保护（`GhVfx` 子节点 >330 自动截断低优先级刀光/法阵），GTX 1650 上秘境常态稳在 56–60 FPS。

### 3. 山门新增两大秘境（复用主线波次与结算管线，随时可去试炼）

- **入口一（东北院心）**：「剑冢秘境」石碑（`F` 进入），周围插满断剑、青玉光柱，冷青剑冢氛围。场景含六十余柄插地断剑三圈剑阵、KayKit 石门巨拱与金剑碑、四角剑龛、剑匠残桌酒坛营地与冷青剑火。
- **入口二（西北院角）**：「黄泉陵墓」古石函（`F` 进入），幽绿鬼火与古墓残碑。场景含 KayKit 石墓陵寝建筑、石拱门、墓碑阵、棺木、枯死鬼树、骷髅烛与白骨。
- **战斗与奖励**：进入后装配山门已装墨宝与墨灵（保留全部山门修炼与装备持久加成），清光秘境妖物后触发 `U_ChestOpen` 开箱动作与金色法阵，**灵石 +50 直接存入山门库房并持久化保存、气血完全恢复**，2.2 秒后自动返回山门；通关结算窗口内不会弹出「顿悟」打断开箱庆祝，定时器基于真实时钟（不受择宝面板冻结影响）。
- 主线三座战斗场景（八卦玄台、血月竹林、赤霄妖殿）与山门也已点缀 KayKit 石柱、战旗、武器架、酒坛、木箱堆、烛台长案与金柜等 CC0 模型。
- 实机验收脚本：`tests/photo_p5.gd`（全动作与特效抓图）、`tests/boss_slam_probe.gd`（Boss 风压披帛冲量数值验证）、`tests/retake_p5.gd`（干净成品截图补拍）。

---

## P6 出招节奏 / 朝向去滑步 / GitHub 真实音效库

针对「打击出招太快看不清招式、战斗移速过快漂移、人物朝向锁鼠标导致走滑步、合成音效太假」四项反馈完成的系统改造（渲染器保持 `gl_compatibility`，45° 斜俯视暗色调不变）：

### 1. 看得清的三段式出招节奏（对齐骨骼动捕峰值帧）
- 用 `tests/pose_timing_probe.gd` 实测各动作手/脚骨骼的速度峰值帧与最大伸展帧，把播放倍率从原来的拳脚 `1.7–1.95×`、剑招 `1.28–1.55×` 降回 `0.92–1.05×` 原速附近。
- **拳脚三连**（`ACTION_SPEED` + `FIST_HIT_DELAY`）：
  - 左刺拳 `Punch1`：前摇命中延迟 `0.18s`，硬直 `0.28s`，三段冷却窗口 `0.42s`。
  - 右重拳 `Punch2`：前摇命中延迟 `0.23s`，硬直 `0.36s`，三段窗口 `0.50s`。
  - 鞭腿侧踹 `Kick3`：脚速峰值实测在 `0.217s`，命中延迟改为 `0.24s`（旧版 0.12s 腿还没甩出去就出伤），硬直 `0.48s`、窗口 `0.64s`。
- **剑三连**（全部改为延迟命中，杜绝按下瞬间 `t=0` 出伤）：
  - 斜劈 `Attack1`：`0.35s` 刀锋落点帧结算伤害/刀光/剑气，硬直 `0.54s`。
  - 反撩 `Attack2`：新增 `0.21s` 翻腕沉刃前摇再结算（旧版 `t=0` 直接结算），硬直 `0.44s`。
  - 突刺 `Attack3`：新增 `_sword_thrust_hit` 延迟回调，`0.28s` 弓步突刺峰值帧结算，硬直 `0.56s`。
  - 剑气（剑罡）统一收拢到命中帧回调 `_spawn_sword_qi` 发出（飞行速度 15.5 / 17.0 m/s，存活 0.95s，后摇里剑气仍在飞行）。
- 输入缓冲 `INPUT_BUFFER_TIME = 0.24s`，收招段可按攻击键顺滑接下一段而不吞键。
- 重击/格挡/技能/五墨宝/服丹同步降速：徒手勾拳 `U_Melee_Hook` `0.20s` 命中、持剑裂空 `U_Sword_Heavy` `0.30s` 命中；格挡 `U_Sword_Block` 从 `2.4×` 降到 `1.55×`；天雷引雷 `U_Throw` 从 `1.75×` 降到 `1.2×`、落雷延迟 `0.50s`；白虎三刀间隔从 `0.14s` 拉开到 `0.30s`（倍率 2.2–2.7× → 1.15–1.25×）；玄冥冰潮 `2.6× → 1.35×`、镇岳起跳/落地 `1.7/2.4× → 1.15/1.2×`（落地延迟 0.46s）、服丹 `1.85× → 1.25×`。

### 2. 战斗移速降慢 + 朝向状态机彻底消除滑步/太空步
- **战斗移速**：`move_speed` `6.3 → 4.3` m/s（修炼每重仍 `+0.05`），加速度 `34 → 26`、减速度 `42 → 50`；拳脚/剑招垫步 `lunge_speed` 从 `6.0–10.5` 降到 `2.4–5.4` m/s（且大幅缩短垫步时间），出招硬直中脚步刹停阻尼加强到 `DECEL × 2.2`。
- **朝向状态机 `_update_move_facing`**（替换原先每帧强制 `face_dir = aim_point - pos` 导致身体死锁鼠标、腿往移动方向平移的写法）：
  - **闪避中**：面朝 `dash_dir`（位移方向）。
  - **出手前摇中（`_hit_t > 0`）**：以约 `11 rad/s` 平滑微追踪鼠标目标，保证出手方向精准。
  - **发力/收招硬直（`action_lock > 0` 且非前摇）**：锁定朝向不漂移，招式力量感沉稳。
  - **自由移动中**：身体以约 `15 rad/s` 平滑转向移动方向（就算鼠标在反方向也是跑向移动方向，**绝不倒走滑步**）；模型 yaw 跟随速率 `16 → 20`。
  - **静止站定**：以约 `16 rad/s` 平滑转向鼠标对峙；所有出招/技能入口先 `_snap_face_to_aim()` 再设定 `lunge_dir = face_dir`，保证垫步与攻击方向一致。
- **御风步收短**：从一次 `6.4 m` 瞬移改为 `3.6 m / 0.30 s` 贴地翻滚/低身突进（徒手动捕翻滚倍率 `2.6× → 1.9×`，持剑 `2.2× → 1.7×`），身体朝向闪避方向，超调减轻。
- **脚地速度严格同步**：`Walk` 倍率 `clamp(spd / NAT_WALK, 0.5, 1.65)`、`Run` 倍率 `clamp(spd / NAT_RUN, 0.6, 2.4)`（实测 4.3 m/s 奔跑时 `_anim_speed = 1.6044` 与地速比 `4.3 / NAT_RUN` 完全一致）；重心起伏步幅相位公式与落脚触发公式统一为 `0.68 + 0.42 * clamp(spd/4.3,0,1)`。

### 3. GitHub CC0 真实打击与技能音效库接入
- 从 GitHub 下载 105 个原始音频文件（CC0 1.0 协议），其中包含多连录 20–60 秒的大录音（整播会连续响十几秒），编写 `tools/process_sfx_lib.py` 用 `soundfile + numpy` 按 RMS 能量包络自动切分为单次招式、去静音、峰值归一化到 0.88、首尾淡入淡出防爆音，并用波形筛选提取真实服药吞咽段。
- 最终产出 **108 个干净单次 WAV（总计仅 7.6 MB，44.1kHz 单声道 PCM16）** 放在 `assets/audio/sfx_lib/`；原始未切分大文件已移出工程目录（备份在 `E:\GODOT\sfx_raw_backup`，不打包进 exe / 不提交 git）。依赖库通过 `--no-cache-dir --target E:\GODOT\tools\pylibs` 装在纯 E 盘。
- `main.gd` 音效系统升级（`sfx_variants` + `_load_sfx_pool` + `_last_sfx_pick` 防连续重复随机）：**22 组逻辑音效映射、运行时可加载 122 条真实采样流**，音频播放器池从 14 扩到 **24** 声道避免密集战斗抢声道：
  - **拳脚**：未命中只有真实布料甩风声与空气破风声；命中后按轻拳/重拳分流播放 `Kenney Impact Sounds` 真实拳肉闷响（9 采样池）与重拳 5 采样池 + 低频重击垫底，重鞭腿不再假刀风。
  - **刀剑**：真实 `Katana / Sabre / Axe Swing` 挥剑破空（11 变体）、`Katana Draw + draw knife` 真实拔刀金属摩擦（6 变体）、`sword_atk / slice / chop` 剑刃砍击（8 变体）、`Medieval Weapon Impacts + StarNinjas` **17 种真实钢材刀剑相击**（格挡架招与重击清脆铿锵）与 4 种盾牌闷格挡。
  - **五行与法术**：火系真实火焰爆裂、冰系真实冰爆冻结、木系藤木生长、土系岩土崩裂、雷电系真实电流噼啪（万剑归宗叠拔刀金铁声、连锁闪电叠电弧声），天雷落地使用真实雷声与雷击长音（2.8s 尾音自然衰减）。
  - **环境与其他**：行走落脚触发真实石板脚步声（山门闲逛与战斗都有，按步幅相位触发不空响）、服丹播放真实液体吞咽声、金币拾取源备库。
- 音效来源仓库（全部 **CC0 1.0**，许可文件与溯源记录已归档到 `docs/licenses/`）：
  - `Boyquotes/kenney-impact-sounds-for-godot`（Kenney Impact Sounds 1.0）
  - `Boyquotes/kenney-rpg-audio-for-godot`（Kenney RPG Audio）
  - `zuujis-cc0/opengameart-sound-effect` 及其 `-3`、`-8`、`-9` 分卷（内含 150 Game Effects Sounds、Medieval Weapon Textures / Weapon Impacts、StarNinjas Sword SFX、Fresh Meat Audio（credits 已存证）、100 CC0 SFX v2、potion-master、air-woosh-move 等 CC0 素材包）

### 4. P6 验收记录
- `tests/p6_combat_probe.gd`（游戏内时钟定量探针）：**20/20 通过，退出码 0**。实测确认：122 条音效流全部可解码且单段 0.08–3.2s；拳脚第一拳按下瞬间不扣血、前摇帧后命中且全程无剑气；斜劈 0.12s 前摇内不扣血且 `Attack1` 播放中、命中帧在 0.26–0.50s 游戏时钟窗口内；反撩前摇有效；鼠标指向反方向侧向奔跑时身体朝向与位移夹角 <25°；御风步位移约 3.6m。
- 全量回归 `tests/smoke_runner.gd`：**`SMOKE RESULT passes=160 fails=0`，退出码 0，stderr 0 字节**。


---

## P7 开发记录：背景音乐体系 + 非战斗电子音效全面替换（GitHub CC0）

### 范围边界
- **完全不动** P6 已换好的战斗出招与技能特效音效池：拳脚破风、拳拳到肉、重击闷锤、拔剑出鞘、刀剑挥砍与钢材交锋、格挡、天雷与电弧、五行墨宝法术（火/冰/木/土/雷）。
- **替换** 其余全部程序合成电子提示音（含 `sfx_ui`、`sfx_card`、`sfx_pickup`、`sfx_levelup`、`sfx_wave`、`sfx_win`、`sfx_lose`，以及原本也是合成电子音的 `sfx_hurt`/`sfx_die` 受击与倒地提示音）。

### 新增 BGM 配乐管理（`main.gd`）
- 双 `AudioStreamPlayer`（`bgm_players[0/1]`）交叉淡入淡出（约 1.6s 过渡），音乐整体响度统一归一化到 -21.5dBFS RMS 并编码为 44.1kHz OGG，铺在战斗音效下方不抢招。
- 场景映射：
  - 标题菜单 / 序章剧情：`bgm_menu.ogg`（`Asianoriental1`，Koto 筝 + Shakuhachi 尺八 + 弦乐群，Tozan，CC0）。
  - 山门闲逛 / 修炼 / 锻造：3 首东方民乐曲轮换（`RpJian` 剑之曲、`Tyhosi Garden 3`、`Orient Peace Valley`，均 Tozan，CC0），当前曲自然播完自动交叉切下一首，不单曲死循环。
  - 普通地牢战斗：3 首暗色东方 / 迷雾 / 神秘战斗曲列表轮换（约每 52s 换一首，`Night Shift`、`Whispers in the Fog`、`CCO - Mystical music`，CC0）。
  - 秘境专属：剑冢秘境用 `Oriented`（幽暗东方慢板），黄泉陵墓用 `Oriental Somber`（Koto+三味线+尺八忧郁曲）。
  - **Boss「墨甲妖将」双阶段配乐**：一阶段用古筝战曲 `Boss Koto`（G_P），半血狂暴后交叉淡入史诗管弦决战 `The Final Battle`（skrjablin）。
  - 暂停（`state == "paused"`）不切歌，只把音乐音量压低到 32%；濒死/谢幕淡出至静音；结算界面低音量铺标题曲。
- **环境音与鸟鸣**：山门铺无缝循环的山风+山涧流水（`amb_hub.ogg`）并每 7.5~15s 随机轻播一声远山鸟鸣（6 段 CC0 鸟鸣）；地牢与秘境铺低通洞穴风声（`amb_dungeon.ogg`）。

### 非战斗拟音池（91 个 `assets/audio/sfx_lib/p7_*.wav`，全部 0.11~2.90s）
- `sfx_ui`：竹木/木碗轻叩 6 变体；`sfx_wood_deny`：剑意未满时低沉木鱼轻叩 2 变体（原 `hero.gd` 电子提示音）。
- `sfx_card`（翻书展卷 7 变体）用于开启画卷/择路卷轴；新拆 `sfx_confirm`（合卷轻叩 + 玉磬清鸣 3 变体）用于选定墨宝神通；`sfx_relic_chime`（玉磬清鸣 4 变体）用于墨宝开光、墨宝主动技、墨灵灵技与服丹余韵。
- 装配/卸下墨宝用 `sfx_equip`（甲叶+玉珠轻碰 4 变体）；铸剑升级 `_do_forge` 改 `sfx_forge`（真实铁砧锤击 8 变体）。
- 墨铺购买/刷新改 `sfx_shop`（铜钱叮当 6 变体）；波次清场改 `sfx_coins`（灵石铜钱进账）；灵晶拾取保留 `sfx_pickup` 但换成清脆灵玉 `item_gem`（4 变体）；回血丹瓶与墨铺疗伤改 `sfx_heal_pickup`（陶瓶木塞轻拔「啵」声 3 变体）。
- 进山门改敲晨钟 `sfx_bell`（古钟 4 变体）；突破/修炼/渡劫 `sfx_levelup` 全部换成古钟玉磬（6 变体）；进入秘境改石门研磨声 `sfx_portal`（3 变体）；秘境通关改 `sfx_treasure`（开宝箱+灵石入囊混音 4 变体）；波次妖潮 `sfx_wave` 换真实铜号角吹奏（4 变体）。
- `sfx_win` 换真实铜管凯旋短句 + 东方胜利乐句（3 变体）；`sfx_lose` 换黑暗铜锣自然衰减 + 东方失败旋律首句（3 变体）；`sfx_hurt`/`sfx_die` 换真人男声痛哼与低吟切分（6 / 5 变体）。
- 顺带修正：`pet_auto_attack`（墨灵墨弹）原先错误复用 `sfx_pickup`，改为轻微破风声 `sfx_punch_whoosh` 低音量播放，避免拾取音乱入战斗。

### 顺带修复：白虎墨宝临时亮剑偶发不收剑
原收剑条件判断 `hero.sword_stance_t <= 0.0`，而格挡/剑意机制会累加 `sword_stance_t`，导致收剑回调偶发跳过且不再重试。现改为判断角色真实持剑标记 `not hero._sword_in_hand`，并增加一层真实墙钟 1.65s 兜底收剑（玩家主动拔剑时自动避让）。

### 来源与验收
- 音频二进制全部通过 GitHub REST API 下载自 GitHub 的 CC0 镜像仓库 `zuujis-cc0/opengameart-music*` 与 `zuujis-cc0/opengameart-sound-effect*`；逐作品在 OpenGameArt 原页复核许可均为 CC0，作者/链接/GitHub 文件路径存证见 `docs/licenses/p7_music_sfx_credits.md` 与 `p7_audio_sources.json`。
- 原始下载暂存目录位于 `E:\GODOT\sfx_raw_backup\p7_dl`（E 盘、工程外），不会打入导出包。
- 验收：P7 音频专项探针 `tests/p7_audio_probe.gd` **11/11 通过**（含有声卡真实播放 `playing=true`、Boss 半血切曲、场景切换、非战斗池零回退电子音与战斗池零污染断言）；P6 战斗节奏探针 **21/21 通过**；全量 smoke **连续两轮 160/160 通过，stderr 0**。

## P8 打击感与敌人动作质感强化（当前版本）

### 1. 敌人告别「滑冰雕像」：Blender 自建骨骼 + 解析蒙皮 + 程序化武打动作
- 原 `wolf.glb` / `puppet.glb` / `boss.glb` 均无 `skins`、无 `AnimationPlayer`，只有单块静态网格，追击完全靠 `position` 平移雕像。本次用 Blender 4.5 脚本 `tools/bl_build_rigged_enemies.py` 新建完整骨骼并导出带 `skins=1` 的 `wolf_rig.glb` / `puppet_rig.glb` / `boss_rig.glb`：
  - **妖狼**：`Idle / Walk / Run（四足 gallop 奔腾 + 脊柱屈伸）/ Attack（扑咬）/ Hit（受击退缩）/ Death（侧翻倒地）`。
  - **纸傀儡**：`Idle / Walk / Run / Attack（弓步长枪突刺）/ Hit / Death`；长枪显式绑定专用 `weapon` 骨挂在右前臂下，绝不脱手或甩飞。
  - **墨甲妖将（Boss）**：额外含 `Heavy（双手举剑过顶→深蹲劈砸，峰值 0.733s 与地裂出伤帧严格同步）/ Charge（冲撞）/ Cast（召唤）`。
  - 解析距离权重 + 空间区域门控，每动作关键帧跑 `evaluated_depsgraph` 蒙皮最低点贴地校正，防止深蹲/倒地穿地或悬空；动作相位与伤害判定帧逐帧对齐（峰值 0.533s 对齐 `state_dur`）。
- 鬼火 `wisp` 为悬浮灵体，保留原模型并单独处理浮游动画。

### 2. 敌人受击反馈与尸体物理
- 受击硬直 `stun_t` 直接**打断敌人前摇**，复位为追击态并设最小攻击冷却，杜绝「硬直结束零预警反击」；受击骨骼动画 `Hit` + 强击退冲量（傀儡重甲衰减击退）。
- **实心白模爆闪**（`blend_mode = MIX`）在命中当帧立即设置、顿帧期不衰减，恢复时平滑衰减。
- 敌人 `Death` 倒地动画播放完整（`LOOP_NONE` 不会倒地后自动站起），击杀瞬间即脱离 `enemies` 存活列表（波次清场与测试判断不受影响），尸体沿受击方向抛飞滑退（`exp(-5.5t)` 衰减）→ 地面停留 → 末段下沉消散并自动 `queue_free()`，登记在 `main.corpses` 中由 `_clear_run` 兜底清理。
- 顿帧 `hitstop` 期间敌人骨骼 `speed_scale=0` 完全冻结（此前只冻了主角，敌人仍在背景里滑）。
- Boss 不被普通拳硬控，但新增微退（封顶 2.2）与 `_boss_recoil_t` 受击震身反馈，不再像打墙。

### 3. 主角拳脚爆发与镜头反馈
- 出拳**扇形软锁敌** `_soft_aim`（贴身 2.3m 内放宽到 ±118°，解决鼠标稍偏 15~22° 就打空）+ `_magnet_target` 前摇期 22 rad/s 微追踪（不被鼠标瞬间拽回）。
- **重心前送垫步** `_closing_step`：按目标距离计算贴身垫步量（理想接触 1.32/1.42/1.65m，空挥保留约 40% 前送），配合第二段右重拳 1.45 倍伤害、鞭腿终结技重击退。
- 拳脚命中帧去掉盖过肉搏的大音量破风声（仅空挥播轻破风），改为 `sfx_punch_impact` + `sfx_meat`（切肉闷响）+ `sfx_punch_heavy`/`sfx_heavy_thud`（低频胸腹重击）分层叠加；剑击叠加 `sfx_meat` 增强斩切实感。
- 分级顿帧（轻拳 0.078s / 右重拳 0.095s / 鞭腿 0.13s，暴击再加 0.035s），终结技命中附加 `impact_frame(0.06)` + 慢动作 `slowmo(0.10s)` + 地面金色冲击波环。
- 镜头震屏重做：`shake` 累加乘数 0.85、`trauma²` 位移乘数 0.62→1.95、衰减 1.35→2.6、`punch` 冲拳上限 0.7→1.05（此前震屏位移仅 3~4cm 肉眼几乎不可见）；伤害浮字起点抬高至 y=0.95、字号增大。

### 4. 验收
- `tests/p8_impact_probe.gd` **15/15 通过**；`tests/p8_photo_qa.gd` 无头/窗口骨骼定格特写目检通过。
- P6 战斗节奏探针 **21/21 通过**（拳脚/剑招命中帧窗口、去滑步步速匹配、音效池约束全部保持）；P7 音频探针 **11/11 通过**。
- 全量 smoke **连续两轮 160/160 通过，stderr 0**；渲染器保持 `gl_compatibility`。

## P10 表现层根本重做：人物建模 / 地牢场景 / 打击特效 / 配乐（当前版本）

> 针对反馈「场景建模和人物造型、音乐、打击效果不达标」对四项表现层做整体替换；P9 玩法框架（4 职业 BD、左下红蓝球 HUD、右上小地图、左键点地/点怪、战斗不弹卡、传送门跨层、复仇剧情）与 `gl_compatibility` 渲染器、45° 斜俯视镜头保持不变。

### 1. 人物建模重建（13 件 GLB，`assets/models/p10/`，脚本 `tools/p10_build_models.py`）
- 全部改用真实比例仙侠底模（约 1.8m、7.5 头身，告别方块/圆球拼装）：剑仙「青云剑修」蓝白刺绣长袍、法师「秘法执政官」紫袍女修、灵魂摆渡人墨青老者（左手魂灯 + 右手长柄镰杖）、武士「赤刃修罗将」朱漆甲；小怪：幽冥妖狼、血刀邪修、幽冥咒师、重甲机关武偶；Boss：血蚀剑魔·墨渊（血红重剑）、紫霄灭道魔尊（紫袍法杖）、赤霄刀魔（铜赤重剑）、幽冥渡主·夜荼（冥紫巨镰）。
- 骨骼重定向工程内 39 段动捕动作（Idle/Walk/Run/Attack/Combo/SwordSlash/Heavy/Charge/Cast/Hit/Death 等），武器挂在 `hand_R` 手骨下带 `HeroSword`/`HeroSheath` 节点与 `SwordTip`/`SwordHilt` 标记（法杖晶石金环、魂珠镰杖、3D 立体飞剑不再用光管方块）；武器钢面统一换亮银金属 PBR 材质。
- 全部 12 个人形模型动画数 39、妖狼 9，已通过 `--headless --import` 与实机探针校验。

### 2. 地牢场景重建（KayKit Dungeon Remastered 手工模块 MultiMesh，`scripts/p9_dungeon.gd`）
- 代码方块墙/方盒/霓虹灯管全部替换为手工地牢模块：`floor_tile_large` 精确铺满 `walk_rects`（贪心最大矩形分解、零重叠零空洞、顶面 y=0），4m 墙（`wall/wall_arched/wall_cracked/wall_pillar/wall_window_open`）沿碰撞边界自动留门洞；`torch_mounted` 火把 + 合并火苗 MultiMesh、各主题色 `banner_*` 旗帜（贴墙中心）、嵌入式 `pillar` 壁柱、四角柱、木桶/酒桶/木箱堆/书架杂物、真 `chest_gold` 宝箱、`table_medium` 石祭坛、Boss 房四角火盆。
- 暗色调参考《哈迪斯》地牢：地板/墙面乘色压暗、环境光 0.24、曝光 0.96、暗雾 0.017、太阳光 0.74；22 盏暖色火把 OmniLight 池跟随玩家在最近火把间动态分配并闪烁；地面纹章缩小压暗不再像残留特效。

### 3. 打击与技能特效重做（`scripts/main.gd` / `scripts/vfx.gd` / `scripts/vfx_lib/gh_vfx.gd`）
- 公共 `melee_arc`/`slash_arc` 总闸口与 `p9_spawn_arc_slash` 全部改用 1024×1024 月牙刀光贴图（`assets/vfx/pack/slash_frost/jade/ember/gold_wide/gold_thin/gold_cross/violet_bolt/wind…` 按元素色自动选图）+ EDGEFLUX 3D 立体刀弧（残影层）+ 方向性火星粒子（`gh.emit_particles`），彻底移除扁平色块扇形/圆环甜甜圈/方条光刃/白球。
- 命中反馈精确到敌人接触面：拳脚 `melee_fist_impact` + `real_spark_burst` + 重拳地面 `melee_ground_crack`；刀剑按色 `slash_*` + `real_spark_burst(_cyan)`；暴击 `real_star_flare`；法阵技能 `magic_bagua_gold/crimson/cyan/sword_array/hexagram/taiji_ink` 平铺贴图；直线技能 `slash_thrust_*` + `gh.bolt` 能量束；飞剑换 4 棱钻石截面立体剑身（金属高光 + 细灵纹 + 护手剑柄）；投射物换 `magic_spirit_orb` 能量贴图（billboard）。
- 保留并强化分级顿帧/震屏/方向 punch/受击布料冲量；单次命中贴图与闪光亮度收敛，避免过曝白团。

### 4. 配乐替换：Kevin MacLeod 实录民族乐器 / 交响曲库（CC BY 4.0）
全部 BGM 从电子合成 loop 换为 Kevin MacLeod（https://incompetech.com ）创作的 CC BY 4.0 配乐（`assets/audio/bgm/km_*.mp3`）：
- 山门轮播：`km_eastern_thought`、`km_ishikari_lore`、`km_arid_foothills`；主菜单：`km_despair_triumph`
- 战斗：`km_asian_drums`、`km_shenyang`、`km_the_descent`；剑冢：`km_rising_tide`；幽墓：`km_ossuary_air`
- Boss：`km_five_armies`、`km_clash_defiant`（另有 `km_black_vortex`、`km_lost_time` 备选）

**License attribution（CC BY 4.0，https://creativecommons.org/licenses/by/4.0/）**：Music by Kevin MacLeod (incompetech.com), licensed under Creative Commons: By Attribution 4.0 License. 曲名：Despair and Triumph、Eastern Thought、Ishikari Lore、Arid Foothills、Asian Drums、Shenyang、The Descent、Rising Tide、Ossuary Air、Five Armies、Clash Defiant、Black Vortex、Lost Time。

### 5. 验收
- 实机渲染探针 `tests/p10_shot_probe.gd`：山门 + 四职业地牢/普攻命中/技能 + Boss 房共 15 张 1600×900 截图（`docs/shots/p10_*.png`），无脚本错误。
- `--headless --import` 重新导入 200+ KayKit 模块与 13 个 mp3；全脚本 `--check-only` 通过；`--quit-after` 运行 0 SCRIPT ERROR。
- 材质/模型署名：KayKit Dungeon Remastered（CC0）；角色底模与动作来源见 `docs/licenses/`。


## P11 打击/技能特效换代 · 武器抽取与五档品阶 · 技能树与 HUD 重排（当前版本）

> 针对反馈「打击感和技能特效仍然很垃圾；武器不战斗时收起、开局没有武器、靠掉落或铁匠铺打造获得，分绿/黄/红/橙/紫五档（紫为最高，仅 BOSS 掉落）；技能槽改小、蓝球移右且仅学过魔法技能的角色才显示、槽位显示技能图片、升级得技能点在天机碑技能树里学习与升级技能」的三项改造。

### 1. 打击与技能特效换代：KanaWorks Sakuga 手绘序列帧（`scripts/vfx.gd`、`assets/vfx/sakuga/`）
- 经 GitHub 找到并接入开源手绘特效序列帧库 `kanaworksai-hue/kanaworks-sakuga-vfx`（90 组 catalog，本工程取用 41 组主资产 + 15 张 shared 贴图，2048² 网格 8×8/4×4，30fps，含 contact 帧元数据，整合为 `vfx.gd` 顶部 `const SAKU_META`）。
- 新增 `vfx.sakuga(id, pos, size, opts)`：Sprite3D 逐帧 flipbook（`hframes/vframes` + `_saku` 逐帧推进；支持 add/flip/tint/fps/start/loop/life/ground/rot/alpha 参数；column/strike/vortex/aura 自动落地）与 `vfx.sakuga_hit(elem, pos, big)` 按元素（剑/火/雷/暗/毒/光/岩/水/风）选冲击波。
- 接入点：普攻/技能命中必出 sakuga 冲击 + 暴击叠 `light_impact_01`；`p9_spawn_arc_slash` 按配色选手绘刀光；陨石落地 `fire_impact_03`；四职业 16 个职业技能与武士旋风斩每一跳均插入对应 sakuga（冰/雷/光/暗/毒/水/火/岩/风 + 起手 `light_charge_01`/`light_aura_01` 蓄力光环，Lv5 圆满再叠一层蓄力）。
- 修复关键坑：Sprite3D 一旦挂 `material_override`，节点自身 `texture` 不再自动绑定，材质必须在 `albedo_texture` 显式绑图（`_saku_mat(add, tint, tex)` 按贴图路径做缓存键），否则会渲染成白色方块遮挡画面。

### 2. 武器系统：非战斗收起 / 开局无兵刃 / 五档品阶 / 掉落与打造
- 开局不再自带兵刃：`p11_init` 迁移会清空 `eq.weapon` 并从行囊剔除全部 weapon；新档只赠 3 件非武器防具饰品 + 3 件行囊装备。山门/非战斗状态下 `_sync_class_weapon` 隐藏武器节点（空手），进入地牢战斗自动取出；无兵刃时全程空手。
- 品阶改为 5 档：绿品·凡铁 → 黄品·精钢 → 红品·赤炼 → 橙品·天工 → 紫品·神兵（`RARITY_BOSS_ONLY = 4`，仅镇守妖王掉落）。武器按品阶给刃身 emissive 染色并随品阶略微放大（体积 1 + 0.05×rarity）。兵刃带 `wclass` 本命职业：本命 affix ×1.15、异职 ×0.5；只有本命兵刃能随时取出，异职兵刃不自动装备。
- 掉落：BOSS 必掉 3 件 —— 紫品本命兵刃 + 橙品 + 高阶装备（横幅「镇守妖王伏诛 · 紫品神兵现世」）；精英必掉 1 件；傀儡/石傀/魂火 2.2%、普通 1.2% 掉装备（45% 偏好 weapon 并带本职业 hint）；宝箱/精英房首件 50~55% 为武器。走近自动拾取、强力直接换装、紫品专属横幅。
- 铁匠铺重写为「铁匠铺 · 铸兵炉」：三档炉火 `FORGE_TIERS`（凡工炉 70 灵石 [绿52/黄34/红12/橙2]、精工炉 220 [黄52/红36/橙12]、天工炉 520 [红48/橙52]），炉火只出本职业本命兵刃、上限钳制在橙品；保留装备强化与境界炼器。山门提示改为「F · 铁匠铺 · 打造兵刃 / 淬炼装备」。

### 3. 技能树 / 技能点 / HUD 重排（`scripts/ui.gd`、`scripts/hero.gd`、`scripts/p9_data.gd`、`assets/ui/skills/`）
- 开局四技能全为 0 级（未习得不能施放：`cast_class_skill` 拦截并弹浮字「未习得 · 往山门天机碑技能树修习」）；每次升级 `skill_pts + 1`（浮字「技能点 +1」）。
- 天机碑 BD 面板新增「【技能树 · 职业】可用技能点 N」与 `skl_0..3` 按钮：Q→E→R→Shift 前置链（需前置 ≥1 级），每技能最高 5 级；未习得显示金色立绘「学习（-1 技能点）」，已学显示「升级 LvX→X+1」；无点数/前置未满足自动置灰。
- 技能等级收益：每级技能伤害 `+16%`（`SKILL_POW_PER_LV`）、冷却 `-5%`（`SKILL_CD_PER_LV`，向下限钳制）。
- HUD 重排：红球仍在左下（16..160 / bottom -160..-16）；**蓝球移到右下**（offset -126..-16 / -126..-16），且只有学过魔法技能的角色才显示（`show_mp = hero.has_magic_skill`：法师/摆渡人全技能、剑仙 Q/E/Shift 为魔法，武士仅 Q 为魔法）；技能槽缩小为 50×44 px、8 槽 pitch 60；每槽显示 128² 技能图标（`tools/p11_skill_icons.py` 生成 22 张：四职业普攻/技能/闪避/锁定），未习得槽位压暗并标「未学」，已学标 `LvN`，冷却与耗蓝数字缩小到 17 号字，键位提示 11 号字。

### 4. 验收
- `tests/p11_shot_probe.gd` 实机探针 **33/33 断言通过**：开局无兵刃/无技能/无技能点、山门空手且武器收起、前置未点亮不可跳学、学习/升级扣点、天机碑与铁匠铺面板、天工炉只出本命红/橙兵刃、入地牢武器取出、未习得技能无法施放、已习得技能可施放、法师未学技能无蓝球/学会后出现蓝球、BOSS 必掉紫品神兵（3 件）并走近自动拾取、紫品兵刃 `_weapon_rarity == 4`。
- 探针共输出 13 张 1600×900 实机截图（`docs/shots/p11_*.png`）；`--headless --import` 导入 41 组 sakuga + 15 张 shared + 22 张技能图标；`--quit-after` 无 SCRIPT ERROR。
- 导出 `build/InkImmortal.exe`（约 505MB）启动实测：主菜单正常显示 → 点击「踏入山门」→ 剧情对话 → 山门 HUD 正常渲染（`p11_exe_boot.png` / `p11_exe_hub.png`）。

### 署名 / 许可
- **Hand-drawn VFX flipbooks by KanaWorks (@KanaWorks_AI)** — GitHub: `kanaworksai-hue/kanaworks-sakuga-vfx`，免费使用需署名 @KanaWorks_AI；本工程取用其中 41 组特效序列帧 + 15 张贴图（`assets/vfx/sakuga/`），未修改原图。
