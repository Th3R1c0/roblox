# In This Town: UoA Roblox Club skits

Vertical (1080x1920, 30 fps) narrated Roblox story shorts for the UoA Roblox Club, a student club at the University of Auckland.
Built with Roblox Studio (driven over its MCP server), Python tools, and Remotion for the edit.

The current episode is **ep01 v3**, "Whatever club you join, you slowly turn into it". The videos are attached to the GitHub Release `ep01-v3`, not committed.

## How v3 is made
1. **Script and voice**: `episodes/ep01-v3/script.txt` → `voice/tts.py` (Kokoro TTS + faster-whisper word times).
2. **World, cast and shots in Studio** (`roblox/luau/`): `v3_world.lua` builds Auckland (CBD, Sky Tower, harbour, Rangitoto, Albert Park), the Clock Tower and the Quad on Clubs Expo day, Kate Edger, the General Library, Symonds Street (drive on the left, NZ signals, buses) and the interior sets. `v3_cast.lua` builds 50 R6 characters dressed by club, plus a converted crowd. `v3_fx.lua` holds deterministic particles, camera shake (a port of Sleitnick/RbxCameraShaker, MIT) and zoom punches. `v3_frame.lua` sets up all 41 shots as a pure function of time.
3. **Render**: `tools/render_v3.py` rolls the camera 90° so the 9:16 frame uses the long side of the viewport. That gives 974x1731 native frames. `tools/upscale_v3.py` scales them to 1080x1920 with Lanczos.
4. **Sound**: `tools/mix_v3.py` places 176 SFX cues (earshot catalogue plus sounds designed with sfx-skill) and a synthesized music bed ducked under the voice. The mix is normalised to -14 LUFS.
5. **Edit**: `src/Ep01v3.tsx` (Remotion) adds one-word captions, stickers, speed lines, impact flashes, an animated NZ map and the join card.

Stats for every step are in `episodes/ep01-v3/stats.jsonl` and `stats.md`.

No University of Auckland crest or logo, no other clubs' logos and no Roblox logo are used. The club uses its own "RC" badge.
