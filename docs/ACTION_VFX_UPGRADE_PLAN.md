# 《墨仙途》动作 · 打击感 · 特效 升级到一流水准的完整方案

> 目标：把「AI 味、简陋」的观感换成《哈迪斯 II》《师父 Sifu》《鬼泣 5》《Hi-Fi Rush》《墨境》那一档的
> 动作体态、拳拳到肉的打击反馈和层次丰富的特效。
> 约束：Godot 4.8 + GL 兼容渲染（不改 Forward+）、Blender 4.5.2（E:\GODOT\tools\blender）、一切落 E 盘。
> 调研日期：2026-12-27，网络可达性已实测（见各节「可达」标注）。

---

## 0. 先说清「为什么现在显简陋」

| 现状 | 一流游戏的做法 | 差距 |
|---|---|---|
| 动画是脚本/关键帧硬摆出来的 18 段左右（Idle/Walk/Run/Punch1/Punch2/Kick3/DrawSword/…），每招一两个姿态 | 真人动捕打底 + 物理修正；每招拆成「起势(蓄力) → 出手(1–3 帧到达) → 命中 → 随挥 → 收招」五段，拳 6 招 + 剑 5 段 + 受击 4 向 + 闪避 + 处决 | 动作的「重心、蹬地、转胯、惯性」缺失 → 像纸片/机器人 |
| 特效是 Pillow 程序画的贴图 | 3D 刀光 Mesh + 拖尾（Trail3D）+ 预烘 flipbook 序列帧 + 多层 GPUParticles + 后期 | 平面、单层、缺体积和发光 |
| 命中反馈：飘字 + 简单震屏 | hitstop 分级（顿帧）+ hitstun/击退 + 受击白闪 + 方向性冲击粒子 + 分层音效 + 镜头 punch/zoom | 没有「打到肉」的物理确认感 |

**结论：一流水准 = 真动捕数据（or 自己拍） + 物理修正工具 + 动画分段状态机 + 打击反馈 8 件套 + 3D 特效管线。**
下面逐个给出具体工具、价格、获取方式和接到《墨仙途》的方法。

---

## 1. 动作（Animation）—— 四条路线，全部可实现

### 路线 A：直接拿现成的专业动作数据（最快、最像样）

| 来源 | 内容 | 格式 | 授权/价格 | 可达性 |
|---|---|---|---|---|
| **Mixamo**（Adobe） | 数千条：Kickboxing Combo、Sword Slash、Punch、Dodge、Hit React… 可上传自己角色自动绑定 | FBX（Mixamo 骨架） | 免费，需 Adobe 账号登录 | ✅ www.mixamo.com 直接可达（200） |
| **Rokoko 免费包** | 263 条大包 + 6 条武术 + 13 条格斗 + 10 条武器格斗 + 16 条走跑循环；30fps、Mixamo 骨架、**可商用** | FBX | 免费（邮箱登记换下载） | ✅ rokoko.com 可达；下载按钮走弹窗登记 |
| **ActorCore**（Reallusion） | 专业动捕库，含刀剑武术；每天免费下载 10 条 | FBX / BVH | 每日 10 条免费 | ✅ actorcore.reallusion.com 可达 |
| **CMU Motion Capture DB** | 2,605 段（走跑跳、打斗、体育） | BVH（有在线转 FBX） | 免费，可商用（不可转卖数据） | ✅ mocap.cs.cmu.edu |
| **SFU Mocap DB** | ~44 段，含武术、舞蹈 | BVH / FBX | 免费 | ✅ mocap.cs.sfu.ca 可达 |
| **Cosindra MotionSmith 免费包** | 1200+ 条动作，自带 20 条格斗（直拳/勾拳/上勾拳/膝撞/侧踢/回旋踢/刺剑/格挡/闪避/受击/倒地起身），**直接给 GLB** | FBX + GLB | 免费可商用 | ✅ cosindra.ai 可达，无需登录 |
| **Quaternius Universal Animation Library** | 130+ 条手 K 风格化动作（剑/拳/跳跃/受击） | FBX / GLB | CC0 公共领域 | ✅ quaternius.com 可达 |

> 推荐第一步：**Cosindra GLB（零门槛，当天能用）+ Rokoko 格斗/武术包 + Mixamo Kickboxing/Sword 系列**。
> 用法：Blender 导入 FBX/GLB → 重定向（Rokoko 和 Mixamo 都是 Mixamo 骨架，一套重定向全吃）→ 导出 GLB 给 Godot。

### 路线 B：自己拍 —— 手机/摄像头 AI 动捕（「真人味」最浓）

| 工具 | 方式 | 免费额度 | 导出 | 备注 |
|---|---|---|---|---|
| **Rokoko Vision** | 上传视频，AI 转动捕（单摄/双摄） | 免费档（单摄、限时） | FBX / BVH | Rokoko Studio 也可实时把动捕打进 Blender |
| **Plask** | 浏览器视频动捕，含手指 | 免费：每天 15 秒 | FBX / GLB / BVH | plask.ai 可达；付费 $18/月 |
| **DeepMotion / Move.ai / QuickMagic / RADiCAL** | 同类视频动捕 | 各有免费额度 | FBX / BVH | Move.ai 免费约 300 credits（≈50 秒视频） |
| **FreeMoCap** | 开源多摄像头方案（2+ 摄像头） | 完全免费 | FBX/BVH/C3D | 需要动手布置 |

**玩法（零成本、效果立竿见影）：** 用手机拍自己：
- 原地空击 6 个拳脚动作（各 2 秒，全身入镜、侧面+正面各一遍）
- 持棍/木刀挥 5 段（劈、撩、横斩、突刺、回旋斩）
- 走路、跑步、急停、受击踉跄各 3 秒
→ 丢进 Plask 免费 15 秒/天 或 Rokoko Vision → 得到 FBX → Blender 重定向到云逸骨骼 → 导出。
> 注意：AI 动捕一次只出 15 秒，但个人开发者做一套基础动作两周就能攒齐。

### 路线 C：物理修正与手动精修 —— Cascadeur（「AI 味」的终结者）

- **Cascadeur**：专为动作游戏做的物理动画软件。官方政策：**年营收 <10 万美元的独立开发者免费使用完整工具集**（导出限制 300 帧 / 120 关节，单条动作绰绰有余；Pro $300/年）。
- 核心功能：
  - **AutoPhysics**：给任何动画加真实重力/惯性/平衡，自动修出「人该有的重心」；
  - **AutoPosing**：神经网络辅助摆姿，改手部位置全身自动跟；
  - **Animation Unbaking**：把 Mixamo 那种逐帧烤死的动捕变成可编辑关键帧（这是把动捕「用活」的关键）；
  - **Inbetweening（AI 补间）**：给首尾两个关键姿自动生成中间帧；
  - **Secondary Motion**：一键加抖动、重叠、惯性；
  - **Copy/Paste Retargeting**：不同骨架/体型互拷动画。
- 支持导入 Mixamo / UE / Daz / CC 标准骨架，导出 FBX → Blender。
- 获取：cascadeur.com 可达（下载页直接下 Windows 安装包）。
- **工作流**：Mixamo/自拍动捕 FBX → Cascadeur Unbake → 改姿态 + AutoPhysics → 导出 FBX → Blender 导出 GLB（Godot 动画）。

### 路线 D：Blender 内精修 + Godot 内程序化

- Blender：Rigify / Auto-Rig Pro（付费，重定向神器）；免费 retarget 插件；NLA 编辑器做连招衔接；足部 IK 锁脚贴地；弹簧骨（Wiggle）做衣摆/发带二次运动。
- Godot 4.8 侧：
  - `AnimationTree` + `AnimationNodeStateMachine` / `BlendSpace2D`（走跑 8 向混合）；
  - **攻击三段拆分**：`Windup → Hit → Recover`，命中帧由 Animation 的 Call Method Track 触发伤害判定（判定框挂骨骼点随动），音频/粒子/顿帧全部对齐命中帧；
  - **Root Motion**：出手带位移（突进拳、踏步斩），不再原地滑步；
  - **输入缓冲 + 取消窗口**：出手后 X 毫秒内按下一招直接接段，连招才跟手；
  - **SkeletonModifier3D 系列（Godot 4.4+ 内置）**：LookAt / CCDIK 等用代码约束脚落地、头看向目标；
  - 状态机：Idle / Run / Dash / Hurt(前/后/浮空) / 6 拳脚连段 / 5 段剑诀 / 处决 / 死亡。

### 动作设计原则（写动作时的检查表）

1. **五段式**：起势(anticipation 蓄力，3–8 帧，重心反压) → 出手(1–3 帧到命中点) → 命中(顿帧/定格) → 随挥(follow-through 惯性甩出去) → 收招(recovery 回位，可被取消)；
2. **三段节奏**：每个连段动作 0.35–0.55 秒，命中点在 35%–45% 处；
3. **体态**：拳从地起 —— 蹬地 → 转胯 → 送肩 → 出拳；闪避/跑步要有重心下沉与前倾；急停要「刹」；
4. **左右开弓**：连段里左右手交替，不要同一只手来回；
5. **受击必须动**：敌人每次挨打有硬直 + 击退 + 受击动画（至少 2 个变体 + 1 个浮空）；
6. **残影/挤压拉伸**：关键 2–3 帧可做手/武器拉伸（smear），高速动作才「快得有形状」。

---

## 2. 打击感（Game Feel）—— 8 件套，代码量小、收益最大

按性价比排序，全部在 Godot 里几十行就能上：

| # | 技术 | 做法 | 参数建议 |
|---|---|---|---|
| 1 | **顿帧 Hitstop** | 命中瞬间冻结世界或冻结受击者+攻击者，用真实时间计时（`Engine.time_scale` 或自定义 timer；注意暂停/顿悟面板不受影响） | 轻拳 0.03–0.05s；重拳 0.06–0.08s；剑 0.08–0.12s；大招/暴击 0.14–0.2s + 0.1s 慢动作收尾 |
| 2 | **受击硬直 Hitstun + 击退** | 敌人被打后进入 `stagger` 状态 N 帧，停掉它一切行动，再沿攻击方向位移+减速 | 轻击 0.12s / 击退 0.6m；重击 0.25s / 1.4m；浮空 0.5s |
| 3 | **受击闪光** | 材质在 1–2 帧内整体变亮白（用 `material_overlay` / 自发光 shader 参数 / 复制材质加 emission） | 白闪 0.06s 内衰减，暴击加红/金色描边 |
| 4 | **方向性受击粒子** | 沿「攻击者→目标」方向喷扇形火花 + 墨滴 + 冲击圆环 + 地面尘 | 粒子寿命 0.15–0.35s；HDR 自发光 ×2–4 |
| 5 | **镜头反馈** | ① trauma 震屏（trauma²增长、线性衰减）② 方向性 punch（镜头沿击打方向猛推一点再回弹）③ 命中瞬间 FOV 收缩 1–2% | 轻击 trauma 0.15；重击 0.35；暴击 0.5 + punch 0.12 + zoom punch 0.2 |
| 6 | **分层音效** | 每一下 = 挥空 whoosh（对齐出手）+ 命中 thud（低频）+ crack（高频）+ 金属/骨 tick；**每次音高 ±5%~8% 随机 + 3–4 个样本轮换** | 免费音源：freesound.org、Sonniss GDC Game Audio Bundle（每年免费 GB 级）、OpenGameArt |
| 7 | **受击数字与弹窗** | 伤害数字延迟到命中帧才跳；暴击字号放大 + 抖动 + 变色 + 「!」；击破给全屏淡白 | 已在做，需配合顿帧节奏 |
| 8 | **顿帧帧定格（Impact Frame）** | 大招/暴击瞬间：全屏 1–2 帧黑底白剪影（或反色）+ 径向速度线，随后正常画面 | 用 `ColorRect` + shader 做，0.03–0.05s，别滥用 |

> 外加两种「看不见但致命」的：
> - **输入缓冲**（0.15s）+ **取消窗口**：连招跟手的关键；
> - **命中判定帧对齐**：伤害在命中帧由动画事件触发，音效/粒子/顿帧同一帧发出，玩家才会觉得「打到了」。

参考资料：Vlambeer《The Art of Screenshake》、Squirrel Eiserloh 的 trauma 震屏模型、Godot 社区有现成 hitstop/震屏/白闪模板可抄（dev.to "Make every hit in Godot 4 feel heavy"、codingquests.io Godot Game Feel Lab、manuelsanchezdev.com Game Feel 20 principles）。

---

## 3. 特效（VFX）—— 从 Pillow 贴图升级到 3D 管线

### 3.1 引擎内「原生 + 轻量」层（先做，零资源）
- **Trail3D（Godot 4.8 新内置节点，GL Compatibility 可用！）**：挂在剑尖/拳锋上出刀光拖尾，配渐隐贴图 + 自发光 → 立刻有「剑气」。
  - 备选：GPUTrail3D 插件（celyk，GitHub 开源）。
- **GPUParticles3D**：命中火花、墨雾、火焰粒子、灵气上升；用 `ParticleProcessMaterial` 的 `flipbook` 配序列帧。
- **3D 刀光 Mesh**：Blender 里做月牙/环形 Mesh，挂「UV 滚动 + 边缘发光 + dissolve」shader，比贴图立体 10 倍。
- **屏幕后处理**（CanvasLayer shader）：受击红边、暴击色差、冲刺径向模糊、顿帧黑白闪、低血量暗角。

### 3.2 序列帧特效（flipbook）—— 用 Blender 自己烘，别再 Pillow
- 做法：Blender EEVEE 里摆粒子/体积/几何节点做火焰刀光 → 渲染 8–16 帧 256–512px 透明 PNG 序列 → 拼成 atlas → Godot 粒子 flipbook 贴图。
- 工具：
  - **Blender 免费插件 SimpleTrail / Sword Trail**（几何节点，一键给剑生成拖尾 + fire/sunburst/ice 材质）；
  - **Light the Trail**（Superhive 付费，17 个预设：刀光/残影 Ghost/烟/闪电/樱花瓣）；
  - **EmberGen**（付费实时烟雾/火焰）、**Houdini Apprentice**（非商用免费）—— 进阶可选；
  - **After Effects / DaVinci Fusion** 也能做 2D 程序化特效序列。

### 3.3 现成资源库（已试过 Mythic Slash VFX、RPG VFX Bundle，再补这些）
- `itch.io` runanstudio **Stylized VFX Pack（17 个，免费，含 Godot 脚本 + JSON 时序 + 2D/3D 两版）**；
- `itch.io` Nightshift Pixel **Pixel VFX for Godot 4 – 25 Spells + 20 Shaders**（付费/部分免费）；
- Superhive/REBOO **Godot Combat VFX Mega Pack – 106 个风格化 3D 特效**（付费）；
- Kenney / OpenGameArt / EffectHub 免费粒子贴图；RealTimeVFX 论坛参考。
- ⚠️ itch.io 实测连接超时，需用代理或让浏览器下载；GitHub / raw.githubusercontent / cdn 都通。

### 3.4 一流特效的层次配方（每个招至少叠 4 层）
1. **主形**：3D 刀光 Mesh / 拖尾（0.15–0.3s，随动作划出）;
2. **峰值光**：命中瞬间闪光球（HDR ×3，0.08s 快速放大缩小）;
3. **溢出粒子**：火花/墨滴/碎屑（扇形 12–24 枚，重力+阻力）;
4. **余韵**：烟尘/雾/余烬（1–2s 慢飘）+ 地面焦痕/水渍 decal + 抖动的地面光;
5. （可选）**屏幕层**：命中帧色差/暗角/径向模糊。

---

## 4. 落地路线图（按投入产出比，全部在 E 盘）

| 阶段 | 内容 | 产出 | 预估 |
|---|---|---|---|
| **P0 管线** ✅ | 装 Cascadeur（免费档）；下 Cosindra GLB + Rokoko 格斗包 + Mixamo；Blender 里把云逸骨架的重定向模板搭好并验证一条 | 1 条 Mixamo 动捕在游戏里能播 | 0.5–1 天 |
| **P1 主角动作** 🔄 | 拳 6 招连段（直/摆/勾/正蹬/鞭腿/膝撞）、闪避翻滚、受击、剑 5 段（劈/撩/横/突刺/回旋）；三段拆分 + root motion + 取消窗口 | 一套真人动捕打底的动作库 | 2–3 天 |
| **P2 打击感 8 件套** ✅ | Hitstop 分级、Hitstun+击退、白闪、方向粒子、trauma+punch+zoom、分层音效、impact frame、连招缓冲 | 手感质变 | 1–2 天 |
| **P3 特效** | Trail3D 剑光、Blender 烘焙 flipbook、命中 5 层配方、BOSS 大招演出 | 视觉质变 | 2–3 天 |
| **P4 敌人 & BOSS** | 妖狼/傀儡/巫祝/BOSS 各配 2–4 条动捕（受击/攻击/硬直/死亡）+ BOSS 阶段演出 | 整套战斗质感统一 | 2 天 |
| **P5 验收** | 每阶段实机对比截图/GIF、smoke 回归、导出 exe | 交付 | 每阶段 0.5 天 |

**进度记录**
- P0 ✅：Cosindra 5 条动捕 GLB + `tools/mocap_retarget.py` 重定向（提交 `a55b23a`）。
- P1a ✅：`Walk / Run / Punch1 / Punch2 / Attack1` 换真人动捕切片 + 三段式命中帧 + 输入缓冲 0.20 s / 取消窗口 0.06 s（提交 `921de73`）；P1b 待做：`Mocap_DodgeRoll` 接御风步、受击 `Hit`、剑 `Attack2/Attack3`、`Kick3` 动捕源。
- P2 ✅：8 件套全部落地（`main.gd` hitstop/slowmo/trauma/punch(dir)+FOV/impact_frame/hit_was_crit/分层音效；`enemy.gd` 白闪 overlay + 肉感弹缩 + 默认短僵直；`vfx.impact` 方向星爆卡；`ui.gd` `screen_impact` 黑白反相+速度线叠层）。smoke 156/0，exe 已重导出实机到山门，GL 兼容下 impact shader 实拍验证通过。
- P3 🔄：**P3a 已落地** —— 3D 剑光拖尾 `scripts/sword_trail.gd`（`hand_R` 骨骼驱动的 ImmediateMesh 三角带，剑意 3 档配色，0.17 s 衰减），已在真实渲染探针中确认骨骼采样随挥砍移动（剑尖 y 0.29 → 2.41 → 0.16）并绘制；余下：Blender 烘焙 flipbook 命中序列、命中 5 层配方统一封装、BOSS 大招演出。

## 5. 需要用户配合的 2 件事
1. **Mixamo 需要 Adobe 账号登录**（免费）——可让内置浏览器登一次，或用户自己下载 FBX 到我指定目录；
2. **rokoko.com 免费包需邮箱登记**（免费可商用）——同样可浏览器登记或用小号邮箱。
> 其余（Cosindra、SFU、CMU、Quaternius、Cascadeur）**无需账号可直接下**，我可以立刻开工。

## 6. 参考链接
- Cascadeur 官网/免费政策：https://www.cascadeur.com/
- Plask 价格：https://plask.ai/en-US/pricing
- Rokoko 免费动捕资源：https://www.rokoko.com/free-resources?category=Free+mocap
- CMU 动捕库：http://mocap.cs.cmu.edu/
- Cosindra 免费格斗动画（GLB）：https://cosindra.ai/motionsmith/free-animations
- afk.ai《Free Mocap & FBX Animations: 10 Sources》(2026-11)：https://afk.ai/guides/free-mocap-fbx-animations
- Godot 打击感教程（dev.to）：https://dev.to/darrellbest/make-every-hit-in-godot-4-feel-heavy-hitstop-screen-shake-flash-and-layered-sounds-7l7
- Godot Game Feel 20 原则：https://www.manuelsanchezdev.com/blog/game-feel-principles-animated-godot
- Godot Trail3D 官方文档（4.8）：https://docs.godotengine.org/zh-tw/4.x/tutorials/3d/using_trail_3d.html
- runanstudio 免费 Stylized VFX Pack：https://runanstudio.itch.io/