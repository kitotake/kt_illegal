-- ─────────────────────────────────────────────────────────────
--  UTILS — fonctions partagées client + serveur
-- ─────────────────────────────────────────────────────────────

KT = KT or {}

-- ── Debug log ────────────────────────────────────────────────
function KT.Log(msg, level)
    if not Config.Debug then return end
    level = level or "INFO"
    print(string.format("^3[kt_illegal]^7 [%s] %s", level, tostring(msg)))
end

-- ── Distance entre deux vecteurs ────────────────────────────
function KT.GetDistance(v1, v2)
    return #(v1 - v2)
end

-- ── Arrondi ─────────────────────────────────────────────────
function KT.Round(num, decimals)
    local mult = 10 ^ (decimals or 0)
    return math.floor(num * mult + 0.5) / mult
end

-- ── Clamp ────────────────────────────────────────────────────
function KT.Clamp(val, min, max)
    return math.max(min, math.min(max, val))
end

-- ── Aléatoire entre deux bornes ─────────────────────────────
function KT.RandBetween(min, max)
    return math.random(min, max)
end

-- ── Prix avec fluctuation ────────────────────────────────────
function KT.CalcPrice(base, fluctuation)
    local factor = 1 + (math.random() * 2 - 1) * fluctuation
    return KT.Round(base * factor, 0)
end

-- ── Temps formaté (secondes → mm:ss) ────────────────────────
function KT.FormatTime(seconds)
    seconds = math.floor(seconds) -- FIX: os.time() peut renvoyer un float
    local m = math.floor(seconds / 60)
    local s = seconds % 60
    return string.format("%02d:%02d", m, s)
end

-- ── Sérialisation JSON sécurisée ────────────────────────────
function KT.Encode(data)
    local ok, result = pcall(json.encode, data)
    if ok then return result end
    KT.Log("Encode error: " .. tostring(result), "ERROR")
    return nil
end

function KT.Decode(str)
    if not str or str == "" then return nil end
    local ok, result = pcall(json.decode, str)
    if ok then return result end
    KT.Log("Decode error: " .. tostring(result), "ERROR")
    return nil
end

-- ── Vérifier si un joueur est proche d'un point (CLIENT ONLY) ─
-- FIX: IsDuplicityVersion retourne true côté SERVEUR.
--      Ce guard bloque bien l'exécution serveur, la fonction
--      reste disponible côté client uniquement.
if IsDuplicityVersion() then return end

function KT.IsNearby(coords, radius)
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    return KT.GetDistance(pos, coords) <= (radius or Config.DrawDistance)
end
