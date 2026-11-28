-- One counterpart table for visuals and both ambient/recharge audio.
local M={donors={},uniqueNative={BrolyIkari={.589621,1,.238941},BrolyFullPowerSSJ={.589621,1,.238941},BrolyFullPowerSSJ3={.589621,1,.238941}}}
local suffix={Base='Base',SSJ='SSJ',SSJ2='SSJ2',SSJ3='SSJ3',SSJ4='SSJ4',SSJ5='SSJ5',God='SSG',Blue='SSB',UI='UI'}
for name,donor in pairs(suffix)do M.donors['Broly'..name]=donor end
for name,donor in pairs(require('goku_vegeta_data').donors)do M.donors[name]=donor end
M.donors.VegetaBeast='MUI';M.donors.VegetaSSBE='SSB';M.donors.VegetaUltraDivine='UltraDivine';M.donors.VegetaOmniGod='CCGoku'
M.donors.VegetaUltraEgo2='BlackRose';M.donors.VegetaMasteredUltraEgo='BlackRose'
local aliases={SSJ5='SSJ4',SSJ6='SSJ4',SSJ6Primal='SSJ4',SSB2='SSB',SSB3='SSB',SSB4='SSB',CCGoku='SSB',UltraDivine='SSB',MUI2='MUI',MUI3='MUI'}
local sounds={SSJ=true,SSJ2=true,SSJ3=true,SSJ4=true,SSG=true,SSB=true,UI=true,MUI=true}
function M.sound(form)
 if form=='BrolyFullPowerSSJ'or form=='BrolyFullPowerSSJ3'then return'SSJ3'end
 if form=='BrolyIkari'or form=='VegetaUltraEgo2'or form=='VegetaMasteredUltraEgo'then return end
 local donor=M.donors[form]or form;donor=aliases[donor]or donor
 if sounds[donor]then return donor end
end
function M.charge(form)
 local donor=M.donors[form]or form
 if form=='BrolyFullPowerSSJ'or form=='BrolyFullPowerSSJ3'then return'SSJ3'end
 if donor=='SSJ'then return'SSJ'elseif donor=='SSJ2'then return'SSJ2'
 elseif donor=='SSJ3'or donor=='SSJ4'or donor=='SSJ5'or donor=='SSJ6'or donor=='SSJ6Primal'then return'SSJ3'
 elseif donor=='SSG'then return'SSG'elseif donor:find('^SSB')or donor=='CCGoku'or donor=='UltraDivine'then return'SSB'end
end
function M.scale(active)
 -- Measured reference-pelvis offset is already assigned by the wardrobe module.
 return math.max(.35,math.min(2,(100+(tonumber(active.brolyOffset)or 0))/100))
end
return M
