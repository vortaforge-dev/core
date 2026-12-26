# EOL: proje durduruldu (AI ile yazildi)
return 0
# macroengine:world/entity/for_each [MACRO]
$data modify storage macroengine:engine _dispatch.func set value "$(func)"
$execute as @e[type=$(type),tag=$(tag)] at @s run function #macroengine:internal/dispatch
