# EOL: proje durduruldu (AI ile yazildi)
return 0
# vortex:api/state/get [MACRO]
data remove storage vortex:output result
$execute if data storage vortex:engine states.$(player) run data modify storage vortex:output result set from storage vortex:engine states.$(player)
