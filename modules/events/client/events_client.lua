-- ═══════════════════════════════════════════════════════════════
--  ÉVÉNEMENTS ALÉATOIRES — Client
--  Affiche la notification deal urgent + blip clignotant
-- ═══════════════════════════════════════════════════════════════

KT.Events        = KT.Events or {}
KT.Events.Active = nil   -- { dealer_id, ends_at, mult }
KT.Events.Blip   = nil   -- blip spécial du dealer actif

-- ── Demander l'état au serveur à la connexion ─────────────────
AddEventHandler('onClientResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    TriggerServerEvent('kt_illegal:server:requestEventState')
end)

-- ── Réception : deal urgent démarré ──────────────────────────
RegisterNetEvent('kt_illegal:client:urgentDealStart', function(data)
    KT.Events.Active = {
        dealer_id = data.dealer_id,
        ends_at   = data.ends_at,
        mult      = data.mult,
    }

    local multTxt    = string.format("x%.0f", data.mult)
    local remaining  = data.ends_at - os.time()
    local timeTxt    = KT.FormatTime(remaining)

    -- Notification
    Config.Notify(
        string.format("🚨 DEAL URGENT — %s paie %s pendant %s !",
            data.dealer_label, multTxt, timeTxt),
        "info"
    )

    -- Créer un blip spécial clignotant par-dessus le blip normal
    KT.Events.SpawnUrgentBlip(data.dealer_id, data.dealer_label)

    -- Timer de compte à rebours côté client (si durée connue)
    if data.duration then
        KT.Events.StartCountdown(data.dealer_id, data.dealer_label, data.duration)
    end
end)

-- ── Réception : deal urgent terminé ──────────────────────────
RegisterNetEvent('kt_illegal:client:urgentDealEnd', function(dealerId)
    KT.Events.Active = nil
    KT.Events.RemoveUrgentBlip()
    Config.Notify("⏰ Le deal urgent est terminé.", "warning")
end)

-- ── Créer le blip spécial ─────────────────────────────────────
function KT.Events.SpawnUrgentBlip(dealerId, dealerLabel)
    KT.Events.RemoveUrgentBlip()

    -- Trouver les coords du dealer
    local coords = nil
    for _, d in ipairs(Config.Market.dealers) do
        if d.id == dealerId then
            coords = d.coords
            break
        end
    end
    if not coords then return end

    local blipCfg = Config.Events.urgent_deal
    local blip    = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, 140)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, blipCfg.blip_scale or 1.2)
    SetBlipColour(blip, blipCfg.blip_color or 1)  -- rouge
    SetBlipAsShortRange(blip, false)               -- visible partout
    ShowHeadingIndicatorOnBlip(blip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("🚨 DEAL URGENT — " .. dealerLabel)
    EndTextCommandSetBlipName(blip)

    KT.Events.Blip = blip
end

-- ── Supprimer le blip spécial ─────────────────────────────────
function KT.Events.RemoveUrgentBlip()
    if KT.Events.Blip and DoesBlipExist(KT.Events.Blip) then
        RemoveBlip(KT.Events.Blip)
        KT.Events.Blip = nil
    end
end

-- ── Compte à rebours affiché en texte 3D ─────────────────────
function KT.Events.StartCountdown(dealerId, dealerLabel, duration)
    CreateThread(function()
        local endTime = GetGameTimer() + duration * 1000

        while KT.Events.Active and KT.Events.Active.dealer_id == dealerId do
            local remaining = math.max(0, math.floor((endTime - GetGameTimer()) / 1000))
            if remaining <= 0 then break end

            -- Afficher le compte à rebours au-dessus du blip si proche
            for _, d in ipairs(Config.Market.dealers) do
                if d.id == dealerId then
                    local ped  = PlayerPedId()
                    local pos  = GetEntityCoords(ped)
                    local dist = KT.GetDistance(pos, d.coords)
                    if dist < Config.Market.blip_dist then
                        KT.DrawText3D(d.coords,
                            string.format("🚨 DEAL URGENT x%.0f — %s restantes",
                                KT.Events.Active.mult,
                                KT.FormatTime(remaining))
                        )
                    end
                    break
                end
            end

            Wait(1000)
        end
    end)
end

-- ── Hook : retourner le multiplicateur actif ──────────────────
-- Appelé depuis market_client.lua pour afficher le bon prix
function KT.Events.GetPriceMultiplier(dealerId)
    if not KT.Events.Active then return 1.0 end
    if KT.Events.Active.dealer_id ~= dealerId then return 1.0 end
    if os.time() > KT.Events.Active.ends_at then
        KT.Events.Active = nil
        KT.Events.RemoveUrgentBlip()
        return 1.0
    end
    return KT.Events.Active.mult
end
