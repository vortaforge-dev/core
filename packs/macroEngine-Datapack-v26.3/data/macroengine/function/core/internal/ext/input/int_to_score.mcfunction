# EOL: proje durduruldu (AI ile yazildi)
return 0
# ======================================================================================
# macroengine:core/internal/ext/input/int_to_score [MACRO] [INTERNAL]
# $(s) is a string that already passed input/validate/check (optional '-', digits only)
# and is at most 9 characters long, so the score command cannot fail or overflow.
# ======================================================================================

$scoreboard players set #ext_ir_val macroengine.tmp $(s)
