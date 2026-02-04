-- OneBag: Addon para unificar todas las bolsas en una sola ventana
-- Compatible con WoW TBC Anniversary - ULTRA OPTIMIZADO v2.0

local ADDON_NAME = "OneBag"
local ADDON_VERSION = "2.0"

-- Configuración
local CONFIG = {
    COLS = 8,
    MAX_SLOTS = 120,
    BUTTON_SIZE = 37,
    BUTTON_SPACING = 4,
    FRAME_WIDTH = 360,
    FRAME_HEIGHT = 520,
    UPDATE_THROTTLE = 0.1, -- segundos entre actualizaciones
}

-- Compatibilidad API (cachear funciones globales para mejor rendimiento)
local GetContainerNumSlots = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
local GetContainerItemInfo = C_Container and C_Container.GetContainerItemInfo or GetContainerItemInfo
local UseContainerItem = C_Container and C_Container.UseContainerItem or UseContainerItem
local PickupContainerItem = C_Container and C_Container.PickupContainerItem or PickupContainerItem
local GetContainerItemLink = C_Container and C_Container.GetContainerItemLink or GetContainerItemLink
local GetMoney = GetMoney
local GetItemQualityColor = GetItemQualityColor

-- Variables locales (mejor rendimiento que globales)
local buttonPool = {}
local initialized = false
local updatePending = false
local lastUpdateTime = 0
local searchText = ""

-- Base de datos persistente
OneBagDB = OneBagDB or {
    point = "CENTER",
    x = 0,
    y = 0,
    scale = 1.0,
}

-- Frame principal
local OneBag = CreateFrame("Frame", "OneBagFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate")
OneBag:Hide()
OneBag:SetMovable(true)
OneBag:EnableMouse(true)
OneBag:RegisterForDrag("LeftButton")
OneBag:SetScript("OnDragStart", function(self) self:StartMoving() end)
OneBag:SetScript("OnDragStop", function(self) 
    self:StopMovingOrSizing()
    -- Guardar posición inmediatamente
    local point, _, _, x, y = self:GetPoint()
    if point then
        OneBagDB.point = point
        OneBagDB.x = x
        OneBagDB.y = y
    end
end)
OneBag:SetFrameStrata("HIGH")
OneBag:SetToplevel(true)
OneBag:SetClampedToScreen(true) -- Evitar que se salga de la pantalla

-- Crear botón de slot (una sola vez, reutilizable)
local function CreateSlotButton(index)
    local button = CreateFrame("Button", "OneBagSlot"..index, OneBag)
    button:SetSize(CONFIG.BUTTON_SIZE, CONFIG.BUTTON_SIZE)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    
    -- Background del slot con borde
    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.1, 0.1, 0.1, 0.8)
    button.bg = bg
    
    -- Borde del slot
    local slotBorder = button:CreateTexture(nil, "BORDER")
    slotBorder:SetTexture("Interface\\Buttons\\UI-SlotBackground")
    slotBorder:SetAllPoints()
    slotBorder:SetVertexColor(0.5, 0.5, 0.5, 0.5)
    button.slotBorder = slotBorder
    
    -- Icono del item
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    button.icon = icon
    
    -- Borde de calidad (mejorado)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    border:SetBlendMode("ADD")
    border:SetPoint("TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", 1, -1)
    border:Hide()
    button.border = border
    
    -- Glow effect para hover
    local glow = button:CreateTexture(nil, "OVERLAY")
    glow:SetTexture("Interface\\Buttons\\UI-Common-MouseHilight")
    glow:SetBlendMode("ADD")
    glow:SetAllPoints()
    glow:SetAlpha(0)
    button.glow = glow
    
    -- Contador de stack (mejorado)
    local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    count:SetPoint("BOTTOMRIGHT", -3, 3)
    count:SetFont("Fonts\\FRIZQT__.TTF", 13, "OUTLINE")
    count:SetTextColor(1, 1, 1, 1)
    count:SetShadowOffset(1, -1)
    count:SetShadowColor(0, 0, 0, 1)
    button.count = count
    
    -- Overlay de búsqueda (mejorado)
    local searchOverlay = button:CreateTexture(nil, "OVERLAY")
    searchOverlay:SetAllPoints()
    searchOverlay:SetColorTexture(0, 0, 0, 0.8)
    searchOverlay:Hide()
    button.searchOverlay = searchOverlay
    
    -- Tooltip con efecto hover
    button:SetScript("OnEnter", function(self)
        -- Animación de glow
        self.glow:SetAlpha(0.3)
        
        if self.bag and self.slot then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetBagItem(self.bag, self.slot)
            GameTooltip:Show()
        end
    end)
    
    button:SetScript("OnLeave", function(self) 
        -- Quitar glow
        self.glow:SetAlpha(0)
        GameTooltip:Hide() 
    end)
    
    -- Click handler
    button:SetScript("OnClick", function(self, mouseButton)
        if self.bag and self.slot then
            UseContainerItem(self.bag, self.slot)
        end
    end)
    
    -- Drag handlers
    button:SetScript("OnDragStart", function(self) 
        if self.bag and self.slot then 
            PickupContainerItem(self.bag, self.slot) 
        end 
    end)
    
    button:SetScript("OnReceiveDrag", function(self) 
        if self.bag and self.slot then 
            PickupContainerItem(self.bag, self.slot) 
        end 
    end)
    
    button:Hide()
    return button
end

-- Inicializar frame principal
local function InitializeFrame()
    OneBag:SetSize(CONFIG.FRAME_WIDTH, CONFIG.FRAME_HEIGHT)
    OneBag:ClearAllPoints()
    
    -- Cargar posición y escala guardadas
    local scale = OneBagDB.scale or 1.0
    OneBag:SetScale(scale)
    
    if OneBagDB.point then
        OneBag:SetPoint(OneBagDB.point, UIParent, OneBagDB.point, OneBagDB.x or 0, OneBagDB.y or 0)
    else
        OneBag:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    
    -- Backdrop con gradiente
    if OneBag.SetBackdrop then
        OneBag:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, 
            tileSize = 16, 
            edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 }
        })
        OneBag:SetBackdropColor(0.05, 0.05, 0.1, 0.95)
        OneBag:SetBackdropBorderColor(0.3, 0.3, 0.4, 1)
    else
        local bg = OneBag:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.05, 0.05, 0.1, 0.95)
    end
    
    -- Gradiente superior decorativo
    local topGradient = OneBag:CreateTexture(nil, "ARTWORK")
    topGradient:SetPoint("TOPLEFT", 4, -4)
    topGradient:SetPoint("TOPRIGHT", -4, -4)
    topGradient:SetHeight(60)
    topGradient:SetTexture("Interface\\ACHIEVEMENTFRAME\\UI-Achievement-Alert-Glow")
    topGradient:SetVertexColor(0.1, 0.15, 0.25, 0.3)
    topGradient:SetBlendMode("ADD")
    
    -- Título con mejor estilo
    local title = OneBag:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -12)
    title:SetFont("Fonts\\FRIZQT__.TTF", 16, "OUTLINE")
    title:SetText("|cff4080ff⚔|r |cffffffffBolsas|r |cff888888v"..ADDON_VERSION.."|r")
    title:SetShadowOffset(2, -2)
    title:SetShadowColor(0, 0, 0, 1)
    OneBag.title = title
    
    -- Botón cerrar
    local closeBtn = CreateFrame("Button", nil, OneBag, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -5, -5)
    
    -- Panel inferior con gradiente
    local bottomPanel = OneBag:CreateTexture(nil, "ARTWORK")
    bottomPanel:SetPoint("BOTTOMLEFT", 4, 4)
    bottomPanel:SetPoint("BOTTOMRIGHT", -4, 4)
    bottomPanel:SetHeight(30)
    bottomPanel:SetColorTexture(0.1, 0.1, 0.15, 0.5)
    
    -- Texto de dinero mejorado
    OneBag.moneyText = OneBag:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    OneBag.moneyText:SetPoint("BOTTOMRIGHT", -12, 10)
    OneBag.moneyText:SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
    OneBag.moneyText:SetJustifyH("RIGHT")
    
    -- Texto de espacio usado mejorado
    OneBag.spaceText = OneBag:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    OneBag.spaceText:SetPoint("BOTTOMLEFT", 12, 10)
    OneBag.spaceText:SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
    OneBag.spaceText:SetTextColor(0.7, 0.9, 1, 1)
    
    -- Caja de búsqueda mejorada
    local searchBox = CreateFrame("EditBox", "OneBagSearchBox", OneBag, "InputBoxTemplate")
    searchBox:SetSize(240, 22)
    searchBox:SetPoint("TOP", title, "BOTTOM", 0, -8)
    searchBox:SetAutoFocus(false)
    searchBox:SetMaxLetters(50)
    searchBox:SetFont("Fonts\\FRIZQT__.TTF", 12)
    searchBox:SetTextColor(1, 1, 1, 1)
    
    -- Backdrop para la caja de búsqueda
    if searchBox.SetBackdrop then
        searchBox:SetBackdrop({
            bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 }
        })
        searchBox:SetBackdropColor(0, 0, 0, 0.6)
        searchBox:SetBackdropBorderColor(0.4, 0.4, 0.5, 0.8)
    end
    
    searchBox:SetScript("OnTextChanged", function(self)
        searchText = self:GetText():lower()
        UpdateBagSlots()
    end)
    searchBox:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        if searchText == "" then
            OneBag:Hide()
        else
            self:SetText("")
        end
    end)
    searchBox:SetScript("OnEnter", function(self)
        if self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(0.5, 0.6, 0.8, 1)
        end
    end)
    searchBox:SetScript("OnLeave", function(self)
        if self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(0.4, 0.4, 0.5, 0.8)
        end
    end)
    OneBag.searchBox = searchBox
    
    -- Icono de búsqueda
    local searchIcon = searchBox:CreateTexture(nil, "OVERLAY")
    searchIcon:SetSize(14, 14)
    searchIcon:SetPoint("LEFT", searchBox, "LEFT", -20, 0)
    searchIcon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
    searchIcon:SetVertexColor(0.7, 0.7, 0.8, 1)
    
    -- Texto placeholder para búsqueda
    local searchPlaceholder = searchBox:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    searchPlaceholder:SetPoint("LEFT", searchBox, "LEFT", 8, 0)
    searchPlaceholder:SetText("|cff888888Buscar items...|r")
    searchPlaceholder:SetFont("Fonts\\FRIZQT__.TTF", 11)
    searchBox:HookScript("OnEditFocusGained", function() searchPlaceholder:Hide() end)
    searchBox:HookScript("OnEditFocusLost", function(self) 
        if self:GetText() == "" then 
            searchPlaceholder:Show() 
        end 
    end)
    
    -- Crear pool de botones
    for i = 1, CONFIG.MAX_SLOTS do
        buttonPool[i] = CreateSlotButton(i)
    end
    
    initialized = true
end

-- Formatear dinero con colores
local function FormatMoney(money)
    if not money or money == 0 then return "|cffeda55f0c|r" end
    
    local gold = math.floor(money / 10000)
    local silver = math.floor((money % 10000) / 100)
    local copper = money % 100
    local str = ""
    
    if gold > 0 then 
        str = str .. gold .. "|cffffd700g|r " 
    end
    if silver > 0 or gold > 0 then 
        str = str .. silver .. "|cffc7c7cfs|r " 
    end
    str = str .. copper .. "|cffeda55fc|r"
    
    return str
end

-- Verificar si un item coincide con la búsqueda
local function ItemMatchesSearch(bag, slot)
    if searchText == "" then return true end
    
    local itemLink = GetContainerItemLink(bag, slot)
    if not itemLink then return false end
    
    local itemName = GetItemInfo(itemLink)
    if itemName and itemName:lower():find(searchText, 1, true) then
        return true
    end
    
    return false
end

-- Actualizar un slot individual (optimizado)
local function UpdateSlotButton(button, bag, slot, slotIndex)
    local itemInfo = GetContainerItemInfo(bag, slot)
    local texture, itemCount, locked, quality, hasItem
    
    -- Parsear itemInfo (compatible con diferentes versiones de API)
    if itemInfo then
        if type(itemInfo) == "table" then
            texture = itemInfo.iconFileID
            itemCount = itemInfo.stackCount
            locked = itemInfo.isLocked
            quality = itemInfo.quality
            hasItem = itemInfo.iconFileID ~= nil
        else
            -- API antigua (TBC)
            texture = itemInfo
            local info2, info3, info4 = select(2, GetContainerItemInfo(bag, slot))
            itemCount = info2
            locked = info3
            quality = info4
            hasItem = texture ~= nil
        end
    end
    
    button.bag = bag
    button.slot = slot
    
    -- Posicionar botón (solo una vez)
    if not button.positioned then
        local row = math.floor(slotIndex / CONFIG.COLS)
        local col = slotIndex % CONFIG.COLS
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", OneBag, "TOPLEFT", 
            20 + col * (CONFIG.BUTTON_SIZE + CONFIG.BUTTON_SPACING), 
            -80 - row * (CONFIG.BUTTON_SIZE + CONFIG.BUTTON_SPACING))
        button.positioned = true
    end
    
    -- Actualizar icono
    if texture then
        button.icon:SetTexture(texture)
        button.icon:SetDesaturated(locked or false)
    else
        button.icon:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
        button.icon:SetDesaturated(false)
    end
    
    -- Actualizar contador
    if itemCount and itemCount > 1 then
        button.count:SetText(itemCount)
        button.count:Show()
    else
        button.count:Hide()
    end
    
    -- Actualizar borde de calidad (con verificación de nil)
    if quality and quality > 1 and hasItem then
        local r, g, b = GetItemQualityColor(quality)
        if r and g and b then
            button.border:SetVertexColor(r, g, b, 1)
            button.border:Show()
        else
            button.border:Hide()
        end
    else
        button.border:Hide()
    end
    
    -- Aplicar filtro de búsqueda
    if searchText ~= "" and hasItem then
        if ItemMatchesSearch(bag, slot) then
            button.searchOverlay:Hide()
        else
            button.searchOverlay:Show()
        end
    else
        button.searchOverlay:Hide()
    end
    
    button:Show()
    return hasItem
end

-- Actualizar todas las bolsas (con throttling)
function UpdateBagSlots()
    if not initialized then return end
    
    local slotIndex = 0
    local totalSlots = 0
    local usedSlots = 0
    
    -- Iterar por todas las bolsas (0 = mochila, 1-4 = bolsas adicionales)
    for bag = 0, 4 do
        local numSlots = GetContainerNumSlots(bag) or 0
        totalSlots = totalSlots + numSlots
        
        for slot = 1, numSlots do
            slotIndex = slotIndex + 1
            if buttonPool[slotIndex] then
                if UpdateSlotButton(buttonPool[slotIndex], bag, slot, slotIndex - 1) then
                    usedSlots = usedSlots + 1
                end
            end
        end
    end
    
    -- Ocultar botones no usados
    for i = slotIndex + 1, CONFIG.MAX_SLOTS do
        if buttonPool[i] then
            buttonPool[i]:Hide()
        end
    end
    
    -- Actualizar textos informativos
    if OneBag.spaceText then
        OneBag.spaceText:SetText(string.format("%d / %d", usedSlots, totalSlots))
    end
    
    if OneBag.moneyText then
        OneBag.moneyText:SetText(FormatMoney(GetMoney()))
    end
end

-- Toggle de la ventana principal
local function ToggleOneBag()
    if OneBag:IsShown() then
        OneBag:Hide()
    else
        if not initialized then
            InitializeFrame()
        end
        UpdateBagSlots()
        OneBag:Show()
    end
end

-- Sistema de throttling para actualizaciones (evita spam)
local throttleFrame = CreateFrame("Frame")
local function RequestUpdate()
    if not OneBag:IsShown() then return end
    
    local currentTime = GetTime()
    if not updatePending then
        updatePending = true
        
        throttleFrame:SetScript("OnUpdate", function(self, elapsed)
            lastUpdateTime = lastUpdateTime + elapsed
            if lastUpdateTime >= CONFIG.UPDATE_THROTTLE then
                self:SetScript("OnUpdate", nil)
                UpdateBagSlots()
                updatePending = false
                lastUpdateTime = 0
            end
        end)
    end
end

-- Manejador de eventos
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("BAG_UPDATE")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("PLAYER_MONEY")
events:RegisterEvent("PLAYERBANKSLOTS_CHANGED")

events:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        -- Guardar referencias a funciones originales
        local OriginalToggleBackpack = ToggleBackpack
        local OriginalOpenAllBags = OpenAllBags
        local OriginalCloseAllBags = CloseAllBags
        
        -- Sobrescribir funciones de bolsas para usar OneBag
        ToggleBackpack = function()
            ToggleOneBag()
        end
        
        OpenAllBags = function(frame)
            if not OneBag:IsShown() then
                ToggleOneBag()
            end
        end
        
        CloseAllBags = function(frame)
            OneBag:Hide()
        end
        
        -- Ocultar frames de bolsas originales cuando intenten mostrarse
        for i = 1, NUM_CONTAINER_FRAMES do
            local frame = _G["ContainerFrame"..i]
            if frame then
                frame:HookScript("OnShow", function(self)
                    self:Hide()
                    if not OneBag:IsShown() then 
                        ToggleOneBag() 
                    end
                end)
            end
        end
        
        print("|cff00ff00OneBag|r v"..ADDON_VERSION.." cargado! Usa |cffFFFF00/onebag|r o |cffFFFF00/ob|r")
        
    elseif event == "BAG_UPDATE" or event == "BAG_UPDATE_DELAYED" then
        RequestUpdate()
        
    elseif event == "PLAYER_MONEY" then
        if OneBag:IsShown() and OneBag.moneyText then
            OneBag.moneyText:SetText(FormatMoney(GetMoney()))
        end
        
    elseif event == "PLAYERBANKSLOTS_CHANGED" then
        -- Actualizar si está visible
        if OneBag:IsShown() then
            RequestUpdate()
        end
    end
end)

-- Guardar posición al cerrar
OneBag:SetScript("OnHide", function(self)
    local point, _, _, x, y = self:GetPoint()
    if point then
        OneBagDB.point = point
        OneBagDB.x = x
        OneBagDB.y = y
    end
    
    -- Limpiar búsqueda
    if self.searchBox then
        self.searchBox:SetText("")
        searchText = ""
    end
    
    -- Asegurar que las bolsas originales estén ocultas
    for i = 1, NUM_CONTAINER_FRAMES do
        local frame = _G["ContainerFrame"..i]
        if frame then 
            frame:Hide() 
        end
    end
end)

-- Comandos slash
SLASH_ONEBAG1 = "/onebag"
SLASH_ONEBAG2 = "/ob"
SlashCmdList["ONEBAG"] = function(msg)
    msg = msg:lower():trim()
    
    if msg == "reset" then
        -- Resetear posición
        OneBagDB.point = "CENTER"
        OneBagDB.x = 0
        OneBagDB.y = 0
        OneBagDB.scale = 1.0
        OneBag:ClearAllPoints()
        OneBag:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        OneBag:SetScale(1.0)
        print("|cff00ff00OneBag:|r Posición reseteada")
    elseif msg == "scale" then
        print("|cff00ff00OneBag:|r Usa /onebag scale <número> (ej: /onebag scale 1.2)")
    elseif msg:match("^scale%s+") then
        local scale = tonumber(msg:match("^scale%s+(.+)"))
        if scale and scale >= 0.5 and scale <= 2.0 then
            OneBagDB.scale = scale
            OneBag:SetScale(scale)
            print("|cff00ff00OneBag:|r Escala ajustada a "..scale)
        else
            print("|cffff0000OneBag:|r Escala debe estar entre 0.5 y 2.0")
        end
    else
        ToggleOneBag()
    end
end