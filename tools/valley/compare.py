"""Run tests/valley_views.gd with VALLEY_CAPTURES set for each revision.
Then run python tools/valley/compare.py BEFORE AFTER REPORT.html [--reference DIR].
Optional target frames are named approach.jpg and shelter.jpg.
"""
import argparse
import base64
import json
from pathlib import Path


def embed(path):
    kind = "jpeg" if path.suffix == ".jpg" else "png"
    data = base64.b64encode(path.read_bytes()).decode()
    return f"data:image/{kind};base64,{data}"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    parser.add_argument("report", type=Path)
    parser.add_argument("--reference", type=Path)
    args = parser.parse_args()
    frames = []
    for name in ("approach", "shelter", "trees", "river"):
        images = [embed(folder / f"{name}.png") for folder in (args.before, args.after)]
        if args.reference and (args.reference / f"{name}.jpg").exists():
            images.append(embed(args.reference / f"{name}.jpg"))
        frames.append(images)
    template = Path(__file__).with_name("viewer.html").read_text()
    args.report.write_text(template.replace("/*FRAMES*/[]", json.dumps(frames)))


if __name__ == "__main__":
    main()
