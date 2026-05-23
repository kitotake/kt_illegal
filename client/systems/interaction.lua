-- ─────────────────────────────────────────────────────────────
--  INTERACTIONS — actions joueur sur les plantes
-- ─────────────────────────────────────────────────────────────

-- ── Hint contextuel selon état plante ───────────────────────
function KT.GetPlantHint(plant)
    if plant:IsReadyToHarvest() then
        return "[E] Récolter"
    elseif plant:IsThirsty() then
        return "[E] Arroser la plante"
    else
        local progress = math.floor(plant:GetGrowthProgress() * 100)
        return string.format("🌱 %s — Stade %d | %d%%", plant.drug:upper(), plant.stage, progress)
    end
end

-- ── Dispatch interaction selon état ─────────────────────────
function KT.InteractWithPlant(plant)
    if plant:IsReadyToHarvest() then
        KT.Action_Harvest(plant)
    elseif plant:IsThirsty() then
        KT.Action_Water(plant)
    else
        KT.OpenPlantMenu(plant)
    end
end

-- ── Menu contextuel ──────────────────────────────────────────
function KT.OpenPlantMenu(plant)
    -- Utilise kt_lib context menu (adapter si besoin)
    local options = {
        {
            title    = "🌡 État de la plante",
            disabled = true,
            description = string.format(
                "Stade: %d/%d | Eau: %d%% | Lampe: %s",
                plant.stage,
                Config.Drugs[plant.drug].grow.stages,
                plant.water_level,
                plant.has_lamp and "✅" or "❌"
            ),
        },
        {
            title    = "💧 Arroser",
            onSelect = function() KT.Action_Water(plant) end,
        },
        {
            title    = "💡 Installer lampe UV",
            onSelect = function() KT.Action_PlaceLamp(plant) end,
        },
        {
            title    = "🧪 Ajouter engrais",
            onSelect = function() KT.Action_Fertilize(plant) end,
        },
        {
            title    = "🗑 Déterrer le pot",
            onSelect = function() KT.Action_Remove(plant) end,
        },
    }

    exports['kt_lib']:registerContext({
        id      = 'kt_plant_menu',
        title   = '🌿 ' .. Config.Drugs[plant.drug].label,
        options = options,
    })
    exports['kt_lib']:showContext('kt_plant_menu')
end

-- ── Action : Arroser ─────────────────────────────────────────
function KT.Action_Water(plant)
    -- Vérifier item eau
    -- TODO: check inventaire selon Config.Inventory

    Config.ProgressBar("Arrosage...", 3000, function(cancelled)
        if cancelled then return end
        TriggerServerEvent('kt_illegal:server:waterPlant', plant.id)
        Config.Notify("💧 Plante arrosée !", "success")
    end)
end

-- ── Action : Récolte ─────────────────────────────────────────
function KT.Action_Harvest(plant)
    local cfg = Config.Drugs[plant.drug]
    Config.ProgressBar("Récolte en cours...", cfg.harvest.duration, function(cancelled)
        if cancelled then return end
        TriggerServerEvent('kt_illegal:server:harvestPlant', plant.id)
    end)
end

-- ── Action : Installer lampe ─────────────────────────────────
function KT.Action_PlaceLamp(plant)
    if plant.has_lamp then
        Config.Notify("Une lampe est déjà installée.", "warning")
        return
    end
    -- TODO: check item lampe dans inventaire
    TriggerServerEvent('kt_illegal:server:placeLamp', plant.id)
    KT.SpawnLamp(plant)
    Config.Notify("💡 Lampe UV installée !", "success")
end

-- ── Action : Engrais ─────────────────────────────────────────
function KT.Action_Fertilize(plant)
    if plant.fertilized then
        Config.Notify("Déjà fertilisé.", "warning")
        return
    end
    TriggerServerEvent('kt_illegal:server:fertilizePlant', plant.id)
    Config.Notify("🧪 Engrais ajouté !", "success")
end

-- ── Action : Déterrer ────────────────────────────────────────
function KT.Action_Remove(plant)
    Config.ProgressBar("Déterrage...", 4000, function(cancelled)
        if cancelled then return end
        TriggerServerEvent('kt_illegal:server:removePlant', plant.id)
    end)
end
