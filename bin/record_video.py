#!/usr/bin/env python3
"""Records the gameplay tour (app/integration_test/video_tour_test.dart).

Runs the tour on a simulator, starts `simctl io recordVideo` when the test
prints VIDEO_START and stops it at VIDEO_END. MARK and CAPTION lines are saved
with their time from the start of the recording to run/video/timeline.tsv;
bin/cut_video.py turns raw.mov and the timeline into the finished clips.

    bin/record_video.py [simulator name or UDID]
"""

import os
import signal
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "run", "video")
DEVICE = sys.argv[1] if len(sys.argv) > 1 else "iPhone 18 Pro Max"
BUNDLE = "com.ol1n.chemomat"


def sh(*args, check=False):
    return subprocess.run(args, check=check, capture_output=True, text=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    # The game in Czech: the subtitles are Czech too. The language is read at
    # boot, so the simulator restarts after the change.
    sh("xcrun", "simctl", "boot", DEVICE)
    sh("xcrun", "simctl", "bootstatus", DEVICE, "-b", check=True)
    langs = sh("xcrun", "simctl", "spawn", DEVICE, "defaults", "read", "-g", "AppleLanguages").stdout
    if '"cs' not in langs.split(",")[0]:
        sh("xcrun", "simctl", "spawn", DEVICE, "defaults", "write", "-g", "AppleLanguages",
           "-array", "cs-CZ", "en")
        sh("xcrun", "simctl", "spawn", DEVICE, "defaults", "write", "-g", "AppleLocale", "cs_CZ")
        sh("xcrun", "simctl", "shutdown", DEVICE)
        sh("xcrun", "simctl", "boot", DEVICE)
    sh("xcrun", "simctl", "bootstatus", DEVICE, "-b", check=True)
    sh("open", "-a", "Simulator")
    # A fresh install: no save from an earlier take.
    sh("xcrun", "simctl", "uninstall", DEVICE, BUNDLE)
    sh("xcrun", "simctl", "status_bar", DEVICE, "override", "--time", "9:41",
       "--batteryLevel", "100", "--batteryState", "charged", "--cellularBars", "4",
       "--wifiBars", "3")
    udid = DEVICE
    for line in sh("xcrun", "simctl", "list", "devices").stdout.splitlines():
        if DEVICE in line and "(" in line:
            udid = line.split("(")[1].split(")")[0]

    raw = os.path.join(OUT, "raw.mov")
    timeline = open(os.path.join(OUT, "timeline.tsv"), "w")
    sys.stdout.reconfigure(line_buffering=True)
    test = subprocess.Popen(
        ["flutter", "test", "integration_test/video_tour_test.dart", "-d", udid],
        cwd=os.path.join(ROOT, "app"), stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        text=True, bufsize=1)
    rec = None
    t0 = 0.0
    for line in test.stdout:
        sys.stdout.write(line)
        text = line.strip()
        if text.endswith("VIDEO_START") and rec is None:
            rec = subprocess.Popen(["xcrun", "simctl", "io", udid, "recordVideo",
                                    "--codec=h264", "--force", raw],
                                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            t0 = time.monotonic()
        elif rec and ("MARK " in text or "CAPTION " in text):
            kind, _, rest = text[text.index("MARK " if "MARK " in text else "CAPTION "):].partition(" ")
            timeline.write(f"{time.monotonic() - t0:.2f}\t{kind}\t{rest}\n")
            timeline.flush()
        elif text.endswith("VIDEO_END") and rec:
            time.sleep(0.5)
            rec.send_signal(signal.SIGINT)
            rec.wait()
            rec = None
    test.wait()
    if rec:
        rec.send_signal(signal.SIGINT)
        rec.wait()
    timeline.close()
    print(f"\nraw: {raw}\ntimeline: {timeline.name}\nflutter test exit {test.returncode}")
    sys.exit(test.returncode)


if __name__ == "__main__":
    main()
