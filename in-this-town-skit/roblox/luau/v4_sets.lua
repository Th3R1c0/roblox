-- Episode 1 v4 sets: a forest camp at night (a 99-Nights-style lookalike, no game assets), a garden (Grow-a-Garden-style
-- lookalike), and a game-night screen in the library. Everything goes under workspace.V3.V4Sets. Needs v3_world.lua.
local ITT = _G.ITT
local V3 = ITT.v3
local C = Color3.fromRGB
local V = Vector3.new
local CF = CFrame.new
local M = Enum.Material
local part = ITT.part
local rng = Random.new(4040)

local function wedge(parent, name, size, cf, color, mat)
	local w = Instance.new("WedgePart")
	w.Name = name; w.Anchored = true; w.Size = size; w.CFrame = cf; w.Color = color; w.Material = mat or M.Fabric
	w.Parent = parent
	return w
end

function V3.buildV4Sets()
	local old = workspace.V3:FindFirstChild("V4Sets")
	if old then old:Destroy() end
	local S = Instance.new("Folder"); S.Name = "V4Sets"; S.Parent = workspace.V3
	-- forest camp -------------------------------------------------------------------------
	local F = Instance.new("Model"); F.Name = "ForestCamp"; F.Parent = S
	local O = V(1600, 0, 0)
	part(F, "ForestFloor", V(260, 0.6, 260), CF(O + V(0, 0.3, 0)), C(52, 82, 40), M.LeafyGrass)
	part(F, "Clearing", V(40, 0.62, 40), CF(O + V(0, 0.31, 0)), C(92, 74, 50), M.Ground)
	for i = 1, 70 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(26, 120)
		local m = ITT.placeKit("Oak", F, O.X + math.cos(a) * r, 0.6, O.Z + math.sin(a) * r, rng:NextInteger(0, 359), rng:NextNumber(0.45, 0.7))
		m:SetAttribute("sway", rng:NextNumber(0, 6.28))
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then p.Color = p.Color:Lerp(C(20, 45, 25), 0.35) end
		end
	end
	-- campfire: crossed logs, stones, flame parts (animated by the frame function), warm light
	local fire = Instance.new("Model"); fire.Name = "Campfire"; fire.Parent = F
	for k = 0, 3 do
		part(fire, "Log", V(5, 0.8, 0.8), CF(O + V(0, 0.9, 0)) * CFrame.Angles(0, k * math.pi / 4, math.rad(12)), C(90, 60, 35), M.Wood, { Shape = Enum.PartType.Cylinder })
	end
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		part(fire, "Stone", V(1.2, 0.9, 1.2), CF(O + V(math.cos(a) * 3, 0.9, math.sin(a) * 3)), C(110, 110, 105), M.Slate, { Shape = Enum.PartType.Ball })
	end
	for k = 1, 5 do
		local fl = part(fire, "Flame" .. k, V(1.4, 3, 1.4), CF(O + V(0, 2.5, 0)), (k % 2 == 0) and C(255, 150, 30) or C(255, 210, 60), M.Neon, { CanCollide = false, CastShadow = false })
		fl.Shape = Enum.PartType.Ball
	end
	local glow = part(fire, "Glow", V(1, 1, 1), CF(O + V(0, 4, 0)), C(255, 160, 60), M.Neon, { Transparency = 1, CanCollide = false })
	local pl = Instance.new("PointLight"); pl.Name = "FireLight"; pl.Color = C(255, 150, 60); pl.Range = 45; pl.Brightness = 4; pl.Shadows = true; pl.Parent = glow
	-- A-frame tents and log seats
	local tentCols = { C(220, 110, 30), C(40, 110, 70), C(40, 80, 160) }
	for k = 1, 3 do
		local a = math.rad(200 + k * 50)
		local cf = CF(O + V(math.cos(a) * 15, 0, math.sin(a) * 15)) * CFrame.Angles(0, -a + math.pi / 2, 0)
		wedge(F, "TentL", V(6, 5, 3), cf * CF(0, 3, -1.5) * CFrame.Angles(0, math.pi, 0), tentCols[k])
		wedge(F, "TentR", V(6, 5, 3), cf * CF(0, 3, 1.5), tentCols[k])
		part(F, "TentDoor", V(0.2, 3.5, 2.2), cf * CF(-3, 1.9, 0), C(30, 30, 30), M.Fabric)
	end
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2 + 0.4
		part(F, "Seat", V(6, 1.2, 1.2), CF(O + V(math.cos(a) * 7.5, 1.0, math.sin(a) * 7.5)) * CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(0, 0, 0),
			C(100, 70, 40), M.Wood, { Shape = Enum.PartType.Cylinder })
	end
	-- fireflies / embers are particles in the frame function
	V3.anchors.camp = O
	-- garden -----------------------------------------------------------------------------
	local G = Instance.new("Model"); G.Name = "Garden"; G.Parent = S
	local P = V(-1600, 0, 0)
	part(G, "Lawn", V(200, 0.6, 200), CF(P + V(0, 0.3, 0)), C(110, 175, 70), M.Grass)
	local plants = Instance.new("Folder"); plants.Name = "Plants"; plants.Parent = G
	for row = 0, 3 do
		for col = 0, 2 do
			local c = P + V(-18 + col * 18, 0, -18 + row * 12)
			part(G, "Plot", V(14, 1.0, 8), CF(c + V(0, 0.6, 0)), C(95, 62, 40), M.Ground)
			part(G, "Edge", V(14.6, 1.2, 0.6), CF(c + V(0, 0.7, -4.2)), C(150, 110, 70), M.WoodPlanks)
			part(G, "Edge", V(14.6, 1.2, 0.6), CF(c + V(0, 0.7, 4.2)), C(150, 110, 70), M.WoodPlanks)
			for k = 0, 3 do
				local kind = (row + col + k) % 4
				local base = c + V(-5 + k * 3.3, 1.1, 0)
				local pm = Instance.new("Model"); pm.Name = "Plant"; pm.Parent = plants
				if kind == 0 then -- carrot: leafy top + orange cone
					part(pm, "Leaves", V(1.4, 1.6, 1.4), CF(base + V(0, 0.9, 0)), C(60, 170, 60), M.Grass, { Shape = Enum.PartType.Ball })
					part(pm, "Root", V(0.9, 0.9, 0.9), CF(base + V(0, 0.2, 0)), C(240, 130, 30), M.SmoothPlastic, { Shape = Enum.PartType.Ball })
				elseif kind == 1 then -- sunflower
					part(pm, "Stem", V(0.3, 4, 0.3), CF(base + V(0, 2, 0)), C(60, 150, 50), M.Grass)
					part(pm, "Petals", V(0.3, 2.4, 2.4), CF(base + V(0, 4.2, 0)) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, 0), C(255, 210, 0), M.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
					part(pm, "Centre", V(0.35, 1.1, 1.1), CF(base + V(0, 4.2, -0.05)) * CFrame.Angles(0, 0, math.rad(90)), C(110, 60, 20), M.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
				elseif kind == 2 then -- berry bush
					part(pm, "Bush", V(2.2, 1.8, 2.2), CF(base + V(0, 0.9, 0)), C(50, 140, 60), M.Grass, { Shape = Enum.PartType.Ball })
					for b = 1, 4 do part(pm, "Berry", V(0.45, 0.45, 0.45), CF(base + V(math.cos(b) * 0.9, 1.2 + (b % 2) * 0.4, math.sin(b) * 0.9)), C(220, 30, 60), M.SmoothPlastic, { Shape = Enum.PartType.Ball }) end
				else -- pumpkin
					part(pm, "Pumpkin", V(1.8, 1.4, 1.8), CF(base + V(0, 0.7, 0)), C(240, 140, 30), M.SmoothPlastic, { Shape = Enum.PartType.Ball })
					part(pm, "Stalk", V(0.25, 0.5, 0.25), CF(base + V(0, 1.5, 0)), C(80, 120, 40), M.Wood)
				end
				pm:SetAttribute("base", base)
				pm:SetAttribute("delay", (row * 3 + col) * 0.05 + k * 0.03)
			end
		end
	end
	-- white picket fence, a shed, a watering can
	for k = -10, 10 do
		part(G, "Picket", V(0.4, 3, 0.8), CF(P + V(k * 2.4, 1.5, -26)), C(245, 245, 240), M.WoodPlanks)
	end
	part(G, "Rail", V(50, 0.4, 0.3), CF(P + V(0, 2.2, -26)), C(245, 245, 240), M.WoodPlanks)
	part(G, "Shed", V(10, 8, 8), CF(P + V(30, 4, -14)), C(160, 60, 50), M.WoodPlanks)
	wedge(G, "ShedRoofA", V(10.6, 3, 4.3), CF(P + V(30, 9.5, -16.1)) * CFrame.Angles(0, math.pi, 0), C(70, 70, 75), M.CorrodedMetal)
	wedge(G, "ShedRoofB", V(10.6, 3, 4.3), CF(P + V(30, 9.5, -11.9)), C(70, 70, 75), M.CorrodedMetal)
	V3.anchors.garden = P
	-- game-night screen in the library lobby -------------------------------------------
	local L = Instance.new("Model"); L.Name = "GameNight"; L.Parent = S
	local LO = V(0, 0, 900)
	local scr = part(L, "Screen", V(44, 24, 0.6), CF(LO + V(0, 15, -57.5)), C(10, 10, 16), M.SmoothPlastic)
	local g = Instance.new("SurfaceGui"); g.Name = "Show"; g.Face = Enum.NormalId.Back; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30; g.LightInfluence = 0; g.Brightness = 2.2; g.Parent = scr
	local bg = Instance.new("Frame"); bg.Size = UDim2.fromScale(1, 1); bg.BorderSizePixel = 0; bg.BackgroundColor3 = C(255, 255, 255); bg.Parent = g
	local grad = Instance.new("UIGradient"); grad.Color = ColorSequence.new(C(40, 20, 120), C(0, 140, 200)); grad.Rotation = 35; grad.Parent = bg
	local title = Instance.new("TextLabel"); title.Name = "Title"; title.BackgroundTransparency = 1; title.Size = UDim2.fromScale(0.9, 0.42)
	title.Position = UDim2.fromScale(0.05, 0.1); title.Text = "GAME NIGHT"; title.TextScaled = true; title.TextColor3 = C(255, 230, 0)
	title.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold); title.Parent = bg
	local sub = title:Clone(); sub.Name = "Sub"; sub.Size = UDim2.fromScale(0.9, 0.24); sub.Position = UDim2.fromScale(0.05, 0.6); sub.Text = "UoA ROBLOX CLUB"; sub.TextColor3 = C(255, 255, 255); sub.Parent = bg
	part(L, "Frame", V(45.5, 25.5, 0.4), CF(LO + V(0, 15, -57.8)), C(20, 20, 24), M.Metal)
	V3.anchors.screen = LO + V(0, 15, -57.5)
	return "v4 sets built: " .. #S:GetDescendants()
end

return "v4_sets loaded"
