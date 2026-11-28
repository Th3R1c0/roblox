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
local function heroLook(t)
	if t < T.yellow then return nil end
	if t < T.blue then return "skin" end
	if t < T.green then return "skinShirt" end
	return "noob"
end
V3.T = T

-- punches (zoom) and bumps (shake) on keywords
local PUNCH = { 1.58, 5.30, 8.24, 9.82, 10.58, 15.90, 17.48, 18.70, 19.26, 21.30, 21.90, 22.64, 24.10, 26.36, 29.74, 31.06, 33.72, 35.32, 35.98,
	38.34, 39.34, 40.36, 42.16, 44.56, 46.50, 48.02, 50.36, 52.18, 54.00, 55.58, 57.04, 59.84, 60.24, 61.12, 62.42, 64.04, 68.30, 70.46, 72.28, 73.52, 77.18, 80.16 }
local BUMP = { { 9.82, "Bump", 0.6 }, { 17.48, "Bump", 0.5 }, { 22.64, "Bump", 0.4 }, { 26.36, "Bump", 0.8 }, { 31.06, "Bump", 0.4 }, { 35.98, "Bump", 0.4 },
	{ 38.34, "Explosion", 0.35 }, { 39.34, "Explosion", 0.35 }, { 40.36, "Explosion", 0.4 }, { 42.16, "Explosion", 0.5 }, { 44.56, "Bump", 0.5 },
	{ 46.50, "Bump", 0.5 }, { 48.02, "Bump", 0.8 }, { 52.18, "Bump", 0.4 }, { 53.6, "Earthquake", 0.6 }, { 59.84, "Bump", 0.6 }, { 62.42, "Explosion", 0.4 },
	{ 68.30, "Bump", 0.6 }, { 70.46, "Bump", 0.7 }, { 73.52, "Bump", 0.5 } }

---------------------------------------------------------------------------------------------
-- shots: {start, end, fn(t, u) -> pos, look, fov, extra}
---------------------------------------------------------------------------------------------
local HERO = function() return A("rc_hero") end
local SHOTS = {}
local function shot(a, b, fn) table.insert(SHOTS, { a, b, fn }) end

local function heroAtTable(t, o)
	o = o or {}
	local hp = HERO()
	return put("hero", hp.X + (o.dx or 0), LAWN, hp.Z + (o.dz or 0), o.yaw or 0, { anim = o.anim or "idle", at = o.at, pose = o.pose, face = o.face or "neutral", look = heroLook(t), noBlink = o.noBlink }, t)
end

-- 1. Opening: Auckland from the harbour, past the Sky Tower, over Albert Park and the Clock Tower, down onto the hero's face
shot(0, 4.3, function(t)
	quadLife(t)
	heroAtTable(t, { face = "smile" })
	local p, l, f = spline({
		{ 0.0, V(-760, 360, -1900), V(-380, 170, -720), 58 },
		{ 1.3, V(-560, 290, -1080), V(-300, 120, -500), 60 },
		{ 2.3, V(-300, 270, -560), V(-120, 40, -250), 62 },
		{ 3.2, V(-60, 230, -260), V(0, 40, 0), 60 },
		{ 3.75, V(0, 60, -30), V(0, 6, 30), 56 },
		{ 4.3, V(0, 5.4, 26.6), V(0, 4.9, 33), 48 },
	}, t)
	return p, l, f, { wind = 1.2, dof = (t > 3.9) and 0.15 or nil }
end)

-- 2. The Boat Club carries their oars down Symonds Street
shot(4.3, 6.42, function(t, u)
	local X = 176
	local z0 = -40 + (t - 4.3) * 7
	for i = 1, 4 do
		local id = "boat" .. i
		local z = z0 - (i - 1) * 5
		local m = put(id, X + ((i % 2 == 0) and 1.2 or -1.2), 0.9, z, pi, { anim = "walk", at = t * 1.1 + i * 0.2, pose = POSE.carryShoulder, face = (i == 2) and "smug" or "determined" }, t)
		if m then
			local sh = m.Torso.CFrame * CF(1.3, 1.6, 0)
			prop("oar" .. i, CF(sh.Position) * CFrame.Angles(0, pi, 0) * CFrame.Angles(rad(8), rad(10), 0) * CF(0, 0, 1.5))
		end
	end
	-- pedestrians on the footpath and opposite side
	for i = 1, 6 do
		local dir = (i % 2 == 0) and 1 or -1
		local z = ((i * 31 + t * 5 * dir) % 160) - 60
		put("v" .. (40 + i), (dir > 0) and 172 or 222, 0.9, z, dir > 0 and pi or 0, { anim = "walk", at = t + i }, t)
	end
	local p, l, f = move(t, 4.3, 6.42, V(170, 4, z0 + 19), V(176, 4.5, z0 - 6), V(169.5, 4.6, z0 + 15), V(176, 5, z0 - 6), 58, 52)
	return p, l, f, { wind = 1 }
end)

-- 3. The Chess Association can only walk in L shapes
shot(6.42, 8.86, function(t)
	quadLife(t, { skip = { chess1 = true, chess2 = true }, visitors = 50 })
	-- L walk: 2 squares forward, 1 sideways, snapping 90 degree turns; squares of 4 studs
	local function lwalk(id, x0, z0, phase, dirSign)
		local cycle = 1.2
		local tt = t - 6.42 + phase
		local n = math.floor(tt / cycle)
		local fr = (tt % cycle) / cycle
		local x, z = x0, z0
		for k = 0, n - 1 do
			z += -8 * dirSign; x += 4 * ((k % 2 == 0) and 1 or -1)
		end
		local yaw, nx, nz
		if fr < 0.6 then
			local uu = fr / 0.6
			nz = z - 8 * dirSign * uu; nx = x
			yaw = (dirSign > 0) and 0 or pi
		else
			local uu = (fr - 0.6) / 0.4
			nz = z - 8 * dirSign; nx = x + 4 * ((n % 2 == 0) and 1 or -1) * uu
			yaw = ((n % 2 == 0) and -pi / 2 or pi / 2)
		end
		put(id, nx, PATH, nz, yaw, { anim = "walk", at = tt * 1.6, face = "suspicious", pose = { ["Right Shoulder"] = R(0, 0, 0), ["Left Shoulder"] = R(0, 0, 0) } }, t)
		-- glowing L trail on the ground
		FX.p(CF(nx, 0.85, nz + 4 * dirSign), V(0.5, 0.1, 8), C(255, 230, 0), M.Neon)
		return nx, nz
	end
	local x1, z1 = lwalk("chess1", -8, 6, 0, 1)
	lwalk("chess2", -2, 8, 0.25, 1)
	lwalk("chess3", 4, 6, 0.5, 1)
	local c = V(-1, 0, 4 - (t - 6.42) * 5.5)
	local p, l = orbit(c, -30 + (t - 6.42) * 22, 20, 22, 0)
	return p, l, 60, { wind = 1 }
end)

-- 4. The Law Students Society objected to the rain. It kept raining. They're still appealing.
shot(8.86, 12.97, function(t)
	local s = A("LAW STUDENTS' SOCIETY_front")
	quadLife(t, { skip = { law1 = true, law2 = true, law3 = true }, visitors = 30 })
	local obj = t > 9.8
	put("law1", s.X - 2, LAWN, s.Z + 3, pi + 0.2, { anim = "idle", pose = obj and POSE.pointUp or nil, face = (t > 11.1) and "furious" or (obj and "angry" or "suspicious") }, t)
	put("law3", s.X + 2.5, LAWN, s.Z + 3.5, pi - 0.25, { anim = "idle", pose = obj and POSE.pointUp or nil, face = "furious" }, t)
	local appeal = t > 12.0
	put("law2", s.X + 0.3, LAWN, s.Z + 6, pi, { anim = "idle", pose = appeal and POSE.holdOut or nil, face = appeal and "cry" or "smug" }, t)
	local law2 = ch("law2")
	if appeal and law2 then FX.tears(law2.Head, t) end
	FX.rain(V(s.X, 0, s.Z + 6), t, 300, 30)
	local p, l, f
	if t < 11.1 then
		p, l, f = move(t, 8.86, 11.1, V(s.X + 6, 4, s.Z + 22), V(s.X, 4.5, s.Z + 4), V(s.X + 3, 4.6, s.Z + 13), V(s.X - 0.5, 5.2, s.Z + 3.5), 58, 50)
	elseif t < 12.0 then
		-- tilt up into the rain
		p, l, f = move(t, 11.1, 12.0, V(s.X + 3, 4.6, s.Z + 13), V(s.X - 0.5, 5.2, s.Z + 3.5), V(s.X + 2, 3, s.Z + 14), V(s.X - 4, 40, s.Z - 20), 50, 64)
	else
		p, l, f = move(t, 12.0, 12.97, V(s.X + 1.2, 5.4, s.Z + 12.5), V(s.X + 0.3, 5.2, s.Z + 6), V(s.X + 0.6, 5.3, s.Z + 10), V(s.X + 0.3, 5.0, s.Z + 6), 46, 40)
	end
	return p, l, f, { light = "rain", dof = (t > 12) and 0.2 or nil }
end)

-- 5. And the Engineering Society hasn't taken off their hi-vis since O-Week.
shot(12.97, 16.46, function(t)
	quadLife(t, { skip = { eng1 = true, eng2 = true, eng3 = true }, visitors = 40 })
	local b = A("ENGINEERING SOCIETY_back")
	put("eng1", b.X - 3, LAWN, b.Z + 0.5, pi, { anim = "idle", pose = (t > 14.6) and POSE.armsUp or nil, face = "determined" }, t)
	put("eng2", b.X + 3, LAWN, b.Z + 0.5, pi, { anim = "idle", face = "smile" }, t)
	put("eng3", b.X + 0.2, LAWN, b.Z + 9, pi - 0.3, { anim = "idle", pose = { ["Right Shoulder"] = R(0, 0, rad(60)) }, face = "grin" }, t)
	-- glints on the reflective stripes
	for _, id in ipairs({ "eng1", "eng2", "eng3" }) do
		local m = ch(id)
		if m then FX.sparkles(m.Torso.Position + V(0, 0.2, 0), 1.6, t, 4, C(255, 255, 240), #id) end
	end
	local p, l, f
	if t < 15.5 then
		local c = V(b.X, 0, b.Z + 4)
		p, l = orbit(c, 25 - (t - 12.97) * 16, 19 - (t - 12.97) * 1.2, 10, 4)
		f = 56
	else
		-- whip to the O-Week poster
		p, l, f = move(t, 15.5, 16.46, V(b.X + 4, 5.5, b.Z + 14), V(b.X, 4.5, b.Z + 4), V(41, 5, 9), V(42, 4, -6), 56, 50, easeOut)
	end
	return p, l, f, { wind = 1 }
end)

-- 6. Every club at UoA is huge.
shot(16.46, 18.0, function(t)
	quadLife(t)
	heroAtTable(t, { face = "bored" })
	local p, l, f = move(t, 16.46, 18.0, V(-50, 6, 46), V(-10, 4, -10), V(-30, 48, 78), V(0, 0, -20), 60, 66)
	return p, l, f, { wind = 1 }
end)

-- 7. Every club except one. (whip to the lonely table, tumbleweed)
shot(18.0, 19.15, function(t)
	quadLife(t)
	heroAtTable(t, { face = (t > 18.6) and "sad" or "bored" })
	local tw = -14 + (t - 18.0) * 11
	prop("tumble", CF(tw, 1.8, 24) * CFrame.Angles(0, 0, -(t - 18) * 5))
	local p, l, f
	if t < 18.42 then
		p, l, f = move(t, 18.0, 18.42, V(-30, 48, 78), V(0, 0, -20), V(-6, 10, 10), V(0, 3, 30), 66, 58, easeIn)
	else
		p, l, f = move(t, 18.42, 19.15, V(-6, 8, 12), V(0, 3, 30), V(-4, 6, 16), V(0, 3.5, 31), 58, 52, easeOut)
	end
	return p, l, f
end)

-- 8. The Roblox Club. (push on the pizza-box sign)
shot(19.15, 20.08, function(t)
	quadLife(t, { visitors = 20 })
	heroAtTable(t, { face = "smile", pose = POSE.shrug })
	FX.sparkles(V(0, 3.4, 28), 2.6, t, 10)
	local p, l, f = move(t, 19.15, 20.08, V(-3, 3.6, 21), V(0, 3, 28.5), V(-1, 3.2, 24.2), V(0, 3, 28.5), 54, 46)
	return p, l, f, { dof = 0.2 }
end)

-- 9. Brand new.
shot(20.08, 20.72, function(t)
	quadLife(t, { visitors = 20 })
	heroAtTable(t, { face = "happy", pose = POSE.holdOut })
	FX.sparkles(V(0, 5.5, 33), 3.2, t, 12)
	local p, l = orbit(V(0, 0, 33), 180 - 25 + (t - 20.08) * 20, 11, 5.5, 4.5)
	return p, l, 52
end)

-- 10. Members: one. (clipboard close-up)
shot(20.72, 21.7, function(t)
	quadLife(t, { visitors = 10 })
	heroAtTable(t, { face = "neutral", pose = POSE.headDown })
	local p, l, f = move(t, 20.72, 21.7, V(-1.4, 7.5, 27.5), V(-1.4, 2.9, 30), V(-1.4, 5.4, 28.8), V(-1.4, 2.9, 30), 50, 42)
	return p, l, f, { dof = 0.25 }
end)

-- 11. Me.
shot(21.7, 22.2, function(t)
	quadLife(t, { visitors = 10 })
	heroAtTable(t, { face = "grin", anim = "idle", pose = POSE.selfPoint })
	local p, l, f = move(t, 21.7, 22.2, V(0.6, 5.2, 26.8), V(0, 4.8, 33), V(0.3, 5.1, 28.2), V(0, 4.9, 33), 48, 44)
	return p, l, f, { dof = 0.2 }
end)

-- 12. But I have a mission. (low angle, determined)
shot(22.2, 23.1, function(t)
	quadLife(t, { visitors = 20 })
	heroAtTable(t, { face = "determined" })
	local p, l, f = move(t, 22.2, 23.1, V(2.8, 2.9, 29.2), V(0, 5.8, 33), V(2.2, 3.2, 29.6), V(0, 5.6, 33), 56, 48)
	return p, l, f, { roll = rad(-6) }
end)

-- 13. I'm going to make this the biggest Roblox club in New Zealand. (arms up, crane back to the Clock Tower)
shot(23.1, 25.72, function(t)
	quadLife(t)
	heroAtTable(t, { face = "laugh", anim = "idle", pose = (t > 24.0) and POSE.armsUp or POSE.pointUp })
	FX.sparkles(V(0, 7, 33), 4, t, 14)
	local p, l, f = spline({
		{ 23.1, V(0, 4.5, 26.5), V(0, 5.5, 33), 50 },
		{ 24.1, V(0, 6.5, 22), V(0, 6, 33), 56 },
		{ 25.72, V(0, 26, 4), V(0, 40, -128), 64 },
	}, t)
	return p, l, f, { wind = 1 }
end)

-- 14. And I'm going to convert everyone to Roblox. (evil grin, fast push to extreme close-up)
shot(25.72, 27.88, function(t)
	quadLife(t, { visitors = 30 })
	heroAtTable(t, { face = "evil", noBlink = true, pose = { ["Right Shoulder"] = R(0, rad(30), rad(60)), ["Left Shoulder"] = R(0, rad(-30), rad(-60)) } })
	FX.sparkles(V(0, 4.5, 33), 3, t, 10, C(255, 220, 60))
	local p, l, f = move(t, 25.72, 27.88, V(0, 6.4, 19), V(0, 4.8, 33), V(0, 5.3, 29.6), V(0, 4.9, 33), 54, 38, function(u) return easeIn(u) * 0.4 + ease(u) * 0.6 end)
	return p, l, f, { roll = rad(4 * math.sin(t * 2)), dof = 0.3 }
end)

-- 15. Clubs Expo. The Quad, right under the Clock Tower.
shot(27.88, 30.42, function(t)
	quadLife(t)
	heroAtTable(t, { face = "smile" })
	local p, l, f
	if t < 29.4 then
		p, l, f = move(t, 27.88, 29.4, V(30, 60, 70), V(0, 4, -20), V(10, 14, 0), V(0, 12, -40), 64, 60)
	else
		p, l, f = move(t, 29.4, 30.42, V(10, 14, 0), V(0, 12, -40), V(14, 3, -2), V(0, 120, -128), 60, 70, easeOut)
	end
	return p, l, f, { wind = 1 }
end)

-- 16. My sign was a Domino's box.
shot(30.42, 31.96, function(t)
	quadLife(t, { visitors = 20 })
	heroAtTable(t, { face = "smug", pose = { ["Right Shoulder"] = R(0, 0, rad(40)) } })
	local p, l = orbit(V(0, 0, 28.2), 180 - 40 + (t - 30.42) * 30, 7 - (t - 30.42) * 1.2, 3.4, 2.7)
	return p, l, 50, { dof = 0.2 }
end)

-- 17. A first-year asked if Roblox was a café on Princes Street. (over the hero's shoulder)
shot(31.96, 34.92, function(t)
	quadLife(t, { visitors = 30, skip = { v1 = true } })
	heroAtTable(t, { face = "happy" })
	local arrive = prog(t, 31.96, 32.8)
	local fz = lerp(12, 25.2, easeOut(arrive))
	local asking = t > 32.4
	put("firstyear", 0.6, LAWN, fz, pi, { anim = (arrive < 1) and "walk" or "idle", at = t * 1.4, face = asking and talk(t) or "confused",
		pose = (t > 33.6) and { ["Right Shoulder"] = R(0, 0, rad(30)), Neck = R(0, 0, rad(12)) } or nil }, t)
	local p, l, f = move(t, 31.96, 34.92, V(2.2, 6.2, 37), V(0.5, 4.6, 25), V(1.8, 5.8, 35.5), V(0.6, 4.7, 25.2), 52, 44)
	return p, l, f, { dof = 0.15 }
end)

-- 18. "Yes. Join it."
shot(34.92, 35.84, function(t)
	quadLife(t, { visitors = 20 })
	heroAtTable(t, { face = talk(t), noBlink = true, pose = POSE.pointFwd })
	put("firstyear", 0.6, LAWN, 25.2, pi, { anim = "idle", face = "confused" }, t)
	local p, l, f = move(t, 34.92, 35.84, V(-1.2, 5.2, 26.2), V(0, 4.9, 33), V(-0.6, 5.1, 27.6), V(0, 4.9, 33), 46, 40)
	return p, l, f, { dof = 0.25 }
end)

-- 19. She didn't. (she walks off fast, sweat drop on the hero)
shot(35.84, 36.5, function(t)
	quadLife(t, { visitors = 20 })
	local hero = heroAtTable(t, { face = "embarrassed", pose = POSE.pointFwd })
	local go = prog(t, 35.84, 36.5)
	put("firstyear", 0.6 + go * 6, LAWN, 25.2 - go * 9, -2.4, { anim = "walk", at = t * 2.2, face = "side_eye" }, t)
	if hero then FX.sweat(hero.Head, t) end
	local p, l, f = move(t, 35.84, 36.5, V(5, 5.5, 22), V(0, 4.5, 32), V(4.2, 5.3, 23.5), V(0, 4.6, 32.5), 52, 48)
	return p, l, f
end)

-- 20. Then it started happening to me. (looks at hands)
shot(36.5, 37.82, function(t)
	quadLife(t, { visitors = 20 })
	local hero = heroAtTable(t, { face = (t > 37.2) and "shocked" or "worried", noBlink = true, pose = POSE.handsLook })
	local p, l, f = move(t, 36.5, 37.82, V(3.5, 6.5, 25.5), V(0, 4, 33), V(1.6, 5.6, 28.4), V(0, 4.2, 32.6), 54, 44)
	return p, l, f, { dof = 0.2, ominous = true }
end)

-- 21. My skin went yellow. My shirt went blue. My pants went green. (transformation with conversion bursts)
shot(37.82, 40.88, function(t)
	quadLife(t, { visitors = 20 })
	local face = (t < T.yellow) and "shocked" or (t < T.blue and "scared" or (t < T.green and "shocked" or (t < 40.6 and "surprised" or "grin")))
	local hero = heroAtTable(t, { face = face, noBlink = true, pose = (t < T.green) and POSE.handsLook or POSE.armsUp })
	local hp = HERO()
	for _, at in ipairs({ T.yellow, T.blue, T.green }) do FX.convert(V(hp.X, LAWN, hp.Z), at, t, 0.8) end
	FX.sparkles(V(hp.X, 4, hp.Z), 3.5, t, 8)
	local ang = -50 + (t - 37.82) * 32
	local p, l = orbit(V(hp.X, 0, hp.Z), 180 + ang, 9.5 - (t - 37.82) * 0.6, 6.6, 3.8)
	-- frame the body part being changed
	local ly = (t < T.blue) and 4.8 or (t < T.green and 3.6 or 2.6)
	l = V(hp.X, ly, hp.Z)
	return p, l, 52
end)

-- 22. Roblox isn't a club. It's contagious. (wave spreads, the nearest people turn yellow)
shot(40.88, 42.88, function(t)
	local spread = t > T.contagious
	quadLife(t, { visitors = 36, conv = nil })
	heroAtTable(t, { face = "evil", noBlink = true, pose = POSE.holdOut })
	local hp = HERO()
	FX.ring(V(hp.X, LAWN, hp.Z), T.contagious, t, 0.9, 1, 60, NOOB.y, 1.4)
	FX.ring(V(hp.X, LAWN, hp.Z), T.contagious + 0.1, t, 0.9, 1, 45, NOOB.b, 1.0)
	FX.ring(V(hp.X, LAWN, hp.Z), T.contagious + 0.2, t, 0.9, 1, 32, NOOB.g, 0.8)
	if spread then
		-- people the ring has reached turn yellow
		local r = 60 * (1 - (1 - prog(t, T.contagious, T.contagious + 0.9)) ^ 3)
		for _, m in pairs(workspace.Visitors:GetChildren()) do
			if usedNow[m] then
				local d = (m.HumanoidRootPart.Position - V(hp.X, 3, hp.Z)).Magnitude
				if d < r then
					m.Head.Color = NOOB.y
					m:SetAttribute("look", "head")
				end
			end
		end
	end
	local p, l, f
	if t < 41.9 then
		p, l, f = move(t, 40.88, 41.9, V(0, 5, 27.5), V(0, 4.9, 33), V(0, 5.2, 26.2), V(0, 4.9, 33), 44, 48)
	else
		p, l, f = move(t, 41.9, 42.88, V(0, 5.2, 26.2), V(0, 4.9, 33), V(0, 30, 5), V(0, 0, 25), 48, 66, easeOut)
	end
	return p, l, f
end)

-- 23. First, the Boat Club. Now their oars are blocks. (rowing a blocky boat across the lawn)
shot(42.88, 45.12, function(t)
	local bx, bz = -55 + (t - 42.88) * 3, 52
	prop("boat", CF(bx, LAWN, bz) * CFrame.Angles(0, -pi / 2, 0))
	for i = 1, 4 do
		local sx = bx + 9 - i * 4.5
		local m = put("boat" .. i, sx, LAWN + 0.2, bz, -pi / 2, { anim = "sit", at = 0.3, pose = rowPose(t, 0), look = "skin", face = (i % 2 == 0) and "laugh" or "happy" }, t)
		if m then
			local hcf = hand(m, "R")
			local a = math.sin(t * 5) * 0.6
			prop("boar" .. i, CF(hcf.Position) * CFrame.Angles(0, -pi / 2 + a * 0.6, 0) * CFrame.Angles(rad(-25), 0, 0) * CF(0, 0, -1))
		end
	end
	quadLife(t, { visitors = 30, skip = { boat1 = true, boat2 = true } })
	FX.sparkles(V(bx, 3, bz - 6), 5, t, 10)
	local p, l, f
	if t < 43.9 then
		p, l, f = move(t, 42.88, 43.9, V(bx - 14, 7, bz - 18), V(bx, 2.5, bz), V(bx - 6, 5, bz - 15), V(bx, 2.5, bz), 60, 56)
	else
		p, l, f = move(t, 43.9, 45.12, V(bx + 2, 4.5, bz - 11), V(bx - 1, 2.5, bz - 5), V(bx + 1, 3.6, bz - 9), V(bx - 1, 2.4, bz - 5.2), 50, 42)
	end
	return p, l, f, { wind = 1 }
end)

-- 24. The Chess Association plays on a baseplate.
shot(45.12, 47.08, function(t)
	local O = A("baseplate")
	local positions = { { -15, 15 }, { -3, 15 }, { 3, 9 }, { -9, 9 }, { 9, 9 }, { -15, -15 }, { -3, -15 }, { 9, -9 }, { -9, -9 }, { 3, -3 } }
	for i, pc in ipairs(PROPS.chess) do
		local q = positions[i]
		local hop = (i == 3) and math.max(0, math.sin((t - 45.12) * 3)) * 4 or 0
		propUsed[pc] = true
		pc:PivotTo(CF(O.X + q[1], 0.4 + hop, O.Z + q[2]))
	end
	put("chess1", O.X - 15, 0.4, O.Z + 3, -pi / 2, { anim = "idle", look = "skin", face = "suspicious", pose = POSE.pointFwd }, t)
	put("chess2", O.X + 15, 0.4, O.Z - 3, pi / 2, { anim = "idle", look = "skin", face = "smug" }, t)
	put("chess3", O.X + 3, 0.4, O.Z + 16, 0, { anim = "idle", look = "skin", face = "side_eye", pose = POSE.headDown }, t)
	FX.sparkles(V(O.X, 2, O.Z - 30), 5, t, 8)
	local p, l, f = move(t, 45.12, 47.08, V(O.X + 30, 40, O.Z + 46), V(O.X, 0, O.Z), V(O.X + 16, 16, O.Z + 30), V(O.X, 2, O.Z), 62, 58)
	return p, l, f
end)

-- 25. The Law Students Society lost a case on purpose, just to replay the obby.
shot(47.08, 50.75, function(t)
	local J = A("judge")
	local L1, L2 = A("counselL"), A("counselR")
	local bang = math.max(0, math.sin((t - 47.8) * 18)) * (t > 47.8 and t < 48.3 and 1 or 0)
	put("judge", J.X, 4.6, J.Z, pi, { anim = "idle", face = (t > 48.0) and "angry" or "bored", pose = { ["Right Shoulder"] = R(0, 0, rad(60 + bang * 50)) } }, t)
	local run = prog(t, 49.0, 50.75)
	if t < 48.9 then
		put("law1", L1.X, 0, L1.Z, pi, { anim = "idle", look = "skin", face = (t > 48.1) and "laugh" or "nervous", pose = (t > 48.1) and POSE.armsUp or nil }, t)
	else
		-- runs to the obby and jumps up the steps
		local O = A("courtObby")
		local k = math.floor(run * 8)
		local fr = (run * 8) % 1
		local sx = O.X - (k % 2) * 6
		local sy = 3 + k * 3.4 + math.sin(fr * pi) * 2.5
		local sz = 22 - k * 6
		local p0 = V(L1.X, 0, L1.Z)
		local tgt = V(sx, sy - 2.5, sz)
		local pos = (run < 0.12) and p0:Lerp(tgt, run / 0.12) or tgt
		put("law1", pos.X, pos.Y, pos.Z, yawTo(pos.X, pos.Z, O.X - 3, -26), { anim = (run < 0.12) and "walk" or "jump", at = t * 2, look = "skin", face = "laugh" }, t)
	end
	put("law2", L2.X, 0, L2.Z, pi, { anim = "idle", look = "skin", face = (t > 48.1) and "shocked" or "smug" }, t)
	put("law3", L1.X - 4, 0, L1.Z + 1, pi, { anim = "idle", look = "skin", face = (t > 48.1) and "happy" or "neutral" }, t)
	local p, l, f
	if t < 48.9 then
		p, l, f = move(t, 47.08, 48.9, V(J.X - 12, 11, J.Z + 38), V(J.X, 8, J.Z), V(J.X - 4, 10, J.Z + 15), V(J.X, 9, J.Z), 60, 52)
	else
		local O = A("courtObby")
		local law1 = ch("law1")
		local tp = law1 and law1.HumanoidRootPart.Position or O
		p, l, f = V(tp.X - 22, tp.Y + 4, tp.Z + 10), tp + V(0, 1, 0), 58
	end
	return p, l, f, { light = "interior" }
end)

-- 26. The Dessert Society bakes cakes that respawn.
shot(50.75, 52.77, function(t)
	quadLife(t, { skip = { dessert1 = true, dessert2 = true, dessert3 = true, }, visitors = 0, conv = "skin" })
	local tb = A("DESSERT SOCIETY_table")
	local b = A("DESSERT SOCIETY_back")
	local gone = t > T.cakesGone and t < T.respawn
	if not gone then prop("cake", CF(tb.X, tb.Y + 0.1, tb.Z)) end
	if t > T.cakesGone then FX.poof(V(tb.X, tb.Y + 1, tb.Z), T.cakesGone, t) end
	if t > T.respawn then
		FX.sparkles(V(tb.X, tb.Y + 1, tb.Z), 2, t, 10, C(160, 230, 255))
		FX.ring(V(tb.X, tb.Y, tb.Z), T.respawn, t, 0.6, 0.5, 5, C(120, 220, 255), 0.4)
	end
	local cheer = t > T.respawn
	put("dessert1", b.X - 2.6, LAWN, b.Z, pi, { anim = "idle", look = "skin", face = cheer and "love" or "happy", pose = cheer and cheerPose(t, 1) or nil }, t)
	put("dessert2", b.X + 2.6, LAWN, b.Z, pi, { anim = "idle", look = "skin", face = cheer and "laugh" or "smile", pose = cheer and cheerPose(t, 2) or nil }, t)
	put("dessert3", b.X + 6, LAWN, b.Z + 2.5, pi + 0.9, { anim = "idle", look = "skin", face = gone and "shocked" or "happy" }, t)
	local p, l, f = move(t, 50.75, 52.77, V(tb.X + 5, 10, tb.Z + 13), V(tb.X, 3.4, tb.Z), V(tb.X + 2, 8, tb.Z + 7.5), V(tb.X, 3.6, tb.Z), 54, 46)
	return p, l, f, { dof = 0.15 }
end)

-- 27. By Friday, Kate Edger was yellow.
shot(52.77, 54.47, function(t)
	quadLife(t, { fans = true, visitors = 60, conv = "skin" })
	local k = A("kateEdger")
	local p, l, f = move(t, 52.77, 54.47, V(60, 5, -20), V(128, 14, 30), V(78, 22, -16), V(128, 26, 30), 62, 66)
	return p, l, f, { wind = 1 }
end)

-- 28. The General Library had a lobby. (spawn pad, people popping in)
shot(54.47, 56.02, function(t)
	local S = A("libSpawn")
	for i = 1, 10 do
		local tspawn = 54.4 + i * 0.13
		if t > tspawn then
			local a = i * 2.3
			local r = (i == 1) and 0 or 3.5
			local id = "fan" .. i
			put(id, S.X + math.cos(a) * r, 1, S.Z + math.sin(a) * r, pi + math.sin(i) * 0.5, { anim = "idle", face = (i % 2 == 0) and "happy" or "smile", pose = (i % 3 == 0) and wavePose(t, i) or nil }, t)
			if t < tspawn + 0.5 then FX.burst(V(S.X + math.cos(a) * r, 3, S.Z + math.sin(a) * r), tspawn, t, { n = 10, speed = { 6, 10 }, life = 0.4, s0 = 0.4, s1 = 0, seed = i, colors = { C(120, 220, 255), C(255, 255, 255) } }) end
		end
	end
	for i = 11, 22 do
		local q = i - 11
		put("fan" .. i, S.X - 16 + (q % 6) * 6.5, 0, S.Z + 18 + (q // 6) * 5, pi, { anim = "idle", face = "bored" }, t)
	end
	local p, l, f = move(t, 54.47, 56.02, V(S.X + 6, 16, S.Z + 44), V(S.X, 6, S.Z - 10), V(S.X + 2, 12, S.Z + 30), V(S.X, 8, S.Z - 30), 64, 58)
	return p, l, f, { light = "interior" }
end)

-- 29. Level two was a speed run.
shot(56.02, 57.47, function(t)
	local L2 = A("libL2")
	local xs = {}
	for i = 1, 4 do
		local run = (t - 56.02) * 13 + i * 6
		local k = math.clamp(math.floor(run / 9), 0, 10)
		local fr = (run / 9) % 1
		local x = L2.X + run
		local y = 24 + (k % 3) * 1.5 + math.sin(fr * pi) * 3
		local z = L2.Z + ((k % 2 == 0) and -5 or 5) + i * 0.6
		put("fan" .. (30 + i), x, y - 1.0, z, -pi / 2, { anim = (math.sin(fr * pi) > 0.3) and "jump" or "walk", at = t * 3, face = "determined" }, t)
		FX.dust(V(x + 1, y - 1, z), t, V(-1, 0, 0), i)
		xs[i] = x
	end
	local cx = (xs[1] + xs[4]) / 2
	return V(cx + 4, 30, L2.Z + 22), V(cx + 2, 25, L2.Z), 60, { light = "interior", speedlines = true }
end)

-- 30. The bus stops on Symonds Street said, "Please wait. Server full."
shot(57.47, 60.45, function(t)
	local S = A("busStop1")
	for i = 1, 16 do
		put("fan" .. (40 + i), S.X - 1.5 - (i % 2) * 2, 0.9, S.Z - 6 + i * 2.2, 0, { anim = "idle", face = (t > T.server) and ((i % 2 == 0) and "shocked" or "sad") or "bored" }, t)
	end
	for i = 1, 6 do put("fan" .. (70 + i), S.X + 12 + (i % 2) * 2, 0.9, S.Z - 30 + i * 9, pi, { anim = "walk", at = t + i }, t) end
	local p, l, f
	if t < 59.0 then
		p, l, f = move(t, 57.47, 59.0, V(S.X + 18, 9, S.Z + 40), V(S.X, 4, S.Z), V(S.X + 12, 8, S.Z + 22), V(S.X + 4, 7, S.Z + 9), 62, 56)
	else
		p, l, f = move(t, 59.0, 60.45, V(S.X + 12, 8, S.Z + 22), V(S.X + 4, 7, S.Z + 9), V(S.X + 11, 8.6, S.Z + 12.5), V(S.X + 5, 8.6, S.Z + 9), 56, 46, easeOut)
	end
	return p, l, f, { wind = 1 }
end)

-- 31. Two hundred members. Five hundred. The whole university.
shot(60.45, 63.18, function(t)
	quadLife(t, { fans = true, visitors = 80, conv = "skin" })
	heroAtTable(t, { face = "laugh", pose = cheerPose(t, 0) })
	FX.confetti(V(0, 0, 10), 40, t, 70)
	local p, l, f = spline({
		{ 60.45, V(0, 7, 18), V(0, 4, 33), 58 },
		{ 61.4, V(10, 20, 48), V(0, 2, 10), 62 },
		{ 63.18, V(70, 150, 170), V(0, 0, -20), 64 },
	}, t)
	return p, l, f, { wind = 1 }
end)

-- 32. But I'm not stopping at UoA. (hero on the forecourt looking at the city)
shot(63.18, 64.62, function(t)
	put("hero", -112, 0.6, -330, yawTo(-112, -330, -380, -720), { anim = "idle", face = "determined", look = "noob", pose = (t > 63.9) and POSE.pointFwd or nil }, t)
	local p, l, f = move(t, 63.18, 64.62, V(-103, 5.5, -317), V(-380, 120, -720), V(-106, 5.6, -321), V(-380, 150, -720), 58, 50)
	return p, l, f, { wind = 1.4 }
end)

-- 33. Next is Auckland. Then Wellington. Then the whole of New Zealand. (aerial; the map takes over in the edit)
shot(64.62, 67.72, function(t)
	local p, l, f = spline({
		{ 64.62, V(-150, 200, -300), V(-380, 150, -720), 60 },
		{ 66.0, V(-300, 600, -200), V(-380, 0, -900), 66 },
		{ 67.72, V(-400, 1500, 0), V(-400, 0, -1100), 70 },
	}, t)
	return p, l, f
end)

-- 34. And it starts with you. (points at the camera)
shot(67.72, 68.7, function(t)
	quadLife(t, { fans = true, visitors = 60, conv = "skin" })
	heroAtTable(t, { face = "smug", pose = POSE.pointFwd })
	local p, l, f = move(t, 67.72, 68.7, V(0, 5, 22), V(0, 4.9, 33), V(0, 5, 27.4), V(0, 4.9, 33), 56, 44, easeIn)
	return p, l, f, { dof = 0.2 }
end)

-- 35. So this is your sign. (holds the pizza box up)
shot(68.7, 69.67, function(t)
	quadLife(t, { fans = true, visitors = 40, conv = "skin" })
	local hero = heroAtTable(t, { face = "grin", dz = -1.5, pose = POSE.holdOut })
	if hero then
		local c = (hand(hero, "R").Position + hand(hero, "L").Position) / 2
		prop("heldBox", CF(c + V(0, -0.9, -0.9)) * CFrame.Angles(0, pi, 0))
	end
	V3.hideTableBox = true
	local p, l, f = move(t, 68.7, 69.67, V(0.8, 5, 21), V(0, 4.4, 31), V(0.3, 4.8, 23.5), V(0, 4.4, 31), 52, 48)
	return p, l, f
end)

-- 36. Your knees are already stiffening. ("you" walking along the path; the legs lock straight)
local YX, YZ = -40, 60
shot(69.67, 71.03, function(t)
	quadLife(t, { fans = true, visitors = 40, conv = "skin" })
	local stiff = t > 70.46
	local x = YX + math.min(t, 70.46) * 0 + (math.min(t, 70.46) - 69.67) * 4
	put("you", x, LAWN, YZ, -pi / 2 + 0.5, { anim = stiff and "idle" or "walk", at = stiff and 0 or t * 1.6, face = stiff and "shocked" or "neutral", noBlink = stiff,
		pitch = stiff and math.sin(math.min((t - 70.46) * 14, pi)) * -0.12 or nil }, t)
	local you = ch("you")
	if you and stiff then
		FX.burst(you.HumanoidRootPart.Position + V(0, -2, 0), 70.46, t, { n = 14, speed = { 6, 10 }, life = 0.45, s0 = 0.45, s1 = 0, colors = { C(255, 255, 255), C(255, 230, 0) } })
	end
	local cx = YX + (math.min(t, 70.46) - 69.67) * 4
	local p, l, f = move(t, 69.67, 71.03, V(cx + 6, 1.4, YZ - 6), V(cx, 1.6, YZ), V(cx + 5, 3.6, YZ - 7), V(cx, 3.6, YZ), 52, 50)
	return p, l, f, { dof = 0.15 }
end)

-- 37. Your skin is already a little bit yellow.
shot(71.03, 72.72, function(t)
	quadLife(t, { fans = true, visitors = 40, conv = "skin" })
	local x = YX + (70.46 - 69.67) * 4
	local m = put("you", x, LAWN, YZ, -pi / 2 + 0.5, { anim = "idle", face = "scared", noBlink = true, pose = { ["Right Shoulder"] = R(0, rad(-30), rad(80)), Neck = R(rad(-10), 0, 0) } }, t)
	if m then
		local u = prog(t, 71.3, 72.5)
		m.Head.Color = m:GetAttribute("skin0"):Lerp(NOOB.y, u)
		m["Left Arm"].Color = m:GetAttribute("arm0"):Lerp(NOOB.y, u); m["Right Arm"].Color = m:GetAttribute("arm0"):Lerp(NOOB.y, u)
		m:SetAttribute("look", "lerp")
		FX.sweat(m.Head, t)
	end
	local p, l, f = move(t, 71.03, 72.72, V(x + 5.5, 5.4, YZ - 4), V(x, 4.4, YZ), V(x + 3.6, 5, YZ - 2.6), V(x, 4.6, YZ), 48, 42)
	return p, l, f, { dof = 0.2 }
end)

-- 38. Join the UoA Roblox Club. (hero + the converted crowd cheering)
shot(72.72, 74.32, function(t)
	local hp = HERO()
	heroAtTable(t, { face = "laugh", pose = cheerPose(t, 0) })
	for i = 1, 30 do
		local row = (i - 1) // 10
		put("fan" .. i, hp.X - 13.5 + ((i - 1) % 10) * 3, LAWN, hp.Z + 4 + row * 3.2, 0, { anim = "idle", face = ({ "happy", "laugh", "grin" })[(i % 3) + 1], pose = cheerPose(t, i) }, t)
	end
	FX.confetti(V(hp.X, 0, hp.Z), 18, t, 60, 4)
	local p, l, f = move(t, 72.72, 74.32, V(0, 3.5, 20), V(0, 5, 34), V(0, 9, 14), V(0, 5, 36), 58, 64)
	return p, l, f
end)

-- 39. The newest club at the University of Auckland. (wide, Clock Tower)
shot(74.32, 76.37, function(t)
	quadLife(t, { fans = true, visitors = 80, conv = "skin" })
	heroAtTable(t, { face = "happy", pose = wavePose(t, 0) })
	FX.confetti(V(0, 0, 10), 40, t, 50, 8)
	local p, l, f = move(t, 74.32, 76.37, V(-20, 12, 70), V(0, 30, -100), V(-6, 26, 95), V(0, 50, -128), 66, 66)
	return p, l, f, { wind = 1 }
end)

-- 40. Soon, the biggest Roblox club in New Zealand. (rising aerial; the map takes over in the edit)
shot(76.37, 78.47, function(t)
	quadLife(t, { fans = true, visitors = 80, conv = "skin" })
	local p, l, f = spline({
		{ 76.37, V(-6, 30, 100), V(0, 50, -128), 66 },
		{ 77.5, V(60, 300, 400), V(-200, 0, -400), 66 },
		{ 78.47, V(200, 1400, 900), V(-300, 0, -800), 70 },
	}, t)
	return p, l, f
end)

-- 41. Comment the club you'd convert first. Top comment gets part two. (hero waves at the table; join card in the edit)
shot(78.47, 999, function(t)
	quadLife(t, { fans = true, visitors = 60, conv = "skin" })
	heroAtTable(t, { face = talk(t), noBlink = true, pose = wavePose(t, 0) })
	local p, l = orbit(V(0, 0, 33), 180 - 20 + (t - 78.47) * 6, 12, 5.5, 4.4)
	return p, l, 52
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

	-- interior sets exist only while they are on screen (their outer walls showed on the horizon)
	local si = table.find(SHOTS, sh)
	local sets = { LibraryInside = (si == 28 or si == 29), Courtroom = (si == 25), Baseplate = (si == 24) }
	V3.setStore = V3.setStore or ITT.folder("V3Sets", game.ServerStorage)
	for name, on in pairs(sets) do
		local inW = workspace.V3:FindFirstChild(name)
		local inS = V3.setStore:FindFirstChild(name)
		if on and inS then inS.Parent = workspace.V3 elseif not on and inW then inW.Parent = V3.setStore end
	end
	V3.hideTableBox = false
	local pos, lookAt, fov, ex = sh[3](t, u)
	-- table pizza box (hidden while the hero holds the copy)
	local tbox = workspace.V3.Campus.RobloxClub.PizzaBox
	V3.tboxBase = V3.tboxBase or tbox:GetPivot()
	local wantBox = V3.hideTableBox and (V3.tboxBase + V(0, -600, 0)) or V3.tboxBase
	if tbox:GetPivot() ~= wantBox then tbox:PivotTo(wantBox) end

	ex = ex or {}
	-- light
	local want = ex.light or "day"
	if want ~= lastLight then V3.light(want); lastLight = want end
	-- Kate Edger yellow wave (persists)
	local ke = math.clamp((t - T.keYellow) / 0.8, 0, 1)
	if ke ~= lastKE then
		local hgt = ke * 48
		for _, rec in ipairs(V3.KE) do
			local p, col, y0 = rec[1], rec[2], rec[3]
			if y0 <= hgt then
				p.Color = (p.Material == M.Glass) and col:Lerp(NOOB.y, 0.7) or NOOB.y
			else
				p.Color = col
			end
		end
		lastKE = ke
	end
	-- glow on the university buildings and the city
	local g1 = math.clamp((t - 62.2) / 0.5, 0, 1)
	local g2 = math.clamp((t - 64.95) / 0.6, 0, 1)
	local key = string.format("%.2f %.2f", g1, g2)
	if key ~= lastHL then
		V3.HL.ClockTower.FillTransparency = 1 - 0.55 * g1
		V3.HL.GeneralLibrary.FillTransparency = 1 - 0.6 * g1
		V3.HL.SkyTower.FillTransparency = 1 - 0.65 * g2
		V3.HL.CBD.FillTransparency = 1 - 0.45 * g2
		lastHL = key
	end
	-- bus stop boards
	for _, b in ipairs(V3.busStops) do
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

return "v3_frame loaded"
