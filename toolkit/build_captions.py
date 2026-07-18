"""Re-time a Scribe transcript onto the cut output timeline (via segs.json) and
emit karaoke CAP_CUES (<=3-word groups, brand-spec). Writes work/cap_cues.json.

Usage: build_captions.py <project-dir>
"""
import json, re, sys, pathlib

PROJ = pathlib.Path(sys.argv[1]); WORK = PROJ / "work"
segs = json.load(open(WORK / "segs.json"))
W = [w for w in json.load(open(WORK / "transcript.json"))["words"] if w.get("type") == "word"]

def remap(t):
    for s in segs:
        if s["raw_start"] - 1e-6 <= t <= s["raw_end"] + 1e-6:
            return round(t - s["raw_start"] + s["out_start"], 3)
    return None

mapped = []
for w in W:
    s = remap(w["start"]); e = remap(w["end"])
    if s is None:  # word fell in a trimmed gap; snap to nearest seg start
        continue
    if e is None or e <= s:
        e = s + 0.18
    mapped.append({"t": w["text"], "s": s, "e": e})

# enforce monotonic
for i in range(1, len(mapped)):
    if mapped[i]["s"] < mapped[i-1]["e"]:
        mapped[i]["s"] = mapped[i-1]["e"]
    if mapped[i]["e"] <= mapped[i]["s"]:
        mapped[i]["e"] = mapped[i]["s"] + 0.12

cues, cur = [], []
for w in mapped:
    cur.append(w)
    if len(cur) >= 3 or re.search(r"[.,!?]$", w["t"]):
        cues.append(cur); cur = []
if cur: cues.append(cur)

# merge ultra-short cues into the previous cue: a cue shorter than the caption
# fade-in (0.14s) never gets hidden (the fade-in tween outlives + overrides the
# hide set), leaving stuck text on screen. Anything < 0.45s reads badly anyway.
merged = []
for g in cues:
    dur = g[-1]["e"] - g[0]["s"]
    if dur < 0.45 and merged and len(merged[-1]) + len(g) <= 6:
        merged[-1].extend(g)
    elif dur < 0.45 and not merged:
        g[-1]["e"] = g[0]["s"] + 0.45
        merged.append(g)
    else:
        merged.append(g)
cues = merged

out = [{"start": round(g[0]["s"],3), "end": round(g[-1]["e"],3),
        "words":[{"t":w["t"],"s":round(w["s"],3),"e":round(w["e"],3)} for w in g]} for g in cues]
# final safety: no cue may end less than 0.45s after it starts (clamped to next start)
for i, q in enumerate(out):
    floor = q["start"] + 0.45
    if q["end"] < floor:
        nxt = out[i+1]["start"] if i+1 < len(out) else floor
        q["end"] = round(min(max(floor, q["end"]), max(nxt, q["start"]+0.2)), 3)
json.dump(out, open(WORK / "cap_cues.json","w"), ensure_ascii=False, separators=(",",":"))
print(f"cues: {len(out)} | last word ends {out[-1]['end']}s")
