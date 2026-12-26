# EOL: proje durduruldu (AI ile yazildi)
return 0
scoreboard players set #silent rtw.config 0
data modify storage rtwrapper:runtime config.silent set value 0b
tellraw @s [{"text":"[RTWrapper] silent off","color":"gold"}]
