fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'alpha_multichar'
description 'Whip-style character select for Qbox (qbx_core) with last-location spawn'
version '1.0.0'

dependencies {
    'qbx_core',
    'ox_lib',
    'oxmysql',
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_scripts {
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'html/fonts/*',
}
