# EOL: proje durduruldu (AI ile yazildi)
return 0
# Ticks down each player's cooldown, floored at 0
execute as @a[scores={qs_cooldown=1..}] run scoreboard players remove @s qs_cooldown 1
