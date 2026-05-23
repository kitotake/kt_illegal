-- ═══════════════════════════════════════════════════════════════
--  ÉVÉNEMENTS ALÉATOIRES — Serveur
--  Deal urgent : x2 prix chez un dealer aléatoire pendant 10 min
-- ═══════════════════════════════════════════════════════════════

KT.Events = KT.Events or {}
KT.Events.ActiveDeal = nil  -- { dealer_id, ends_at }

-- ── Démarrer un deal urgent ───────────────────────────────────
function KT.Events.StartUrgentDeal()
    local cfg = Config.Events.urgent_deal
    if not cfg or not cfg.enabled then return end
    if not Config.Market or not Config.Market.dealers then return end

    -- Choisir un dealer aléatoire parmi ceux disponibles
    local dealers = Config.Market.dealers
    local dealer  = dealers[math.random(#dealers)]

    KT.Events.ActiveDeal = {
        dealer_id = dealer.id,
        ends_at   = os.time() + cfg.duration,
        mult      = cfg.price_mult,
    }

    -- Notifier tous les joueurs
    TriggerClientEvent('kt_illegal:client:urgentDealStart', -1, {
        dealer_id    = dealer.id,
        dealer_label = dealer.label,
        ends_at      = KT.Events.ActiveDeal.ends_at,
        mult         = cfg.price_mult,
        duration     = cfg.duration,
    })

    KT.Log(string.format("[events] Deal urgent démarré chez %s (x%.1f) — %d sec",
        dealer.label, cfg.price_mult, cfg.duration))

    -- Fin automatique après la durée
    SetTimeout(cfg.duration * 1000, function()
        KT.Events.ActiveDeal = nil
        TriggerClientEvent('kt_illegal:client:urgentDealEnd', -1, dealer.id)
        KT.Log("[events] Deal urgent terminé chez " .. dealer.label)
    end)
end

-- ── Tick : déclencher le prochain deal ───────────────────────
CreateThread(function()
    if not Config.Events or not Config.Events.enabled then return end
    local cfg = Config.Events.urgent_deal
    if not cfg or not cfg.enabled then return end

    while true do
        -- Attente aléatoire entre min et max interval
        local wait = KT.RandBetween(cfg.min_interval, cfg.max_interval)
        KT.Log(string.format("[events] Prochain deal urgent dans %s", KT.FormatTime(wait)))
        Wait(wait * 1000)
        KT.Events.StartUrgentDeal()
    end
end)

-- ── Commande admin pour déclencher manuellement ──────────────
RegisterCommand('urgentdeal', function(source, args)
    local src = source
    -- Vérifier les droits admin (src == 0 = console serveur)
    if src ~= 0 then
        local isAdmin = false
        for _, group in ipairs(Config.AdminGroups) do
            if IsPlayerAceAllowed(tostring(src), "command." .. group) then
                isAdmin = true
                break
            end
        end
        if not isAdmin then
            TriggerClientEvent('kt_illegal:client:notify', src,
                "Accès refusé.", "error")
            return
        end
    end

    if KT.Events.ActiveDeal then
        print("[kt_illegal] Un deal urgent est déjà actif.")
        return
    end

    KT.Events.StartUrgentDeal()
    print("[kt_illegal] Deal urgent déclenché manuellement.")
end, true)

-- ── Répondre à un client qui se connecte en cours d'event ────
RegisterNetEvent('kt_illegal:server:requestEventState', function()
    local src = source
    if KT.Events.ActiveDeal then
        -- Retrouver le label du dealer
        local dealerLabel = "?"
        for _, d in ipairs(Config.Market.dealers) do
            if d.id == KT.Events.ActiveDeal.dealer_id then
                dealerLabel = d.label
                break
            end
        end
        TriggerClientEvent('kt_illegal:client:urgentDealStart', src, {
            dealer_id    = KT.Events.ActiveDeal.dealer_id,
            dealer_label = dealerLabel,
            ends_at      = KT.Events.ActiveDeal.ends_at,
            mult         = KT.Events.ActiveDeal.mult,
            duration     = nil,  -- pas de re-timer côté client
        })
    end
end)

-- ── Hook : multiplier le prix lors d'un deal urgent ──────────
-- Appelé depuis market_server.lua via KT.Events.GetPriceMultiplier
function KT.Events.GetPriceMultiplier(dealerId)
    if not KT.Events.ActiveDeal then return 1.0 end
    if KT.Events.ActiveDeal.dealer_id ~= dealerId then return 1.0 end
    if os.time() > KT.Events.ActiveDeal.ends_at then
        KT.Events.ActiveDeal = nil
        return 1.0
    end
    return KT.Events.ActiveDeal.mult
end
