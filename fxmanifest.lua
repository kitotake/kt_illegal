fx_version 'cerulean'
game 'gta5'

name        'kt_illegal'
description 'Système activités illégales modulaire - KT'
version     '1.0.0'
author      'KT'

-- Shared (chargé côté client ET serveur)
shared_scripts {
    'shared/utils.lua',
    'shared/classes.lua',
    'config/config.lua',
    'config/drugs.lua',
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
