# 素材总登记表

快照日期：2026-07-22。用途是登记当前没有进入实际玩法的素材；素材继续保留，不代表已经接入运行时或允许随构建分发。

## 统计与状态

- `game_resource` 已解压素材：852 张 PNG、30 个 OGG。
- `game_resource` 中 8 个哈希命名候选 ZIP：343 张 PNG；另有 Green Zone 和 Extra Animations 两份已解压素材的 ZIP 备份。
- 两个额外枪械目录：72 张 PNG。
- 当前工程 `assets/library/` 分类库新增 101 张食物 PNG 与 30 张赛博农场 PNG；按人类、机器人/机甲、枪械与道具、环境、音频、特效 UI、环境生物分类。原下载目录未删除。
- 用户已确认本轮网页指定素材允许公开使用；当前原型开发不再以压缩包内缺少许可文本作为接入阻塞，发布阶段再统一整理来源页与署名。

状态定义：

- **活动**：已经由场景、数据或运行时代码实际使用。
- **工程内储备**：已复制到 `assets/`，但当前玩法没有引用。
- **外部储备**：保留在用户下载目录，许可证齐全，按需求再导入。
- **许可待确认**：内容可用，但压缩包或目录中没有发现许可证；不得进入发布构建。

## 工程内储备素材

这些文件已在项目中，当前不要删除，后续接功能时可以直接复用。

| 素材 | 当前活动部分 | 尚未使用部分 | 后续用途 |
| --- | --- | --- | --- |
| 三名主角基础动画 | Idle、Run、Jump、Hurt、Death | 每名角色的 Attack1/2/3、Punch、Climb、DoubleJump、Run_attack，共 21 张动画表 | 徒手攻击、攀爬、二段跳和移动攻击 |
| 三名主角 Dash 动画 | 气动冲刺已使用三名角色的6帧Dash | GIF演示仅作视觉参考 | Shift触发；0.24秒冲刺、期间免伤、渐隐残影、5秒冷却及HUD提示 |
| 主角近战动作包 | 三名角色的 Idle/Run/Attack，7 号绿色刺刀 | 红色刀刃三层；源包中 1–6、8–10 号武器及全部 Run_attack 层 | 真正装备商店武器、冲刺斩和不同攻击范围 |
| 40 枚近战图标 | 商店使用 1、2、4、8、10、12、16、22、23、29、33、38 | 其余 28 枚图标 | 扩充商店、掉落物、武器收藏图鉴 |
| 城市敌人 | 4号继续用于工业区十八轮机械兵；原绿色5、6号已退出波次 | 1–3、5、6号完整动画；3号 Hurt2；6号 Ball1/Ball2 投射物 | 新敌人类型、远程机械兵、精英怪 |
| 赛博港口敌人 | 6号蓝色四足机器人用于工业区近战波次，使用原始Idle、Run、Attack、Hurt、Death | 其余5种港口敌人 | 后续赛博港口地图与混合波次；许可待确认 |
| Robot Sprite Pack 3号赤红单位 | 第10轮起混编的精英“赤红行者”，使用Idle、Walk、Attack1、Hurt、Death，600生命 | Attack2～8 | 后续扩展精英多阶段技能、瞬移和其他光束攻击 |
| Robot Sprite Pack 1号赤红单位 | 第18轮唐人街BOSS“赤红战士”；Idle、Walk、Attack1～4、Special、Hurt、Death均已接入 | 无 | 现有五模式状态机可继续扩展阶段特效和场地机关 |
| 科幻反派 2 | 工业园区第10轮后混编精英“龙骑兵”，使用Idle、Walk、Attack1、Hurt、Death和Projectile；600生命、450赏金 | Attack2/3/4、Special | 后续扩展精英多模式攻击和护盾技能 |
| 工业区图块 | 背景及 04、07、09、18 号图块 | 已复制的 02、05、33 号图块 | 平台外观变化、墙面与危险区装饰 |
| 旧枪械组合层 | 当前实际使用 `primary/` 与 `secondary/` 配置；`gun_10/bullet.png` 仍是弹丸场景默认图 | 旧 `characters/`、旧 `hands/`、`gun_04`、`gun_10` 枪体及主武器通用回退文件 | 兼容旧场景、增加枪型时参考原始锚点 |
| 主武器手臂 | 双手层 6–10 | 已复制的双手包层 1–5 | 其他单手/轻型主武器姿势 |
| 赛博枪械商店图 | AK-47、BlueLaser、HighQualityPlasma、Magnum、SniperRifle、miniUzi | ShortGun、d-eagle、fireplasma、glock-19、lever-rifle、m1911、ray-gun、regularpisto、shoot-gun | 扩充商品、不同武器流派 |
| 32×32 武器与弹药图标 | 红白药剂 `Icon1_05` 用于挑战模式战地商店回血 | 其余 39 枚武器、弹药、箱子和科技物品图标 | 消耗品、弹药补给、掉落物和可交互容器 |
| 中国街人物与机械单位 | 2号光剑武士、3号重炮兵和中国街BOSS包3号浮空歌姬作为支援；歌姬治疗使用Attack3，每次喷射会为判定范围内所有受伤友军各恢复100，水平射击严格使用Attack1_1四帧原图并搭配激光弹包07号青色小弹；4～6号用于唐人街敌人 | 歌姬Attack1_2/1_3、Attack2系列和Attack4仍作为后续技能储备；1号人形敌人及其他动作扩展 | 支援兵种、唐人街波次与精英单位 |
| 唐人街图块 | 夜景背景、平台和危险区图块进入第二张挑战地图 | 日景五层背景、80 张图块、33 个物件和 4 个动画物件 | 地图装饰、交互宝箱与动态街景 |
| 流浪者角色包 | 当前未使用 | 6 名 48×48 人类角色、36 张动作/投掷物 PNG | 唐人街居民、营救目标、中立 NPC 或投掷型敌人；许可待确认 |
| 32×32 服装图标包 | 当前未使用 | 40 枚独立服装 PNG | 服装商店、装备栏、外观收藏或防具系统；许可待确认 |
| Central City 城市背景 | 当前未使用 | 12 张底色/雾层/建筑/道具/图块/示例 PNG | 后续中央城区挑战地图；Aseprite 源文件保留在下载目录；许可待确认 |
| 中国街 BOSS 包 | 当前未使用 | 2 名人类 BOSS 共22张 PNG；1台履带机械 BOSS 共12张 PNG，含四组攻击及附属弹药特效 | 唐人街后续 BOSS 阵容；源目录当前位于系统回收站；许可待确认 |
| Various Bosses 包 | 当前未使用 | 2名72×72人形 BOSS 共20张 PNG；1台72×72机械炮台共9张 PNG | 后续精英/BOSS；需扩展帧尺寸配置；许可待确认 |
| Business Enemies 包 | 当前未使用 | 3名48×48商务人形敌人共15张 PNG；3种48×48机械单位共16张 PNG | 商务区/中央城区敌人阵容；用户确认网页允许公开使用 |
| 赛博沙漠城市图块 | 当前未使用 | 156张PNG：99张32×32图块、11张日夜/照明背景、44张静态物件、2张动画物件 | 后续沙漠城市、公路或荒漠补给站地图；用户确认网页允许公开使用 |
| 赛博警备队角色包 | 4号蓝色Patrol用于工业区远程波次，严格使用四帧激光攻击并搭配激光步枪音效 | 3名48×48人形警备单位、5号无人机和6号炮台 | 城区警备敌人、追捕波次、炮台防线或可雇佣治安支援；用户确认网页允许公开使用 |
| 警用载具包 | 当前未使用 | 5种96×96警用载具共34张PNG，含悬浮车、轿车、吉普、坦克、直升机及投射物 | 后续都市追捕、载具波次、精英单位或机械BOSS；用户确认网页允许公开使用 |
| 战斗机甲包 | 1号“掠夺者”作为工业园区第18轮BOSS；体积为原5倍版本的三分之一、8900生命、单发20伤害的自动连射，并拥有永久霸体（正常受伤但免疫击退/硬直）；启用原始Fly_up/Fly_down浮空动画，飞行速度/下降速度/加速度均低于歌姬，以Boss房安全飞行范围防止进入墙体或地板，并能从原始炮口水平攻击空中目标；使用Idle、Walk、Walk_attack、Attack、Hurt、Death和Special1六帧弹丸，开火完整播放AK 47十五发连射音效 | 2、3号机甲及1号Special2；3份PSD源文件也已保留 | 后续工业区精英、机械队友或多阶段机械BOSS；许可待确认 |
| 66款激光子弹包 | 07号青色小弹用于歌姬水平射击，运行时缩放至约12×12像素 | 其余65张原始激光弹、长束、闪电弹和大型能量弹完整保留 | 后续能量武器、敌人弹种与BOSS技能；许可待确认 |
| 食物图标包 | 当前未使用 | 100张独立像素食物PNG和1张总览图 | 回复型消耗品、商店商品、战利品、烹饪与收集系统；许可待确认 |
| 赛博农场素材包 | 当前未使用 | 30张PNG，包含模块化农场、垂直农场、作物、灯光动画与13种装饰 | 后续赛博农场地图、温室区域、资源生产设施或防守关卡；许可待确认 |

## 已解压且许可证齐全的外部储备

### 地图与环境

| 本地素材包 | 未使用内容 | 推荐用途 |
| --- | --- | --- |
| `craftpix-net-314143-free-industrial-zone-tileset-pixel-art` | 完整 32×32 图块集、静态物件、Card/Chest/Entry/Hammer/Money/Platform/Screen/Transporter 等动画物件、分层背景 | 扩建工业区、可破坏/可交互场景、传送装置和动态屏幕 |
| `craftpix-net-846754-free-green-zone-tileset-pixel-art` | 193 张 PNG，日夜背景、图块、长椅、灌木、围栏、喷泉、草地、树叶、石块和动画物件 | 第三张挑战地图“绿色隔离区” |
| `craftpix-net-610575-free-street-animal-pixel-art-asset-pack` | 8 种狗、猫、老鼠和鸟，共 37 张 PNG | 地图环境生物、中立单位、警戒触发器或收集任务 |

### 角色与交互

| 本地素材包 | 未使用内容 | 推荐用途 |
| --- | --- | --- |
| `craftpix-net-481510-free-townspeople-cyberpunk-pixel-art` | 12 名市民，Idle/Walk/Special，共 30 张 PNG | 商店背景 NPC、地图居民、护送或营救目标 |
| `craftpix-net-796772-free-extra-animations-for-cyberpunk-characters` | 三名主角的 Angry、Dash、Fall、Hang、Happy、Idle2、Pullup、Sitdown、Talk、Use、Walk、Walk_attack，共 36 张角色动画表 | 冲刺、攀爬、交互、对话、剧情和休息动作 |
| `craftpix-net-856554-free-3-cyberpunk-characters-pixel-art` | 当前未启用的 Punch/Climb/DoubleJump/Run_attack 等源文件 | 同工程内主角储备，用作原始备份 |
| `craftpix-net-223841-free-city-enemies-pixel-art-sprite-sheets` | 1–3 号敌人及 6 号投射物源文件 | 工业区追加波次或其他城市地图 |
| `craftpix-net-199956-free-sci-fi-antagonists-pixel-character-pack` | 反派 1、3 的完整动画；反派 2 的其他攻击 | 多名 BOSS、阶段切换和特殊攻击 |

### 武器与特效源文件

| 本地素材包 | 未使用内容 | 推荐用途 |
| --- | --- | --- |
| `craftpix-net-598640-free-characters-with-melee-attack-pixel-art` | 除 7 号刺刀外的 9 套武器 Idle/Run/Attack/Run_attack 图层 | 商店装备真正影响角色贴图与攻击动作 |
| `craftpix-net-730561-free-guns-for-cyberpunk-characters-pixel-art` | 20 张枪体、10 张开火效果、13 张子弹，以及未选用的手臂组合 | 手枪、冲锋枪和能量副武器变体 |
| `craftpix-net-626011-free-guns-pack-2-for-main-characters-pixel-art` | 20 张枪体、10 张开火效果、19 张子弹，以及当前未选枪组 | 步枪、重武器和角色专属主武器 |
| `craftpix-net-362188-free-melee-weapon-pixel-icons-for-cyberpunk` | 商店未选中的 28 枚图标和 PSD | 近战商品扩容与掉落图标 |

## 许可证待确认的素材

### 新 ZIP 包

| ZIP | 内容 | 建议用途 |
| --- | --- | --- |
| `d19162d76ab6e630.zip` | 115 张海滩/水面图块、日夜背景及物件 | 挑战地图“赛博港口” |
| `8a378ce7214c14d1.zip` | 6 种 48×48 港口敌人，33 张 PNG | 赛博港口三波敌人 |
| `990175cd5524c3fe.zip` | 6 种 48×48 中国街敌人 | 中国街挑战地图 |
| `b8a655a1694f93fc.zip` | BattleCar、CyberBike、Airman 三名 96×96 BOSS | 住宅区或载具首领战 |
| `c00419390f1de415.zip` | 3 名 96×96 酒吧街 BOSS及火焰、火箭、炸弹、尖刺 | 酒吧街多阶段首领战 |
| `52ef3f63b4d99658.zip` | 6 名 48×48 商人，含交易、受伤和死亡 | 商店动态商人或地图 NPC |
| `01bb13011d7c5b39.zip` | 40 枚 32×32 赛博护甲图标 | 护甲、护盾和减伤升级系统 |

更详细的地图组合见 [`CANDIDATE_ASSETS.md`](CANDIDATE_ASSETS.md)。

### 用户提供枪械目录

- `90f658bb772ef356/Guns`：15 张完整枪图；6 张已进入商店，另 9 张虽已复制进工程但未建商品。
- `9196c1099edfe8fe/RezokPixelGuns`：AKM、AKS-74u、FAL、G17、M16A1、M1911A1、M4A1、MP5、Model 500、SCAR-H；包含左右朝向、空枪、弹匣和 5 类弹药/弹壳。当前仅 6 种完整右向枪图进入商店，换弹分层、弹匣、弹壳和其余 4 种枪仍未使用。
- 两个目录都没有发现作者或许可证文件，继续作为本地非商业原型储备。

### 用户提供 32×32 武器与弹药图标

- `6cb6c8fd188a3efc/cyberpunk-weapons-and-ammo-pixel-art-32x32-icon-pack`：40 枚独立 PNG 和一张总览图；当前只复制并启用 `Icon1_05.png`，作为战地商店的医疗药剂图标。
- 目录中没有发现作者、说明或许可证文件；仅用于本地非商业原型，发布或公开源码前需确认授权。

### 用户提供食物图标与赛博农场素材

- `f6e4f355f9ae8fa7`：100张独立食物图标和`Food-Sheet.png`总览图，已复制到`assets/library/weapons_items/food_icons/`。
- `2cd76165e63ec129/cyberpunk-farm-pixel-art-asset-pack`：30张模块化农场、垂直农场、作物和装饰PNG，已复制到`assets/library/environments/cyberpunk_farm/`；PSD源文件仍只保留在下载目录。
- 两个目录均未发现许可证文件，当前仅作为本地非商业原型的工程内储备，发布前需确认来源与再分发条款。

### 毁灭战士人物素材

- `297bde355cf84740 (2)/Free Assets Soldier Version Four`：包含348×1474的完整人物动作总图和522×456的复活动画总图。
- 原图已不经裁切地复制至`assets/user_provided/characters/black_soldier_v4/`，游戏内登记名称改为后续可选人物“毁灭战士”。原始目录和文件名继续保留，避免破坏Godot导入引用。原目录没有许可证或作者说明，公开发布前需补充确认授权。
- 总图按约116×67的动作单元组织，但动作分组跨多行；接入人物选择和运行时动画时必须按原始动作表逐段配置，不应直接当作单行等宽动画播放。

### 战斗机甲素材

- `aec63da23eba51a2/battle-mecha-sprites-pixel-art-pack`：3台96×96战斗机甲的29张PNG已逐文件校验后复制至`assets/library/robots_mechs/battle_mecha/`，3份PSD源文件保留在`assets/user_provided/characters/battle_mecha/source_psd/`。
- 三台机甲已作为“掠夺者”“绯刃执行者”“翠盾重装者”编入人物图鉴；掠夺者现为工业园区最终BOSS，另外两台仍是储备角色。
- 原目录中未发现许可证、作者说明或来源链接；当前仅用于本地非商业原型，发布或公开源码前需确认授权与再分发条款。

### 音效包

`Prunus Productions Gun Sound Pack OGG Files` 共 30 个 OGG。目前使用 `AK 47 15 rounds auto.ogg`、`AK 47.ogg`、`Pistol.ogg`、`Big gun.ogg`；其余文件保留：

- 50 cal、AK 47、Chain gun、Tommy gun、Uzi 的三连发与 15 发连射；
- 50 cal、Chain gun、Tommy gun、Uzi 单发；
- 3 个爆炸音效；
- 9 个 `Extras/` 替代版本。

该音效目录没有发现许可证或说明文件，发布前必须确认来源授权。

## 仅作参考的演示文件

下列 GIF 用于核对原作者展示的动作、枪械分层与手臂旋转，不作为运行时资源：

- `Free-3-Cyberpunk-Characters-Pixel-Art.gif`
- `Free-Characters-With-Melee-Attack-Pixel-Art.gif`
- `Free-Guns-for-Cyberpunk-Characters-Pixel-Art.gif`
- `Free-Guns-Pack-2-for-Main-Characters-Pixel-Art.gif`

## 取用规则

1. 开发新功能前先在本表查找素材，确认状态和推荐用途。
2. 从外部储备复制到 `assets/` 时，只复制运行时需要的 PNG/OGG和许可证，不复制 PSD、优惠券或系统隐藏文件。
3. 接入后将条目从“储备”更新为“活动”，并在 `ATTRIBUTION.md` 记录来源、许可、改名与修改方式。
4. 96×96 BOSS/机甲必须配置帧尺寸和脚底基线；不能套用 48×48 敌人的硬编码。
5. 未确认许可的素材不进入公开源码或导出构建。
