-- ─────────────────────────────────────────────────────────────
--  MODULE WEED — Serveur
--  Traitement et vente du cannabis
-- ─────────────────────────────────────────────────────────────

-- Cooldown vente par joueur : { [identifier] = { [dealerLabel] = timestamp } }
local sellCooldowns = {}

-- ── Traitement (weed_raw → weed_packaged) ────────────────────
RegisterNetEvent('kt_illegal:server:processWeed', function()
    local src = source
    local cfg = Config.Drugs["weed"]

    -- Vérifier items en inventaire
    local hasInput = exports.kt_inventory:GetItem(src, cfg.process.input_item, nil, true)
    if not hasInput or hasInput.count < cfg.process.input_amount then
        TriggerClientEvent('kt_illegal:client:notify', src,
            string.format("Il te faut %d x %s.", cfg.process.input_amount, cfg.process.input_item),
            "error"
        )
        return
    end

    -- Retirer l'input
    exports.kt_inventory:RemoveItem(src, cfg.process.input_item, cfg.process.input_amount)
    -- Donner l'output
    exports.kt_inventory:AddItem(src, cfg.process.output_item, cfg.process.output_amount)

    TriggerClientEvent('kt_illegal:client:notify', src,
        string.format("🧪 Traitement : +%d %s", cfg.process.output_amount, cfg.process.output_item),
        "success"
    )
    KT.Log(string.format("Joueur %s a transformé %d %s → %d %s",
        src, cfg.process.input_amount, cfg.process.input_item,
        cfg.process.output_amount, cfg.process.output_item
    ))
end)

-- ── Vente ────────────────────────────────────────────────────
RegisterNetEvent('kt_illegal:server:sellWeed', function(dealerLabel)
    local src        = source
    local cfg        = Config.Drugs["weed"]
    local identifier = KT.GetIdentifier(src)

    -- Vérifier cooldown
    sellCooldowns[identifier]             = sellCooldowns[identifier] or {}
    local lastSell = sellCooldowns[identifier][dealerLabel] or 0
    local now      = os.time()

    if (now - lastSell) < cfg.sell.cooldown then
        local remaining = cfg.sell.cooldown - (now - lastSell)
        TriggerClientEvent('kt_illegal:client:notify', src,
            "Ce dealer n'est pas disponible. Attends " .. KT.FormatTime(remaining) .. ".",
            "warning"
        )
        return
    end

    -- Vérifier item en inventaire
    local item = exports.kt_inventory:GetItem(src, cfg.sell.item, nil, true)
    if not item or item.count < 1 then
        TriggerClientEvent('kt_illegal:client:notify', src,
            "Tu n'as pas de " .. cfg.sell.item .. ".", "error")
        return
    end

    local amount = item.count
    local price  = KT.CalcPrice(cfg.sell.base_price, cfg.sell.fluctuation)
    local total  = amount * price

    -- Retirer les items
    exports.kt_inventory:RemoveItem(src, cfg.sell.item, amount)

    -- Donner l'argent (adapter selon ton framework)
    if Config.Framework == "qbcore" then
        local Player = exports['qb-core']:GetPlayer(src)
        if Player then Player.Functions.AddMoney('cash', total) end
    elseif Config.Framework == "esx" then
        local xPlayer = exports['es_extended']:getPlayerFromId(src)
        if xPlayer then xPlayer.addMoney(total) end
    else
        -- union / custom
        TriggerEvent('kt_illegal:framework:addMoney', src, total)
    end

    -- Màj cooldown
    sellCooldowns[identifier][dealerLabel] = now

    TriggerClientEvent('kt_illegal:client:notify', src,
        string.format("💰 Vendu %d x %s pour $%d", amount, cfg.sell.item, total),
        "success"
    )
    KT.Log(string.format("Joueur %s a vendu %d weed pour $%d chez %s", src, amount, total, dealerLabel))
end)
