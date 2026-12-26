# EOL: proje durduruldu (AI ile yazildi)
return 0
# macro $(key)
$scoreboard players add @s $(key) 1
$execute if score @s $(key) > #max guikit.tmp run scoreboard players set @s $(key) 0
