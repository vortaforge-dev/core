# EOL: proje durduruldu (AI ile yazildi)
return 0
# vortex:api/player/team/set_friendly_fire [MACRO]
$team modify $(team) friendlyFire $(value)
$data modify storage vortex:engine teams.$(team).friendly_fire set value "$(value)"
