# EOL: proje durduruldu (AI ile yazildi)
return 0
# vortex:core/internal/api/block/_registered [INTERNAL, MACRO: id]
# RETURN 1 when block_registry has this id.
$execute if data storage vortex:engine block_registry."$(id)" run return 1
return 0
