import numpy as np, sys
from track import mask
from PIL import Image

ref = np.load("/tmp/refwalk.npy")


def split(a, k):
    f = a[:, 320 * k : 320 * k + 320]
    m = mask(f)
    y, x = np.where(m[80:150])
    shift = 160 - round(x.mean())
    return np.roll(f, shift, 1), np.roll(m, shift, 1)


def analyze(file):
    a = np.load(file + ".npy")[:, ::2, ::2]
    for k in range(2):
        r = [split(f, k) for f in ref]
        g = [split(f, k) for f in a]
        R = np.array([p[1] for p in r])
        G = np.array([p[1] for p in g])

        def score(offset):
            q = G[(np.arange(len(R)) - offset) % 36]
            return (q & R).sum() / (q | R).sum()

        off = max(range(36), key=score)
        q = G[(np.arange(len(R)) - off) % 36]
        print(
            file,
            k,
            off,
            round(score(off), 4),
            [
                round((q[:, s:e] & R[:, s:e]).sum() / (q[:, s:e] | R[:, s:e]).sum(), 3)
                for s, e in zip([0, 72, 140, 196, 265], [72, 140, 196, 265, 360])
            ],
        )
        if k:
            sheet = []
            for i in range(0, 36, 4):
                j = (i + off) % 36 + 36
                u, v = r[j]
                w, h = g[i]
                diff = np.stack([v, h, h], 2).astype("uint8") * 220
                sheet.append(
                    np.hstack([u, w, diff])[:,]
                    .reshape(360, 3, 320, 3)[:, :, 48:272, :]
                    .reshape(360, -1, 3)
                )
            Image.fromarray(
                np.vstack([np.hstack(sheet[j : j + 3]) for j in [0, 3, 6]])
            ).resize((1080, 580)).save(file + ".jpg", quality=92)


if __name__ == "__main__":
    for f in sys.argv[1:]:
        analyze(f)
