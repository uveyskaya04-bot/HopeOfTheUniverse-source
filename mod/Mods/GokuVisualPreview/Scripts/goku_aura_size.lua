-- CLAUDE 1280 AURA_SIZE (user 06.11 09:15 'base broly aurasi broly e gore boyut olarak uygun degil').
-- The SZ source aura was scaled only by pelvis height (shared.scale), so wide heroes
-- (Base Broly is ~2x Goku's shoulder width) stuck out of a Goku-sized egg.
-- Result: {xy, z, center} for SpawnEmitterAttached. Goku (no family) stays exactly 1/1/90.
local shared=require('goku_shared_aura')
local M={}
-- xy/z multiply the measured height scale. Broly xy is replaced by the measured mesh width
-- (goku_broly_body_sizes) when the mesh is known; the table value is the fallback.
M.FAMILY={
 Broly ={xy=1.60,z=1.10,center=1.00},
 Gogeta={xy=1.12,z=1.06,center=1.00},
 Vegito={xy=1.12,z=1.06,center=1.00},
 Gohan ={xy=1.05,z=1.03,center=1.00},
 Trunks={xy=1.05,z=1.03,center=1.00},
 Vegeta={xy=1.00,z=1.00,center=1.00},
}
M.WIDTH_FIT=.85 -- egg width relative to measured shoulder width (cascade is wider than the body)
M.FILE='Mods/GokuVisualPreview/aura_size.txt' -- optional: "Broly xy=1.7 z=1.15 center=1"
local function valid(o)return o and o:IsValid()end
function M.family(form)
 if type(form)~='string'then return end
 if form:find('^Broly')then return'Broly'end
 for _,f in ipairs({'Gogeta','Vegito','Gohan','Trunks'})do
  if form:find('^Vegeta'..f)or form:find('^'..f)then return f end
 end
 if form:find('^Vegeta')then return'Vegeta'end
end
local loaded=false
function M.load()
 if loaded then return end;loaded=true
 local ok,f=pcall(io.open,M.FILE,'r');if not ok or not f then return end
 for line in f:lines()do
  local fam=line:match('^%s*(%a+)')
  local row=fam and M.FAMILY[fam]
  if row then for k,v in line:gmatch('(%a+)%s*=%s*([%d%.]+)')do
   local n=tonumber(v);if n and row[k]~=nil then row[k]=math.max(.3,math.min(4,n))end
  end end
 end
 f:close()
end
local widthCache={}
local function measuredWidth(active)
 local ok,path=pcall(function()
  local mesh=active.component:GetPropertyValue('SkeletalMesh')
  return valid(mesh) and mesh:GetFullName():match('(/Game/[^%s]+)')
 end)
 if not ok or not path then return end
 local w=widthCache[path]
 if w==nil then
  local good,sizes=pcall(require,'goku_broly_body_sizes')
  local row=good and sizes.meshes and sizes.meshes[path]
  w=row and row.width and sizes.nativeWidth and math.max(.6,math.min(2.5,row.width/sizes.nativeWidth)) or false
  widthCache[path]=w
 end
 return w or nil
end
function M.get(active,form)
 M.load()
 local h=shared.scale(active)
 local fam=M.family(form or active.form)
 local row=fam and M.FAMILY[fam]
 if not row then return h,h,90*h,nil end
 local xy=h*row.xy
 if fam=='Broly'then
  local w=measuredWidth(active)
  if w then xy=math.max(h,w*M.WIDTH_FIT*row.xy/1.6)end
 end
 local z=h*row.z
 return xy,z,90*h*row.center,fam
end
return M
