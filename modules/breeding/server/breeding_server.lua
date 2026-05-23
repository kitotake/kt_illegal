-- ═══════════════════════════════════════════════════════════════
--  CROISEMENT DE GRAINES — Serveur
-- ═══════════════════════════════════════════════════════════════

-- ── Trouver une recette par id ────────────────────────────────
local function GetRecipe(recipeId)
    for _, recipe in ipairs(Config.Breeding.recipes) do
        if recipe.id == recipeId then return recipe end
    end
    return nil
end

-- ── Demande de liste des recettes disponibles ─────────────────
-- Le serveur vérifie l'inventaire et retourne seulement
-- les recettes pour lesquelles le joueur a la graine de base.
RegisterNetEvent('kt_illegal:server:breedingGetRecipes', function()
    local src = source
    if not Config.Breeding or not Config.Breeding.enabled then return end

    local available = {}
    for _, recipe in ipairs(Config.Breeding.recipes) do
        local hasSeed = exports.kt_inventory:GetItem(src, recipe.input_seed, nil, true)
        local hasIngr = exports.kt_inventory:GetItem(src, recipe.ingredient, nil, true)
        table.insert(available, {
            id           = recipe.id,
            input_seed   = recipe.input_seed,
            ingredient   = recipe.ingredient,
            output_seed  = recipe.output_seed,
            output_label = recipe.output_label,
            chance       = recipe.chance,
            description  = recipe.description,
            has_seed     = hasSeed ~= nil and hasSeed.count > 0,
            has_ingr     = hasIngr ~= nil and hasIngr.count > 0,
        })
    end

    TriggerClientEvent('kt_illegal:client:breedingShowMenu', src, available)
end)

-- ── Lancer un croisement ──────────────────────────────────────
RegisterNetEvent('kt_illegal:server:breedingStart', function(recipeId)
    local src    = source
    local recipe = GetRecipe(recipeId)

    if not recipe then
        TriggerClientEvent('kt_illegal:client:notify', src, "Recette inconnue.", "error")
        return
    end

    -- Vérifier les items
    local hasSeed = exports.kt_inventory:GetItem(src, recipe.input_seed, nil, true)
    local hasIngr = exports.kt_inventory:GetItem(src, recipe.ingredient, nil, true)

    if not hasSeed or hasSeed.count < 1 then
        TriggerClientEvent('kt_illegal:client:notify', src,
            "Il te faut 1x " .. recipe.input_seed .. ".", "error")
        return
    end
    if not hasIngr or hasIngr.count < 1 then
        TriggerClientEvent('kt_illegal:client:notify', src,
            "Il te faut 1x " .. recipe.ingredient .. ".", "error")
        return
    end

    -- Consommer les items (même en cas d'échec — le croisement est consommé)
    exports.kt_inventory:RemoveItem(src, recipe.input_seed, 1)
    exports.kt_inventory:RemoveItem(src, recipe.ingredient, 1)

    -- Tirage au sort
    local roll    = math.random()
    local success = roll <= recipe.chance

    if success then
        exports.kt_inventory:AddItem(src, recipe.output_seed, 1)
        TriggerClientEvent('kt_illegal:client:notify', src,
            string.format("🧬 Succès ! Tu obtiens : %s (%s)",
                recipe.output_label, recipe.output_seed),
            "success"
        )
        KT.Log(string.format("[breeding] %s succès recette %s → %s",
            src, recipe.id, recipe.output_seed))
    else
        -- Échec : on rend une graine normale (pas les deux items)
        TriggerClientEvent('kt_illegal:client:notify', src,
            string.format("❌ Échec du croisement (%d%% de chance). La graine et le réactif sont perdus.",
                math.floor(recipe.chance * 100)),
            "error"
        )
        KT.Log(string.format("[breeding] %s échec recette %s (roll: %.2f / chance: %.2f)",
            src, recipe.id, roll, recipe.chance))
    end

    -- Renvoyer les recettes mises à jour (inventaire a changé)
    local available = {}
    for _, r in ipairs(Config.Breeding.recipes) do
        local s = exports.kt_inventory:GetItem(src, r.input_seed, nil, true)
        local i = exports.kt_inventory:GetItem(src, r.ingredient, nil, true)
        table.insert(available, {
            id           = r.id,
            input_seed   = r.input_seed,
            ingredient   = r.ingredient,
            output_seed  = r.output_seed,
            output_label = r.output_label,
            chance       = r.chance,
            description  = r.description,
            has_seed     = s ~= nil and s.count > 0,
            has_ingr     = i ~= nil and i.count > 0,
        })
    end
    TriggerClientEvent('kt_illegal:client:breedingShowMenu', src, available)
end)
