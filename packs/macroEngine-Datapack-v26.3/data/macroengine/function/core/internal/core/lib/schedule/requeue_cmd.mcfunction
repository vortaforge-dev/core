# EOL: proje durduruldu (AI ile yazildi)
return 0
# macroengine:core/internal/core/lib/schedule/requeue_cmd [MACRO]
$data modify storage macroengine:engine queue append value {cmd:"$(cmd)", delay:$(interval)}
