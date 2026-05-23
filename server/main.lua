-- ─────────────────────────────────────────────────────────────
--  SERVER MAIN — point d'entrée serveur
-- ─────────────────────────────────────────────────────────────

KT.Server        = KT.Server or {}
KT.Server.Plants = {}

-- ── Chargement au démarrage ──────────────────────────────────
AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    KT.Log("Serveur démarré — chargement BDD")
    KT.DB_LoadAllPlants()
end)

-- ── Un joueur demande ses plantes ────────────────────────────
RegisterNetEvent('kt_illegal:server:requestPlants', function()
    local src    = source
    local plants = {}
    for _, plant in pairs(KT.Server.Plants) do
        table.insert(plants, plant:Serialize())
    end
    TriggerClientEvent('kt_illegal:client:loadPlants', src, plants)
end)

-- ── Planter un pot ───────────────────────────────────────────
RegisterNetEvent('kt_illegal:server:plantSeed', function(drug, coords, heading)
    local src = source
    local cfg = Config.Drugs[drug]
    if not cfg or not cfg.enabled then return end

    local identifier = KT.GetIdentifier(src)
    local count      = 0
    for _, p in pairs(KT.Server.Plants) do
        if p.owner == identifier and p.drug == drug then
            count = count + 1
        end
    end
    if count >= cfg.grow.max_per_player then
        TriggerClientEvent('kt_illegal:client:notify', src, "Tu as atteint la limite de pots.", "error")
        return
    end

    local plant = Plant.New({
        drug    = drug,
        owner   = identifier,
        coords  = vector3(coords.x, coords.y, coords.z),
        heading = heading,
    })

    KT.DB_InsertPlant(plant, function(id)
        plant.id = id
        KT.Server.Plants[id] = plant
        TriggerClientEvent('kt_illegal:client:plantAdded', -1, plant:Serialize())
    end)
end)

-- ── Arroser ──────────────────────────────────────────────────
RegisterNetEvent('kt_illegal:server:waterPlant', function(plantId)
    local src   = source
    local plant = KT.Server.Plants[plantId]
    if not plant then return end

    plant.water_level  = 100
    plant.last_watered = os.time()

    KT.DB_UpdatePlant(plant)
    TriggerClientEvent('kt_illegal:client:plantUpdated', -1, plant:Serialize())
end)

-- ── Installer lampe UV ───────────────────────────────────────
RegisterNetEvent('kt_illegal:server:placeLamp', function(plantId)
    local plant = KT.Server.Plants[plantId]
    if not plant or plant.has_lamp then return end

    plant.has_lamp = true
    KT.DB_UpdatePlant(plant)
    TriggerClientEvent('kt_illegal:client:plantUpdated', -1, plant:Serialize())
end)

-- ── Fertiliser ───────────────────────────────────────────────
RegisterNetEvent('kt_illegal:server:fertilizePlant', function(plantId)
    local plant = KT.Server.Plants[plantId]
    if not plant or plant.fertilized then return end

    plant.fertilized = true
    KT.DB_UpdatePlant(plant)
    TriggerClientEvent('kt_illegal:client:plantUpdated', -1, plant:Serialize())
end)

-- ── Récolter ─────────────────────────────────────────────────
RegisterNetEvent('kt_illegal:server:harvestPlant', function(plantId)
    local src   = source
    local plant = KT.Server.Plants[plantId]
    if not plant or not plant:IsReadyToHarvest() then return end

    local cfg   = Config.Drugs[plant.drug]
    local yield = KT.RandBetween(cfg.harvest.min_yield, cfg.harvest.max_yield)

    KT.GiveItem(src, cfg.items.raw, yield)
    TriggerClientEvent('kt_illegal:client:notify', src,
        string.format("🌿 Récolte : %d %s", yield, cfg.items.raw), "success")

    KT.DB_DeletePlant(plantId)
    KT.Server.Plants[plantId] = nil
    TriggerClientEvent('kt_illegal:client:plantRemoved', -1, plantId)
end)

-- ── Déterrer ─────────────────────────────────────────────────
RegisterNetEvent('kt_illegal:server:removePlant', function(plantId)
    local plant = KT.Server.Plants[plantId]
    if not plant then return end

    KT.DB_DeletePlant(plantId)
    KT.Server.Plants[plantId] = nil
    TriggerClientEvent('kt_illegal:client:plantRemoved', -1, plantId)
end)

-- ── Tick croissance (toutes les minutes) ─────────────────────
CreateThread(function()
    while true do
        Wait(60000)

        -- FIX: on collecte d'abord les ids à traiter pour éviter
        -- de modifier la table pendant qu'on itère dessus.
        local toProcess = {}
        for id, plant in pairs(KT.Server.Plants) do
            toProcess[#toProcess + 1] = id
        end

        for _, id in ipairs(toProcess) do
            local plant = KT.Server.Plants[id]
            -- La plante peut avoir été supprimée pendant ce tick
            if not plant then goto continue end

            local cfg = Config.Drugs[plant.drug]
            if not cfg or not cfg.enabled then goto continue end

            local dirty = false  -- FIX: flag pour savoir si on doit persister

            -- Diminuer eau si nécessaire (AVANT le check de mort)
            if cfg.grow.water_required then
                plant.water_level = KT.Clamp(plant.water_level - 5, 0, 100)
                dirty = true

                if plant.water_level <= 0 then
                    KT.Log("Plante #" .. id .. " morte (déshydratation)")
                    -- FIX: supprimer d'abord, PUIS goto pour éviter
                    -- tout accès ultérieur à cette plante dans ce tick.
                    KT.DB_DeletePlant(id)
                    KT.Server.Plants[id] = nil
                    TriggerClientEvent('kt_illegal:client:plantRemoved', -1, id)
                    goto continue
                end
            end

            -- Avancer le stade si la progression est complète
            if plant:GetGrowthProgress() >= 1.0 and plant.stage < cfg.grow.stages then
                plant.stage         = plant.stage + 1
                plant.stage_started = os.time()
                dirty = true
                TriggerClientEvent('kt_illegal:client:plantUpdated', -1, plant:Serialize())
                KT.Log("Plante #" .. id .. " → stade " .. plant.stage)
            end

            -- FIX: persister le water_level même sans changement de stade
            if dirty then
                KT.DB_UpdatePlant(plant)
            end

            ::continue::
        end
    end
end)

-- ── Helper : identifier joueur ───────────────────────────────
function KT.GetIdentifier(src)
    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        if string.sub(id, 1, 7) == "license" then return id end
    end
    return tostring(src)
end

-- ── Helper : donner item ─────────────────────────────────────
function KT.GiveItem(src, item, amount)
    if Config.Inventory == "kt_inventory" then
        exports.kt_inventory:AddItem(src, item, amount)
    else
        KT.Log("GiveItem: inventory non configuré pour " .. Config.Inventory, "WARN")
    end
end
