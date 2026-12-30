fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'alpha_hud'
description 'Whip-style HUD for Qbox: rounded minimap, status rings, round speedometer, fuel gauge'
version '1.0.0'

dependencies {
    'qbx_core',
}

shared_scripts {
    'config.lua',
}

client_scripts {
    'client/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'html/fonts/*',
}
