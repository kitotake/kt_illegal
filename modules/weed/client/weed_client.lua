-- ─────────────────────────────────────────────────────────────
--  MODULE WEED — Client
-- ─────────────────────────────────────────────────────────────

-- ── Commande pour planter un pot ─────────────────────────────
RegisterCommand('plantweed', function()
    local ped     = PlayerPedId()
    local coords  = GetOffsetFromEntityInWorldCoords(ped, 0.0, 1.0, 0.0)
    local heading = GetEntityHeading(ped)

    Config.ProgressBar("Plantation...", 5000, function(cancelled)
        if cancelled then return end
        TriggerServerEvent('kt_illegal:server:plantSeed', 'weed',
            { x = coords.x, y = coords.y, z = coords.z },
            heading
        )
    end)
end, false)

-- ── Commande traitement (lab) ─────────────────────────────────
RegisterCommand('processweed', function()
    local cfg = Config.Drugs["weed"]
    if not cfg or not cfg.enabled then return end

    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local loc = cfg.process.location

    if KT.GetDistance(pos, loc) > 5.0 then
        Config.Notify("Tu n'es pas au bon endroit.", "error")
        return
    end

    Config.ProgressBar("Traitement en cours...", cfg.process.duration, function(cancelled)
        if cancelled then return end
        TriggerServerEvent('kt_illegal:server:processWeed')
    end)
end, false)

-- ── Commande vente ────────────────────────────────────────────
RegisterCommand('sellweed', function()
    local cfg = Config.Drugs["weed"]
    if not cfg or not cfg.enabled then return end

    local ped     = PlayerPedId()
    local pos     = GetEntityCoords(ped)
    local nearest = nil
    local nearDist = 10.0

    -- FIX: nil-check sur sell.locations avant la boucle
    if not cfg.sell or not cfg.sell.locations then
        Config.Notify("Aucun dealer configuré.", "error")
        return
    end

    for _, loc in ipairs(cfg.sell.locations) do
        local dist = KT.GetDistance(pos, loc.coords)
        if dist < nearDist then
            nearest  = loc
            nearDist = dist
        end
    end

    if not nearest then
        Config.Notify("Aucun dealer à proximité.", "error")
        return
    end

    TriggerServerEvent('kt_illegal:server:sellWeed', nearest.label)
end, false)

-- ── Blips des points de vente ─────────────────────────────────
CreateThread(function()
    local cfg = Config.Drugs["weed"]
    -- FIX: vérifier aussi cfg.sell et cfg.sell.locations avant la boucle
    if not cfg or not cfg.enabled then return end
    if not cfg.sell or not cfg.sell.locations then return end

    for _, loc in ipairs(cfg.sell.locations) do
        local blip = AddBlipForCoord(loc.coords.x, loc.coords.y, loc.coords.z)
        SetBlipSprite(blip, 140)
        SetBlipDisplay(blip, 4)
        SetBlipScale(blip, 0.7)
        SetBlipColour(blip, 2)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString("💊 " .. loc.label)
        EndTextCommandSetBlipName(blip)
    end
end)
