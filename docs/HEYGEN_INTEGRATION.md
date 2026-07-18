# HeyGen Integration Plan — AI Persona Videos (primary avatar engine)

*Status: planned · verified against HeyGen docs 2026-07-02 · Arcads remains connected as the secondary/UGC-ads engine*

Erickson OS uses **HeyGen** as the primary AI-avatar engine: it has an official
**remote MCP for Claude Code**, prompt-designed reusable personas, transparent-background
output (perfect for compositing), and pay-as-you-go API pricing (~$1.50–2 per 30s).

## 1. What the user must do (one-time, ~10 minutes)

1. **Create a HeyGen account** at [app.heygen.com](https://app.heygen.com).
   - Free tier works to explore; **custom/photo avatars need Creator (~$29/mo)**.
2. **Connect the MCP** (recommended path — no API key needed):
   - The server is already in this repo's `.mcp.json`: `https://mcp.heygen.com/mcp/v1/`
   - Restart Claude Code → run `/mcp` → **Connect** on `heygen` → sign in (one-time OAuth).
   - MCP usage bills your **plan's credits**; available on all plans.
3. **(Optional) API key** for heavier automation — higher concurrency, prepaid PAYG:
   - App → **Settings → API** → create key → store as `HEYGEN_API_KEY` in
     `~/Developer/video-use/.env` (NEVER in this repo).
   - Prepaid top-up ($5 minimum; credits expire after 12 months).

## 2. Key API facts (verified)

| Thing | Value |
|---|---|
| MCP server | `https://mcp.heygen.com/mcp/v1/` (OAuth; exposes video gen, avatars, photo/prompt avatars, digital twins, voices + cloning, brand kit) |
| API base | `https://api.heygen.com` · header `X-Api-Key` |
| Create persona | `POST /v3/avatars` with `type:"prompt"`, `name`, `prompt` (≤1000 chars, appearance in natural language), optional `reference_images` (≤3). Returns a **look id (`lk_*`)** / **avatar group (`ag_*`)** — the group is the reusable identity, looks are outfits/poses. Training is async — poll `status`. |
| Generate video | `POST /v3/videos` with `type:"avatar"`, `avatar_id`, `script`, `voice_id`, `background` (`color`/`image`), `aspect_ratio` (`16:9`,`9:16`,`1:1`,…), `resolution` (`720p`/`1080p`/`4k`). Returns `video_id` + `status` to poll. |
| **Transparent output** | `"output_format": "webm"` → automatic background removal. This is the compositing key. |
| Pricing (API PAYG) | Photo/prompt avatar ≈ **$0.05/sec** → 30s ≈ $1.50 · 3-min Loom ≈ $9 · 10-min ≈ $30. Digital twin ≈ $0.0667/sec. |
| Docs index | https://heygen-1fa696a7.mintlify.site/llms.txt (v3 docs; v1/v2 sunset 2026-10-31) |

## 3. The persona (design once, reuse forever)

Create via prompt avatar — e.g. for the current project: *friendly, attractive woman,
late 20s, from Texas — warm genuine smile, light Southern styling, business-casual,
direct-to-camera.* Iterate the prompt/reference images until the look is right, then
**save the `ag_*` group id + `lk_*` look id in the client's brand-kit** (e.g.
`clients/<client>/brand-kit/persona.json`). Pair with a voice: HeyGen voice search/design
(filter: female, US Southern accent) — store the `voice_id` alongside.

> Consent note: prompt-avatars are fictional people — no consent flow needed. Cloning a
> REAL person (client, teammate) uses digital twins and requires their recorded consent
> video (HeyGen enforces this).

## 4. The Loom-reader pipeline (the flagship use case)

**Input:** a screen recording (Loom export, no cam) + a script.
**Output:** the persona presents the Loom — a few seconds full-frame of her first, then
she shrinks into a corner bubble while the screen recording plays and she reads the script.

```
script ──► HeyGen /v3/videos (persona avatar, southern voice,
           output_format=webm ← TRANSPARENT, 16:9)
                    │
Loom.mp4 ──────────►│
                    ▼
        HyperFrames composition (Erickson OS):
          layer 0: Loom screen recording (starts under her intro)
          layer 1: persona webm — FULL-FRAME for the intro beat (~3-5s),
                   then GSAP-animates down into a circular PiP bubble
                   (bottom-left, border + shadow, Loom-style)
          layer 2: karaoke captions (optional), brand CTA end card (optional)
                    ▼
        npx hyperframes render → final.mp4
```

Why this works so well: it's **one** HeyGen generation for the whole script (cheapest),
and the full-frame→bubble move is just a GSAP scale/position tween on the same webm
layer. Chrome (which HyperFrames renders through) handles webm alpha natively — this
sidesteps the local ffmpeg VP9-alpha limitation entirely, because the compositing
happens in the browser, not in ffmpeg.

Build order when first script arrives:
1. Persona + voice created and ids saved (once).
2. `toolkit/` gains `heygen_generate.py` (submit → poll → download).
3. New infographic template: `loom-pip.html` (the full-frame→bubble composition).
4. First video end-to-end → review in studio → iterate → template locked.

## 5. Division of labor: HeyGen vs Arcads

| | **HeyGen (primary)** | **Arcads (background/secondary)** |
|---|---|---|
| Loom-reader videos, recurring brand persona, client digital twins | ✅ | |
| UGC-style ad actors, hook cloning, competitor ad research | | ✅ (`/arcads:clone-hook`, `/arcads:spy-competitor-ads`) |
| MCP in `.mcp.json` | `heygen` | `arcads` |

## 6. Platform compliance

TikTok/Meta require an **AI-generated disclosure** for synthetic-face content (toggle a
label — labeled content is not demoted for the label alone). Don't have AI personas
impersonate licensed professionals (doctors etc.) or fake news-broadcast formats.
