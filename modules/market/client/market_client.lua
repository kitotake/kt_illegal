-- ═══════════════════════════════════════════════════════════════
--  MARCHÉ NOIR — Client
--  Spawn des PNJ dealers, blips, interaction E, menu de vente
-- ═══════════════════════════════════════════════════════════════

KT.Market        = KT.Market or {}
KT.Market.State  = {}   -- état des prix reçu depuis le serveur
KT.Market.NPCs   = {}   -- { [dealer_id] = entity }
KT.Market.Blips  = {}   -- { [dealer_id] = blip }

-- ── Réception de l'état du marché depuis le serveur ──────────
RegisterNetEvent('kt_illegal:client:marketStateUpdate', function(state)
    KT.Market.State = state
end)

-- ── Réception du menu de vente ────────────────────────────────
RegisterNetEvent('kt_illegal:client:marketShowMenu', function(dealerId, prices)
    local dealerCfg = nil
    for _, d in ipairs(Config.Market.dealers) do
        if d.id == dealerId then dealerCfg = d break end
    end
    if not dealerCfg then return end

    local state      = KT.Market.State[dealerId]
    local demandRatio = 1.0
    if state then
        demandRatio = KT.Clamp(state.demand_current / dealerCfg.demand_capacity, 0.0, 1.0)
    end

    -- Indicateur visuel de la demande
    local demandBar = KT.Market.DemandBar(demandRatio)
    local demandLvl = demandRatio > 0.6 and "Fort" or demandRatio > 0.3 and "Moyen" or "Faible"

    -- Construire les options de vente
    local options = {
        {
            title    = string.format("📊 Demande : %s %s", demandLvl, demandBar),
            disabled = true,
        },
    }

    -- Indicateur deal urgent
    local eventMult = 1.0
    if KT.Events and KT.Events.GetPriceMultiplier then
        eventMult = KT.Events.GetPriceMultiplier(dealerId)
    end
    if eventMult > 1.0 then
        options[#options + 1] = {
            title    = string.format("🚨 DEAL URGENT ACTIF — x%.0f prix !", eventMult),
            disabled = true,
        }
    end

    for _, itemCfg in ipairs(dealerCfg.sell_items) do
        local price     = prices[itemCfg.item] or itemCfg.base_price
        local maxPrice  = itemCfg.base_price
        local pct       = math.floor((price / maxPrice) * 100)
        local trend     = price >= maxPrice * 0.75 and "🟢" or price >= maxPrice * 0.4 and "🟡" or "🔴"
        if eventMult > 1.0 then trend = "🚨" end

        -- Sous-menu : choisir la quantité
        local subOptions = {}
        for _, qty in ipairs({ 1, 5, 10, 25, 50 }) do
            subOptions[#subOptions + 1] = {
                title    = string.format("Vendre %d → $%d", qty, price * qty),
                onSelect = function()
                    TriggerServerEvent('kt_illegal:server:marketSell', dealerId, itemCfg.item, qty)
                end,
            }
        end
        subOptions[#subOptions + 1] = {
            title    = "Vendre TOUT",
            onSelect = function()
                TriggerServerEvent('kt_illegal:server:marketSell', dealerId, itemCfg.item, 9999)
            end,
        }

        options[#options + 1] = {
            title    = string.format("%s %s — $%d/u (%d%%)", trend, itemCfg.item, price, pct),
            description = string.format("Prix de base : $%d | Prix actuel : $%d", maxPrice, price),
            menu     = 'kt_market_sell_' .. itemCfg.item,
        }

        -- Enregistrer le sous-menu de quantité
        exports['kt_lib']:registerContext({
            id      = 'kt_market_sell_' .. itemCfg.item,
            title   = '💊 Quantité — ' .. itemCfg.item,
            menu    = 'kt_market_main_' .. dealerId,
            options = subOptions,
        })
    end

    -- Menu principal dealer
    exports['kt_lib']:registerContext({
        id      = 'kt_market_main_' .. dealerId,
        title   = '🕶 ' .. dealerCfg.label,
        options = options,
    })
    exports['kt_lib']:showContext('kt_market_main_' .. dealerId)
end)

-- ── Barre visuelle de demande ─────────────────────────────────
function KT.Market.DemandBar(ratio)
    local filled = math.floor(ratio * 10)
    local empty  = 10 - filled
    return string.rep("█", filled) .. string.rep("░", empty)
end

-- ── Charger un PNJ ───────────────────────────────────────────
function KT.Market.SpawnNPC(dealer)
    local hash = GetHashKey(dealer.model)
    RequestModel(hash)
    local timeout = 0
    while not HasModelLoaded(hash) do
        Wait(100)
        timeout = timeout + 100
        if timeout > 5000 then
            KT.Log("[market] Timeout modèle PNJ: " .. dealer.model, "WARN")
            return
        end
    end

    local ped = CreatePed(4,
        hash,
        dealer.coords.x, dealer.coords.y, dealer.coords.z - 1.0,
        dealer.heading,
        false, true
    )
    SetEntityAsMissionEntity(ped, true, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedCanRagdollFromPlayerImpact(ped, false)
    SetPedFleeAttributes(ped, 0, false)
    SetPedCombatAttributes(ped, 46, true)
    FreezeEntityPosition(ped, true)
    SetModelAsNoLongerNeeded(hash)

    KT.Market.NPCs[dealer.id] = ped
    KT.Log("[market] PNJ spawné : " .. dealer.label)
end

-- ── Créer un blip pour un dealer ─────────────────────────────
function KT.Market.CreateBlip(dealer)
    local blip = AddBlipForCoord(dealer.coords.x, dealer.coords.y, dealer.coords.z)
    SetBlipSprite(blip, dealer.blip.sprite)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, dealer.blip.scale)
    SetBlipColour(blip, dealer.blip.color)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("🕶 " .. dealer.label)
    EndTextCommandSetBlipName(blip)
    KT.Market.Blips[dealer.id] = blip
end

-- ── Spawn de tous les dealers au chargement ──────────────────
CreateThread(function()
    if not Config.Market or not Config.Market.enabled then return end

    for _, dealer in ipairs(Config.Market.dealers) do
        KT.Market.SpawnNPC(dealer)
        KT.Market.CreateBlip(dealer)
    end
end)

-- ── Boucle d'interaction ─────────────────────────────────────
CreateThread(function()
    if not Config.Market or not Config.Market.enabled then return end

    while true do
        local sleep    = 1000
        local ped      = PlayerPedId()
        local pos      = GetEntityCoords(ped)
        local nearest  = nil
        local nearDist = Config.Market.interaction_dist

        for _, dealer in ipairs(Config.Market.dealers) do
            local dist = KT.GetDistance(pos, dealer.coords)
            if dist < nearDist then
                nearest  = dealer
                nearDist = dist
            end
        end

        if nearest then
            sleep = 0

            -- Afficher le prix actuel au-dessus du PNJ
            local state     = KT.Market.State[nearest.id]
            local ratio     = 1.0
            if state then
                ratio = KT.Clamp(state.demand_current / nearest.demand_capacity, 0.0, 1.0)
            end
            local trend = ratio > 0.6 and "📈" or ratio > 0.3 and "📊" or "📉"
            local hint  = string.format("[E] Vendre | %s %s | Demande: %d%%",
                trend, nearest.label, math.floor(ratio * 100))

            KT.DrawText3D(nearest.coords, hint)

            if IsControlJustPressed(0, Config.InteractKey) then
                TriggerServerEvent('kt_illegal:server:marketRequestPrices', nearest.id)
            end
        end

        Wait(sleep)
    end
end)
