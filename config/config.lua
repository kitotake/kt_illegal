Config = Config or {}

-- ─────────────────────────────────────────────
--  DEBUG
-- ─────────────────────────────────────────────
Config.Debug = true

-- ─────────────────────────────────────────────
--  FRAMEWORK / INVENTORY
-- ─────────────────────────────────────────────
Config.Framework = "union"      -- "union" | "qbcore" | "esx"
Config.Inventory = "kt_inventory" -- "kt_inventory" | "qb-inventory"

-- ─────────────────────────────────────────────
--  GÉNÉRAL
-- ─────────────────────────────────────────────
Config.Locale        = "fr"
Config.DrawDistance  = 10.0    -- distance pour afficher les interactions
Config.InteractKey   = 38      -- E
Config.AdminGroups   = { "admin", "superadmin" }

-- ─────────────────────────────────────────────
--  PROPS STREAM (noms des modèles 3D)
-- ─────────────────────────────────────────────
Config.Props = {
    -- Pots de culture
    pot_a = "bzzz_growing_freepot_a",
    pot_b = "bzzz_growing_freepot_b",
    pot_c = "bzzz_growing_freepot_c",
    pot_d = "bzzz_growing_freepot_d",

    -- Lampes UV
    lamp_white  = "bzzz_dream_of_lights_white",
    lamp_blue   = "bzzz_dream_of_lights_blue",
    lamp_green  = "bzzz_dream_of_lights_green",
    lamp_orange = "bzzz_dream_of_lights_orange",
    lamp_pink   = "bzzz_dream_of_lights_pink",
    lamp_purple = "bzzz_dream_of_lights_purple",
    lamp_red    = "bzzz_dream_of_lights_red",
    lamp_yellow = "bzzz_dream_of_lights_yellow",

    -- Lampes monde
    world_lamp_blue   = "bzzz_world_of_lamps_blue",
    world_lamp_green  = "bzzz_world_of_lamps_green",
    world_lamp_orange = "bzzz_world_of_lamps_orange",
    world_lamp_pink   = "bzzz_world_of_lamps_pink",
    world_lamp_purple = "bzzz_world_of_lamps_purple",
    world_lamp_red    = "bzzz_world_of_lamps_red",
    world_lamp_white  = "bzzz_world_of_lamps_white",
    world_lamp_yellow = "bzzz_world_of_lamps_yellow",
}

-- ─────────────────────────────────────────────
--  NOTIFICATIONS (adapter selon ton framework)
-- ─────────────────────────────────────────────
Config.Notify = function(msg, type)
    -- type: "success" | "error" | "info" | "warning"
    if Config.Framework == "qbcore" then
        exports['qb-core']:ShowNotify(msg, type)
    elseif Config.Framework == "esx" then
        exports['esx_notify']:Notify(type, 3000, msg)
    else
        -- Fallback natif FiveM
        SetNotificationTextEntry("STRING")
        AddTextComponentString(msg)
        DrawNotification(false, true)
    end
end

-- ─────────────────────────────────────────────
--  PROGRESS BAR (adapter selon ton framework)
-- ─────────────────────────────────────────────
Config.ProgressBar = function(label, duration, cb)
    -- Remplace par kt_lib, mythic_progbar, etc.
    -- Exemple minimal natif :
    exports['kt_lib']:progressBar({
        duration = duration,
        label    = label,
        useWhileDead = false,
        canCancel    = true,
        disable = { move = true, car = true, combat = true },
    }, cb)
end
