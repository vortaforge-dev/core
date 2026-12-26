# EOL: proje durduruldu (AI ile yazildi)
return 0
# macroengine:systems/string/header [MACRO]
execute if data storage macroengine:engine modules{string:0b} run return 0
$tellraw $(target) [{"text":"◆── ","color":"$(color)"},{"text":"$(text)","color":"$(color)","bold":true},{"text":" ──◆","color":"$(color)"}]
