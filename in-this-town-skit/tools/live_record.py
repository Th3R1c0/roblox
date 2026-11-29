"""Live recording: play the episode in a Studio playtest at 1/SLOW speed and record it with Studio's video_capture,
then speed the clips back up. Much faster than frame-by-frame (see episodes/livetest).

    .venv/bin/python live_record.py --frame v4_frame.lua --segments 0:13.83,13.83:26.43,26.43:40.5 --out ../episodes/ep01-v4/live
Keep Studio full screen with the ribbon collapsed (taller game view = sharper clip).
"""
import argparse, json, shutil, subprocess, sys, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from studio import Studio

LUAU = Path(__file__).resolve().parent.parent / "roblox" / "luau"

ANIM_PATCH = r"""
local ITT=_G.ITT
function ITT.animate(m,name,timePos)
  local hum=m:FindFirstChildOfClass('Humanoid') local an=hum and hum:FindFirstChildOfClass('Animator')
  if not an then return end
  ITT.tracks2=ITT.tracks2 or {}
  local t=ITT.tracks2[m]
  if not t then t={} for n,id in pairs(ITT.ANIM) do local a=Instance.new('Animation') a.AnimationId='rbxassetid://'..id t[n]=an:LoadAnimation(a) end ITT.tracks2[m]=t end
  for n,tr in pairs(t) do if n~=name and tr.IsPlaying then tr:Stop(0) end end
  if name then local tr=t[name] if not tr.IsPlaying then tr:Play(0) end tr:AdjustSpeed(0) local len=tr.Length>0 and tr.Length or 1 tr.TimePosition=timePos%len end
end
local c=game.Players.LocalPlayer.Character
if c then c:PivotTo(CFrame.new(0,-900,0)) for _,p in ipairs(c:GetDescendants()) do if p:IsA('BasePart') then p.Anchored=true end end end
pcall(function() settings().Rendering.QualityLevel=Enum.QualityLevel.Level21 end)
workspace.FallenPartsDestroyHeight=-50000
local V3=_G.ITT.v3
V3.busStops={}
for _,d in ipairs(workspace.V3:GetDescendants()) do if d.Name=='Screen' and d.Parent.Name:match('^RTBoard') then
  local a=d:FindFirstChildOfClass('SurfaceGui') local labs={} for _,g in ipairs(d:GetChildren()) do if g:IsA('SurfaceGui') then table.insert(labs,g.Label) end end table.insert(V3.busStops,labs) end end
return 'client ready '..tostring(workspace.CurrentCamera.ViewportSize)
"""

ARM = r"""
local V3=_G.ITT.v3
local RS=game:GetService('RunService')
if V3.live and V3.live.conn then V3.live.conn:Disconnect() end
V3.live={go=false,n=0}
local pg=game.Players.LocalPlayer:WaitForChild('PlayerGui')
local old=pg:FindFirstChild('SyncMark') if old then old:Destroy() end
local sg=Instance.new('ScreenGui') sg.Name='SyncMark' sg.IgnoreGuiInset=true sg.DisplayOrder=100 sg.Parent=pg
local fr=Instance.new('Frame') fr.Size=UDim2.fromScale(1,1) fr.BackgroundColor3=Color3.new(0,0,0) fr.BorderSizePixel=0 fr.Parent=sg
V3.live.mark=fr
local T0,T1,SPEED=%f,%f,%f
local t0=nil
pcall(V3.frame,T0) pcall(V3.frame,T0)
V3.live.conn=RS.RenderStepped:Connect(function()
  local now=os.clock()
  if V3.live.go and not t0 then t0=now V3.live.mark.Visible=false end
  local t=T0+(t0 and (now-t0)*SPEED or 0)
  if t>T1+0.15 then V3.live.conn:Disconnect() V3.live.done=true V3.live.mark.Visible=true return end
  local ok,e=pcall(V3.frame,math.min(t,T1))
  if not ok then V3.live.err=tostring(e) end
  if t0 then V3.live.n+=1 end
end)
return 'armed'
"""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--frame", default="v4_frame.lua")
    ap.add_argument("--segments", required=True)
    ap.add_argument("--slow", type=float, default=3.5)
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    out = Path(a.out); out.mkdir(parents=True, exist_ok=True)
    segs = [tuple(float(x) for x in s.split(":")) for s in a.segments.split(",")]
    log = {"segments": [], "start": time.strftime("%Y-%m-%dT%H:%M:%S")}
    ed = Studio()
    # put every toggled set back into the place so the playtest copy has it; export anchors
    ed.luau("""local V3=_G.ITT.v3 if V3.setStore then for _,f in ipairs(V3.setStore:GetChildren()) do f.Parent=(V3.setHome and V3.setHome[f.Name]) or workspace.V3 end end
    settings().Rendering.QualityLevel=Enum.QualityLevel.Level21
    workspace.FallenPartsDestroyHeight=-50000 workspace.StreamingEnabled=false return 1""")
    anchors = ed.luau("""local out={} for k,v in pairs(_G.ITT.v3.anchors) do table.insert(out,string.format("[%q]=Vector3.new(%.3f,%.3f,%.3f)",k,v.X,v.Y,v.Z)) end
    return "_G.ITT.v3.anchors={"..table.concat(out,",").."}" """)
    t = time.time()
    ed.call("start_stop_play", is_start=True, studio_id=ed.studio_id)
    time.sleep(4)
    log["play_start_s"] = round(time.time() - t, 1)
    t = time.time()
    for f in ["core.lua", "kits.lua", "place_quad.lua", "v3_world.lua", "v3_fx.lua", a.frame]:
        print(f, ed.luau((LUAU / f).read_text(), dm="Client"), flush=True)
    print(ed.luau(anchors + "\nreturn 'anchors'", dm="Client"))
    print(ed.luau(ANIM_PATCH, dm="Client"))
    subprocess.run([sys.executable, str(Path(__file__).parent / "faces_to_studio.py")], check=True,
                   env={**__import__("os").environ, "STUDIO_DM": "Client"}, capture_output=True)
    log["client_setup_s"] = round(time.time() - t, 1)
    try:
        for i, (t0, t1) in enumerate(segs):
            st = time.time()
            print(ed.luau(ARM % (t0, t1, 1.0 / a.slow), dm="Client"), flush=True)
            ed.call("video_capture", is_start=True, datamodel_type="Client", studio_id=ed.studio_id)
            wait = (t1 - t0) * a.slow + 0.6
            res = ed.luau(f"_G.ITT.v3.live.go=true task.wait({wait:.2f}) return tostring(_G.ITT.v3.live.done)..' n='.._G.ITT.v3.live.n..' err='..tostring(_G.ITT.v3.live.err)", dm="Client")
            for k in range(3):
                try:
                    stop = ed.call("video_capture", is_start=False, datamodel_type="Client", studio_id=ed.studio_id)
                    break
                except Exception as e:
                    print("stop retry", k, e, flush=True); time.sleep(3)
            else:
                raise SystemExit("video_capture stop failed")
            info = json.loads("".join(c.get("text", "") for c in stop))
            src = Path(info["artifacts"]["video"])
            dst = out / f"seg{i:02d}_raw.mp4"
            shutil.copy(src, dst)
            seg = {"t0": t0, "t1": t1, "record_s": round(time.time() - st, 1), "result": res, "status": info.get("status"), "file": str(dst)}
            print(seg, flush=True)
            log["segments"].append(seg)
    finally:
        ed.call("start_stop_play", is_start=False, studio_id=ed.studio_id)
        ed.close()
    log["end"] = time.strftime("%Y-%m-%dT%H:%M:%S")
    (out / "record_log.json").write_text(json.dumps(log, indent=1))
    print("done", json.dumps(log))


if __name__ == "__main__":
    main()
