# 可用素材分类库

整理日期：2026-07-22。这里集中保存可由 Godot 直接读取的 PNG、OGG 与随包许可证文本；PSD、GIF 演示图和 ZIP 备份仍留在用户下载目录，没有复制进运行时工程。

本次整理采用“复制归档”，没有删除或改名 `/home/hwx/Downloads/` 中的任何原始文件，也没有移动 `assets/craftpix/` 下正在被旧场景引用的资源。

| 目录 | 文件数 | 内容 |
| --- | ---: | --- |
| `humans/` | 373 | 三名主角、额外动作、近战身体层、市民、商人、6 名流浪者、人形反派、中国街、商务区、赛博警备队与港口人形单位 |
| `robots_mechs/` | 234 | 城市机械兵、中国街、商务区与警备队机械单位、警用载具、港口机器人、战斗机甲、载具与机械 BOSS |
| `weapons_items/` | 595 | 两套角色枪械分层、传统/赛博枪图、Rezok 枪械、近战/护甲/服装/弹药与消耗品图标，以及101张食物图标/总览图 |
| `environments/` | 788 | 工业区、唐人街、中央城区、绿色隔离区、赛博海滩、赛博沙漠城市与赛博农场的图块、背景、物件与动画物件 |
| `audio/` | 30 | Prunus 枪声与爆炸音效 |
| `effects_ui/` | 17 | 受击、格挡、烟雾、HUD、生命条与鼠标指针 |
| `wildlife/` | 39 | 狗、猫、老鼠和鸟的环境动画 |

当前直接进入玩法的新素材：

- `humans/chinese_street/2/`：光剑武士支援的完整五组动作；
- `humans/chinese_street_bosses/2/`：重型激光炮兵支援的72×72完整动作；其中Attack2自带蓄能球、激光束与消散帧；
- `robots_mechs/chinese_street/4`～`6/`：唐人街挑战的三类机械敌人；
- `environments/chinese_street/`：唐人街夜景、平台图块和场景资源；
- `weapons_items/weapons_ammo_icons/1 Icons/Icon1_05.png`：战地医疗药剂图标。

暂未进入玩法的新增储备：

- `humans/homeless_characters/` 保存 6 名 48×48 流浪者角色、36 张 PNG；均包含 Idle/Walk/Hurt/Death/Special，第 1 名另有 Idle2，第 5 名另带五种瓶子投掷物。可用于唐人街居民、救援目标、中立 NPC 或投掷型敌人。
- `weapons_items/clothing_icons/` 保存 40 枚原始 32×32 服装图标，可用于后续服装商店、装备栏、外观收藏或防具系统；当前没有运行时引用。
- `environments/central_city/` 保存 Central City 的 12 张运行时 PNG，包括底色、前/中景雾、建筑、道具、平台图块与 1920×1280 示例构图；可用于后续中央城区挑战地图，当前没有运行时引用。
- `humans/chinese_street_bosses/2`～`3/` 保存两名中国街人类 BOSS 的22张动作 PNG；`robots_mechs/chinese_street_bosses/1/` 保存履带机械 BOSS 的12张动作、炸弹、爆炸与子弹 PNG。当前均未进入玩法。
- `humans/various_bosses/1`～`2/` 保存两名72×72人形 BOSS 的20张动作/特效 PNG；`robots_mechs/various_bosses/3/` 保存72×72重型机械炮台的9张动作 PNG。当前管线尚未配置72像素帧规格，暂不进入玩法。
- `humans/business_enemies/1`～`3/` 保存3名48×48商务人形敌人；`robots_mechs/business_enemies/4`～`6/` 保存3种商务区机械单位。整包共31张PNG，第6种机械单位另有公文箱/投射物；当前没有运行时引用。
- `environments/desert_cyberpunk/` 保存赛博沙漠城市整套156张PNG：99张32×32图块、日夜各5层背景与照明叠层、44张加油站/咖啡馆/电线/太阳能板/仙人掌等物件，以及Card/Money动画物件；当前没有运行时引用。
- `humans/cyberpunk_police/1 Officer`～`3 Chef/` 保存3名48×48赛博警备人形单位的17张动作表；`robots_mechs/cyberpunk_police/4 Patrol`～`6 Cannon/` 保存3种48×48警备机械单位的15张动作表。均保留原编号和动作文件名，当前没有运行时引用。
- `robots_mechs/police_transport/` 保存5种96×96警用载具共34张PNG：悬浮警车、轿车、吉普、坦克和直升机，包含攻击、受击、死亡及子弹/炸弹/爆炸附属素材；当前没有运行时引用。
- `weapons_items/food_icons/` 保存100张独立食物图标与1张总览图，可用于消耗品、商店、掉落、烹饪和收集系统；当前没有运行时引用。
- `environments/cyberpunk_farm/` 保存30张模块化农场、垂直农场、作物、动画灯光与装饰PNG，可用于后续农场/温室地图；PSD源文件未复制，当前没有运行时引用。

## 许可状态

用户已确认本轮网页指定素材允许公开使用；当前开发阶段不再因本地目录缺少许可文本而阻塞归档或原型接入，正式发布时再统一补充来源页面与署名记录。

带 `license.txt` / `License.txt` 的 CraftPix 免费包保留了许可证副本。来自哈希 ZIP、Prunus 音效、两套额外枪图、流浪者角色、Central City 以及 32×32 武器/护甲/服装图标包的目录没有发现许可证文件，只能用于当前本地非商业原型；发布构建或公开源码前必须确认来源与再分发条款。完整状态见 [`../ASSET_REGISTRY.md`](../ASSET_REGISTRY.md) 和 [`../ATTRIBUTION.md`](../ATTRIBUTION.md)。
