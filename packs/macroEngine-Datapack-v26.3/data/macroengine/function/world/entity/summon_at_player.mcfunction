# EOL: proje durduruldu (AI ile yazildi)
return 0
# macroengine:world/entity/summon_at_player [MACRO]
$execute as @a[name=$(player),limit=1] at @s run summon $(entity) ~ ~ ~ $(nbt)
