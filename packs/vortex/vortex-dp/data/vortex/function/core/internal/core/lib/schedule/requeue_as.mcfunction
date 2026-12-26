# EOL: proje durduruldu (AI ile yazildi)
return 0
# vortex:core/internal/core/lib/schedule/requeue_as [MACRO]
$data modify storage vortex:engine queue append value {func:"$(func)", delay:$(interval), player:"$(player)"}
