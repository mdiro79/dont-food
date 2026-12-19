"""Generate a private side-by-side review plus a standalone dual-view clip."""

import sys, subprocess
from PIL import Image, ImageDraw, ImageFont
from compare import split, ref, np


def encoder(path, width, height):
    return subprocess.Popen(
        [
            "ffmpeg",
            "-loglevel",
            "error",
            "-y",
            "-f",
            "rawvideo",
            "-pix_fmt",
            "rgb24",
            "-s",
            f"{width}x{height}",
            "-r",
            "24",
            "-i",
            "-",
            "-vcodec",
            "libx264",
            "-preset",
            "fast",
            "-crf",
            "16",
            "-pix_fmt",
            "yuv420p",
            "-movflags",
            "+faststart",
            path,
        ],
        stdin=subprocess.PIPE,
    )


a = np.load(sys.argv[1] + ".npy")
out = encoder(sys.argv[1] + "-review.mp4", 1296, 960)
solo = encoder(sys.argv[1] + "-walk.mp4", 1280, 720)
font = ImageFont.truetype("DejaVuSans-Bold.ttf", 18)
for i, f in enumerate(ref):
    canvas = Image.new("RGB", (1296, 960), "#101824")
    draw = ImageDraw.Draw(canvas)
    draw.text(
        (34, 20),
        "CREPSLEY    /    WALK STUDY                                     FRONT + PROFILE                                      %03d   /   %03d"
        % (i + 1, len(ref)),
        font=font,
        fill="#edc998",
    )
    for c, title in enumerate(
        ["01    REFERENCE", "02    RIG PLAYBACK", "03    SILHOUETTE OVERLAP"]
    ):
        draw.text((36 + 416 * c, 62), title, font=font, fill="white")
    for k, offset in enumerate([23, 22]):
        frame = a[(i - offset) % 36, ::2, ::2]
        u, m = split(f, k)
        v, h = split(frame, k)
        diff = np.zeros_like(u) + [23, 32, 46]
        diff[m] = [251, 154, 103]
        diff[h] = [74, 201, 240]
        diff[h & m] = [223, 228, 228]
        for c, item in enumerate([u, v, diff]):
            canvas.paste(
                Image.fromarray(item[:, 42:278].astype("uint8")).resize(
                    (262, 400), Image.Resampling.LANCZOS
                ),
                (100 + 416 * c, 98 + 408 * k),
            )
    draw.text((34, 920), "REFERENCE ONLY", font=font, fill="#fb9a67")
    draw.text((450, 920), "MODEL ONLY", font=font, fill="#4ac9f0")
    draw.text((866, 920), "SHARED AREA", font=font, fill="#dfe4e4")
    out.stdin.write(canvas.tobytes())
    if i == 22:
        canvas.save(sys.argv[1] + "-review.jpg", quality=94)
for i in range(108):
    solo.stdin.write(a[i % 36].tobytes())
for p in (out, solo):
    p.stdin.close()
    assert p.wait() == 0
