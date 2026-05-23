-- ═══════════════════════════════════════════════════════════════
--  CROISEMENT DE GRAINES — Configuration
--  Recette fixe : graine_input + ingredient → graine_output
--
--  ⚠️  PLACEHOLDER — remplace les variétés par les tiennes !
--  Tu m'as dit que tu les donneras plus tard.
--  Structure à respecter pour chaque recette :
--    input_seed   : item de la graine de base
--    ingredient   : item du réactif (acide, engrais spécial, etc.)
--    output_seed  : item de la graine obtenue
--    output_label : nom affiché dans le menu
--    chance       : probabilité de succès (0.0 à 1.0)
--    duration     : durée de la progress bar en ms
-- ═══════════════════════════════════════════════════════════════

Config.Breeding = {

    enabled = true,

    -- Durée par défaut si non définie sur la recette
    default_duration = 8000,

    -- ── Recettes ─────────────────────────────────────────────
    -- Exemple : weed_seed + acid_bottle → weed_seed_a1
    -- Remplace les items selon ton inventaire
    recipes = {

        -- ── Variété A1 ──────────────────────────────────────
        {
            id           = "recipe_weed_a1",
            input_seed   = "weed_seed",        -- graine de base
            ingredient   = "acid_bottle",      -- ingrédient réactif
            output_seed  = "weed_seed_a1",     -- graine hybride obtenue
            output_label = "Variété A1",
            chance       = 0.80,               -- 80% de succès
            duration     = 8000,
            description  = "Croisement acide — pousse 20% plus vite",
        },

        -- ── Variété B ────────────────────────────────────────
        {
            id           = "recipe_weed_b",
            input_seed   = "weed_seed",
            ingredient   = "special_fertilizer", -- autre ingrédient
            output_seed  = "weed_seed_b",
            output_label = "Variété B",
            chance       = 0.65,               -- 65% de succès
            duration     = 10000,
            description  = "Rendement +40% à la récolte",
        },

        -- ── Variété C (rare) ─────────────────────────────────
        {
            id           = "recipe_weed_c",
            input_seed   = "weed_seed_a1",     -- nécessite déjà un hybride
            ingredient   = "chemical_x",       -- ingrédient rare
            output_seed  = "weed_seed_c",
            output_label = "Variété C (rare)",
            chance       = 0.40,               -- 40% — difficile
            duration     = 15000,
            description  = "Prix de vente x2, pousse lentement",
        },

        -- ── AJOUTE TES VARIÉTÉS ICI ──────────────────────────
        -- {
        --     id           = "recipe_...",
        --     input_seed   = "...",
        --     ingredient   = "...",
        --     output_seed  = "...",
        --     output_label = "...",
        --     chance       = 0.xx,
        --     duration     = 8000,
        --     description  = "...",
        -- },
    },

    -- ── Effets par variété (bonus de culture) ────────────────
    -- Appliqués dans Plant:GetGrowthProgress() si tu veux les activer
    -- Clé = output_seed item name
    variety_bonuses = {
        ["weed_seed_a1"] = {
            speed_bonus   = 0.20,   -- +20% vitesse de croissance
            yield_bonus   = 0.0,
            price_bonus   = 0.0,
        },
        ["weed_seed_b"] = {
            speed_bonus   = 0.0,
            yield_bonus   = 0.40,   -- +40% quantité récoltée
            price_bonus   = 0.0,
        },
        ["weed_seed_c"] = {
            speed_bonus   = -0.20,  -- -20% vitesse (pousse lentement)
            yield_bonus   = 0.0,
            price_bonus   = 1.0,    -- prix x2 (doublé)
        },
    },
}
