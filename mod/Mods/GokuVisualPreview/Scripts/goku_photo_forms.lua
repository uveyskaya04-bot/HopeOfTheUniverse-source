-- Cross-VM photo preview request. No power/form/stat or save fields are written.
local M={names={'Base','SSJ','SSJ2','SSJ3','SSJ4','SSJ5','SSJ6','SSJ6Primal','SSG','SSB','SSB2','SSB3','UI','MUI','MUI2','MUI3','UltraDivine','CCGoku'}}
for _,row in ipairs(require('goku_black_assets').forms)do M.names[#M.names+1]=row.name end
for _,row in ipairs(require('goku_broly_assets').forms)do if not row.disabled then M.names[#M.names+1]=row.name end end -- job 1430b NO_UL: removed Broly forms (ULTRA LEGENDARY) are no photo preview choice
for _,row in ipairs(require('goku_vegeta_assets').forms)do M.names[#M.names+1]=row.name end
local function valid(o)return o and o:IsValid()end
local path='/Game/GokuPhoto/Runtime/GokuPhotoLibrary.'
local function find(n)return StaticFindObject(path..'PhotoPreview_'..n)end
function M.preload()
 local source=StaticFindObject(path..'GokuPhotoLibrary');if not valid(source)then return end
 local cls=StaticFindObject('/Script/Engine.ObjectLibrary')
 for _,n in ipairs(M.names)do local m=find(n);if not valid(m)then m=StaticConstructObject(cls,source:GetOuter(),FName('PhotoPreview_'..n),0x80,0,false,false,nil);m:SetPropertyValue('bIsFullyLoaded',false)end end
end
function M.select(n)
 assert(n=='ACTUEL' or (function()for _,x in ipairs(M.names)do if x==n then return true end end end)(),'Unknown preview form')
 for _,name in ipairs(M.names)do local m=find(name);if valid(m)then m:SetPropertyValue('bIsFullyLoaded',n==name)end end
end
-- CLAUDE 1720 PHOTO_FRAME (user 20.11 'foto menu neden kasiyor'): while the photo mode was open this 33 ms timer read all ~60
--  PhotoPreview_<form> markers (StaticFindObject + IsValid + GetPropertyValue each, ~180 engine calls per round) to find the chosen
--  preview form. GokuMod now keeps one summary marker PhotoPreview_Any: false -> no preview, 3 calls; true -> the last answer is checked
--  first. The marker is looked up by path every time (no cached handle); an older GokuMod without it -> the old full scan.
local lastRequest
function M.request()
 local any=find('Any')
 if valid(any)then local ok,v=pcall(function()return any:GetPropertyValue('bIsFullyLoaded')end);if ok and v==false then return nil end end
 if lastRequest then local m=find(lastRequest);if valid(m)and m:GetPropertyValue('bIsFullyLoaded')then return lastRequest end end
 for _,n in ipairs(M.names)do local m=find(n);if valid(m)and m:GetPropertyValue('bIsFullyLoaded')then lastRequest=n;return n end end
end
function M.visual(getState,assets,hidden,log)
 local saved;local frozen='/Game/GokuPhoto/Runtime/GokuPhotoLibrary.GokuPhotoFrozen'
 local function restore(travel)
  local o=saved;saved=nil;if not o or travel or not valid(o.c)or not valid(o.actor)then return end
  if o.actor:GetWorld():GetFullName()~=o.world then return end
  o.c:SetSkeletalMesh(o.mesh,false)
  for i=0,math.max(o.c:GetNumMaterials(),o.count)-1 do o.c:SetMaterial(i,o.materials[i])end
  hidden(o.c,o.form,o.materialArray)
  for n,w in pairs(o.morphs)do o.c:SetMorphTarget(FName(n),w,false)end
  if not o.clothPaused then o.c:ResumeClothingSimulation()end
 end
 require('goku_travel_guard').listen(function()restore(true)end)
 -- Claude 2026-11-15 job 1520 (audit #10): the marker handle is cached (goku_travel_guard marker() pattern: pcall + type check, stale -> looked up
 --  again) and, while no preview is applied, the check runs every 100 ms instead of every 33 ms. Applied preview: every 33 ms as before.
 local mk,idleAt=nil,0
 local function markerObj()
  if mk~=nil then local t=type(mk);local ok,v=false,nil;if t=='userdata'or t=='table'then ok,v=pcall(function()return mk:IsValid()end)end;if ok and v==true then return mk end;mk=nil end
  local ok,o=pcall(StaticFindObject,frozen);if ok and o~=nil then local ok2,v=pcall(function()return o:IsValid()end);if ok2 and v==true then mk=o;return o end end
 end
 -- Claude 2026-11-19 job 1574 PHOTO_FORMS_LOOP (scan 19.11e): this native 33 ms timer ran outside the Travel scheduler, also while a map
 --  loads. It now waits while a map loads / settles (Travel.blocked) and, with no preview applied, uses the photo-mode answer of the
 --  50 ms game-thread round (Travel.photoCache, <= 0.3 s old) instead of reading the marker object ~11 times a second; no fresh round ->
 --  the old marker read. An applied preview is handled every 33 ms as before (restore when the photo mode closes). No feature change.
 local TG=require('goku_travel_guard')
 LoopInGameThreadWithDelay(33,function()
  if TG.blocked()then return end
  if not saved and TG.photoCache==false and type(TG.camAt)=='number'and os.clock()-TG.camAt<.3 and os.clock()>=TG.camAt then return end
  if not saved then local t=os.clock();if t<idleAt and t>=idleAt-1 then return end;idleAt=t+.09 end
  local ok,e=pcall(function()
   local marker=markerObj();local active=marker~=nil and marker:GetPropertyValue('bIsFullyLoaded')
   local state=getState();local desired=active and M.request()
   if not desired or not state or not valid(state.component)then restore(false);return end
   local c=state.component
   if saved and saved.c:GetFullName()~=c:GetFullName()then restore(false)end
   if saved and saved.preview==desired then return end
   if not saved then
    local sk=c:GetPropertyValue('SkeletalMesh');local o={c=c,actor=state.actor,world=state.actor:GetWorld():GetFullName(),mesh=sk,form=state.form,materials={},materialArray={},morphs={},count=c:GetNumMaterials(),clothPaused=c:IsClothingSimulationSuspended()};saved=o
    for i=0,o.count-1 do o.materials[i]=c:GetMaterial(i);o.materialArray[i+1]=o.materials[i]end
    local targets=sk:GetPropertyValue('MorphTargets')
    if targets then targets:ForEach(function(_,item)local m=item:get();if valid(m)then local n=m:GetFName():ToString();o.morphs[n]=c:GetMorphTarget(FName(n))or 0 end end)end
   end
   local mesh,mats=assets(desired,state.flightSkeleton);assert(mesh:GetSkeleton():GetFullName()==state.animationSkeletonName,'Preview skeleton mismatch')
   c:SuspendClothingSimulation();c:SetSkeletalMesh(mesh,false)
   for i=0,math.max(c:GetNumMaterials(),saved.count,#mats)-1 do c:SetMaterial(i,mats[i+1])end
   hidden(c,desired,mats);pcall(function()require('goku_face').applyTeeth(c)end);saved.preview=desired;log('PHOTO_FORM '..desired..' (cosmetic only)')
  end)
  if not ok then pcall(restore,false);log('PHOTO_FORM '..tostring(e))end
 end)
end
return M
