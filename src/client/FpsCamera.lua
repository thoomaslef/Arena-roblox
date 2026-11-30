-- Caméra à la première personne : yaw/pitch maison, souris bloquée au centre,
-- champ de vision HORIZONTAL constant (95° comme dans Godot) quel que soit l'écran.

local UserInputService = game:GetService("UserInputService")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Prefs = require(script.Parent.Prefs)

local C = Config.Camera
local MAX_PITCH = math.rad(C.MAX_PITCH_DEG)

local FpsCamera = {
	yaw = 0,
	pitch = 0,
	zoom = 1, -- multiplicateur du champ de vision (Rail : 0,45)
	zoomTarget = 1,
	shake = 0, -- intensité du tremblement, 0..1 (explosions proches, tir)
	cursorFree = false, -- menu ouvert : souris libre et visible
	punch = 0, -- à-coup de zoom (élimination), retombe tout seul
}

function FpsCamera.setYaw(yaw: number)
	FpsCamera.yaw = yaw
	FpsCamera.pitch = 0
end

function FpsCamera.applyLook(dx: number, dy: number)
	-- Au zoom, la sensibilité baisse avec le champ de vision.
	local k = FpsCamera.zoom
	FpsCamera.yaw -= dx * k
	FpsCamera.pitch = math.clamp(FpsCamera.pitch - dy * k, -MAX_PITCH, MAX_PITCH)
end

-- Tremblement (comme Godot : add_shake) : s'ajoute, plafonné à 1.
function FpsCamera.addShake(amount: number)
	FpsCamera.shake = math.min(1, FpsCamera.shake + amount)
end

function FpsCamera.rotation(): CFrame
	return CFrame.Angles(0, FpsCamera.yaw, 0) * CFrame.Angles(FpsCamera.pitch, 0, 0)
end

function FpsCamera.update(dt: number, eye: Vector3)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	cam.CameraType = Enum.CameraType.Scriptable
	if FpsCamera.cursorFree then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	else
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
	end

	-- Zoom en douceur (plateforme Rail).
	FpsCamera.zoom += (FpsCamera.zoomTarget - FpsCamera.zoom) * math.min(1, dt * 14)

	-- FOV horizontal → vertical (Roblox règle le champ vertical).
	local vp = cam.ViewportSize
	local aspect = if vp.Y > 0 then vp.X / vp.Y else 16 / 9
	FpsCamera.punch = math.max(0, FpsCamera.punch - dt * 4)
	local h = math.rad(Prefs.fov) * FpsCamera.zoom * (1 - 0.08 * FpsCamera.punch)
	cam.FieldOfView = math.clamp(math.deg(2 * math.atan(math.tan(h / 2) / aspect)), 1, 120)

	-- Tremblement : petites rotations au hasard (comme Godot ; la visée, elle, ne bouge pas).
	local jx, jy, jz = 0, 0, 0
	if FpsCamera.shake > 0.001 then
		local a = FpsCamera.shake * FpsCamera.shake * 0.045
		jx = (math.random() * 2 - 1) * a
		jy = (math.random() * 2 - 1) * a
		jz = (math.random() * 2 - 1) * a * 0.5
		FpsCamera.shake = math.max(0, FpsCamera.shake - dt * 2.2)
	end
	cam.CFrame = CFrame.new(eye)
		* CFrame.Angles(0, FpsCamera.yaw + jy, 0)
		* CFrame.Angles(FpsCamera.pitch + jx, 0, 0)
		* CFrame.Angles(0, 0, jz)
end

return FpsCamera
