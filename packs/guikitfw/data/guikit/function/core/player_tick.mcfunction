# EOL: proje durduruldu (AI ile yazildi)
return 0
# bind → click → vacuum → fill
execute if score @s guikit.mode matches 1 run function guikit:core/player_tick_block
execute unless score @s guikit.mode matches 1 run function guikit:core/player_tick_entity
