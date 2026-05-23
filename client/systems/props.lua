-- ─────────────────────────────────────────────────────────────
--  PROPS — spawn / update / delete des entités GTA
-- ─────────────────────────────────────────────────────────────

-- ── Charger un modèle proprement ────────────────────────────
function KT.LoadModel(model)
    local hash = type(model) == "number" and model or GetHashKey(model)
    if not IsModelValid(hash) then
        KT.Log("Modèle invalide: " .. tostring(model), "WARN")
        return nil
    end
    RequestModel(hash)
    local timeout = 0
    while not HasModelLoaded(hash) do
        Wait(100)
        timeout = timeout + 100
        if timeout > 5000 then
            KT.Log("Timeout chargement modèle: " .. tostring(model), "ERROR")
            return nil
        end
    end
    return hash
end

-- ── Spawner le prop d'une plante ────────────────────────────
function KT.SpawnPlantProp(plant)
    local cfg   = Config.Drugs[plant.drug]
    if not cfg then return end

    local props = cfg.grow.props
    local stage = KT.Clamp(plant.stage, 1, #props)
    local model = props[stage]

    local hash = KT.LoadModel(model)
    if not hash then return end

    local obj = CreateObject(
        hash,
        plant.coords.x, plant.coords.y, plant.coords.z,
        true, true, false
    )
    SetEntityHeading(obj, plant.heading)
    PlaceObjectOnGroundProperly(obj)
    FreezeEntityPosition(obj, true)
    SetEntityAsMissionEntity(obj, true, true)
    SetModelAsNoLongerNeeded(hash)

    plant.prop_entity = obj
    KT.Log("Prop spawné: " .. model .. " (stade " .. stage .. ")")
end

-- ── Mettre à jour le prop (changement de stade) ──────────────
function KT.UpdatePlantProp(plant)
    KT.DeletePlantProp(plant)
    KT.SpawnPlantProp(plant)
end

-- ── Supprimer le prop d'une plante ──────────────────────────
function KT.DeletePlantProp(plant)
    if plant.prop_entity and DoesEntityExist(plant.prop_entity) then
        DeleteObject(plant.prop_entity)
        plant.prop_entity = nil
    end
end

-- ── Spawner une lampe UV ─────────────────────────────────────
function KT.SpawnLamp(plant, lampModel)
    lampModel = lampModel or Config.Props.lamp_white
    local offset = vector3(plant.coords.x, plant.coords.y, plant.coords.z + 1.2)

    local hash = KT.LoadModel(lampModel)
    if not hash then return end

    local obj = CreateObject(hash, offset.x, offset.y, offset.z, true, true, false)
    SetEntityHeading(obj, plant.heading)
    FreezeEntityPosition(obj, true)
    SetEntityAsMissionEntity(obj, true, true)
    SetModelAsNoLongerNeeded(hash)

    plant.lamp_entity = obj
    KT.Log("Lampe UV spawnée: " .. lampModel)
end

-- ── Supprimer la lampe UV ────────────────────────────────────
function KT.DeleteLamp(plant)
    if plant.lamp_entity and DoesEntityExist(plant.lamp_entity) then
        DeleteObject(plant.lamp_entity)
        plant.lamp_entity = nil
    end
end
