# 溪畔农场 · Creekside Farm

**用 Codex、Tripo、Blender 和 Godot 做的单人 3D 种田小游戏。**

清晨，左边菜地里的草莓已经红了。摘几颗去农舍前卖掉，给白菜浇水，再到木桥上钓条鲫鱼。要是攒够了三份木材，记得给橘猫栗子搭个窝。

[![Godot](https://img.shields.io/badge/Godot-4.7.2-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Blender](https://img.shields.io/badge/Blender-5.2-E87D0D?logo=blender&logoColor=white)](https://www.blender.org/)
[![模型图鉴](https://img.shields.io/badge/GLB-58%20models-468463)](docs/ASSETS.md)
[![代码许可](https://img.shields.io/badge/Code-MIT-green.svg)](LICENSE)

[**下载完整工程**](https://github.com/ziho7/creekside-farm/archive/refs/heads/main.zip) · [**浏览资产图鉴**](docs/ASSETS.md) · [**单独下载资产包**](https://github.com/ziho7/creekside-farm/releases/download/v0.1.0/creekside-farm-assets.zip) · [**观看 35 秒演示**](https://github.com/ziho7/creekside-farm/releases/download/v0.1.0/creekside-farm-demo.mp4) · [制作过程](docs/MAKING_OF.md)

![溪畔农场实机画面，木屋、菜地、鸡舍和溪流之间，农夫正在摸橘猫栗子](docs/media/overview.png)

## 快速开始

1. 安装 [Godot 标准版](https://godotengine.org/download/)，已用 **4.7.2** 验证。
2. 下载并解压上方的**完整工程**。在 Godot 项目管理器点「导入」，选择根目录的 [project.godot](project.godot)。
3. 等资源导入完成，按 **F5**。按 **5** 选采收，点击左边田里一颗红草莓，再点击农舍台阶旁的木箱，就能赚到第一笔 **12 枚金币**。

模型、贴图、图标和音效都在工程里。游玩只需要 Godot 和系统中文字体，可以离线运行。制作模型时才会用到 Blender 或 Tripo。

```sh
git clone https://github.com/ziho7/creekside-farm.git
cd creekside-farm
./run.sh
```

macOS 可以双击 [启动农场.command](启动农场.command)。Linux 可以使用 `./run.sh`。Windows 推荐从 Godot 项目管理器导入。想从第一天开始临时试玩，可以用 `./run.sh -- --no-save`，已有存档会保持原样。

## 游戏资产

仓库提供 **58 个 GLB 文件**、**11 段骨骼动画**、**15 个 SVG 图标**和 **3 段合成音效**。下方是用游戏版 GLB 直接渲染的 9 个 Tripo 模型。点击图片打开模型文件，点击「参考图」查看建模用的原画。

| 草帽农夫 | 白母鸡 | 木制鸡舍 |
| :---: | :---: | :---: |
| [![草帽农夫](docs/media/models/tripo-farmer.jpg)](assets/tripo/farmer.glb) | [![白母鸡](docs/media/models/tripo-hen.jpg)](assets/tripo/hen.glb) | [![木制鸡舍](docs/media/models/tripo-coop.jpg)](assets/tripo/coop.glb) |
| [8 段动作](assets/tripo/farmer.glb) · [正面](assets/concepts/01_农夫_正面.png) / [背面](assets/concepts/01_农夫_背面.png) | [3 段动作](assets/tripo/hen.glb) · [参考图](assets/concepts/02_白母鸡.png) | [鸡舍模型](assets/tripo/coop.glb) · [正面](assets/concepts/03_鸡舍_正面.png) / [侧面](assets/concepts/03_鸡舍_侧面.png) |
| **树干** | **干草捆** | **阔叶灌木** |
| [![树干](docs/media/models/tripo-tree_trunk.jpg)](assets/tripo/tree_trunk.glb) | [![干草捆](docs/media/models/tripo-hay_bale.jpg)](assets/tripo/hay_bale.glb) | [![阔叶灌木](docs/media/models/tripo-shrub.jpg)](assets/tripo/shrub.glb) |
| [树干模型](assets/tripo/tree_trunk.glb) · [参考图](assets/concepts/04_果树花树共用树干.png) | [干草捆模型](assets/tripo/hay_bale.glb) · [参考图](assets/concepts/08_扎绳干草捆.png) | [灌木模型](assets/tripo/shrub.glb) · [参考图](assets/concepts/09_阔叶灌木.png) |
| **河岸圆石** | **矮河石** | **扁踏石** |
| [![河岸圆石](docs/media/models/tripo-rock_a.jpg)](assets/tripo/rock_a.glb) | [![矮河石](docs/media/models/tripo-rock_b.jpg)](assets/tripo/rock_b.glb) | [![扁踏石](docs/media/models/tripo-stepping_stone.jpg)](assets/tripo/stepping_stone.glb) |
| [圆石模型](assets/tripo/rock_a.glb) · [参考图](assets/concepts/05_河岸圆石.png) | [矮河石模型](assets/tripo/rock_b.glb) · [参考图](assets/concepts/06_矮河石.png) | [踏石模型](assets/tripo/stepping_stone.glb) · [参考图](assets/concepts/07_扁踏石.png) |

另外 **49 个 GLB** 由 Blender 脚本导出，包含 9 个备用模型。完整图鉴按用途列出每个文件、预览、三角面数和下载入口。

| 类别 | 数量 | 代表资产 |
| --- | ---: | --- |
| [农舍、桥和田地](docs/ASSETS.md#农舍桥和田地) | 12 | 红瓦农舍、木桥、坡道、出货箱、围栏、耕地 |
| [作物生长阶段](docs/ASSETS.md#作物生长阶段) | 10 | 草莓 4 阶段，卷心菜和白菜各 3 阶段 |
| [果树、樱花和草地](docs/ASSETS.md#果树樱花和草地) | 9 | 挂着苹果的树冠、樱花枝、草丛、白花和黄花 |
| [栗子、农具和溪流](docs/ASSETS.md#栗子农具和溪流) | 9 | 橘猫、猫窝、爪印木牌、手斧、浇水壶、鲫鱼 |
| [备用模型](docs/ASSETS.md#备用模型) | 9 | 农夫、鸡、鸡舍等 Tripo 模型的替代版本 |

[**全部模型图鉴**](docs/ASSETS.md) · [模型数据 JSON](assets/manifest.json) · [图标与音效](docs/ASSETS.md#图标与音效) · [可编辑 Blender 场景](blender/溪畔农场.blend) · [4K 概念图](assets/concepts/溪畔农场-3D概念图-4K.png) · [制图提示词](assets/concepts/制图提示词.txt)

## 实机演示

[![播种、钓鱼、摘苹果和摸猫的实机动图，点击下载完整视频](docs/media/gameplay.gif)](https://github.com/ziho7/creekside-farm/releases/download/v0.1.0/creekside-farm-demo.mp4)

[▶ 完整演示 · 35 秒 / 1080p / MP4](https://github.com/ziho7/creekside-farm/releases/download/v0.1.0/creekside-farm-demo.mp4) · 画面来自实机录像，近景与手写标注用于演示。音轨使用项目里的砍木、摘果和猫咪呼噜声。

| 给菜地浇水 | 木桥垂钓 |
| --- | --- |
| ![给白菜浇水](docs/media/water.jpg) | ![农夫在木桥上等鱼咬钩](docs/media/fishing.jpg) |
| **摘下低枝上的苹果** | **摸摸栗子** |
| ![苹果树下采摘](docs/media/apple.jpg) | ![橘猫在新窝里打呼噜](docs/media/chestnut.jpg) |

## 可以玩到什么

- **种田和收成**　两块田一共 36 格。翻土、播种、浇水，休息一晚，浇过水的作物就会长一阶段。草莓采完还能再结果。
- **溪边钓鱼**　点溪面自动走到岸边。看到浮漂下沉、出现感叹号时提竿，按住左键让绿框上升，松开让它下降。把鱼留在框里，进度涨满就能带回家。
- **果树和木材**　每天能摘 5 个苹果。对着田边的阔叶树挥 3 次斧头能拿到 3 份木材，两天后树会重新长好。
- **和栗子做朋友**　每天第一次抚摸会增加 1 点亲密度，最多 5 点。攒够 3 份木材，点击农舍旁的爪印木牌给它做窝。
- **出货和存档**　点击木箱卖掉当天的收成。鲫鱼每条 15 枚金币，草莓 12 枚，蔬菜和苹果各 8 枚。做窝前木材会自动留给栗子，做窝后每份能卖 4 枚。游戏会在本机保存进度。

| 按键 | 操作 |
| --- | --- |
| WASD / 方向键 / 左键点地面 | 移动或自动寻路 |
| 左键点目标 / E | 前往目标互动 / 就近互动 |
| 1 / 2 / 3 | 锄头 / 浇水壶 / 种子 |
| 4 / 5 / 6 | 斧头 / 采收 / 钓竿 |
| Q | 切换卷心菜、草莓、白菜种子 |
| N / 点击农舍门 | 休息到第二天 |
| 钓鱼时按左键或空格 | 提竿、控制绿框 |
| 右键 | 取消行走或收竿 |

当前版本是一张可反复游玩的本地农场地图，界面为简体中文，面向桌面键鼠操作。

## 从概念图到可玩的农场

先用一张概念图定下农场的布局和色调，再把画面拆成单件资产。农夫、鸡舍和灌木交给 Tripo，菜地、围栏和作物交给 Blender 脚本。最后在 Godot 里把它们接到玩家的动作上。

```mermaid
flowchart LR
    A[Codex + 图像生成<br/>农场概念图] --> B[11 张参考图]
    B --> C[Tripo<br/>9 个带贴图的模型]
    C --> D[减面、贴图处理和动画]
    A --> E[Blender + Python<br/>农舍、作物、动物和布局]
    D --> F[Godot + GDScript<br/>玩法、交互和存档]
    E --> F
    F --> G[实机试玩和自动验证]
```

农夫的水壶跟着手掌走，苹果能从树上单独摘下来，栗子被摸时会抬头蹭手。想了解这些细节，可以从[制作过程](docs/MAKING_OF.md)和[开发与验证](docs/DEVELOPMENT.md)开始。

| 目录 | 内容 |
| --- | --- |
| [game/](game/) | 主场景、GDScript、着色器、图标、农场布局和尺寸配置 |
| [assets/tripo/](assets/tripo/) · [assets/farm/](assets/farm/) | 游戏版 GLB，内含材质和所需贴图 |
| [assets/concepts/](assets/concepts/) · [assets/creek/](assets/creek/) · [assets/sounds/](assets/sounds/) | 设定图、溪流光纹和音效 |
| [blender/](blender/) | 可编辑农场、樱花图集和建模脚本 |
| [tools/](tools/) | 自动试玩、模型预览渲染和图鉴生成 |
| [docs/](docs/) | 资产图鉴、制作过程、开发说明和实机展示 |

## 许可与致谢

代码、着色器、制作脚本、文档与原创合成音效使用 [MIT 许可证](LICENSE)。生成美术在作者有权许可的范围内按 MIT 提供，具体来源和适用范围见[素材说明](THIRD_PARTY_NOTICES.md)。

感谢 [Godot](https://godotengine.org/)、[Blender](https://www.blender.org/) 和 [Tripo](https://www.tripo3d.ai/)。

**码里奥 Ziho** · [GitHub](https://github.com/ziho7) · [另一个开源游戏《云屿纪行》](https://github.com/ziho7/skyward-isles)
