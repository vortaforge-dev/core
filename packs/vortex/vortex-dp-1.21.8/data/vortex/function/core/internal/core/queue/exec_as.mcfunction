# EOL: proje durduruldu (AI ile yazildi)
return 0
# vortex:core/internal/core/queue/exec_as
# Runs a queued function as the named player (if online).
# If the player is offline the item is silently dropped — no retry.
#
# Macro input:
#   fn     — function path to call
#   player — player name used in selector

$data modify storage vortex:engine _dispatch.func set value "$(fn)"
$execute as $(player) run function #vortex:internal/dispatch
