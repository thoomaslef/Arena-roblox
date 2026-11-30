-- Caméra à la mort, comme dans Godot (arena.gd : _death_t, puis view_fighter) :
--   * pendant 2 s, la caméra reste là où on est tombé et se tourne vers celui qui nous a
--     éliminé ;
--   * ensuite, en 1v1, on regarde la fin de la manche par les yeux de l'adversaire, jusqu'à
--     notre réapparition (en 3v3, c'est la vue spectateur qui prend le relais).
-- Le serveur l'annonce avec l'événement « death » de Remotes.Match (dernières valeurs :
-- UserId de la victime, personnage du tueur, personnage à suivre ensuite).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local FpsCamera = require(script.Parent.FpsCamera)
local CharacterAnimator = require(script.Parent.CharacterAnimator)

local S = Config.STUDS_PER_METER
local EYE = Config.Body.EYE_HEIGHT
local DEATH_TIME = 2.0

local player = Players.LocalPlayer
local matchRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Match") :: RemoteEvent

local DeathCam = {}

type State = {
	t: number,
	pos: Vector3, -- studs : où la caméra se pose
	look: Model?, -- le tueur
	follow: Model?, -- l'adversaire à suivre ensuite (1v1)
	hidden: Model?, -- personnage dont on cache le corps chez nous (on est dans sa tête)
	yaw: number,
	pitch: number,
}
local state: State? = nil

-- Tête (studs) d'un personnage encore en jeu.
local function headOf(model: Model?): Vector3?
	if not model or not model.Parent then
		return nil
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local off = model:GetAttribute("FeetOffset")
	if not root or type(off) ~= "number" then
		return nil
	end
	return root.Position + Vector3.new(0, 1.2 * S - off, 0)
end

local function setHidden(model: Model?, hidden: boolean)
	if not model then
		return
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			local visual: any = d
			visual.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
	CharacterAnimator.setViewHidden(model, hidden)
end

function DeathCam.stop()
	local st = state
	if st then
		setHidden(st.hidden, false)
		state = nil
	end
end

function DeathCam.isActive(): boolean
	return state ~= nil
end

local function lerpAngle(a: number, b: number, k: number): number
	local d = (b - a + math.pi) % (2 * math.pi) - math.pi
	return a + d * k
end

-- feet : position (m) où on est tombé.
local function start(feet: Vector3, look: Model?, follow: Model?)
	DeathCam.stop()
	state = {
		t = DEATH_TIME,
		pos = (feet + Vector3.new(0, 1.5, 0)) * S,
		look = look,
		follow = follow,
		hidden = nil,
		yaw = FpsCamera.yaw,
		pitch = FpsCamera.pitch,
	}
	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.new((feet + Vector3.new(0, EYE, 0)) * S) * cam.CFrame.Rotation
	end
end

-- À chaque image, quand on n'a pas de personnage. Renvoie true si elle tient la caméra.
function DeathCam.update(dt: number): boolean
	local st = state
	local cam = Workspace.CurrentCamera
	if not st or not cam then
		return false
	end
	st.t -= dt
	if st.t > 0 then
		-- Sur place, tourné vers le tueur.
		local cf = cam.CFrame
		local p = cf.Position:Lerp(st.pos, math.min(1, dt * 3))
		local rot = cf.Rotation
		local target = headOf(st.look)
		if target and (target - p).Magnitude > 0.5 * S then
			rot = rot:Lerp(CFrame.lookAt(p, target).Rotation, math.min(1, dt * 5))
		end
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.new(p) * rot
		return true
	end
	-- Ensuite (1v1) : par les yeux de l'adversaire.
	local follow = st.follow
	local root = if follow and follow.Parent then follow:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	local off = follow and follow:GetAttribute("FeetOffset")
	if not follow or not root or type(off) ~= "number" then
		setHidden(st.hidden, false)
		st.hidden = nil
		-- Personne à suivre : la caméra reste où elle est (3v3 : la vue spectateur prend le relais).
		return st.follow ~= nil
	end
	if st.hidden ~= follow then
		setHidden(st.hidden, false)
		setHidden(follow, true)
		st.hidden = follow
		local _, camYaw = cam.CFrame:ToOrientation()
		st.yaw = camYaw
	end
	local _, yaw = root.CFrame:ToOrientation()
	local pitch = follow:GetAttribute("AimPitch")
	local k = math.min(1, dt * 14)
	st.yaw = lerpAngle(st.yaw, yaw, k)
	st.pitch += ((if type(pitch) == "number" then pitch else 0) - st.pitch) * k
	FpsCamera.yaw, FpsCamera.pitch = st.yaw, st.pitch
	FpsCamera.zoomTarget = 1
	FpsCamera.update(dt, root.Position + Vector3.new(0, EYE * S - off, 0))
	return true
end

matchRemote.OnClientEvent:Connect(function(kind, ...)
	if kind ~= "death" then
		return
	end
	local args = table.pack(...)
	local feet, victimId, look, follow = args[1], args[8], args[9], args[10]
	if victimId ~= player.UserId or typeof(feet) ~= "Vector3" then
		return
	end
	start(
		feet,
		if typeof(look) == "Instance" and look:IsA("Model") then look else nil,
		if typeof(follow) == "Instance" and follow:IsA("Model") then follow else nil
	)
end)

return DeathCam
