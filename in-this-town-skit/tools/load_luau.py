"""Run Luau files from ../roblox/luau in Studio (they install functions into _G.ITT).

    python load_luau.py core.lua [story.lua ...]
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from studio import Studio  # noqa: E402

LUAU = Path(__file__).resolve().parent.parent / "roblox" / "luau"

if __name__ == "__main__":
    st = Studio()
    for name in sys.argv[1:] or ["core.lua"]:
        print(name, "->", st.luau((LUAU / name).read_text()))
    st.close()
