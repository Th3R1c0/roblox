-- Episode 1 v4 frame function (40 s recruitment ad). Built from v3_frame.lua: same helpers, new shots.
local heroLook, PUNCH, BUMP
-- Episode 1 v3 frame function: _G.ITT.v3.frame(t) poses the whole world for time t (seconds of the voice track)
-- and sets the (rolled, portrait) camera. Everything is a pure function of t.
local ITT = _G.ITT
local V3 = ITT.v3
local FX = V3.FX
local C = Color3.fromRGB
local V = Vector3.new
local CF = CFrame.new
local M = Enum.Material
local NOOB = V3.NOOB
local pi = math.pi

local function clamp01(u) return math.clamp(u, 0, 1) end
local function prog(t, a, b) return clamp01((t - a) / math.max(b - a, 1e-3)) end
local function ease(u) u = clamp01(u); return u * u * (3 - 2 * u) end
local function easeOut(u) u = clamp01(u); return 1 - (1 - u) ^ 3 end
local function easeIn(u) u = clamp01(u); return u * u * u end
local function lerp(a, b, u) return a + (b - a) * u end

---------------------------------------------------------------------------------------------
-- setup: visitors, props, highlights (run once after world + cast)
---------------------------------------------------------------------------------------------
local PROPS = V3.PROPS
function V3.setupFrame()
	-- visitors: 60 clones of the extras with their own colours (the Quad's crowd before the conversion)
	local vis = ITT.folder("Visitors")
	vis:ClearAllChildren()
	local shirts = { C(200, 70, 70), C(70, 130, 200), C(90, 170, 110), C(230, 180, 60), C(150, 100, 190), C(240, 240, 240), C(60, 60, 70), C(230, 130, 160), C(40, 150, 150), C(240, 140, 60), C(120, 80, 50) }
	for i = 1, 60 do
		local base = ITT.char("extra" .. ((i * 7) % 30 + 1))
		local c = base:Clone()
		c.Name = "v" .. i
		local sh = shirts[(i % #shirts) + 1]
		c.Torso.Color = sh
		if i % 3 == 0 then c["Left Arm"].Color = sh; c["Right Arm"].Color = sh end
		c["Left Leg"].Color = ({ C(50, 60, 90), C(40, 40, 46), C(120, 100, 80), C(70, 100, 160), C(30, 30, 30) })[(i % 5) + 1]
		c["Right Leg"].Color = c["Left Leg"].Color
		c:SetAttribute("shirt0", sh)
		c:SetAttribute("arm0", (i % 3 == 0) and sh or c:GetAttribute("skin0"))
		c:SetAttribute("pants0", c["Left Leg"].Color)
		c:SetAttribute("look", nil)
		c.Parent = vis
		c:PivotTo(CF(0, -500, 0))
		if i % 15 == 0 then task.wait() end
	end
	for _, f in ipairs(workspace.Crowd:GetChildren()) do
		f:SetAttribute("skin0", NOOB.y); f:SetAttribute("shirt0", NOOB.b); f:SetAttribute("pants0", NOOB.g); f:SetAttribute("arm0", NOOB.y)
		f:SetAttribute("look", nil)
	end
	-- props
	local old = workspace:FindFirstChild("V3Props")
	if old then old:Destroy() end
	local P = Instance.new("Folder")
	P.Name = "V3Props"
	local function part(parent, name, size, color, mat, shape)
		local p = Instance.new("Part")
		p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false
		p.Size = size; p.Color = color; p.Material = mat or M.SmoothPlastic
		if shape then p.Shape = shape end
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = parent
		return p
	end
	local function mdl(name)
		local m = Instance.new("Model"); m.Name = name; m.Parent = P; return m
	end
	PROPS = {}
	V3.PROPS = PROPS
	-- real oars (white shaft, navy/white blade) and block oars (cubes)
	for i = 1, 4 do
		local o = mdl("Oar" .. i)
		local shaft = part(o, "Shaft", V(0.28, 0.28, 13), C(235, 235, 235), M.SmoothPlastic)
		shaft.CFrame = CF(0, 0, 0)
		local blade = part(o, "Blade", V(0.15, 1.1, 2.6), C(0, 45, 110), M.SmoothPlastic)
		blade.CFrame = CF(0, 0, -7.6)
		local tip = part(o, "Tip", V(0.16, 1.12, 0.5), C(255, 255, 255), M.SmoothPlastic)
		tip.CFrame = CF(0, 0, -8.7)
		local grip = part(o, "Grip", V(0.34, 0.34, 1.4), C(20, 20, 20), M.Rubber)
		grip.CFrame = CF(0, 0, 6)
		o.PrimaryPart = shaft
		PROPS["oar" .. i] = o
		local b = mdl("BlockOar" .. i)
		for k = 0, 8 do
			local cube = part(b, "c" .. k, V(0.8, 0.8, 0.8), (k % 2 == 0) and NOOB.y or NOOB.b, M.SmoothPlastic)
			cube.CFrame = CF(0, 0, 6 - k * 0.8)
		end
		local bb = part(b, "Blade", V(0.6, 2.4, 2.6), NOOB.g, M.SmoothPlastic)
		bb.CFrame = CF(0, 0, -2.5)
		b.PrimaryPart = b:FindFirstChild("c0")
		PROPS["boar" .. i] = b
	end
	-- blocky boat (for the converted Boat Club rowing on the lawn)
	local boat = mdl("BlockBoat")
	for k = -6, 6 do
		local seg = part(boat, "Hull" .. k, V(4, 1.6, 2.2), (k % 2 == 0) and NOOB.b or C(240, 240, 240), M.SmoothPlastic)
		seg.CFrame = CF(0, 0.8, k * 2.2)
		local w = 4 - math.abs(k) * 0.2
		seg.Size = V(math.max(w, 1.4), 1.6, 2.2)
	end
	part(boat, "Stripe", V(4.1, 0.3, 28.6), NOOB.y, M.Neon).CFrame = CF(0, 1.5, 0)
	boat.PrimaryPart = boat:FindFirstChild("Hull0")
	PROPS.boat = boat
	-- giant chess pieces on the baseplate
	local function piece(name, col, h, kind)
		local m = mdl(name)
		part(m, "Base", V(1.2, 3.6, 3.6), col, M.SmoothPlastic, Enum.PartType.Cylinder).CFrame = CF(0, 0.6, 0) * CFrame.Angles(0, 0, pi / 2)
		part(m, "Body", V(h, 2, 2), col, M.SmoothPlastic, Enum.PartType.Cylinder).CFrame = CF(0, 1.2 + h / 2, 0) * CFrame.Angles(0, 0, pi / 2)
		part(m, "Head", V(2.4, 2.4, 2.4), col, M.SmoothPlastic, Enum.PartType.Ball).CFrame = CF(0, 1.4 + h, 0)
		if kind == "king" then
			part(m, "CrossV", V(0.5, 1.6, 0.5), col, M.SmoothPlastic).CFrame = CF(0, 3.2 + h, 0)
			part(m, "CrossH", V(1.4, 0.5, 0.5), col, M.SmoothPlastic).CFrame = CF(0, 3.3 + h, 0)
		elseif kind == "rook" then
			part(m, "Crown", V(1, 3, 3), col, M.SmoothPlastic, Enum.PartType.Cylinder).CFrame = CF(0, 1.6 + h, 0) * CFrame.Angles(0, 0, pi / 2)
		elseif kind == "knight" then
			part(m, "Snout", V(1.2, 1.2, 2.4), col, M.SmoothPlastic).CFrame = CF(0, 1.4 + h, -0.9) * CFrame.Angles(math.rad(-25), 0, 0)
		end
		m.WorldPivot = CF(0, 0, 0)
		return m
	end
	local W, B = C(245, 245, 240), C(28, 28, 32)
	PROPS.chess = {
		piece("wKing", W, 5, "king"), piece("wRook", W, 3, "rook"), piece("wKnight", W, 3, "knight"), piece("wPawn1", W, 1.6), piece("wPawn2", W, 1.6),
		piece("bKing", B, 5, "king"), piece("bRook", B, 3, "rook"), piece("bKnight", B, 3, "knight"), piece("bPawn1", B, 1.6), piece("bPawn2", B, 1.6),
	}
	-- tumbleweed
	local tw = mdl("Tumbleweed")
	local core = part(tw, "Core", V(2.4, 2.4, 2.4), C(150, 115, 70), M.Fabric, Enum.PartType.Ball)
	for k = 1, 10 do
		local s = part(tw, "Twig" .. k, V(0.12, 0.12, 3), C(130, 95, 55), M.Wood)
		s.CFrame = CFrame.Angles(k * 1.3, k * 2.1, k * 0.7)
	end
	tw.PrimaryPart = core
	PROPS.tumble = tw
	-- respawning cake
	local cake = ITT.placeKit("CakeRoblox", P, 0, -600, 0, 0, 1.6, "Cake")
	PROPS.cake = cake
	-- hand-held pizza box sign (copy of the table sign)
	local rc = workspace.V3.Campus.RobloxClub.PizzaBox
	local hb = rc:Clone(); hb.Name = "HeldBox"; hb.Parent = P
	hb.PrimaryPart = hb.Lid
	PROPS.heldBox = hb
	for _, m in ipairs(P:GetChildren()) do
		if m:IsA("Model") then m:PivotTo(CF(0, -600, 0)) end
	end
	P.Parent = workspace
	-- yellow highlights for the "whole university" and "Auckland" beats
	local hl = {}
	for _, path in ipairs({ { "Campus", "ClockTower" }, { "Campus", "GeneralLibrary" }, { "City", "SkyTower" }, { "City", "CBD" } }) do
		local target = workspace.V3[path[1]][path[2]]
		local h = target:FindFirstChild("V3Glow") or Instance.new("Highlight")
		h.Name = "V3Glow"; h.FillColor = NOOB.y; h.OutlineColor = C(255, 255, 255); h.OutlineTransparency = 1; h.FillTransparency = 1
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = target
		hl[path[2]] = h
	end
	V3.HL = hl
	-- Kate Edger: remember colours for the yellow wave
	V3.KE = {}
	for _, p in ipairs(workspace.V3.Campus.KateEdger:GetDescendants()) do
		if p:IsA("BasePart") then table.insert(V3.KE, { p, p.Color, p.Position.Y - p.Size.Y / 2 }) end
	end
	V3.lastKE = -1
	FX.resetTrees()
	return "frame setup ok"
end

---------------------------------------------------------------------------------------------
-- characters
---------------------------------------------------------------------------------------------
local usedNow, usedPrev = {}, {}
local function ch(id)
	local m = ITT.char(id)
	if m then return m end
	local v = workspace.Visitors:FindFirstChild(id)
	if v then return v end
	return workspace.Crowd:FindFirstChild(id)
end

-- looks: nil = own colours, "skin" = yellow skin (club clothes kept), "noob" = yellow/blue/green
local function look(m, kind)
	if m:GetAttribute("look") == (kind or "own") then return end
	m:SetAttribute("look", kind or "own")
	local skin0 = m:GetAttribute("skin0")
	if not skin0 then return end -- clones without attributes keep their colours
	local skin, shirt, pants, arm = skin0, m:GetAttribute("shirt0"), m:GetAttribute("pants0"), m:GetAttribute("arm0")
	local guis = true
	if kind == "skin" then
		skin = NOOB.y
		if arm == skin0 then arm = NOOB.y end
	elseif kind == "noob" then
		skin, shirt, pants, arm, guis = NOOB.y, NOOB.b, NOOB.g, NOOB.y, false
	elseif kind == "skinShirt" then
		skin, shirt, arm, guis = NOOB.y, NOOB.b, NOOB.y, false
	end
	m.Head.Color = skin
	m.Torso.Color = shirt
	m["Left Arm"].Color = arm; m["Right Arm"].Color = arm
	m["Left Leg"].Color = pants; m["Right Leg"].Color = pants
	for _, g in ipairs(m.Torso:GetChildren()) do
		if g:IsA("SurfaceGui") then g.Enabled = guis end
	end
end

local function blinkFace(id, face, t)
	if face == "cry" or face == "dead" or face == "evil" or face == "laugh" or face == "blink" or face == "sleepy" then return face end
	local off = (#id * 0.37 + string.byte(id, 1) * 0.11) % 3
	if ((t + off) % 3.2) < 0.11 then return "blink" end
	return face
end
local TALK = { "talk_a", "talk_c", "talk_b", "talk_c" }
local function talk(t) return TALK[(math.floor(t / 0.09) % 4) + 1] end

-- put a character with its feet at (x, y, z) facing yaw (0 = facing -Z).  o = {anim, at, pose, face, look, lift, roll, pitch}
local function put(id, x, y, z, yaw, o, t)
	o = o or {}
	local m = ch(id)
	if not m then return end
	usedNow[m] = true
	local cf = CF(x, y + 3 + (o.lift or 0), z) * CFrame.Angles(0, yaw or 0, 0)
	if o.pitch or o.roll then cf = cf * CFrame.Angles(o.pitch or 0, 0, o.roll or 0) end
	local hrp = m.HumanoidRootPart
	m:PivotTo(cf * hrp.CFrame:ToObjectSpace(m:GetPivot()))
	ITT.animate(m, o.anim or "idle", o.at or ((t or 0) + (#id % 5) * 0.37))
	ITT.pose(m, o.pose)
	look(m, o.look)
	if m.Head:FindFirstChild("FaceCard") then
		local f = o.face or m:GetAttribute("defaultFace") or "neutral"
		if not o.noBlink then f = blinkFace(id, f, t or 0) end
		if m:GetAttribute("face") ~= f then ITT.setFace(m, f) end
	end
	return m
end
local function yawTo(fx, fz, tx, tz) return math.atan2(-(tx - fx), -(tz - fz)) end

local R = CFrame.Angles
local function rad(d) return math.rad(d) end
local POSE = {
	armsUp = { ["Right Shoulder"] = R(0, 0, rad(165)), ["Left Shoulder"] = R(0, 0, rad(-165)) },
	pointUp = { ["Right Shoulder"] = R(0, 0, rad(160)) },
	pointFwd = { ["Right Shoulder"] = R(0, 0, rad(90)) },
	holdOut = { ["Right Shoulder"] = R(0, 0, rad(90)), ["Left Shoulder"] = R(0, 0, rad(-90)) },
	selfPoint = { ["Right Shoulder"] = R(0, rad(70), rad(80)) },
	handsLook = { ["Right Shoulder"] = R(0, rad(25), rad(70)), ["Left Shoulder"] = R(0, rad(-25), rad(-70)), Neck = R(rad(-30), 0, 0) },
	headDown = { Neck = R(rad(-28), 0, 0) },
	carryShoulder = { ["Right Shoulder"] = R(0, 0, rad(150)) },
	shrug = { ["Right Shoulder"] = R(0, 0, rad(45)), ["Left Shoulder"] = R(0, 0, rad(-45)) },
	stiffSit = { ["Right Hip"] = R(0, 0, rad(-90)), ["Left Hip"] = R(0, 0, rad(90)) },
	sitBent = { ["Right Hip"] = R(0, 0, rad(-90)), ["Left Hip"] = R(0, 0, rad(90)) },
}
local function rowPose(t, ph)
	local a = math.sin(t * 5 + (ph or 0))
	return { ["Right Shoulder"] = R(0, 0, rad(75 + a * 25)), ["Left Shoulder"] = R(0, 0, rad(-75 - a * 25)), ["Right Hip"] = R(0, 0, rad(-80)), ["Left Hip"] = R(0, 0, rad(80)) }
end
local function cheerPose(t, ph)
	local a = math.sin(t * 9 + (ph or 0))
	return { ["Right Shoulder"] = R(0, 0, rad(150 + a * 20)), ["Left Shoulder"] = R(0, 0, rad(-150 + a * 20)) }
end
local function wavePose(t, ph)
	return { ["Right Shoulder"] = R(0, 0, rad(150 + math.sin(t * 10 + (ph or 0)) * 25)) }
end

---------------------------------------------------------------------------------------------
-- props helpers
---------------------------------------------------------------------------------------------
local propUsed = {}
local function prop(name, cf)
	local m = PROPS[name]
	if not m then return end
	propUsed[m] = true
	m:PivotTo(cf)
	return m
end
local function hand(m, side)
	local arm = m[(side == "L") and "Left Arm" or "Right Arm"]
	return arm.CFrame * CF(0, -1.05, 0)
end

---------------------------------------------------------------------------------------------
-- Quad life: stall members and visitors
---------------------------------------------------------------------------------------------
local A = function(name) return V3.anchors[name] end
local STALL_CREW = {
	{ "BOAT CLUB", "boat1", "boat2", 1 }, { "CHESS ASSOCIATION", "chess1", "chess2", 1 }, { "LAW STUDENTS' SOCIETY", "law1", "law2", 1 },
	{ "ENGINEERING SOCIETY", "eng1", "eng2", 1 }, { "DESSERT SOCIETY", "dessert1", "dessert2", 1 },
	{ "DEBATING SOCIETY", "extra1", "extra2", -1 }, { "COMMERCE SOCIETY", "extra3", "extra4", -1 }, { "TRAMPING CLUB", "extra5", "extra6", -1 },
	{ "FILM SOCIETY", "extra7", "extra8", -1 },
}
local LAWN, PATH = 0.6, 0.7
-- o = {skip = {id=true}, conv = "skin"/"noob" for members, fans = true (use converted crowd as visitors), visitors = n}
local function quadLife(t, o)
	o = o or {}
	local skip = o.skip or {}
	for si, s in ipairs(STALL_CREW) do
		local back = A(s[1] .. "_back")
		local yaw = (s[4] > 0) and pi or 0
		for k = 2, 3 do
			local id = s[k]
			if not skip[id] then
				local x = back.X + ((k == 2) and -2.6 or 2.6)
				local wave = ((t * 0.7 + si + k) % 5) < 1.2
				put(id, x, LAWN, back.Z, yaw, { anim = "idle", pose = wave and wavePose(t, si) or nil, look = o.conv, face = o.memberFace }, t)
			end
		end
	end
	local nVis = o.visitors or 60
	local folderPrefix = o.fans and "fan" or "v"
	-- standing groups in front of stalls
	for i = 1, math.min(nVis, 36) do
		local s = STALL_CREW[(i % #STALL_CREW) + 1]
		local front = A(s[1] .. "_front")
		local slot = (i // #STALL_CREW)
		local x = front.X + (slot - 1.5) * 2.8 + math.sin(i) * 0.6
		local z = front.Z + s[4] * (0.5 + (slot % 2) * 2.2)
		local yaw = (s[4] > 0) and 0 or pi
		local id = folderPrefix .. (o.fans and (i + 40) or i)
		if not skip[id] then
			put(id, x, LAWN, z, yaw + math.sin(i * 3) * 0.3, { anim = "idle", pose = o.fans and cheerPose(t, i) or nil, face = o.fans and "happy" or nil }, t)
		end
	end
	-- walkers along the path
	for i = 37, nVis do
		local dir = (i % 2 == 0) and 1 or -1
		local sp = 5 + (i % 4)
		local lane = dir * (1.5 + (i % 3) * 1.4)
		local x = ((i * 23.7 + t * sp * dir) % 220) - 110
		local id = folderPrefix .. (o.fans and (i + 40) or i)
		if not skip[id] then
			put(id, x, PATH, lane, dir > 0 and -pi / 2 or pi / 2, { anim = "walk", at = t * sp / 7 + i }, t)
		end
	end
end

---------------------------------------------------------------------------------------------
-- camera helpers
---------------------------------------------------------------------------------------------
-- Catmull-Rom through keys {t, pos, look, fov}
local function spline(keys, t)
	if t <= keys[1][1] then return keys[1][2], keys[1][3], keys[1][4] end
	local n = #keys
	if t >= keys[n][1] then return keys[n][2], keys[n][3], keys[n][4] end
	local i = 1
	while keys[i + 1][1] < t do i += 1 end
	local k0, k1, k2, k3 = keys[math.max(i - 1, 1)], keys[i], keys[i + 1], keys[math.min(i + 2, n)]
	local u = (t - k1[1]) / (k2[1] - k1[1])
	local function cr(p0, p1, p2, p3)
		local u2, u3 = u * u, u * u * u
		return 0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u2 + (-p0 + 3 * p1 - 3 * p2 + p3) * u3)
	end
	return cr(k0[2], k1[2], k2[2], k3[2]), cr(k0[3], k1[3], k2[3], k3[3]), lerp(k1[4], k2[4], ease(u))
end
local function move(t, a, b, p1, l1, p2, l2, f1, f2, e)
	local u = (e or ease)(prog(t, a, b))
	return p1:Lerp(p2, u), l1:Lerp(l2, u), lerp(f1, f2 or f1, u)
end
-- orbit around a centre: angle in degrees (0 = camera on +Z side), radius, height
local function orbit(center, ang, radius, height, lookY)
	local a = rad(ang)
	return center + V(math.sin(a) * radius, height, math.cos(a) * radius), center + V(0, lookY or 3, 0)
end

---------------------------------------------------------------------------------------------
-- story clocks (from voice/words.json)
---------------------------------------------------------------------------------------------
local T = {
	yellow = 38.34, blue = 39.34, green = 40.36, contagious = 42.16, blocks = 44.56, baseplate = 46.5, lost = 48.02, obby = 50.36,
	cakesGone = 51.75, respawn = 52.18, keYellow = 53.6, lobby = 55.58, speed = 56.9, server = 59.2,
}
-- hero look by time
heroLook = nil
function heroLook_v3(t)
	if t < T.yellow then return nil end
	if t < T.blue then return "skin" end
	if t < T.green then return "skinShirt" end
	return "noob"
end
V3.T = T

-- punches (zoom) and bumps (shake) on keywords
PUNCH = { 1.58, 5.30, 8.24, 9.82, 10.58, 15.90, 17.48, 18.70, 19.26, 21.30, 21.90, 22.64, 24.10, 26.36, 29.74, 31.06, 33.72, 35.32, 35.98,
	38.34, 39.34, 40.36, 42.16, 44.56, 46.50, 48.02, 50.36, 52.18, 54.00, 55.58, 57.04, 59.84, 60.24, 61.12, 62.42, 64.04, 68.30, 70.46, 72.28, 73.52, 77.18, 80.16 }
BUMP = { { 9.82, "Bump", 0.6 }, { 17.48, "Bump", 0.5 }, { 22.64, "Bump", 0.4 }, { 26.36, "Bump", 0.8 }, { 31.06, "Bump", 0.4 }, { 35.98, "Bump", 0.4 },
	{ 38.34, "Explosion", 0.35 }, { 39.34, "Explosion", 0.35 }, { 40.36, "Explosion", 0.4 }, { 42.16, "Explosion", 0.5 }, { 44.56, "Bump", 0.5 },
	{ 46.50, "Bump", 0.5 }, { 48.02, "Bump", 0.8 }, { 52.18, "Bump", 0.4 }, { 53.6, "Earthquake", 0.6 }, { 59.84, "Bump", 0.6 }, { 62.42, "Explosion", 0.4 },
	{ 68.30, "Bump", 0.6 }, { 70.46, "Bump", 0.7 }, { 73.52, "Bump", 0.5 } }

---------------------------------------------------------------------------------------------
-- shots: {start, end, fn(t, u) -> pos, look, fov, extra}
---------------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------
-- EPISODE 1 v4 (40 s recruitment ad): story clocks, punches, shots
---------------------------------------------------------------------------------------------
heroLook = function() return nil end
V3.V4_END = 40.5
PUNCH = { 1.64, 3.58, 3.82, 4.44, 4.84, 7.30, 8.22, 9.22, 10.06, 11.06, 13.36, 13.86, 14.44, 17.08, 18.58, 19.08, 21.46, 23.48, 24.08, 25.66, 26.54, 27.24, 29.52, 30.62, 31.2, 33.42, 34.12, 34.7, 35.42, 36.76 }
BUMP = { { 3.58, "Bump", 0.35 }, { 8.22, "Bump", 0.6 }, { 11.06, "Bump", 0.4 }, { 13.86, "Bump", 0.5 }, { 18.58, "Bump", 0.5 }, { 26.54, "Bump", 0.5 },
	{ 30.62, "Explosion", 0.3 }, { 34.12, "Bump", 0.4 }, { 35.42, "Bump", 0.5 } }

-- client-side rebinding of the props (a playtest has its own _G)
function V3.rebindProps()
	local P = workspace:FindFirstChild("V3Props")
	if not P then return end
	PROPS = {}
	for i = 1, 4 do PROPS["oar" .. i] = P:FindFirstChild("Oar" .. i); PROPS["boar" .. i] = P:FindFirstChild("BlockOar" .. i) end
	PROPS.boat = P:FindFirstChild("BlockBoat"); PROPS.tumble = P:FindFirstChild("Tumbleweed"); PROPS.cake = P:FindFirstChild("Cake"); PROPS.heldBox = P:FindFirstChild("HeldBox")
	PROPS.chess = {}
	for _, n in ipairs({ "wKing", "wRook", "wKnight", "wPawn1", "wPawn2", "bKing", "bRook", "bKnight", "bPawn1", "bPawn2" }) do table.insert(PROPS.chess, P:FindFirstChild(n)) end
	V3.PROPS = PROPS
end

-- night preset for the forest camp
local baseLight = V3.light
V3.light = function(kind)
	if kind ~= "night" then return baseLight(kind) end
	baseLight("day")
	local L = game.Lighting
	L.ClockTime = 19.4; L.Brightness = 1.6; L.Ambient = C(80, 85, 120); L.OutdoorAmbient = C(95, 100, 140); L.ExposureCompensation = 0.6
	local atm = L:FindFirstChildOfClass("Atmosphere"); atm.Density = 0.38; atm.Color = C(60, 70, 110); atm.Decay = C(30, 35, 60); atm.Haze = 1.8; atm.Glare = 0
	L.V3_Bloom.Intensity = 1.1; L.V3_Bloom.Threshold = 1.2
	L.V3_CC.Saturation = 0.25; L.V3_CC.TintColor = C(225, 230, 255)
	return "night"
end

local HERO = function() return A("rc_hero") end
local SHOTS = {}
local function shot(a, b, fn, sets) table.insert(SHOTS, { a, b, fn, sets }) end
local function heroAtTable(t, o)
	o = o or {}
	local hp = HERO()
	return put("hero", hp.X + (o.dx or 0), LAWN, hp.Z + (o.dz or 0), o.yaw or 0, { anim = o.anim or "idle", at = o.at, pose = o.pose, face = o.face or "neutral", noBlink = o.noBlink }, t)
end
-- friends at the club table (normal colours)
local FRIENDS = { "extra9", "extra10", "extra12", "extra14", "extra16", "extra19" }
local function friendsAtTable(t, n, mood)
	local hp = HERO()
	local spots = { { -3.2, 0.3 }, { 3.2, 0.3 }, { -6, -1 }, { 6, -1 }, { -8.5, -2 }, { 8.5, -2 } }
	for i = 1, math.min(n, #FRIENDS) do
		local s = spots[i]
		local x, z = hp.X + s[1], hp.Z + s[2]
		local face = (mood == "laugh") and ({ "laugh", "happy", "grin" })[(i % 3) + 1] or ({ "smile", "happy" })[(i % 2) + 1]
		put(FRIENDS[i], x, LAWN, z, yawTo(x, z, hp.X, hp.Z + 2) , { anim = "idle", face = face, pose = (mood == "laugh") and cheerPose(t, i) or ((i % 2 == 0) and wavePose(t, i) or nil) }, t)
	end
end

-- 1. Opening fly-in (the v3 path, time-scaled to 3.45 s)
shot(0, 3.45, function(t)
	local k = 4.3 / 3.45
	quadLife(t)
	heroAtTable(t, { face = "smile" })
	local p, l, f = spline({
		{ 0.0, V(-760, 360, -1900), V(-380, 170, -720), 58 },
		{ 1.3, V(-560, 290, -1080), V(-300, 120, -500), 60 },
		{ 2.3, V(-300, 270, -560), V(-120, 40, -250), 62 },
		{ 3.2, V(-60, 230, -260), V(0, 40, 0), 60 },
		{ 3.75, V(0, 60, -30), V(0, 6, 30), 56 },
		{ 4.3, V(0, 5.4, 26.6), V(0, 4.9, 33), 48 },
	}, t * k)
	return p, l, f, { wind = 1.2 }
end)

-- 2. Rowing. Chess. Law. Even desserts. (four quick moving cuts)
shot(3.45, 5.46, function(t)
	quadLife(t, { visitors = 0, skip = { boat1 = true, boat2 = true, chess1 = true, chess2 = true, law1 = true, law2 = true, dessert1 = true, dessert2 = true } })
	if t < 3.80 then
		local X, z0 = 176, -40 + (t - 3.45) * 7
		for i = 1, 4 do
			local m = put("boat" .. i, X + ((i % 2 == 0) and 1.2 or -1.2), 0.9, z0 - (i - 1) * 5, pi, { anim = "walk", at = t * 1.1 + i * 0.2, pose = POSE.carryShoulder, face = "determined" }, t)
			if m then local sh = m.Torso.CFrame * CF(1.3, 1.6, 0); prop("oar" .. i, CF(sh.Position) * CFrame.Angles(0, pi, 0) * CFrame.Angles(rad(8), rad(10), 0) * CF(0, 0, 1.5)) end
		end
		return move(t, 3.45, 3.80, V(170, 4, z0 + 16), V(176, 4.6, z0 - 6), V(169.5, 4.4, z0 + 13), V(176, 5, z0 - 6), 56, 52)
	elseif t < 4.42 then
		local b = A("CHESS ASSOCIATION_back")
		put("chess1", b.X - 2.6, LAWN, b.Z, pi, { anim = "idle", face = "suspicious", pose = POSE.pointFwd }, t)
		put("chess2", b.X + 2.6, LAWN, b.Z, pi, { anim = "idle", face = "smug" }, t)
		local p, l = orbit(V(b.X, 0, b.Z + 2), -25 + (t - 3.8) * 40, 10, 7, 4)
		return p, l, 52
	elseif t < 4.64 then
		local b = A("LAW STUDENTS' SOCIETY_back")
		put("law1", b.X - 2.6, LAWN, b.Z, pi, { anim = "idle", face = "angry", pose = POSE.pointUp }, t)
		put("law2", b.X + 2.6, LAWN, b.Z, pi, { anim = "idle", face = "smug" }, t)
		return move(t, 4.42, 4.64, V(b.X + 3, 7.5, b.Z + 12), V(b.X, 4.5, b.Z), V(b.X + 2, 7, b.Z + 10), V(b.X, 4.6, b.Z), 50, 46)
	else
		local b = A("DESSERT SOCIETY_back")
		local tb = A("DESSERT SOCIETY_table")
		prop("cake", CF(tb.X, tb.Y + 0.1, tb.Z))
		put("dessert1", b.X - 2.6, LAWN, b.Z, pi, { anim = "idle", face = "love", pose = cheerPose(t, 1) }, t)
		put("dessert2", b.X + 2.6, LAWN, b.Z, pi, { anim = "idle", face = "happy" }, t)
		FX.sparkles(V(tb.X, tb.Y + 1.2, tb.Z), 2.4, t, 8)
		return move(t, 4.64, 5.46, V(tb.X + 5, 8, tb.Z + 11), V(tb.X, 3.5, tb.Z), V(tb.X + 2.5, 6.5, tb.Z + 7), V(tb.X, 3.6, tb.Z), 54, 48)
	end
end)

-- 3. But there was never a club for the game we all grew up on. (hero walks the Quad, looking around)
shot(5.46, 7.83, function(t)
	quadLife(t, { visitors = 50 })
	local x = -40 + (t - 5.46) * 6
	put("hero", x, PATH, -2.5, -pi / 2 + math.sin(t * 2) * 0.5, { anim = "walk", at = t * 1.2, face = (t > 6.8) and "sad" or "neutral", look = nil }, t)
	return move(t, 5.46, 7.83, V(x + 9, 5.2, 4), V(x, 4.4, -2.5), V(x + 7, 5, 3), V(x - 0.5, 4.6, -2.5), 54, 48)
end)

-- 4. So we made one. (pizza-box sign slams onto the table)
shot(7.83, 8.68, function(t)
	quadLife(t, { visitors = 20 })
	heroAtTable(t, { face = "determined", pose = (t < 8.22) and POSE.armsUp or POSE.holdOut })
	local hp = HERO()
	local drop = 1 - easeIn(prog(t, 7.9, 8.22))
	V3.boxDrop = drop * 6
	if t > 8.22 then FX.poof(V(0, 2.4, 28.3), 8.22, t) end
	return move(t, 7.83, 8.68, V(2.5, 4.5, 21.5), V(0, 3.4, 30), V(1.6, 4.2, 23), V(0, 3.4, 30), 54, 48)
end)

-- 5. The UoA Roblox Club.
shot(8.68, 9.97, function(t)
	quadLife(t, { visitors = 20 })
	heroAtTable(t, { face = "happy", pose = POSE.shrug })
	FX.sparkles(V(0, 3.4, 28), 2.6, t, 12)
	return move(t, 8.68, 9.97, V(-2, 6.2, 20.5), V(0, 3.8, 30), V(-0.8, 5.6, 24), V(0, 3.9, 30.5), 54, 48)
end)

-- 6. Our mission? To become the biggest Roblox club in New Zealand. (arms up, crane back to the Clock Tower)
shot(9.97, 12.70, function(t)
	quadLife(t)
	heroAtTable(t, { face = (t < 10.6) and "determined" or "laugh", pose = (t > 11.0) and POSE.armsUp or POSE.pointUp })
	FX.sparkles(V(0, 7, 33), 4, t, 14)
	local p, l, f = spline({
		{ 9.97, V(1.5, 3.0, 27.5), V(0, 5.6, 33), 52 },
		{ 11.06, V(0, 6.5, 22), V(0, 6, 33), 56 },
		{ 12.70, V(0, 26, 4), V(0, 40, -128), 64 },
	}, t)
	return p, l, f, { wind = 1 }
end)

-- 7. Here's why you should join. (points at the camera)
shot(12.70, 13.83, function(t)
	quadLife(t, { visitors = 30 })
	heroAtTable(t, { face = "smug", pose = POSE.pointFwd })
	return move(t, 12.70, 13.83, V(0, 5.6, 20), V(0, 4.9, 33), V(0, 5.2, 26.8), V(0, 4.9, 33), 56, 44, easeIn)
end)

-- 8. One. You'll make friends who love Roblox as much as you do. (the table, crowded and laughing)
shot(13.83, 16.58, function(t)
	quadLife(t, { visitors = 30 })
	heroAtTable(t, { face = "laugh", pose = cheerPose(t, 0) })
	friendsAtTable(t, 6, "laugh")
	FX.confetti(V(0, 0, 31), 9, t, 30, 3)
	local p, l = orbit(V(0, 0, 31), 180 - 30 + (t - 13.83) * 22, 14, 8, 3.8)
	return p, l, 56
end)

-- 9. Casual or pro, there's a squad for you. (a noob and a pro run the library obby together, then laugh)
shot(16.58, 18.55, function(t)
	local L2 = A("libL2")
	local run = (t - 16.58) * 11
	local function runner(id, off, fail)
		local r = run + off
		local k = math.clamp(math.floor(r / 9), 0, 10)
		local fr = (r / 9) % 1
		local x = L2.X + r
		local y = 24 + (k % 3) * 1.5 + math.sin(fr * pi) * 3
		local z = L2.Z + ((k % 2 == 0) and -5 or 5)
		put(id, x, y - 1, z, -pi / 2, { anim = (math.sin(fr * pi) > 0.3) and "jump" or "walk", at = t * 3, face = fail and "nervous" or "determined" }, t)
		FX.dust(V(x + 1, y - 1, z), t, V(-1, 0, 0), #id)
		return x
	end
	local xp = runner("boat1", 4, false)     -- the pro
	local xn = runner("fan5", 0, true)        -- the casual (classic noob colours)
	local cx = (xp + xn) / 2
	return V(cx + 3, 30, L2.Z + 20), V(cx + 1, 25, L2.Z), 58, { light = "interior", speedlines = true }
end, { "LibraryInside" })

-- 10. Two. Games and events all year, built around the biggest Roblox games. (game night in the library)
shot(18.55, 22.03, function(t)
	local S = A("screen")
	local O = V(0, 0, 900)
	for i = 1, 28 do
		local row = (i - 1) // 7
		local x = -15 + ((i - 1) % 7) * 5 + (row % 2) * 2.5
		local z = O.Z - 36 + row * 6
		local id = "v" .. (i + 3)
		local hype = math.sin(t * 6 + i) > 0.2
		put(id, x, 0, z, 0, { anim = "idle", face = hype and "laugh" or "happy", pose = hype and cheerPose(t, i) or nil }, t)
	end
	heroAtTable(t, {})
	local scr = workspace.V3.V4Sets.GameNight.Screen.Show.Frame.UIGradient
	scr.Rotation = (t * 40) % 360
	FX.confetti(V(0, 0, O.Z - 30), 18, t, 40, 6)
	return move(t, 18.55, 22.03, V(6, 7, O.Z + 2), V(0, 12, O.Z - 58), V(2, 9, O.Z - 18), V(0, 15, O.Z - 58), 64, 58)
end, { "LibraryInside", "GameNight" })

-- 11. including ones made right here in New Zealand, (Auckland from the air)
shot(22.03, 23.95, function(t)
	local p, l, f = spline({
		{ 22.03, V(-120, 260, -340), V(-380, 150, -720), 60 },
		{ 23.95, V(-260, 330, -430), V(-380, 120, -760), 56 },
	}, t)
	return p, l, f
end)

-- 12. like 99 Nights in the Forest (forest camp at night)
shot(23.95, 25.62, function(t)
	local O = A("camp")
	local ids = { "boat3", "eng2", "chess2", "dessert3" }
	for i, id in ipairs(ids) do
		local a = i / 4 * math.pi * 2 + 0.4
		local x, z = O.X + math.cos(a) * 7.5, O.Z + math.sin(a) * 7.5
		put(id, x, 0.4, z, yawTo(x, z, O.X, O.Z), { anim = "sit", at = 0.3, face = ({ "scared", "nervous", "surprised", "happy" })[i], pose = POSE.sitBent, lift = -0.9 }, t)
	end
	-- flames flicker, embers rise
	local fire = workspace.V3.V4Sets.ForestCamp.Campfire
	for k = 1, 5 do
		local fl = fire:FindFirstChild("Flame" .. k)
		local h = 2.2 + math.sin(t * 13 + k * 1.7) * 0.8 + (k % 3) * 0.4
		fl.Size = V(1.2 + (k % 2) * 0.4, h, 1.2 + (k % 2) * 0.4)
		fl.CFrame = CF(O + V(math.sin(k * 2.1) * 0.6, 1.2 + h / 2, math.cos(k * 2.1) * 0.6))
	end
	fire.Glow.FireLight.Brightness = 3.5 + math.sin(t * 17) * 0.8
	FX.burst(O + V(0, 3, 0), math.floor(t * 4) / 4, t, { n = 6, speed = { 1, 3 }, g = -6, life = 0.9, s0 = 0.25, s1 = 0, colors = { C(255, 180, 60), C(255, 120, 30) }, seed = math.floor(t * 4), spread = 0.6, elev = 1.2 })
	local p, l = orbit(O, 200 + (t - 23.95) * 24, 14, 7.5, 2.4)
	return p, l, 56, { light = "night" }
end, { "ForestCamp" })

-- 13. and Grow a Garden. (plants pop up)
shot(25.62, 26.43, function(t)
	local P = A("garden")
	for _, pm in ipairs(workspace.V3.V4Sets.Garden.Plants:GetChildren()) do
		local base = pm:GetAttribute("base")
		if pm.WorldPivot.Position ~= base then pm.WorldPivot = CF(base) end
		local u = prog(t, 25.62 + pm:GetAttribute("delay"), 25.62 + pm:GetAttribute("delay") + 0.3)
		local s = (u <= 0) and 0.05 or math.max(0.05, 1 + 0.25 * math.sin(u * pi) * (1 - u) + (u - 1) * 0)
		s = math.max(0.05, u * (1 + 0.3 * math.sin(u * pi)))
		if math.abs(pm:GetScale() - s) > 0.01 then pm:ScaleTo(s) end
	end
	put("dessert1", P.X - 26, 0.6, P.Z + 6, pi / 2 + 0.3, { anim = "idle", face = "love", pose = cheerPose(t, 2) }, t)
	put("extra11", P.X + 26, 0.6, P.Z + 2, -pi / 2, { anim = "idle", face = "happy", pose = wavePose(t, 1) }, t)
	FX.sparkles(P + V(0, 2, 0), 18, t, 20)
	return move(t, 25.62, 26.43, V(P.X + 4, 26, P.Z + 40), V(P.X, 0, P.Z), V(P.X + 2, 16, P.Z + 30), V(P.X, 1, P.Z), 60, 58)
end, { "Garden" })

-- 14. And three. We're the first Roblox society at UoA, (the table on the Quad, crane up to the Clock Tower)
shot(26.43, 28.96, function(t)
	quadLife(t)
	heroAtTable(t, { face = "happy", pose = (t > 27.2) and POSE.armsUp or nil })
	friendsAtTable(t, 4, "smile")
	FX.sparkles(V(0, 6, 33), 4, t, 10)
	local p, l, f = spline({
		{ 26.43, V(0, 5, 20), V(0, 4.6, 33), 54 },
		{ 27.6, V(4, 12, 16), V(0, 6, 30), 58 },
		{ 28.96, V(10, 40, 70), V(0, 40, -128), 64 },
	}, t)
	return p, l, f, { wind = 1 }
end)

-- 15. and the only uni Roblox club in New Zealand. (rising aerial; the NZ map with one pin takes over in the edit)
shot(28.96, 31.08, function(t)
	local p, l, f = spline({
		{ 28.96, V(10, 60, 90), V(0, 30, -128), 64 },
		{ 31.08, V(-100, 900, 300), V(-300, 0, -600), 70 },
	}, t)
	return p, l, f
end)

-- 16. Join now and you're part of it from day one. (a first-year signs up)
shot(31.08, 32.95, function(t)
	quadLife(t, { visitors = 30 })
	heroAtTable(t, { face = "happy", pose = POSE.holdOut })
	put("firstyear", 0.6, LAWN, 25.4, pi, { anim = "idle", face = (t > 31.8) and "happy" or "smile", pose = (t > 31.5) and { ["Right Shoulder"] = R(0, 0, rad(70 + math.sin(t * 14) * 8)) } or nil }, t)
	return move(t, 31.08, 32.95, V(9.5, 6.5, 23), V(0.3, 4.2, 28.5), V(8, 6, 24.5), V(0.3, 4.4, 28.8), 52, 48)
end)

-- 17. So this is your sign. Bring your mates. (holds up the sign; mates arrive)
shot(32.95, 34.61, function(t)
	quadLife(t, { visitors = 20 })
	local hero = heroAtTable(t, { face = "grin", dz = -1.5, pose = POSE.holdOut })
	if hero then
		local c = (hand(hero, "R").Position + hand(hero, "L").Position) / 2
		prop("heldBox", CF(c + V(0, -0.9, -0.9)) * CFrame.Angles(0, pi, 0))
	end
	V3.hideTableBox = true
	if t > 33.9 then
		for i = 1, 4 do
			local u = prog(t, 33.9 + i * 0.05, 34.6)
			local side = (i % 2 == 0) and 1 or -1
			local x = side * lerp(14, 4 + (i // 3) * 2.5, easeOut(u))
			put(FRIENDS[i], x, LAWN, 27 + (i // 3) * 1.5, side > 0 and pi / 2 or -pi / 2, { anim = (u < 1) and "walk" or "idle", at = t * 1.5 + i, face = "happy", pose = wavePose(t, i) }, t)
		end
	end
	return move(t, 32.95, 34.61, V(0.8, 5, 20.5), V(0, 4.4, 31), V(0.3, 5.4, 16), V(0, 4.2, 28), 52, 60)
end)

-- 18. Join the UoA Roblox Club. (everyone cheers, confetti)
shot(34.61, 36.21, function(t)
	local hp = HERO()
	heroAtTable(t, { face = "laugh", pose = cheerPose(t, 0) })
	friendsAtTable(t, 6, "laugh")
	for i = 1, 20 do
		local row = (i - 1) // 10
		put("v" .. (i + 30), hp.X - 13.5 + ((i - 1) % 10) * 3, LAWN, hp.Z + 6 + row * 3.2, 0, { anim = "idle", face = ({ "happy", "laugh", "grin" })[(i % 3) + 1], pose = cheerPose(t, i) }, t)
	end
	FX.confetti(V(hp.X, 0, hp.Z), 18, t, 60, 4)
	return move(t, 34.61, 36.21, V(0, 3.5, 20), V(0, 5, 34), V(0, 9, 14), V(0, 5, 36), 58, 64)
end)

-- 19. Let's make it the biggest in New Zealand. (+ end card in the edit)
shot(36.21, 999, function(t)
	quadLife(t, { visitors = 80 })
	heroAtTable(t, { face = "happy", pose = wavePose(t, 0) })
	friendsAtTable(t, 6, "smile")
	FX.confetti(V(0, 0, 10), 40, t, 50, 8)
	return move(t, 36.21, 40.5, V(-20, 12, 70), V(0, 30, -100), V(-6, 26, 95), V(0, 50, -128), 66, 66)
end)

V3.SHOTS = SHOTS


---------------------------------------------------------------------------------------------
-- the frame
---------------------------------------------------------------------------------------------
local lastLight, lastKE, lastHL = nil, -1, nil
local firstFrame = true
function V3.frame(t)
	if firstFrame then
		-- after a (re)load nothing is known about who stands where: park everyone once
		for _, fname in ipairs({ "Cast", "Visitors", "Crowd" }) do
			for _, m in ipairs(workspace[fname]:GetChildren()) do m:PivotTo(CF(0, -500, 0)) end
		end
		firstFrame = false
	end
	FX.begin()
	usedNow = {}
	propUsed = {}
	local sh
	for _, s in ipairs(SHOTS) do
		if t >= s[1] and t < s[2] then sh = s break end
	end
	sh = sh or SHOTS[#SHOTS]
	local u = prog(t, sh[1], sh[2])

	-- sets exist only while their shot is on screen (their walls showed on the horizon). Store = unparented folder.
	V3.setStore = V3.setStore or Instance.new("Folder")
	V3.setHome = V3.setHome or {}
	local want = {}
	for _, n in ipairs(sh[4] or {}) do want[n] = true end
	for _, n in ipairs({ "LibraryInside", "Courtroom", "Baseplate", "ForestCamp", "Garden", "GameNight" }) do
		local inW = workspace.V3:FindFirstChild(n, true)
		if inW and inW.Parent ~= V3.setStore then V3.setHome[n] = inW.Parent end
		local inS = V3.setStore:FindFirstChild(n)
		if want[n] and inS then inS.Parent = V3.setHome[n] or workspace.V3
		elseif not want[n] and inW then inW.Parent = V3.setStore end
	end
	V3.hideTableBox = false
	V3.boxDrop = 0
	if not PROPS then V3.rebindProps() end
	local pos, lookAt, fov, ex = sh[3](t, u)
	-- table pizza box (hidden while the hero holds the copy)
	local tbox = workspace.V3.Campus.RobloxClub.PizzaBox
	V3.tboxBase = V3.tboxBase or tbox:GetPivot()
	local wantBox = V3.hideTableBox and (V3.tboxBase + V(0, -600, 0)) or (V3.tboxBase + V(0, V3.boxDrop or 0, 0))
	if tbox:GetPivot() ~= wantBox then tbox:PivotTo(wantBox) end

	ex = ex or {}
	-- light
	local want = ex.light or "day"
	if want ~= lastLight then V3.light(want); lastLight = want end
	-- bus stop boards
	for _, b in ipairs(V3.busStops or {}) do
		local msg = "70 Britomart  2 min"
		local col = C(255, 170, 30)
		if t > T.server then
			local blink = (math.floor((t - T.server) * 3) % 2 == 0)
			msg = (t < 59.8) and "PLEASE WAIT." or "PLEASE WAIT.\nSERVER FULL"
			col = blink and C(255, 60, 40) or C(255, 170, 30)
		end
		for _, lbl in ipairs(b) do
			if lbl.Text ~= msg then lbl.Text = msg end
			lbl.TextColor3 = col
		end
	end
	-- traffic on Symonds Street (drive on the left)
	local traffic = workspace.V3.SymondsSt.Traffic
	for _, car in ipairs(traffic:GetChildren()) do
		local z0 = car:GetAttribute("z0") or 0
		local west = car:GetAttribute("lane") == -4.5 or car.Name:match("^Bus")
		local dir = west and -1 or 1
		local sp = car.Name:match("^Bus") and 9 or 16
		local z = ((z0 + dir * sp * t + 520) % 1040) - 520
		local x = west and 186.5 or 213.5
		local base = car:GetAttribute("baseYaw")
		if base == nil then
			local _, size = car:GetBoundingBox()
			car:SetAttribute("baseYaw", 0)
			car:SetAttribute("h", size.Y)
		end
		local _, size = car:GetBoundingBox()
		car:PivotTo(CF(x, 0.5 + size.Y / 2, z) * CFrame.Angles(0, west and 0 or pi, 0))
	end
	-- balloons bob
	-- camera: shake + punches
	local posOff, rotOff = V(), V()
	local hh = FX.handheld(t, 0.35)
	rotOff += hh
	for _, b in ipairs(BUMP) do
		local po, ro = FX.shakeAt(b[2], b[1], t, b[3])
		posOff += po; rotOff += ro
	end
	local f = fov
	for _, at in ipairs(PUNCH) do f *= FX.punch(t, at, 0.1) end
	local look = CFrame.lookAt(pos, lookAt)
	local camCF = look * CF(posOff) * CFrame.Angles(rad(rotOff.X), rad(rotOff.Y), rad(rotOff.Z) + (ex.roll or 0))
	-- depth of field (subtle, close-ups only)
	local dof = game.Lighting:FindFirstChild("V3_DOF")
	if dof then
		if ex.dof then
			dof.FarIntensity = ex.dof; dof.NearIntensity = 0
			dof.FocusDistance = (lookAt - pos).Magnitude; dof.InFocusRadius = math.max(8, (lookAt - pos).Magnitude * 0.6)
		else
			dof.FarIntensity = 0; dof.NearIntensity = 0
		end
	end
	-- trees
	if ex.wind then FX.wind(t, pos, ex.wind) end
	-- park characters and props not used this frame
	for m in pairs(usedPrev) do
		if not usedNow[m] then m:PivotTo(CF(0, -500, 0)) end
	end
	usedPrev = usedNow
	if PROPS then
		for _, m in pairs(PROPS) do
			if typeof(m) == "Instance" then
				if not propUsed[m] then m:PivotTo(CF(0, -600, 0)) end
			elseif type(m) == "table" then
				for _, pc in ipairs(m) do if not propUsed[pc] then pc:PivotTo(CF(0, -600, 0)) end end
			end
		end
	end
	FX.finish()
	-- camera (rolled for the portrait capture)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local vp = cam.ViewportSize
	cam.FieldOfView = math.deg(2 * math.atan(math.tan(rad(f) / 2) * vp.Y / vp.X))
	cam.CFrame = camCF * CFrame.Angles(0, 0, rad(90))
	return string.format("%d|%.1f", table.find(SHOTS, sh) or 0, f)
end

return "v4_frame loaded"
