# EOL: proje durduruldu (AI ile yazildi)
return 0
# vortex:systems/string/announce [MACRO]
execute if data storage vortex:engine modules{string:0b} run return 0
$tellraw @a {"text":"$(message)","color":"$(color)"}
