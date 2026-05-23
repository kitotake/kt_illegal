-- ─────────────────────────────────────────────────────────────
--  DATABASE — opérations oxmysql
-- ─────────────────────────────────────────────────────────────

-- ── Créer la table si elle n'existe pas ─────────────────────
CreateThread(function()
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS `kt_illegal_plants` (
            `id`            INT AUTO_INCREMENT PRIMARY KEY,
            `drug`          VARCHAR(32) NOT NULL,
            `owner`         VARCHAR(64) NOT NULL,
            `coords_x`      FLOAT NOT NULL,
            `coords_y`      FLOAT NOT NULL,
            `coords_z`      FLOAT NOT NULL,
            `heading`       FLOAT DEFAULT 0,
            `stage`         TINYINT DEFAULT 1,
            `water_level`   TINYINT DEFAULT 100,
            `has_lamp`      TINYINT(1) DEFAULT 0,
            `fertilized`    TINYINT(1) DEFAULT 0,
            `planted_at`    BIGINT NOT NULL,
            `last_watered`  BIGINT NOT NULL,
            `stage_started` BIGINT NOT NULL
        )
    ]])
    KT.Log("Table kt_illegal_plants prête")
end)

-- ── Charger toutes les plantes au démarrage ──────────────────
function KT.DB_LoadAllPlants()
    MySQL.query('SELECT * FROM `kt_illegal_plants`', {}, function(rows)
        if not rows then
            KT.Log("Aucun résultat BDD (table vide ou erreur)", "WARN")
            return
        end

        -- FIX: #rows retourne toujours 0 sur les résultats oxmysql
        -- (table indexée par entiers mais pas séquentielle).
        -- On utilise un compteur manuel dans la boucle.
        local count = 0
        for _, row in ipairs(rows) do
            local plant = Plant.New({
                id            = row.id,
                drug          = row.drug,
                owner         = row.owner,
                coords        = vector3(row.coords_x, row.coords_y, row.coords_z),
                heading       = row.heading,
                stage         = row.stage,
                water_level   = row.water_level,
                has_lamp      = row.has_lamp == 1,
                fertilized    = row.fertilized == 1,
                planted_at    = row.planted_at,
                last_watered  = row.last_watered,
                stage_started = row.stage_started,
            })
            KT.Server.Plants[plant.id] = plant
            count = count + 1
        end
        KT.Log(string.format("%d plantes chargées depuis la BDD", count))
    end)
end

-- ── Insérer une nouvelle plante ──────────────────────────────
function KT.DB_InsertPlant(plant, cb)
    MySQL.insert(
        [[INSERT INTO `kt_illegal_plants`
            (drug, owner, coords_x, coords_y, coords_z, heading,
             stage, water_level, has_lamp, fertilized,
             planted_at, last_watered, stage_started)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)]],
        {
            plant.drug,
            plant.owner,
            plant.coords.x, plant.coords.y, plant.coords.z,
            plant.heading,
            plant.stage,
            plant.water_level,
            plant.has_lamp and 1 or 0,
            plant.fertilized and 1 or 0,
            plant.planted_at,
            plant.last_watered,
            plant.stage_started,
        },
        function(id)
            if cb then cb(id) end
        end
    )
end

-- ── Mettre à jour une plante ─────────────────────────────────
function KT.DB_UpdatePlant(plant)
    MySQL.update(
        [[UPDATE `kt_illegal_plants` SET
            stage         = ?,
            water_level   = ?,
            has_lamp      = ?,
            fertilized    = ?,
            last_watered  = ?,
            stage_started = ?
          WHERE id = ?]],
        {
            plant.stage,
            plant.water_level,
            plant.has_lamp and 1 or 0,
            plant.fertilized and 1 or 0,
            plant.last_watered,
            plant.stage_started,
            plant.id,
        }
    )
end

-- ── Supprimer une plante ─────────────────────────────────────
function KT.DB_DeletePlant(id)
    MySQL.query('DELETE FROM `kt_illegal_plants` WHERE id = ?', { id })
end
