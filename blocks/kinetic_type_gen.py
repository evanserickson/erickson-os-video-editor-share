#!/usr/bin/env python3
"""
kinetic_type_gen.py — fill the kinetic-type block with real word timings.

Takes a Scribe transcript and a time window (or a packed-phrase range), extracts
the spoken words, and writes a ready-to-render kinetic-type composition with the
CUES array and data-duration set. Words are offset to local time so the segment
starts at 0.

Usage:
  python3 blocks/kinetic_type_gen.py <transcript.json> --start 3.68 --end 8.24 \
      --out edit/animations/slot_kinetic/index.html
"""
import argparse, json, re
from pathlib import Path

TEMPLATE = Path(__file__).resolve().parent / "kinetic-type" / "index.html"
HOLD = 1.4  # seconds held after the last word before fade/handoff


def words_of(transcript):
    def find(o):
        if isinstance(o, dict):
            if isinstance(o.get("words"), list):
                return o["words"]
            for v in o.values():
                r = find(v)
                if r:
                    return r
        return None
    return [w for w in (find(transcript) or []) if w.get("type") == "word"]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("transcript")
    ap.add_argument("--start", type=float, required=True)
    ap.add_argument("--end", type=float, required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()

    words = words_of(json.loads(Path(a.transcript).read_text()))
    win = [w for w in words if w["start"] >= a.start - 0.05 and w["end"] <= a.end + 0.05]
    if not win:
        raise SystemExit("no words in that window")

    cues = [{"w": w["text"].strip(), "t": round(w["start"] - a.start, 2)} for w in win]
    duration = round(win[-1]["end"] - a.start + HOLD, 2)

    html = TEMPLATE.read_text()
    cues_js = ",\n        ".join(json.dumps(c, ensure_ascii=False) for c in cues)
    html = re.sub(r"const CUES = \[.*?\];",
                  f"const CUES = [\n        {cues_js}\n      ];", html, flags=re.S)
    html = re.sub(r'data-duration="[0-9.]+"', f'data-duration="{duration}"', html)

    out = Path(a.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(html)
    print(f"  kinetic-type: {len(cues)} words, {duration}s → {out}")
    print("  cues:", " ".join(c["w"] for c in cues))


if __name__ == "__main__":
    main()
