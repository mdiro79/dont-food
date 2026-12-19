import sys, subprocess, numpy as np
from PIL import Image


def frames(path):
    p = subprocess.Popen(
        [
            "ffmpeg",
            "-loglevel",
            "error",
            "-i",
            path,
            "-vf",
            "scale=640:360",
            "-pix_fmt",
            "rgb24",
            "-f",
            "rawvideo",
            "-",
        ],
        stdout=subprocess.PIPE,
    )
    return np.frombuffer(p.communicate()[0], np.uint8).reshape(-1, 360, 640, 3)


def mask(a):
    r, g, b = a.astype("i2").transpose(2, 0, 1)
    return (g - r < 19) & (g - b < 35)


if __name__ == "__main__":
    a = frames(sys.argv[1])
    np.save("/tmp/refwalk", a)
    for i, f in enumerate(a):
        m = mask(f[:, 320:])
        y, x = np.where(m[272:])
        top, u = np.where(m[:85])
        v, w = np.where(m[92:150])
        if i % 2 == 0:
            print(
                i,
                top.min(),
                round(w.mean()),
                x.min(),
                x.max(),
                x.ptp() if hasattr(x, "ptp") else np.ptp(x),
            )
