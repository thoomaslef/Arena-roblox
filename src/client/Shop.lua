-- Boutique (bouton BOUTIQUE de l'écran d'accueil), en trois onglets :
--   FLICS / BANDITS : les tenues du camp, chacune avec un aperçu 3D qui tourne, portée par TON
--                     avatar ; porter une tenue gratuite ou achetée, ou l'acheter avec des billets
--                     (deux clics : ACHETER puis CONFIRMER) ;
--   BILLETS         : paquets de billets vendus contre des Robux, et comment en gagner en jouant.
-- La tenue choisie se porte dès la prochaine apparition. Tout est vérifié par le serveur
-- (server/Shop.lua) ; ici on ne fait qu'afficher et demander.

local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Lang = require(Shared:WaitForChild("Lang"))
local Skins = require(Shared:WaitForChild("Skins"))
local UiScale = require(script.Parent.UiScale)
local Sfx = require(script.Parent.Sfx)

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Shop") :: RemoteEvent

local Shop = {}

local ACCENT = Color3.fromRGB(255, 200, 80)
local MONEY = Color3.fromRGB(120, 220, 120)
local BG = Color3.fromRGB(18, 20, 28)
local CELL = Color3.fromRGB(40, 44, 58)
local MUTED = Color3.fromRGB(170, 176, 192)
local CARD_W, CARD_H, VIEW_H = 164, 352, 250

local gui = Instance.new("ScreenGui")
gui.Name = "CavaleShop"
gui.AutoLocalize = false -- nos textes sont déjà traduits (Lang)
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 25
UiScale.attach(gui)

local function make(className: string, props): any
	local o = Instance.new(className)
	for k, v in props do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	o.Parent = props.Parent
	return o
end

local function corner(o: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r), Parent = o })
end

local function text(parent: Instance, props): TextLabel
	props.BackgroundTransparency = 1
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.Parent = parent
	return make("TextLabel", props)
end

local function button(parent: Instance, props): TextButton
	props.Font = props.Font or Enum.Font.GothamBlack
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.BackgroundColor3 = props.BackgroundColor3 or CELL
	props.AutoButtonColor = true
	props.Parent = parent
	local b = make("TextButton", props)
	corner(b, 8)
	return b
end

local panel = make("Frame", {
	Name = "Panel",
	BackgroundColor3 = BG,
	BackgroundTransparency = 0.03,
	Size = UDim2.fromOffset(920, 530),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Visible = false,
	Parent = gui,
})
corner(panel, 12)
make("UIStroke", { Color = ACCENT, Thickness = 2, Transparency = 0.4, Parent = panel })
make("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20), PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), Parent = panel })

Lang.bind(text(panel, { Font = Enum.Font.GothamBlack, TextSize = 28, TextColor3 = ACCENT, Size = UDim2.new(0.4, 0, 0, 36) }), "shop.title")
local balanceLabel = text(panel, { Font = Enum.Font.GothamBlack, TextSize = 24, TextColor3 = MONEY, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -52, 0, 0), Size = UDim2.fromOffset(300, 36), TextXAlignment = Enum.TextXAlignment.Right })
local closeButton = button(panel, { Text = "✕", TextSize = 20, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(40, 36) })

-- Onglets.
local TABS = { "team0", "team1", "billets" }
local tabButtons: { [string]: TextButton } = {}
local pages: { [string]: Frame } = {}
local currentTab = "team0"
for i, id in TABS do
	tabButtons[id] = button(panel, { TextSize = 16, Font = Enum.Font.GothamBold, Position = UDim2.new((i - 1) * 0.22, 0, 0, 46), Size = UDim2.new(0.21, 0, 0, 34) })
	pages[id] = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 92), Size = UDim2.new(1, 0, 0, CARD_H + 4), Visible = false, Parent = panel })
end

local status = text(panel, { Font = Enum.Font.GothamBold, TextSize = 15, TextWrapped = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 34), TextColor3 = MUTED })

-- Données (publiées par le serveur en attributs) -----------------------------------------------------
local function billets(): number
	return player:GetAttribute("Billets") or 0
end

local function skinsData(): { owned: { [string]: boolean }, flic: string, bandit: string }
	local out = { owned = {}, flic = Skins.DEFAULT[0], bandit = Skins.DEFAULT[1] }
	local raw = player:GetAttribute("SkinsJson")
	if type(raw) == "string" then
		local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
		if ok and type(data) == "table" then
			if type(data.owned) == "table" then
				for _, id in data.owned do
					out.owned[id] = true
				end
			end
			out.flic = if type(data.flic) == "string" then data.flic else out.flic
			out.bandit = if type(data.bandit) == "string" then data.bandit else out.bandit
		end
	end
	return out
end

local function skinName(id: string): string
	return Lang.t("skin." .. id)
end

local statusToken = 0
local function say(msg: string, color: Color3?)
	statusToken += 1
	local token = statusToken
	status.Text = msg
	status.TextColor3 = color or MUTED
	task.delay(5, function()
		if token == statusToken then
			status.Text = ""
		end
	end)
end

-- Aperçus 3D -------------------------------------------------------------------------------------
-- (Dossiers créés par le serveur : on ne bloque pas le démarrage en les attendant.)
local assets: Instance? = ReplicatedStorage:FindFirstChild("SkinAssets")
local previewFolder: Instance? = ReplicatedStorage:FindFirstChild("SkinPreviews")

local function previewSource(): Model?
	if not previewFolder then
		return nil
	end
	local own = previewFolder:FindFirstChild("u" .. player.UserId) or previewFolder:FindFirstChild("Default")
	return if own and own:IsA("Model") then own else nil
end

type Card = {
	skin: any, -- Skins.Skin
	frame: Frame,
	world: WorldModel,
	cam: Camera,
	model: Model?,
	source: Model?,
	center: Vector3,
	dist: number,
	name: TextLabel,
	tag: TextLabel,
	button: TextButton,
	confirmUntil: number,
}
local cards: { Card } = {}

local function buildPreview(card: Card)
	local src = previewSource()
	if not src or (card.model and card.source == src) then
		return
	end
	if card.model then
		card.model:Destroy()
	end
	local model = src:Clone()
	Skins.dress(model, card.skin.id, assets)
	model:PivotTo(CFrame.new())
	model.Parent = card.world
	local cf, size = model:GetBoundingBox()
	card.model, card.source = model, src
	card.center = cf.Position
	card.dist = (size.Y / 2) / math.tan(math.rad(card.cam.FieldOfView / 2)) * 1.2
end

local function newCard(parent: Instance, skin: any): Card
	local frame = make("Frame", { BackgroundColor3 = CELL, Size = UDim2.fromOffset(CARD_W, CARD_H), Parent = parent })
	corner(frame, 10)
	local teamColor = Config.Teams[skin.team].color
	local vp = make("ViewportFrame", {
		BackgroundColor3 = teamColor:Lerp(Color3.new(0, 0, 0), 0.62),
		Size = UDim2.new(1, 0, 0, VIEW_H),
		Ambient = Color3.fromRGB(150, 150, 160),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(0.35, -0.8, 0.9),
		Parent = frame,
	})
	corner(vp, 10)
	local world = make("WorldModel", { Parent = vp })
	local cam = make("Camera", { FieldOfView = 26, Parent = vp })
	vp.CurrentCamera = cam
	local card: Card = {
		skin = skin,
		frame = frame,
		world = world,
		cam = cam,
		model = nil,
		source = nil,
		center = Vector3.zero,
		dist = 14,
		name = text(frame, { Font = Enum.Font.GothamBlack, TextSize = 17, Position = UDim2.fromOffset(10, VIEW_H + 6), Size = UDim2.new(1, -20, 0, 22), TextTruncate = Enum.TextTruncate.AtEnd }),
		tag = text(frame, { Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = MUTED, Position = UDim2.fromOffset(10, VIEW_H + 28), Size = UDim2.new(1, -20, 0, 18) }),
		button = button(frame, { TextSize = 16, Position = UDim2.new(0, 10, 1, -50), Size = UDim2.new(1, -20, 0, 40) }),
		confirmUntil = 0,
	}
	card.button.MouseButton1Click:Connect(function()
		local data = skinsData()
		local worn = if skin.team == 0 then data.flic else data.bandit
		if skin.id == worn then
			return
		end
		if skin.price <= 0 or data.owned[skin.id] then
			remote:FireServer("equip", skin.id)
			return
		end
		local missing = skin.price - billets()
		if missing > 0 then
			say(Lang.t("shop.err_funds", Lang.num(missing)), Color3.fromRGB(255, 150, 110))
			return
		end
		if os.clock() < card.confirmUntil then
			card.confirmUntil = 0
			remote:FireServer("buy", skin.id)
		else
			card.confirmUntil = os.clock() + 3
			Shop.refresh()
			task.delay(3.05, Shop.refresh)
		end
	end)
	table.insert(cards, card)
	return card
end

for team = 0, 1 do
	local page = pages["team" .. team]
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 15), Parent = page })
	for _, skin in Skins.forTeam(team) do
		newCard(page, skin)
	end
end

-- Paquets de billets -----------------------------------------------------------------------------
local billetsPage = pages.billets
local packRow = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 250), Parent = billetsPage })
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 20), Parent = packRow })
type PackCard = { pack: { key: string, billets: number, productId: number }, amount: TextLabel, name: TextLabel, price: TextLabel, button: TextButton, robux: number? }
local packCards: { PackCard } = {}
for i, pack in Config.Shop.PACKS do
	-- Fond blanc : c'est le dégradé qui donne la couleur (il se multiplie avec le fond).
	local frame = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(200, 250), Parent = packRow })
	corner(frame, 10)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(70, 110, 70):Lerp(Color3.fromRGB(150, 120, 40), (i - 1) / 3), CELL),
		Parent = frame,
	})
	text(frame, { Text = string.rep("💵", math.min(i, 3)), TextSize = 30, Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 40), TextXAlignment = Enum.TextXAlignment.Center })
	local card: PackCard = {
		pack = pack,
		amount = text(frame, { Font = Enum.Font.GothamBlack, TextSize = 34, TextColor3 = MONEY, Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 40), TextXAlignment = Enum.TextXAlignment.Center }),
		name = text(frame, { Font = Enum.Font.GothamBold, TextSize = 16, Position = UDim2.fromOffset(0, 104), Size = UDim2.new(1, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Center }),
		price = text(frame, { Font = Enum.Font.GothamBlack, TextSize = 20, Position = UDim2.fromOffset(0, 140), Size = UDim2.new(1, 0, 0, 26), TextXAlignment = Enum.TextXAlignment.Center }),
		button = button(frame, { TextSize = 17, BackgroundColor3 = ACCENT, TextColor3 = BG, Position = UDim2.new(0, 14, 1, -54), Size = UDim2.new(1, -28, 0, 40) }),
		robux = nil,
	}
	card.button.MouseButton1Click:Connect(function()
		if pack.productId == 0 then
			say(Lang.t("shop.pack_missing"), Color3.fromRGB(255, 150, 110))
			return
		end
		MarketplaceService:PromptProductPurchase(player, pack.productId)
	end)
	if pack.productId ~= 0 then
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(pack.productId, Enum.InfoType.Product)
			end)
			if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
				card.robux = info.PriceInRobux
				Shop.refresh()
			end
		end)
	end
	table.insert(packCards, card)
end
local earnLabel = text(billetsPage, { Font = Enum.Font.Gotham, TextSize = 15, TextWrapped = true, TextColor3 = Color3.fromRGB(205, 210, 225), Position = UDim2.fromOffset(0, 266), Size = UDim2.new(1, 0, 0, 60), TextYAlignment = Enum.TextYAlignment.Top })

-- Affichage ----------------------------------------------------------------------------------------
function Shop.refresh()
	balanceLabel.Text = "💵 " .. Lang.num(billets())
	tabButtons.team0.Text = Lang.teamName(0):upper()
	tabButtons.team1.Text = Lang.teamName(1):upper()
	tabButtons.billets.Text = Lang.t("shop.tab_billets")
	for id, b in tabButtons do
		local on = id == currentTab
		b.BackgroundColor3 = if on then ACCENT else CELL
		b.TextColor3 = if on then BG else Color3.new(1, 1, 1)
		pages[id].Visible = on
	end
	local data = skinsData()
	local money = billets()
	for _, card in cards do
		local skin = card.skin
		local worn = (if skin.team == 0 then data.flic else data.bandit) == skin.id
		local owned = skin.price <= 0 or data.owned[skin.id] == true
		card.name.Text = skinName(skin.id)
		card.tag.Text = if skin.avatar then Lang.t("shop.tag_avatar") elseif skin.price <= 0 then Lang.t("shop.free") elseif owned then Lang.t("shop.owned") else "💵 " .. Lang.num(skin.price)
		local b = card.button
		if worn then
			b.Text = Lang.t("shop.worn")
			b.BackgroundColor3 = Color3.fromRGB(60, 140, 80)
			b.TextColor3 = Color3.new(1, 1, 1)
		elseif owned then
			b.Text = Lang.t("shop.wear")
			b.BackgroundColor3 = Color3.fromRGB(70, 76, 96)
			b.TextColor3 = Color3.new(1, 1, 1)
		elseif os.clock() < card.confirmUntil then
			b.Text = Lang.t("shop.confirm")
			b.BackgroundColor3 = Color3.fromRGB(255, 120, 60)
			b.TextColor3 = BG
		else
			b.Text = Lang.t("shop.buy", Lang.num(skin.price))
			b.BackgroundColor3 = if money >= skin.price then ACCENT else Color3.fromRGB(70, 70, 78)
			b.TextColor3 = if money >= skin.price then BG else MUTED
		end
		local stroke = card.frame:FindFirstChildOfClass("UIStroke")
		if worn and not stroke then
			make("UIStroke", { Color = Color3.fromRGB(90, 200, 110), Thickness = 2, Parent = card.frame })
		elseif not worn and stroke then
			stroke:Destroy()
		end
	end
	for _, card in packCards do
		card.amount.Text = Lang.num(card.pack.billets)
		card.name.Text = Lang.t("shop." .. card.pack.key)
		if card.pack.productId == 0 then
			card.price.Text = "—"
			card.button.Text = Lang.t("shop.pack_soon")
			card.button.BackgroundColor3 = Color3.fromRGB(70, 70, 78)
			card.button.TextColor3 = MUTED
		else
			card.price.Text = if card.robux then "R$ " .. Lang.num(card.robux) else "R$ …"
			card.button.Text = Lang.t("shop.pack_buy")
			card.button.BackgroundColor3 = ACCENT
			card.button.TextColor3 = BG
		end
	end
	local SH = Config.Shop
	earnLabel.Text = Lang.t("shop.earn", SH.EARN_MATCH_PLAYED, SH.EARN_MATCH_WON, SH.EARN_ROUND_WON, SH.EARN_CHALLENGE, SH.EARN_LEVEL_UP)
end

local function showTab(id: string)
	currentTab = id
	Shop.refresh()
end
for id, b in tabButtons do
	b.MouseButton1Click:Connect(function()
		showTab(id)
	end)
end

function Shop.setOpen(open: boolean)
	panel.Visible = open
	if open then
		-- On ouvre sur le camp qu'on joue (ou les Flics).
		if currentTab ~= "billets" then
			currentTab = if player:GetAttribute("Team") == 1 then "team1" else "team0"
		end
		for _, card in cards do
			buildPreview(card)
		end
		Shop.refresh()
	end
end

function Shop.toggle()
	Shop.setOpen(not panel.Visible)
end

function Shop.isOpen(): boolean
	return panel.Visible
end

-- Ouvre directement l'onglet BILLETS.
function Shop.openBillets()
	currentTab = "billets"
	Shop.setOpen(true)
end

closeButton.MouseButton1Click:Connect(function()
	Shop.setOpen(false)
end)

-- Réponses du serveur.
remote.OnClientEvent:Connect(function(kind, ok, key, value)
	if kind ~= "result" or type(key) ~= "string" then
		return
	end
	local msg
	if key == "shop.bought" or key == "shop.equipped_msg" then
		msg = Lang.t(key, skinName(tostring(value)))
	elseif key == "shop.pack_thanks" then
		msg = Lang.t(key, Lang.num(tonumber(value) or 0))
	elseif key == "shop.err_funds" then
		local skin = Skins.get(value)
		msg = Lang.t(key, Lang.num(math.max(0, (if skin then skin.price else 0) - billets())))
	else
		msg = Lang.t(key)
	end
	say(msg, if ok then MONEY else Color3.fromRGB(255, 150, 110))
	if ok and (key == "shop.bought" or key == "shop.pack_thanks") then
		Sfx.play("win", -4, 1.3)
	end
	Shop.refresh()
end)

player:GetAttributeChangedSignal("Billets"):Connect(Shop.refresh)
player:GetAttributeChangedSignal("SkinsJson"):Connect(Shop.refresh)
Lang.changed:Connect(Shop.refresh)

-- Les modèles 3D ou l'aperçu de l'avatar arrivent après l'ouverture : on refait les aperçus.
local function rebuildAll()
	for _, card in cards do
		if card.model then
			card.model:Destroy()
			card.model = nil
		end
		if panel.Visible then
			buildPreview(card)
		end
	end
end
task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild("SkinAssets")
	assets = folder
	folder.ChildAdded:Connect(rebuildAll)
	rebuildAll()
end)
task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild("SkinPreviews")
	previewFolder = folder
	folder.ChildAdded:Connect(function(child)
		if child.Name == "u" .. player.UserId or child.Name == "Default" then
			rebuildAll()
		end
	end)
	rebuildAll()
end)

-- Aperçus qui tournent lentement (seulement l'onglet affiché).
local spin = 0
RunService.RenderStepped:Connect(function(dt)
	if not panel.Visible then
		return
	end
	spin += dt * 0.6
	for _, card in cards do
		if card.model and card.frame.Parent and (card.frame.Parent :: Frame).Visible then
			local a = spin + math.pi * 0.15
			local eye = card.center + Vector3.new(math.sin(a) * card.dist, card.dist * 0.08, -math.cos(a) * card.dist)
			card.cam.CFrame = CFrame.lookAt(eye, card.center)
		end
	end
end)

gui.Parent = player:WaitForChild("PlayerGui")
Shop.refresh()

return Shop
