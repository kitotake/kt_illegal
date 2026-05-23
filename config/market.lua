-- ═══════════════════════════════════════════════════════════════
--  MARCHÉ NOIR — Configuration
-- ═══════════════════════════════════════════════════════════════

Config.Market = {

    -- ── Paramètres globaux ───────────────────────────────────
    enabled          = true,
    interaction_dist = 3.0,    -- distance pour interagir avec le dealer
    blip_dist        = 40.0,   -- distance à partir de laquelle le blip apparaît

    -- Toutes les X secondes, chaque dealer "digère" une partie
    -- de son stock → le prix remonte naturellement
    recovery_interval = 5 * 60,  -- 5 minutes
    recovery_rate     = 0.08,     -- récupère 8% de demande par tick

    -- ── Dealers ──────────────────────────────────────────────
    -- demand_current : stock de demande actuel (0.0 = saturé → prix min)
    --                                          (1.0 = vierge → prix max)
    -- demand_capacity : unités max absorbables avant saturation totale
    -- sell_items : liste des items acceptés par ce dealer
    dealers = {
        {
            id       = "dealer_south",
            label    = "Luiz",
            coords   = vector3(-1200.0, -1500.0, 4.0),
            heading  = 180.0,
            model    = "g_m_y_lost_01",   -- modèle de PNJ
            blip     = { sprite = 140, color = 2, scale = 0.7 },
            demand_capacity = 50,         -- absorbe max 50 unités avant saturation
            sell_items = {
                {
                    item       = "weed_packaged",
                    drug       = "weed",
                    base_price = 150,
                    min_price  = 40,      -- prix plancher (saturation totale)
                },
            },
        },
        {
            id       = "dealer_east",
            label    = "Marcus",
            coords   = vector3(300.0, -1900.0, 24.0),
            heading  = 90.0,
            model    = "g_m_y_ballaorig_01",
            blip     = { sprite = 140, color = 2, scale = 0.7 },
            demand_capacity = 35,
            sell_items = {
                {
                    item       = "weed_packaged",
                    drug       = "weed",
                    base_price = 160,     -- ce dealer paie légèrement mieux
                    min_price  = 50,
                },
            },
        },
        {
            id       = "dealer_north",
            label    = "Yuki",
            coords   = vector3(120.0, 550.0, 175.0),
            heading  = 270.0,
            model    = "g_f_y_ballas_01",
            blip     = { sprite = 140, color = 2, scale = 0.7 },
            demand_capacity = 60,
            sell_items = {
                {
                    item       = "weed_packaged",
                    drug       = "weed",
                    base_price = 140,
                    min_price  = 35,
                },
            },
        },
    },
}
