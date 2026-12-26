# EOL: proje durduruldu (AI ile yazildi)
return 0
# macroengine:events/fire_as [MACRO]
$data modify storage macroengine:engine event_context.player set value "$(player)"

function macroengine:events/fire with storage macroengine:input {}

data remove storage macroengine:engine event_context.player
