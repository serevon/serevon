# RFC-0002: Brand mark and organization page

- **Status:** accepted (2026-12-22)
- **Date:** 2026-12-22
- **Author:** Mushfikur Rahman (@Mushfikur007)
- **Owner:** Mushfikur Rahman (@Mushfikur007)
- **Area:** Brand
- **Sources:** #19: the brand issue this RFC answers. `TRADEMARKS.md`: the policy that protects the name and mark. `ziex-dev/branding`: the layout this copies.

## Problem

SEREVON has a name but no mark. The GitHub organization shows a placeholder avatar and GitHub's setup checklist, and the repository has no banner. The first visitors judge the project by that page.

## Goals

- One mark that says "audiophile" to people who know audio, and stays readable at 16 px.
- An organization page laid out like Ziex's: avatar, banner, one-line description, links, pinned repositories.
- Every brand file generated from one script, so any size or colour can be rebuilt exactly.

## Non-goals

- The mascot. It needs an illustrator; a later RFC briefs one.
- The macOS app icon (`.icns` with its size set). It follows this mark when the app ships (#18).
- A website. GitHub is the home page until the project has a domain.

## Shape

### The mark: the DSD S

A capital S filled only with vertical lines. The lines are the output of a first-order 1-bit sigma-delta modulator, the method DSD uses to encode sound: nearly solid on the left, thinning out to the right. The S is the window the pulse stream shows through.

- **Letter:** two matched elliptical bowls, each 224 × 164 units, with a stroke 104 units wide, on a 512-unit square.
- **Terminals:** cut straight up and down (at x 352 and x 160), on the same vertical grid as the pulses.
- **Pulses:** 4-unit columns from x 48 to 464; input signal `0.60 + 0.32 · sin(2π · (x − 48) / 416)`; a column is drawn when the modulator outputs 1.
- **Colours:** bone `#F2EDE4` and black `#111111`, and nothing else.
  - **Bone on black:** the primary version, for dark backgrounds and the avatar.
  - **Black on bone:** for light backgrounds.

### Wordmark

"SEREVON" in capitals, widely spaced, set in an open-licence (SIL OFL) typeface and converted to outlines so it renders the same everywhere. The typeface is picked from samples before the banner is built.

### Organization page

- **Avatar:** the bone-on-black mark as a 1024 px PNG. GitHub's API cannot set an organization avatar, so the maintainer uploads it in the organization settings.
- **Description:** "A native macOS music player for people who own their music and care how it sounds."
- **`serevon/.github`:** `profile/README.md` with the banner, the description, and links to the RFC, the project board, CONTRIBUTING.md and Discussions.
- **`serevon/branding`:** the generator script, every generated file, and a README listing them, as Ziex does.
- **Banner:** 1100 × 275, the mark beside the wordmark and the description. An animated version scrolls the pulse stream through the S.
- **Pinned repositories:** serevon, branding. Pinning is set in the organization page by the maintainer.

## Contracts

| File | Rule |
|---|---|
| `tools/mark.py` | The only source of the mark. Pure Python standard library; same output on every run. |
| `serevon-mark-bone-on-black.svg`, `serevon-mark-black-on-bone.svg` | The mark on its square. |
| `serevon-mark-bone.svg`, `serevon-mark-black.svg` | The mark alone, transparent background. |
| `serevon-avatar-1024.png` | The organization avatar. |
| `banner.svg`, `banner-animated.svg` | The banner, static and animated. |

The brand files are not covered by GPL-3.0. `TRADEMARKS.md` governs their use, and the branding README says so.

## Scope

- In: the mark, the wordmark, the banner, the `branding` and `.github` repositories, the organization description.
- Out: mascot, app icon, website, merchandise.

## Build order

1. Wordmark typeface samples; the maintainer picks one.
2. `serevon/branding`: generator, mark files, avatar PNG, banners, README.
3. `serevon/.github`: profile README.
4. Organization description through the API. The maintainer uploads the avatar and pins the repositories.
5. Close #19 with the evidence.
