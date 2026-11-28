-- v3 effects: deterministic particles (pure functions of t on a pool of parts, so every rendered frame is exact),
-- camera shake ported from Sleitnick/RbxCameraShaker (MIT, research/refs/RbxCameraShaker) as a pure function of t,
-- zoom punches, wind sway for trees.
local ITT = _G.ITT
local V3 = ITT.v3
local C = Color3.fromRGB
local V = Vector3.new
local CF = CFrame.new
local FX = {}
V3.FX = FX

local function h(a, b)
	local x = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
	return x - math.floor(x)
end
FX.h = h

-- pool ------------------------------------------------------------------------------------------
local POOL_N = 900
local pool, used, lastUsed = {}, 0, 0
local function ensurePool()
	local f = workspace:FindFirstChild("V3FX")
	if f and #f:GetChildren() >= POOL_N then
		if #pool == 0 then pool = f:GetChildren() end
		return
	end
	if f then f:Destroy() end
	f = Instance.new("Folder")
	f.Name = "V3FX"
	pool = {}
	for i = 1, POOL_N do
		local p = Instance.new("Part")
		p.Name = "p" .. i
		p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = V(0.2, 0.2, 0.2); p.CFrame = CF(0, -800, 0)
		p.Parent = f
		pool[i] = p
	end
	f.Parent = workspace
end

function FX.begin()
	ensurePool()
	used = 0
end

-- one particle this frame
function FX.p(cf, size, color, material, shape, transp)
	used += 1
	local p = pool[used]
	if not p then return end
	if p.Shape ~= (shape or Enum.PartType.Block) then p.Shape = shape or Enum.PartType.Block end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.Neon
	p.Transparency = transp or 0
end

function FX.finish()
	for i = used + 1, lastUsed do
		local p = pool[i]
		if p then p.CFrame = CF(0, -800, 0) end
	end
	lastUsed = used
end

-- generators ------------------------------------------------------------------------------------
local Ball, Block, Cyl = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder
local NEON, GLASS, SMOOTH = Enum.Material.Neon, Enum.Material.Glass, Enum.Material.SmoothPlastic
FX.NOOB = { C(245, 205, 48), C(13, 105, 172), C(75, 151, 75) }

-- generic burst: o = {n, speed={a,b}, up=, g=, life=, s0=, s1=, colors={}, shape=, mat=, seed=, spread=(0..1 upward cone), delay=}
function FX.burst(origin, t0, t, o)
	local n = o.n or 20
	for i = 1, n do
		local d = (o.delay or 0) * h(i, (o.seed or 1) + 7)
		local age = t - t0 - d
		local life = (o.life or 0.8) * (0.7 + 0.6 * h(i, (o.seed or 1) + 3))
		if age >= 0 and age <= life then
			local a = h(i, o.seed or 1) * math.pi * 2
			local e = (o.spread or 1) * (h(i, (o.seed or 1) + 1) - 0.5) * math.pi + (o.elev or 0.4)
			local dir = V(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
			local sp = (o.speed and (o.speed[1] + (o.speed[2] - o.speed[1]) * h(i, (o.seed or 1) + 2))) or 12
			local drag = math.exp(-(o.drag or 2) * age)
			local dist = sp * (1 - drag) / (o.drag or 2)
			local pos = origin + dir * dist + V(0, -0.5 * (o.g or 0) * age * age + (o.up or 0) * age, 0)
			local u = age / life
			local s = (o.s0 or 0.6) + ((o.s1 or 0) - (o.s0 or 0.6)) * u
			local cols = o.colors or FX.NOOB
			local col = cols[(i % #cols) + 1]
			local spin = CFrame.Angles(age * 7 + i, age * 5 + i * 2, 0)
			FX.p(CF(pos) * spin, V(s, s, s), col, o.mat or NEON, o.shape or Block)
		end
	end
end

-- expanding flat ring on the ground
function FX.ring(center, t0, t, dur, r0, r1, color, thick)
	local u = (t - t0) / dur
	if u < 0 or u > 1 then return end
	local e = 1 - (1 - u) ^ 3
	local r = r0 + (r1 - r0) * e
	local w = (thick or 0.6) * (1 - u) + 0.05
	-- ring made of segments (a flat disc would cover the floor)
	local segs = 28
	for k = 1, segs do
		local a = k / segs * math.pi * 2
		local pos = center + V(math.cos(a) * r, 0.15, math.sin(a) * r)
		FX.p(CF(pos) * CFrame.Angles(0, -a, 0), V(w, 0.25, r * 2 * math.pi / segs * 1.05), color, NEON, Block)
	end
end

-- conversion: noob-coloured cubes spiral out + rings
function FX.convert(center, t0, t, scale)
	scale = scale or 1
	FX.burst(center + V(0, 2.5, 0), t0, t, { n = 34, speed = { 14 * scale, 26 * scale }, g = 18, life = 0.9, s0 = 0.7 * scale, s1 = 0, seed = math.floor(t0 * 10), spread = 1.2, elev = 0.5 })
	FX.ring(center, t0, t, 0.7, 1, 10 * scale, FX.NOOB[1], 0.8)
	FX.ring(center, t0 + 0.08, t, 0.7, 1, 7 * scale, FX.NOOB[2], 0.6)
	FX.ring(center, t0 + 0.16, t, 0.7, 1, 5 * scale, FX.NOOB[3], 0.5)
end

-- twinkling star sparkles around a point
function FX.sparkles(center, radius, t, n, col, seed)
	for i = 1, (n or 10) do
		local ph = h(i, seed or 5) * 6.28
		local tw = math.sin(t * 6 + ph)
		if tw > 0 then
			local a = h(i, (seed or 5) + 1) * 6.28 + t * 0.3
			local y = (h(i, (seed or 5) + 2) - 0.3) * radius
			local r = radius * (0.5 + 0.5 * h(i, (seed or 5) + 3))
			local s = 0.5 * tw * (0.6 + h(i, 9))
			local pos = center + V(math.cos(a) * r, y, math.sin(a) * r)
			FX.p(CF(pos) * CFrame.Angles(0, 0, math.rad(45)) * CFrame.Angles(t * 2, 0, 0), V(s, s, s * 0.2), col or C(255, 240, 140), NEON, Block)
			FX.p(CF(pos) * CFrame.Angles(0, 0, math.rad(0)) * CFrame.Angles(t * 2, 0, 0), V(s * 0.25, s * 1.6, s * 0.2), col or C(255, 255, 220), NEON, Block)
		end
	end
end

-- tears from both eyes of a head, falling in arcs (crying)
function FX.tears(head, t, rate)
	local cf = head.CFrame
	for side = -1, 1, 2 do
		for i = 1, (rate or 6) do
			local period = 0.55
			local age = ((t + i * period / (rate or 6) + side * 0.13) % period)
			local start = cf * V(side * 0.3, 0.05, -0.68)
			local out = cf:VectorToWorldSpace(V(side * 3.2, 2.2, -1.2))
			local pos = start + out * age + V(0, -24 * age * age, 0)
			local s = 0.22 + 0.1 * (1 - age / period)
			FX.p(CF(pos), V(s, s * 1.3, s), C(110, 190, 255), GLASS, Ball, 0.05)
		end
		-- streak on the cheek
		FX.p(cf * CF(side * 0.3, -0.2, -0.64), V(0.12, 0.5, 0.04), C(130, 200, 255), NEON, Block, 0.2)
	end
end

-- sweat drops off the side of the head (nervous / embarrassed)
function FX.sweat(head, t)
	local cf = head.CFrame
	local period = 0.9
	for i = 1, 2 do
		local age = (t + i * 0.45) % period
		local start = cf * V(0.62, 0.45, -0.3)
		local pos = start + cf:VectorToWorldSpace(V(1.6, 1.2, 0)) * age + V(0, -10 * age * age, 0)
		FX.p(CF(pos), V(0.28, 0.38, 0.28), C(150, 210, 255), GLASS, Ball, 0.05)
	end
	-- the classic big sweat drop
	FX.p(cf * CF(0.55, 0.45, -0.55), V(0.25, 0.45, 0.1), C(160, 215, 255), NEON, Ball, 0.1)
end

-- dust puffs at the feet of a runner
function FX.dust(footPos, t, dir, seed)
	for i = 1, 8 do
		local period = 0.5
		local age = (t + i * period / 8) % period
		local u = age / period
		local off = V(h(i, seed or 3) - 0.5, 0, h(i, (seed or 3) + 1) - 0.5) * 2
		local pos = footPos + off - (dir or V(0, 0, 0)) * age * 6 + V(0, 0.3 + u * 1.2, 0)
		local s = 0.6 + u * 1.6
		FX.p(CF(pos), V(s, s, s), C(205, 195, 175), SMOOTH, Ball, 0.25 + 0.7 * u)
	end
end

-- white poof (vanish / respawn)
function FX.poof(center, t0, t)
	FX.burst(center, t0, t, { n = 16, speed = { 4, 9 }, g = -2, life = 0.6, s0 = 1.6, s1 = 0.2, colors = { C(255, 255, 255), C(240, 240, 250) }, shape = Ball, mat = SMOOTH, seed = 11, spread = 1.4, elev = 0.3, drag = 4 })
end

-- confetti falling
function FX.confetti(center, radius, t, n, seed)
	local cols = { C(255, 210, 0), C(0, 120, 220), C(70, 180, 70), C(240, 60, 80), C(250, 250, 250) }
	for i = 1, n or 40 do
		local fall = 7
		local H = 26
		local y = H - ((t * fall + h(i, seed or 2) * H) % H)
		local x = (h(i, (seed or 2) + 1) - 0.5) * radius * 2 + math.sin(t * 2 + i) * 1.2
		local z = (h(i, (seed or 2) + 2) - 0.5) * radius * 2
		FX.p(CF(center + V(x, y, z)) * CFrame.Angles(t * 3 + i, t * 4 + i * 2, 0), V(0.5, 0.05, 0.3), cols[(i % #cols) + 1], SMOOTH, Block)
	end
end

-- rain streaks around a point in front of the camera
function FX.rain(center, t, n, radius)
	for i = 1, n or 260 do
		local H = 40
		local y = H - ((t * 75 + h(i, 21) * H) % H)
		local x = (h(i, 22) - 0.5) * (radius or 40) * 2
		local z = (h(i, 23) - 0.5) * (radius or 40) * 2
		FX.p(CF(center + V(x, y - 6, z)) * CFrame.Angles(0, 0, math.rad(6)), V(0.06, 2.4, 0.06), C(200, 215, 235), GLASS, Block, 0.35)
	end
	-- splashes on the ground
	for i = 1, 40 do
		local period = 0.3
		local age = (t + h(i, 31) * period) % period
		local x = (h(i, 32) - 0.5) * (radius or 40) * 1.6
		local z = (h(i, 33) - 0.5) * (radius or 40) * 1.6
		local s = 0.2 + age * 2.2
		FX.p(CF(center + V(x, 0.7 - 6, z)), V(s, 0.06, s), C(210, 225, 240), GLASS, Block, 0.4 + age * 2)
	end
end

-- shake (after RbxCameraShaker: noise offset * magnitude * fade; rotation in degrees, position in studs) -------
-- presets copied from CameraShakePresets.lua: {magnitude, roughness, fadeIn, fadeOut, posInfluence, rotInfluence}
FX.SHAKE = {
	Bump = { 2.5, 4, 0.1, 0.75, V(0.15, 0.15, 0.15), V(1, 1, 1) },
	Explosion = { 5, 10, 0, 1.5, V(0.25, 0.25, 0.25), V(4, 1, 1) },
	Handheld = { 1, 0.25, 5, 10, V(0, 0, 0), V(1, 0.5, 0.5) },
	Vibration = { 0.4, 20, 2, 2, V(0, 0.15, 0), V(1.25, 0, 4) },
	Earthquake = { 0.6, 3.5, 2, 10, V(0.25, 0.25, 0.25), V(1, 1, 4) },
}
-- one shake instance started at t0; returns posOffset, rotOffset (degrees)
function FX.shakeAt(kind, t0, t, scale)
	local s = FX.SHAKE[kind]
	local age = t - t0
	if age < 0 then return V(), V() end
	local fade
	if s[3] > 0 and age < s[3] then fade = age / s[3]
	else
		local out = age - s[3]
		if s[4] <= 0 then fade = 1 else fade = 1 - out / s[4] end
	end
	if fade <= 0 then return V(), V() end
	local tick = t0 * 13.7 + age * s[2]
	local n = V(math.noise(tick, 0) * 0.5, math.noise(0, tick) * 0.5, math.noise(tick, tick) * 0.5) * s[1] * fade * (scale or 1)
	return V(n.X * s[5].X, n.Y * s[5].Y, n.Z * s[5].Z), V(n.X * s[6].X, n.Y * s[6].Y, n.Z * s[6].Z)
end
-- continuous handheld (sustained, no fade)
function FX.handheld(t, amount)
	local tick = t * 0.9
	return V(math.noise(tick, 3.1) * 0.5, math.noise(5.3, tick) * 0.5, math.noise(tick, tick + 7)) * (amount or 1)
end

-- zoom punch: fov factor that dips at time `at` and springs back
function FX.punch(t, at, amount)
	local d = t - at
	if d < -0.05 or d > 0.6 then return 1 end
	if d < 0 then return 1 - amount * (d + 0.05) / 0.05 * 0.3 end
	local k = math.exp(-d * 7) * (1 - 0.3 * math.sin(d * 18))
	return 1 - amount * math.clamp(k, 0, 1.1)
end

-- trees swaying in the wind (only the ones near the camera)
local trees, treeBase = nil, {}
function FX.wind(t, camPos, strength)
	if not trees then
		trees = {}
		for _, m in ipairs(workspace.V3:GetDescendants()) do
			if m:IsA("Model") and m:GetAttribute("sway") then table.insert(trees, m) end
		end
	end
	for _, m in ipairs(trees) do
		local base = treeBase[m]
		if not base then base = m:GetPivot(); treeBase[m] = base end
		if (base.Position - camPos).Magnitude < 260 then
			local ph = m:GetAttribute("sway")
			local _, size = m:GetBoundingBox()
			local bottom = base.Position
			local a = (strength or 1) * 0.022 * math.sin(t * 1.6 + ph) + 0.01 * math.sin(t * 3.7 + ph * 2)
			local b = (strength or 1) * 0.015 * math.sin(t * 1.2 + ph + 1)
			m:PivotTo(base * CFrame.Angles(a, 0, b))
		end
	end
end
function FX.resetTrees() trees = nil end

return "v3_fx loaded"
