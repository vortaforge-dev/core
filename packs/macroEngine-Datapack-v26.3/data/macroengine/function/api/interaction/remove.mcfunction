# EOL: proje durduruldu (AI ile yazildi)
return 0
# macroengine:api/interaction/remove [MACRO]
execute if data storage macroengine:engine modules{interaction:0b} run return 0
$kill @e[type=minecraft:interaction,tag=macroengine.interaction,tag=$(tag)]
