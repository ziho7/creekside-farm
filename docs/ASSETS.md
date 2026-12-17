# 溪畔农场 · 资产图鉴

[回到游戏](../README.md) · [下载游戏资产包](https://github.com/ziho7/creekside-farm/releases/download/v0.1.0/creekside-farm-assets.zip) · [下载完整工程](https://github.com/ziho7/creekside-farm/archive/refs/heads/main.zip) · [来源与许可](../THIRD_PARTY_NOTICES.md)

点击预览图或中文名打开对应 GLB。在 GitHub 文件页点 **Download raw file** 即可单独下载。下方预览由 Blender 直接渲染仓库中的模型，每个物件独立取景。游戏中的相对大小、光照和水面效果请看[实机画面](media/overview.png)。

| 想找的资产 | 入口 |
| --- | --- |
| 角色和场景 | [9 个 Tripo 模型](#tripo-模型) · [农舍、桥和田地](#农舍桥和田地) · [备用模型](#备用模型) |
| 自然和互动 | [作物生长阶段](#作物生长阶段) · [果树、樱花和草地](#果树樱花和草地) · [栗子、农具和溪流](#栗子农具和溪流) |
| 其他文件 | [场景与贴图](#场景与贴图) · [图标与音效](#图标与音效) · [制作源文件](#制作源文件) |

**58 个 GLB 文件**包含 9 个 Tripo 版本及 49 个 Blender 脚本导出版本，后者含 9 个备用版本。三角面数按文件中的网格统计，共用几何体、不同生长阶段和备用文件分别列出。场景会多次放置同一模型。

[模型清单 JSON](../assets/manifest.json) 还记录了各文件的大小、SHA-256、内嵌贴图数、骨骼关节数和动作名称。Tripo 条目附带参考图路径、原始文件名、优化前数据和游戏尺寸。所有 GLB 自带所需的贴图或材质。

<!-- models -->

## Tripo 模型

这 9 个游戏版模型由 Tripo 生成后经过处理。农夫和母鸡保留了骨骼与动画。每张卡片下方都能打开对应的原始参考图。

| | | |
| :---: | :---: | :---: |
| <a href="../assets/tripo/farmer.glb"><img src="media/models/tripo-farmer.jpg" width="265" alt="草帽农夫"></a><br>[草帽农夫](../assets/tripo/farmer.glb) · 24,259 面<br>`farmer.glb`<br>[正面](../assets/concepts/01_农夫_正面.png) · [背面](../assets/concepts/01_农夫_背面.png) | <a href="../assets/tripo/hen.glb"><img src="media/models/tripo-hen.jpg" width="265" alt="白母鸡"></a><br>[白母鸡](../assets/tripo/hen.glb) · 8,697 面<br>`hen.glb`<br>[参考图](../assets/concepts/02_白母鸡.png) | <a href="../assets/tripo/coop.glb"><img src="media/models/tripo-coop.jpg" width="265" alt="木制鸡舍"></a><br>[木制鸡舍](../assets/tripo/coop.glb) · 19,474 面<br>`coop.glb`<br>[侧面](../assets/concepts/03_鸡舍_侧面.png) · [正面](../assets/concepts/03_鸡舍_正面.png) |
| <a href="../assets/tripo/tree_trunk.glb"><img src="media/models/tripo-tree_trunk.jpg" width="265" alt="果树树干"></a><br>[果树树干](../assets/tripo/tree_trunk.glb) · 6,582 面<br>`tree_trunk.glb`<br>[参考图](../assets/concepts/04_果树花树共用树干.png) | <a href="../assets/tripo/rock_a.glb"><img src="media/models/tripo-rock_a.jpg" width="265" alt="河岸圆石"></a><br>[河岸圆石](../assets/tripo/rock_a.glb) · 1,590 面<br>`rock_a.glb`<br>[参考图](../assets/concepts/05_河岸圆石.png) | <a href="../assets/tripo/rock_b.glb"><img src="media/models/tripo-rock_b.jpg" width="265" alt="矮河石"></a><br>[矮河石](../assets/tripo/rock_b.glb) · 1,738 面<br>`rock_b.glb`<br>[参考图](../assets/concepts/06_矮河石.png) |
| <a href="../assets/tripo/stepping_stone.glb"><img src="media/models/tripo-stepping_stone.jpg" width="265" alt="扁踏石"></a><br>[扁踏石](../assets/tripo/stepping_stone.glb) · 2,248 面<br>`stepping_stone.glb`<br>[参考图](../assets/concepts/07_扁踏石.png) | <a href="../assets/tripo/hay_bale.glb"><img src="media/models/tripo-hay_bale.jpg" width="265" alt="扎绳干草捆"></a><br>[扎绳干草捆](../assets/tripo/hay_bale.glb) · 17,010 面<br>`hay_bale.glb`<br>[参考图](../assets/concepts/08_扎绳干草捆.png) | <a href="../assets/tripo/shrub.glb"><img src="media/models/tripo-shrub.jpg" width="265" alt="阔叶灌木"></a><br>[阔叶灌木](../assets/tripo/shrub.glb) · 10,736 面<br>`shrub.glb`<br>[参考图](../assets/concepts/09_阔叶灌木.png) |

## 农舍、桥和田地

农舍主体由 Blender 脚本搭建。门廊使用鸡舍模型裁切出的瓦顶，单独调整了尺寸和颜色。

| | | |
| :---: | :---: | :---: |
| <a href="../assets/farm/farmhouse.glb"><img src="media/models/farm-farmhouse.jpg" width="265" alt="红瓦农舍"></a><br>[红瓦农舍](../assets/farm/farmhouse.glb) · 56,161 面<br>`farmhouse.glb` | <a href="../assets/farm/bridge.glb"><img src="media/models/farm-bridge.jpg" width="265" alt="跨溪木桥"></a><br>[跨溪木桥](../assets/farm/bridge.glb) · 3,008 面<br>`bridge.glb` | <a href="../assets/farm/ramp.glb"><img src="media/models/farm-ramp.jpg" width="265" alt="鸡舍坡道"></a><br>[鸡舍坡道](../assets/farm/ramp.glb) · 1,128 面<br>`ramp.glb` |
| <a href="../assets/farm/barrel.glb"><img src="media/models/farm-barrel.jpg" width="265" alt="木桶"></a><br>[木桶](../assets/farm/barrel.glb) · 432 面<br>`barrel.glb` | <a href="../assets/farm/logs.glb"><img src="media/models/farm-logs.jpg" width="265" alt="柴堆"></a><br>[柴堆](../assets/farm/logs.glb) · 360 面<br>`logs.glb` | <a href="../assets/farm/shipping_crate.glb"><img src="media/models/farm-shipping_crate.jpg" width="265" alt="出货木箱"></a><br>[出货木箱](../assets/farm/shipping_crate.glb) · 2,256 面<br>`shipping_crate.glb` |
| <a href="../assets/farm/fence_post.glb"><img src="media/models/farm-fence_post.jpg" width="265" alt="鸡舍围栏柱"></a><br>[鸡舍围栏柱](../assets/farm/fence_post.glb) · 376 面<br>`fence_post.glb` | <a href="../assets/farm/fence_rail.glb"><img src="media/models/farm-fence_rail.jpg" width="265" alt="鸡舍横栏"></a><br>[鸡舍横栏](../assets/farm/fence_rail.glb) · 376 面<br>`fence_rail.glb` | <a href="../assets/farm/terrain.glb"><img src="media/models/farm-terrain.jpg" width="265" alt="地形和河床"></a><br>[地形和河床](../assets/farm/terrain.glb) · 1,044 面<br>`terrain.glb` |
| <a href="../assets/farm/bed_post.glb"><img src="media/models/farm-bed_post.jpg" width="265" alt="菜畦角桩"></a><br>[菜畦角桩](../assets/farm/bed_post.glb) · 188 面<br>`bed_post.glb` | <a href="../assets/farm/bed_rail.glb"><img src="media/models/farm-bed_rail.jpg" width="265" alt="菜畦边框"></a><br>[菜畦边框](../assets/farm/bed_rail.glb) · 376 面<br>`bed_rail.glb` | <a href="../assets/farm/soil_tile.glb"><img src="media/models/farm-soil_tile.jpg" width="265" alt="耕地单元"></a><br>[耕地单元](../assets/farm/soil_tile.glb) · 1,196 面<br>`soil_tile.glb` |

## 作物生长阶段

草莓采收后回到长叶阶段。白菜沿用卷心菜的三个模型，使用独立文件名，方便日后单独替换。

| | | | |
| :---: | :---: | :---: | :---: |
| <a href="../assets/farm/strawberry_0.glb"><img src="media/models/farm-strawberry_0.jpg" width="265" alt="草莓 · 嫩芽"></a><br>[草莓 · 嫩芽](../assets/farm/strawberry_0.glb) · 328 面<br>`strawberry_0.glb` | <a href="../assets/farm/strawberry_1.glb"><img src="media/models/farm-strawberry_1.jpg" width="265" alt="草莓 · 长叶"></a><br>[草莓 · 长叶](../assets/farm/strawberry_1.glb) · 2,384 面<br>`strawberry_1.glb` | <a href="../assets/farm/strawberry_2.glb"><img src="media/models/farm-strawberry_2.jpg" width="265" alt="草莓 · 开花"></a><br>[草莓 · 开花](../assets/farm/strawberry_2.glb) · 8,286 面<br>`strawberry_2.glb` | <a href="../assets/farm/strawberry_3.glb"><img src="media/models/farm-strawberry_3.jpg" width="265" alt="草莓 · 成熟"></a><br>[草莓 · 成熟](../assets/farm/strawberry_3.glb) · 12,641 面<br>`strawberry_3.glb` |

| | | |
| :---: | :---: | :---: |
| <a href="../assets/farm/cabbage_0.glb"><img src="media/models/farm-cabbage_0.jpg" width="265" alt="卷心菜 · 幼苗"></a><br>[卷心菜 · 幼苗](../assets/farm/cabbage_0.glb) · 96 面<br>`cabbage_0.glb` | <a href="../assets/farm/cabbage_1.glb"><img src="media/models/farm-cabbage_1.jpg" width="265" alt="卷心菜 · 展叶"></a><br>[卷心菜 · 展叶](../assets/farm/cabbage_1.glb) · 576 面<br>`cabbage_1.glb` | <a href="../assets/farm/cabbage_2.glb"><img src="media/models/farm-cabbage_2.jpg" width="265" alt="卷心菜 · 成熟"></a><br>[卷心菜 · 成熟](../assets/farm/cabbage_2.glb) · 2,786 面<br>`cabbage_2.glb` |
| <a href="../assets/farm/napa_0.glb"><img src="media/models/farm-napa_0.jpg" width="265" alt="白菜 · 出苗"></a><br>[白菜 · 出苗](../assets/farm/napa_0.glb) · 96 面<br>`napa_0.glb` | <a href="../assets/farm/napa_1.glb"><img src="media/models/farm-napa_1.jpg" width="265" alt="白菜 · 展叶"></a><br>[白菜 · 展叶](../assets/farm/napa_1.glb) · 576 面<br>`napa_1.glb` | <a href="../assets/farm/napa_2.glb"><img src="media/models/farm-napa_2.jpg" width="265" alt="白菜 · 成熟"></a><br>[白菜 · 成熟](../assets/farm/napa_2.glb) · 2,786 面<br>`napa_2.glb` |

## 果树、樱花和草地

树干和树冠分开摆放。苹果是树冠下的独立节点，采摘时可以逐颗隐藏。

| | | |
| :---: | :---: | :---: |
| <a href="../assets/farm/cherry_trunk.glb"><img src="media/models/farm-cherry_trunk.jpg" width="265" alt="樱花树干"></a><br>[樱花树干](../assets/farm/cherry_trunk.glb) · 9,652 面<br>`cherry_trunk.glb` | <a href="../assets/farm/crown_pink.glb"><img src="media/models/farm-crown_pink.jpg" width="265" alt="樱花树冠"></a><br>[樱花树冠](../assets/farm/crown_pink.glb) · 8,510 面<br>`crown_pink.glb` | <a href="../assets/farm/crown_orchard.glb"><img src="media/models/farm-crown_orchard.jpg" width="265" alt="苹果树冠和果实"></a><br>[苹果树冠和果实](../assets/farm/crown_orchard.glb) · 39,144 面<br>`crown_orchard.glb` |
| <a href="../assets/farm/timber_trunk.glb"><img src="media/models/farm-timber_trunk.jpg" width="265" alt="阔叶树干"></a><br>[阔叶树干](../assets/farm/timber_trunk.glb) · 1,096 面<br>`timber_trunk.glb` | <a href="../assets/farm/crown_timber.glb"><img src="media/models/farm-crown_timber.jpg" width="265" alt="阔叶树冠"></a><br>[阔叶树冠](../assets/farm/crown_timber.glb) · 35,944 面<br>`crown_timber.glb` | <a href="../assets/farm/crown_green.glb"><img src="media/models/farm-crown_green.jpg" width="265" alt="绿树冠"></a><br>[绿树冠](../assets/farm/crown_green.glb) · 43,264 面<br>`crown_green.glb` |
| <a href="../assets/farm/grass_tuft.glb"><img src="media/models/farm-grass_tuft.jpg" width="265" alt="草丛"></a><br>[草丛](../assets/farm/grass_tuft.glb) · 264 面<br>`grass_tuft.glb` | <a href="../assets/farm/white_flowers.glb"><img src="media/models/farm-white_flowers.jpg" width="265" alt="白花"></a><br>[白花](../assets/farm/white_flowers.glb) · 1,332 面<br>`white_flowers.glb` | <a href="../assets/farm/gold_flowers.glb"><img src="media/models/farm-gold_flowers.jpg" width="265" alt="黄花"></a><br>[黄花](../assets/farm/gold_flowers.glb) · 1,020 面<br>`gold_flowers.glb` |

## 栗子、农具和溪流

栗子的头、尾巴和腿由脚本分别驱动。钓竿和浮漂是 Godot 场景，见下方的场景与贴图。

| | | |
| :---: | :---: | :---: |
| <a href="../assets/farm/tabby_cat.glb"><img src="media/models/farm-tabby_cat.jpg" width="265" alt="橘猫栗子"></a><br>[橘猫栗子](../assets/farm/tabby_cat.glb) · 16,952 面<br>`tabby_cat.glb` | <a href="../assets/farm/cat_sign.glb"><img src="media/models/farm-cat_sign.jpg" width="265" alt="爪印木牌"></a><br>[爪印木牌](../assets/farm/cat_sign.glb) · 1,408 面<br>`cat_sign.glb` | <a href="../assets/farm/cat_bed.glb"><img src="media/models/farm-cat_bed.jpg" width="265" alt="软垫猫窝"></a><br>[软垫猫窝](../assets/farm/cat_bed.glb) · 2,024 面<br>`cat_bed.glb` |
| <a href="../assets/farm/hoe.glb"><img src="media/models/farm-hoe.jpg" width="265" alt="锄头"></a><br>[锄头](../assets/farm/hoe.glb) · 412 面<br>`hoe.glb` | <a href="../assets/farm/watering_can.glb"><img src="media/models/farm-watering_can.jpg" width="265" alt="浇水壶"></a><br>[浇水壶](../assets/farm/watering_can.glb) · 460 面<br>`watering_can.glb` | <a href="../assets/farm/axe.glb"><img src="media/models/farm-axe.jpg" width="265" alt="手斧"></a><br>[手斧](../assets/farm/axe.glb) · 808 面<br>`axe.glb` |
| <a href="../assets/farm/tree_stump.glb"><img src="media/models/farm-tree_stump.jpg" width="265" alt="树桩"></a><br>[树桩](../assets/farm/tree_stump.glb) · 456 面<br>`tree_stump.glb` | <a href="../assets/farm/crucian_carp.glb"><img src="media/models/farm-crucian_carp.jpg" width="265" alt="鲫鱼"></a><br>[鲫鱼](../assets/farm/crucian_carp.glb) · 6,740 面<br>`crucian_carp.glb` | <a href="../assets/farm/stream_detail.glb"><img src="media/models/farm-stream_detail.jpg" width="265" alt="溪床碎石和水草"></a><br>[溪床碎石和水草](../assets/farm/stream_detail.glb) · 30,560 面<br>`stream_detail.glb` |

## 备用模型

当 assets/tripo 中相应的模型不可用时，游戏会尝试载入这组 Blender 模型。同名的两个文件放在不同目录，请保留目录结构。

| | | |
| :---: | :---: | :---: |
| <a href="../assets/farm/farmer.glb"><img src="media/models/farm-farmer.jpg" width="265" alt="草帽农夫 · 备用"></a><br>[草帽农夫 · 备用](../assets/farm/farmer.glb) · 6,896 面<br>`farmer.glb` | <a href="../assets/farm/hen.glb"><img src="media/models/farm-hen.jpg" width="265" alt="白母鸡 · 备用"></a><br>[白母鸡 · 备用](../assets/farm/hen.glb) · 2,992 面<br>`hen.glb` | <a href="../assets/farm/coop.glb"><img src="media/models/farm-coop.jpg" width="265" alt="木制鸡舍 · 备用"></a><br>[木制鸡舍 · 备用](../assets/farm/coop.glb) · 12,838 面<br>`coop.glb` |
| <a href="../assets/farm/tree_trunk.glb"><img src="media/models/farm-tree_trunk.jpg" width="265" alt="果树树干 · 备用"></a><br>[果树树干 · 备用](../assets/farm/tree_trunk.glb) · 472 面<br>`tree_trunk.glb` | <a href="../assets/farm/rock_a.glb"><img src="media/models/farm-rock_a.jpg" width="265" alt="河岸圆石 · 备用"></a><br>[河岸圆石 · 备用](../assets/farm/rock_a.glb) · 132 面<br>`rock_a.glb` | <a href="../assets/farm/rock_b.glb"><img src="media/models/farm-rock_b.jpg" width="265" alt="矮河石 · 备用"></a><br>[矮河石 · 备用](../assets/farm/rock_b.glb) · 132 面<br>`rock_b.glb` |
| <a href="../assets/farm/stepping_stone.glb"><img src="media/models/farm-stepping_stone.jpg" width="265" alt="扁踏石 · 备用"></a><br>[扁踏石 · 备用](../assets/farm/stepping_stone.glb) · 132 面<br>`stepping_stone.glb` | <a href="../assets/farm/hay_bale.glb"><img src="media/models/farm-hay_bale.jpg" width="265" alt="扎绳干草捆 · 备用"></a><br>[扎绳干草捆 · 备用](../assets/farm/hay_bale.glb) · 984 面<br>`hay_bale.glb` | <a href="../assets/farm/shrub.glb"><img src="media/models/farm-shrub.jpg" width="265" alt="阔叶灌木 · 备用"></a><br>[阔叶灌木 · 备用](../assets/farm/shrub.glb) · 2,256 面<br>`shrub.glb` |

<!-- end models -->

## 动作与挂点

| 模型 | 动作 / 节点 | 游戏里的用途 |
| --- | --- | --- |
| [农夫](../assets/tripo/farmer.glb) | 17 个蒙皮关节，`Idle`、`Walk`、`WalkCarry`、`Water`、`Harvest`、`Cast`、`FishHold`、`LandFish` | 空手或提工具行走，浇水、采收、抛竿和提鱼 |
| [母鸡](../assets/tripo/hen.glb) | 8 个蒙皮关节，`Idle`、`Walk`、`Peck` | 围栏内的 3 只鸡各自走动、停步和啄食 |
| 农夫右掌 | `ToolGrip` | 固定锄头、斧头、浇水壶和钓竿 |
| [鸡舍](../assets/tripo/coop.glb) | `RampAnchor` | 门槛和独立坡道对齐 |
| [橘猫](../assets/farm/tabby_cat.glb) | `CatHead`、`CatTail` 等网格节点 | [脚本](../game/farm_cat.gd)控制走路、眨眼、蹭手和休息 |

## 场景与贴图

| 文件 | 用途 |
| --- | --- |
| [钓竿](../game/fishing_rod.tscn) · [浮漂、鱼线和水花](../game/fishing.tscn) | 在 Godot 中组合的场景。鱼线随竿尖和浮漂的位置实时更新 |
| [水面光纹](../assets/creek/sun_on_water.png) · [石岸水线](../assets/creek/stone_waterlines.png) | [溪流](../game/river.gdshader)和[河床](../game/creek_bed.gdshader)着色器使用的贴图，见[光纹脚本](../blender/制作溪流光纹.py) |
| [樱花图集](../blender/樱花枝簇.png) · [制图提示词](../blender/樱花枝簇提示词.txt) | 2 × 2 透明枝簇图集，已打包进樱花树冠 GLB |
| [草地](../game/meadow.gdshader) · [木纹与涂色](../game/painted.gdshader) · [果树与作物](../game/orchard.gdshader) · [樱花](../game/sakura.gdshader) | 在 Godot 中按材质名绑定，入口为 [art.gd](../game/art.gd) |
| [场景布局](../game/layout.json) · [尺寸和朝向](../game/tripo_settings.json) | 857 条摆放记录、两块田地的网格和 9 个 Tripo 模型的参数 |

## 图标与音效

| [锄头](../game/icons/hoe.svg) | [浇水壶](../game/icons/can.svg) | [种子](../game/icons/seeds.svg) | [斧头](../game/icons/axe.svg) | [钓竿](../game/icons/rod.svg) |
| :---: | :---: | :---: | :---: | :---: |
| ![锄头](../game/icons/hoe.svg) | ![浇水壶](../game/icons/can.svg) | ![种子](../game/icons/seeds.svg) | ![斧头](../game/icons/axe.svg) | ![钓竿](../game/icons/rod.svg) |
| [草莓](../game/icons/berry.svg) | [卷心菜](../game/icons/cabbage.svg) | [白菜](../game/icons/napa.svg) | [苹果](../game/icons/apple.svg) | [鲫鱼](../game/icons/fish.svg) |
| ![草莓](../game/icons/berry.svg) | ![卷心菜](../game/icons/cabbage.svg) | ![白菜](../game/icons/napa.svg) | ![苹果](../game/icons/apple.svg) | ![鲫鱼](../game/icons/fish.svg) |
| [木材](../game/icons/wood.svg) | [金币](../game/icons/coin.svg) | [太阳](../game/icons/sun.svg) | [月亮](../game/icons/moon.svg) | [爱心](../game/icons/pet_heart.svg) |
| ![木材](../game/icons/wood.svg) | ![金币](../game/icons/coin.svg) | ![太阳](../game/icons/sun.svg) | ![月亮](../game/icons/moon.svg) | ![爱心](../game/icons/pet_heart.svg) |

三段单声道 WAV 均由[制作采集与猫.py](../blender/制作采集与猫.py)合成，采样率为 22,050 Hz。

- [木头敲击声](../assets/sounds/wood_knock.wav) · 挥斧砍树和搭猫窝
- [摘苹果声](../assets/sounds/apple_pluck.wav) · 果梗折断和树叶摩擦
- [栗子的呼噜声](../assets/sounds/cat_purr.wav) · 抚摸橘猫

## 制作源文件

- [4K 农场概念图](../assets/concepts/溪畔农场-3D概念图-4K.png) · [11 张物件参考图](../assets/concepts/) · [制图提示词](../assets/concepts/制图提示词.txt) · [命名表](../assets/concepts/模型命名.txt)
- [Blender 农场场景](../blender/溪畔农场.blend) · [12 个 Python 脚本](../blender/) · [重建方法](DEVELOPMENT.md)
- [从参考图到游戏的过程](MAKING_OF.md) · [Tripo 高模统计](../assets/tripo/sources.json) · [生成图鉴](../tools/catalog.py)

完整工程提供游戏实际使用的模型。约 493 MiB 的 Tripo 原始高模未随仓库分发。单独下载资产包时，参考图、Blender 场景和制作脚本可从完整工程获取。
