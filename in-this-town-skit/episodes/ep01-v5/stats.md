# ep01 v5 (46 s, calmer cut): production stats

Changes from v4: the opening starts just above the Clock Tower, the club intro is read more slowly with pauses, there are 12 long shots instead of 19, the sound is softer (41 cues instead of 76, no cut whooshes), and captions show 2–4 words at a time, straight, fixed just below centre.

Go at 18:14, final at 18:30 NZDT: **~16 min end to end.**

| Stage | Time |
|---|---|
| Voice (tempo 1.20 + pause markers) | 0.7 min (43.5 s of voice) |
| Shots + 3 stills passes | ~6 min |
| Live recording (7 segments) | 3.5 min |
| Clips → 1,380 frames | 0.6 min |
| Sound mix | 0.1 min (-14.2 LUFS) |
| Edit + encode (master, phone, preview) | 2.4 min |

## Output
`out/ep01-v5.mp4` (190 MB, 1080x1920, 46.0 s), `out/ep01-v5-phone.mp4` (71 MB), `out/ep01-v5-preview.mp4` (17 MB, 720p).

## Next time
1. A camera collision check would have caught the tent and banner hits before the stills passes (~3 min).
2. `move()` takes `fov1, fov2, ease`. A missing fov silently passes `ease` as the fov, so check arguments in the shot helpers.
3. Re-time camera keyframes from words.json automatically, so beats like Rowing/Chess/Law/desserts line up first time.
