# Your Setup TODO — keys & accounts to change

Welcome to Erickson OS. Everything in this repo is ready to run — you just need
your OWN accounts/keys (none are included, obviously). Check these off:

## Must do (to edit your first video)
- [ ] **Claude Code** installed + signed in with YOUR Claude subscription
      (Pro $20/mo works; Max if you edit daily) — claude.com/claude-code
- [ ] **ElevenLabs API key** (free tier fine to start) — elevenlabs.io →
      Settings → API Keys → needs *Speech to Text* permission.
      `npm run setup` prompts for it and stores it at `~/Developer/video-use/.env`
      (chmod 600, never in the repo).
- [ ] Run `npm run setup`, then **restart Claude Code** in this folder
- [ ] Review flow: Claude opens rendered drafts in QuickTime — you just watch and give notes (`npm start`'s browser studio at localhost:3002 is optional/legacy)
- [ ] Sanity check: `npx hyperframes doctor`

## Rename / make yours
- [ ] Copy `clients/example-financial-advisor/` → `clients/<your-client>/` and
      rewrite `brand-kit/BRAND.md` (palette hexes, fonts, CTA wording).
      The example client "Sterling Wealth Partners" is entirely fictional.
- [ ] `package.json` name/description if you want
- [ ] `install.sh` clone URL — already the public share repo; change it only if you fork

## Optional (AI avatars / personas)
- [ ] **HeyGen** account (~$29/mo Creator for custom personas) → in Claude Code
      run `/mcp` → connect `heygen` (OAuth). API key optional for automation:
      app → Settings → API → store as HEYGEN_API_KEY in `~/Developer/video-use/.env`.
- [ ] **Arcads** account (UGC-style AI actor ads) → `/mcp` → connect `arcads`.
- [ ] Read `docs/HEYGEN_INTEGRATION.md` + `docs/RESEARCH_AI_AVATARS.md`.

## Never commit
API keys, client footage, or client scripts. `.gitignore` already blocks media,
`.env`, and `clients/` contents — keep it that way.
