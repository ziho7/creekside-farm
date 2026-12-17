"""Build the GLB gallery and manifest from local files. No pip dependencies."""
from hashlib import sha256
import json
from pathlib import Path
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
TRIPO = {
    "farmer": "草帽农夫", "hen": "白母鸡", "coop": "木制鸡舍",
    "tree_trunk": "果树树干", "rock_a": "河岸圆石", "rock_b": "矮河石",
    "stepping_stone": "扁踏石", "hay_bale": "扎绳干草捆", "shrub": "阔叶灌木",
}
GROUPS = {
    "Tripo 模型": TRIPO,
    "农舍、桥和田地": {
        "farmhouse": "红瓦农舍", "bridge": "跨溪木桥", "ramp": "鸡舍坡道",
        "barrel": "木桶", "logs": "柴堆", "shipping_crate": "出货木箱",
        "fence_post": "鸡舍围栏柱", "fence_rail": "鸡舍横栏", "terrain": "地形和河床",
        "bed_post": "菜畦角桩", "bed_rail": "菜畦边框", "soil_tile": "耕地单元",
    },
    "作物生长阶段": {
        "strawberry_0": "草莓 · 嫩芽", "strawberry_1": "草莓 · 长叶",
        "strawberry_2": "草莓 · 开花", "strawberry_3": "草莓 · 成熟",
        "cabbage_0": "卷心菜 · 幼苗", "cabbage_1": "卷心菜 · 展叶", "cabbage_2": "卷心菜 · 成熟",
        "napa_0": "白菜 · 出苗", "napa_1": "白菜 · 展叶", "napa_2": "白菜 · 成熟",
    },
    "果树、樱花和草地": {
        "cherry_trunk": "樱花树干", "crown_pink": "樱花树冠", "crown_orchard": "苹果树冠和果实",
        "timber_trunk": "阔叶树干", "crown_timber": "阔叶树冠", "crown_green": "绿树冠",
        "grass_tuft": "草丛", "white_flowers": "白花", "gold_flowers": "黄花",
    },
    "栗子、农具和溪流": {
        "tabby_cat": "橘猫栗子", "cat_sign": "爪印木牌", "cat_bed": "软垫猫窝",
        "hoe": "锄头", "watering_can": "浇水壶", "axe": "手斧",
        "tree_stump": "树桩", "crucian_carp": "鲫鱼", "stream_detail": "溪床碎石和水草",
    },
    "备用模型": {key: name + " · 备用" for key, name in TRIPO.items()},
}
NOTES = {
    "Tripo 模型": "这 9 个游戏版模型由 Tripo 生成后经过处理。农夫和母鸡保留了骨骼与动画。每张卡片下方都能打开对应的原始参考图。",
    "农舍、桥和田地": "农舍主体由 Blender 脚本搭建。门廊使用鸡舍模型裁切出的瓦顶，单独调整了尺寸和颜色。",
    "作物生长阶段": "草莓采收后回到长叶阶段。白菜沿用卷心菜的三个模型，使用独立文件名，方便日后单独替换。",
    "果树、樱花和草地": "树干和树冠分开摆放。苹果是树冠下的独立节点，采摘时可以逐颗隐藏。",
    "栗子、农具和溪流": "栗子的头、尾巴和腿由脚本分别驱动。钓竿和浮漂是 Godot 场景，见下方的场景与贴图。",
    "备用模型": "当 assets/tripo 中相应的模型不可用时，游戏会尝试载入这组 Blender 模型。同名的两个文件放在不同目录，请保留目录结构。",
}


def read_json(name):
    return json.loads((ROOT / name).read_text(encoding="utf-8"))


def inspect(path):
    data = (ROOT / path).read_bytes()
    magic, version, length, size, kind = struct.unpack_from("<4sIII4s", data)
    if (magic, version, length, kind) != (b"glTF", 2, len(data), b"JSON"):
        raise ValueError(path)
    doc = json.loads(data[20:20 + size])
    if any("uri" in value for key in ("images", "buffers") for value in doc.get(key, [])):
        raise ValueError(f"Expected embedded data in {path}")
    triangles = 0
    for mesh in doc["meshes"]:
        for prim in mesh["primitives"]:
            if prim.get("mode", 4) != 4:
                raise ValueError(f"Expected triangles in {path}")
            accessor = prim["indices"] if "indices" in prim else prim["attributes"]["POSITION"]
            triangles += doc["accessors"][accessor]["count"] // 3
    return dict(path=path, bytes=len(data), sha256=sha256(data).hexdigest(), triangles=triangles,
                textures=len(doc.get("images", [])),
                joints=sum(len(skin["joints"]) for skin in doc.get("skins", [])),
                animations=[item.get("name", "") for item in doc.get("animations", [])])


def card(model):
    path, title = model["path"], model["title"]
    preview = model["preview"]
    image = f'<a href="../{path}"><img src="{preview[5:]}" width="265" alt="{title}"></a>'
    info = f'[{title}](../{path}) · {model["triangles"]:,} 面'
    refs = []
    for ref in model.get("references", []):
        view = Path(ref).stem.split("_")[-1] if len(model["references"]) > 1 else "参考图"
        refs.append(f'[{view}](../{ref})')
    lines = [image, info, f'`{Path(path).name}`']
    if refs:
        lines.append(" · ".join(refs))
    return "<br>".join(lines)


def build():
    sources = read_json("assets/tripo/sources.json")
    settings = read_json("game/tripo_settings.json")
    if TRIPO.keys() != sources.keys() or TRIPO.keys() != settings.keys():
        raise ValueError("Tripo inputs and model slots disagree")
    records, gallery = [], []
    for heading, entries in GROUPS.items():
        gallery.extend([f"## {heading}", "", NOTES[heading], ""])
        group = "tripo" if entries is TRIPO else "farm"
        cells = []
        for stem, title in entries.items():
            info = inspect(f"assets/{group}/{stem}.glb")
            info.update(title=title, category=heading, preview=f"docs/media/models/{group}-{stem}.jpg")
            if group == "tripo":
                info.update(sources[stem], fit=settings[stem])
            for filename in [info["preview"], *info.get("references", [])]:
                if not (ROOT / filename).is_file():
                    raise FileNotFoundError(filename)
            records.append(info)
            cells.append(card(info))
        first = 4 if heading == "作物生长阶段" else 0
        for batch in ([cells[:first], cells[first:]] if first else [cells]):
            width = 4 if len(batch) == 4 else 3
            gallery.extend(["|" + " |" * width, "|" + " :---: |" * width])
            for i in range(0, len(batch), width):
                gallery.append("| " + " | ".join(batch[i:i + width]) + " |")
            gallery.append("")
    files = {p.relative_to(ROOT).as_posix() for p in (ROOT / "assets").glob("*/*.glb")}
    if files != {entry["path"] for entry in records} or len(files) != len(records):
        raise ValueError("GLB files and catalog disagree")
    return records, "\n".join(gallery)


def update(path, text):
    if "--check" in sys.argv:
        if path.read_text(encoding="utf-8") != text:
            raise SystemExit(f"Out of date: {path}")
    else:
        path.write_text(text, encoding="utf-8")


if __name__ == "__main__":
    models, cards = build()
    page = ROOT / "docs/ASSETS.md"
    before, rest = page.read_text(encoding="utf-8").split("<!-- models -->")
    _, after = rest.split("<!-- end models -->")
    update(page, before + "<!-- models -->\n\n" + cards + "\n<!-- end models -->" + after)
    update(ROOT / "assets/manifest.json", json.dumps(models, ensure_ascii=False, indent=2) + "\n")
    print(f"{len(models)} GLBs, {sum(m['triangles'] for m in models):,} triangles across files")
