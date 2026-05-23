-- ─────────────────────────────────────────────────────────────
--  MODULE WEED — Serveur
--  Traitement et vente du cannabis
-- ─────────────────────────────────────────────────────────────

-- Cache mémoire des cooldowns (chargé depuis BDD au démarrage)
-- { [identifier] = { [dealerLabel] = timestamp } }
local sellCooldowns = {}

-- ── Charger les cooldowns depuis la BDD au démarrage ─────────
AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    MySQL.query(
        'SELECT owner, dealer_label, last_sell FROM `kt_illegal_sell_cooldowns` WHERE drug = ?',
        { 'weed' },
        function(rows)
            if not rows then return end
            for _, row in ipairs(rows) do
                sellCooldowns[row.owner] = sellCooldowns[row.owner] or {}
                sellCooldowns[row.owner][row.dealer_label] = row.last_sell
            end
            KT.Log("[weed] Cooldowns de vente chargés depuis la BDD")
        end
    )
end)

-- ── Traitement (weed_raw → weed_packaged) ────────────────────
RegisterNetEvent('kt_illegal:server:processWeed', function()
    local src = source
    local cfg = Config.Drugs["weed"]
    if not cfg or not cfg.enabled then return end

    local hasInput = exports.kt_inventory:GetItem(src, cfg.process.input_item, nil, true)
    if not hasInput or hasInput.count < cfg.process.input_amount then
        TriggerClientEvent('kt_illegal:client:notify', src,
            string.format("Il te faut %d x %s.", cfg.process.input_amount, cfg.process.input_item),
            "error"
        )
        return
    end

    exports.kt_inventory:RemoveItem(src, cfg.process.input_item, cfg.process.input_amount)
    exports.kt_inventory:AddItem(src, cfg.process.output_item, cfg.process.output_amount)

    TriggerClientEvent('kt_illegal:client:notify', src,
        string.format("🧪 Traitement : +%d %s", cfg.process.output_amount, cfg.process.output_item),
        "success"
    )
    KT.Log(string.format("Joueur %s : %d %s → %d %s",
        src,
        cfg.process.input_amount,  cfg.process.input_item,
        cfg.process.output_amount, cfg.process.output_item
    ))
end)

-- ── Vente ────────────────────────────────────────────────────
RegisterNetEvent('kt_illegal:server:sellWeed', function(dealerLabel)
    local src        = source
    local cfg        = Config.Drugs["weed"]
    if not cfg or not cfg.enabled then return end

    local identifier = KT.GetIdentifier(src)
    local now        = os.time()

    -- Vérifier cooldown (cache mémoire)
    sellCooldowns[identifier]             = sellCooldowns[identifier] or {}
    local lastSell = sellCooldowns[identifier][dealerLabel] or 0

    if (now - lastSell) < cfg.sell.cooldown then
        local remaining = cfg.sell.cooldown - (now - lastSell)
        TriggerClientEvent('kt_illegal:client:notify', src,
            "Ce dealer n'est pas disponible. Attends " .. KT.FormatTime(remaining) .. ".",
            "warning"
        )
        return
    end

    -- Vérifier item
    local item = exports.kt_inventory:GetItem(src, cfg.sell.item, nil, true)
    if not item or item.count < 1 then
        TriggerClientEvent('kt_illegal:client:notify', src,
            "Tu n'as pas de " .. cfg.sell.item .. ".", "error")
        return
    end

    local amount = item.count
    local price  = KT.CalcPrice(cfg.sell.base_price, cfg.sell.fluctuation)
    local total  = amount * price

    exports.kt_inventory:RemoveItem(src, cfg.sell.item, amount)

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

    -- Màj cooldown mémoire
    sellCooldowns[identifier][dealerLabel] = now

    -- Persistance BDD (upsert)
    MySQL.query(
        [[INSERT INTO `kt_illegal_sell_cooldowns` (owner, drug, dealer_label, last_sell)
          VALUES (?, 'weed', ?, ?)
          ON DUPLICATE KEY UPDATE last_sell = VALUES(last_sell)]],
        { identifier, dealerLabel, now }
    )

    TriggerClientEvent('kt_illegal:client:notify', src,
        string.format("💰 Vendu %d x %s pour $%d", amount, cfg.sell.item, total),
        "success"
    )
    KT.Log(string.format("Joueur %s vendu %d weed pour $%d chez %s", src, amount, total, dealerLabel))
end)
