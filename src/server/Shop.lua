-- Serveur : boutique des tenues (skins) des Flics et des Bandits.
--   * habille chaque personnage à son apparition : la tenue choisie pour son camp (les bots en
--     portent une au hasard, ce qui montre la boutique en jeu) ;
--   * achats avec des billets : RemoteEvent Remotes.Shop, ("buy", id) ou ("equip", id) ; réponse
--     ("result", ok, cléLang, valeur) ;
--   * paquets de billets vendus contre des Robux (MarketplaceService.ProcessReceipt, réglé ici et
--     nulle part ailleurs) ;
--   * charge les accessoires 3D mis en ligne (Skins.ACCESSORIES[…].assetId) dans
--     ReplicatedStorage.SkinAssets ;
--   * prépare, pour les aperçus de la boutique, un mannequin à l'apparence de chaque joueur
--     (ReplicatedStorage.SkinPreviews.u<UserId>, et « Default » si son avatar ne charge pas).

local AssetService = game:GetService("AssetService")
local InsertService = game:GetService("InsertService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Skins = require(Shared.Skins)
local Profiles = require(script.Parent.Profiles)

local Shop = {}

local remote = Instance.new("RemoteEvent")
remote.Name = "Shop"
remote.Parent = ReplicatedStorage:WaitForChild("Remotes")

-- Accessoires 3D ------------------------------------------------------------------------------------
-- Un dossier SkinAssets déjà posé dans Studio est gardé (modèles importés à la main avec
-- l'importateur 3D, nommés comme dans Skins.ACCESSORIES : police_cap, kepi…).
local assets = ReplicatedStorage:FindFirstChild("SkinAssets")
if not assets then
	assets = Instance.new("Folder")
	assets.Name = "SkinAssets"
	assets.Parent = ReplicatedStorage
end
Shop.assets = assets

local function firstMesh(root: Instance): BasePart?
	if root:IsA("MeshPart") then
		return root
	end
	local mesh = root:FindFirstChildWhichIsA("MeshPart", true)
	if mesh then
		return mesh
	end
	if root:IsA("BasePart") then
		return root
	end
	return root:FindFirstChildWhichIsA("BasePart", true)
end

local function cleanTemplate(part: BasePart, name: string): BasePart
	for _, d in part:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("JointInstance") or d:IsA("WeldConstraint") then
			d:Destroy()
		end
	end
	part.Name = name
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	return part
end

-- Modèles posés à la main : on garde juste leur maillage.
for _, child in assets:GetChildren() do
	if not child:IsA("BasePart") then
		local mesh = firstMesh(child)
		if mesh then
			local name = child.Name
			local copy = mesh:Clone()
			child:Destroy()
			cleanTemplate(copy, name).Parent = assets
		end
	end
end

task.spawn(function()
	for name, def in Skins.ACCESSORIES do
		if assets:FindFirstChild(name) then
			continue
		end
		local part: BasePart? = nil
		if def.assetId ~= 0 then
			local ok, res = pcall(function()
				return InsertService:LoadAsset(def.assetId)
			end)
			if ok and res then
				local mesh = firstMesh(res)
				part = if mesh then mesh:Clone() else nil
				res:Destroy()
			else
				warn("[Cavale] Accessoire 3D « " .. name .. " » non chargé (assetId " .. def.assetId .. ") :", res)
			end
		elseif def.meshId and def.meshId ~= "" then
			local ok, res = pcall(function()
				return AssetService:CreateMeshPartAsync(def.meshId :: string)
			end)
			if ok and res then
				part = res
				if def.textureId and def.textureId ~= "" then
					res.TextureID = def.textureId
				end
			else
				warn("[Cavale] Maillage « " .. name .. " » non chargé :", res)
			end
		end
		if part then
			cleanTemplate(part, name).Parent = assets
		end
	end
end)

-- Aperçus de la boutique ------------------------------------------------------------------------------
local previews = Instance.new("Folder")
previews.Name = "SkinPreviews"
previews.Parent = ReplicatedStorage

local function storePreview(model: Model, name: string)
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy() -- (script Animate : inutile, et il tournerait chez le client)
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	model.Name = name
	model.Parent = previews
end

task.spawn(function()
	local desc = Instance.new("HumanoidDescription")
	local tone = Color3.fromRGB(234, 184, 146)
	desc.HeadColor, desc.TorsoColor = tone, tone
	desc.LeftArmColor, desc.RightArmColor = tone, tone
	desc.LeftLegColor, desc.RightLegColor = tone, tone
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if ok and model then
		storePreview(model, "Default")
	end
end)

local function makePreview(player: Player)
	local ok, model = pcall(function()
		local desc = Players:GetHumanoidDescriptionFromUserId(player.UserId)
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if ok and model and player.Parent then
		storePreview(model, "u" .. player.UserId)
	end
end
Players.PlayerAdded:Connect(function(player)
	task.spawn(makePreview, player)
end)
for _, player in Players:GetPlayers() do
	task.spawn(makePreview, player)
end

-- Habillage -----------------------------------------------------------------------------------------
local function teamOf(p: any): number
	return if p:GetAttribute("Team") == 1 then 1 else 0
end

-- Tenue d'un combattant dans son camp actuel.
function Shop.skinFor(p: any): string
	local team = teamOf(p)
	if typeof(p) == "Instance" and p:IsA("Player") then
		return Profiles.skinFor(p, team)
	end
	-- Bot : une tenue au hasard de son camp, gardée tant qu'il est là.
	local key = "Skin" .. team
	local id = p:GetAttribute(key)
	if not Skins.get(id) then
		local choices = {}
		for _, s in Skins.forTeam(team) do
			if not s.avatar then
				table.insert(choices, s.id)
			end
		end
		id = choices[math.random(1, #choices)]
		p:SetAttribute(key, id)
	end
	return id
end

-- Appelé à l'apparition (avant la préparation du rig).
function Shop.dress(p: any, character: Model)
	local ok, err = pcall(Skins.dress, character, Shop.skinFor(p), assets, true)
	if not ok then
		warn("[Cavale] Habillage impossible :", err)
	end
end

-- Achats ----------------------------------------------------------------------------------------------
local nextAllowed: { [Player]: number } = {}

remote.OnServerEvent:Connect(function(player, action, id)
	local now = os.clock()
	if (nextAllowed[player] or 0) > now then
		remote:FireClient(player, "result", false, "shop.err_busy")
		return
	end
	nextAllowed[player] = now + 0.4
	if type(id) ~= "string" or not Skins.get(id) then
		return
	end
	if action == "buy" then
		local ok, why = Profiles.buySkin(player, id)
		remote:FireClient(player, "result", ok, if ok then "shop.bought" else (why or "shop.err_nosave"), id)
	elseif action == "equip" then
		local ok = Profiles.equipSkin(player, id)
		remote:FireClient(player, "result", ok, if ok then "shop.equipped_msg" else "shop.err_nosave", id)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	nextAllowed[player] = nil
	local preview = previews:FindFirstChild("u" .. player.UserId)
	if preview then
		preview:Destroy()
	end
end)

-- Paquets de billets (Robux).
local packs: { [number]: { key: string, billets: number, productId: number } } = {}
for _, pack in Config.Shop.PACKS do
	if pack.productId ~= 0 then
		packs[pack.productId] = pack
	end
end

MarketplaceService.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local pack = packs[info.ProductId]
	if not player or not pack then
		-- Joueur parti (Roblox redemandera à son prochain passage) ou produit inconnu.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if Profiles.grantPurchase(player, info.PurchaseId, pack.billets) then
		remote:FireClient(player, "result", true, "shop.pack_thanks", pack.billets)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

return Shop
