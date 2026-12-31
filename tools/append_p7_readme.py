# -*- coding: utf-8 -*-
sec = """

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
- 原始下载暂存目录位于 `E:\\GODOT\\sfx_raw_backup\\p7_dl`（E 盘、工程外），不会打入导出包。
- 验收：P7 音频专项探针 `tests/p7_audio_probe.gd` **11/11 通过**（含有声卡真实播放 `playing=true`、Boss 半血切曲、场景切换、非战斗池零回退电子音与战斗池零污染断言）；P6 战斗节奏探针 **21/21 通过**；全量 smoke **连续两轮 160/160 通过，stderr 0**。
"""
p = r"E:\GODOT\InkImmortal\README.md"
s = open(p, encoding="utf-8").read()
if "## P7 开发记录" not in s:
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        f.write(s.rstrip() + "\n" + sec)
print("README P7 section appended.")
