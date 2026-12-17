# 开发与验证

[游戏首页](../README.md) · [资产图鉴](ASSETS.md) · [制作过程](MAKING_OF.md)

## 运行游戏

使用 Godot 4.7.2 标准版。以下命令在仓库根目录执行。若系统只提供 `godot4`，替换命令中的 `godot` 即可。

```sh
godot --headless --editor --path . --import
godot --path .
```

macOS 和 Linux 的 [run.sh](../run.sh) 会先导入资源，再启动游戏。可以用 `CREEKSIDE_GODOT="/path/to/Godot" ./run.sh` 指定可执行文件。Windows 可在项目管理器中导入根目录的 `project.godot` 并按 F5。

- 入口为 [game/main.tscn](../game/main.tscn)，主脚本是 [game/farm.gd](../game/farm.gd)。初始窗口 1280 × 720，使用 Compatibility 渲染器。
- [界面](../game/hud.gd)通过系统字体显示简体中文。若出现方框，请检查系统是否装有苹方、微软雅黑或 Noto Sans CJK SC。
- Godot 首次导入会建立 `.godot/`、`*.import` 并提取部分 GLB 内嵌贴图。Git 会忽略这些生成文件。参考图、文档和 Blender 源文件通过 `.gdignore` 与游戏导入分开。
- 游戏读取 `game/layout.json` 和 `game/tripo_settings.json`。自行导出可执行版本时，请在导出预设的非资源文件过滤器中包含 `*.json`。

## 存档

进度写入 `user://creekside_farm_v1.json`。农场操作后会延迟约 0.45 秒保存，过夜或正常关窗也会尝试写入。文件名保留 v1，当前数据版本为 2。

想试新玩法或录制第一天，用下列命令跳过存档的读取和写入。这个参数要放在第二个 `--` 后面。

```sh
godot --path . -- --no-save
```

## 自动试玩

首次运行前先执行资源导入。脚本缺少 `--no-save` 时会在加载主场景前退出。

```sh
godot --headless --path . --fixed-fps 60 --script res://tools/playtest.gd -- --no-save
```

[playtest.gd](../tools/playtest.gd) 调用游戏自身的寻路、行动与交互逻辑，使用模拟空格输入控制钓鱼绿框。正常完成会打印 `0 failures`，检查失败会返回非零退出码。

| 测试段 | 关键检查 |
| --- | --- |
| 开局 | 36 个田格、3 只鸡、啄食动作、农具挂点和提鱼动画 |
| 收成和种田 | 摘草莓后保留植株，出货得到 12 枚金币，翻土种白菜、浇水两晚后收获 |
| 采集和栗子 | 三斧获得木材、摘苹果、做猫窝、增加亲密度，检查果树和树桩的恢复天数 |
| 钓鱼 | 到岸边抛竿、等鱼咬钩、控制绿框、收鱼入包 |

已在 Apple M3 Pro / macOS 上检查全新导入、启动、画面渲染和上述 16 项检查。自动试玩跳过存档，未覆盖存档迁移、所有鼠标命中位置或其他操作系统。

## 重新制作场景与音效

完整工程已经包含可用资源。编辑单个模型前，可以先打开 [blender/溪畔农场.blend](../blender/溪畔农场.blend)，在大纲视图中查看「农场布局」「可编辑模型库」「Tripo 模型库」。橘猫、猫窝、木牌和树桩由独立脚本导出，游戏运行时再放进场景。

下列命令使用 Blender 5.2.2 LTS 及其自带 Python 和 NumPy。重建会覆盖对应的生成文件，建议先提交本地修改或在新副本中运行。在 macOS 上可将 `blender` 替换为 `/Applications/Blender.app/Contents/MacOS/Blender`。

```sh
blender --background --factory-startup --python-exit-code 1 --python blender/制作农场.py
blender --background --factory-startup --python-exit-code 1 --python blender/制作采集与猫.py
godot --headless --editor --path . --import
```

| 脚本 | 输入和产物 |
| --- | --- |
| [制作农场.py](../blender/制作农场.py) | 读取模型配置、樱花图集和已有 Tripo 模型，生成 45 个农场 GLB、场景布局、溪流光纹和 Blender 场景 |
| [制作采集与猫.py](../blender/制作采集与猫.py) | 生成 4 个互动 GLB 和 3 段 WAV |
| [制作树冠.py](../blender/制作树冠.py) · [制作樱花树.py](../blender/制作樱花树.py) | 苹果低枝、树干、花枝和樱花树冠 |
| [制作草莓.py](../blender/制作草莓.py) · [制作白菜.py](../blender/制作白菜.py) · [植物网格.py](../blender/植物网格.py) | 生长阶段、网格和顶点色 |
| [制作溪畔农舍.py](../blender/制作溪畔农舍.py) · [接入Tripo模型.py](../blender/接入Tripo模型.py) | 构建房屋、处理门廊，将 Tripo 资产挂到场景集合 |
| [制作溪流水景.py](../blender/制作溪流水景.py) · [制作溪流光纹.py](../blender/制作溪流光纹.py) · [制作鲫鱼.py](../blender/制作鲫鱼.py) | 溪床细节、光纹贴图、可摆尾的鲫鱼 |

制作脚本以 `assets/tripo/` 中完成减面和动画处理的 9 个 GLB 为输入。仓库提供这些成品和参考图，未收录高模原件或从高模自动生成骨骼、动作的工具。重建后的网格和音频可能因工具版本和浮点计算有细微差异。

## 替换模型并更新图鉴

1. 对照 [Tripo 导入说明](../assets/tripo/导入说明.txt) 保留文件名、动作和挂点，在 [tripo_settings.json](../game/tripo_settings.json) 中调整 `axis`、`meters`、`yaw`。自带贴图的 GLB 可以直接替换。换农夫后要检查右掌握点、手指和脚底位置。
2. 修改参考图或来源时同步更新 [sources.json](../assets/tripo/sources.json)。新增或删除模型时更新 [catalog.py](../tools/catalog.py) 中的分类。
3. 渲染预览图，再生成图鉴和清单。预览脚本使用 Blender Cycles，统计脚本只依赖 Python 3 标准库。

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/render_models.py
python3 tools/catalog.py
python3 tools/catalog.py --check
```

只渲染某个模型时，在渲染命令末尾加 `-- tripo/farmer` 或 `-- farm/tabby_cat`。最后重新导入 Godot 并运行自动试玩。
