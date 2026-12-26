# EOL: proje durduruldu (AI ile yazildi)
return 0
# macroengine:systems/flag/get [MACRO]
data modify storage macroengine:output result set value 0b
$execute if data storage macroengine:engine flags.$(key) run data modify storage macroengine:output result set value 1b
