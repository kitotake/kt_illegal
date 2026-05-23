fx_version 'cerulean'
game 'gta5'

name        'kt_illegal'
description 'Système activités illégales modulaire - KT'
version     '1.0.0'
author      'KT'

-- Shared (chargé côté client ET serveur)
-- FIX: config chargé AVANT classes pour que Config.Drugs
-- soit disponible dès la première instanciation de Plant.
shared_scripts {
    'config/config.lua',
    'config/drugs.lua',
    'config/market.lua',
    'config/breeding.lua',
    'config/events.lua',
    'shared/utils.lua',
    'shared/classes.lua',
}

-- Client
client_scripts {
    'client/main.lua',
    'client/systems/*.lua',
    'modules/*/client/*.lua',
}

-- Serveur
server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
    'server/systems/*.lua',
    'modules/*/server/*.lua',
}

-- Stream assets
files {
    'stream/**',
}

data_file 'DLC_ITYP_REQUEST' 'stream/*.ytyp'

lua54 'yes'
