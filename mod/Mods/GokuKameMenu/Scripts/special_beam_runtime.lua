local M={}
function M.new(helpers,log,menuActive,probe)
 local runtime=require('kamehameha_runtime')
 local primary=runtime.new(helpers,log,menuActive,probe)
 local galick=runtime.new(helpers,log,menuActive,false,{id='vegeta_galick_gun',mode='GalickGun',file='galick_slot.txt'})
 local mouth=runtime.new(helpers,log,menuActive,false,{id='broly_mouth_beam',mode='MouthBeam',file='mouth_slot.txt'})
 local sbc=runtime.new(helpers,log,menuActive,false,{id='gohan_special_beam_cannon',mode='SpecialBeamCannon',file='sbc_slot.txt'}) -- Claude 2026-11-07 job 1401b SBC (Gohan)
 return{choose=function(_,menu,mode)if mode=='GalickGun'then return galick:choose(menu)elseif mode=='MouthBeam'then return mouth:choose(menu)elseif mode=='SpecialBeamCannon'then return sbc:choose(menu)else return primary:choose(menu)end end}
end
return M
