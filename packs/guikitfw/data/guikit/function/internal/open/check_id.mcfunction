# EOL: proje durduruldu (AI ile yazildi)
return 0
# macro $(id)
$execute if data storage guikit:lib menus.$(id) run scoreboard players set #ok guikit.const 1
$execute unless data storage guikit:lib menus.$(id) run tellraw @s [{"text":"[guikit] ","color":"gold"},{"text":"unknown menu: $(id)","color":"red"}]
