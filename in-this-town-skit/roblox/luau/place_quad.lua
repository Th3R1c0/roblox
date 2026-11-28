-- Place 1: the Quad on Clubs Day. Rebuildable: everything goes under workspace.Places.Quad.
-- Layout facts (for TOOLS.md): lawn centred on the origin, main path runs along X at z = 0 (10 studs wide);
-- stall row A at z = -16 (stalls face +Z), row B at z = +16 (stalls face -Z); clock building backdrop to the north (-Z).
local ITT = _G.ITT

local function part(parent, name, size, cf, color, material, extra)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(extra or {}) do p[k] = v end
	p.Parent = parent
	return p
end
ITT.part = part

-- A banner: a thin board with text facing +Z of the given CFrame.
function ITT.banner(parent, name, text, cf, w, h, bg, fg)
	local b = part(parent, name, Vector3.new(w, h, 0.3), cf, bg, Enum.Material.SmoothPlastic)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back -- Back faces +Z of the part
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0
	g.Parent = b
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = fg or Color3.new(1, 1, 1)
	t.Parent = g
	return b
end

function ITT.buildQuad()
	local places = ITT.folder("Places")
	local old = places:FindFirstChild("Quad")
	if old then old:Destroy() end
	local Q = Instance.new("Folder")
	Q.Name = "Quad"
	local B = Instance.new("Folder"); B.Name = "Buildings"; B.Parent = Q
	local P = Instance.new("Folder"); P.Name = "Props"; P.Parent = Q

	-- hide the default baseplate/spawn decal
	local bp = workspace:FindFirstChild("Baseplate")
	if bp then bp.Transparency = 1; bp.CanCollide = false; for _, d in ipairs(bp:GetChildren()) do if d:IsA("Texture") or d:IsA("Decal") then d.Transparency = 1 end end end
	local sp = workspace:FindFirstChild("SpawnLocation")
	if sp then sp.Parent = game:GetService("ServerStorage") end

	-- ground: lawn + paths
	part(Q, "Lawn", Vector3.new(400, 1, 400), CFrame.new(0, -0.5, 0), Color3.fromRGB(96, 158, 72), Enum.Material.Grass)
	part(Q, "MainPath", Vector3.new(200, 1, 12), CFrame.new(0, -0.45, 0), Color3.fromRGB(196, 188, 172), Enum.Material.Pavement)
	part(Q, "CrossPath", Vector3.new(12, 1, 140), CFrame.new(0, -0.44, -40), Color3.fromRGB(196, 188, 172), Enum.Material.Pavement)

	-- backdrop: the old clock building to the north, brick block to the east
	ITT.placeKit("ClockBuilding", B, 0, 0, -120, 0, 0.75)
	ITT.placeKit("BrickBuilding", B, 175, 0, 20, -90, 0.6)

	-- stalls: tent + table + banner, two rows facing the path
	local clubs = {
		{ "ROWING", -48, -16, 0, Color3.fromRGB(30, 80, 160) },
		{ "CHESS", -24, -16, 0, Color3.fromRGB(30, 30, 30) },
		{ "LAW SOCIETY", 0, -16, 0, Color3.fromRGB(120, 20, 40) },
		{ "ENGINEERING", 24, -16, 0, Color3.fromRGB(240, 130, 20) },
		{ "BAKING", 48, -16, 0, Color3.fromRGB(230, 120, 170) },
		{ "DEBATING", -36, 16, 180, Color3.fromRGB(90, 40, 140) },
		{ "COMMERCE", -12, 16, 180, Color3.fromRGB(20, 120, 90) },
		{ "FILM", 12, 16, 180, Color3.fromRGB(200, 40, 40) },
		{ "CHOIR", 36, 16, 180, Color3.fromRGB(40, 140, 200) },
	}
	ITT.anchors = ITT.anchors or {}
	for _, c in ipairs(clubs) do
		local name, x, z, yaw, col = c[1], c[2], c[3], c[4], c[5]
		local stall = Instance.new("Model")
		stall.Name = "Stall_" .. name
		stall.Parent = P
		ITT.placeKit("Tent", stall, x, 0, z, yaw, 0.62)
		local facing = (yaw == 0) and 1 or -1 -- +Z for row A, -Z for row B
		ITT.placeKit("Table", stall, x, 0, z + facing * 3.5, yaw + 90, 1.15)
		local cf = CFrame.new(x, 8.6, z + facing * 7.6) * CFrame.Angles(0, (yaw == 0) and 0 or math.pi, 0)
		ITT.banner(stall, "Banner", name, cf, 11, 2.2, col, Color3.new(1, 1, 1))
		-- anchors: in front of the table (visitor side) and behind it (club member side)
		ITT.anchors["stall_" .. name .. "_front"] = Vector3.new(x, 0, z + facing * 7.5)
		ITT.anchors["stall_" .. name .. "_back"] = Vector3.new(x, 0, z + facing * 0.5)
	end

	-- trees and benches along the edges of the lawn
	for i, xz in ipairs({ { -88, -45 }, { 88, -45 }, { -88, 48 }, { 88, 48 }, { -115, 0 }, { 115, 0 } }) do
		ITT.placeKit("Oak", P, xz[1], 0, xz[2], i * 40, 0.45)
	end
	for _, b in ipairs({ { -60, 8, 0 }, { 60, 8, 0 }, { -60, -8, 180 }, { 60, -8, 180 } }) do
		ITT.placeKit("Bench", P, b[1], 0, b[2], b[3] + 90, 1)
	end

	Q.Parent = places
	return "quad built"
end

-- Light preset: sunny day, no depth of field or blur anywhere (skill rule).
function ITT.lightDay()
	local L = game.Lighting
	L.ClockTime = 14
	L.Brightness = 3.2
	L.Ambient = Color3.fromRGB(110, 110, 120)
	L.OutdoorAmbient = Color3.fromRGB(140, 140, 150)
	L.ShadowSoftness = 0.3
	L.GlobalShadows = true
	pcall(function() L.Technology = Enum.Technology.Future end)
	local OURS = { ITT_CC = true, ITT_Bloom = true }
	for _, root in ipairs({ L, workspace.CurrentCamera }) do
		for _, e in ipairs(root:GetDescendants()) do
			if e:IsA("PostEffect") and (not OURS[e.Name] or e:IsA("DepthOfFieldEffect") or e:IsA("BlurEffect")) then e.Enabled = false end
		end
	end
	local atm = L:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", L)
	atm.Density = 0.25
	atm.Haze = 1.2
	atm.Color = Color3.fromRGB(200, 215, 230)
	local cc = L:FindFirstChild("ITT_CC") or Instance.new("ColorCorrectionEffect", L)
	cc.Name = "ITT_CC"
	cc.Saturation = 0.15
	cc.Contrast = 0.05
	cc.Enabled = true
	return "day light"
end

return "place_quad loaded"
