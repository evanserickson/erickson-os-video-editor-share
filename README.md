# Erickson OS — AI Video Editor

**v1.2.0 — share edition**

## TL;DR (explain it like I'm 5)

**Your video becomes a webpage, and the webpage becomes the video.**

1. You drop a raw talking video in a folder and tell Claude what you want.
2. Claude listens to every word (transcription), cuts out the "um"s and dead air,
   and scrubs the audio clean.
3. Then the fun part: **captions and motion graphics are just HTML + CSS +
   [GSAP](https://gsap.com) animations layered on top of your video** — like a
   website sitting on the footage, with every card and chip timed to the exact
   word being spoken. Nothing is "baked in," so changing a color or moving a
   card is a one-line CSS edit.
4. A headless Chrome browser plays that webpage and captures it frame-by-frame
   into a real MP4 (that's [hyperframes](https://github.com/heygen-com/hyperframes)).
5. You watch the draft, say things like *"move that card down, make the 1 bigger"* —
   Claude edits the HTML, re-renders, repeat until perfect.

So: **editing a video here = Claude writing a webpage on top of your video.**
That's the whole trick, and it's why it can do things normal editors can't.

→ New here? Open **FRIEND_TODO.md** for the keys/accounts you need (10 min).

---

**Erickson OS** is a conversation-driven video editing studio you operate through Claude Code. Hand it a **raw video file**, and it cuts out the filler words, then layers in **motion graphics**, and renders a finished `final.mp4`.

It combines two open-source tools behind one pipeline:

```
raw video ──► video-use ──► hyperframes ──► final.mp4
              (cut filler words,  (motion-graphics
               subtitles, color    overlays, rendered
               grade, self-eval)   via npx hyperframes)
```

- **[video-use](https://github.com/browser-use/video-use)** — the editor. Transcribes, proposes a cut, removes filler/dead space, burns subtitles, color-grades, self-evaluates the render.
- **[hyperframes](https://github.com/heygen-com/hyperframes)** — the motion-graphics engine. HTML + GSAP compositions rendered deterministically to MP4.

## Set up from scratch

```bash
git clone https://github.com/evanserickson/erickson-os-ai-video-editing.git
cd erickson-os-ai-video-editing
npm run setup     # one-time bootstrap (alias for ./install.sh)
```

Then add your ElevenLabs API key (the installer tells you exactly where) and **restart your agent** so the skills load. That's it — the studio is built out locally.

## Start the studio

```bash
npm start         # opens the live studio at http://localhost:3002 (alias for ./start.sh)
```

`npm start` boots the **HyperFrames studio** — a live previewer/scrubber — and opens it at **http://localhost:3002**. It loads your most recently edited project automatically (or pass a path: `./start.sh path/to/hf-studio`). Leave it running and talk to your agent to make edits ("move the button up", "the graphic should land at 0:04"); the studio reloads automatically. The studio is a previewer — make actual edits by talking to the agent, not by dragging on the canvas.

### Prerequisites

The installer handles these on macOS (via Homebrew). On other systems, install them first:

- **Node 20+** (22+ recommended)
- **FFmpeg**
- **Google Chrome** (hyperframes renders through headless Chrome)
- **[uv](https://docs.astral.sh/uv/)** (Python deps for video-use)
- **Homebrew** (macOS, for auto-install)
- An **[ElevenLabs API key](https://elevenlabs.io/app/settings/api-keys)** with the *Speech to Text* permission — video-use transcribes with it

### What `install.sh` does

1. Checks/installs system tools (node, ffmpeg, uv, optional yt-dlp).
2. Clones the **hyperframes-student-kit** (13 example projects + templates) locally.
3. Clones & installs **video-use** to `~/Developer/video-use` (`uv sync`) and registers it as a global skill.
4. Installs the **hyperframes skills** globally (`npx skills add heygen-com/hyperframes`).
5. Sets up the ElevenLabs `.env` (prompts you to paste the key).
6. Runs `npx hyperframes doctor` to verify.

Re-running is safe — it updates instead of re-cloning. Env overrides:
`VIDEO_USE_DIR=/path ./install.sh`, `CLONE_HYPERFRAMES_SRC=1 ./install.sh` (also clone the engine source).

## How to use it

1. Drop a raw video in **`inbox/`** — it's your work queue (it empties as videos ship).
2. Ask Claude: *"edit `inbox/my-video.mp4` into a 30-second vertical ad with captions and a CTA"* — or *"edit this into a launch video."*
3. Erickson OS proposes a cut strategy in plain English → **you approve** → it executes: cut → voice cleanup → karaoke captions → motion graphics → draft render.
4. **Review the draft** (it opens automatically; scrub it live at `localhost:3002`). Give timestamped notes like *"at 0:14 the card should leave earlier."*
5. Approve → the final renders to `clients/<client>/finished_videos/`, and the raw is archived to `clients/<client>/source_footage/`.

Erickson OS is **iterative by design** — every video is reviewed with your notes applied, never one-shotted. Long videos are edited part-by-part and stitched at the end.

## `toolkit/` — the editing pipeline

Generic, reusable scripts that power every edit (Claude drives these for you):

| Script | Job |
|---|---|
| `transcribe_one.py` | ElevenLabs Scribe word-level transcription |
| `make_segs.py` | plans the cut — trims dead air/filler on word boundaries |
| `build_base.py` | cut + grade + 30ms audio fades + lossless concat → studio background |
| `isolate_voice.sh` | ElevenLabs voice isolation + loudness normalize |
| `clean_voice.sh` | isolation **+ high-pass + RNNoise** — kills wind/background without artifacts |
| `build_captions.py` | word-synced karaoke caption cues (handles cut-timeline remapping) |
| `infographics/` | copy-paste overlay templates: full-screen chip reveals, stat cards, CTA band + pill, `$$$` leak badge |

## Architecture — what runs where & how videos are saved

**Two programs, two jobs.**

- **video-use** is the *editor* and orchestrator. It works **audio-first**: transcribes the raw footage word-by-word (ElevenLabs Scribe, cached per source), proposes a cut on word/silence boundaries, removes filler and dead space, optionally isolates the voice and lays a low royalty-free music bed under it, color-grades per segment, and self-evaluates the render. Its output is a clean **graded cut** plus a word-level caption timeline.
- **hyperframes** is the *motion-graphics engine*. A composition is just an **HTML file** (`index.html`) with `data-*` timing attributes, a GSAP timeline, and CSS. It renders deterministically to MP4 through headless Chrome. The graded cut becomes the background `<video>` layer; every graphic (and the captions) is a timed GSAP overlay on top.

**Captions and graphics are never "baked" in.** The background video (`assets/base.mp4`) is **caption-free**. Captions are a live HTML/GSAP layer driven by a word-level timeline (`build_captions.py` → inlined cues), and each motion graphic is its own timed overlay. So font, color, size, position, and timing of *everything* stay editable right up to the final render — nothing is burned into pixels until you render `final.mp4`.

**The copy model (so live-watching can't corrupt your work).** A studio project lives at `<folder>/edit/hf-studio/`. The **master** is `hf-studio/index.html` — the single source of truth. When you run `npm start`, `start.sh` serves a **disposable working copy** at `hf-studio-live/` (gitignored, with assets symlinked) on port 3002. You watch and scrub *that copy*, so any accidental on-canvas drag only touches the throwaway — the master is safe. The agent makes real edits to the **master**, then copies it to the live folder so the running studio live-reloads. If you make keeper edits on the canvas, `./save.sh` promotes the working copy back to the master.

**How many copies of a video exist?** Effectively three artifacts, plus your untouched source:

| Artifact | What it is | Tracked? |
|---|---|---|
| your raw footage | the original file, never modified | gitignored |
| `edit/hf-studio/index.html` (+ `assets/base.mp4`) | the **master** composition: graded cut + live overlay/caption layers | — |
| `edit/hf-studio-live/` | disposable working copy the studio serves (live-reload) | gitignored |
| `edit/final.mp4` | the rendered deliverable | gitignored |

The repo itself only tracks the studio's **config and craft** (CLAUDE.md, install.sh, styles) — never the footage, renders, or the two upstream clones.

## Layout

```
erickson-os-ai-video-editing/
├── README.md                 ← this file
├── CLAUDE.md                 ← studio guide auto-loaded by Claude Code
├── install.sh                ← one-shot bootstrap
├── .env.example              ← env template (copied to video-use/.env)
├── toolkit/                  ← the editing pipeline (transcribe → cut → voice → captions)
├── inbox/                    ← raw footage drop spot (gitignored — stays private)
├── clients/                  ← per-client work: videos/, finished_videos/, brand-kit/, archive/ (gitignored)
├── blocks/                   ← reusable infographic library (parametrized HyperFrames)
├── hyperframes-student-kit/  ← reference examples + templates (cloned by install.sh, gitignored)
└── hyperframes/              ← engine source, optional reference (gitignored)
```

### `blocks/` — reusable infographic library

Six on-brand, parametrized HyperFrames compositions (1080×1920, navy/gold) you can drop into any
project and re-skin via `data-composition-variables`: `lower-third`, `stat-callout`, `flow-3step`,
`pillars`, `bar-chart`, `cta-card`. Each has an `index.html` + `meta.json`. Render one with
`npx hyperframes render blocks/<name> -o out.mp4`, or override its text/colors with `--variables`.

`blocks/showcase/` stitches ~2.4s of every block into one montage so you can scan the whole
catalog at a glance — rebuild it with `npx hyperframes render blocks/showcase -o showcase.mp4`.
(Rendered `.mp4` previews are gitignored; only the source ships.)

The two clones and all footage/renders are **gitignored** — this repo tracks the studio's config and craft (CLAUDE.md, install.sh, your styles), not gigabytes of video or upstream code.

## House style Erickson OS follows

`CLAUDE.md` is the operating manual — Claude reads it automatically and applies the craft rules learned across real client work: mandatory voice isolation on every final, live (never baked) karaoke captions, ≥1 full-screen infographic per minute on long VSLs vs. over-face cards on short ads, cards at chest level so the speaker's face stays visible, entrance animations on everything. Each client gets a `clients/<client>/brand-kit/` with their palette and reusable graphics.

## AI actors / personas (HeyGen primary + Arcads)

Erickson OS connects to two AI-actor engines via `.mcp.json` (authenticate each with `/mcp` on first use):

- **[HeyGen](https://heygen.com)** (primary — `mcp.heygen.com`): prompt-designed reusable personas, script-to-video, transparent-background output for compositing, consented digital twins. See **[docs/HEYGEN_INTEGRATION.md](docs/HEYGEN_INTEGRATION.md)** for the full setup + the Loom-reader pipeline, and **[docs/RESEARCH_AI_AVATARS.md](docs/RESEARCH_AI_AVATARS.md)** for the verified platform comparison.
- **[Arcads](https://arcads.ai)** (secondary — UGC ads): actor library, hook cloning, competitor ad research. Skills: `media-router`, `clone-hook`, `clone-static-ad`, `spy-competitor-ads`.

## Notes

- Targets **Claude Code**. The `skills` CLI installs universally, so other skill-aware agents (Codex, Cursor, etc.) pick them up too.
- Secrets live in `~/Developer/video-use/.env` (chmod 600), never in this repo.
- See `CLAUDE.md` for the full pipeline guide and skill reference.

---

*Erickson OS AI Video Editor v1.0.0 — built with [Claude Code](https://claude.com/claude-code), [video-use](https://github.com/browser-use/video-use), and [hyperframes](https://github.com/heygen-com/hyperframes).*
