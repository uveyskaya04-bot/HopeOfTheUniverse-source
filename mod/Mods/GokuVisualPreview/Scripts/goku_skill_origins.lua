-- Native spells query TransformBody.head / handRSocket. Keep that hidden socket
-- carrier following the selected rendered rig; preserve every native socket offset.
-- TransformBody follows the visible body pose. Parked native Mesh follows its frame only, preserving animation notifies.
local M={failed={},home={}};local row -- job 2285: home = original attachment of frame-bound pawn meshes
-- Native weak references and missing-property TrivialObject wrappers are not UObjects.
local function object(o)
 local kind=type(o);if kind~='userdata'and kind~='table'then return end
 local ok,t=pcall(function()return o:type()end)
 if ok and t=='FWeakObjectPtr'then
  local got,value=pcall(function()return o:Get()end);if not got then return end;o=value
 elseif kind=='userdata'and ok and(t=='RemoteUnrealParam'or t=='LocalUnrealParam')then
  local got,value=pcall(function()return o:get()end);if not got then return end;o=value
 elseif kind=='userdata'and(not ok or t=='TrivialObject')then return end
 -- Claude 2026-11-22 job 2281 SKILL_ORIGIN_TYPE (user 15:33 'hala bozuk', no SKILL_SPAWN / SKILL_ORIGIN line in UE4SS.log): UE4SS 3.0.1
 --  types actors as 'AActor' (components 'UObject'), so the old check (t~='UObject' -> not an object) rejected EVERY actor: bind() saw the
 --  owner / pawn as invalid, called restore() and returned at its first line on every 120 ms round since job 1273 (29.10). TransformBody /
 --  the parked ALS Mesh were never bound to the visible body and the native skills kept leaving from the hidden bodies; job 2280's spawn
 --  fix, started from bind(), never started either. Any UE4SS object type is accepted now; IsValid decides (TrivialObject never passes).
 if not o then return end
 local good,alive=pcall(function()return o:IsValid()end);if good and alive==true then return o end
end
local function valid(o)return object(o)~=nil end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function name(o)local value=object(o);return value and value:GetFullName()or''end
local function vec(v)return{X=v.X,Y=v.Y,Z=v.Z}end
local function quat(r)
 local p,y,z=math.rad(r.Pitch)/2,math.rad(r.Yaw)/2,math.rad(r.Roll)/2
 local sp,cp,sy,cy,sr,cr=math.sin(p),math.cos(p),math.sin(y),math.cos(y),math.sin(z),math.cos(z)
 return{X=cr*sp*sy-sr*cp*cy,Y=-cr*sp*cy-sr*cp*sy,Z=cr*cp*sy-sr*sp*cy,W=cr*cp*cy+sr*sp*sy}
end
-- Claude 2026-10-29 (user 11:59 'ucarken bazi skiller olmamasi gereken yerden cikiyor'): the native flight pawn has its
-- own TransformBody, which was never bound (only the ALS owner's was), so flight spells and the forehead laser came from
-- the hidden native flight body. Every distinct TransformBody (ALS owner + the rendered mesh's own actor) is bound now.
local rows={}
local function restoreRow(r)
 if not r or not valid(r.carrier)then return end
 pcall(function()
  local c=r.carrier;c:SetMasterPoseComponent(valid(r.master)and r.master or nil,true)
  if valid(r.parent)then c:K2_AttachToComponent(r.parent,r.socket,0,0,0,false)
  else c:K2_DetachFromComponent(0,0,0)end
  c:K2_SetRelativeTransform({Translation=r.location,Rotation=r.rotation,Scale3D=r.scale},false,{},true)
  if not r.frameOnly then c:SetVisibility(r.visible,false);c:SetHiddenInGame(r.hidden,false)end -- job 2281: a parked Mesh's visibility is never touched
  if r.tick~=nil then c:SetPropertyValue('VisibilityBasedAnimTickOption',r.tick)end
 end)
end
local function restore()local old=rows;rows={};row=nil;for _,r in pairs(old)do restoreRow(r)end;pcall(function()require('goku_skill_spawn_fix').clear()end)end -- job 2280 SKILL_SPAWN
M.stop=restore
local function bindOne(mesh,c,frameOnly)
 local key=name(c);local r=rows[key]
 if r and name(r.mesh)~=name(mesh)then restoreRow(r);rows[key]=nil;r=nil end
 local l0,ro0,sc0=prop(c,'RelativeLocation'),prop(c,'RelativeRotation'),prop(c,'RelativeScale3D')
 local identity=l0 and ro0 and sc0 and math.abs(l0.X)+math.abs(l0.Y)+math.abs(l0.Z)<.001 and math.abs(ro0.Pitch)+math.abs(ro0.Yaw)+math.abs(ro0.Roll)<.001 and math.abs(sc0.X-1)+math.abs(sc0.Y-1)+math.abs(sc0.Z-1)<.001
 local leaderOK=frameOnly or name(prop(c,'MasterPoseComponent'))==name(mesh)
 if r and r.frameOnly==frameOnly and identity and leaderOK and name(c:GetAttachParent())==name(mesh)and name(prop(mesh,'SkeletalMesh'))==r.meshAsset then return true end
 if r then restoreRow(r);rows[key]=nil;r=nil end
 -- Master-pose maps names, not bone indices: BodyAssassin has an extra root.
 for _,b in ipairs({'head','hand_r','pelvis'})do
  if not mesh:DoesSocketExist(FName(b))or not c:DoesSocketExist(FName(b))then
   -- CLAUDE 1281: this failure was silent; native spells then left from the parked Goku-sized body (crotch on Broly)
   local why=(mesh:DoesSocketExist(FName(b))and'carrier'or'mesh')..' lacks '..b;local k=name(prop(mesh,'SkeletalMesh'))..'|'..name(c)
   if not M.failed[k]then M.failed[k]=true;print('[GokuVisualPreview] SKILL_ORIGIN bind skipped: '..why..' mesh='..name(prop(mesh,'SkeletalMesh'))..' carrier='..name(c)..'\n')end
   return false
  end
 end
 local l,ro,s=prop(c,'RelativeLocation'),prop(c,'RelativeRotation'),prop(c,'RelativeScale3D')
 if not l or not ro or not s then return false end
 r={carrier=c,mesh=mesh,frameOnly=frameOnly,meshAsset=name(prop(mesh,'SkeletalMesh')),parent=c:GetAttachParent(),socket=c:GetAttachSocketName(),master=object(prop(c,'MasterPoseComponent')),location=vec(l),rotation=quat(ro),scale=vec(s),visible=c:IsVisible(),hidden=prop(c,'bHiddenInGame')==true,tick=prop(c,'VisibilityBasedAnimTickOption')}
 local ok=pcall(function()
  assert(c:K2_AttachToComponent(mesh,FName('None'),2,2,2,false)~=false,'socket carrier attachment failed')
  c:K2_SetRelativeTransform({Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}},false,{},true)
  c:SetRelativeScale3D({X=1,Y=1,Z=1})
  if not frameOnly then c:SetMasterPoseComponent(mesh,true)end
  c:SetPropertyValue('VisibilityBasedAnimTickOption',0)
  if not frameOnly then c:SetVisibility(false,false);c:SetHiddenInGame(true,false)end -- job 2281: the parked ALS Mesh is our hero mesh again after landing (its actor is hidden while parked); never hide it here
 end)
 if not ok then restoreRow(r);return false end
 rows[key]=r;if frameOnly then M.home[key]=r end;return true -- job 2285: where a frame-bound pawn mesh really lives
end
M.FILE='Mods/GokuVisualPreview/skill_origins.txt';M.fileAt=-1e9;M.on=true -- job 2281 kill switch: 'off' = no carrier binding (job 2280 spawn fix still runs)
local function enabled()
 local now=os.clock();if now-M.fileAt>=2 or now<M.fileAt then M.fileAt=now;local f=io.open(M.FILE,'r');local v=f and f:read('*l');if f then f:close()end
  M.on=not(type(v)=='string'and v:lower():match('^%s*off')~=nil)end
 return M.on
end
function M.bind(mesh,owner,visibleActor,head)
 if not valid(mesh)or not valid(owner)then
  if not M.invalidLogged then M.invalidLogged=true;print('[GokuVisualPreview] SKILL_ORIGIN bind: '..(valid(mesh)and'owner'or'mesh')..' not a valid object (job 2281 diagnostic, once)\n')end
  restore();return false end
 -- Claude 2026-11-22 job 2285 HERO_HOME (user 18:21: after the Caulifla THICK / BASE switch on the ground every hero was invisible on the
 --  ground, flags still visible): the walking pawn's mesh is frame-bound to the flight body while flying; if it is our hero again but still
 --  hangs on another component (a lost restore, a pawn swap in the same frame), it is put back on its own parent / socket / offset here.
 do local h=M.home[name(mesh)]
  if h and not rows[name(mesh)]and valid(h.parent)then local cur;pcall(function()cur=mesh:GetAttachParent()end)
   if name(cur)~=name(h.parent)then restoreRow(h);print('[GokuVisualPreview] SKILL_ORIGIN hero mesh was still on '..(name(cur):match('([^%.:]+%.[^%.:]+)$')or'?')..' -> back on its own '..(name(h.parent):match('([^%.:]+)$')or'?')..' (job 2285 HERO_HOME)\n')end
  end end
 -- Claude 2026-11-22 job 2280 SKILL_SPAWN (user 15:05 'hala cogu skiller yanlis yerden cikiyor'): native skills that still read a hidden
 --  socket / the parked ALS actor are moved to this visible body when they spawn (goku_skill_spawn_fix.lua, logs SKILL_SPAWN / SKILL_ORIGIN_PROBE)
 do local ok,why=pcall(function()require('goku_skill_spawn_fix').set(mesh,owner,valid(visibleActor)and visibleActor or owner)end);if not ok and not M.spawnFixError then M.spawnFixError=true;print('[GokuVisualPreview] SKILL_SPAWN unavailable '..tostring(why)..'\n')end end
 local want={}
 local actors={owner};if valid(visibleActor)then actors[#actors+1]=visibleActor end;local a;pcall(function()a=mesh:GetOwner()end);if valid(a)then actors[#actors+1]=a end
 local function cycle(c)
  -- Never reparent an ancestor of the visible mesh (would create a component cycle).
  local parent=mesh
  for i=1,16 do if not valid(parent)then return false end;if name(parent)==name(c)then return true end;parent=parent:GetAttachParent()end
  return true
 end
 for _,o in ipairs(actors)do
  for _,field in ipairs({'TransformBody','Mesh'})do
   local c=prop(o,field)
   if not enabled()then break end
   if valid(c)and name(c)~=name(mesh)and name(c)~=name(head)and not cycle(c)then
    want[name(c)]={component=c,frameOnly=field=='Mesh'}
   end
  end
 end
 for k,r in pairs(rows)do if not want[k]then restoreRow(r);rows[k]=nil end end
 local any=false
 for _,entry in pairs(want)do if bindOne(mesh,entry.component,entry.frameOnly)then any=true end end
 -- job 2281: one line per new binding set (mesh + carriers), so the log shows the skill origins really follow the visible body
 local keys={};for k,r in pairs(rows)do keys[#keys+1]=(r.frameOnly and'frame:'or'pose:')..(k:match('([^%.:]+%.[^%.:]+)$')or k)end;table.sort(keys)
 local sig=name(mesh)..'|'..table.concat(keys,',')
 if sig~=M.lastSig then M.lastSig=sig;print('[GokuVisualPreview] SKILL_ORIGIN bound '..#keys..' carrier(s) to '..(name(prop(mesh,'SkeletalMesh')):match('([^%.]+)$')or'?')..': '..(#keys>0 and table.concat(keys,', ')or'none')..'\n')end
 return any
end
local ok,t=pcall(require,'goku_travel_guard')
if ok then t.listen(function()row=nil;rows={};M.home={} end)end -- old-world components must never be touched (job 2285: home too)
return M
