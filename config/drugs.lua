Config.Drugs = {}

-- ═══════════════════════════════════════════════════════════════
--  CANNABIS
-- ═══════════════════════════════════════════════════════════════
Config.Drugs["weed"] = {
    enabled = true,
    label   = "Cannabis",

    -- ── Items (doit correspondre à tes items kt_inventory) ──────
    items = {
        seed       = "weed_seed",       -- graine
        raw        = "weed_raw",        -- récolte brute
        packaged   = "weed_packaged",   -- emballé
        fertilizer = "fertilizer",      -- engrais (optionnel)
        water      = "water_bottle",    -- eau
    },

    -- ── Culture ─────────────────────────────────────────────────
    grow = {
        stages        = 4,             -- nombre de stades de croissance
        time_per_stage = 15 * 60,      -- secondes par stade (15 min)
        water_required = true,         -- nécessite arrosage
        water_interval = 10 * 60,      -- toutes les 10 min
        lamp_required  = false,        -- lampe UV obligatoire ?
        lamp_bonus     = 0.25,         -- bonus vitesse si lampe présente (25%)
        fertilizer_bonus = 0.10,       -- bonus si fertilisant utilisé

        -- Props selon stade (index 1 = stade 1)
        props = {
            "bzzz_growing_freepot_a",
            "bzzz_growing_freepot_b",
            "bzzz_growing_freepot_c",
            "bzzz_growing_freepot_d",
        },

        pot_model = "bzzz_growing_freepot_a",  -- modèle initial du pot
        max_per_player = 10,                   -- pots max par joueur
    },

    -- ── Récolte ─────────────────────────────────────────────────
    harvest = {
        min_yield    = 2,    -- récolte min (items)
        max_yield    = 5,    -- récolte max
        skill_factor = true, -- futur: bonus selon compétence joueur
        duration     = 5000, -- ms (progress bar)
    },

    -- ── Traitement ───────────────────────────────────────────────
    process = {
        input_item   = "weed_raw",
        input_amount = 3,
        output_item  = "weed_packaged",
        output_amount = 1,
        duration     = 8000,
        location     = vector3(0, 0, 0), -- à définir selon ta map
    },

    -- ── Vente ────────────────────────────────────────────────────
    sell = {
        item        = "weed_packaged",
        base_price  = 150,     -- $ par unité
        fluctuation = 0.20,    -- ±20% variation de prix
        locations   = {
            -- Exemple de points de vente (à adapter à ta map)
            { coords = vector3(-1200.0, -1500.0, 4.0), label = "Dealer South" },
            { coords = vector3(300.0,   -1900.0, 24.0), label = "Dealer East"  },
        },
        cooldown    = 30 * 60, -- 30 min entre ventes au même dealer
    },
}

-- ═══════════════════════════════════════════════════════════════
--  COCAINE (template vide — à remplir plus tard)
-- ═══════════════════════════════════════════════════════════════
Config.Drugs["coke"] = {
    enabled = false,
    label   = "Cocaine",
    items   = {},
    grow    = {},
    harvest = {},
    process = {},
    sell    = {},
}

-- ═══════════════════════════════════════════════════════════════
--  METH (template vide — à remplir plus tard)
-- ═══════════════════════════════════════════════════════════════
Config.Drugs["meth"] = {
    enabled = false,
    label   = "Meth",
    items   = {},
    grow    = {},
    harvest = {},
    process = {},
    sell    = {},
}
