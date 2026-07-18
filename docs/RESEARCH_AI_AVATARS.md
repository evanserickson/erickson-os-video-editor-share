# Research: Best AI Avatar / AI Actor Platform (2026-07-02)

*Deep-research run: 103 agents, ~15 primary sources, every claim 3-vote adversarially
verified. Question: best platform for realistic UGC-style talking-head persona videos,
integrated programmatically into Erickson OS (Claude Code + MCP + ElevenLabs).*

## Verdict

**Standardize on HeyGen (primary) + Arcads (UGC-ads secondary).**
Creatify and Captions/Mirage are the credible fallbacks. Runway, Veo 3, Sora, Kling,
Hedra, and D-ID produced **zero verified claims** for the persona/spokesperson use case
in this pass — they're general video-gen models, not spokesperson platforms.

## Ranked findings (confidence = what survived adversarial verification)

1. **HeyGen** — HIGH
   - Only platform with a verified **official Claude Code MCP** (`mcp.heygen.com`);
     exposes account's custom avatars, voices, brand kit (~11 avatar tools, 5 voice tools).
   - API is prepaid PAYG, **no subscription**: photo avatar $0.05/sec, digital twin
     $0.0667/sec → **~$1.50–2.00 / 30s**, $3–4 / 60s (720p/1080p). $5 min top-up,
     credits expire 12 mo. API-key auth = higher concurrency.
   - Consent-gated real-person cloning: **Avatar V** from a 15-second webcam clip
     (claims 175+ languages, micro-expressions); **Avatar IV** twin from a continuous
     2–5 min 1080p/30fps recording. Live consent video mandatory.
   - Caveats: realism specs are vendor claims; 2026 reviews note hand-gesture and
     long-take repetition weaknesses; custom avatars need ~$29/mo Creator plan.
2. **Arcads** — MEDIUM (already integrated)
   - UGC-ad specialist: custom AI actors (hold product, wear brand clothing), AI Video
     API + Lip Sync API (external-api.arcads.ai/docs), our MCP already connected.
   - Caveat: custom-actor creation reportedly gated to a premium tier (third-party
     reviews cite ~$2–5K/mo) far above the ~$77–110 entry plans; some marketing claims
     (library size, entry price) didn't fully verify.
3. **Creatify** — HIGH
   - Documented public API: avatar video gen, custom avatar creation, voice cloning,
     URL-to-video. **1,500+ UGC avatars**, Aurora model (also on fal.ai/Runware,
     ~1 credit/sec). Best API-first alternative.
4. **Captions / Mirage** — MEDIUM
   - Realism differentiator: Mirage generates voice + face + body as **one unified
     performance** (not lip-sync onto a rig). Up to 30 reusable "AI Twins" from a
     selfie (paid plans). The "doesn't look AI" dark horse — worth A/B tests.
5. **Synthesia** — HIGH
   - Personal avatar from one photo or 1–5 min video + voice clone, but **mandatory
     live on-camera consent verification** (read an on-screen passcode; can't be
     uploaded/bypassed). Most consent-rigorous; no fictional-persona path; extra
     friction for our use case.

## Compliance (verified, current 2026-06)

- **TikTok** requires AI disclosure for synthetic faces/digital humans (toggle, label,
  or watermark). Labeled content is **not demoted for the label alone**. Hard bans:
  AI personas impersonating professionals (doctors/professors) and news-broadcast or
  expert-lecture framings for product efficacy claims.

## Sources (primary)

- heygen.com/model-context-protocol · developers.heygen.com/mcp/overview ·
  developers.heygen.com/docs/pricing · heygen.com/avatars/avatar-v · HeyGen help docs
  (Avatar IV, consent recording)
- arcads.ai/features/ai-actors · external-api.arcads.ai/docs · Arcads intercom API docs
- creatify.ai/api · docs.creatify.ai (Aurora)
- captions.ai/features/generate-ai-avatars · captions.ai AI-Twin docs · TechCrunch
  (Mirage, 2025-09)
- synthesia.io/features/avatars · Synthesia help (13603121, 9453224)
- TikTok: seller-us.tiktok.com AI policy (knowledge 491489038501663) ·
  tiktok.com/tns-inapp/pages/ai-generated-content · TikTok newsroom AI labels

*Full verified claim set with vote tallies lives in the deep-research run output
(session archive). Re-run the research before big spend decisions — this market moves
monthly.*
