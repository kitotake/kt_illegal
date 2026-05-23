-- ═══════════════════════════════════════════════════════════════
--  MARCHÉ NOIR — Serveur
--  Prix basé sur l'offre : plus on vend, plus le prix chute.
--  Le dealer récupère de la demande toutes les X minutes.
-- ═══════════════════════════════════════════════════════════════

KT.Market        = KT.Market or {}
KT.Market.State  = {}  -- { [dealer_id] = { demand_current = float } }

-- ── Initialisation de l'état depuis la BDD ───────────────────
AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if not Config.Market or not Config.Market.enabled then return end

    -- Initialiser tous les dealers avec demande pleine par défaut
    for _, dealer in ipairs(Config.Market.dealers) do
        KT.Market.State[dealer.id] = { demand_current = dealer.demand_capacity }
    end

    -- Charger l'état persisté depuis la BDD (écrase les defaults)
    MySQL.query('SELECT dealer_id, demand_current FROM `kt_illegal_market_state`', {}, function(rows)
        if not rows then return end
        for _, row in ipairs(rows) do
            if KT.Market.State[row.dealer_id] then
                KT.Market.State[row.dealer_id].demand_current = row.demand_current
            end
        end
        KT.Log("[market] État du marché chargé depuis la BDD")
        -- Envoyer l'état initial à tous les clients connectés
        KT.Market.BroadcastState()
    end)
end)

-- ── Calculer le prix en fonction de la demande ───────────────
-- demand_ratio = 1.0 → prix max (base_price)
-- demand_ratio = 0.0 → prix min (min_price)
-- + multiplicateur deal urgent si actif
function KT.Market.CalcDynamicPrice(dealerCfg, itemCfg)
    local state = KT.Market.State[dealerCfg.id]
    if not state then return itemCfg.base_price end

    local ratio = KT.Clamp(state.demand_current / dealerCfg.demand_capacity, 0.0, 1.0)
    local price = itemCfg.min_price + (itemCfg.base_price - itemCfg.min_price) * ratio

    -- Appliquer le multiplicateur d'événement si disponible
    local mult = 1.0
    if KT.Events and KT.Events.GetPriceMultiplier then
        mult = KT.Events.GetPriceMultiplier(dealerCfg.id)
    end

    return math.floor(price * mult)
end

-- ── Persister l'état d'un dealer ─────────────────────────────
function KT.Market.SaveDealerState(dealerId)
    local state = KT.Market.State[dealerId]
    if not state then return end
    MySQL.query(
        [[INSERT INTO `kt_illegal_market_state` (dealer_id, demand_current)
          VALUES (?, ?)
          ON DUPLICATE KEY UPDATE demand_current = VALUES(demand_current)]],
        { dealerId, state.demand_current }
    )
end

-- ── Broadcaster l'état complet à tous les clients ────────────
function KT.Market.BroadcastState()
    local payload = {}
    for id, state in pairs(KT.Market.State) do
        payload[id] = { demand_current = state.demand_current }
    end
    TriggerClientEvent('kt_illegal:client:marketStateUpdate', -1, payload)
end

-- ── Tick de récupération de la demande ───────────────────────
CreateThread(function()
    if not Config.Market or not Config.Market.enabled then return end
    while true do
        Wait(Config.Market.recovery_interval * 1000)

        local changed = false
        for _, dealer in ipairs(Config.Market.dealers) do
            local state = KT.Market.State[dealer.id]
            if state then
                local oldDemand = state.demand_current
                -- Récupère recovery_rate * capacity par tick
                local recovery = dealer.demand_capacity * Config.Market.recovery_rate
                state.demand_current = KT.Clamp(
                    state.demand_current + recovery,
                    0, dealer.demand_capacity
                )
                if state.demand_current ~= oldDemand then
                    KT.Market.SaveDealerState(dealer.id)
                    changed = true
                    KT.Log(string.format("[market] %s récupère demande : %.1f/%.1f",
                        dealer.id, state.demand_current, dealer.demand_capacity))
                end
            end
        end

        if changed then
            KT.Market.BroadcastState()
        end
    end
end)

-- ── Demande de prix depuis un client ─────────────────────────
RegisterNetEvent('kt_illegal:server:marketRequestPrices', function(dealerId)
    local src = source
    local dealerCfg = nil
    for _, d in ipairs(Config.Market.dealers) do
        if d.id == dealerId then dealerCfg = d break end
    end
    if not dealerCfg then return end

    local prices = {}
    for _, itemCfg in ipairs(dealerCfg.sell_items) do
        prices[itemCfg.item] = KT.Market.CalcDynamicPrice(dealerCfg, itemCfg)
    end
    TriggerClientEvent('kt_illegal:client:marketShowMenu', src, dealerId, prices)
end)

-- ── Vente au marché noir ──────────────────────────────────────
RegisterNetEvent('kt_illegal:server:marketSell', function(dealerId, itemName, amount)
    local src = source

    -- Valider les inputs
    if not dealerId or not itemName or not amount then return end
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return end

    -- Trouver la config du dealer
    local dealerCfg, itemCfg = nil, nil
    for _, d in ipairs(Config.Market.dealers) do
        if d.id == dealerId then
            dealerCfg = d
            for _, it in ipairs(d.sell_items) do
                if it.item == itemName then itemCfg = it break end
            end
            break
        end
    end

    if not dealerCfg or not itemCfg then
        TriggerClientEvent('kt_illegal:client:notify', src, "Dealer ou item invalide.", "error")
        return
    end

    local state = KT.Market.State[dealerId]
    if not state then return end

    -- Vérifier si le dealer a encore de la demande
    if state.demand_current <= 0 then
        TriggerClientEvent('kt_illegal:client:notify', src,
            "💀 " .. dealerCfg.label .. " est saturé, reviens plus tard.", "error")
        return
    end

    -- Limiter la quantité à la demande restante
    local maxSellable = math.floor(state.demand_current)
    if amount > maxSellable then
        amount = maxSellable
        TriggerClientEvent('kt_illegal:client:notify', src,
            string.format("⚠️ Le dealer n'accepte que %d unités pour l'instant.", maxSellable), "warning")
    end

    -- Vérifier l'inventaire du joueur
    local invItem = exports.kt_inventory:GetItem(src, itemName, nil, true)
    if not invItem or invItem.count < amount then
        local has = (invItem and invItem.count) or 0
        if has <= 0 then
            TriggerClientEvent('kt_illegal:client:notify', src,
                "Tu n'as pas de " .. itemName .. ".", "error")
            return
        end
        amount = has  -- vendre ce qu'on a
    end

    -- Calcul du prix AVANT de déduire la demande (snapshot)
    local pricePerUnit = KT.Market.CalcDynamicPrice(dealerCfg, itemCfg)
    local total        = pricePerUnit * amount

    -- Retirer les items
    exports.kt_inventory:RemoveItem(src, itemName, amount)

    -- Déduire la demande
    state.demand_current = KT.Clamp(state.demand_current - amount, 0, dealerCfg.demand_capacity)
    KT.Market.SaveDealerState(dealerId)
    KT.Market.BroadcastState()

    -- Donner l'argent
    if Config.Framework == "qbcore" then
        local Player = exports['qb-core']:GetPlayer(src)
        if Player then Player.Functions.AddMoney('cash', total) end
    elseif Config.Framework == "esx" then
        local xPlayer = exports['es_extended']:getPlayerFromId(src)
        if xPlayer then xPlayer.addMoney(total) end
    else
        TriggerEvent('kt_illegal:framework:addMoney', src, total)
    end

    -- Notif
    local demandRatio = KT.Clamp(state.demand_current / dealerCfg.demand_capacity, 0, 1)
    local demandTxt   = demandRatio > 0.6 and "📈 Demande forte"
                     or demandRatio > 0.3 and "📊 Demande moyenne"
                     or "📉 Demande faible"

    TriggerClientEvent('kt_illegal:client:notify', src,
        string.format("💰 Vendu %d x %s — $%d/u — Total $%d | %s",
            amount, itemName, pricePerUnit, total, demandTxt),
        "success"
    )
    KT.Log(string.format("[market] %s vendu %d %s à $%d/u ($%d total) chez %s | demande restante: %.1f",
        src, amount, itemName, pricePerUnit, total, dealerId, state.demand_current))
end)
