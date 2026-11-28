-- Load Creator Store models safely: strip everything executable or noisy, anchor parts, keep them in ServerStorage.Kits.
local ITT = _G.ITT
local SS = game:GetService("ServerStorage")

local STRIP = { "LuaSourceContainer", "ClickDetector", "ProximityPrompt", "Sound", "RemoteEvent", "RemoteFunction",
	"BindableEvent", "BindableFunction", "Tool", "ParticleEmitter", "Fire", "Smoke", "Sparkles", "Explosion" }

function ITT.loadKit(id, name)
	local kits = ITT.folder("Kits", SS)
	local have = kits:FindFirstChild(name)
	if have then return have, 0 end
	local objs = game:GetObjects("rbxassetid://" .. tostring(id))
	local model = Instance.new("Model")
	model.Name = name
	local removed = 0
	for _, o in ipairs(objs) do
		for _, d in ipairs(o:GetDescendants()) do
			for _, cls in ipairs(STRIP) do
				if d:IsA(cls) then
					d:Destroy()
					removed += 1
					break
				end
			end
		end
		o.Parent = model
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = true
		end
	end
	-- per-kit fixes
	if name == "ClockBuilding" then
		local court = model:FindFirstChild("court", true)
		if court then court:Destroy() end
	end
	model:SetAttribute("assetId", id)
	model.Parent = kits
	return model, removed
end

-- Clone a kit into the scene: bottom-centre at (x, groundY, z), yaw in degrees, optional uniform scale.
function ITT.placeKit(name, parent, x, y, z, yawDeg, scale, rename)
	local src = SS.Kits:FindFirstChild(name)
	local m = src:Clone()
	if rename then m.Name = rename end
	if scale and scale ~= 1 then m:ScaleTo(scale) end
	local cf, size = m:GetBoundingBox()
	-- move so the bounding box bottom-centre lands on (x, y, z)
	local bottom = cf.Position - Vector3.new(0, size.Y / 2, 0)
	m:PivotTo(CFrame.new(Vector3.new(x, y, z) - (bottom - m:GetPivot().Position)) * CFrame.Angles(0, math.rad(yawDeg or 0), 0))
	-- re-centre after the turn
	local cf2, size2 = m:GetBoundingBox()
	local bottom2 = cf2.Position - Vector3.new(0, size2.Y / 2, 0)
	m:PivotTo(m:GetPivot() + (Vector3.new(x, y, z) - bottom2))
	m.Parent = parent
	return m
end

return "kits loaded"
