-- Portrait capture camera: the Studio viewport is landscape and screen_capture is capped at 1080 px tall, so the camera is
-- rolled 90 degrees and the image is turned upright in Python. fov = vertical field of view of the final 9:16 frame.
local ITT = _G.ITT
local V3 = ITT.v3
function V3.cam(pos, look, fov, roll)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local vp = cam.ViewportSize
	local f = math.rad(fov or 60)
	-- final vertical FOV = viewport horizontal FOV; Roblox's FieldOfView is the viewport's vertical FOV
	cam.FieldOfView = math.deg(2 * math.atan(math.tan(f / 2) * vp.Y / vp.X))
	cam.CFrame = CFrame.lookAt(pos, look) * CFrame.Angles(0, 0, math.rad(90) + (roll or 0))
	return "ok"
end
return "v3_cam loaded"
