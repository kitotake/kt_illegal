-- ─────────────────────────────────────────────────────────────
--  CLIENT MAIN — point d'entrée
-- ─────────────────────────────────────────────────────────────

KT.Client = KT.Client or {}

-- Cache local des plantes visibles
KT.Client.Plants   = {}   -- { [id] = Plant }
KT.Client.NearPlant = nil -- plante la plus proche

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
        -- Spawner le prop en monde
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
    local plant = Plant.Deserialize(data)
    if KT.Client.Plants[plant.id] then
        -- Màj prop si changement de stade
        local oldStage = KT.Client.Plants[plant.id].stage
        KT.Client.Plants[plant.id] = plant
        if oldStage ~= plant.stage then
            KT.UpdatePlantProp(plant)
        end
    end
end)

-- ── Suppression d'une plante ─────────────────────────────────
RegisterNetEvent('kt_illegal:client:plantRemoved', function(id)
    if KT.Client.Plants[id] then
        KT.DeletePlantProp(KT.Client.Plants[id])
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
            -- Afficher le texte d'aide
            local hint = KT.GetPlantHint(nearest)
            KT.DrawText3D(nearest.coords, hint)

            -- Touche interaction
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
