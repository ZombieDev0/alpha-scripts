fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'Antigravity'
description 'Unified Radial Menu & Contextual World Interaction System for FiveM & Qbox'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_scripts {
    'client/radial.lua',
    'client/world.lua',
    'client/main.lua',
}

server_scripts {
    'server/main.lua',
}

ui_page 'web/index.html'

files {
    'web/index.html',
    'web/style.css',
    'web/script.js',
}

