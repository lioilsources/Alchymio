#!/usr/bin/env python3
"""Cuts run/video/raw.mov (from bin/record_video.py) into finished videos.

    bin/cut_video.py

Writes to run/video/out/:
  youtube.mp4          the whole tour, 1920x1080, Czech subtitles burnt in
  short_<clip>.mp4     one moment each, 1080x1920 (Shorts, TikTok, Reels)

Subtitles come from the CAPTION lines of timeline.tsv, drawn with Pillow in the
game's kid font (Baloo 2), since this ffmpeg has no drawtext.
"""

import glob
import json
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIR = os.path.join(ROOT, "run", "video")
OUT = os.path.join(DIR, "out")
CAPS = os.path.join(DIR, "captions")
RAW = os.path.join(DIR, "raw.mov")

# Short clips: name, first mark, last mark, title on top, and the part of the
# (cropped) game shown: share of the width and its centre, so the action is
# big on a phone held upright.
SHORTS = [
    ("sopka", "lab_start", "volcano_end", "Sopka v kuchyni", 0.64, 0.5),
    ("plameny", "volcano_end", "lab_end", "Jakou barvu má plamen?", 0.64, 0.5),
    ("lexikon", "lexikon_start", "lexikon_end", "Lexikon kouzel", 1.0, 0.5),
    ("fabrika", "factory_start", "factory_end", "Sůl z mořské vody", 0.64, 0.4),
]
TITLE = "ChemoMat"
TAGLINE = "skutečná chemie hrou"


def font(size):
    path = glob.glob(os.path.expanduser(
        "~/.pub-cache/git/CuteKidFonts-*/fonts/Baloo2-Variable.ttf"))[0]
    f = ImageFont.truetype(path, size)
    try:
        f.set_variation_by_name("ExtraBold")
    except Exception:
        pass
    return f


def label(text, size, path, width, box=True):
    """A rounded dark box with white text, centred, wrapped to [width]."""
    f = font(size)
    words, lines, line = text.split(), [], ""
    probe = ImageDraw.Draw(Image.new("RGBA", (1, 1)))
    for w in words:
        test = (line + " " + w).strip()
        if probe.textlength(test, font=f) > width - 2 * size:
            lines.append(line)
            line = w
        else:
            line = test
    lines.append(line)
    lh = int(size * 1.25)
    tw = max(probe.textlength(s, font=f) for s in lines)
    pad = int(size * 0.6)
    w, h = int(tw + 2 * pad), lh * len(lines) + pad
    img = Image.new("RGBA", (width, h + 8), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    x0 = (width - w) // 2
    if box:
        d.rounded_rectangle([x0, 0, x0 + w, h], radius=size // 2, fill=(20, 28, 48, 215))
    for i, s in enumerate(lines):
        sw = probe.textlength(s, font=f)
        y = pad // 2 + i * lh - int(size * 0.1)
        if not box:
            d.text(((width - sw) / 2 + 3, y + 3), s, font=f, fill=(0, 0, 0, 160))
        d.text(((width - sw) / 2, y), s, font=f, fill=(255, 255, 255, 255))
    img.save(path)


def timeline():
    marks, caps = {}, []
    for line in open(os.path.join(DIR, "timeline.tsv"), encoding="utf-8"):
        t, kind, rest = line.rstrip("\n").split("\t")
        if kind == "MARK":
            marks[rest] = float(t)
        else:
            caps.append((float(t), rest))
    return marks, caps


def probe(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                          "stream=width,height:format=duration", "-of", "json", path],
                         capture_output=True, text=True, check=True).stdout
    j = json.loads(out)
    s = j["streams"][0]
    return s["width"], s["height"], float(j["format"]["duration"])


def ffmpeg(args):
    cmd = ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error"] + args
    subprocess.run(cmd, check=True)


def overlays(caps, start, end, png_for, y_expr, label_in):
    """Inputs and an overlay chain for the subtitles shown within [start, end]."""
    inputs, chain, last = [], [], label_in
    spans = [(t, caps[i + 1][0] if i + 1 < len(caps) else end, s) for i, (t, s) in enumerate(caps)]
    k = 0
    for a, b, s in spans:
        a, b = max(a, start), min(b, end)
        if b - a < 0.3:
            continue
        inputs += ["-i", png_for(s)]
        k += 1
        out = f"c{k}"
        chain.append(f"[{last}][{k}:v]overlay=x=(W-w)/2:y={y_expr}:"
                     f"enable='between(t,{a - start:.2f},{b - start:.2f})'[{out}]")
        last = out
    return inputs, chain, last


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(CAPS, exist_ok=True)
    w, h, dur = probe(RAW)
    # simctl tags the landscape take with a rotation and ffmpeg applies it.
    # Crop the safe-area bands (camera cut-out left, home bar below).
    if h > w:
        w, h = h, w
    rotate = f"crop={int(w * 0.8703) // 2 * 2}:{int(h * 0.9546) // 2 * 2}:{int(w * 0.0649)}:0,"
    marks, caps = timeline()
    print(f"raw {w}x{h} {dur:.1f}s, marks {marks}")
    cache = {}

    def png(text, size, width, box=True):
        key = (text, size, width, box)
        if key not in cache:
            p = os.path.join(CAPS, f"{len(cache):03d}.png")
            label(text, size, p, width, box)
            cache[key] = p
        return cache[key]

    # YouTube: the whole take, 16:9.
    start = max(0.0, marks.get("lab_start", 0.0) - 0.8)
    end = min(dur, marks.get("factory_end", dur) + 0.3)
    title = png(f"{TITLE}: {TAGLINE}", 64, 1920)
    inputs, chain, last = overlays(caps, start, end, lambda s: png(s, 52, 1920), "H-h-12", "v")
    n = len(inputs) // 2 + 1
    graph = ";".join(
        # The game on top, a band for the subtitles below it.
        [f"[0:v]{rotate}scale=1920:-2,"
         f"pad=1920:1080:0:0:color=0x2E3B55,fps=30,setsar=1[v]"] + chain
        + [f"[{last}][{n}:v]overlay=x=(W-w)/2:y=330:enable='between(t,0,3)'[out]"])
    ffmpeg(["-ss", f"{start:.2f}", "-to", f"{end:.2f}", "-i", RAW] + inputs + ["-i", title,
           "-filter_complex", graph, "-map", "[out]", "-c:v", "libx264", "-crf", "18",
           "-preset", "slow", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
           os.path.join(OUT, "youtube.mp4")])
    print("youtube.mp4")

    # Shorts: 1080x1920, the game in the middle over a blurred copy of itself.
    for name, a, b, head, share, centre in SHORTS:
        if a not in marks or b not in marks:
            print(f"skip {name}: no marks")
            continue
        s0, s1 = max(0.0, marks[a] - 0.3), min(dur, marks[b] + 0.3)
        top = png(head, 92, 1080, box=False)
        brand = png(f"{TITLE} · {TAGLINE}", 54, 1080, box=False)
        # Game height on the 1080 wide frame, and where its band starts.
        gh = round(1080 * (h * 0.9546) / (w * 0.8703 * share) / 2) * 2
        gy = (1920 - gh) // 2
        x = f"(iw*{1 - share:.3f})*{min(1.0, max(0.0, (centre - share / 2) / max(1e-6, 1 - share))):.3f}"
        inputs, chain, last = overlays(caps, s0, s1, lambda s: png(s, 64, 1000),
                                       str(gy + gh + 30), "v")
        n = len(inputs) // 2 + 1
        graph = ";".join(
            [f"[0:v]{rotate}fps=30,split[a][b]",
             "[a]scale=-2:1920,crop=1080:1920,boxblur=30:2,eq=brightness=-0.18[bg]",
             f"[b]crop=iw*{share}:ih:{x}:0,scale=1080:{gh}[fg]",
             "[bg][fg]overlay=x=0:y=(H-h)/2,setsar=1[v]"] + chain
            + [f"[{last}][{n}:v]overlay=x=(W-w)/2:y={max(60, gy - 330)}[t]",
               f"[t][{n + 1}:v]overlay=x=(W-w)/2:y=H-260[out]"])
        ffmpeg(["-ss", f"{s0:.2f}", "-to", f"{s1:.2f}", "-i", RAW] + inputs
               + ["-i", top, "-i", brand, "-filter_complex", graph, "-map", "[out]",
                  "-c:v", "libx264", "-crf", "18", "-preset", "slow", "-pix_fmt", "yuv420p",
                  "-movflags", "+faststart", os.path.join(OUT, f"short_{name}.mp4")])
        print(f"short_{name}.mp4 {s1 - s0:.1f}s")


if __name__ == "__main__":
    sys.exit(main())
