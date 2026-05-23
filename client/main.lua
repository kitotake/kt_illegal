-- ─────────────────────────────────────────────────────────────
--  CLIENT MAIN — point d'entrée
-- ─────────────────────────────────────────────────────────────

KT.Client = KT.Client or {}
KT.Client.Plants    = {}
KT.Client.NearPlant = nil

-- ── Init ─────────────────────────────────────────────────────
AddEventHandler('onClientResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    KT.Log("Client démarré")
    TriggerServerEvent('kt_illegal:server:requestPlants')
end)

-- ── Réception liste plantes depuis serveur ───────────────────
RegisterNetEvent('kt_illegal:client:loadPlants', function(plantsData)
    KT.Log("Réception de " .. #plantsData .. " plantes")
    for _, data in ipairs(plantsData) do
        local plant = Plant.Deserialize(data)
        KT.Client.Plants[plant.id] = plant
        KT.SpawnPlantProp(plant)
    end
end)

-- ── Ajout d'une nouvelle plante (confirmation serveur) ───────
RegisterNetEvent('kt_illegal:client:plantAdded', function(data)
    local plant = Plant.Deserialize(data)
    KT.Client.Plants[plant.id] = plant
    KT.SpawnPlantProp(plant)
    Config.Notify("🌱 Pot planté !", "success")
end)

-- ── Mise à jour d'une plante ─────────────────────────────────
RegisterNetEvent('kt_illegal:client:plantUpdated', function(data)
    local existing = KT.Client.Plants[data.id]
    local newPlant = Plant.Deserialize(data)

    if existing then
        -- FIX: transférer les entités GTA vers le nouvel objet
        -- AVANT de remplacer la référence, pour ne pas les perdre.
        newPlant.prop_entity = existing.prop_entity
        newPlant.lamp_entity = existing.lamp_entity

        local oldStage   = existing.stage
        local hadLamp    = existing.has_lamp
        KT.Client.Plants[newPlant.id] = newPlant

        -- Mettre à jour le prop si le stade a changé
        if oldStage ~= newPlant.stage then
            KT.UpdatePlantProp(newPlant)
        end

        -- FIX: spawner la lampe ici (réponse serveur confirmée)
        -- plutôt que de le faire optimistement côté client
        if not hadLamp and newPlant.has_lamp then
            KT.SpawnLamp(newPlant)
        end
    else
        -- Plante inconnue localement (autre joueur l'a planté pendant qu'on était là)
        KT.Client.Plants[newPlant.id] = newPlant
        KT.SpawnPlantProp(newPlant)
        if newPlant.has_lamp then
            KT.SpawnLamp(newPlant)
        end
    end
end)

-- ── Suppression d'une plante ─────────────────────────────────
RegisterNetEvent('kt_illegal:client:plantRemoved', function(id)
    local plant = KT.Client.Plants[id]
    if plant then
        KT.DeletePlantProp(plant)
        KT.DeleteLamp(plant)
        KT.Client.Plants[id] = nil
    end
end)

-- ── Boucle principale : détection proximité + interaction ────
CreateThread(function()
    while true do
        local sleep = 1000
        local ped   = PlayerPedId()
        local pos   = GetEntityCoords(ped)
        local nearest, nearestDist = nil, Config.DrawDistance

        for id, plant in pairs(KT.Client.Plants) do
            local dist = KT.GetDistance(pos, plant.coords)
            if dist < nearestDist then
                nearest     = plant
                nearestDist = dist
            end
        end

        KT.Client.NearPlant = nearest

        if nearest then
            sleep = 0
            local hint = KT.GetPlantHint(nearest)
            KT.DrawText3D(nearest.coords, hint)

            if IsControlJustPressed(0, Config.InteractKey) then
                KT.InteractWithPlant(nearest)
            end
        end

        Wait(sleep)
    end
end)

-- ── Texte 3D flottant ────────────────────────────────────────
function KT.DrawText3D(coords, text)
    local onScreen, sx, sy = World3dToScreen2d(coords.x, coords.y, coords.z + 0.5)
    if not onScreen then return end

    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    SetTextEntry("STRING")
    SetTextCentre(true)
    AddTextComponentString(text)
    DrawText(sx, sy)

    local factor = (string.len(text)) / 370
    DrawRect(sx, sy + 0.0125, 0.015 + factor, 0.03, 0, 0, 0, 75)
end
