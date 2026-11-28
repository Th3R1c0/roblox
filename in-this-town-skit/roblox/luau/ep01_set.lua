-- Episode 1 set dressing: cast, extra places (bedroom, library), story props. Rebuildable; run after core/kits/place_quad.
local ITT = _G.ITT
local C = Color3.fromRGB
local part = ITT.part

ITT.ep = ITT.ep or {}
local EP = ITT.ep

-- colours
local SKIN_TAN = C(234, 184, 146)
local SKIN_BROWN = C(160, 110, 80)
local SKIN_LIGHT = C(245, 215, 190)
local NOOB_Y = C(245, 205, 48)
local NOOB_B = C(31, 123, 214)
local NOOB_G = C(74, 168, 61)
EP.NOOB = { y = NOOB_Y, b = NOOB_B, g = NOOB_G }

-- hair / hat ids (rigid accessories that survive R6)
local HAIR_GIRL = "62724852"       -- bun
local HAIR_DOWN = "1772336109"     -- Down to Earth Hair
local PONYTAIL = "30267476"        -- Sporty Ponytail
local CAP_RED = "12803855954"
local BEANIE = "236398436"         -- Bad Hair Day Beanie
local CAP_OLD = "11956259"

local function cast()
	local specs = {
		-- story characters
		{ id = "hero", skin = SKIN_TAN, shirt = C(140, 90, 200), pants = C(60, 80, 140), hair = HAIR_GIRL, hairColor = C(60, 35, 25), face = "f", default = "neutral" },
		{ id = "libguy", skin = SKIN_LIGHT, shirt = C(46, 70, 52), pants = C(40, 40, 46), armColor = C(46, 70, 52), hat = BEANIE, face = "m", default = "bored" },
		{ id = "mum", skin = SKIN_TAN, shirt = C(220, 120, 90), pants = C(70, 70, 90), hair = HAIR_DOWN, hairColor = C(70, 40, 30), face = "f", default = "worried" },
		{ id = "official", skin = SKIN_BROWN, shirt = C(40, 40, 60), pants = C(30, 30, 40), hat = CAP_OLD, face = "m", default = "bored" },
		{ id = "firstyear", skin = SKIN_LIGHT, shirt = C(250, 200, 60), pants = C(80, 80, 200), hat = CAP_RED, face = "m", default = "confused" },
		{ id = "signup", skin = SKIN_BROWN, shirt = C(200, 60, 60), pants = C(40, 40, 50), face = "m", default = "smile" },
		{ id = "rower1", skin = SKIN_TAN, shirt = C(30, 60, 130), pants = C(30, 30, 40), armColor = C(30, 60, 130), hair = PONYTAIL, hairColor = C(200, 160, 80), face = "f", default = "smile" },
		{ id = "rower2", skin = SKIN_BROWN, shirt = C(30, 60, 130), pants = C(30, 30, 40), face = "m", default = "determined" },
		{ id = "chess1", skin = SKIN_LIGHT, shirt = C(20, 20, 20), pants = C(240, 240, 240), face = "m", default = "suspicious" },
		{ id = "chess2", skin = SKIN_TAN, shirt = C(240, 240, 240), pants = C(20, 20, 20), face = "f", default = "suspicious" },
		{ id = "law1", skin = SKIN_LIGHT, shirt = C(110, 20, 35), pants = C(30, 30, 35), armColor = C(110, 20, 35), face = "m", default = "angry" },
		{ id = "law2", skin = SKIN_BROWN, shirt = C(110, 20, 35), pants = C(30, 30, 35), armColor = C(110, 20, 35), hair = HAIR_DOWN, hairColor = C(30, 20, 15), face = "f", default = "smug" },
		{ id = "eng1", skin = SKIN_TAN, shirt = C(255, 140, 20), pants = C(45, 50, 70), armColor = C(255, 140, 20), hat = CAP_RED, face = "m", default = "determined" },
		{ id = "eng2", skin = SKIN_LIGHT, shirt = C(255, 140, 20), pants = C(45, 50, 70), armColor = C(255, 140, 20), face = "m", default = "smile" },
		{ id = "guard", skin = SKIN_BROWN, shirt = C(25, 35, 70), pants = C(25, 35, 70), armColor = C(25, 35, 70), hat = CAP_OLD, face = "m", default = "bored" },
	}
	-- people of the place: club members behind tables and visitors
	local palette = { C(200, 70, 70), C(70, 130, 200), C(90, 170, 110), C(230, 180, 60), C(150, 100, 190), C(240, 240, 240), C(60, 60, 70), C(230, 130, 160) }
	local skins = { SKIN_TAN, SKIN_BROWN, SKIN_LIGHT, C(120, 80, 60) }
	local hairs = { HAIR_DOWN, PONYTAIL, nil, CAP_RED, BEANIE, nil }
	for i = 1, 22 do
		table.insert(specs, {
			id = "extra" .. i,
			skin = skins[(i % #skins) + 1],
			shirt = palette[(i % #palette) + 1],
			pants = palette[((i * 3) % #palette) + 1],
			hair = hairs[(i % #hairs) + 1],
			hairColor = (i % 2 == 0) and C(50, 30, 20) or C(180, 140, 70),
			face = (i % 2 == 0) and "f" or "m",
			default = ({ "neutral", "smile", "bored", "happy" })[(i % 4) + 1],
		})
	end
	for _, s in ipairs(specs) do
		local ok, err = pcall(ITT.buildCharacter, s)
		if not ok then warn("cast " .. s.id .. ": " .. tostring(err)) end
		local m = ITT.char(s.id)
		if m then
			m:SetAttribute("skin0", s.skin)
			m:SetAttribute("shirt0", s.shirt)
			m:SetAttribute("pants0", s.pants)
			m:SetAttribute("arm0", s.armColor or s.skin)
			ITT.park(m)
		end
	end
	-- final crowd: 60 secret Roblox fans in noob colours (simple clones, no animation)
	local crowd = ITT.folder("Crowd", workspace)
	crowd:ClearAllChildren()
	local base = ITT.char("extra1")
	for i = 1, 60 do
		local c = base:Clone()
		c.Name = "fan" .. i
		for _, p in ipairs(c:GetChildren()) do
			if p:IsA("Accessory") and (i % 3 ~= 0) then p:Destroy() end
		end
		c.Head.Color = NOOB_Y
		c["Left Arm"].Color = NOOB_Y
		c["Right Arm"].Color = NOOB_Y
		c.Torso.Color = NOOB_B
		c["Left Leg"].Color = NOOB_G
		c["Right Leg"].Color = NOOB_G
		c.Parent = crowd
		c:PivotTo(CFrame.new(0, -500, 0))
	end
	return "cast " .. #specs
end

-- simple models from parts --------------------------------------------------------------
local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function sign(parent, name, text, size, cf, bg, fg, font, faceFront)
	local p = part(parent, name, size, cf, bg, Enum.Material.Cardboard)
	local g = Instance.new("SurfaceGui")
	g.Face = faceFront or Enum.NormalId.Back
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 50
	g.LightInfluence = 0.3
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.94, 0.9)
	t.Position = UDim2.fromScale(0.03, 0.05)
	t.Text = text
	t.TextScaled = true
	t.TextWrapped = true
	t.Font = font or Enum.Font.FredokaOne
	t.TextColor3 = fg
	t.Parent = g
	return p
end
EP.sign = sign

local function props()
	local F = ITT.folder("FX", workspace)
	F:ClearAllChildren()
	local Q = workspace.Places.Quad
	local P = Q.Props

	-- clock tower by the lawn (south), the hero's spot in front of it
	local ct = ITT.placeKit("ClockTower", Q.Buildings, 0, 0, 82, 180, 0.7, "ClockTower")
	EP.clockFace = Vector3.new(0, 52, 70)

	-- the Roblox Club table: folding table + pizza-box sign facing -Z (towards the path)
	local rc = model(P, "RobloxClubTable")
	ITT.placeKit("Table", rc, 0, 0, 34, 90, 1.15)
	EP.tableTop = Vector3.new(0, 3.3, 34)
	local box = sign(rc, "PizzaSign", "ROBLOX CLUB\n(new!!)", Vector3.new(3.4, 2.5, 0.25),
		CFrame.new(2.3, 4.6, 33.0) * CFrame.Angles(math.rad(-12), math.pi, 0), C(196, 150, 96), C(180, 30, 30), Enum.Font.PermanentMarker)
	EP.pizza = box
	EP.pizzaCF = box.CFrame
	sign(rc, "LibSticker", "PROPERTY OF\nGENERAL LIBRARY", Vector3.new(2.4, 0.9, 0.1),
		CFrame.new(-1.6, 2.6, 32.6) * CFrame.Angles(0, math.pi, 0), C(255, 255, 255), C(30, 30, 30), Enum.Font.SourceSansBold)
	-- sign-up sheet on the table
	sign(rc, "Sheet", "SIGN UP\n1.\n2.\n3.", Vector3.new(1.8, 0.05, 2.4), CFrame.new(1.2, 3.33, 34) * CFrame.Angles(math.rad(-90), math.pi, 0),
		C(250, 250, 250), C(20, 20, 20), Enum.Font.SourceSans, Enum.NormalId.Top)

	-- notice from the Students' Association (stands by the table)
	local nb = model(P, "Notice")
	part(nb, "Post", Vector3.new(0.4, 6, 0.4), CFrame.new(7, 3, 33.6), C(90, 70, 50), Enum.Material.Wood)
	sign(nb, "Board", "STUDENTS' ASSOCIATION\nNEW CLUBS NEED\n10 MEMBERS\nBY FRIDAY 5PM", Vector3.new(5.5, 4, 0.2),
		CFrame.new(7, 6.5, 33.3) * CFrame.Angles(0, math.pi, 0), C(255, 255, 255), C(30, 40, 90), Enum.Font.GothamBold)

	-- lollies bowl on the baking table (row A, x=48)
	local bowl = model(P, "Lollies")
	part(bowl, "Bowl", Vector3.new(2.4, 0.8, 2.4), CFrame.new(48, 3.7, -12.5), C(240, 240, 255), Enum.Material.Glass, { Shape = Enum.PartType.Cylinder })
	bowl.Bowl.CFrame = CFrame.new(48, 3.7, -12.5) * CFrame.Angles(0, 0, math.rad(90))
	local cols = { C(255, 80, 80), C(80, 200, 255), C(255, 220, 60), C(120, 230, 120), C(240, 120, 220) }
	for i = 1, 14 do
		local a = i * 2.4
		part(bowl, "Lolly", Vector3.new(0.45, 0.45, 0.45), CFrame.new(48 + math.cos(a) * 0.7, 4.15 + (i % 3) * 0.12, -12.5 + math.sin(a) * 0.7),
			cols[(i % #cols) + 1], Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Ball })
	end

	-- oars (hand props)
	for i = 1, 2 do
		local o = model(F, "Oar" .. i)
		local shaft = part(o, "Shaft", Vector3.new(0.25, 0.25, 9), CFrame.new(0, 0, 0), C(230, 220, 200), Enum.Material.Wood)
		part(o, "Blade", Vector3.new(0.15, 1.3, 2.2), CFrame.new(0, 0, -5.2), C(30, 60, 130), Enum.Material.SmoothPlastic)
		o.PrimaryPart = shaft
	end

	-- rain cloud over the Law Society stall + reusable rain streaks
	local cloud = model(F, "LawCloud")
	for i, off in ipairs({ { 0, 0, 0, 4 }, { 2.6, 0.4, 0.5, 3.2 }, { -2.6, 0.2, -0.4, 3.4 }, { 1, 1.4, 0, 3 }, { -1.2, 1.2, 0.6, 2.8 } }) do
		local b = part(cloud, "Puff" .. i, Vector3.new(off[4], off[4], off[4]), CFrame.new(off[1], off[2], off[3]), C(110, 115, 130), Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Ball, CanCollide = false })
	end
	cloud.PrimaryPart = cloud.Puff1
	local rain = ITT.folder("Rain", F)
	for i = 1, 140 do
		part(rain, "Drop", Vector3.new(0.06, 1.1, 0.06), CFrame.new(0, -500, 0), C(190, 210, 255), Enum.Material.Neon, { CanCollide = false, CastShadow = false })
	end

	-- clipboard for the official
	local cb = model(F, "Clipboard")
	local board = part(cb, "Board", Vector3.new(1.2, 0.1, 1.6), CFrame.new(), C(160, 120, 70), Enum.Material.Wood)
	cb.PrimaryPart = board
	return "props"
end

-- Bedroom (film set, open side faces -Z), centred at (500, 0, 0)
local function bedroom()
	local places = ITT.folder("Places")
	local old = places:FindFirstChild("Bedroom")
	if old then old:Destroy() end
	local R = Instance.new("Folder")
	R.Name = "Bedroom"
	local X, Z = 500, 0
	local wall = C(186, 214, 236)
	part(R, "Floor", Vector3.new(30, 1, 24), CFrame.new(X, -0.5, Z), C(176, 128, 86), Enum.Material.WoodPlanks)
	part(R, "Apron", Vector3.new(60, 1, 40), CFrame.new(X, -0.6, Z - 20), C(150, 110, 75), Enum.Material.WoodPlanks)
	part(R, "Back", Vector3.new(30, 16, 1), CFrame.new(X, 8, Z + 12), wall, Enum.Material.Plaster)
	part(R, "Left", Vector3.new(1, 16, 24), CFrame.new(X - 15, 8, Z), wall, Enum.Material.Plaster)
	part(R, "Right", Vector3.new(1, 16, 24), CFrame.new(X + 15, 8, Z), wall, Enum.Material.Plaster)
	part(R, "Ceiling", Vector3.new(30, 1, 24), CFrame.new(X, 16.5, Z), C(240, 240, 240))
	-- window with morning light
	part(R, "Window", Vector3.new(7, 5, 0.2), CFrame.new(X - 6, 9, Z + 11.4), C(200, 235, 255), Enum.Material.Neon)
	part(R, "WindowFrame", Vector3.new(7.6, 0.4, 0.4), CFrame.new(X - 6, 9, Z + 11.3), C(255, 255, 255))
	-- bed
	part(R, "BedBase", Vector3.new(7, 1.6, 10), CFrame.new(X + 9, 0.8, Z + 6), C(120, 80, 50), Enum.Material.Wood)
	part(R, "Mattress", Vector3.new(6.6, 0.8, 9.6), CFrame.new(X + 9, 2, Z + 6), C(245, 245, 250), Enum.Material.Fabric)
	part(R, "Blanket", Vector3.new(6.8, 0.5, 6), CFrame.new(X + 9, 2.5, Z + 4), C(120, 80, 190), Enum.Material.Fabric)
	part(R, "Pillow", Vector3.new(4, 0.8, 2), CFrame.new(X + 9, 2.7, Z + 9.6), C(255, 255, 255), Enum.Material.Fabric)
	-- mirror on the left wall, wardrobe, door on the right
	part(R, "MirrorFrame", Vector3.new(0.4, 8, 4), CFrame.new(X - 14.4, 5, Z + 2), C(240, 220, 160), Enum.Material.Wood)
	part(R, "Mirror", Vector3.new(0.2, 7.2, 3.3), CFrame.new(X - 14.2, 5, Z + 2), C(200, 220, 230), Enum.Material.Glass, { Reflectance = 0.25 })
	part(R, "Wardrobe", Vector3.new(6, 10, 3), CFrame.new(X - 2, 5, Z + 10.3), C(230, 230, 225), Enum.Material.Wood)
	part(R, "DoorFrame", Vector3.new(0.6, 9, 5), CFrame.new(X + 14.6, 4.5, Z - 6), C(255, 255, 255))
	part(R, "Door", Vector3.new(0.3, 8.4, 4.2), CFrame.new(X + 14.5, 4.2, Z - 6), C(150, 100, 60), Enum.Material.Wood)
	part(R, "Rug", Vector3.new(10, 0.1, 7), CFrame.new(X - 3, 0.05, Z + 1), C(230, 140, 160), Enum.Material.Fabric)
	-- a poster
	EP.sign(R, "Poster", "OBBY\nKING", Vector3.new(3.5, 5, 0.1), CFrame.new(X + 4, 9, Z + 11.4) * CFrame.Angles(0, math.pi, 0), C(30, 30, 60), C(255, 220, 60), Enum.Font.FredokaOne)
	local lamp = part(R, "LampGlow", Vector3.new(1, 1, 1), CFrame.new(X - 8, 13, Z + 2), C(255, 230, 180), Enum.Material.Neon, { CanCollide = false })
	local pl = Instance.new("PointLight"); pl.Range = 30; pl.Brightness = 1.2; pl.Color = C(255, 225, 190); pl.Shadows = false; pl.Parent = lamp
	R.Parent = places
	return "bedroom"
end

-- Library (film set, open side faces -Z), centred at (-500, 0, 0)
local function library()
	local places = ITT.folder("Places")
	local old = places:FindFirstChild("Library")
	if old then old:Destroy() end
	local R = Instance.new("Folder")
	R.Name = "Library"
	local X, Z = -500, 0
	part(R, "Floor", Vector3.new(60, 1, 40), CFrame.new(X, -0.5, Z), C(120, 60, 55), Enum.Material.Carpet)
	part(R, "Back", Vector3.new(60, 18, 1), CFrame.new(X, 9, Z + 18), C(225, 210, 185), Enum.Material.Plaster)
	part(R, "Left", Vector3.new(1, 18, 40), CFrame.new(X - 30, 9, Z), C(225, 210, 185), Enum.Material.Plaster)
	part(R, "Right", Vector3.new(1, 18, 40), CFrame.new(X + 30, 9, Z), C(225, 210, 185), Enum.Material.Plaster)
	part(R, "Ceiling", Vector3.new(60, 1, 40), CFrame.new(X, 18.5, Z), C(245, 240, 230))
	local bookCols = { C(160, 40, 40), C(40, 80, 150), C(50, 120, 70), C(200, 160, 60), C(90, 60, 120), C(220, 220, 210) }
	for row = 0, 2 do
		for side = -1, 1, 2 do
			local sx, sz = X + side * 16, Z + 4 + row * 5
			part(R, "Shelf", Vector3.new(14, 9, 2), CFrame.new(sx, 4.5, sz), C(110, 75, 45), Enum.Material.Wood)
			for lvl = 0, 3 do
				for b = 0, 11 do
					local w = 0.8 + ((b * 7 + lvl * 3 + row) % 4) * 0.12
					part(R, "Book", Vector3.new(w * 0.9, 1.5, 0.6), CFrame.new(sx - 6.2 + b * 1.08, 1.4 + lvl * 2.1, sz - 1.05),
						bookCols[((b + lvl * 2 + row) % #bookCols) + 1], Enum.Material.SmoothPlastic)
				end
			end
		end
	end
	-- study desk with laptop and lamp (front centre)
	part(R, "Desk", Vector3.new(8, 0.4, 4), CFrame.new(X, 3.2, Z - 4), C(150, 105, 65), Enum.Material.Wood)
	part(R, "DeskLegL", Vector3.new(0.4, 3, 3.6), CFrame.new(X - 3.6, 1.5, Z - 4), C(110, 75, 45), Enum.Material.Wood)
	part(R, "DeskLegR", Vector3.new(0.4, 3, 3.6), CFrame.new(X + 3.6, 1.5, Z - 4), C(110, 75, 45), Enum.Material.Wood)
	part(R, "LaptopBase", Vector3.new(2.4, 0.12, 1.6), CFrame.new(X + 0.3, 3.46, Z - 4.4), C(60, 60, 66), Enum.Material.Metal)
	local scr = part(R, "LaptopScreen", Vector3.new(2.4, 1.6, 0.1), CFrame.new(X + 0.3, 4.2, Z - 5.2) * CFrame.Angles(math.rad(12), 0, 0), C(60, 60, 66), Enum.Material.Metal)
	part(R, "Chair", Vector3.new(3, 2.2, 3), CFrame.new(X + 0.3, 1.1, Z - 1.4), C(90, 60, 40), Enum.Material.Wood)
	local lamp = part(R, "DeskLamp", Vector3.new(0.8, 0.8, 0.8), CFrame.new(X - 3, 4.6, Z - 4.6), C(255, 220, 150), Enum.Material.Neon, { CanCollide = false })
	local pl = Instance.new("PointLight"); pl.Range = 18; pl.Brightness = 1.4; pl.Color = C(255, 210, 150); pl.Shadows = false; pl.Parent = lamp
	-- other students at the back tables
	part(R, "Table2", Vector3.new(10, 0.4, 4), CFrame.new(X - 14, 3.2, Z - 6), C(150, 105, 65), Enum.Material.Wood)
	part(R, "Table3", Vector3.new(10, 0.4, 4), CFrame.new(X + 14, 3.2, Z - 6), C(150, 105, 65), Enum.Material.Wood)
	EP.sign(R, "QuietSign", "QUIET PLEASE", Vector3.new(8, 1.6, 0.1), CFrame.new(X, 14, Z + 17.4) * CFrame.Angles(0, math.pi, 0), C(40, 60, 40), C(240, 240, 220), Enum.Font.GothamBold)
	R.Parent = places
	return "library"
end

function EP.build()
	local out = {}
	table.insert(out, cast())
	table.insert(out, props())
	table.insert(out, bedroom())
	table.insert(out, library())
	return table.concat(out, ", ")
end

return "ep01_set loaded"
