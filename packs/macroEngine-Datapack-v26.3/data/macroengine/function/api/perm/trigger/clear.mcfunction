# EOL: proje durduruldu (AI ile yazildi)
return 0
# macroengine:api/perm/trigger/clear [MACRO]
execute if data storage macroengine:engine modules{perm:0b} run return 0
$data remove storage macroengine:engine perm_triggers.$(name)
