fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'AdvancedCombatRules'
author 'EESFivePD'
description 'One resource for weapon rules and player-vs-player interaction: no lock-on/targeting, no melee, crossfire damage stays on.'
version '1.0.0'

client_scripts {
    'config.lua',
    'client.lua',
}

-- Keep the config editable if this resource is ever escrowed.
escrow_ignore {
    'config.lua',
}
