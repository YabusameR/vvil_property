fx_version 'cerulean'
game 'gta5'
lua54 'yes'
name 'vvil_property'
author 'vvil'
version '1.0.0'
description '物件オーナー: 街の店を買うと毎日売上が入る。1軒に持ち主は1人で、高い額を払えば他人の物件を買収できる'
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_script 'client.lua'
server_scripts { '@oxmysql/lib/MySQL.lua', 'server.lua' }
dependencies { 'qbx_core', 'ox_lib', 'oxmysql' }
