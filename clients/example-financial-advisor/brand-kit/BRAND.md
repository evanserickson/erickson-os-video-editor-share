# Example Client — "Sterling Wealth Partners" (FICTIONAL financial advisor)

> This is a fully fictional example client so you can see how Erickson OS
> organizes brand + projects. Copy this folder to `clients/<your-client>/`
> and replace everything.

## 1. Palette

| Role | Hex | Use |
|---|---|---|
| Teal (primary) | `#0E6E7B` | card fills, full-page backdrops, CTA band |
| Navy (secondary) | `#0E2A47` | text on gold, deep accents |
| Gold | `#C8A24B` | labels, karaoke highlight, CTA pill |
| Cream | `#F5F1E8` | pop-up card fills, light copy |

In compositions: `:root { --teal:#0e6e7b; --navy:#0e2a47; --gold:#c8a24b; --cream:#f5f1e8; }`

## 2. Fonts (macOS system)
- Display: Didot (serif) · Labels/captions: Avenir Next
- Captions ~60–66px bold, karaoke word-highlight in gold

## 3. House rules for this niche
- Short ads (30–60s): graphics stay over-face at chest level; 1–3 per ad
- Long VSLs: ≥1 full-screen infographic per minute, a few seconds each
- Voice isolation mandatory on every final; no music bed unless asked
- Closing CTA: label band + gold pill ("CLICK BELOW"), chest level

## 4. Reusable graphics
See `toolkit/infographics/` — copy-paste CSS+HTML+GSAP snippets
(full-screen chip reveals, stat cards, CTA band+pill, $$$ leak badge).
