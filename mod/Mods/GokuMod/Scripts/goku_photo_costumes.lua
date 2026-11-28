-- Claude 2026-11-01 (user 00:48 'foto modunda secilen heronun kostumunu de secebileyim'): PHOTO_COSTUMES - costume list of an own photo
-- character (goku_photo_own_catalog id OWN_<form>) from the live costume data: Vegeta / Mini / Trunks / Gohan (goku_vegeta_data) and
-- Broly (goku_broly_data). Goku / Black wardrobe bodies are overlays and are not offered. Pure data; meshes load only when chosen.
local M={}
local function vegeta(form)
 local ok,V=pcall(require,'goku_vegeta_assets');if not ok then return{}end
 local sp=(V.source_profiles or{})[form];if not sp then return{}end
 local labels=(V.costume_labels or{})[form]or{};local out={}
 for ci,c in ipairs(V.costumes or{})do
  local id=sp[c.name];if id and V.bodyTwin then id=V.bodyTwin(form,id)end -- job 1347: Caulifla Thick / Base (caulifla_body.txt)
  local p=id and V.profiles[id];local r=p and p.ALS
  if r then out[#out+1]={title=labels[c.name]or c.title or c.name,mesh=r.mesh,materials=r.materials,source=ci,pelvis=r.reference_pelvis_z,flight=p.Flight}end -- COMPANION_FLIGHTBODY
 end
 return out
end
local function broly(form)
 local ok,B=pcall(require,'goku_broly_assets');if not ok then return{}end;local out={}
 for _,c in ipairs(B.costumes or{})do
  local p
  local rc=B.recolorProfile and B.recolorProfile(form,c.name) -- Claude 2026-11-04 job 750/752 BROLY_UI_COSTUMES (UI / God / Blue)
  if rc then p=rc
  elseif form=='BrolyUI'and c.name~='Original'then p=nil
  elseif B.afForms and B.afForms[form]and c.name~='Original'then p=nil
  else
   local s=B.source_profiles and B.source_profiles[c.name]
   if s then p=s[form]and B.source_meshes and B.source_meshes[s[form]]
   elseif form=='BrolyBase'and c.name=='Original'and B.source_profiles and B.source_profiles.SuperOutfit then p=B.source_meshes[B.source_profiles.SuperOutfit.BrolyBase]
   else p=B.profiles and B.profiles[form..(c.name~='Original'and'_'..c.name or'')]end
  end
  local r=p and p.ALS
  if r then out[#out+1]={title=c.title or c.name,mesh=r.mesh,materials=r.materials,pelvis=r.reference_pelvis_z,flight=p.Flight}end -- COMPANION_SCALE / COMPANION_FLIGHTBODY
 end
 return out
end
function M.list(id)
 local form=type(id)=='string'and id:match('^OWN_(.+)$');if not form then return{}end
 if form:find('^Vegeta')then return vegeta(form)end
 if form:find('^Broly')then return broly(form)end
 return{}
end
-- PHOTO_COSTUME_MEMORY (user 01.11 01:03): default to the costume last worn in F3 (Mods/GokuMod/costume_memory.txt, F3 index).
local MINI={VegetaMini=true,VegetaMiniSSJ=true,VegetaMiniSSJ2=true,VegetaMiniSSJ3=true}
local function family(form)
 if MINI[form]then return'MiniVegeta'end;if form:find('^VegetaTrunks')then return'Trunks'end
 if form:find('^VegetaGohan')then return'Gohan'end
 if form:find('^VegetaGogeta')then return'Gogeta'end -- job 1374 (main.lua CostumeMemory key)
 if form:find('^VegetaVegito')then return'Vegito'end -- job 1394 COMPANION_VEGITO (main.lua CostumeMemory key)
 if form:find('^VegetaKale')then return'Kale'end;if form:find('^VegetaCaulifla')then return'Caulifla'end;if form:find('^VegetaKefla')then return'Kefla'end -- job 1347
 if form:find('^Vegeta')then return'Vegeta'end
end
function M.remembered(id,list)
 local form=type(id)=='string'and id:match('^OWN_(.+)$');local fam=form and family(form);if not fam then return nil end
 local want;local fh=io.open('Mods/GokuMod/costume_memory.txt','r')
 if fh then for line in fh:lines()do local k,v=line:match('^(%w+)=(%d+)');if k==fam then want=tonumber(v)end end;fh:close()end
 if not want then return nil end
 for i,e in ipairs(list or{})do if e.source==want then return i end end
end
return M
