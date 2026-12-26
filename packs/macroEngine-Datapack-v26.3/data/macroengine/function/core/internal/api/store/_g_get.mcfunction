# EOL: proje durduruldu (AI ile yazildi)
return 0
# macroengine:core/internal/api/store/_g_get [MACRO] [INTERNAL]
$execute unless data storage macroengine:store g.$(name) run return 0
$data modify storage macroengine:store out.value set from storage macroengine:store g.$(name)
return 1
