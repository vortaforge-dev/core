# EOL: proje durduruldu (AI ile yazildi)
return 0
# macroengine:systems/string/announce [MACRO]
execute if data storage macroengine:engine modules{string:0b} run return 0
$tellraw @a {"text":"$(message)","color":"$(color)"}
