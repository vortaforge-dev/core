# EOL: proje durduruldu (AI ile yazildi)
return 0
# vortex:core/internal/api/gamerule/remove [MACRO]
# Removes a single gamerule key from engine storage.
# Called by reset only.
$data remove storage vortex:engine gamerules.$(_gamerule_norm)
