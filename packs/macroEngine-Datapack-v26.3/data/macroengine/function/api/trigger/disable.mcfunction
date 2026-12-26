# EOL: proje durduruldu (AI ile yazildi)
return 0
# macroengine:api/trigger/disable [MACRO]
execute if data storage macroengine:engine modules{trigger:0b} run return 0
$scoreboard players reset $(player) macroengine.action
