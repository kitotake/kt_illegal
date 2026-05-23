-- ═══════════════════════════════════════════════════════════════
--  ÉVÉNEMENTS ALÉATOIRES — Configuration
-- ═══════════════════════════════════════════════════════════════

Config.Events = {

    enabled = true,

    -- ── Deal Urgent ──────────────────────────────────────────
    urgent_deal = {
        enabled      = true,
        min_interval = 30 * 60,   -- 30 min minimum entre deux événements
        max_interval = 60 * 60,   -- 60 min maximum
        duration     = 10 * 60,   -- l'événement dure 10 min
        price_mult   = 2.0,       -- x2 le prix de vente

        -- Notification broadcast à tous les joueurs
        notify_msg   = "📢 Deal urgent ! Un dealer paie x2 pendant 10 minutes !",
        notify_type  = "info",

        -- Blip spécial pendant l'événement
        blip_color   = 1,         -- rouge
        blip_scale   = 1.2,
    },
}
