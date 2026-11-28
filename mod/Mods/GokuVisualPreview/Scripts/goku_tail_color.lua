-- Claude 2026-11-15 job 1502 TAIL_COLOR (user: "KUYRUK RENGI: NORMAL / FORMA GORE"): tail colour for goku_tail_phys (GokuVisualPreview state).
-- Mods/GokuVisualPreview/tail_color.txt = normal | form (no file = NORMAL), row AYARLAR > OYNANIS > GORSEL "KUYRUK RENGI".
--  NORMAL    : the physics tails keep the body material they copy (SSJ4 red fur, AF tails ...); the Ctrl+Shift+2 tail is natural brown fur.
--  FORMA GORE: every tail takes the hair colour of the current form (all visible skeletal mesh parts of the player are searched for their
--              HIR / Hair material slots; the colour comes from goku_tail_color_data.lua = offline samples of each hair material's texture at
--              that slot's uvs, by material path, then by mesh path; small override table by form name). Dark hair (Base, SSJ4, ...) keeps NORMAL.
-- The colour is applied with a dynamic instance of /Game/GokuTailColor/M_GokuTailTint (pak ZZ_GokuTailColor_P): FurTex = the tail's own fur
-- texture, LumRef = its mean brightness, Tint = the colour -> the fur shading stays, the hue follows the hair. All materials of the game and of
-- the other paks are untouched; NORMAL just puts the original material back.
local M={VERSION=1502,FILE='Mods/GokuVisualPreview/tail_color.txt',DARK=.45}
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function full(o)return valid(o)and o:GetFullName()or''end
local function opath(o)return(full(o):match('^%S+%s+(.+)$'))or''end
local log=function(s)print('[GokuTailColor] '..tostring(s)..'\n')end
local mode,checkAt='normal',-1
function M.mode()
 local now=os.clock()
 if now>=checkAt or now<checkAt-5 then
  checkAt=now+1
  local f=io.open(M.FILE,'r');local v=f and f:read('*l');if f then f:close()end
  mode=((v or''):lower():match('form'))and'form'or'normal'
 end
 return mode
end
function M.byForm()return M.ready==true and M.mode()=='form'end
-- data + material (pak optional: without it everything stays NORMAL and the Ctrl+Shift+2 tail is not attached)
function M.preload(asset,class,logger)
 if logger then log=logger end
 local okD,D=pcall(require,'goku_tail_color_data')
 if not okD or type(D)~='table'then log('TAIL_COLOR tablo yok: '..tostring(D));return false end
 M.D=D
 local ok,why=pcall(function()
  local s=asset(D.LIB)
  M.keep=StaticConstructObject(class,s:GetOuter(),FName('GokuTailColorRetained'),0x80,0,false,false,s)
  assert(valid(M.keep),'retention failed')
  M.mat=StaticFindObject(D.MAT);assert(valid(M.mat),'M_GokuTailTint missing')
  M.ready=true
 end)
 log('TAIL_COLOR '..(ok and('hazir: '..tostring(D.NH or'?')..' sac malzemesi, mod='..M.mode())or('kapali: '..tostring(why))))
 return ok
end
local function srgb2lin(c)if c<=.04045 then return c/12.92 end;return((c+.055)/1.055)^2.4 end
-- dark = black / dark grey hair (Base, SSJ4, Black, UI ...): bright < .45 and almost no saturation (dark purple Ultra Ego stays a colour)
local function dark(c)local hi,lo=math.max(c[1],c[2],c[3]),math.min(c[1],c[2],c[3]);return hi<M.DARK and hi-lo<.15 end
local function eachName(arr,cb)
 if not arr then return end
 local function visit(i,e)
  local ok,s=pcall(function()local v=e;if type(e)=='userdata'and e.get then local o2,g=pcall(function()return e:get()end);if o2 and g then v=g end end;return v:ToString()end)
  if ok and type(s)=='string'then cb(i,s)end
 end
 if type(arr)=='table'and type(arr.ForEach)~='function'then for i,e in ipairs(arr)do visit(i,e)end else arr:ForEach(function(i,e)visit(i,e)end)end
end
local function eachComp(actor,cb)
 local cls=StaticFindObject('/Script/Engine.SkeletalMeshComponent');if not valid(cls)then return end
 local ok,items=pcall(function()return actor:K2_GetComponentsByClass(cls)end);if not ok or not items then return end
 local function visit(item)
  local d,alive=pcall(function()return item:IsValid()end)
  if d then if alive then cb(item)end;return end
  local o2,obj=pcall(function()return item:get()end);if o2 and obj and valid(obj)then cb(obj)end
 end
 if type(items)=='table'and type(items.ForEach)~='function'then for _,it in pairs(items)do visit(it)end else items:ForEach(function(_,it)visit(it)end)end
end
-- hair colour of the current look: {r,g,b} sRGB 0..1, or nil (= NORMAL); cached for 1 s per body / form
local hairCache={}
function M.hair(active)
 if not M.ready or not active or not valid(active.component)then return nil end
 local D=M.D;local now=os.clock();local c=active.component
 local key=tostring(active.form)..'|'..opath(c:GetPropertyValue('SkeletalMesh'))
 local h=hairCache[key];if h and now<h.t and now>=h.t-5 then return h.v end
 local v,src=nil,nil
 local ov=D.FORM and D.FORM[tostring(active.form)]
 if ov~=nil then if ov~=false then v=ov end;src='form'
 else
  local function scan(comp)
   if v or not valid(comp)then return end
   local vis=true;pcall(function()vis=comp:IsVisible()and comp:GetPropertyValue('bHiddenInGame')~=true end);if not vis then return end
   local names;pcall(function()names=comp:GetMaterialSlotNames()end)
   eachName(names,function(i,n)
    if v then return end
    local u=n:upper();if not(u:find('HIR',1,true)or u:find('HAIR',1,true))then return end
    local m;pcall(function()m=comp:GetMaterial(i-1)end)
    local e=valid(m)and D.hair[opath(m)]or nil
    if e==nil then local mp=opath(comp:GetPropertyValue('SkeletalMesh'));e=D.hairMesh[mp];if e==nil then local okN,N=pcall(require,'goku_trunks_ns_data');local o=okN and type(N)=='table'and N.rev and N.rev[mp];if o then e=D.hairMesh[o]end end;if e==nil then local okF,F=pcall(require,'goku_face_fix');local o=okF and type(F)=='table'and F.rev[mp];if o then e=D.hairMesh[o]end end end -- FACE_FIX twin -> its in-game mesh's hair sample; job 2258: sheath-free Trunks twin -> its original's hair sample
    if e then v=e;src=opath(m)end
   end)
  end
  scan(c);if not v and valid(active.actor)then eachComp(active.actor,scan)end
  if v and dark(v)then v=nil;src=(src or'')..' (koyu)'end
 end
 hairCache[key]={t=now+1,v=v}
 if src and M.lastSrc~=key then M.lastSrc=key;log('TAIL_COLOR '..tostring(active.form)..': '..(v and string.format('%.2f %.2f %.2f',v[1],v[2],v[3])or'NORMAL')..' ('..tostring(src)..')')end
 return v
end
-- paint tail component slot (0-based) with the tint; fur = D.fur[source material] or D.furTail[tail key] or flat; col = sRGB {r,g,b}
function M.paint(t,slot,srcMat,tailKey,col)
 if not M.ready or not t or not valid(t.comp)then return false end
 local D=M.D;local fur=(srcMat and D.fur[opath(srcMat)])or(tailKey and D.furTail[tailKey])or{} -- most tail materials are a flat colour: no texture -> flat tint
 t.mid=t.mid or{};t.midKey=t.midKey or{}
 local mid=t.mid[slot]
 if not valid(mid)then
  local ok,o=pcall(function()return t.comp:CreateDynamicMaterialInstance(slot,M.mat,FName('GokuTailTint'..slot))end)
  if not ok or not valid(o)then if not t.midWarned then t.midWarned=true;log('TAIL_COLOR dinamik malzeme olusmadi: '..tostring(o))end;return false end
  mid=o;t.mid[slot]=mid;t.midKey[slot]=nil
 else
  local cur;pcall(function()cur=t.comp:GetMaterial(slot)end)
  if full(cur)~=full(mid)then pcall(function()t.comp:SetMaterial(slot,mid)end)end
 end
 local key=string.format('%s|%.3f|%.3f|%.3f',tostring(fur.tex),col[1],col[2],col[3])
 if t.midKey[slot]~=key then
  local ok=pcall(function()
   local tex=fur.tex and StaticFindObject(fur.tex)or nil
   if valid(tex)then mid:SetTextureParameterValue(FName('FurTex'),tex)end
   mid:SetScalarParameterValue(FName('LumRef'),math.max(.02,fur.lum or .35))
   mid:SetScalarParameterValue(FName('Shade'),valid(tex)and(D.SHADE or .85)or 0)
   mid:SetVectorParameterValue(FName('Tint'),{R=srgb2lin(col[1]),G=srgb2lin(col[2]),B=srgb2lin(col[3]),A=1})
  end)
  if ok then t.midKey[slot]=key end
 end
 return true
end
function M.brown()return(M.D and M.D.BROWN)or{.36,.22,.12}end
return M
