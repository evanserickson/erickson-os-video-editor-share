# Erickson OS — AI Video Editor

**v1.2.0 — share edition**

You drop in a talking video. Claude cuts the "ums," cleans the voice, and adds captions and graphics. You get a finished video.

Made by Evan Erickson. Free for Erickson Academy members and anyone else. Questions? Bring them to the Saturday Q&A.

## What you need

A Mac. Windows and Linux come later.

- A **paid Claude plan**: Pro, Max, Team, or Enterprise. The free plan cannot run Claude Code. [Plans](https://code.claude.com/docs/en/setup).
- An **ElevenLabs key** so Claude can hear the words. Make one here: [API keys](https://elevenlabs.io/app/settings/api-keys). Turn on **Speech to Text**.

Claude installs the rest: Xcode tools, Homebrew, nvm, and Node 22.

## Install

### 1. Get Claude on the Mac

Press `Command + Space`. Type `Terminal`. Press Return.

Paste this and press Return:

```bash
curl -fsSL https://claude.ai/install.sh | bash
```

Quit Terminal. Open it again. Type:

```bash
claude
```

A browser window opens. Sign in with your paid plan. When you see the Claude prompt, you are in.

### 2. Let Claude do the hard part

Copy this and paste it to Claude:

```
Set up Erickson OS on this Mac. Go one step at a time. Stop and tell me when I need to click or type my password.

1. Install Xcode Command Line Tools with: xcode-select --install
   I will click Install. Done when: xcode-select -p
   prints /Library/Developer/CommandLineTools

2. Install Homebrew with:
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   Then put brew on my PATH (Apple Silicon uses /opt/homebrew, Intel uses /usr/local).
   Done when: brew --version
   prints a version. Have me quit Terminal and open it again.

3. Install nvm and Node 22:
   curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.41.0/install.sh | bash
   export NVM_DIR="$HOME/.nvm"
   . "$NVM_DIR/nvm.sh"
   nvm install 22
   nvm alias default 22
   Done when: node -v
   prints v22. Have me quit Terminal and open it again, then check node -v again.

4. Download the project:
   git clone https://github.com/evanserickson/erickson-os-video-editor-share.git
   cd erickson-os-video-editor-share

5. Run ./install.sh and wait until it says Done.

6. Stop. Tell me to put my ElevenLabs key in ~/Developer/video-use/.env
   The key stays out of this repo. Never commit it.
```

You click **Install**, type your Mac password (the letters stay hidden), and wait. Claude does the typing.

### 3. Put the key in the right place

The key lives in a file outside this project: `~/Developer/video-use/.env`

In Terminal:

```bash
open -e ~/Developer/video-use/.env
```

Make this line your real key. No quotes. No spaces around the `=`.

```bash
ELEVENLABS_API_KEY=paste-your-key-here
```

Save and close. If that file is missing, tell Claude to run `./install.sh` again, then open it.

### 4. Make a video

```bash
cd erickson-os-video-editor-share
claude
```

Drop your video in the `inbox` folder. Say: "edit the video in inbox/".

## Edit a video

1. Drop the raw video in `inbox/`.
2. Tell Claude what you want. Example: "edit inbox/my-video.mp4 into a 30-second vertical ad with captions and a call to action."
3. Claude explains the cut. You say yes.
4. A draft opens in QuickTime. Say what to change ("at 0:14, move the card down").
5. When you love it, the finished file is in `clients/<client>/finished_videos/`.

`clients/example-financial-advisor/` is a fake sample ("Sterling Wealth Partners"). Copy that folder and write your own colors and words. Your real client folders stay on your Mac.

## Troubleshooting

Paste the error to Claude and say "fix this." These three are the usual ones:

**A window asked to install developer tools, or `git` is missing.**
Click Install and wait. If no window appeared, tell Claude to run `xcode-select --install`.

**`brew: command not found`.**
Quit Terminal, open a new window, and ask Claude to add Homebrew to your PATH again. `brew --version` should print a version.

**The video will not transcribe, or the ElevenLabs key is missing.**
Open `~/Developer/video-use/.env`. The line `ELEVENLABS_API_KEY=` needs your real key, and that key needs Speech to Text turned on. Save. Quit Claude. Open Claude again from this folder. Keep the key out of the chat.

## What `./install.sh` does

1. Loads Homebrew and nvm, checks Xcode Command Line Tools and Node 22, then installs ffmpeg, uv, yt-dlp, and Google Chrome if they are missing. If Node 22 is missing and nvm is installed, it runs `nvm install 22`.
2. Clones the hyperframes example projects into `hyperframes-student-kit/` (local only, not committed).
3. Clones [video-use](https://github.com/browser-use/video-use) to `~/Developer/video-use` and links it as a Claude skill.
4. Installs the [hyperframes](https://github.com/heygen-com/hyperframes) skills.
5. Creates `~/Developer/video-use/.env` if you do not already have a key there.
6. Runs `npx hyperframes doctor`.

Running it again updates those tools instead of starting over.

## Layout

```
erickson-os-video-editor-share/
├── README.md
├── LICENSE
├── CLAUDE.md                 ← studio guide Claude Code loads
├── install.sh                ← one-shot bootstrap
├── .env.example              ← empty template; the real key is NOT here
├── toolkit/                  ← transcribe, cut, voice, captions
├── inbox/                    ← drop raw footage here (stays on your Mac)
├── clients/                  ← your projects (stays on your Mac, except the example)
├── blocks/                   ← reusable motion-graphics blocks
└── hyperframes-student-kit/  ← examples, downloaded by install.sh
```

## License

[MIT](LICENSE). Copyright 2026 Evan Erickson.
