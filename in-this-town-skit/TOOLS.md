# TOOLS.md: command sheet (read this instead of the source)

Studio place: currently the unsaved "Place1"; save it as roblox/InThisTown.rbxl. Tools pick the window with `STUDIO_PLACE=<name part>`.
Studio MCP binary (macOS): /Applications/RobloxStudio.app/Contents/MacOS/StudioMCP (tools/studio.py talks to it).

| Step | Command (from tools/) | Time |
|---|---|---|
| Voice + word times | `../voice/.venv/bin/python ../voice/tts.py <script.txt> <out_dir> --voice af_heart --pitch 1.1 --tempo 1.27 --gap 0.1` | ~1 min |
| Line times → Luau | `.venv/bin/python times.py <ep>` | 1 s |
| Load everything into Studio (after a restart) | `.venv/bin/python load_luau.py core.lua kits.lua place_quad.lua ep01_set.lua ep01_times.lua ep01_frame.lua` then `.venv/bin/python faces_to_studio.py` then luau `_G.ITT.buildQuad(); _G.ITT.ep.build()` | ~1 min |
| Stills sheet | `.venv/bin/python stills.py --lines 1-17 --out <sheet.jpg>` or explicit times | ~3 s/still |
| Render frames (background, Studio visible) | `.venv/bin/python render.py` (resumes; delete frames to re-render) | 1.26 s/frame |
| SFX cues (earshot) | `../sfx/tools/.venv/bin/python make_sfx.py <ep>` | ~1 min |
| Final edit | `npx remotion render src/index.ts Ep01 out/ep01-raw.mp4` then loudnorm (-15 LUFS) | ~3 min |
| Kit search sheet | `.venv/bin/python kit_search.py "<query>"` | 5 s |

Layout facts (the Quad): path along X at z=0 (12 wide); stall row A at z=-16 (faces +Z): ROWING -48, CHESS -24, LAW 0,
ENGINEERING 24, BAKING 48; row B at z=+16 (faces -Z): DEBATING -36, COMMERCE -12, FILM 12, CHOIR 36. Roblox Club table at
(0, 34), hero stands at (0, 37) facing -Z; notice board at x=7; clock tower at (0, 82). Bedroom set at x=500, library at x=-500
(open sides face -Z). Character yaw 0 = facing -Z. Capture viewport 1639x1080, 9:16 crop is the middle 607 px.

## v3 (ep01-v3) commands, from tools/
| Step | Command | Time |
|---|---|---|
| Load v3 modules (after core/kits/place_quad) | `.venv/bin/python load_luau.py v3_world.lua v3_cam.lua v3_cast.lua v3_fx.lua v3_frame.lua` then luau `_G.ITT.v3.buildWorld(); _G.ITT.v3.buildCast(); _G.ITT.v3.setupFrame()` | ~1 min |
| Stills (rolled camera) | `.venv/bin/python shots.py --out sheet.jpg --frames 1.0 2.5 ...` or explicit cams `"cx,cy,cz,lx,ly,lz,fov"` | ~2.3 s/still |
| Render | `.venv/bin/python render_v3.py` (background; resumes) | ~1.3 s/frame, 2463 frames ≈ 53 min |
| Upscale | `.venv/bin/python upscale_v3.py` | ~40 s |
| Sound | `../sfx/tools/.venv/bin/python mix_v3.py` | ~80 s |
| Edit | `npx remotion render src/index.ts Ep01v3 out/ep01-v3.mp4 --crf 14` | ~5 min |

v3 facts: the capture is rolled 90° (Studio's screen_capture caps height at 1080). That gives 974x1731 native 9:16. Studio stays in Edit mode.
Reloading v3_frame.lua resets its local state. The first frame after a load parks everyone, and props live in V3.PROPS.
Interior sets (LibraryInside, Courtroom, Baseplate) are parented into workspace only while their shot is on screen.
