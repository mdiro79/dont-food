"""Private, frame-aligned section sheets and a per-view regression table."""

from regions import *
from pathlib import Path
import zipfile

base, final, dest = sys.argv[1:]
dest = Path(dest)
dest.mkdir(exist_ok=True)
font = lambda n: ImageFont.truetype("DejaVuSans-Bold.ttf", n)
baseline, latest = [
    np.load(f + ".npy", mmap_mode="r")[:, ::2, ::2] for f in (base, final)
]
with open(dest / "scores.csv", "w") as stream:
    writer = csv.writer(stream)
    writer.writerow(
        [
            "view",
            "area",
            "before_overlap",
            "after_overlap",
            "before_color_error",
            "after_color_error",
        ]
    )
    stats = []
    for k, off in enumerate([23, 22]):
        a, m = prepare(ref, k)
        b, n = prepare(baseline, k, off)
        c, o = prepare(latest, k, off)
        before = list(measure(a, m, b, n, k))
        after = list(measure(a, m, c, o, k))
        stats.append((before, after))
        for j, (name, y, t, l, h, left, right) in enumerate(regions):
            title = ["FRONT", "PROFILE"][k]
            old, new = before[j], after[j]
            writer.writerow([title, name, old[1], new[1], old[2], new[2]])
            board = Image.new("RGB", (1400, 1090), "#101824")
            d = ImageDraw.Draw(board)
            d.text(
                (32, 22),
                "CREPSLEY    /    %02d    %s     •     %s"
                % (j + 1, name.upper(), title),
                font=font(29),
                fill="#f2d2a4",
            )
            d.text(
                (32, 72),
                f"Window overlap    {old[1]}%  →  {new[1]}%          RGB error    {old[2]}  →  {new[2]}          96 frames",
                fill="white",
                font=font(22),
            )
            for col, label in enumerate(["REFERENCE", "BEFORE", "AFTER", "OVERLAP"]):
                d.text((110 + col * 320, 130), label, font=font(19), fill="#92c6cf")
            for row, i in enumerate([off, off + 9, off + 18, off + 27]):
                diff = np.zeros((360, 320, 3), dtype="uint8") + [20, 31, 46]
                diff[m[i]] = [255, 155, 94]
                diff[o[i]] = [74, 201, 240]
                diff[m[i] & o[i]] = [221, 229, 234]
                d.text((22, 246 + row * 216), "%02d" % i, font=font(23), fill="#f2d2a4")
                for col, src in enumerate([a[i], b[i], c[i], diff]):
                    x0, x1 = (-h, h) if k == 0 else (left, right)
                    crop = Image.fromarray(src.astype("uint8")).crop(
                        (160 + x0 - 8, max(y - 12, 0), 160 + x1 + 8, min(t + 12, 360))
                    )
                    ratio = min(310 / crop.width, 204 / crop.height)
                    crop = crop.resize(
                        (int(crop.width * ratio), int(crop.height * ratio)),
                        Image.Resampling.LANCZOS,
                    )
                    board.paste(
                        crop,
                        (
                            100 + col * 320 + (310 - crop.width) // 2,
                            164 + row * 216 + (204 - crop.height) // 2,
                        ),
                    )
            d.text(
                (32, 1040),
                "Orange   reference only       •       Cyan   model only       •       White   shared silhouette       •       Rows   source frame",
                font=font(18),
                fill="#cad3df",
            )
            board.save(
                dest / ("%02d_%s_%s.jpg" % (j + 1, name.replace(" ", "-"), title)),
                quality=92,
            )
board = Image.new("RGB", (1380, 1230), "#101824")
d = ImageDraw.Draw(board)
d.text((44, 26), "CREPSLEY    /    WALK   •   96 FRAMES", font=font(33), fill="#f4ce98")
for x, name in zip(
    [44, 354, 608, 852, 1105],
    ["REGION", "FRONT IoU %", "RGB ERROR", "PROFILE IoU %", "RGB ERROR"],
):
    d.text((x, 112), name, font=font(21), fill="#99ccd8")
for i, r in enumerate(regions):
    y = 169 + i * 56
    if i % 2 == 0:
        d.rectangle((25, y - 11, 1350, y + 38), fill="#1d2939")
    d.text((44, y), r[0], font=font(23), fill="white")
    for k, (before, after) in enumerate(stats):
        for j in [1, 2]:
            v, w = before[i][j], after[i][j]
            d.text(
                (354 + k * 498 + 254 * (j - 1), y),
                f"{v:.1f}  →  {w:.1f}",
                font=font(22),
                fill="#94debf" if (w - v) * (3 - 2 * j) >= 0 else "#ffac90",
            )
d.text(
    (44, 1140),
    "Fixed windows   /   IoU measures silhouette overlap. Higher is better. RGB error uses shared pixels. Lower is better.",
    font=font(19),
    fill="#b9c9de",
)
board.save(dest / "Overview.png")
with zipfile.ZipFile(dest.with_suffix(".zip"), "w", zipfile.ZIP_DEFLATED) as z:
    for path in sorted(dest.iterdir()):
        z.write(path, path.name)
