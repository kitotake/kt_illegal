-- ═══════════════════════════════════════════════════════════════
--  CROISEMENT DE GRAINES — Client
--  Commande /breeding pour ouvrir le menu de croisement
-- ═══════════════════════════════════════════════════════════════

-- ── Commande pour ouvrir le menu ─────────────────────────────
RegisterCommand('breeding', function()
    if not Config.Breeding or not Config.Breeding.enabled then
        Config.Notify("Le croisement est désactivé.", "error")
        return
    end
    TriggerServerEvent('kt_illegal:server:breedingGetRecipes')
end, false)

-- ── Réception et affichage du menu ───────────────────────────
RegisterNetEvent('kt_illegal:client:breedingShowMenu', function(recipes)
    if not recipes or #recipes == 0 then
        Config.Notify("Aucune recette disponible.", "warning")
        return
    end

    local options = {}

    for _, recipe in ipairs(recipes) do
        local canCraft = recipe.has_seed and recipe.has_ingr
        local icon     = canCraft and "🧬" or "🔒"
        local chanceTxt = string.format("%d%%", math.floor(recipe.chance * 100))

        local desc
        if not recipe.has_seed then
            desc = string.format("❌ Graine manquante : %s", recipe.input_seed)
        elseif not recipe.has_ingr then
            desc = string.format("❌ Réactif manquant : %s", recipe.ingredient)
        else
            desc = string.format(
                "✅ %s + %s → %s | Chance : %s\n%s",
                recipe.input_seed,
                recipe.ingredient,
                recipe.output_label,
                chanceTxt,
                recipe.description or ""
            )
        end

        options[#options + 1] = {
            title       = string.format("%s %s → %s (%s)",
                icon, recipe.input_seed, recipe.output_label, chanceTxt),
            description = desc,
            disabled    = not canCraft,
            onSelect    = canCraft and function()
                KT.Breeding_Confirm(recipe)
            end or nil,
        }
    end

    exports['kt_lib']:registerContext({
        id      = 'kt_breeding_menu',
        title   = '🧬 Laboratoire de croisement',
        options = options,
    })
    exports['kt_lib']:showContext('kt_breeding_menu')
end)

-- ── Confirmation avant de lancer ─────────────────────────────
function KT.Breeding_Confirm(recipe)
    local chanceTxt = string.format("%d%%", math.floor(recipe.chance * 100))
    local options = {
        {
            title       = "✅ Confirmer le croisement",
            description = string.format(
                "Consomme : 1x %s + 1x %s\nChance de succès : %s\nÉchec = items perdus",
                recipe.input_seed, recipe.ingredient, chanceTxt
            ),
            onSelect = function()
                Config.ProgressBar(
                    "🧬 Croisement en cours...",
                    recipe.duration or Config.Breeding.default_duration,
                    function(cancelled)
                        if cancelled then return end
                        TriggerServerEvent('kt_illegal:server:breedingStart', recipe.id)
                    end
                )
            end,
        },
        {
            title    = "❌ Annuler",
            onSelect = function()
                exports['kt_lib']:showContext('kt_breeding_menu')
            end,
        },
    }

    exports['kt_lib']:registerContext({
        id      = 'kt_breeding_confirm',
        title   = '⚠️ Confirmer le croisement ?',
        menu    = 'kt_breeding_menu',
        options = options,
    })
    exports['kt_lib']:showContext('kt_breeding_confirm')
end
