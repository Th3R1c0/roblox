-- Episode 1 v3 world: Auckland (CBD + Sky Tower + harbour + Rangitoto), Albert Park, the Clock Tower, the Quad on Clubs Expo
-- day, Kate Edger, the General Library (outside + inside), Symonds Street, a moot courtroom and a classic baseplate.
-- Rebuildable: everything goes under workspace.V3. Needs core.lua, kits.lua, place_quad.lua (ITT.part, ITT.placeKit).
--
-- Layout (studs, y = 0 is ground):
--   Quad centred on (0,0,0): path along X at z=0; stall row A z=-16 (faces +Z), row B z=+16 (faces -Z).
--   Roblox Club table (0, 30), hero behind it at (0, 33) facing -Z.  Clock Tower centre (0,0,-125), faces +Z.
--   Kate Edger x=118 (faces -X), General Library x=-118 (faces +X). Symonds Street road centre x=200 along Z.
--   Albert Park x -330..-90, z -420..-170. CBD z -480..-1000. Harbour z < -1080. Rangitoto at (-700, 0, -2600).
--   Sets: Library interior at (0,0,900), Courtroom at (900,0,0), Baseplate at (-900,0,0).
local ITT = _G.ITT
ITT.v3 = ITT.v3 or {}
local V3 = ITT.v3
local C = Color3.fromRGB
local V = Vector3.new
local CF = CFrame.new
local M = Enum.Material
local part = ITT.part

V3.NOOB = { y = C(245, 205, 48), b = C(13, 105, 172), g = C(75, 151, 75) }

local rng = Random.new(20261128)

local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- text on a part face. face = NormalId the text sits on.
function V3.text(p, text, opts)
	opts = opts or {}
	local g = Instance.new("SurfaceGui")
	g.Face = opts.face or Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = opts.pps or 40
	g.LightInfluence = opts.light or 0.4
	g.Brightness = opts.brightness or 1
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Name = "Label"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(opts.w or 0.92, opts.h or 0.86)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Text = text
	t.TextScaled = true
	t.TextWrapped = true
	t.RichText = true
	t.FontFace = opts.font or Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
	t.TextColor3 = opts.color or Color3.new(1, 1, 1)
	if opts.stroke then
		local s = Instance.new("UIStroke")
		s.Color = opts.stroke
		s.Thickness = opts.strokeW or 3
		s.Parent = t
	end
	t.Parent = g
	return g, t
end

-- a sign board: part + text on its front (-Z of cf)
function V3.sign(parent, name, text, size, cf, bg, fg, opts)
	opts = opts or {}
	local p = part(parent, name, size, cf, bg, opts.mat or M.SmoothPlastic)
	V3.text(p, text, { face = Enum.NormalId.Front, color = fg, pps = opts.pps or 40, font = opts.font, stroke = opts.stroke, light = opts.light, brightness = opts.brightness })
	if opts.both then
		V3.text(p, text, { face = Enum.NormalId.Back, color = fg, pps = opts.pps or 40, font = opts.font, stroke = opts.stroke, light = opts.light })
	end
	return p
end

-- non-uniform scale of a model around its bounding-box bottom centre, then place that point at pos with yaw
function V3.placeScaled(kitName, parent, pos, yawDeg, sx, sy, sz, rename)
	local m = game.ServerStorage.Kits[kitName]:Clone()
	if rename then m.Name = rename end
	local cf, size = m:GetBoundingBox()
	local base = cf.Position - V(0, size.Y / 2, 0)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local rel = p.Position - base
			local s = V(sx, sy, sz)
			-- size along the part's own axes (assumes parts roughly axis-aligned with the model)
			local r = p.CFrame - p.Position
			local ax = r:VectorToObjectSpace(V(sx, 0, 0)).Unit
			local function f(v) return math.abs(v.X) * sx + math.abs(v.Y) * sy + math.abs(v.Z) * sz end
			local lx = f(r.RightVector)
			local ly = f(r.UpVector)
			local lz = f(-r.LookVector)
			p.Size = V(p.Size.X * lx, p.Size.Y * ly, p.Size.Z * lz)
			p.CFrame = CF(base + V(rel.X * s.X, rel.Y * s.Y, rel.Z * s.Z)) * r
			p.Anchored = true
		end
	end
	m:PivotTo(CF(pos) * CFrame.Angles(0, math.rad(yawDeg or 0), 0) * CF(-base) * m:GetPivot())
	-- re-centre: the pivot transform above places base at origin then pos
	local cf2, size2 = m:GetBoundingBox()
	local bottom = cf2.Position - V(0, size2.Y / 2, 0)
	m:PivotTo(m:GetPivot() + (pos - bottom))
	m.Parent = parent
	return m
end

local function kit(name, parent, x, y, z, yaw, scale, rename)
	return ITT.placeKit(name, parent, x, y, z, yaw, scale, rename)
end

---------------------------------------------------------------------------------------------
-- light and quality: Future lighting, shadows, Atmosphere, bloom, colour correction, sun rays, gentle DOF
---------------------------------------------------------------------------------------------
function V3.light(kind)
	local L = game.Lighting
	pcall(function() L.Technology = Enum.Technology.Future end)
	L.GlobalShadows = true
	L.ShadowSoftness = 0.12
	L.EnvironmentDiffuseScale = 1
	L.EnvironmentSpecularScale = 1
	L.GeographicLatitude = -37 -- Auckland
	for _, e in ipairs(L:GetChildren()) do
		if e:IsA("PostEffect") and not e.Name:match("^V3_") then e.Enabled = false end
		if e:IsA("Sky") and e.Name ~= "V3_Sky" then e.Parent = game.ServerStorage end
	end
	local function eff(cls, name)
		local e = L:FindFirstChild(name)
		if not e then e = Instance.new(cls); e.Name = name; e.Parent = L end
		e.Enabled = true
		return e
	end
	local atm = L:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", L)
	local sky = L:FindFirstChild("V3_Sky") or Instance.new("Sky")
	sky.Name = "V3_Sky"
	sky.SunAngularSize = 14
	sky.CelestialBodiesShown = true
	sky.Parent = L
	local bloom = eff("BloomEffect", "V3_Bloom")
	local cc = eff("ColorCorrectionEffect", "V3_CC")
	local rays = eff("SunRaysEffect", "V3_Rays")
	local dof = eff("DepthOfFieldEffect", "V3_DOF")
	kind = kind or "day"
	if kind == "day" then
		L.ClockTime = 14.6
		L.Brightness = 3.4
		L.Ambient = C(95, 100, 115)
		L.OutdoorAmbient = C(150, 150, 165)
		L.ExposureCompensation = 0.05
		atm.Density = 0.3; atm.Offset = 0.1; atm.Color = C(199, 216, 235); atm.Decay = C(110, 140, 175); atm.Glare = 0.4; atm.Haze = 1.4
		bloom.Intensity = 0.6; bloom.Size = 22; bloom.Threshold = 1.6
		cc.Brightness = 0.02; cc.Contrast = 0.12; cc.Saturation = 0.22; cc.TintColor = C(255, 252, 246)
		rays.Intensity = 0.06; rays.Spread = 0.6
	elseif kind == "rain" then
		L.ClockTime = 14.6
		L.Brightness = 1.4
		L.Ambient = C(90, 95, 110)
		L.OutdoorAmbient = C(120, 125, 140)
		L.ExposureCompensation = 0.1
		atm.Density = 0.42; atm.Offset = 0.05; atm.Color = C(150, 160, 175); atm.Decay = C(95, 105, 120); atm.Glare = 0; atm.Haze = 2.6
		bloom.Intensity = 0.4; bloom.Size = 20; bloom.Threshold = 1.8
		cc.Brightness = -0.02; cc.Contrast = 0.1; cc.Saturation = -0.15; cc.TintColor = C(225, 235, 255)
		rays.Intensity = 0
	elseif kind == "interior" then
		L.ClockTime = 14.6
		L.Brightness = 2.5
		L.Ambient = C(120, 115, 110)
		L.OutdoorAmbient = C(150, 150, 160)
		atm.Density = 0.1; atm.Haze = 0
		bloom.Intensity = 0.5; bloom.Size = 22; bloom.Threshold = 1.5
		cc.Brightness = 0.03; cc.Contrast = 0.1; cc.Saturation = 0.2; cc.TintColor = C(255, 246, 232)
		rays.Intensity = 0
	end
	-- depth of field is set per shot by the frame function (off by default: sharpness first)
	dof.FarIntensity = 0; dof.NearIntensity = 0; dof.FocusDistance = 50; dof.InFocusRadius = 200
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds", workspace.Terrain)
	clouds.Cover = (kind == "rain") and 0.85 or 0.55
	clouds.Density = (kind == "rain") and 0.8 or 0.55
	clouds.Color = (kind == "rain") and C(150, 155, 165) or C(255, 255, 255)
	return "light " .. kind
end

---------------------------------------------------------------------------------------------
-- pieces
---------------------------------------------------------------------------------------------
local GRASS = C(86, 150, 64)
local PAVE = C(200, 192, 178)
local ASPHALT = C(58, 60, 64)
local CREAM = C(238, 232, 216)

-- weatherboard villa with a corrugated iron roof (NZ house)
local function villa(parent, x, z, yaw, col, roofCol)
	local h = model(parent, "Villa")
	local cf = CF(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0)
	part(h, "Body", V(22, 11, 16), cf * CF(0, 5.5, 0), col, M.WoodPlanks)
	part(h, "Bay", V(8, 9, 3), cf * CF(-5, 4.5, -9.4), col, M.WoodPlanks)
	local roofA = Instance.new("WedgePart")
	roofA.Anchored = true; roofA.Size = V(23, 6, 8.5); roofA.CFrame = cf * CF(0, 14, -4.2) * CFrame.Angles(0, math.pi, 0)
	roofA.Color = roofCol; roofA.Material = M.CorrodedMetal; roofA.Parent = h
	local roofB = roofA:Clone(); roofB.CFrame = cf * CF(0, 14, 4.2); roofB.Parent = h
	part(h, "Door", V(3, 7, 0.4), cf * CF(4, 3.5, -8.1), C(150, 40, 40), M.Wood)
	for _, wx in ipairs({ -5, 9 }) do
		part(h, "Win", V(4, 4.5, 0.3), cf * CF(wx, 6, -8.05), C(60, 80, 110), M.Glass, { Transparency = 0.1, Reflectance = 0.2 })
	end
	part(h, "Veranda", V(14, 0.6, 4), cf * CF(4, 9, -10), roofCol, M.CorrodedMetal)
	return h
end

local function tree(parent, x, z, scale, kind)
	kind = kind or ((rng:NextNumber() < 0.45) and "GenPohutukawa" or "Oak")
	local s = scale or rng:NextNumber(0.85, 1.25)
	local m
	if kind == "Oak" then
		m = kit("Oak", parent, x, 0, z, rng:NextInteger(0, 359), 0.42 * s)
	elseif kind == "Palm" then
		m = kit("GenPohutukawa", parent, x, 0, z, rng:NextInteger(0, 359), 1.3 * s)
	else
		m = kit(kind, parent, x, 0, z, rng:NextInteger(0, 359), 1.35 * s)
	end
	m:SetAttribute("sway", rng:NextNumber(0, 6.28))
	return m
end

---------------------------------------------------------------------------------------------
-- Auckland: ground, harbour, CBD, Sky Tower, Rangitoto, North Shore
---------------------------------------------------------------------------------------------
local function buildCity(W)
	local city = folder("City", W)
	-- land (south of the waterfront)
	part(city, "Land", V(5000, 4, 3400), CF(0, -2, 600), GRASS, M.Grass)
	-- harbour water (terrain) and sea floor
	local T = workspace.Terrain
	T:FillBlock(CF(0, -14, -2400), V(6000, 24, 2700), M.Sand)
	-- water does not replace solid terrain: clear the top of the sand first, then fill water (chunked; big fills fail)
	for x = -3000, 2500, 500 do for z = -3750, -1500, 500 do T:FillBlock(CF(x + 250, -4, z + 250), V(500, 8, 500), M.Air); T:FillBlock(CF(x + 250, -4, z + 250), V(500, 8, 500), M.Water) end task.wait() end
	T:FillBlock(CF(0, -4, -1165), V(6000, 8, 170), M.Air); T:FillBlock(CF(0, -4, -1165), V(6000, 8, 170), M.Water)
	T.WaterColor = C(18, 70, 95)
	T.WaterTransparency = 0.05
	T.WaterWaveSize = 0.25
	T.WaterWaveSpeed = 12
	T.WaterReflectance = 0.35
	task.wait()
	-- waterfront wharf edge
	part(city, "Wharf", V(5000, 3, 40), CF(0, -1.5, -1080), C(150, 140, 125), M.Concrete)
	-- North Shore across the water: low green hills + villas
	part(city, "NorthShore", V(6000, 30, 900), CF(0, -12, -4100), C(80, 128, 70), M.Grass)
	for i = 1, 40 do
		local hx = rng:NextNumber(-2600, 2600)
		local hz = rng:NextNumber(-3900, -3700)
		part(city, "Hill", V(rng:NextNumber(300, 700), rng:NextNumber(60, 160), 260), CF(hx, 0, hz - 120) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0), C(70 + rng:NextInteger(0, 20), 118, 62), M.Grass)
	end
	for i = 1, 60 do
		villa(city, rng:NextNumber(-2500, 2500), rng:NextNumber(-3720, -3660), rng:NextInteger(-20, 20),
			({ C(240, 240, 235), C(230, 220, 190), C(200, 220, 230), C(240, 230, 210) })[rng:NextInteger(1, 4)],
			({ C(170, 50, 45), C(60, 80, 100), C(90, 95, 100) })[rng:NextInteger(1, 3)])
	end
	task.wait()
	-- Rangitoto: the wide, even volcanic cone in the harbour
	T:FillBall(V(-900, -260, -2700), 420, M.LeafyGrass)
	T:FillBall(V(-900, -250, -2700), 380, M.Grass)
	-- harbour bridge stand-in far west: a long low arch silhouette
	local br = model(city, "Bridge")
	for i = -12, 12 do
		local x = -2200 + i * 40
		local y = 70 - (i * i) * 0.35
		part(br, "Deck", V(42, 4, 18), CF(x, 40, -1900 + i * 30) * CFrame.Angles(0, math.rad(-37), 0), C(120, 125, 130), M.Metal)
		part(br, "Arch", V(6, 6, 6), CF(x, 40 + y, -1900 + i * 30), C(110, 115, 120), M.Metal)
	end
	-- yachts in the harbour (City of Sails)
	for i = 1, 14 do
		local y = kit("Yacht", city, rng:NextNumber(-1600, 1200), -1.2, rng:NextNumber(-2300, -1250), rng:NextInteger(0, 359), rng:NextNumber(0.25, 0.4))
		y.Name = "Yacht" .. i
	end
	task.wait()
	-- CBD street grid and towers
	local cbd = folder("CBD", city)
	for gx = -11, 5 do
		part(cbd, "AveX", V(16, 0.4, 560), CF(gx * 70 - 35, 0.2, -760), ASPHALT, M.Asphalt)
	end
	for gz = 0, 7 do
		part(cbd, "StreetZ", V(1200, 0.4, 16), CF(-210, 0.21, -480 - gz * 75), ASPHALT, M.Asphalt)
	end
	local towers = { "Office8", "SkyscraperJB", "HighRise", "TallApt", "CityBldgs" }
	local n = 0
	for gx = -11, 4 do
		for gz = 0, 6 do
			local x = gx * 70
			local z = -517 - gz * 75
			local d = math.abs(x + 380) + math.abs(z + 720)
			if not (math.abs(x + 380) < 60 and math.abs(z + 720) < 60) and rng:NextNumber() < 0.85 then
				local k = towers[rng:NextInteger(1, #towers)]
				local hmul = math.clamp(1.25 - d / 900, 0.35, 1.2)
				local src = game.ServerStorage.Kits[k]
				local _, sz = src:GetBoundingBox()
				local fit = 52 / math.max(sz.X, sz.Z)
				local targetH = (k == "CityBldgs" and 70 or 160) * hmul * rng:NextNumber(0.7, 1.15)
				local sy = targetH / sz.Y
				V3.placeScaled(k, cbd, V(x, 0, z), rng:NextInteger(0, 3) * 90, fit, sy, fit)
				n += 1
				if n % 8 == 0 then task.wait() end
			end
		end
	end
	-- the Sky Tower
	local st = V3.placeScaled("GenSkyTower", city, V(-380, 0, -720), 0, 1.25, 3.7, 1.25, "SkyTower")
	-- red aviation light on the spire
	local _, ssz = st:GetBoundingBox()
	local lamp = part(st, "AviationLight", V(2, 2, 2), CF(-380, ssz.Y - 2, -720), C(255, 40, 40), M.Neon)
	local pl = Instance.new("PointLight"); pl.Color = C(255, 60, 60); pl.Range = 30; pl.Brightness = 3; pl.Parent = lamp
	return city
end

---------------------------------------------------------------------------------------------
-- Albert Park
---------------------------------------------------------------------------------------------
local function buildPark(W)
	local park = folder("AlbertPark", W)
	part(park, "ParkLawn", V(260, 0.6, 270), CF(-215, 0.3, -295), C(78, 145, 58), M.LeafyGrass)
	-- diagonal paths and a central fountain
	for _, a in ipairs({ 35, -35, 90 }) do
		part(park, "Path", V(8, 0.7, 330), CF(-215, 0.35, -295) * CFrame.Angles(0, math.rad(a), 0), PAVE, M.Pavement)
	end
	local f = model(park, "Fountain")
	part(f, "Basin", V(30, 2.5, 30), CF(-215, 1.25, -295), C(205, 200, 190), M.Limestone, { Shape = Enum.PartType.Cylinder, CFrame = CF(-215, 1.25, -295) * CFrame.Angles(0, 0, math.rad(90)) })
	local water = part(f, "Water", V(1, 27, 27), CF(-215, 2.3, -295) * CFrame.Angles(0, 0, math.rad(90)), C(60, 150, 190), M.Glass, { Shape = Enum.PartType.Cylinder, Transparency = 0.25, Reflectance = 0.3 })
	part(f, "Column", V(3, 9, 3), CF(-215, 6, -295), C(205, 200, 190), M.Limestone)
	local spray = part(f, "Spray", V(1, 1, 1), CF(-215, 10.5, -295), C(255, 255, 255), M.SmoothPlastic, { Transparency = 1 })
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Spray"; pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"; pe.Rate = 120; pe.Lifetime = NumberRange.new(1, 1.4)
	pe.Speed = NumberRange.new(10, 14); pe.SpreadAngle = Vector2.new(18, 18); pe.Acceleration = V(0, -22, 0)
	pe.Size = NumberSequence.new(0.5, 0.2); pe.Color = ColorSequence.new(C(220, 240, 255)); pe.Transparency = NumberSequence.new(0.3, 1)
	pe.Parent = spray
	-- flower beds (bright, Albert Park's famous floral clock area)
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		local col = ({ C(230, 60, 80), C(250, 200, 50), C(240, 120, 180), C(250, 250, 250), C(140, 80, 200) })[(i % 5) + 1]
		part(park, "Bed", V(10, 1.2, 4), CF(-215 + math.cos(a) * 30, 0.9, -295 + math.sin(a) * 30) * CFrame.Angles(0, -a, 0), col, M.Grass)
	end
	-- trees: pohutukawa and big oaks (Albert Park's old trees)
	for i = 1, 30 do
		local x = rng:NextNumber(-335, -95)
		local z = rng:NextNumber(-420, -170)
		if math.abs(x + 215) > 40 or math.abs(z + 295) > 40 then
			tree(park, x, z)
		end
		if i % 6 == 0 then task.wait() end
	end
	-- park benches and lamp posts
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + 0.3
		kit("Bench", park, -215 + math.cos(a) * 48, 0.6, -295 + math.sin(a) * 48, -math.deg(a) + 90, 1)
		kit("StreetLamp_Small_Var01", park, -215 + math.cos(a + 0.2) * 60, 0.6, -295 + math.sin(a + 0.2) * 60, 0, 1)
	end
	return park
end

---------------------------------------------------------------------------------------------
-- campus: the Clock Tower, the Quad on Clubs Expo day, Kate Edger, General Library
---------------------------------------------------------------------------------------------
V3.anchors = V3.anchors or {}

-- canopy stall with banner and club colours; returns the stall model
local function stall(parent, name, x, z, facing, col, fg)
	local s = model(parent, "Stall_" .. name:gsub("%W", ""))
	local yaw = (facing > 0) and 0 or 180
	kit("Tent", s, x, 0, z, yaw, 0.66)
	kit("Table", s, x, 0, z + facing * 3.6, yaw + 90, 1.2)
	-- tablecloth in club colours
	part(s, "Cloth", V(9.2, 2.2, 0.2), CF(x, 2.0, z + facing * 4.9), col, M.Fabric)
	local cf = CF(x, 9.2, z + facing * 8.2) * CFrame.Angles(0, (facing > 0) and math.pi or 0, 0)
	V3.sign(s, "Banner", name, V(12.5, 2.4, 0.3), cf, col, fg or Color3.new(1, 1, 1), { pps = 50, both = true })
	-- bunting string
	for i = -5, 5 do
		local tri = Instance.new("WedgePart")
		tri.Anchored = true; tri.CanCollide = false
		tri.Size = V(0.1, 1.1, 0.9)
		tri.CFrame = CF(x + i * 1.15, 10.9 - math.abs(i) * 0.02, z + facing * 8.25) * CFrame.Angles(math.pi, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
		tri.Color = (i % 2 == 0) and col or C(255, 255, 255)
		tri.Parent = s
	end
	V3.anchors[name .. "_back"] = V(x, 0, z + facing * 0.8)
	V3.anchors[name .. "_front"] = V(x, 0, z + facing * 8)
	V3.anchors[name .. "_table"] = V(x, 3.6, z + facing * 3.6)
	return s
end

local function buildCampus(W)
	local campus = folder("Campus", W)
	part(campus, "QuadLawn", V(240, 0.6, 230), CF(0, 0.3, 10), C(92, 158, 66), M.Grass)
	part(campus, "MainPath", V(240, 0.7, 12), CF(0, 0.35, 0), PAVE, M.Pavement)
	part(campus, "CrossPath", V(12, 0.7, 120), CF(0, 0.36, -60), PAVE, M.Pavement)
	part(campus, "ForeCourt", V(120, 0.7, 26), CF(0, 0.37, -100), C(210, 204, 190), M.Pavement)
	-- Clock Tower (generated) scaled to dominate the Quad
	local ct = V3.placeScaled("GenClockTower", campus, V(0, 0, -128), 0, 2.4, 2.6, 2.4, "ClockTower")
	-- Clubs Expo arch over the path
	local arch = model(campus, "ExpoArch")
	part(arch, "PostL", V(1.5, 16, 1.5), CF(-9, 8, -40), C(30, 30, 40), M.Metal)
	part(arch, "PostR", V(1.5, 16, 1.5), CF(9, 8, -40), C(30, 30, 40), M.Metal)
	V3.sign(arch, "ExpoBanner", "CLUBS EXPO", V(20, 4, 0.4), CF(0, 14.5, -40) * CFrame.Angles(0, math.pi, 0), C(0, 70, 140), C(255, 255, 255), { pps = 50, both = true })
	-- balloons on the arch
	for i, bx in ipairs({ -9, 9 }) do
		for j = 1, 4 do
			local b = part(arch, "Balloon", V(1.6, 2, 1.6), CF(bx + rng:NextNumber(-1, 1), 16.5 + j * 0.9, -40 + rng:NextNumber(-1, 1)),
				({ C(255, 210, 0), C(0, 110, 200), C(60, 170, 60), C(230, 50, 50) })[(i + j) % 4 + 1], M.SmoothPlastic, { Shape = Enum.PartType.Ball, Reflectance = 0.15 })
			b:SetAttribute("bob", i * 4 + j)
		end
	end
	-- the stalls
	local stalls = folder("Stalls", campus)
	local clubs = {
		{ "BOAT CLUB", -60, -16, 1, C(0, 45, 110) },
		{ "CHESS ASSOCIATION", -30, -16, 1, C(25, 25, 25) },
		{ "LAW STUDENTS' SOCIETY", 0, -16, 1, C(110, 18, 40) },
		{ "ENGINEERING SOCIETY", 30, -16, 1, C(240, 120, 0) },
		{ "DESSERT SOCIETY", 60, -16, 1, C(235, 120, 170) },
		{ "DEBATING SOCIETY", -60, 16, -1, C(90, 40, 140) },
		{ "COMMERCE SOCIETY", -30, 16, -1, C(20, 120, 90) },
		{ "TRAMPING CLUB", 30, 16, -1, C(60, 110, 40) },
		{ "FILM SOCIETY", 60, 16, -1, C(200, 40, 40) },
	}
	for i, c in ipairs(clubs) do
		stall(stalls, c[1], c[2], c[3], c[4], c[5])
		if i % 3 == 0 then task.wait() end
	end
	-- the Roblox Club: one small folding table off the path, a pizza-box sign
	local rc = model(campus, "RobloxClub")
	kit("Table", rc, 0, 0, 30, 90, 0.75)
	V3.anchors.rc_table = V(0, 2.8, 30)
	V3.anchors.rc_hero = V(0, 0, 33)
	V3.anchors.rc_front = V(0, 0, 25.5)
	-- pizza box (blue lid, red rim) leaning on the table front, hand-written sign
	local box = model(rc, "PizzaBox")
	local lid = part(box, "Lid", V(3.6, 3.6, 0.25), CF(0, 2.6, 28.1) * CFrame.Angles(math.rad(-12), math.pi, 0), C(0, 100, 175), M.Cardboard)
	part(box, "Rim", V(3.6, 0.5, 3.6), CF(0, 2.6, 29.6), C(225, 35, 45), M.Cardboard)
	V3.text(lid, '<font color="#FFE600">ROBLOX</font>\nCLUB\n<font size="18">join pls</font>', { face = Enum.NormalId.Back, pps = 60, color = C(255, 255, 255), stroke = C(10, 10, 30), strokeW = 2,
		font = Font.new("rbxasset://fonts/families/PermanentMarker.json") })
	-- sign-up clipboard with one name
	local clip = part(rc, "Clipboard", V(1.3, 0.08, 1.8), CF(-1.4, 2.95, 30) * CFrame.Angles(0, math.rad(10), 0), C(250, 250, 245), M.SmoothPlastic)
	V3.text(clip, "SIGN UP\n1. me\n2.\n3.", { face = Enum.NormalId.Top, pps = 120, color = C(30, 30, 40), font = Font.new("rbxasset://fonts/families/PermanentMarker.json") })
	-- O-Week poster board by the engineering stall, notice boards, bins, bike rack, lamp posts
	V3.sign(campus, "OWeek", "O-WEEK\nWELCOME!", V(6, 4, 0.3), CF(42, 4, -6) * CFrame.Angles(0, math.rad(200), 0), C(255, 210, 0), C(20, 20, 30), { pps = 50, both = true })
	part(campus, "OWeekPost", V(0.4, 6, 0.4), CF(42, 2, -6), C(40, 40, 40), M.Metal)
	for _, x in ipairs({ -90, -45, 45, 90 }) do
		kit("StreetLamp_Small_Var01", campus, x, 0.6, -8, 0, 1)
		kit("StreetLamp_Small_Var01", campus, x, 0.6, 8, 0, 1)
	end
	for _, x in ipairs({ -75, 75 }) do
		kit("Garbage_Bin_01", campus, x, 0.6, 7.5, 0, 1)
		kit("MetalBench_01_A", campus, x + 8, 0.6, 8, 180, 1)
	end
	for i, xz in ipairs({ { -100, -40 }, { 100, -40 }, { -100, 60 }, { 100, 60 }, { -70, 95 }, { 70, 95 }, { -40, -75 }, { 40, -75 } }) do
		tree(campus, xz[1], xz[2], nil, (i % 2 == 0) and "GenPohutukawa" or "Oak")
	end
	task.wait()

	-- Kate Edger Information Commons (east, faces -X): glass and white panels
	local ke = model(campus, "KateEdger")
	local kx = 128
	part(ke, "Core", V(30, 40, 90), CF(kx + 15, 20, 30), C(214, 212, 204), M.Concrete)
	part(ke, "Roof", V(32, 2, 92), CF(kx + 15, 41, 30), C(90, 95, 100), M.Metal)
	for k = -4, 4 do part(ke, "Band", V(30.4, 3, 1), CF(kx + 15, 8 + ((k + 4) % 4) * 9.5, 30 + k * 10), C(70, 110, 140), M.Glass) end
	for f = 0, 3 do
		for k = -4, 4 do
			part(ke, "Glass", V(0.4, 7.5, 9), CF(kx - 0.2, 5 + f * 9.5, 30 + k * 10), C(110, 160, 190), M.Glass, { Transparency = 0.15, Reflectance = 0.35 })
			part(ke, "Mullion", V(0.6, 9.5, 0.6), CF(kx - 0.3, 5 + f * 9.5, 35 + k * 10), C(225, 225, 225), M.Metal)
		end
		part(ke, "Floor", V(1.2, 1, 90), CF(kx - 0.4, 0.6 + f * 9.5 + 9.3, 30), C(240, 240, 238), M.Concrete)
	end
	V3.sign(ke, "KESign", "KATE EDGER", V(0.6, 4, 34), CF(kx - 1, 36, 30) * CFrame.Angles(0, math.rad(-90), 0), C(240, 240, 238), C(20, 40, 80), { pps = 30 })
	V3.anchors.kateEdger = V(kx, 0, 30)
	-- General Library (west, faces +X): concrete block with vertical fins
	local gl = model(campus, "GeneralLibrary")
	local lx = -128
	part(gl, "Core", V(34, 52, 100), CF(lx - 17, 26, 20), C(196, 190, 178), M.Concrete)
	for k = -9, 9 do
		part(gl, "Fin", V(3, 48, 1.4), CF(lx + 1.5, 26, 20 + k * 5.2), C(214, 208, 196), M.Concrete)
		if k % 2 == 0 then part(gl, "Win", V(0.4, 46, 3.6), CF(lx + 0.2, 26, 20 + k * 5.2 + 2.6), C(70, 90, 110), M.Glass, { Reflectance = 0.25 }) end
	end
	part(gl, "Entry", V(4, 10, 24), CF(lx + 2, 5, 20), C(60, 70, 80), M.Glass, { Transparency = 0.2, Reflectance = 0.3 })
	V3.sign(gl, "GLSign", "GENERAL LIBRARY", V(0.6, 4, 40), CF(lx + 3.6, 13, 20) * CFrame.Angles(0, math.rad(90), 0), C(196, 190, 178), C(30, 30, 35), { pps = 30 })
	V3.anchors.genLib = V(lx, 0, 20)
	task.wait()
	return campus
end

---------------------------------------------------------------------------------------------
-- Symonds Street: four lanes, drive on the left, buses, bus stops, NZ traffic lights, shops
---------------------------------------------------------------------------------------------
local function buildSymonds(W)
	local st = folder("SymondsSt", W)
	local RX = 200
	part(st, "Road", V(36, 0.5, 1400), CF(RX, 0.25, -150), ASPHALT, M.Asphalt)
	part(st, "FootpathW", V(12, 0.9, 1400), CF(RX - 24, 0.45, -150), C(170, 168, 162), M.Concrete)
	part(st, "FootpathE", V(12, 0.9, 1400), CF(RX + 24, 0.45, -150), C(170, 168, 162), M.Concrete)
	part(st, "KerbW", V(0.8, 1, 1400), CF(RX - 18.2, 0.5, -150), C(140, 138, 132), M.Concrete)
	part(st, "KerbE", V(0.8, 1, 1400), CF(RX + 18.2, 0.5, -150), C(140, 138, 132), M.Concrete)
	-- markings: white dashed centre and lane lines, yellow broken no-stopping lines at the kerb (NZ)
	for z = -840, 540, 12 do
		part(st, "Centre", V(0.35, 0.52, 6), CF(RX, 0.26, z), C(240, 240, 235), M.SmoothPlastic)
		part(st, "LaneW", V(0.3, 0.52, 3), CF(RX - 9, 0.26, z), C(235, 235, 230), M.SmoothPlastic)
		part(st, "LaneE", V(0.3, 0.52, 3), CF(RX + 9, 0.26, z), C(235, 235, 230), M.SmoothPlastic)
		part(st, "NoStopW", V(0.3, 0.52, 4), CF(RX - 17.3, 0.26, z + 3), C(250, 205, 30), M.SmoothPlastic)
		part(st, "NoStopE", V(0.3, 0.52, 4), CF(RX + 17.3, 0.26, z + 3), C(250, 205, 30), M.SmoothPlastic)
	end
	-- "BUS LANE" painted on the left lanes
	for _, z in ipairs({ -200, 20, 180 }) do
		local p = part(st, "BusLaneW", V(8, 0.53, 10), CF(RX - 13.5, 0.27, z), ASPHALT, M.Asphalt)
		V3.text(p, "BUS\nLANE", { face = Enum.NormalId.Top, color = C(240, 240, 235), pps = 30 })
	end
	-- zebra crossing by the campus
	for i = -7, 7 do
		part(st, "Zebra", V(2.2, 0.53, 9), CF(RX + i * 2.4, 0.27, 60) * CFrame.Angles(0, math.rad(90), 0), C(245, 245, 240), M.SmoothPlastic)
	end
	task.wait()
	-- NZ traffic signals: black housings, yellow backboards
	local function signal(x, z, yaw)
		local s = model(st, "Signal")
		local cf = CF(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0)
		part(s, "Pole", V(0.6, 12, 0.6), cf * CF(0, 6, 0), C(70, 72, 76), M.Metal)
		part(s, "Back", V(2.4, 6.2, 0.2), cf * CF(0, 9.5, -0.55), C(250, 205, 30), M.SmoothPlastic)
		part(s, "Box", V(1.6, 5.2, 1), cf * CF(0, 9.5, -1.1), C(20, 20, 22), M.SmoothPlastic)
		local cols = { C(220, 30, 30), C(250, 170, 20), C(40, 220, 90) }
		for i = 1, 3 do
			local l = part(s, "Lamp" .. i, V(1.1, 1.1, 0.3), cf * CF(0, 11.2 - (i - 1) * 1.7, -1.7), cols[i], (i == 3) and M.Neon or M.SmoothPlastic,
				{ Shape = Enum.PartType.Cylinder, CFrame = cf * CF(0, 11.2 - (i - 1) * 1.7, -1.7) * CFrame.Angles(0, math.rad(90), 0) })
			if i ~= 3 then l.Color = l.Color:Lerp(C(20, 20, 20), 0.6) end
		end
		-- pedestrian button box
		part(s, "Button", V(0.8, 1.2, 0.5), cf * CF(0, 3.8, -0.55), C(250, 205, 30), M.SmoothPlastic)
		return s
	end
	signal(RX - 19.5, 50, 180); signal(RX + 19.5, 70, 0); signal(RX - 19.5, 70, 90); signal(RX + 19.5, 50, -90)
	-- road signs: NZ style
	local function roadSign(x, z, yaw, text, bg, fg, shape)
		local s = model(st, "RoadSign")
		local cf = CF(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0)
		part(s, "Pole", V(0.35, 8, 0.35), cf * CF(0, 4, 0), C(150, 150, 150), M.Metal)
		local face = part(s, "Face", V(shape == "round" and 3 or 5, shape == "round" and 3 or 1.6, 0.15), cf * CF(0, 7.6, -0.3), bg, M.SmoothPlastic,
			shape == "round" and { Shape = Enum.PartType.Cylinder, Size = V(0.15, 3, 3), CFrame = cf * CF(0, 7.6, -0.3) * CFrame.Angles(0, math.rad(90), 0) } or nil)
		V3.text(face, text, { face = shape == "round" and Enum.NormalId.Left or Enum.NormalId.Front, color = fg, pps = 60 })
		return s
	end
	roadSign(RX - 20, -30, 180, "SYMONDS ST", C(20, 80, 160), C(255, 255, 255))
	roadSign(RX - 20, 130, 180, "50", C(255, 255, 255), C(20, 20, 20), "round")
	roadSign(RX + 20, -90, 0, "SYMONDS ST", C(20, 80, 160), C(255, 255, 255))
	-- bus stops (digital "real time" boards; the frame function writes the message)
	V3.busStops = {}
	for i, z in ipairs({ -60, 140 }) do
		local b = kit("Bus_Stop_01_A", st, RX - 25, 0.9, z, 90, 1)
		local board = model(st, "RTBoard" .. i)
		part(board, "Pole", V(0.4, 9, 0.4), CF(RX - 21, 4.5, z + 9), C(40, 40, 44), M.Metal)
		local scr = part(board, "Screen", V(5.6, 2.4, 0.4), CF(RX - 21, 8.6, z + 9) * CFrame.Angles(0, math.rad(-90), 0), C(12, 12, 14), M.SmoothPlastic)
		local g, t = V3.text(scr, "70 Britomart  2 min", { face = Enum.NormalId.Front, color = C(255, 170, 30), pps = 80, light = 0, brightness = 2.2,
			font = Font.new("rbxasset://fonts/families/Inconsolata.json", Enum.FontWeight.Bold) })
		local g2, t2 = V3.text(scr, "70 Britomart  2 min", { face = Enum.NormalId.Back, color = C(255, 170, 30), pps = 80, light = 0, brightness = 2.2,
			font = Font.new("rbxasset://fonts/families/Inconsolata.json", Enum.FontWeight.Bold) })
		table.insert(V3.busStops, { t, t2 })
		V3.anchors["busStop" .. i] = V(RX - 26, 0.9, z)
	end
	-- shops on the east side (two-storey Victorian shopfronts and modern blocks)
	local shopNames = { "DAIRY", "SUSHI", "BUBBLE TEA", "PHARMACY", "BOOKS", "KEBABS", "CAFE", "PRINT SHOP", "BURGERS", "RAMEN" }
	for i = 0, 25 do
		local z = -520 + i * 34
		local h = rng:NextNumber(20, 34)
		local col = ({ C(230, 220, 200), C(200, 90, 70), C(220, 200, 150), C(170, 190, 200), C(240, 240, 235) })[rng:NextInteger(1, 5)]
		local shop = model(st, "Shop")
		part(shop, "Body", V(28, h, 32), CF(RX + 46, h / 2, z), col, M.Brick)
		part(shop, "Front", V(0.5, 9, 26), CF(RX + 31.9, 4.5, z), C(90, 120, 140), M.Glass, { Transparency = 0.2, Reflectance = 0.3 })
		part(shop, "Awning", V(5, 0.6, 32), CF(RX + 30, 10.5, z), C(60, 60, 66), M.Metal)
		V3.sign(shop, "Name", shopNames[(i % #shopNames) + 1], V(0.4, 2.6, 18), CF(RX + 31.6, 13, z) * CFrame.Angles(0, math.rad(-90), 0), col:Lerp(C(30, 30, 30), 0.6), C(255, 255, 255), { pps = 30 })
		for w = 1, 3 do
			part(shop, "UpWin", V(0.4, 5, 4.5), CF(RX + 31.8, 19, z - 11 + w * 5.5), C(60, 80, 100), M.Glass, { Reflectance = 0.3 })
		end
		if i % 5 == 0 then task.wait() end
	end
	-- street trees, lamp posts, power poles on the west footpath
	for z = -500, 500, 44 do
		tree(st, RX - 27, z + 10, 0.8, "GenPohutukawa")
		kit("StreetLightPole_01_A", st, RX + 21, 0.9, z, 90, 1)
	end
	-- parked and moving traffic (moved by the frame function)
	local traffic = folder("Traffic", st)
	local carKits = { "CarProp", "CarMesh", "CarProp", "CarMesh" }
	for i = 1, 14 do
		local k = carKits[(i % #carKits) + 1]
		local c = kit(k, traffic, RX + ((i % 2 == 0) and -13.5 or 13.5), 0.5, -400 + i * 60, (i % 2 == 0) and 180 or 0, 1)
		c.Name = "Car" .. i
		c:SetAttribute("lane", (i % 2 == 0) and -4.5 or 4.5)
		c:SetAttribute("z0", -400 + i * 60)
	end
	for i = 1, 4 do
		local b = kit("GenBus", traffic, RX - 13.5, 0.5, -300 + i * 150, 180, 2.1)
		b.Name = "Bus" .. i
		b:SetAttribute("z0", -300 + i * 150)
	end
	return st
end

---------------------------------------------------------------------------------------------
-- interior sets
---------------------------------------------------------------------------------------------
local function buildLibrary(W)
	-- General Library inside: ground floor = the "lobby" with a spawn pad, level two = a speed-run course
	local lib = folder("LibraryInside", W)
	local O = V(0, 0, 900)
	local function at(x, y, z) return CF(O + V(x, y, z)) end
	part(lib, "Floor", V(120, 1, 120), at(0, -0.5, 0), C(120, 60, 60), M.Carpet)
	part(lib, "WallBack", V(120, 60, 2), at(0, 30, -60), C(225, 215, 195), M.Plaster)
	part(lib, "WallL", V(2, 60, 120), at(-60, 30, 0), C(225, 215, 195), M.Plaster)
	part(lib, "WallR", V(2, 60, 120), at(60, 30, 0), C(225, 215, 195), M.Plaster)
	part(lib, "Ceiling", V(120, 2, 120), at(0, 60, 0), C(240, 236, 228), M.Plaster)
	for i = -2, 2 do
		local lp = part(lib, "Light", V(30, 0.5, 4), at(i * 22, 59, 0), C(255, 250, 235), M.Neon)
		local sl = Instance.new("SurfaceLight"); sl.Face = Enum.NormalId.Bottom; sl.Range = 40; sl.Brightness = 1.4; sl.Angle = 120; sl.Parent = lp
	end
	-- the lobby spawn pad (glowing, checkered)
	local pad = part(lib, "SpawnPad", V(14, 1, 14), at(0, 0.5, 8), C(40, 40, 46), M.DiamondPlate)
	local ring = part(lib, "SpawnRing", V(1, 14.4, 14.4), at(0, 0.6, 8) * CFrame.Angles(0, 0, math.rad(90)), C(80, 200, 255), M.Neon, { Shape = Enum.PartType.Cylinder, Transparency = 0.35 })
	V3.sign(lib, "LobbySign", "LOBBY", V(30, 6, 0.6), at(0, 30, -58.5), C(15, 15, 25), C(255, 230, 0), { pps = 30, brightness = 2, light = 0 })
	V3.sign(lib, "QueueSign", "PLAYERS: 48/50", V(18, 3, 0.4), at(0, 24.5, -58.6), C(15, 15, 25), C(255, 255, 255), { pps = 30, brightness = 2, light = 0 })
	-- shelves around the lobby
	for i = 0, 5 do
		kit("Bookshelves", lib, O.X - 50, 0, O.Z - 40 + i * 16, 90, 1)
		kit("Bookshelves", lib, O.X + 50, 0, O.Z - 40 + i * 16, -90, 1)
	end
	-- level two: mezzanine with a neon speed-run course over the stacks
	part(lib, "Mezz", V(120, 1.5, 36), at(0, 22, -40), C(150, 110, 80), M.WoodPlanks)
	part(lib, "MezzRail", V(120, 3, 0.4), at(0, 24.2, -22), C(40, 40, 44), M.Metal)
	V3.sign(lib, "L2", "LEVEL 2", V(12, 3, 0.4), at(-40, 27, -21.7) * CFrame.Angles(0, math.pi, 0), C(240, 240, 235), C(20, 20, 30), { pps = 40 })
	local obby = model(lib, "Obby")
	local cols = { C(255, 70, 70), C(255, 200, 0), C(70, 200, 90), C(60, 150, 255), C(200, 90, 255) }
	for i = 0, 10 do
		local p = part(obby, "Step" .. i, V(5, 1, 5), at(-45 + i * 9, 24 + (i % 3) * 1.5, -40 + ((i % 2 == 0) and -5 or 5)), cols[(i % #cols) + 1], M.Neon)
	end
	for i = 0, 4 do
		part(obby, "Kill" .. i, V(6, 0.6, 26), at(-36 + i * 18, 22.9, -40), C(255, 30, 20), M.Neon)
	end
	-- stacks under the mezzanine
	for i = 0, 6 do
		kit("Bookshelves", lib, O.X - 45 + i * 15, 0, O.Z - 50, 0, 1)
	end
	V3.anchors.libSpawn = O + V(0, 1, 8)
	V3.anchors.libL2 = O + V(-45, 24, -40)
	return lib
end

local function buildCourt(W)
	local court = folder("Courtroom", W)
	local O = V(900, 0, 0)
	local function at(x, y, z) return CF(O + V(x, y, z)) end
	local WOOD = C(120, 72, 40)
	part(court, "Floor", V(80, 1, 80), at(0, -0.5, 0), C(105, 60, 35), M.WoodPlanks)
	part(court, "WallBack", V(80, 28, 2), at(0, 14, -40), C(160, 120, 80), M.Wood)
	part(court, "WallL", V(2, 28, 80), at(-40, 14, 0), C(160, 120, 80), M.Wood)
	part(court, "WallR", V(2, 28, 80), at(40, 14, 0), C(160, 120, 80), M.Wood)
	-- open roof: daylight lights the room (a closed box renders too dark)
	part(court, "Bench", V(24, 7, 6), at(0, 3.5, -30), WOOD, M.Wood)
	part(court, "BenchTop", V(26, 0.6, 7), at(0, 7.3, -30), C(90, 50, 25), M.Wood)
	part(court, "Dais", V(30, 2, 12), at(0, 1, -33), C(95, 55, 30), M.WoodPlanks)
	part(court, "Crest", V(10, 10, 0.4), at(0, 24, -39), C(200, 170, 90), M.Metal, { Shape = Enum.PartType.Cylinder, Size = V(0.4, 10, 10), CFrame = at(0, 17, -38.7) * CFrame.Angles(0, math.rad(90), 0) })
	V3.sign(court, "Moot", "MOOT COURT", V(20, 3, 0.4), at(0, 24, -38.6), C(60, 30, 15), C(240, 210, 120), { pps = 40 })
	-- counsel tables
	for _, x in ipairs({ -14, 14 }) do
		part(court, "Table", V(12, 0.6, 5), at(x, 3.4, -6), WOOD, M.Wood)
		part(court, "TableFront", V(12, 3, 0.4), at(x, 1.7, -3.6), WOOD, M.Wood)
	end
	-- gavel on the bench
	local gav = model(court, "Gavel")
	part(gav, "Head", V(1.4, 0.6, 0.6), at(4, 8.0, -29.5), C(80, 40, 20), M.Wood, { Shape = Enum.PartType.Cylinder })
	part(gav, "Handle", V(0.25, 0.25, 1.6), at(4, 8.0, -28.6), C(100, 55, 25), M.Wood)
	-- the obby the loser gets to replay: neon steps up the side wall to a "WIN" pad
	local obby = model(court, "Obby")
	local cols = { C(255, 70, 70), C(255, 200, 0), C(70, 200, 90), C(60, 150, 255) }
	for i = 0, 7 do
		part(obby, "Step" .. i, V(4, 1, 4), at(30 - (i % 2) * 6, 3 + i * 3.4, 22 - i * 6), cols[(i % 4) + 1], M.Neon)
	end
	V3.sign(obby, "Win", "WIN", V(8, 2, 0.4), at(26, 32, -26), C(20, 160, 60), C(255, 255, 255), { pps = 40, brightness = 2, light = 0 })
	V3.anchors.judge = O + V(0, 2, -33)
	V3.anchors.counselL = O + V(-14, 0, -1)
	V3.anchors.counselR = O + V(14, 0, -1)
	V3.anchors.courtObby = O + V(30, 3, 22)
	return court
end

local function buildBaseplate(W)
	local bp = folder("Baseplate", W)
	local O = V(-900, 0, 0)
	local src = workspace:FindFirstChild("Baseplate") or game.ServerStorage:FindFirstChild("Baseplate")
	local plate = src:Clone()
	plate.Name = "ClassicBaseplate"
	plate.Size = V(512, 16, 512)
	plate.CFrame = CF(O + V(0, -8, 0))
	plate.Transparency = 0
	plate.Color = C(91, 93, 105)
	for _, d in ipairs(plate:GetChildren()) do
		if d:IsA("Texture") then d.Transparency = 0.2 end
	end
	plate.Parent = bp
	-- classic spawn location
	local sp = part(bp, "Spawn", V(12, 1, 12), CF(O + V(0, 0.5, -30)), C(165, 165, 165), M.SmoothPlastic)
	local dec = Instance.new("Decal"); dec.Face = Enum.NormalId.Top; dec.Texture = "rbxasset://textures/SpawnLocation.png"; dec.Parent = sp
	-- giant chess board on the baseplate
	for i = 0, 7 do
		for j = 0, 7 do
			part(bp, "Sq", V(6, 0.4, 6), CF(O + V(-21 + i * 6, 0.2, -21 + j * 6)), ((i + j) % 2 == 0) and C(240, 240, 235) or C(30, 30, 34), M.SmoothPlastic)
		end
	end
	V3.anchors.baseplate = O
	return bp
end

---------------------------------------------------------------------------------------------
function V3.buildWorld()
	local old = workspace:FindFirstChild("V3")
	if old then old:Destroy() end
	-- park the v1 world (kept, not deleted)
	local keep = ITT.folder("V1Parked", game.ServerStorage)
	for _, n in ipairs({ "Places", "Crowd" }) do
		local f = workspace:FindFirstChild(n)
		if f then f.Parent = keep end
	end
	local bp = workspace:FindFirstChild("Baseplate")
	if bp then bp.Transparency = 1; bp.CanCollide = false; bp.CFrame = CF(0, -60, 0) end
	local W = folder("V3", workspace)
	V3.anchors = {}
	buildCity(W); task.wait()
	buildPark(W); task.wait()
	buildCampus(W); task.wait()
	buildSymonds(W); task.wait()
	buildLibrary(W); task.wait()
	buildCourt(W); task.wait()
	buildBaseplate(W)
	V3.light("day")
	local n = #W:GetDescendants()
	return "world built: " .. n .. " instances"
end

return "v3_world loaded"
