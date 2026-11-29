# ep01 v4 (40 s recruitment ad): production stats

The machine-readable log is `stats.jsonl`. Times are NZDT on 29 Nov 2026. The go came at 17:33; the final MP4 was ready at 18:00, so **~27 min from go to final** (v3 took ~1 h 35 min).

## Time per stage
| Stage | Time | Notes |
|---|---|---|
| Voice | 0.7 min | 37.85 s, 155 words, 4.09 w/s (voiced twice: draft wording, then the approved wording) |
| New sets | 1 min | forest camp (night, campfire), garden (48 growing plants), game-night screen: 1,072 instances |
| Shots + stills | ~8 min | 19 shots built on v3 helpers, 3 stills passes (40 stills) |
| **Live recording** | **3.1 min** | 6 segments × ~26 s at 1/3.5 speed; playtest start 8 s, client setup (modules + faces) 22 s |
| Fixes + re-records | ~7 min | far-away sets didn't stream to the playtest client; forest orbit clipped a character |
| Clips → frames | 0.6 min | 1,215 frames at 1080x1920 |
| Sound | 0.2 min | 76 cues (earshot 38 sounds + 2 sfx-skill designs), music bed, -14.2 LUFS |
| Edit + encode | 2 min | Remotion 70 s + phone copy 45 s |

## Live-recording numbers
- Studio full screen with the ribbon collapsed: game view 1506x770, so recordings are 1504x768 and **768x1365 native** portrait, upscaled 1.41× (frame by frame gives 974x1731).
- The playtest engine ran at ~15 fps. At 1/3.5 speed that's **~53 recorded frames per second of story**, resampled to 30 fps.
- video_capture clips cap at ~30 s, so segments must stay ≤ ~7 s of story at 1/3.5 speed.
- Compared with a frame-by-frame render of the same 40.5 s (~1,215 frames × 1.2 s ≈ 24 min): **~3 min, about 8× faster**.

## Output
- `out/ep01-v4.mp4`: 1080x1920, 30 fps, 40.5 s, 158 MB, -14.2 LUFS
- `out/ep01-v4-phone.mp4`: 59 MB
- The end card is its own layer (`JoinCard` in `src/Ep01v4.tsx`). To swap in a handle or link, change the text and re-run the Remotion render (~1 min).

## Next time
1. **Set the playtest switches before the first recording (~7 min lost).** `Workspace.StreamingEnabled = false` and `FallenPartsDestroyHeight = -50000`, otherwise far sets are blank. Now built into `tools/live_record.py`.
2. **Check camera collisions automatically (~3 min lost).** The forest orbit went through a seated character, and stills only sample a few moments. Run a raycast pass over every frame's camera before recording.
3. **Keep segments ≤ 7 s of story (~2 min lost).** Recordings cap at ~30 s; longer segments got cut off and one stop call timed out.
4. **Use a bigger game view for sharpness (quality, not time).** An external monitor or a taller Studio view would bring the recording up to native 1080 wide.
5. **Save the place under a new name (~1 min).** save_place can only overwrite the open file. Do File > Save As for each new version, so the MCP save never touches the previous episode's place.
