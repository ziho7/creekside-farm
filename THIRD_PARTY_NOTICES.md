# 素材来源与许可范围

[MIT 许可证](LICENSE)适用于 Ziho 在本项目中创作的代码、着色器、制作脚本、文档和合成音效。美术内容在作者有权授权的范围内按 MIT 提供。第三方原有权利和适用条款保持不变。

| 内容 | 制作方式与来源 |
| --- | --- |
| [Godot 工程](project.godot)、[游戏脚本](game/)、[开发工具](tools/)和[建模脚本](blender/) | Ziho 使用 Codex 辅助开发 |
| [概念图、物件参考图](assets/concepts/)和[樱花贴图](blender/樱花枝簇.png) | 为本项目生成的 AI 美术。仓库保留了[物件提示词](assets/concepts/制图提示词.txt)和[樱花提示词](blender/樱花枝簇提示词.txt) |
| [Tripo 模型](assets/tripo/)及其内嵌纹理 | 作者使用本项目的参考图，通过 [Tripo](https://www.tripo3d.ai/) 生成，再做游戏适配。9 个文件的原始名称、参考图和网格统计见[来源记录](assets/tripo/sources.json) |
| [农场模型](assets/farm/)及 [Blender 场景](blender/溪畔农场.blend) | 项目脚本生成。农舍的门廊复用了 Tripo 鸡舍的部分瓦顶和纹理，樱花树冠内嵌生成的枝簇图集。场景中也打包了 Tripo 模型 |
| [溪流贴图](assets/creek/)、[SVG 图标](game/icons/)和[钓竿场景](game/fishing_rod.tscn) | 本项目的程序生成贴图、矢量图标和 Godot 场景 |
| [交互音效](assets/sounds/) | [制作采集与猫.py](blender/制作采集与猫.py) 合成的木头敲击、摘果、猫咪呼噜声 |
| [展示媒体](docs/media/)及公开版演示视频 | 游戏实机截图、录制片段、参考图与 Blender 模型渲染。演示音轨仅使用上述合成音效 |

Tripo 生成的模型与贴图保留适用的[服务条款](https://www.tripo3d.ai/terms)和[生成内容许可说明](https://studio.tripo3d.ai/sitehost-legal/legal-center/)。本项目提供的许可仅涉及作者可以授权的部分。如需独立使用或再次分发这些素材，请一并保留来源、适用许可和已有的 AI 生成标识。

Godot、Blender 和 Tripo 是制作或运行工具。仓库未分发它们的安装文件。游戏通过 [SystemFont](game/hud.gd) 调用玩家设备上已有的中文字体，未随项目打包字体文件。

作者 **码里奥 Ziho** · [GitHub](https://github.com/ziho7)
