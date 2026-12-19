"""Fixed-phase diagnostics. Screen-space windows deliberately overlap."""

import sys, csv
from compare import np, ref, split, Image
from PIL import ImageDraw, ImageFont

# name, y bounds, front inner/outer abs(x), profile left/right x relative to torso
regions = [
    ("Hair", 12, 40, 0, 35, -34, 33),
    ("Face", 36, 63, 0, 29, -24, 36),
    ("Neck & collar", 59, 81, 0, 38, -33, 34),
    ("Shoulders", 72, 99, 26, 63, -38, 36),
    ("Upper arms", 97, 132, 34, 72, -40, 42),
    ("Forearms", 130, 163, 36, 82, -52, 65),
    ("Cuffs", 149, 187, 39, 83, -56, 79),
    ("Hands", 162, 220, 36, 86, -61, 86),
    ("Chest & vest", 85, 152, 0, 34, -26, 28),
    ("Belt", 149, 178, 0, 35, -31, 31),
    ("Pelvis", 177, 206, 0, 36, -32, 34),
    ("Coattails", 184, 244, 27, 64, -68, 9),
    ("Thighs", 201, 238, 0, 34, -57, 61),
    ("Knees", 230, 262, 0, 45, -64, 63),
    ("Boot cuffs", 251, 285, 0, 45, -78, 65),
    ("Shins", 278, 314, 0, 47, -98, 78),
    ("Heel & toe", 310, 359, 0, 51, -105, 112),
]


def prepare(a, k, offset=None):
    frames = [split(f, k) for f in a]
    rgb = np.array([p[0] for p in frames])
    mask = np.array([p[1] for p in frames])
    if offset is not None:
        idx = (np.arange(len(ref)) - offset) % 36
        rgb = rgb[idx]
        mask = mask[idx]
    return rgb, mask


def measure(a, m, b, n, k):
    for name, y, t, l, h, left, right in regions:
        x = np.arange(320) - 160
        sel = (abs(x) >= l) & (abs(x) < h) if k == 0 else (x >= left) & (x < right)
        u, v = [p[:, y:t, sel] for p in (a, b)]
        f, g = [p[:, y:t, sel] for p in (m, n)]
        common = f & g
        # Internal pixels matter even when the silhouette is filled.
        err = np.abs(u[common].astype("f") - v[common]).mean()
        yield name, round(100 * (common.sum() / (f | g).sum()), 1), round(
            float(err), 1
        ), np.round((u[common].mean(0) - v[common].mean(0)), 1).tolist()


if __name__ == "__main__":
    for path in sys.argv[1:]:
        a = np.load(path + ".npy", mmap_mode="r")[:, ::2, ::2]
        with open(path + ".csv", "w") as stream:
            writer = csv.writer(stream)
            writer.writerow(
                ["view", "window", "IoU_pct", "mean_RGB_error", "ref_minus_model_RGB"]
            )
            for k, off in enumerate([23, 22]):
                for row in measure(*prepare(ref, k), *prepare(a, k, off), k):
                    writer.writerow([k, *row])
