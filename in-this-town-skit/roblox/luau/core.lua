-- In This Town toolkit: core helpers, loaded into Studio's _G.ITT by tools/load_luau.py.
-- Everything a frame needs is a pure function of time t (no state carried between frames).
_G.ITT = _G.ITT or {}
local ITT = _G.ITT
ITT.faces = ITT.faces or {}
ITT.cast = ITT.cast or {}
ITT.tracks = ITT.tracks or {}

local Players = game:GetService("Players")

-- Roblox's own R6 animations (from the skill's animation reference)
ITT.ANIM = {
	walk = 180426354, idle = 180435571, idle2 = 180435792, wave = 128777973, point = 128853357,
	laugh = 129423131, cheer = 129423030, dance = 182435998, jump = 125750702, sit = 178130996,
}

-- R6 rest C0 values (fixed table; never read the rest pose back from a posed model)
ITT.REST = {
	["Right Shoulder"] = CFrame.new(1, 0.5, 0) * CFrame.Angles(0, math.rad(90), 0),
	["Left Shoulder"] = CFrame.new(-1, 0.5, 0) * CFrame.Angles(0, math.rad(-90), 0),
	["Right Hip"] = CFrame.new(1, -1, 0) * CFrame.Angles(0, math.rad(90), 0),
	["Left Hip"] = CFrame.new(-1, -1, 0) * CFrame.Angles(0, math.rad(-90), 0),
	["Neck"] = CFrame.new(0, 1, 0) * CFrame.Angles(math.rad(-90), 0, math.rad(180)),
	["RootJoint"] = CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-90), 0, math.rad(180)),
}

function ITT.folder(name, parent)
	parent = parent or workspace
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f
end

-- Build an R6 character from a spec:
-- { id, skin = Color3, shirt = Color3, pants = Color3, shirtId, pantsId, hats = {"id,id"}, hair = "id", face = "m"|"f", default = "neutral" }
function ITT.buildCharacter(spec)
	local castFolder = ITT.folder("Cast")
	local old = castFolder:FindFirstChild(spec.id)
	if old then old:Destroy() end
	local d = Instance.new("HumanoidDescription")
	local skin = spec.skin or Color3.fromRGB(245, 205, 48)
	d.HeadColor, d.LeftArmColor, d.RightArmColor = skin, spec.armColor or skin, spec.armColor or skin
	d.TorsoColor = spec.shirt or Color3.fromRGB(31, 123, 214)
	d.LeftLegColor = spec.pants or Color3.fromRGB(74, 168, 61)
	d.RightLegColor = d.LeftLegColor
	if spec.shirtId then d.Shirt = spec.shirtId end
	if spec.pantsId then d.Pants = spec.pantsId end
	if spec.hair then d.HairAccessory = spec.hair end
	if spec.hat then d.HatAccessory = spec.hat end
	if spec.faceAcc then d.FaceAccessory = spec.faceAcc end
	if spec.neck then d.NeckAccessory = spec.neck end
	if spec.back then d.BackAccessory = spec.back end
	local m = Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R6)
	m.Name = spec.id
	for _, x in ipairs(m:GetDescendants()) do
		if x:IsA("LuaSourceContainer") then x:Destroy() end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = (p.Name == "HumanoidRootPart")
			p.CanCollide = false
		end
	end
	-- dye accessories if asked: { [accessoryName] = Color3 } or a single colour for all hair
	if spec.hairColor then
		for _, acc in ipairs(m:GetChildren()) do
			if acc:IsA("Accessory") then
				local h = acc:FindFirstChild("Handle")
				if h then
					local mesh = h:FindFirstChildOfClass("SpecialMesh")
					if mesh then mesh.TextureId = "" end
					if h:IsA("MeshPart") then h.TextureID = "" end
					h.Color = spec.hairColor
				end
			end
		end
	end
	-- sharp face: SurfaceGui on an invisible card 0.62 studs in front of the head, classic Weld
	local head = m.Head
	for _, x in ipairs(head:GetChildren()) do
		if x:IsA("Decal") then x.Transparency = 1 end
	end
	local card = Instance.new("Part")
	card.Name = "FaceCard"
	card.Size = Vector3.new(1.25, 1.25, 0.05)
	card.Transparency = 1
	card.CanCollide = false
	card.Massless = true
	local w = Instance.new("Weld")
	w.Part0 = head
	w.Part1 = card
	w.C0 = CFrame.new(0, 0, -0.62)
	w.Parent = card
	card.Parent = head
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 400
	g.LightInfluence = 0.35
	g.Parent = card
	local im = Instance.new("ImageLabel")
	im.Name = "FaceImage"
	im.BackgroundTransparency = 1
	im.Size = UDim2.fromScale(1, 1)
	im.Parent = g
	m:SetAttribute("faceVariant", spec.face or "m")
	m:SetAttribute("defaultFace", spec.default or "neutral")
	m.Parent = castFolder
	-- reset joints to rest so a rebuilt character starts clean
	for _, mo in ipairs(m:GetDescendants()) do
		if mo:IsA("Motor6D") and ITT.REST[mo.Name] then mo.C0 = ITT.REST[mo.Name] end
	end
	ITT.tracks[spec.id] = nil
	ITT.setFace(m, spec.default or "neutral")
	return m
end

function ITT.char(id)
	return workspace.Cast:FindFirstChild(id)
end

function ITT.setFace(m, expr)
	local variant = m:GetAttribute("faceVariant") or "m"
	local img = ITT.faces[variant .. "_" .. expr] or ITT.faces["m_" .. expr]
	local label = m.Head.FaceCard.SurfaceGui.FaceImage
	if img then
		label.ImageContent = Content.fromObject(img)
	end
	m:SetAttribute("face", expr)
end

-- Animation stepping: play the named animation at a given time position (seconds), weight 1, everything else stopped.
local function tracksFor(m)
	local t = ITT.tracks[m.Name]
	if t then return t end
	t = {}
	local animator = m:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator")
	for name, id in pairs(ITT.ANIM) do
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. id
		t[name] = animator:LoadAnimation(a)
	end
	ITT.tracks[m.Name] = t
	return t
end

function ITT.animate(m, name, timePos)
	local t = tracksFor(m)
	for n, tr in pairs(t) do
		if n ~= name and tr.IsPlaying then tr:Stop(0) end
	end
	if name then
		local tr = t[name]
		if not tr.IsPlaying then tr:Play(0) end
		tr:AdjustSpeed(0)
		local len = tr.Length > 0 and tr.Length or 1
		tr.TimePosition = timePos % len
	end
	local animator = m:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator")
	animator:StepAnimations(0)
end

-- Code poses on Motor6D.C0 (rest * offset). offsets = { ["Right Shoulder"] = CFrame, ... }; missing joints go back to rest.
function ITT.pose(m, offsets)
	offsets = offsets or {}
	for _, mo in ipairs(m.Torso:GetChildren()) do
		if mo:IsA("Motor6D") and ITT.REST[mo.Name] then
			local off = offsets[mo.Name]
			mo.C0 = off and (ITT.REST[mo.Name] * off) or ITT.REST[mo.Name]
		end
	end
	local rj = m.HumanoidRootPart:FindFirstChild("RootJoint")
	if rj then
		local off = offsets["RootJoint"]
		rj.C0 = off and (ITT.REST.RootJoint * off) or ITT.REST.RootJoint
	end
end

-- Place a character by its feet: position on the ground (raycast) facing yaw (radians, 0 = facing -Z).
function ITT.place(m, x, z, yaw, lift)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { workspace:FindFirstChild("Cast"), workspace:FindFirstChild("FX") }
	local hit = workspace:Raycast(Vector3.new(x, 8, z), Vector3.new(0, -60, 0), params)
	local y = hit and hit.Position.Y or 0
	local target = CFrame.new(x, y + 3 + (lift or 0), z) * CFrame.Angles(0, yaw or 0, 0)
	local hrp = m.HumanoidRootPart
	m:PivotTo(target * hrp.CFrame:ToObjectSpace(m:GetPivot()))
	return y
end

function ITT.park(m)
	m:PivotTo(CFrame.new(0, -500, 0))
end

-- Camera from position + look target; returns the "cx,cy,cz,lx,ly,lz" string the render loop expects.
function ITT.camera(pos, look, fov)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = fov or 70
	cam.CFrame = CFrame.lookAt(pos, look)
	return string.format("%.3f,%.3f,%.3f,%.3f,%.3f,%.3f", pos.X, pos.Y, pos.Z, look.X, look.Y, look.Z)
end

-- Blend two camera stations by angles (never by vectors), u in 0..1.
function ITT.blendCam(p1, l1, p2, l2, u)
	local function angles(d) return math.atan2(-d.X, -d.Z), math.asin(math.clamp(d.Y / d.Magnitude, -1, 1)) end
	local y1, q1 = angles(l1 - p1)
	local y2, q2 = angles(l2 - p2)
	local dy = ((y2 - y1 + math.pi) % (2 * math.pi)) - math.pi
	local yaw, pitch = y1 + dy * u, q1 + (q2 - q1) * u
	local pos = p1:Lerp(p2, u)
	local dir = Vector3.new(-math.sin(yaw) * math.cos(pitch), math.sin(pitch), -math.cos(yaw) * math.cos(pitch))
	return pos, pos + dir * 10
end

function ITT.ease(u)
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

function ITT.restoreCamera()
	workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed
	settings().Rendering.EditQualityLevel = Enum.QualityLevel.Automatic
end

return "core loaded"
