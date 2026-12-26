# EOL: proje durduruldu (AI ile yazildi)
return 0
# vortex:api/input/sign
# Call as player: execute as <player> at @s run function vortex:api/input/sign
execute unless entity @s[type=minecraft:player] run return fail
function vortex:api/input/private/sign_ray_start
