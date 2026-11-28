-- Cross-VM photo preview request. No power/form/stat or save fields are written.
local M={names={'Base','SSJ','SSJ2','SSJ3','SSJ4','SSJ5','SSJ6','SSJ6Primal','SSG','SSB','SSB2','SSB3','UI','MUI','MUI2','MUI3','UltraDivine','CCGoku'}}
for _,row in ipairs(require('goku_black_assets').forms)do M.names[#M.names+1]=row.name end
for _,row in ipairs(require('goku_broly_assets').forms)do if not row.disabled then M.names[#M.names+1]=row.name end end -- job 1430b NO_UL: removed Broly forms (ULTRA LEGENDARY) are no photo preview choice
for _,row in ipairs(require('goku_vegeta_assets').forms)do M.names[#M.names+1]=row.name end
-- Claude 2026-11-18 job 1539 NON_CANON: names hidden by NON CANON FORMS KAPALI (_G.GokuFormHidden, goku_form_mastery) are no photo choice
function M.hidden(n)local hf=rawget(_G,'GokuFormHidden');if not hf then return false end;local ok,h=pcall(hf,n);return ok and h==true end
function M.visibleNames()local out={};for _,n in ipairs(M.names)do if not M.hidden(n)then out[#out+1]=n end end;return out end
local function valid(o)return o and o:IsValid()end
local path='/Game/GokuPhoto/Runtime/GokuPhotoLibrary.'
local function find(n)return StaticFindObject(path..'PhotoPreview_'..n)end
M.ANY='Any' -- CLAUDE 1720: PhotoPreview_Any = true while a preview form (not ACTUEL) is selected
function M.preload()
 local source=StaticFindObject(path..'GokuPhotoLibrary');if not valid(source)then return end
 local cls=StaticFindObject('/Script/Engine.ObjectLibrary')
 for _,n in ipairs(M.names)do local m=find(n);if not valid(m)then m=StaticConstructObject(cls,source:GetOuter(),FName('PhotoPreview_'..n),0x80,0,false,false,nil);m:SetPropertyValue('bIsFullyLoaded',false)end end
 -- CLAUDE 1720 PHOTO_FRAME: one summary marker 'any preview form selected' - GokuVisualPreview reads this one object instead of all ~60
 local any=find(M.ANY);if not valid(any)then any=StaticConstructObject(cls,source:GetOuter(),FName('PhotoPreview_'..M.ANY),0x80,0,false,false,nil);any:SetPropertyValue('bIsFullyLoaded',false)end
end
function M.select(n)
 assert(n=='ACTUEL' or (function()for _,x in ipairs(M.names)do if x==n then return true end end end)(),'Unknown preview form')
 for _,name in ipairs(M.names)do local m=find(name);if valid(m)then m:SetPropertyValue('bIsFullyLoaded',n==name)end end
 local any=find(M.ANY);if valid(any)then any:SetPropertyValue('bIsFullyLoaded',n~='ACTUEL')end -- CLAUDE 1720 summary marker
end
function M.request()
 for _,n in ipairs(M.names)do local m=find(n);if valid(m)and m:GetPropertyValue('bIsFullyLoaded')then return n end end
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
 LoopInGameThreadWithDelay(33,function()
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
   hidden(c,desired,mats);saved.preview=desired;log('PHOTO_FORM '..desired..' (cosmetic only)')
  end)
  if not ok then pcall(restore,false);log('PHOTO_FORM '..tostring(e))end
 end)
end
return M
