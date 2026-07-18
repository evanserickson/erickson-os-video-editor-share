#!/usr/bin/env python3
"""
auto_plan.py — read a transcript, propose which infographic blocks to drop where.

Reads an ElevenLabs Scribe transcript JSON (word-level), matches each spoken phrase
against the trigger rules in blocks/*/meta.json, scores and de-conflicts the
candidates, and emits an auto_plan.json the studio can compose from. Overlay starts
are synced so each block's payoff frame lands on the spoken trigger word.

This is the "auto" half of auto-plan + curate: it proposes; a human (or the agent)
trims to the best 2-5 and cleans up the auto-filled copy before composing.

Usage:
  python3 blocks/auto_plan.py <transcript.json> [--max 5] [--min-score 0.6] [--out plan.json]
"""
import argparse, json, re, sys
from pathlib import Path

BLOCKS_DIR = Path(__file__).resolve().parent
SILENCE_GAP = 0.5  # phrase break threshold (seconds)


def load_blocks():
    blocks = {}
    for meta in sorted(BLOCKS_DIR.glob("*/meta.json")):
        name = meta.parent.name
        if name == "showcase":
            continue
        data = json.loads(meta.read_text())
        if "triggers" not in data:
            continue
        data["triggers"]["compiled"] = [
            re.compile(r, re.I) for r in data["triggers"].get("regex", [])
        ]
        blocks[name] = data
    return blocks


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


def build_phrases(words):
    """Group words into phrases, breaking on silence >= SILENCE_GAP."""
    phrases, cur = [], []
    for w in words:
        if cur and (w["start"] - cur[-1]["end"]) >= SILENCE_GAP:
            phrases.append(cur)
            cur = []
        cur.append(w)
    if cur:
        phrases.append(cur)
    return phrases


def phrase_text(phrase):
    return " ".join(w["text"] for w in phrase).strip()


def trigger_time(phrase, pattern):
    """Time of the first word whose running text matches the pattern."""
    running = ""
    for w in phrase:
        running += w["text"] + " "
        if pattern.search(running):
            return w["start"]
    return phrase[0]["start"]


# ---- best-effort copy extraction (the agent curates after) ----
FIGURE = re.compile(r"\$\s?\d[\d,\.]*\s?(?:k|m|b|million|billion|thousand|%|percent)?|\b\d[\d,\.]*\s?(?:k|m|b|million|billion|thousand|percent|%|x)\b", re.I)


def split_list(text):
    parts = re.split(r",| and | then | & ", text)
    items = [p.strip(" .,").strip() for p in parts if p.strip(" .,").strip()]
    return [i for i in items if 1 <= len(i.split()) <= 4]


def fill_vars(block_id, text, defaults):
    v = dict(defaults)
    t = text.strip().rstrip(".")
    if block_id == "stat-callout":
        m = FIGURE.search(t)
        if m:
            v["stat"] = m.group(0).strip().upper()
        label = re.sub(r"\s{2,}", " ", re.sub(FIGURE, "", t)).strip(" ,.").upper()
        v["label"] = label[:42] or v.get("label", "")
        v["sub"] = ""
    elif block_id in ("pillars", "flow-3step"):
        items = split_list(t)[:3]
        keys = ["p1", "p2", "p3"] if block_id == "pillars" else ["step1", "step2", "step3"]
        for k, it in zip(keys, items):
            v[k] = it.title()
    elif block_id == "bar-chart":
        nums = re.findall(r"\b\d[\d,\.]*\b", t)
        years = re.findall(r"\b(?:19|20)\d{2}\b", t)
        for i, n in enumerate(nums[:4]):
            v[f"v{i+1}"] = float(n.replace(",", ""))
        for i, y in enumerate(years[:4]):
            v[f"l{i+1}"] = y
    elif block_id == "cta-card":
        for pat, btn in [("book a call", "Book a Call"), ("learn more", "Learn More"),
                         ("get started", "Get Started"), ("sign up", "Sign Up"),
                         ("schedule", "Schedule"), ("contact", "Contact Us")]:
            if pat in t.lower():
                v["buttonText"] = btn
                break
        v["headline"] = t[:60]
        v["sub"] = ""
    elif block_id == "lower-third":
        v["_review"] = "name/title not auto-extractable — fill manually"
    return v


def plan(transcript_path, max_blocks=5, min_score=0.6):
    transcript = json.loads(Path(transcript_path).read_text())
    blocks = load_blocks()
    words = words_of(transcript)
    phrases = build_phrases(words)
    duration = transcript.get("audio_duration_secs") or (words[-1]["end"] if words else 0)

    cands = []
    for ph in phrases:
        text = phrase_text(ph)
        for bid, b in blocks.items():
            trig = b["triggers"]
            hit = next((p for p in trig["compiled"] if p.search(text)), None)
            if not hit:
                continue
            # structural gates
            if trig.get("min_numbers") and len(re.findall(r"\b\d", text)) < trig["min_numbers"]:
                continue
            if trig.get("min_commas") and text.count(",") < trig["min_commas"]:
                continue
            # hard position gates: a CTA only counts in the last 45%, an
            # intro card only in the first 6s — kills mid-video false positives
            # ("sign up for it", a stray "CEO" reference).
            pos = trig.get("position")
            if pos == "end" and ph[0]["start"] < 0.55 * duration:
                continue
            if pos == "open" and ph[0]["start"] > 6:
                continue
            score = b.get("weight", 1.0)
            if pos in ("open", "end"):
                score += 0.3
            payoff = trigger_time(ph, hit)
            start = round(max(0.0, payoff - b.get("reveal", 0.8)), 2)
            cands.append({
                "block": bid,
                "start": start,
                "duration": b["duration"],
                "end": round(start + b["duration"], 2),
                "score": round(score, 2),
                "reason": b["why"],
                "phrase": text,
                "variables": fill_vars(bid, text, _defaults(bid)),
            })

    # de-conflict: highest score first, drop overlaps (need >=0.4s clear gap)
    cands.sort(key=lambda c: -c["score"])
    kept = []
    for c in cands:
        if any(not (c["end"] + 0.4 <= k["start"] or c["start"] >= k["end"] + 0.4) for k in kept):
            continue
        if c["score"] < min_score:
            continue
        kept.append(c)
        if len(kept) >= max_blocks:
            break
    kept.sort(key=lambda c: c["start"])
    return {"source": str(transcript_path), "duration": round(duration, 2), "picks": kept}


def _defaults(block_id):
    html = (BLOCKS_DIR / block_id / "index.html").read_text()
    m = re.search(r"data-composition-variables='(\[.*?\])'", html, re.S)
    return {v["id"]: v.get("default", "") for v in json.loads(m.group(1))} if m else {}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("transcript")
    ap.add_argument("--max", type=int, default=5)
    ap.add_argument("--min-score", type=float, default=0.6)
    ap.add_argument("--out")
    a = ap.parse_args()
    result = plan(a.transcript, a.max, a.min_score)
    out = a.out or str(Path(a.transcript).with_name("auto_plan.json"))
    Path(out).write_text(json.dumps(result, indent=2) + "\n")
    print(f"\n  {len(result['picks'])} block(s) proposed for a {result['duration']}s video → {out}\n")
    for p in result["picks"]:
        print(f"  [{p['start']:>6.2f}s +{p['duration']}s]  {p['block']:<13} (score {p['score']})")
        print(f"           ↳ \"{p['phrase'][:70]}\"")
        fills = {k: v for k, v in p["variables"].items() if k not in ('bg', 'accent', 'text')}
        print(f"           ↳ {fills}\n")


if __name__ == "__main__":
    main()
