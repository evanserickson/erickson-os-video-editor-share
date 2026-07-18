"""Build a gap-tightened segs.json from a Scribe transcript: keep natural speech,
trim dead air > GAP_MAX down to a short breath, snap to word boundaries, pad edges.
Maps raw source time -> output timeline (out_start/out_end), like the VSL hooks.

Usage: make_segs.py <transcript.json> <out_segs.json> [gap_max=0.5] [breath=0.12]
"""
import json, sys

tj, out = sys.argv[1], sys.argv[2]
GAP_MAX = float(sys.argv[3]) if len(sys.argv) > 3 else 0.5
BREATH  = float(sys.argv[4]) if len(sys.argv) > 4 else 0.12
LEAD, TAIL = 0.06, 0.12

d = json.load(open(tj))
W = [w for w in d["words"] if w.get("type") == "word"]

# group words into segments, splitting where the inter-word gap exceeds GAP_MAX
segs, cur = [], [W[0]]
for prev, nxt in zip(W, W[1:]):
    if nxt["start"] - prev["end"] > GAP_MAX:
        segs.append(cur); cur = [nxt]
    else:
        cur.append(nxt)
segs.append(cur)

out_rows, out_t = [], 0.0
for g in segs:
    rs = max(0.0, g[0]["start"] - LEAD)
    re = g[-1]["end"] + min(TAIL, BREATH)   # keep a small breath after each segment
    dur = round(re - rs, 3)
    out_rows.append({
        "raw_start": round(rs, 3), "raw_end": round(re, 3),
        "out_start": round(out_t, 3), "out_end": round(out_t + dur, 3),
        "words": (g[0]["text"] + ".." + g[-1]["text"]),
    })
    out_t += dur

json.dump(out_rows, open(out, "w"), indent=2)
trimmed = round((W[-1]["end"] - W[0]["start"]) - out_t, 2)
print(f"segs: {len(out_rows)} | out duration: {round(out_t,2)}s | trimmed ~{trimmed}s of dead air")
