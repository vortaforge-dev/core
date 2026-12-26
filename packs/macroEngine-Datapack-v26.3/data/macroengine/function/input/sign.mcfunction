# EOL: proje durduruldu (AI ile yazildi)
return 0
# macroengine:input/sign
# Call as player: execute as <player> at @s run function macroengine:input/sign
execute unless entity @s[type=minecraft:player] run return fail
function macroengine:input/private/sign_ray_start
