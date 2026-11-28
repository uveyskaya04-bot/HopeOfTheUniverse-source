-- Keep only audited Black facial slots bound to the preloaded skin/eye materials.
-- Native damage/appearance events can replace component overrides after form application.
local Routes=require('goku_black_face_routes')
local M={}
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
function M.new(log)
 local nextCheck=0;local lastMesh;local reports={};local misses={};local total=0
 local function emit(k,s)if reports[k]or total>=20 then return end;reports[k]=true;total=total+1;log('BLACK_FACE_BIND '..s)end
 local api={}
 function api.update(active)
  if not active or not(active.form or ''):find('^Black')then lastMesh=nil;return end
  local c=active.component;if not valid(c)then return end
  local mesh=prop(c,'SkeletalMesh');if not valid(mesh)then return end
  local path=mesh:GetFullName():match('^%S+%s+(.+)$');local now=os.clock()
  if path==lastMesh and now<nextCheck then return end
  lastMesh=path;nextCheck=now+.25
  local rows=Routes[path]
  if not rows then emit('unmapped:'..tostring(path),'unmapped mesh '..tostring(path));return end
  for _,row in ipairs(rows)do
   local index=c:GetMaterialIndex(FName(row.name));local p=row.material
   if type(index)=='number'and index>=0 then
   local expected=StaticFindObject(p)
   if valid(expected)then
    local before=c:GetMaterial(index)
    local name=valid(before)and before:GetFullName()or 'nil'
    if not valid(before)or name~=expected:GetFullName()then
     c:SetMaterial(index,expected)
     local actual=c:GetMaterial(index)
     emit(path..':'..index,'repaired '..active.form..' slot='..index..' before='..name..' after='..(valid(actual)and actual:GetFullName()or 'nil'))
    else emit('ok:'..path..':'..index,'confirmed '..active.form..' slot='..index..' material='..name)end
   elseif not misses[p]then misses[p]=true;log('BLACK_FACE_BIND preloaded material missing '..p)end
   else emit('slot:'..path..row.name,'native slot unavailable '..row.name..' mesh='..path)end
  end
 end
 function api.reset()lastMesh=nil;nextCheck=0 end
 return api
end
return M
