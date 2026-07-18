"""Build assets/base.mp4 for an ad project: per-segment extract from work/source.mp4
with the brand grade + scale to 1080x1920 + 30ms audio fades, then lossless concat.
base.mp4 keeps the (cut) original audio so clean_voice.sh can isolate it afterward.

Usage: build_base.py <project-dir>
"""
import json, sys, subprocess, pathlib

PROJ = pathlib.Path(sys.argv[1])
WORK = PROJ / "work"
segs = json.load(open(WORK / "segs.json"))
src = str(WORK / "source.mp4")

GRADE = ("curves=master='0/0 0.25/0.27 0.75/0.73 1/0.96',"
         "eq=saturation=1.10:contrast=1.04,colortemperature=temperature=5600:mix=0.45,"
         "scale=1080:1920:force_original_aspect_ratio=decrease,pad=1080:1920:(ow-iw)/2:(oh-ih)/2")

segdir = WORK / "segs"; segdir.mkdir(exist_ok=True)
paths = []
for i, s in enumerate(segs):
    dur = round(s["raw_end"] - s["raw_start"], 3)
    outp = segdir / f"seg_{i:02d}.mp4"
    af = f"afade=t=in:st=0:d=0.03,afade=t=out:st={max(0,dur-0.03):.3f}:d=0.03"
    subprocess.run(["ffmpeg","-y","-loglevel","error",
        "-ss", str(s["raw_start"]), "-to", str(s["raw_end"]), "-i", src,
        "-vf", GRADE, "-af", af,
        "-c:v","libx264","-crf","18","-preset","medium","-pix_fmt","yuv420p",
        "-c:a","aac","-b:a","192k","-ar","44100", str(outp)], check=True)
    paths.append(outp)

concat = WORK / "concat.txt"
concat.write_text("".join(f"file '{p.resolve()}'\n" for p in paths))
base = PROJ / "studio-en" / "assets" / "base.mp4"
base.parent.mkdir(parents=True, exist_ok=True)
subprocess.run(["ffmpeg","-y","-loglevel","error","-f","concat","-safe","0",
    "-i", str(concat), "-c","copy", str(base)], check=True)
# also stage a copy in work/ for clean_voice.sh
subprocess.run(["cp", str(base), str(WORK / "base.mp4")], check=True)
dur = subprocess.run(["ffprobe","-v","error","-show_entries","format=duration",
    "-of","default=noprint_wrappers=1:nokey=1", str(base)], capture_output=True, text=True).stdout.strip()
print(f"base.mp4 built: {len(paths)} segs, {dur}s -> {base}")
