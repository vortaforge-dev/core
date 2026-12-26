# EOL: proje durduruldu (AI ile yazildi)
return 0
# EOL entry guard; legacy Minecraft requires each command to be gated.
# Queue all parts; step pops and runs one-by-one
data modify storage vf_macro:string exec_list set from storage vf_macro:string parts
function vf_macro:string/multi_exec_step
