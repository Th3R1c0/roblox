-- Episode 1 v3 cast: R6 characters (drawn faces on face cards, see core.lua) dressed by club.
-- Members of one club share an outfit; every person differs by hair, skin, accessories.
local ITT = _G.ITT
local V3 = ITT.v3
local C = Color3.fromRGB
local V = Vector3.new
local CF = CFrame.new
local M = Enum.Material

local SK = { C(234, 184, 146), C(160, 110, 80), C(245, 215, 190), C(120, 80, 60), C(204, 142, 105), C(250, 225, 200) }
local HAIR = {
	down = "1772336109", bun = "62724852", pony = "30267476", springCap = "228449997", redBeanie = "221175236",
	headphones = "139589487", galaxy = "319642066", funBeanie = "346674836", sunHat = "236398736", purpleBeanie = "262391075",
	straw = "236398519", badDay = "236398436",
}
local ACC = {
	glasses = "11884330", tieBlack = "11366528996", tieBlue = "28503039", hivis1 = "14438332755", hivis2 = "10243897451",
	hivis3 = "7295674407", apron1 = "94008078772851", apron2 = "12888343382", chefHat = "15187664310", visor = "119085213",
	visor2 = "119085881",
}
V3.HAIR, V3.ACC = HAIR, ACC

-- decorate a torso face with a SurfaceGui; draw(frame) adds the content
local function torsoGui(m, face, draw)
	local g = Instance.new("SurfaceGui")
	g.Name = "Shirt_" .. face.Name
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 100
	g.LightInfluence = 1
	g.Parent = m.Torso
	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = g
	draw(root)
	return g
end
local function rect(parent, x, y, w, h, col)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = col
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.Parent = parent
	return f
end
local function label(parent, text, x, y, w, h, col, font)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromScale(x, y)
	t.Size = UDim2.fromScale(w, h)
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = col
	t.FontFace = font or Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
	t.Parent = parent
	return t
end

local OUTFIT = {}
-- Boat Club: navy rowing suit with a white chest band and "BOAT CLUB" text
OUTFIT.boat = function(m)
	for _, f in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		torsoGui(m, f, function(r)
			rect(r, 0, 0.32, 1, 0.16, C(255, 255, 255))
			rect(r, 0, 0.48, 1, 0.05, C(120, 190, 255))
			if f == Enum.NormalId.Front then label(r, "BOAT CLUB", 0.08, 0.6, 0.84, 0.18, C(255, 255, 255)) end
		end)
	end
end
-- Chess Association: black-and-white checkered shirt
OUTFIT.chess = function(m)
	for _, f in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
		torsoGui(m, f, function(r)
			for i = 0, 3 do
				for j = 0, 3 do
					rect(r, i / 4, j / 4, 0.25, 0.25, ((i + j) % 2 == 0) and C(245, 245, 240) or C(25, 25, 28))
				end
			end
		end)
	end
end
-- Law Students' Society: dark suit, white shirt V, lapels
OUTFIT.law = function(m)
	torsoGui(m, Enum.NormalId.Front, function(r)
		local v = rect(r, 0.36, 0, 0.28, 0.55, C(250, 250, 248))
		rect(r, 0.47, 0, 0.06, 0.6, C(20, 20, 24))
		rect(r, 0.3, 0, 0.08, 0.45, C(15, 15, 20))
		rect(r, 0.62, 0, 0.08, 0.45, C(15, 15, 20))
		for k = 0, 2 do rect(r, 0.47, 0.62 + k * 0.12, 0.05, 0.05, C(200, 200, 205)) end
	end)
end
-- Engineering Society: hi-vis reflective stripes over orange
OUTFIT.eng = function(m)
	for _, f in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
		torsoGui(m, f, function(r)
			rect(r, 0, 0.55, 1, 0.1, C(225, 230, 235))
			rect(r, 0, 0.78, 1, 0.1, C(225, 230, 235))
			if f == Enum.NormalId.Front then
				rect(r, 0.2, 0, 0.1, 0.55, C(225, 230, 235))
				rect(r, 0.7, 0, 0.1, 0.55, C(225, 230, 235))
			end
			if f == Enum.NormalId.Back then label(r, "ENGSOC", 0.1, 0.15, 0.8, 0.25, C(30, 30, 30)) end
		end)
	end
end
-- Dessert Society: pink tee, white apron bib with a cupcake
OUTFIT.dessert = function(m)
	torsoGui(m, Enum.NormalId.Front, function(r)
		rect(r, 0.18, 0.12, 0.64, 0.88, C(255, 255, 255))
		label(r, "🧁", 0.3, 0.3, 0.4, 0.35, C(255, 255, 255), Font.new("rbxasset://fonts/families/BuilderSans.json"))
		label(r, "DESSERT SOC", 0.2, 0.7, 0.6, 0.12, C(220, 90, 140))
	end)
end
-- Roblox Club hoodie (the hero): purple with the club's own badge
OUTFIT.robloxclub = function(m)
	torsoGui(m, Enum.NormalId.Front, function(r)
		local badge = rect(r, 0.3, 0.18, 0.4, 0.34, C(255, 230, 0))
		local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0.2, 0); cr.Parent = badge
		label(badge, "RC", 0.05, 0.05, 0.9, 0.9, C(30, 20, 60))
		rect(r, 0.12, 0.72, 0.76, 0.22, C(110, 70, 170))
	end)
end
-- generic tees / hoodies with a stripe or print
OUTFIT.tee = function(m, col)
	torsoGui(m, Enum.NormalId.Front, function(r)
		rect(r, 0.15, 0.25, 0.7, 0.12, col)
	end)
end
OUTFIT.lanyard = function(m)
	torsoGui(m, Enum.NormalId.Front, function(r)
		rect(r, 0.3, 0, 0.05, 0.5, C(0, 80, 160))
		rect(r, 0.65, 0, 0.05, 0.5, C(0, 80, 160))
		local card = rect(r, 0.38, 0.45, 0.24, 0.3, C(255, 255, 255))
		label(card, "O-WEEK", 0, 0.1, 1, 0.4, C(0, 80, 160))
	end)
end

-- welded hat built from parts (hard hat, chef hat, judge wig)
local function weldTo(m, p, off)
	p.CanCollide = false; p.Anchored = false; p.Massless = true
	local w = Instance.new("Weld"); w.Part0 = m.Head; w.Part1 = p; w.C0 = off; w.Parent = p
	p.Parent = m
end
local function hardHat(m, col)
	local crown = Instance.new("Part"); crown.Name = "HardHat"; crown.Shape = Enum.PartType.Cylinder; crown.Size = V(0.75, 1.55, 1.55)
	crown.Color = col; crown.Material = M.SmoothPlastic; crown.Reflectance = 0.08
	weldTo(m, crown, CF(0, 0.95, 0) * CFrame.Angles(0, 0, math.rad(90)))
	local top = Instance.new("Part"); top.Name = "HardHatTop"; top.Shape = Enum.PartType.Ball; top.Size = V(1.55, 0.7, 1.55)
	top.Color = col; top.Material = M.SmoothPlastic
	weldTo(m, top, CF(0, 1.3, 0))
	local ridge = Instance.new("Part"); ridge.Name = "Ridge"; ridge.Size = V(0.25, 0.25, 1.6); ridge.Color = col; ridge.Material = M.SmoothPlastic
	weldTo(m, ridge, CF(0, 1.55, 0))
	local brim = Instance.new("Part"); brim.Name = "Brim"; brim.Shape = Enum.PartType.Cylinder; brim.Size = V(0.12, 2.0, 2.0)
	brim.Color = col; brim.Material = M.SmoothPlastic
	weldTo(m, brim, CF(0, 0.62, -0.12) * CFrame.Angles(0, 0, math.rad(90)))
end
local function judgeWig(m)
	for i = -1, 1 do
		for j = 0, 2 do
			local b = Instance.new("Part"); b.Name = "Wig"; b.Shape = Enum.PartType.Ball; b.Size = V(0.9, 0.9, 0.9)
			b.Color = C(240, 238, 230); b.Material = M.Fabric
			weldTo(m, b, CF(i * 0.75, 0.55 - j * 0.45, 0.35 + math.abs(i) * 0.1))
		end
	end
	local top = Instance.new("Part"); top.Name = "WigTop"; top.Size = V(2.1, 0.6, 1.9); top.Color = C(240, 238, 230); top.Material = M.Fabric
	weldTo(m, top, CF(0, 0.75, 0.05))
end

local CAST = {
	-- story
	{ id = "hero", club = "robloxclub", skin = SK[1], shirt = C(140, 90, 200), pants = C(55, 70, 120), arm = C(140, 90, 200), hair = HAIR.bun, hairColor = C(55, 32, 22), face = "f", default = "neutral" },
	{ id = "firstyear", club = "lanyard", skin = SK[3], shirt = C(250, 160, 190), pants = C(70, 100, 160), hair = HAIR.pony, hairColor = C(210, 160, 80), face = "f", default = "confused" },
	{ id = "you", club = "tee", tee = C(255, 255, 255), skin = SK[5], shirt = C(70, 75, 85), pants = C(40, 45, 60), arm = C(70, 75, 85), hair = HAIR.headphones, face = "m", default = "neutral" },
	{ id = "judge", skin = SK[2], shirt = C(20, 20, 24), pants = C(20, 20, 24), arm = C(20, 20, 24), face = "m", default = "bored", wig = true },
	-- Boat Club (navy, visors, oars)
	{ id = "boat1", club = "boat", skin = SK[1], shirt = C(0, 40, 100), pants = C(0, 40, 100), hair = HAIR.pony, hairColor = C(220, 180, 90), hat = ACC.visor, face = "f", default = "determined" },
	{ id = "boat2", club = "boat", skin = SK[2], shirt = C(0, 40, 100), pants = C(0, 40, 100), hat = ACC.visor2, face = "m", default = "determined" },
	{ id = "boat3", club = "boat", skin = SK[4], shirt = C(0, 40, 100), pants = C(0, 40, 100), hair = HAIR.down, hairColor = C(20, 15, 10), face = "m", default = "smile" },
	{ id = "boat4", club = "boat", skin = SK[6], shirt = C(0, 40, 100), pants = C(0, 40, 100), hair = HAIR.bun, hairColor = C(150, 60, 30), face = "f", default = "determined" },
	-- Chess Association (checkered, glasses)
	{ id = "chess1", club = "chess", skin = SK[3], shirt = C(30, 30, 30), pants = C(30, 30, 34), faceAcc = ACC.glasses, hair = HAIR.down, hairColor = C(90, 60, 30), face = "m", default = "suspicious" },
	{ id = "chess2", club = "chess", skin = SK[2], shirt = C(30, 30, 30), pants = C(30, 30, 34), faceAcc = ACC.glasses, hair = HAIR.bun, hairColor = C(15, 10, 10), face = "f", default = "suspicious" },
	{ id = "chess3", club = "chess", skin = SK[5], shirt = C(30, 30, 30), pants = C(30, 30, 34), hat = HAIR.badDay, face = "m", default = "side_eye" },
	-- Law Students' Society (suits, ties)
	{ id = "law1", club = "law", skin = SK[3], shirt = C(28, 28, 34), pants = C(28, 28, 34), arm = C(28, 28, 34), neck = ACC.tieBlack, hair = HAIR.down, hairColor = C(40, 25, 15), face = "m", default = "angry" },
	{ id = "law2", club = "law", skin = SK[2], shirt = C(28, 28, 34), pants = C(28, 28, 34), arm = C(28, 28, 34), hair = HAIR.pony, hairColor = C(25, 15, 10), face = "f", default = "smug" },
	{ id = "law3", club = "law", skin = SK[6], shirt = C(28, 28, 34), pants = C(28, 28, 34), arm = C(28, 28, 34), neck = ACC.tieBlue, hair = HAIR.galaxy, hairColor = C(200, 170, 110), face = "m", default = "furious" },
	-- Engineering Society (hi-vis, hard hats)
	{ id = "eng1", club = "eng", skin = SK[1], shirt = C(255, 120, 0), pants = C(40, 50, 75), arm = C(255, 120, 0), hardhat = C(255, 210, 0), face = "m", default = "determined" },
	{ id = "eng2", club = "eng", skin = SK[4], shirt = C(200, 240, 20), pants = C(40, 50, 75), arm = C(200, 240, 20), hardhat = C(255, 255, 255), face = "f", default = "smile" },
	{ id = "eng3", club = "eng", skin = SK[3], shirt = C(255, 120, 0), pants = C(40, 50, 75), arm = C(255, 120, 0), hardhat = C(255, 210, 0), face = "m", default = "grin" },
	-- Dessert Society (pink, aprons, chef hats)
	{ id = "dessert1", club = "dessert", skin = SK[6], shirt = C(250, 150, 190), pants = C(255, 255, 255), hat = ACC.chefHat, face = "f", default = "happy" },
	{ id = "dessert2", club = "dessert", skin = SK[2], shirt = C(250, 150, 190), pants = C(255, 255, 255), hair = HAIR.down, hairColor = C(240, 120, 170), face = "m", default = "smile" },
	{ id = "dessert3", club = "dessert", skin = SK[5], shirt = C(250, 150, 190), pants = C(255, 255, 255), hat = ACC.chefHat, face = "f", default = "love" },
}
-- other clubs' members and Quad visitors
local EXTRA_SHIRTS = { C(200, 70, 70), C(70, 130, 200), C(90, 170, 110), C(230, 180, 60), C(150, 100, 190), C(240, 240, 240), C(60, 60, 70), C(230, 130, 160), C(40, 150, 150), C(240, 140, 60) }
local EXTRA_HAIR = { HAIR.down, HAIR.pony, HAIR.springCap, HAIR.redBeanie, HAIR.galaxy, HAIR.funBeanie, HAIR.sunHat, HAIR.purpleBeanie, HAIR.straw, HAIR.bun, nil, HAIR.headphones }
local HAIR_COL = { C(30, 20, 15), C(90, 55, 30), C(200, 160, 90), C(15, 10, 10), C(150, 60, 30) }
for i = 1, 30 do
	local shirt = EXTRA_SHIRTS[(i % #EXTRA_SHIRTS) + 1]
	table.insert(CAST, {
		id = "extra" .. i, club = "tee", tee = EXTRA_SHIRTS[((i * 7) % #EXTRA_SHIRTS) + 1], skin = SK[(i % #SK) + 1], shirt = shirt,
		pants = ({ C(50, 60, 90), C(40, 40, 46), C(120, 100, 80), C(70, 100, 160) })[(i % 4) + 1],
		arm = (i % 3 == 0) and shirt or nil, hair = EXTRA_HAIR[(i % #EXTRA_HAIR) + 1],
		hairColor = (i % 4 == 0) and HAIR_COL[(i % #HAIR_COL) + 1] or nil,
		face = (i % 2 == 0) and "f" or "m", default = ({ "neutral", "smile", "bored", "happy", "side_eye" })[(i % 5) + 1],
	})
end
V3.CAST = CAST

function V3.buildCast()
	-- park the v1 cast
	local keep = ITT.folder("V1Parked", game.ServerStorage)
	local old = workspace:FindFirstChild("Cast")
	if old and not old:GetAttribute("v3") then old.Name = "CastV1"; old.Parent = keep end
	local castFolder = ITT.folder("Cast")
	castFolder:SetAttribute("v3", true)
	castFolder:ClearAllChildren()
	ITT.tracks = {}
	local out = {}
	for i, s in ipairs(CAST) do
		local spec = { id = s.id, skin = s.skin, shirt = s.shirt, pants = s.pants, armColor = s.arm, hair = s.hair, hat = s.hat, faceAcc = s.faceAcc,
			neck = s.neck, hairColor = s.hairColor, face = s.face, default = s.default }
		local ok, err = pcall(ITT.buildCharacter, spec)
		if not ok then
			table.insert(out, s.id .. ": " .. tostring(err))
			spec.hair, spec.hat, spec.faceAcc, spec.neck = nil, nil, nil, nil
			ITT.buildCharacter(spec)
		end
		local m = ITT.char(s.id)
		if s.club and OUTFIT[s.club] then OUTFIT[s.club](m, s.tee) end
		if s.hardhat then hardHat(m, s.hardhat) end
		if s.wig then judgeWig(m) end
		if s.hat == ACC.chefHat then
			for _, a in ipairs(m:GetChildren()) do
				if a:IsA("Accessory") then
					local h = a:FindFirstChild("Handle")
					if h then
						local mesh = h:FindFirstChildOfClass("SpecialMesh")
						if mesh then mesh.TextureId = "" end
						if h:IsA("MeshPart") then h.TextureID = "" end
						h.Color = C(250, 250, 250)
					end
				end
			end
		end
		m:SetAttribute("skin0", s.skin)
		m:SetAttribute("shirt0", s.shirt)
		m:SetAttribute("pants0", s.pants)
		m:SetAttribute("arm0", s.arm or s.skin)
		m:SetAttribute("club", s.club or "")
		ITT.park(m)
		if i % 6 == 0 then task.wait() end
	end
	-- converted crowd: 140 simple clones in classic yellow/blue/green, with the hair of random extras
	local crowd = ITT.folder("Crowd")
	crowd:ClearAllChildren()
	for i = 1, 140 do
		local base = ITT.char("extra" .. ((i % 30) + 1))
		local c = base:Clone()
		c.Name = "fan" .. i
		for _, g in ipairs(c.Torso:GetChildren()) do if g:IsA("SurfaceGui") then g:Destroy() end end
		c.Head.Color = V3.NOOB.y; c["Left Arm"].Color = V3.NOOB.y; c["Right Arm"].Color = V3.NOOB.y
		c.Torso.Color = V3.NOOB.b; c["Left Leg"].Color = V3.NOOB.g; c["Right Leg"].Color = V3.NOOB.g
		c:SetAttribute("faceVariant", base:GetAttribute("faceVariant"))
		c.Parent = crowd
		c:PivotTo(CF(0, -500, 0))
		if i % 20 == 0 then task.wait() end
	end
	return "cast built " .. #CAST .. " + crowd 140. problems: " .. table.concat(out, "; ")
end

return "v3_cast loaded"
