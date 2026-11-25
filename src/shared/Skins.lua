-- Skins de la boutique : les tenues des Flics et des Bandits.
--
-- Une tenue, c'est :
--   * les couleurs des vêtements : le corps de l'avatar est recoloré, ses habits et ses
--     accessoires sont retirés (on garde sa tête et son visage) ;
--   * des détails en pièces simples (insigne, ceinture, rayures, cravate, gilet…) ;
--   * des accessoires 3D faits avec Meshy AI (fichiers assets/skins/*.glb).
-- Chacun choisit une tenue par camp. « Mon avatar » garde l'avatar Roblox tel quel.
-- Toutes les tenues ont des brassards à la couleur du camp, pour reconnaître son équipe.
--
-- Accessoires 3D : il faut les mettre en ligne sur Roblox (README, partie « Skins ») et coller
-- l'ID du modèle dans `assetId`. Tant que assetId = 0, le jeu dessine une version simplifiée
-- avec des pièces de base (liste `simple`).
--
-- Utilisé par le serveur (habillage à l'apparition) et par le client (aperçus de la boutique).

local Config = require(script.Parent.Config)

local Skins = {}

local FOLDER = "CavaleSkin" -- dossier des pièces ajoutées, dans le personnage

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local V = Vector3.new

local GOLD = rgb(235, 185, 45)
local SILVER = rgb(205, 208, 215)
local WHITE = rgb(238, 238, 238)
local BLACK = rgb(18, 18, 21)

-- Accessoires 3D -------------------------------------------------------------------------------
-- box    : taille du modèle (boîte du .glb), pour garder ses proportions ;
-- part   : pièce du corps qui le porte ; width : sa largeur, en largeurs de cette pièce ;
-- anchor : point du modèle (-1..1 dans sa boîte) posé sur `at` (point de la pièce, en tailles de
--          la pièce : 0,5 = la surface ; -Z = l'avant) ; rot : rotation en degrés (X, Y, Z) ;
-- assetId : modèle Roblox du .glb (0 = pas encore en ligne : version `simple`).
-- simple : pièces de la version simplifiée, dans la boîte du modèle : c = centre (-1..1),
--          f = taille (fraction de la boîte), shape = "block" | "cyl" (vertical) | "ball".
export type Piece = { shape: string, c: Vector3, f: Vector3, color: Color3, metal: boolean?, tilt: number? }
export type Accessory = {
	box: Vector3,
	part: string,
	width: number,
	anchor: Vector3,
	at: Vector3,
	rot: Vector3,
	assetId: number,
	meshId: string?,
	textureId: string?,
	simple: { Piece },
}

Skins.ACCESSORIES = {
	police_cap = {
		box = V(1.879, 1.255, 1.902),
		part = "Head",
		width = 1.32,
		anchor = V(0, -0.5, 0.05),
		at = V(0, 0.22, 0),
		rot = V(5, 0, 0),
		assetId = 0,
		simple = {
			{ shape = "cyl", c = V(0, 0.5, 0.05), f = V(1, 0.45, 1), color = rgb(36, 70, 140) },
			{ shape = "cyl", c = V(0, -0.15, 0.1), f = V(0.78, 0.5, 0.78), color = rgb(25, 35, 60) },
			{ shape = "block", c = V(0, -0.62, -0.62), f = V(0.62, 0.06, 0.36), color = BLACK, tilt = -15 },
			{ shape = "block", c = V(0, 0.15, -0.88), f = V(0.16, 0.22, 0.04), color = GOLD, metal = true },
		},
	},
	kepi = {
		box = V(1.658, 1.693, 1.899),
		part = "Head",
		width = 0.98,
		anchor = V(0, -0.66, 0.127),
		at = V(0, 0.27, 0),
		rot = V(0, 0, 0),
		assetId = 0,
		simple = {
			{ shape = "cyl", c = V(0, 0.2, 0.13), f = V(0.95, 0.75, 0.95), color = rgb(25, 35, 90) },
			{ shape = "cyl", c = V(0, -0.3, 0.13), f = V(0.97, 0.12, 0.97), color = SILVER, metal = true },
			{ shape = "block", c = V(0, -0.78, -0.62), f = V(0.6, 0.06, 0.3), color = BLACK, tilt = -20 },
		},
	},
	sheriff_hat = {
		box = V(1.901, 0.951, 1.859),
		part = "Head",
		width = 1.62,
		anchor = V(0, -0.55, 0),
		at = V(0, 0.24, 0),
		rot = V(0, 0, 0),
		assetId = 0,
		simple = {
			{ shape = "cyl", c = V(0, -0.6, 0), f = V(1, 0.12, 1), color = rgb(90, 50, 30) },
			{ shape = "cyl", c = V(0, 0.15, 0), f = V(0.58, 0.75, 0.58), color = rgb(90, 50, 30) },
			{ shape = "cyl", c = V(0, -0.3, 0), f = V(0.6, 0.15, 0.6), color = rgb(40, 60, 90) },
			{ shape = "block", c = V(0, -0.05, -0.6), f = V(0.14, 0.2, 0.04), color = GOLD, metal = true },
		},
	},
	swat_helmet = {
		box = V(1.594, 1.715, 1.901),
		part = "Head",
		width = 1.24,
		anchor = V(0, 0, 0),
		at = V(0, 0.1, 0.04),
		rot = V(0, 0, 0),
		assetId = 0,
		simple = {
			{ shape = "ball", c = V(0, 0.18, 0.05), f = V(1, 0.82, 0.95), color = rgb(30, 32, 36) },
			{ shape = "block", c = V(0, 0.05, -0.8), f = V(0.85, 0.22, 0.12), color = rgb(40, 90, 200) },
			{ shape = "block", c = V(0, -0.55, -0.78), f = V(0.45, 0.3, 0.2), color = rgb(45, 48, 54) },
		},
	},
	beanie = {
		box = V(1.874, 1.678, 1.891),
		part = "Head",
		width = 1.14,
		anchor = V(0, -1, 0),
		at = V(0, 0.1, 0),
		rot = V(0, 0, 0),
		assetId = 0,
		simple = {
			{ shape = "ball", c = V(0, 0.22, 0), f = V(0.97, 0.75, 0.97), color = rgb(30, 30, 36) },
			{ shape = "cyl", c = V(0, -0.62, 0), f = V(1, 0.36, 1), color = rgb(45, 45, 52) },
		},
	},
	fedora = {
		box = V(1.902, 0.839, 1.903),
		part = "Head",
		width = 1.55,
		anchor = V(0, -0.5, 0),
		at = V(0, 0.3, 0),
		rot = V(0, 0, 0),
		assetId = 0,
		simple = {
			{ shape = "cyl", c = V(0, -0.75, 0), f = V(1, 0.06, 1), color = rgb(50, 52, 58) },
			{ shape = "cyl", c = V(0, 0.05, 0), f = V(0.6, 0.8, 0.6), color = rgb(50, 52, 58) },
			{ shape = "cyl", c = V(0, -0.45, 0), f = V(0.62, 0.2, 0.62), color = BLACK },
		},
	},
	top_hat = {
		box = V(1.845, 1.585, 1.903),
		part = "Head",
		width = 1.25,
		anchor = V(0, -0.92, 0),
		at = V(0, 0.28, 0),
		rot = V(0, 0, 0),
		assetId = 0,
		simple = {
			{ shape = "cyl", c = V(0, -0.9, 0), f = V(1, 0.07, 1), color = BLACK },
			{ shape = "cyl", c = V(0, 0.12, 0), f = V(0.7, 0.88, 0.7), color = BLACK },
			{ shape = "cyl", c = V(0, -0.5, 0), f = V(0.72, 0.2, 0.72), color = rgb(190, 30, 40) },
		},
	},
	eye_mask = {
		box = V(1.901, 0.757, 1.355),
		part = "Head",
		width = 1.06,
		anchor = V(0, 0, -1),
		at = V(0, 0.08, -0.53),
		rot = V(0, 0, 0),
		assetId = 0,
		simple = {
			{ shape = "block", c = V(0, 0, -0.85), f = V(1, 0.85, 0.2), color = BLACK },
			{ shape = "block", c = V(-0.45, 0.05, -0.97), f = V(0.22, 0.4, 0.04), color = WHITE },
			{ shape = "block", c = V(0.45, 0.05, -0.97), f = V(0.22, 0.4, 0.04), color = WHITE },
			{ shape = "block", c = V(-0.98, 0, 0), f = V(0.03, 0.35, 1), color = BLACK },
			{ shape = "block", c = V(0.98, 0, 0), f = V(0.03, 0.35, 1), color = BLACK },
		},
	},
	-- Sac de billets dans le dos (retourné : le « $ » regarde vers l'arrière).
	money_bag = {
		box = V(1.278, 1.899, 1.33),
		part = "UpperTorso",
		width = 0.62,
		anchor = V(0, 0, 1),
		at = V(0, -0.02, 0.5),
		rot = V(8, 180, 0),
		assetId = 0,
		simple = {
			{ shape = "ball", c = V(0, -0.2, 0), f = V(1, 0.75, 1), color = rgb(196, 160, 110) },
			{ shape = "cyl", c = V(0, 0.55, 0), f = V(0.35, 0.3, 0.35), color = rgb(196, 160, 110) },
			{ shape = "cyl", c = V(0, 0.4, 0), f = V(0.4, 0.06, 0.4), color = rgb(200, 100, 40) },
			{ shape = "block", c = V(0, -0.2, -0.98), f = V(0.3, 0.4, 0.04), color = rgb(40, 170, 90) },
		},
	},
} :: { [string]: Accessory }

-- Détails : pièces simples posées sur le corps. c = centre, s = taille, en tailles de la pièce
-- du corps (0,5 = la surface ; -Z = l'avant). shape "cyl" : cylindre vertical.
export type Detail = { part: string, c: Vector3, s: Vector3, color: Color3, metal: boolean?, shape: string?, label: string? }

local function ring(part: string, y: number, h: number, color: Color3): Detail
	return { part = part, c = V(0, y, 0), s = V(1.06, h, 1.08), color = color }
end

local function armbands(team: number): { Detail }
	local c = Config.Teams[team].color
	return { ring("LeftUpperArm", 0.28, 0.14, c), ring("RightUpperArm", 0.28, 0.14, c) }
end

local function belt(color: Color3, buckle: Color3): { Detail }
	return {
		{ part = "LowerTorso", c = V(0, 0.15, 0), s = V(1.04, 0.55, 1.1), color = color },
		{ part = "LowerTorso", c = V(0, 0.15, -0.55), s = V(0.14, 0.42, 0.06), color = buckle, metal = true },
	}
end

local function badge(color: Color3, big: boolean?): { Detail }
	local k = if big then 1.4 else 1
	return { { part = "UpperTorso", c = V(-0.24, 0.2, -0.52), s = V(0.12 * k, 0.14 * k, 0.05), color = color, metal = true } }
end

local function stripes(color: Color3): { Detail }
	local list = {}
	for _, y in { 0.3, 0.06, -0.18, -0.4 } do
		table.insert(list, ring("UpperTorso", y, 0.1, color))
	end
	for _, side in { "Left", "Right" } do
		table.insert(list, ring(side .. "UpperArm", -0.05, 0.12, color))
		table.insert(list, ring(side .. "UpperArm", -0.35, 0.12, color))
		table.insert(list, ring(side .. "LowerArm", 0.2, 0.12, color))
		table.insert(list, ring(side .. "LowerArm", -0.15, 0.12, color))
	end
	return list
end

local function suit(collar: Color3, tie: Color3, bowtie: boolean?): { Detail }
	local list: { Detail } = { { part = "UpperTorso", c = V(0, 0.44, -0.505), s = V(0.36, 0.12, 0.03), color = collar } }
	if bowtie then
		table.insert(list, { part = "UpperTorso", c = V(0, 0.4, -0.525), s = V(0.3, 0.1, 0.05), color = tie })
	else
		table.insert(list, { part = "UpperTorso", c = V(0, 0.02, -0.52), s = V(0.11, 0.72, 0.04), color = tie })
		table.insert(list, { part = "UpperTorso", c = V(0, 0.38, -0.525), s = V(0.15, 0.1, 0.05), color = tie })
	end
	return list
end

local function vest(color: Color3, label: string): { Detail }
	return { { part = "UpperTorso", c = V(0, -0.02, 0), s = V(1.06, 0.88, 1.16), color = color, label = label } }
end

local function bandana(color: Color3): { Detail }
	return { { part = "Head", c = V(0, -0.24, 0), s = V(1.06, 0.42, 1.06), color = color, shape = "cyl" } }
end

local function concat(...): { Detail }
	local out = {}
	for _, list in { ... } do
		for _, d in list do
			table.insert(out, d)
		end
	end
	return out
end

-- Tenues -------------------------------------------------------------------------------------------
-- Couleurs : shirt (torse, bras), pants (bassin, jambes), hands (sinon la couleur de la peau),
-- feet (sinon celle du pantalon) ; shortSleeves : avant-bras nus.
-- price : en billets (0 = gratuit) ; avatar = true : garde l'avatar Roblox.
export type Skin = {
	id: string,
	team: number,
	price: number,
	avatar: boolean?,
	shirt: Color3?,
	pants: Color3?,
	hands: Color3?,
	feet: Color3?,
	shortSleeves: boolean?,
	details: { Detail },
	accessories: { string },
}

Skins.LIST = {
	-- Flics
	{ id = "flic_avatar", team = 0, price = 0, avatar = true, details = armbands(0), accessories = {} },
	{
		id = "flic_patrouille",
		team = 0,
		price = 0,
		shirt = rgb(40, 62, 120),
		pants = rgb(28, 36, 66),
		feet = rgb(22, 22, 24),
		shortSleeves = true,
		details = concat(armbands(0), badge(GOLD), belt(BLACK, SILVER)),
		accessories = { "police_cap" },
	},
	{
		id = "flic_gendarme",
		team = 0,
		price = 750,
		shirt = rgb(30, 42, 78),
		pants = rgb(22, 28, 52),
		hands = WHITE,
		feet = rgb(18, 18, 20),
		details = concat(armbands(0), badge(SILVER), belt(WHITE, GOLD)),
		accessories = { "kepi" },
	},
	{
		id = "flic_sherif",
		team = 0,
		price = 1500,
		shirt = rgb(179, 150, 98),
		pants = rgb(78, 58, 40),
		feet = rgb(52, 34, 20),
		details = concat(armbands(0), badge(GOLD, true), belt(rgb(58, 38, 22), GOLD)),
		accessories = { "sheriff_hat" },
	},
	{
		id = "flic_swat",
		team = 0,
		price = 2500,
		shirt = rgb(32, 34, 40),
		pants = rgb(26, 28, 32),
		hands = rgb(18, 18, 20),
		feet = rgb(14, 14, 16),
		details = concat(armbands(0), vest(rgb(46, 50, 58), "SWAT"), belt(BLACK, rgb(60, 60, 66))),
		accessories = { "swat_helmet" },
	},
	-- Bandits
	{ id = "bandit_avatar", team = 1, price = 0, avatar = true, details = armbands(1), accessories = {} },
	{
		id = "bandit_cambrioleur",
		team = 1,
		price = 0,
		shirt = rgb(26, 26, 30),
		pants = rgb(35, 35, 42),
		feet = rgb(17, 17, 17),
		details = concat(stripes(WHITE), armbands(1)),
		accessories = { "beanie", "eye_mask" },
	},
	{
		id = "bandit_mafieux",
		team = 1,
		price = 750,
		shirt = rgb(58, 62, 71),
		pants = rgb(52, 55, 63),
		feet = rgb(17, 17, 17),
		details = concat(armbands(1), suit(WHITE, rgb(142, 27, 27))),
		accessories = { "fedora" },
	},
	{
		id = "bandit_gentleman",
		team = 1,
		price = 1500,
		shirt = rgb(20, 20, 24),
		pants = rgb(20, 20, 24),
		hands = WHITE,
		feet = rgb(11, 11, 11),
		details = concat(armbands(1), suit(WHITE, rgb(179, 32, 42), true)),
		accessories = { "top_hat", "eye_mask" },
	},
	{
		id = "bandit_braqueur",
		team = 1,
		price = 2500,
		shirt = rgb(47, 74, 53),
		pants = rgb(42, 42, 48),
		hands = rgb(21, 21, 21),
		feet = rgb(18, 18, 18),
		details = concat(armbands(1), bandana(rgb(150, 30, 35))),
		accessories = { "beanie", "money_bag" },
	},
} :: { Skin }

Skins.byId = {} :: { [string]: Skin }
for _, s in Skins.LIST do
	Skins.byId[s.id] = s
end

-- Tenue portée par défaut (gratuite) : uniforme du camp.
Skins.DEFAULT = { [0] = "flic_patrouille", [1] = "bandit_cambrioleur" }
-- Clé de sauvegarde du choix de chaque camp.
Skins.TEAM_KEY = { [0] = "flic", [1] = "bandit" }

function Skins.get(id: any): Skin?
	return if type(id) == "string" then Skins.byId[id] else nil
end

function Skins.forTeam(team: number): { Skin }
	local out = {}
	for _, s in Skins.LIST do
		if s.team == team then
			table.insert(out, s)
		end
	end
	return out
end

-- Habillage --------------------------------------------------------------------------------------
local PAINT = {
	UpperTorso = "shirt",
	LeftUpperArm = "shirt",
	RightUpperArm = "shirt",
	LeftLowerArm = "sleeve",
	RightLowerArm = "sleeve",
	LeftHand = "hands",
	RightHand = "hands",
	LowerTorso = "pants",
	LeftUpperLeg = "pants",
	RightUpperLeg = "pants",
	LeftLowerLeg = "pants",
	RightLowerLeg = "pants",
	LeftFoot = "feet",
	RightFoot = "feet",
	-- R6
	Torso = "shirt",
	["Left Arm"] = "shirt",
	["Right Arm"] = "shirt",
	["Left Leg"] = "pants",
	["Right Leg"] = "pants",
}
Skins.BODY_PARTS = PAINT

local STRIP = { Accessory = true, Shirt = true, Pants = true, ShirtGraphic = true, BodyColors = true, CharacterMesh = true }

-- Couleur de chaque zone pour une tenue (skinTone : couleur de la tête de l'avatar).
function Skins.colorOf(skin: Skin, zone: string, skinTone: Color3): Color3?
	if skin.avatar then
		return nil
	end
	if zone == "shirt" then
		return skin.shirt
	elseif zone == "sleeve" then
		return if skin.shortSleeves then skinTone else skin.shirt
	elseif zone == "hands" then
		return skin.hands or skinTone
	elseif zone == "pants" then
		return skin.pants
	elseif zone == "feet" then
		return skin.feet or skin.pants
	end
	return nil
end

-- Taille visible d'une pièce (la tête R6 est une pièce 2×1×1 avec un maillage réduit).
local function visualSize(part: BasePart): Vector3
	local mesh = part:FindFirstChildOfClass("SpecialMesh")
	if mesh and part.Name == "Head" then
		local k = part.Size.Y * mesh.Scale.Y
		return V(k, k, k)
	end
	return part.Size
end

local function bodyPart(character: Model, name: string): BasePart?
	local p = character:FindFirstChild(name)
	if not p and name == "UpperTorso" then
		p = character:FindFirstChild("Torso") -- R6
	end
	return if p and p:IsA("BasePart") then p else nil
end

local function setupPart(p: BasePart)
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false -- pas une cible : même zone de touche pour tous
	p.CanTouch = false
	p.Massless = true
end

-- Soude `item` à `body` (C0 = cf, dans le repère de body) et le place tout de suite (les aperçus
-- de la boutique n'ont pas de physique pour le faire).
local function attach(item: BasePart, body: BasePart, cf: CFrame, parent: Instance)
	setupPart(item)
	item.CFrame = body.CFrame * cf
	-- Les pièces déjà soudées à item (version simplifiée) suivent.
	for _, d in item:GetDescendants() do
		if d:IsA("Weld") and d.Part0 == item and d.Part1 then
			d.Part1.CFrame = item.CFrame * d.C0 * d.C1:Inverse()
		end
	end
	local w = Instance.new("Weld")
	w.Part0 = body
	w.Part1 = item
	w.C0 = cf
	w.Parent = item
	item.Parent = parent
end

local function newPart(shape: string, size: Vector3, color: Color3, metal: boolean?): (BasePart, CFrame)
	local p = Instance.new("Part")
	p.Name = "SkinPiece"
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = if metal then Enum.Material.Metal else Enum.Material.SmoothPlastic
	p.Color = color
	p.CastShadow = false
	local turn = CFrame.identity
	if shape == "cyl" then
		-- L'axe d'un cylindre Roblox est X : on le met debout. Section ronde.
		local d = math.min(size.X, size.Z)
		p.Shape = Enum.PartType.Cylinder
		p.Size = V(size.Y, d, d)
		turn = CFrame.Angles(0, 0, math.pi / 2)
	elseif shape == "ball" then
		p.Size = size
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	else
		p.Size = size
	end
	return p, turn
end

-- Version simplifiée d'un accessoire (pièces de base), de la taille `size`.
local function buildSimple(def: Accessory, size: Vector3): BasePart
	local root = Instance.new("Part")
	root.Name = "SkinAccessory"
	root.Size = size
	root.Transparency = 1
	for _, piece in def.simple do
		local p, turn = newPart(piece.shape, piece.f * size, piece.color, piece.metal)
		local cf = CFrame.new(piece.c * size / 2) * CFrame.Angles(math.rad(piece.tilt or 0), 0, 0) * turn
		attach(p, root, cf, root)
	end
	return root
end

-- Pose l'accessoire `name` (modèle de `assets` s'il y est, sinon version simplifiée).
local function addAccessory(character: Model, holder: Instance, name: string, assets: Instance?)
	local def = Skins.ACCESSORIES[name]
	local body = def and bodyPart(character, def.part)
	if not def or not body then
		return
	end
	local psize = visualSize(body)
	local size = def.box * (def.width * psize.X / def.box.X)
	local rot = CFrame.fromEulerAnglesYXZ(math.rad(def.rot.X), math.rad(def.rot.Y), math.rad(def.rot.Z))
	local cf = CFrame.new(def.at * psize) * rot * CFrame.new(-(def.anchor * size / 2))
	local template = assets and assets:FindFirstChild(name)
	local item: BasePart
	if template and template:IsA("BasePart") then
		item = template:Clone()
		item.Size = size
		for _, d in item:GetDescendants() do
			if d:IsA("BasePart") then
				setupPart(d)
			end
		end
	else
		item = buildSimple(def, size)
	end
	item.Name = name
	attach(item, body, cf, holder)
end

local function addDetail(character: Model, holder: Instance, d: Detail)
	local body = bodyPart(character, d.part)
	if not body or (d.part == "UpperTorso" and body.Name == "Torso") then
		return -- (R6 : pas de détails, juste les couleurs et les accessoires)
	end
	local psize = visualSize(body)
	local p, turn = newPart(d.shape or "block", d.s * psize, d.color, d.metal)
	if d.label then
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 50
		gui.LightInfluence = 1
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 0.45)
		t.Position = UDim2.fromScale(0, 0.12)
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.TextColor3 = WHITE
		t.Text = d.label
		t.Parent = gui
		gui.Parent = p
	end
	attach(p, body, CFrame.new(d.c * psize) * turn, holder)
end

-- Retire ce qui vient de l'avatar : habits, accessoires (cheveux compris), textures du corps.
local function strip(character: Model)
	for _, child in character:GetChildren() do
		if STRIP[child.ClassName] then
			child:Destroy()
		elseif child:IsA("BasePart") and PAINT[child.Name] then
			for _, d in child:GetChildren() do
				if d:IsA("SurfaceAppearance") then
					d:Destroy()
				end
			end
			if child:IsA("MeshPart") then
				pcall(function()
					child.TextureID = ""
				end)
			end
		end
	end
end

local function paint(character: Model, skin: Skin, tone: Color3)
	for _, child in character:GetChildren() do
		local zone = PAINT[child.Name]
		if zone and child:IsA("BasePart") then
			local c = Skins.colorOf(skin, zone, tone)
			if c then
				child.Color = c
			end
		end
	end
end

local function skinToneOf(character: Model): Color3
	local head = character:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head.Color else rgb(234, 184, 146)
end

-- Habille un personnage (joueur, bot, ou aperçu de la boutique) avec la tenue `skinId`.
-- assets : dossier des modèles 3D (ReplicatedStorage.SkinAssets) ; watch : retire aussi les
-- habits que Roblox ajouterait plus tard (apparence chargée en retard).
function Skins.dress(character: Model, skinId: string?, assets: Instance?, watch: boolean?)
	local old = character:FindFirstChild(FOLDER)
	if old then
		old:Destroy()
	end
	local skin = Skins.get(skinId)
	if not skin then
		return
	end
	local holder = Instance.new("Folder")
	holder.Name = FOLDER
	holder.Parent = character
	if not skin.avatar then
		local tone = skinToneOf(character)
		strip(character)
		paint(character, skin, tone)
		if watch then
			character.ChildAdded:Connect(function(child)
				if STRIP[child.ClassName] and character:GetAttribute("Skin") == skin.id then
					task.defer(function()
						child:Destroy()
						paint(character, skin, tone) -- des BodyColors arrivées en retard ont recoloré le corps
					end)
				end
			end)
		end
	end
	for _, d in skin.details do
		addDetail(character, holder, d)
	end
	for _, name in skin.accessories do
		addAccessory(character, holder, name, assets)
	end
	character:SetAttribute("Skin", skin.id)
end

return Skins
