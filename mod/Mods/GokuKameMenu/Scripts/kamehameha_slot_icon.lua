-- Own only the local active Ki image while the transient Kame skill is selected.
-- Native slot IDs and save buffers stay untouched.
local M={}
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function same(a,b)return valid(a)and valid(b)and a:GetFullName()==b:GetFullName()end
-- Claude 2026-11-22 job 2392 HUD_HEX (user 23:35, HUD screenshot: 'buradaki sembolu de olmasi gerektigi gibi altigen yap'): the active Ki slot
--  (Player_HUD KiSelect, bottom left next to the native red hexes) showed the Kamehameha card T_Kame_Icon as a SQUARE picture. For the
--  Kamehameha family it now shows the same card cut into a hexagon (flat top / bottom, pointed left / right like the native MeleeSelect /
--  RollSelect hexes, light grey ring + thin dark line, transparent corners): Mods/GokuKameMenu/Icons/kame_hex.png, loaded at runtime with
--  KismetRenderingLibrary.ImportFileAsTexture2D and rooted (ObjectLibrary) against GC. File missing / unreadable -> the old picture stays.
--  Final Flash / Galick / Mouth Beam / Gigantic keep their own hex textures. Delete this block + the 2 lines in update() to undo.
M.HEX_FILE='Mods/GokuKameMenu/Icons/kame_hex.png'
local hexTex,hexKeep,hexAt,hexLogged,hexOk=nil,nil,-1e9,false,false
function M.hexFile(log)
 if valid(hexTex)then return hexTex end
 local now=os.clock();if now-hexAt<5 and now>=hexAt then return nil end;hexAt=now
 local lib=StaticFindObject('/Script/Engine.Default__KismetRenderingLibrary');local pc
 pcall(function()pc=require('UEHelpers').GetPlayerController()end)
 if not(valid(lib)and valid(pc))then return nil end
 local paths={M.HEX_FILE}
 pcall(function()local sys=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary');local d=sys:GetProjectDirectory();d=type(d)=='string'and d or d:ToString();paths[2]=d..'Binaries/Win64/'..M.HEX_FILE end)
 for _,p in ipairs(paths)do
  local ok,tex=pcall(function()return lib:ImportFileAsTexture2D(pc,p)end)
  if ok and valid(tex)then
   hexTex=tex
   pcall(function()local cls=StaticFindObject('/Script/Engine.ObjectLibrary');hexKeep=StaticConstructObject(cls,cls:GetOuter(),FName('GokuKameHexRetention'),0x80,0,false,false,nil);hexKeep:SetPropertyValue('Objects',{tex})end)
   if log and not hexOk then hexOk=true;log('KAME_SLOT_ICON hex card '..M.HEX_FILE..' loaded (job 2392)')end
   return tex
  end
 end
 if log and not hexLogged then hexLogged=true;log('KAME_SLOT_ICON hex card '..M.HEX_FILE..' could not be read; old picture kept (job 2392)')end
end
function M.new(log,mode)
 local hud,image,texture,owned;local nextScan=0;local nextUpdate=0;local lastError
 require('goku_travel_guard').listen(function()hud=nil;image=nil;owned=nil;nextScan=0;nextUpdate=0 end)
 local function restore()
  if owned and valid(hud)then hud:SetSlotImages()end
  owned=nil
 end
 local function update(owner,selected)
  if not owner then hud=nil;image=nil;owned=nil;return end
  if not selected then restore();return end
  local now=os.clock();if now<nextUpdate then return end;nextUpdate=now+.2
  if not valid(hud)or not hud:IsInViewport()or not same(hud:GetWorld(),owner.pc:GetWorld())then
   hud=nil;image=nil;owned=nil
   if os.time()<nextScan then return end;nextScan=os.time()+2
   local ok,widgets=pcall(FindAllOf,'Player_HUD_C');if not ok then return end
   for _,w in ipairs(widgets or{})do
    if valid(w)and w:IsInViewport()and same(w:GetWorld(),owner.pc:GetWorld())then
     local pc=w:GetOwningPlayer()
     if not valid(pc)or same(pc,owner.pc)then hud=w;image=prop(w,'KiSelect');break end
    end
   end
  end
  if not valid(image)then return end
  -- Claude 2026-10-29: the active Ki slot shows the hexagon card of the skill this runtime owns (falls back to T_Kame_Icon).
  do local ok,hx=pcall(function()local sp=require('special_beams');return sp.texture(sp.hex(mode)or'')end);if ok and valid(hx)then texture=hx end end
  do local kind;pcall(function()kind=require('special_beams').kind(mode)end) -- job 2392 HUD_HEX: Kamehameha family -> the hexagon card
   if kind==nil or kind=='Kamehameha'then local hf=M.hexFile(log);if valid(hf)then texture=hf end end end
  if not valid(texture)then
   local path='/Game/GokuWardrobe/UI/Portraits/T_Kame_Icon'
   texture=StaticFindObject(path..'.T_Kame_Icon')
   if not valid(texture)then
    local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
    if valid(registry)then texture=registry:GetAsset({ObjectPath=FName(path..'.T_Kame_Icon'),PackageName=FName(path),PackagePath=FName('/Game/GokuWardrobe/UI/Portraits'),AssetName=FName('T_Kame_Icon'),AssetClass=FName('Texture2D')})end
   end
  end
  if not valid(texture)then return end
  local brush=prop(image,'Brush');local resource=brush and brush.ResourceObject
  if not same(resource,texture)then image:SetBrushFromTexture(texture,false)end
  if not owned then log('KAME_SLOT_ICON active Ki image set')end;owned=true
 end
 return {update=function(owner,selected)
  local ok,why=pcall(update,owner,selected)
  if not ok and tostring(why)~=lastError then lastError=tostring(why);log('KAME_SLOT_ICON '..lastError)end
 end}
end
return M
