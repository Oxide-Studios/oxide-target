-- FX Information
fx_version 'cerulean'
use_experimental_fxv2_oal 'yes'
nui_callback_strict_mode 'true'
lua54 'yes'
game 'gta5'

-- Resource Information
name 'oxide-target'
author 'Oxide Studios'
version '1.0.0'
description 'Third-eye targeting with look-based interaction, drop-in for ox_target and qb-target'

escrow_ignore {
    '**/**.*',
}

-- Manifest
ui_page 'web/build/index.html'

shared_scripts {
    '@ox_lib/init.lua',
}

client_scripts {
    'client/main.lua',
}

server_scripts {
    'server/main.lua'
}

files {
    'web/build/**',
    'locales/*.json',
    'client/api.lua',
    'client/config.lua',
    'client/canInteract.lua',
    'client/utils/convar.lua',
    'client/utils/shared.lua',
    'client/utils/world.lua',
    'client/utils/player.lua',
    'client/utils/nui.lua',
    'client/utils/dui.lua',
    'client/state.lua',
    'client/debug.lua',
    'client/defaults.lua',
    'client/framework/nd.lua',
    'client/framework/ox.lua',
    'client/framework/esx.lua',
    'client/framework/qb.lua',
    'client/framework/qbx.lua',
    'client/compat/qbtarget.lua',
    'client/compat/oxtarget.lua',
}

-- Drop-in replacement for both ox_target and qb-target: exports under either name resolve here.
provide 'ox_target'
provide 'qb-target'

dependency 'ox_lib'
