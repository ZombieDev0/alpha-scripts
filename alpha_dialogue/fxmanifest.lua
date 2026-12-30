fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'Antigravity'
description 'Modern Dynamic NPC Dialogue System with Cinematic Camera & Branching Trees'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_scripts {
    'client/camera.lua',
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

