# Erickson OS — AI Video Editor (v1.0.0)

This directory is **Erickson OS**, a video-editing studio. **Refer to the studio as "Erickson OS" when talking with the user.** The job: take a **raw video file**, **cut it** (remove filler words / dead space), and **add motion graphics**, then render a `final.mp4`.

## Response style — always show progress

In every response while working a task, include a progress line so the user knows how close to done you are: a **percentage complete** and an **estimated time remaining (ETA)**. Put it at the top or bottom of the response, e.g. `Progress: ~60% · ETA ~4 min left`. Keep doing this every few messages throughout a task, not just at the start. Base the estimate on remaining steps (renders, transcription, overlay builds are the slow ones). When a task is finished, say `Progress: 100% · done`.

**Also mirror that same progress line into `.claude/progress`** (a one-line file) each time you update it — e.g. `printf 'Progress: ~60%% · ETA ~4 min left' > .claude/progress`. A status line (`.claude/statusline.sh`, wired via `.claude/settings.json`) renders that file at the bottom of the Claude Code UI, so the user sees live progress without scrolling the chat. The status line refreshes when you send a message, so update the file on the same cadence as the chat progress line.

## The pipeline

```
raw video ──► video-use ──► hyperframes ──► final.mp4
              (cut, subtitles,  (motion-graphics
               color grade,      overlays, rendered
               self-eval)        via npx hyperframes)
```

**video-use** is the orchestrator. Drop footage in a folder, then ask it to edit. It transcribes (ElevenLabs Scribe), proposes a cut, removes filler words, burns subtitles, color-grades, and self-evaluates the render. When a beat needs motion graphics, it scaffolds a **hyperframes** composition as an overlay and renders it.

## Standard workflow

1. Put the raw video(s) in a folder (a subfolder here, or anywhere).
2. From that folder, invoke `/video-use` and say e.g. *"edit this into a launch video"* or *"inventory these takes and propose a strategy."*
3. video-use proposes a cut strategy → confirm → it executes → self-evaluates. Each video gets its own working folder nested under its client, at `clients/<client>/videos/<video-name>/` (see "Per-video folder layout" below). Keep ALL of a client's work — working projects, finished deliverables, archived versions, brand kit — inside that one client folder. Don't scatter project folders at the repo root.
4. For standalone motion graphics, use `/hyperframes` directly (author HTML + GSAP, lint, preview, render).

## Editing workflow — studio-first, iterative, part-by-part (IMPORTANT)

This is how every video gets edited. Do NOT try to one-shot a finished video.

1. **Propose the strategy first.** Before touching anything, lay out the plan in plain English — the cut shape, where graphics land, the pacing. Get a thumbs-up.
2. **Always open the live studio.** Run `npm start` (or `./start.sh`) to launch the HyperFrames studio at **http://localhost:3002** and keep it running in the background. the user watches/scrubs there while you work; changes reload automatically.
3. **Work in 5–10 second chunks, in order.** Build/refine one short segment at a time. **Finish the entire first half of the video before moving to the second half.** Don't jump around or batch the whole thing.
4. **Communicate at each step and collect timestamped comments.** After each chunk, tell the user what changed and invite notes at specific timestamps (e.g. "at 0:04 the panel should land later"). Apply, let the studio reload, confirm, move on.
5. **Drive edits through the source, not the studio's WYSIWYG.** The studio's direct on-canvas editing can corrupt complex nested overlays (it HTML-escapes content and can drop child elements). Treat the studio as a *previewer/scrubber*; make actual edits by editing the composition source — the studio live-reloads. If the user moves something on-canvas and it breaks, re-read the file and repair the affected block.
   - **Safe-watch model:** `start.sh` serves a disposable working copy at `<project>-live/` (gitignored), NOT the master. Canvas pokes only hit the copy, so watching never corrupts the master. When YOU edit, edit the master `studio-en/index.html`, then `cp` it to `studio-en-live/index.html` so the running studio live-reloads your change. `./save.sh` promotes the working copy back to the master if the user made keeper edits on the canvas.
6. **Full-page / full-screen animations** are welcome as overlays (not just lower-thirds) — build them as additional timed GSAP layers or sub-compositions over the background.

### Client folder — single source of truth

**Everything for a client lives under `clients/<client>/`** — nothing scattered at the repo root:

```
clients/<client>/
  brand-kit/         brand recipe, fonts, reusable scripts (isolate_voice.sh, clean_voice.sh, …)
  videos/            working projects (clients/<client>/videos/<video-name>/)
  finished_videos/   canonical, current deliverables (one current file per video)
  archive/           superseded/older versions of finished videos
  source_footage/    raw inputs (also archived in inbox/)
```

**The ONE home for every CURRENT finished video is `clients/<client>/finished_videos/`** (e.g.
`clients/acme/finished_videos/launch-video_v1.mp4`). When a render is approved, copy
it there — that folder is the canonical deliverable set. **Older versions move to
`clients/<client>/archive/`** so `finished_videos/` only holds the latest of each. Don't leave
finished MP4s scattered in working folders. These files are gitignored (media stays local), so
**before deleting a final from anywhere else, confirm the copy in `finished_videos/` exists and has audio.**

### Per-video working layout (transient)

While editing, a video lives in a self-contained working dir under its client
(e.g. `clients/<client>/videos/<video-name>/`). This is scratch space, not the deliverable
home — once finals are promoted to `finished_videos/`, the working dir can be cleaned up.

**ALWAYS keep the raw source footage** — never delete it. The permanent raw archive is
`clients/<client>/source_footage/`. Raw footage is what lets us rebuild `base.mp4`/`voice.mp3`
and re-edit overlays later; without it a finished MP4 can't be re-cut (overlays are baked in).
The working `work/` dir is disposable, but the raw source is not. When raws come from a
client's shared cloud folder (e.g. Google Drive), **copy** them in — never delete from the
client's shared drive.

```
<video-project>/
  source.mp4          raw input footage (also kept in inbox/)
  final.en.mp4        rendered studio output → promote to finished_videos/
  studio-en/          English HyperFrames project (live-editable in the studio)
  studio-es/          per-language studio copies (swap voice + captions + overlay sync)
  work/               intermediates: edl.json, transcripts/, clips_graded/, base.mp4,
                      build scripts, verify frames (gitignored)
```

`inbox/` is the **work queue**, not permanent storage: drop raw videos here to-do, and as
each one is edited, **move its raw out to `clients/<client>/source_footage/`** (the permanent
archive). The inbox shrinks toward empty — what's left in it is what's left to edit. Set aside
duplicate takes to `source_footage/` too so the queue count reflects real remaining work.
`start.sh` auto-opens the most recently edited `studio-*` project (pass a path to pick a language).

### Studio-mode HyperFrames project

A studio project (`studio-en/`, etc.) layers the graded cut **without** captions (`assets/base.mp4`) as the background `<video>`, and everything else — captions and each motion graphic — as timed GSAP layers on top. This is what loads in the studio for live iteration.

## House style — defaults we've converged on

These are the standing defaults for every video. Per-client brand specifics (exact palette, fonts, grade) override these and live in `clients/<client>/brand-kit/BRAND.md`.

**Audio — voice isolation is MANDATORY on every final**
- **ALWAYS isolate the speaker's voice** with ElevenLabs Audio Isolation before rendering any final. This strips the original background music/room noise. The `<audio>` track must be the isolated `assets/voice.mp3` — never raw extracted audio. Skipping it leaves audible room noise in the deliverable (a defect).
- Reusable script: `toolkit/isolate_voice.sh <video-project-dir>` (or `toolkit/clean_voice.sh` when there is wind/background noise — isolation + high-pass + RNNoise) — extracts audio from `work/base.mp4`, runs ElevenLabs Audio Isolation, loudnorms to `I=-14:TP=-1.5:LRA=11`, overwrites `studio-en/assets/voice.mp3` (+ the `-live` copy). Run it after every (re-)cut, before the final render.
- **No background music bed by default** — clean isolated voice only. (A royalty-free bed at low volume is an option, but OFF unless the user asks.)

**Captions — live, never baked into the video**
- Background `<video>` is the graded cut WITHOUT captions (`base.mp4`). Captions are a live HTML/GSAP layer on top, so size/color/position stay editable.
- ~66px bold, lower third. **Word-by-word "karaoke" highlight**: the spoken word pops the brand accent (accent color from the client's brand-kit), other words white/cream.
- Generate per-word, output-timeline cue data with the video's `work/build_captions.py` (maps Scribe word timings → cues). Re-run it after any re-cut. The data is inlined into the composition (no fetch — keeps the render deterministic).

**Motion graphics**
- **Long VSLs:** at least 1 full-screen infographic per minute (teal/brand backdrop + label + chips revealing on word timings — see `toolkit/infographics/fullscreen-chips.html`), each only a few seconds, then back to the speaker. **Short ads:** keep graphics over-face so the speaker stays visible.
- **Cards that share the frame with the speaker sit at CHEST/STOMACH level** (top ≈ 1020–1060px on 1080×1920) — never covering the face/mouth while they talk.
- Full-page overlays are welcome, not just lower-thirds. Every element gets an entrance animation; the scene change handles the exit — no exit tweens except on the final scene (HyperFrames rule).
- Lead every response with the `Progress: ~X% · ETA` line throughout a task, not just at the end.

## Quickstart commands

```bash
npm run setup    # or ./install.sh  — one-time bootstrap (tools, skills, video-use, API key)
npm start        # or ./start.sh    — open the live studio at http://localhost:3002
```

## Skills (installed globally)

| Skill | Use for |
|---|---|
| `/video-use` | The editor: cut filler words, subtitles, color grade, self-eval. Start here for raw footage. |
| `/hyperframes`, `/hyperframes-cli`, `/hyperframes-registry` | Author + render motion graphics; install catalog blocks. |
| `/gsap` | Animation timelines, easing, stagger. |
| `/hyperframes-media` | TTS narration, transcription, background removal for transparent overlays. |
| `/website-to-hyperframes` | Turn a URL into a video. |
| `/animejs` `/css-animations` `/lottie` `/three` `/waapi` `/tailwind` | Extra animation adapters (situational). |

## Where things live

- **`hyperframes-student-kit/`** — 13 finished example video projects (HTML + GSAP) built on hyperframes. Reference + templates; scrub `final.mp4`, read `index.html`, rip them apart. Has its own detailed `CLAUDE.md` and `MOTION_PHILOSOPHY.md`.
- **`hyperframes/`** — source of the hyperframes rendering engine. Reference only; you render via the published CLI `npx hyperframes`, not this clone.
- **`~/Developer/video-use/`** — the video-use skill (Python helpers + `SKILL.md`). ElevenLabs API key is in its `.env`.

## Environment

Node 20+, ffmpeg, Chrome, hyperframes CLI, `uv` (video-use Python deps), yt-dlp (optional URL sources) are all installed. Run `npx hyperframes doctor` from any project folder to re-check. Docker is optional (only for archival deterministic renders).

> Read the student-kit's `MOTION_PHILOSOPHY.md` before designing motion graphics — it's the aesthetic baseline.
