-- Episode 1 frame function: everything is a pure function of t (seconds of the voice track).
-- _G.ITT.ep.frame(t) poses the whole world and returns "cx,cy,cz,lx,ly,lz" for the capture.
local ITT = _G.ITT
local EP = ITT.ep
local L = EP.L
local V = Vector3.new
local C = Color3.fromRGB

local function S(i) return L[i][1] end -- line start
local function E(i) return L[i][2] end -- line end
local function clamp01(u) return math.clamp(u, 0, 1) end
local function prog(t, a, b) return clamp01((t - a) / math.max(b - a, 1e-3)) end
local function ease(u) u = clamp01(u); return u * u * (3 - 2 * u) end

local NOOB = EP.NOOB
local TALK = { "talk_a", "talk_c", "talk_b", "neutral" }
local function talking(t) return TALK[(math.floor(t / 0.11) % 4) + 1] end

---------------------------------------------------------------------------------------------
-- character helpers
---------------------------------------------------------------------------------------------
local used = {}
local function ch(id) return ITT.char(id) end

-- put a character on the ground at x,z facing yaw (0 = facing -Z, math.pi = facing +Z)
local function put(id, x, z, yaw, o)
	o = o or {}
	local m = ch(id)
	if not m then return end
	used[id] = true
	ITT.place(m, x, z, yaw, o.lift)
	ITT.animate(m, o.anim or "idle", o.at or 0)
	ITT.pose(m, o.pose)
	local face = o.face or m:GetAttribute("defaultFace") or "neutral"
	if m:GetAttribute("face") ~= face then ITT.setFace(m, face) end
	return m
end

local function yawTo(fromX, fromZ, toX, toZ)
	local dx, dz = toX - fromX, toZ - fromZ
	return math.atan2(-dx, -dz)
end

-- walk along a polyline at speed (studs/s) starting at t0; returns x, z, yaw, walking
local function walkPath(pts, t0, speed, t)
	local d = math.max(0, (t - t0) * speed)
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local seg = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		if d <= seg then
			local u = d / seg
			return a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, yawTo(a[1], a[2], b[1], b[2]), (t >= t0)
		end
		d -= seg
	end
	local a, b = pts[#pts - 1], pts[#pts]
	return b[1], b[2], yawTo(a[1], a[2], b[1], b[2]), false
end

local function walkAt(t, t0, speed) return ((t - t0) * speed / 14.5) end

-- colours: { skin=, shirt=, pants=, arms= } (missing = the character's own)
local function colours(id, c)
	local m = ch(id)
	if not m then return end
	local skin = c.skin or m:GetAttribute("skin0")
	local shirt = c.shirt or m:GetAttribute("shirt0")
	local pants = c.pants or m:GetAttribute("pants0")
	local armL = c.armL or c.arms or m:GetAttribute("arm0")
	local armR = c.armR or c.arms or m:GetAttribute("arm0")
	m.Head.Color = skin
	m.Torso.Color = shirt
	m["Left Arm"].Color = armL
	m["Right Arm"].Color = armR
	m["Left Leg"].Color = pants
	m["Right Leg"].Color = pants
end

local function resetColours(id) colours(id, {}) end

-- arm/leg pose offsets on Motor6D.C0 (R6). Angles are in radians.
local R = CFrame.Angles
local POSE = {
	armsUp = { ["Right Shoulder"] = R(0, 0, math.rad(160)), ["Left Shoulder"] = R(0, 0, math.rad(-160)) },
	holdOutR = { ["Right Shoulder"] = R(0, 0, math.rad(90)) },
	holdOutBoth = { ["Right Shoulder"] = R(0, 0, math.rad(90)), ["Left Shoulder"] = R(0, 0, math.rad(-90)) },
	shrug = { ["Right Shoulder"] = R(0, 0, math.rad(40)), ["Left Shoulder"] = R(0, 0, math.rad(-40)) },
	pointUp = { ["Right Shoulder"] = R(0, 0, math.rad(150)) },
	headDown = { ["Neck"] = R(math.rad(-25), 0, 0) },
	stiff = {},
}
local function merge(a, b)
	local o = {}
	for k, v in pairs(a or {}) do o[k] = v end
	for k, v in pairs(b or {}) do o[k] = v end
	return o
end

---------------------------------------------------------------------------------------------
-- props
---------------------------------------------------------------------------------------------
local FX = workspace.FX
local function hand(m, side)
	local arm = m[(side == "L") and "Left Arm" or "Right Arm"]
	return arm.CFrame * CFrame.new(0, -1.05, 0)
end
local function hide(model) model:PivotTo(CFrame.new(0, -600, 0)) end

local function rain(cx, cz, w, top, t, n)
	local drops = FX.Rain:GetChildren()
	for i, d in ipairs(drops) do
		if i <= (n or #drops) then
			local x = cx + (((i * 37.31) % w) - w / 2)
			local z = cz + (((i * 91.73) % w) - w / 2)
			local y = top - ((t * 45 + i * 3.71) % top)
			d.CFrame = CFrame.new(x, y, z)
		else
			d.CFrame = CFrame.new(0, -600, 0)
		end
	end
end
local function noRain() for _, d in ipairs(FX.Rain:GetChildren()) do d.CFrame = CFrame.new(0, -600, 0) end end

---------------------------------------------------------------------------------------------
-- light presets
---------------------------------------------------------------------------------------------
local lightState = nil
local function light(kind)
	if lightState == kind then return end
	lightState = kind
	local Lg = game.Lighting
	local atm = Lg:FindFirstChildOfClass("Atmosphere")
	local cc = Lg:FindFirstChild("ITT_CC")
	if kind == "day" then
		Lg.ClockTime = 14; Lg.Brightness = 3.2; Lg.OutdoorAmbient = C(140, 140, 150); Lg.Ambient = C(110, 110, 120)
		atm.Density = 0.25; atm.Haze = 1.2; atm.Color = C(200, 215, 230)
		cc.TintColor = C(255, 255, 255); cc.Saturation = 0.15; cc.Brightness = 0
	elseif kind == "rain" then
		Lg.ClockTime = 14; Lg.Brightness = 1.2; Lg.OutdoorAmbient = C(120, 125, 140); Lg.Ambient = C(100, 105, 120)
		atm.Density = 0.45; atm.Haze = 2.5; atm.Color = C(150, 160, 175)
		cc.TintColor = C(210, 220, 240); cc.Saturation = -0.15; cc.Brightness = -0.03
	elseif kind == "golden" then
		Lg.ClockTime = 17.4; Lg.Brightness = 2.6; Lg.OutdoorAmbient = C(150, 130, 120); Lg.Ambient = C(120, 105, 95)
		atm.Density = 0.3; atm.Haze = 1.8; atm.Color = C(255, 210, 170)
		cc.TintColor = C(255, 236, 214); cc.Saturation = 0.2; cc.Brightness = 0.02
	elseif kind == "interior" then
		Lg.ClockTime = 10; Lg.Brightness = 2.4; Lg.OutdoorAmbient = C(150, 150, 160); Lg.Ambient = C(150, 140, 130)
		atm.Density = 0.2; atm.Haze = 1; atm.Color = C(220, 220, 230)
		cc.TintColor = C(255, 246, 236); cc.Saturation = 0.1; cc.Brightness = 0.02
	end
end

---------------------------------------------------------------------------------------------
-- camera helpers
---------------------------------------------------------------------------------------------
local function cam(t, t0, t1, p1, l1, p2, l2, fov)
	local u = ease(prog(t, t0, t1))
	local pos, look = ITT.blendCam(p1, l1, p2 or p1, l2 or l1, u)
	return pos, look, fov or 62
end

---------------------------------------------------------------------------------------------
-- the people of the Quad (members behind tables, visitors walking the path)
---------------------------------------------------------------------------------------------
local STALLS = { { -48, -16, 0 }, { -24, -16, 0 }, { 0, -16, 0 }, { 24, -16, 0 }, { 48, -16, 0 }, { -36, 16, 1 }, { -12, 16, 1 }, { 12, 16, 1 }, { 36, 16, 1 } }

local function quadPeople(t, opts)
	opts = opts or {}
	-- members behind tables (extras 1-9)
	for i, s in ipairs(STALLS) do
		local id = "extra" .. i
		local facingYaw = (s[3] == 0) and math.pi or 0
		local z = s[2] + ((s[3] == 0) and 0.8 or -0.8)
		local yaw = facingYaw
		if opts.lookAt then yaw = yawTo(s[1], z, opts.lookAt.X, opts.lookAt.Z) end
		local anim = ((i + math.floor(t / 3)) % 3 == 0) and "idle2" or "idle"
		put(id, s[1] + 1.5, z, yaw, { anim = anim, at = t * 0.8 + i * 0.37, face = opts.face })
	end
	-- visitors walking the path (extras 10-17), two lanes, looping
	if not opts.noWalkers then
		for k = 10, 17 do
			local speed = 3.2 + (k % 3) * 0.6
			local dir = (k % 2 == 0) and 1 or -1
			local lane = (k % 2 == 0) and -1.0 or -7.2
			local x = ((t * speed + k * 23) % 150) - 75
			if dir < 0 then x = -x end
			local yaw = (dir > 0) and (-math.pi / 2) or (math.pi / 2)
			if opts.freezeWalkers then
				put("extra" .. k, x, lane, yawTo(x, lane, opts.lookAt.X, opts.lookAt.Z), { anim = "idle", at = t, face = opts.face })
			else
				put("extra" .. k, x, lane, yaw, { anim = "walk", at = walkAt(t, 0, speed) + k * 0.2 })
			end
		end
	end
	-- browsers standing at stall fronts (extras 18-22)
	for j, k in ipairs({ 18, 19, 20, 21, 22 }) do
		local s = STALLS[(j * 2) % #STALLS + 1]
		local front = s[2] + ((s[3] == 0) and 7.2 or -7.2)
		local yaw = (s[3] == 0) and 0 or math.pi
		if opts.lookAt then yaw = yawTo(s[1] - 2, front, opts.lookAt.X, opts.lookAt.Z) end
		put("extra" .. k, s[1] - 2, front, yaw, { anim = "idle", at = t + j, face = opts.face })
	end
end

---------------------------------------------------------------------------------------------
-- the hero's colours over the story
---------------------------------------------------------------------------------------------
local function heroColours(t)
	local c = {}
	if t >= S(19) + 0.25 then c.skin = NOOB.y; c.arms = NOOB.y end
	if t >= S(20) + 0.25 then c.shirt = NOOB.b end
	if t >= S(21) + 0.2 then c.pants = NOOB.g end
	colours("hero", c)
end

---------------------------------------------------------------------------------------------
-- frame
---------------------------------------------------------------------------------------------
function EP.frame(t)
	used = {}
	local pos, look, fov
	hide(FX.Oar1); hide(FX.Oar2); hide(FX.LawCloud); hide(FX.Clipboard)
	heroColours(t)
	local pizza = EP.pizza
	pizza.CFrame = EP.pizzaCF
	pizza.Color = C(196, 150, 96)
	for _, id in ipairs({ "rower1", "eng1", "eng2", "guard", "libguy" }) do resetColours(id) end
	for _, f in ipairs(workspace.Crowd:GetChildren()) do f:PivotTo(CFrame.new(0, -500, 0)) end
	noRain()

	if t < S(18) then
		------------------------------------------------------------------ A: Clubs Day, sunny
		light("day")
		quadPeople(t)
		-- rowers walk the path carrying oars (whole segment, so they are in the background of shot 1)
		if t < S(3) + 0.2 then
			local x = -40 + 4.6 * t
			put("rower1", x, -3.2, -math.pi / 2, { anim = "walk", at = walkAt(t, 0, 4.6), face = "smile" })
			put("rower2", x - 3.5, -5.4, -math.pi / 2, { anim = "walk", at = walkAt(t, 0, 4.6) + 0.3, face = "determined" })
			for i, id in ipairs({ "rower1", "rower2" }) do
				local m = ch(id)
				local oar = FX["Oar" .. i]
				oar:PivotTo(m.Torso.CFrame * CFrame.new(-1.3, 0.6, 0.6) * CFrame.Angles(0, math.rad(90), math.rad(55)))
			end
		end
		-- chess club walks in L shapes in front of their stall
		do
			local pts = { { -27, -9 }, { -27, -5 }, { -25, -5 }, { -25, -1 }, { -23, -1 }, { -23, 3 }, { -21, 3 } }
			local x, z, yaw, w = walkPath(pts, S(3) - 0.4, 3.6, t)
			put("chess1", x, z, yaw, { anim = w and "walk" or "idle", at = walkAt(t, 0, 3.6), face = "suspicious" })
			local pts2 = {}
			for _, p in ipairs(pts) do table.insert(pts2, { p[1] - 3, p[2] - 1.5 }) end
			x, z, yaw, w = walkPath(pts2, S(3) - 0.4, 3.6, t)
			put("chess2", x, z, yaw, { anim = w and "walk" or "idle", at = walkAt(t, 0, 3.6) + 0.3, face = "suspicious" })
		end
		-- Law Society objects to the rain
		do
			local pointing = (t >= S(4) - 0.2 and t < S(4) + 2.2)
			put("law1", -1.6, -8.2, math.pi, { anim = pointing and "point" or "idle", at = pointing and math.min(t - S(4) + 0.2, 0.6) or t,
				face = (t > S(4)) and "angry" or "neutral", pose = (t > S(4) + 0.3 and t < S(4) + 2.2) and POSE.pointUp or nil })
			local appealing = t >= S(4) + 2.3
			put("law2", 1.8, -8.2, appealing and math.rad(200) or math.pi, { anim = "idle", at = t + 1, face = appealing and "smug" or "neutral", pose = appealing and POSE.holdOutBoth or nil })
			FX.LawCloud:PivotTo(CFrame.new(0, 13.5, -9) * CFrame.Angles(0, t * 0.2, 0))
			if t > S(4) - 1 and t < S(6) then rain(0, -9, 6, 12.5, t, 70) end
		end
		-- engineers in hi-vis
		do
			put("eng1", 22.6, -8.2, math.rad(170), { anim = "idle", at = t, face = "determined" })
			put("eng2", 25.6, -8.2, math.rad(195), { anim = (t > S(5) + 1.2) and "cheer" or "idle", at = math.max(0, t - S(5) - 1.2), face = "smile" })
		end
		-- hero
		if t < S(13) then
			local hx, hz, hyaw = -30, 3.2, math.rad(200)
			local opts = { anim = "idle", at = t, face = "neutral" }
			if t >= S(7) - 0.1 then opts.face = "sad"; hyaw = math.rad(8) end
			if t >= S(8) and t < S(9) then
				local x = -30 + 4.2 * (t - S(8))
				hx, hz, hyaw = x, 3.2, -math.pi / 2
				opts = { anim = "walk", at = walkAt(t, S(8), 4.2), face = "neutral" }
			elseif t >= S(9) and t < S(11) then
				hx, hz, hyaw = 40, 4.2, math.rad(150)
				opts = { anim = "idle", at = t, face = "neutral" }
			elseif t >= S(11) then
				hx, hz, hyaw = 10, 3.4, math.rad(-12)
				opts = { anim = "idle", at = t, face = (t < S(12)) and "sad" or "determined", pose = (t < S(12)) and POSE.shrug or nil }
			end
			put("hero", hx, hz, hyaw, opts)
		else
			-- at her own table (behind it, facing -Z towards the path)
			local opts = { anim = "idle", at = t, face = "happy" }
			if t >= S(14) and t < S(15) then opts = { anim = "cheer", at = t - S(14), face = "laugh" } end
			if t >= S(17) then opts = { anim = "idle", at = t, face = (t > S(17) + 2.5) and "worried" or "neutral" } end
			put("hero", 0, 37, 0, opts)
			if t >= S(17) - 0.3 then
				local spk = (t > S(17) and t < E(17))
				put("official", -2.6, 30.5, math.rad(165), { anim = (t > S(17) + 1.6 and t < S(17) + 3) and "point" or "idle", at = math.min(math.max(t - S(17) - 1.6, 0), 0.6),
					face = spk and talking(t) or "bored" })
				FX.Clipboard:PivotTo(hand(ch("official"), "L") * CFrame.Angles(math.rad(-60), 0, 0))
			end
		end

		-- cameras -------------------------------------------------------------------------
		if t < S(2) then -- hook: hero big, rowers with oars passing behind
			pos, look, fov = cam(t, 0, S(2), V(-27.5, 5.4, 11.5), V(-31, 4.3, -2), V(-28.6, 5.0, 9.6), V(-31, 4.4, -2), 58)
		elseif t < S(3) then -- rowers tracking
			local x = -40 + 4.6 * t
			pos, look, fov = V(x + 6, 4.8, 6.5), V(x - 1, 4, -4.2), 60
		elseif t < S(4) then -- chess L-walk from above
			pos, look, fov = cam(t, S(3), S(4), V(-17, 15, 10), V(-25, 1, -3), V(-18, 14, 8), V(-24, 1, -3), 60)
		elseif t < S(5) then -- Law Society + cloud
			pos, look, fov = cam(t, S(4), S(5), V(2.5, 6, 9), V(0, 7.2, -9), V(1.8, 5.6, 6.5), V(0, 6.6, -9), 60)
		elseif t < S(6) then -- engineers
			pos, look, fov = cam(t, S(5), S(6), V(24, 5, 2.5), V(24, 4.5, -10), V(24, 4.8, -1), V(24, 4.4, -10), 58)
		elseif t < S(7) then -- everyone fits somewhere: wide
			pos, look, fov = cam(t, S(6), S(7), V(-6, 20, 34), V(0, 3, -8), V(-2, 18, 30), V(0, 3, -8), 62)
		elseif t < S(8) then -- except me: close on hero
			pos, look, fov = V(-29.4, 5.0, -2.2), V(-30, 4.7, 3.2), 50
		elseif t < S(9) then -- walking the Quad: side tracking
			local x = -30 + 4.2 * (t - S(8))
			pos, look, fov = V(x + 3, 5.5, 13), V(x, 4, 0), 58
		elseif t < S(10) then -- ninety-three stalls: high pan
			pos, look, fov = cam(t, S(9), S(10), V(-50, 16, 12), V(-30, 4, -14), V(30, 16, 12), V(48, 4, -14), 62)
		elseif t < S(11) then -- lollies insert
			pos, look, fov = cam(t, S(10), S(11), V(48, 6.5, -7.5), V(48, 4, -12.5), V(48, 5.6, -9), V(48, 4, -12.5), 50)
		elseif t < S(12) then -- zero clubs: hero shrug
			pos, look, fov = V(11.5, 5.2, -4.6), V(10, 4.5, 3.4), 55
		elseif t < S(13) then -- determined push-in
			pos, look, fov = cam(t, S(12), S(13), V(10.6, 5.0, -4), V(10, 4.7, 3.4), V(10.3, 4.9, -1.2), V(10, 4.7, 3.4), 50)
		elseif t < S(15) then -- the Roblox Club table, front
			pos, look, fov = cam(t, S(13), S(15), V(-3.5, 5.6, 25), V(0, 4.4, 36), V(-2.5, 5.2, 28), V(0, 4.6, 36), 56)
		elseif t < S(16) then -- library sticker insert
			pos, look, fov = cam(t, S(15), S(16), V(-1.2, 3.6, 29.6), V(-1.6, 2.7, 32.6), V(-1.4, 3.3, 30.4), V(-1.6, 2.7, 32.6), 45)
		elseif t < S(17) then -- pizza box sign insert
			pos, look, fov = cam(t, S(16), S(17), V(2.9, 5.4, 28.4), V(2.3, 4.6, 33.0), V(2.6, 5.1, 29.8), V(2.3, 4.6, 33.0), 45)
		elseif t < S(17) + 2.6 then -- official + hero two-shot
			pos, look, fov = V(-6.5, 5.6, 24), V(-1.2, 4.5, 34), 58
		else -- the notice
			pos, look, fov = cam(t, S(17) + 2.6, S(18), V(6.4, 7, 27.5), V(7, 6.5, 33.3), V(6.7, 6.8, 29.2), V(7, 6.5, 33.3), 52)
		end

	elseif t < S(24) then
		------------------------------------------------------------------ B: bedroom, next morning
		light("interior")
		local X = 500
		local hopts = { anim = "idle", at = t, face = "sleepy" }
		if t < S(19) then hopts = { anim = "cheer", at = math.min(t - S(18), 0.9), face = "sleepy" } end
		if t >= S(19) then hopts = { anim = "idle", at = t, face = "shocked", pose = POSE.holdOutBoth } end
		if t >= S(20) then hopts = { anim = "idle", at = t, face = "shocked" } end
		if t >= S(21) then hopts = { anim = "idle", at = t, face = "scared", pose = POSE.headDown } end
		if t >= S(22) then hopts = { anim = "idle", at = t, face = "nervous" } end
		if t >= S(23) then hopts = { anim = "idle", at = t, face = "grin" } end
		local hx, hz, hyaw = X - 2, 1, math.rad(10)
		if t >= S(23) + 1.1 then
			-- knees stopped bending: a stiff waddle towards the door
			local u = t - (S(23) + 1.1)
			hx = X - 2 + u * 2.2
			hyaw = math.rad(-45 + math.sin(u * 9) * 18)
			hopts = { anim = nil, face = "nervous", pose = { ["RootJoint"] = R(0, math.sin(u * 9) * 0.12, 0) } }
		end
		put("hero", hx, hz, hyaw, hopts)
		if t >= S(22) - 0.2 then
			local spk = t >= S(22) and t < E(22)
			put("mum", X + 11.5, -6, yawTo(X + 11.5, -6, X + 2, -16), { anim = "idle", at = t, face = spk and talking(t) or "worried" })
		end
		if t < S(19) then pos, look, fov = cam(t, S(18), S(19), V(X + 4, 9, -20), V(X + 1, 4, 4), V(X + 3, 8, -16), V(X + 1, 4, 4), 60)
		elseif t < S(20) then pos, look, fov = cam(t, S(19), S(20), V(X - 2.4, 5.2, -4.4), V(X - 2, 4.4, 1), V(X - 2.3, 5.0, -3.6), V(X - 2, 4.4, 1), 50)
		elseif t < S(21) then pos, look, fov = V(X - 3, 4.6, -6.5), V(X - 2, 3.6, 1), 52
		elseif t < S(22) then pos, look, fov = cam(t, S(21), S(22), V(X - 3.5, 2.4, -8), V(X - 2, 2.2, 1), V(X - 3.5, 3.4, -10), V(X - 2, 2.6, 1), 55)
		elseif t < S(23) then pos, look, fov = V(X + 6, 5.6, -13), V(X + 11.5, 4.4, -6), 52
		elseif t < S(23) + 1.1 then pos, look, fov = V(X - 1.6, 5.0, -5), V(X - 2, 4.6, 1), 50
		else pos, look, fov = V(X + 1, 6, -16), V(X + 2, 3.5, 0), 60 end

	elseif t < S(28) then
		------------------------------------------------------------------ C: day one / day two at the table
		light("day")
		quadPeople(t)
		put("hero", 0, 37, 0, { anim = "idle", at = t, face = (t < S(26)) and ((t < S(25)) and "bored" or "side_eye") or ((t < S(27)) and "happy" or "sad") })
		if t >= S(25) - 0.3 and t < S(26) then
			local spk = t >= S(25) and t < E(25)
			put("firstyear", 0.4, 30.6, math.pi, { anim = "idle", at = t, face = spk and talking(t) or "confused" })
		end
		if t >= S(26) then
			if t < S(27) + 0.6 then
				put("signup", 1.2, 30.6, math.pi, { anim = "idle", at = t, face = "smile", pose = (t < S(27)) and POSE.holdOutR or nil })
			else
				-- leaves in an L shape
				local pts = { { 1.2, 30.6 }, { 1.2, 26 }, { -3.5, 26 }, { -3.5, 21 }, { -8, 21 }, { -8, 16 } }
				local x, z, yaw, w = walkPath(pts, S(27) + 0.6, 4, t)
				put("signup", x, z, yaw, { anim = w and "walk" or "idle", at = walkAt(t, 0, 4), face = "happy" })
			end
			-- the chess club passes by on the path
			local pts = { { -14, 8 }, { -14, 12 }, { -12, 12 }, { -12, 16 }, { -10, 16 } }
			local x, z, yaw, w = walkPath(pts, S(27) - 0.8, 3, t)
			put("chess1", x, z, yaw, { anim = w and "walk" or "idle", at = walkAt(t, 0, 3), face = "suspicious" })
		end
		if t < S(25) then pos, look, fov = cam(t, S(24), S(25), V(-10, 9, 22), V(0, 3.5, 35), V(-7, 8, 24), V(0, 3.5, 35), 62)
		elseif t < S(26) then pos, look, fov = V(-1.6, 5.8, 25.6), V(0, 4.6, 37), 56
		elseif t < S(27) then pos, look, fov = V(2.6, 5.8, 25.6), V(0.4, 4.6, 37), 56
		else pos, look, fov = cam(t, S(27), S(28), V(6, 18, 34), V(-3, 2, 24), V(4, 17, 32), V(-6, 2, 22), 60) end

	elseif t < S(30) then
		------------------------------------------------------------------ D: day three, rain
		light("rain")
		put("hero", 0, 37, 0, { anim = "idle", at = t * 0.5, face = (t < S(29)) and "worried" or "cry", pose = POSE.headDown })
		-- the pizza sign melts: tips forward, sinks, darkens
		local u = ease(prog(t, S(28) + 0.8, E(28)))
		pizza.CFrame = EP.pizzaCF * CFrame.new(0, -1.6 * u, 0) * CFrame.Angles(math.rad(-55 * u), 0, 0)
		pizza.Color = C(196 - 60 * u, 150 - 50 * u, 96 - 30 * u)
		rain(0, 31, 34, 22, t, 140)
		if t < S(29) then pos, look, fov = cam(t, S(28), S(29), V(4, 6, 24), V(0, 4.2, 34), V(3, 5.6, 26), V(0, 4.4, 34), 58)
		else pos, look, fov = cam(t, S(29), S(30), V(0.6, 5.2, 28), V(0, 4.6, 37), V(0.3, 5.0, 31), V(0, 4.7, 37), 52) end

	elseif t < S(32) then
		------------------------------------------------------------------ E: the library
		light("interior")
		local X = -500
		put("libguy", X + 0.3, -1.0, 0, { anim = "sit", at = 0.5, face = "bored", pose = POSE.headDown, lift = -0.4 })
		put("hero", X - 14, -9.2, yawTo(X - 14, -9.2, X, -1), { anim = "idle", at = t, face = "suspicious" })
		put("extra3", X + 13, -9.2, 0, { anim = "idle", at = t, face = "bored" })
		put("extra6", X + 16, -9.2, 0, { anim = "idle", at = t + 1, face = "neutral" })
		if t < S(31) then pos, look, fov = cam(t, S(30), S(31), V(X - 6, 9, -26), V(X, 4, 0), V(X - 4, 8, -22), V(X, 4, 0), 60)
		else pos, look, fov = cam(t, S(31), S(32), V(X + 0.3, 5.4, -9.5), V(X + 0.3, 4.6, -1), V(X + 0.3, 5.2, -7.4), V(X + 0.3, 4.6, -1), 48) end

	else
		------------------------------------------------------------------ F: Friday, four fifty-nine (golden hour)
		light("golden")
		local tableLook = V(0, 0, 34)
		local quiet = t >= S(39)
		quadPeople(t, { lookAt = quiet and tableLook or nil, freezeWalkers = quiet, face = quiet and "surprised" or nil })

		-- hero at the table
		local hface = "sad"
		local hopts = { anim = "idle", at = t }
		if t >= S(34) and t < S(35) then hopts.pose = POSE.holdOutBoth end
		if t >= S(35) then hface = "surprised" end
		if t >= S(37) then hface = "shocked" end
		if t >= S(38) + 1.5 then hface = "smile" end
		if t >= S(43) then hface = "surprised" end
		if t >= S(44) then hface = "laugh"; hopts = { anim = "cheer", at = math.min(t - S(44), 1.0) } end
		if t >= S(45) then hface = "happy"; hopts = { anim = "idle", at = t } end
		if t >= S(49) and t < S(50) then hface = "grin"; hopts = { anim = "point", at = math.min(t - S(49), 0.6) } end
		if t >= S(50) then hface = "happy"; hopts = { anim = "idle", at = t } end
		hopts.face = hface
		put("hero", 0, 37, 0, hopts)
		-- packing: the sign goes into her hands
		if t >= S(34) and t < S(36) then
			local u = ease(prog(t, S(34), S(34) + 0.6))
			local target = ch("hero").Torso.CFrame * CFrame.new(0, 0.2, -2.2)
			pizza.CFrame = EP.pizzaCF:Lerp(target, u)
		end

		-- the library guy walks over
		if t >= S(35) - 0.2 then
			local pts = { { -14, 18 }, { -6, 24 }, { -1.6, 30.6 } }
			local x, z, yaw, w = walkPath(pts, S(35) - 0.2, 5.5, t)
			local o = { anim = w and "walk" or "idle", at = w and walkAt(t, 0, 5.5) or t, face = "nervous" }
			if not w then yaw = yawTo(x, z, 0, 37) end
			if t >= S(36) then o.pose = POSE.holdOutR; o.face = "embarrassed" end
			if t >= S(38) then
				o.pose = nil
				o.face = (t < E(38)) and talking(t) or "smile"
			end
			if t >= S(45) then o.face = "happy" end
			if t >= S(50) and t < S(51) then o = { anim = "wave", at = (t - S(50)) % 1.5, face = "grin" }; yaw = 0 end
			if t >= S(44) and t < S(45) then o = { anim = "cheer", at = math.min(t - S(44), 1), face = "laugh" } end
			put("libguy", x, z, yaw, o)
			if t >= S(37) + 0.15 then colours("libguy", { armR = NOOB.y }) end
			if t >= S(44) then colours("libguy", { armR = NOOB.y, armL = NOOB.y }) end
		end

		-- secret fans reveal themselves
		if t >= S(40) - 0.3 then
			put("rower1", -9, 25, yawTo(-9, 25, 0, 37), { anim = (t > S(40) + 1.0 and t < S(40) + 1.8) and "cheer" or "idle", at = math.max(0, t - S(40) - 1.0), face = (t > S(40) + 1.6) and "grin" or "nervous" })
			if t >= S(40) + 1.5 then colours("rower1", { shirt = NOOB.b, arms = NOOB.y }) end
		end
		if t >= S(41) - 0.3 then
			put("eng1", 8.5, 25, yawTo(8.5, 25, 0, 37), { anim = "idle", at = t, face = (t > S(41) + 1.3) and "grin" or "nervous" })
			put("eng2", 11.5, 26, yawTo(11.5, 26, 0, 37), { anim = "idle", at = t + 0.5, face = (t > S(41) + 1.3) and "happy" or "nervous" })
			if t >= S(41) + 0.9 then colours("eng1", { shirt = NOOB.b }); colours("eng2", { shirt = NOOB.b }) end
			if t >= S(41) + 1.4 then colours("eng1", { shirt = NOOB.b, pants = NOOB.g }); colours("eng2", { shirt = NOOB.b, pants = NOOB.g }) end
		end
		if t >= S(42) - 0.3 then
			local gx, gz = 9, 58
			if t >= S(43) then gx, gz = 14, 30 end
			put("guard", gx, gz, yawTo(gx, gz, 0, 37), { anim = "idle", at = t, face = (t > S(42) + 1.9) and "smug" or "bored" })
			if t >= S(42) + 1.9 then colours("guard", { skin = NOOB.y, arms = NOOB.y }) end
		end

		-- the crowd of 140 (60 clones in rings around the table)
		if t >= S(44) then
			local k = 0
			for _, f in ipairs(workspace.Crowd:GetChildren()) do
				k += 1
				local ring = math.floor((k - 1) / 15)
				local a = (k % 15) / 15 * math.pi * 1.2 + math.pi * 0.9 + ring * 0.13
				local r = 9 + ring * 4.2
				local x, z = math.cos(a) * r, 34 + math.sin(a) * r * 0.85 - 6
				f:PivotTo(CFrame.new(x, 3, z) * CFrame.Angles(0, yawTo(x, z, 0, 37), 0))
			end
		end

		-- chess club walks to us
		if t >= S(47) - 0.3 then
			local pts = { { -2, 6 }, { -2, 10 }, { 0, 10 }, { 0, 14 }, { 2, 14 }, { 2, 18 }, { 0, 18 }, { 0, 22 } }
			local x, z, yaw, w = walkPath(pts, S(47) - 0.3, 3.4, t)
			put("chess1", x, z, yaw, { anim = w and "walk" or "idle", at = walkAt(t, 0, 3.4), face = "happy" })
			local x2, z2, yaw2, w2 = walkPath(pts, S(47) + 0.3, 3.4, t)
			put("chess2", x2 - 2.5, z2 - 0.5, yaw2, { anim = w2 and "walk" or "idle", at = walkAt(t, 0, 3.4) + 0.4, face = "smile" })
		end

		-- cameras ---------------------------------------------------------------------------
		local cf = EP.clockFace
		if t < S(33) then pos, look, fov = cam(t, S(32), S(33), cf + V(4, -6, -30), cf, cf + V(2, -4, -22), cf, 40)
		elseif t < S(34) then pos, look, fov = cam(t, S(33), S(34), V(-12, 10, 20), V(0, 3.5, 36), V(-9, 8, 23), V(0, 3.5, 36), 60)
		elseif t < S(35) then pos, look, fov = V(3, 5.4, 29), V(0, 4.3, 37), 55
		elseif t < S(36) then pos, look, fov = cam(t, S(35), S(36), V(9, 6.5, 44), V(-6, 3.8, 26), V(8, 6.2, 43), V(-2, 4, 30), 60)
		elseif t < S(37) then pos, look, fov = V(-4.6, 4.2, 26.6), V(-1.4, 3.6, 31.6), 48
		elseif t < S(38) then pos, look, fov = V(-4.4, 4.4, 27.2), V(-1.6, 3.8, 31.6), 48
		elseif t < S(39) then pos, look, fov = cam(t, S(38), S(39), V(1.6, 5.3, 35), V(-1.6, 4.6, 30.6), V(1.2, 5.2, 34), V(-1.6, 4.6, 30.6), 50)
		elseif t < S(40) then pos, look, fov = cam(t, S(39), S(40), V(2, 9, 48), V(0, 4, 10), V(2, 12, 50), V(0, 4, 8), 62)
		elseif t < S(41) then pos, look, fov = cam(t, S(40), S(41), V(-5.4, 5, 30), V(-9, 4.3, 25), V(-6.2, 5, 29), V(-9, 4.3, 25), 52)
		elseif t < S(42) then pos, look, fov = cam(t, S(41), S(42), V(8, 4.6, 32), V(10, 3.4, 25.5), V(8.6, 4.4, 31), V(10, 3.0, 25.5), 55)
		elseif t < S(43) then pos, look, fov = cam(t, S(42), S(43), V(6.5, 5.2, 51), V(9, 4.5, 58), V(5, 5, 48), V(4, 40, 78), 58)
		elseif t < S(44) then pos, look, fov = V(-1.6, 5.8, 31), V(0, 3.8, 35.5), 52
		elseif t < S(45) then pos, look, fov = cam(t, S(44), S(45), V(0, 10, 12), V(0, 3, 30), V(0, 26, 6), V(0, 2, 30), 64)
		elseif t < S(46) then pos, look, fov = V(-0.4, 5.2, 28.8), V(-0.8, 4.6, 33.4), 54
		elseif t < S(47) then pos, look, fov = cam(t, S(46), S(47), V(-26, 13, 8), V(0, 5, 34), V(22, 13, 10), V(0, 6, 36), 62)
		elseif t < S(48) then pos, look, fov = cam(t, S(47), S(48), V(10, 16, 0), V(0, 1, 12), V(9, 15, 3), V(0, 1, 15), 58)
		elseif t < S(49) then pos, look, fov = V(4, 4, 30), V(0, 4, 16), 58
		elseif t < S(50) then pos, look, fov = cam(t, S(49), S(50), V(0.3, 5.4, 27), V(0, 4.6, 37), V(0.2, 5.2, 29), V(0, 4.6, 37), 54)
		elseif t < S(51) then pos, look, fov = V(-1.6, 5, 24.6), V(-1.6, 4.6, 30.6), 50
		else pos, look, fov = cam(t, S(51), EP.DUR, V(0, 7, 16), V(0, 4, 34), V(0, 20, 8), V(0, 4, 34), 64) end
	end

	-- park everyone not used in this frame
	for _, m in ipairs(workspace.Cast:GetChildren()) do
		if not used[m.Name] then ITT.park(m) end
	end
	return ITT.camera(pos, look, fov)
end

return "ep01_frame loaded"
