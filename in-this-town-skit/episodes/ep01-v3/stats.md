# ep01 v3: production stats

The machine-readable log is `stats.jsonl`, one line per step. Times are NZDT on 28 Nov 2026.

## Timeline (wall clock, about 1 h 36 min from brief to final MP4)
| Step | Time | Notes |
|---|---|---|
| Read toolkit + skill | 3 min | ~1,500 lines of source read |
| Capture resolution test | 3 min | screen_capture is capped at 1080 px tall. Rolling the camera 90° gives **974x1731 native** (v1: 607x1080). |
| Script + voice | 2 min | Kokoro + whisper, 51 s, 81.4 s of voice, 304 words, 3.74 w/s, 290/304 words matched |
| AI meshes (4, async) | ~4 min in parallel | Sky Tower, Clock Tower, pōhutukawa, double-decker bus: all kept. Requested sizes were ignored (max ~90 studs), so they were rescaled. |
| Kits | ~8 min | 21 Creator Store models + 2 prop packs, all scripts stripped. 1 asset not authorised. 8 loaded but unused. |
| Catalog search (accessories) | ~5 min | Rate-limited after ~10 queries. Ended with ~25 accessory IDs; hi-vis and aprons were drawn instead. |
| World build | 2.5 min | 45,125 instances in one call |
| Cast | 1.5 min | 50 characters + 140 crowd + 60 visitors, 1 rebuild (hard hat covered the face) |
| FX + 41-shot frame function | ~7 min writing | |
| Stills passes | ~10 min | 6 sheets, 103 stills at ~2.3 s each. Found 12 framing bugs. |
| Water fix | ~4 min | Terrain water doesn't overwrite sand |
| Render | **48 min** | 2,462 frames at 1.18 s/frame, 0 blank, 0 failures |
| Opening re-render | 2.5 min | 114 frames; the fly-by clipped a tower |
| Audio | ~11 min | 176 cues: earshot (65 sounds, 0.8–3.3 s each) + sfx-skill (6 designs, 5.5 s). Music bed is a numpy synth. Mix in 81 s. |
| Edit + encode | ~4 min | Remotion 60 s per render ×2, phone copy 45 s |

## Output
- `out/ep01-v3.mp4`: 1080x1920, 30 fps, H.264 ~23.3 Mb/s, 82.07 s, 242 MB, -14.1 LUFS
- `out/ep01-v3-phone.mp4`: CRF 20 + faststart, 97 MB
- Loudness: voice -16.4, music bed -18.9, final mix -14.1 LUFS integrated
- Studio place: `roblox/UoARobloxClub_v3.rbxl`

## Render per shot
2,462 frames total; seconds per frame ranged 1.06–1.41 (slowest while the audio mix ran in parallel). Crowd shots on the Quad cost more than interiors. Per-shot frames and estimated times are in `stats.jsonl` (step "render full", `per_shot`).

## What wasted time
1. **Renderer is the bottleneck and blocks Studio**: 48 min, during which no Studio work was possible.
2. **Framing bugs found only on stills sheets**: 3 passes (~10 min), plus a fly-by that clipped a tower and was only seen after the render started (2.5 min re-render).
3. **Accessory catalog search**: rate limits and an unsupported filter cost ~5 min.
4. **Kits loaded but not used**: 8 of 21 (~2 min), plus one asset not authorised.
5. **Terrain water quirk and module-reload state loss**: ~7 min combined.

## Next time
1. **Render: ~48 min lost to Studio blocking.** Fix: run a second Studio instance (a copy of the saved .rbxl) and split the frame range across both with `render_v3.py --start/--end`. Also skip the quad crowd (`quadLife`) in shots where the Quad isn't visible. Expect about half the time.
2. **Camera paths through geometry: ~13 min lost** (stills passes + re-render). Fix: add an automatic check that raycasts each frame's camera position and the segment to its look target against non-character parts, and lists every hit before stills are taken. Sample every 0.25 s; it takes seconds.
3. **Native 1920 instead of a 1.11x upscale: quality, not time.** Fix: grant the Claude app Accessibility + Screen Recording so I can shrink the Studio viewport to ≥16:9 landscape. The rolled capture then comes out at a full 1080x1920 native.
4. **Accessories: ~5 min lost.** Fix: keep a tested list of R6-safe accessory IDs (hair, hats, glasses, ties) in `roblox/kits/accessories.json` and reuse it. Draw club outfits on torso SurfaceGuis as v3 did.
5. **Kits: ~4 min lost.** Fix: save the kept kits once with the place (they are now in ServerStorage.Kits of `UoARobloxClub_v3.rbxl`). Next episode, open the saved place instead of loading kits. That also avoids the water, module-state and unsaved-place problems.
