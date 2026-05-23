-- ─────────────────────────────────────────────────────────────
--  CLASSES — structures de données partagées
-- ─────────────────────────────────────────────────────────────

-- ── Classe Plant ─────────────────────────────────────────────
-- Représente un pot/plante en cours de culture
Plant = {}
Plant.__index = Plant

function Plant.New(data)
    local self = setmetatable({}, Plant)
    self.id          = data.id or nil          -- ID BDD
    self.drug        = data.drug or "weed"     -- type de drogue
    self.owner       = data.owner or nil       -- identifiant joueur
    self.coords      = data.coords             -- vector3
    self.heading     = data.heading or 0.0
    self.stage       = data.stage or 1         -- stade actuel (1-4)
    self.water_level = data.water_level or 100 -- % eau (0-100)
    self.has_lamp    = data.has_lamp or false  -- lampe UV active
    self.fertilized  = data.fertilized or false
    self.planted_at  = data.planted_at or os.time()
    self.last_watered = data.last_watered or os.time()
    self.stage_started = data.stage_started or os.time()
    self.prop_entity = nil                     -- entité GTA (client only)
    return self
end

function Plant:IsThirsty()
    local cfg = Config.Drugs[self.drug]
    if not cfg or not cfg.grow.water_required then return false end
    return (os.time() - self.last_watered) >= cfg.grow.water_interval
end

function Plant:GetGrowthProgress()
    local cfg = Config.Drugs[self.drug]
    if not cfg then return 0 end
    local time_per_stage = cfg.grow.time_per_stage

    -- Bonus lampe
    if self.has_lamp then
        time_per_stage = time_per_stage * (1 - cfg.grow.lamp_bonus)
    end
    -- Bonus engrais
    if self.fertilized then
        time_per_stage = time_per_stage * (1 - cfg.grow.fertilizer_bonus)
    end

    local elapsed = os.time() - self.stage_started
    return KT.Clamp(elapsed / time_per_stage, 0.0, 1.0)
end

function Plant:IsReadyToHarvest()
    return self.stage >= Config.Drugs[self.drug].grow.stages
        and self:GetGrowthProgress() >= 1.0
end

function Plant:Serialize()
    return {
        id            = self.id,
        drug          = self.drug,
        owner         = self.owner,
        coords        = { x = self.coords.x, y = self.coords.y, z = self.coords.z },
        heading       = self.heading,
        stage         = self.stage,
        water_level   = self.water_level,
        has_lamp      = self.has_lamp,
        fertilized    = self.fertilized,
        planted_at    = self.planted_at,
        last_watered  = self.last_watered,
        stage_started = self.stage_started,
    }
end

function Plant.Deserialize(data)
    data.coords = vector3(data.coords.x, data.coords.y, data.coords.z)
    return Plant.New(data)
end

-- ── Classe Lab ───────────────────────────────────────────────
-- Représente un laboratoire de traitement (futur)
Lab = {}
Lab.__index = Lab

function Lab.New(data)
    local self = setmetatable({}, Lab)
    self.id      = data.id or nil
    self.drug    = data.drug or "weed"
    self.owner   = data.owner or nil
    self.coords  = data.coords
    self.active  = data.active or false
    return self
end
