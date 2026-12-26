# EOL: proje durduruldu (AI ile yazildi)
return 0
# macroengine:systems/string/announce_prefix [MACRO]
execute if data storage macroengine:engine modules{string:0b} run return 0
$tellraw @a [{"text":"$(prefix) ","color":"$(prefix_color)","bold":true},{"text":"$(message)","color":"$(color)","bold":false}]
