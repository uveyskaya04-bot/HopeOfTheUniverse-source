-- Claude 2026-11-05 job 990 (fork X, user 16:28 idea 7 'kiyafet boyama'): COSTUME_PAINT. The player paints the cloth of the worn
-- costume. Works for every hero whose meshes carry the Sparking ZERO slot names (Goku, Black, Vegeta, Gohan, Broly, Trunks, Gogeta,
-- Vegito ...). Channels by SZ part code of the material slot name (..._MI_0553_00_00_AMR000):
--   ANA KUMAS = AMR / TOP / CLT, IC GIYSI = INR, KEMER / KUSAK = OBI / BLT, BOTLAR = BTS.
-- Hair (HIR/EYB), eyes, skin, face, mouth and outline slots are never touched, so the hair / eye recolour and the form-hair rule stay.
-- A painted slot gets a dynamic instance of /Game/GokuPaint/M_GokuPaint (ZZ_GokuPaint_P): flat paint colour, or the slot's own
-- base texture tinted (pattern kept) and its decal / logo on top (goku_paint_data, generated from the UE material probe).
-- 'ORIJINAL' puts the slot's own material back. Choices are saved per hero family + costume in Mods/GokuMod/costume_paint.txt and
-- re-applied on load, on form change and on costume change (a 0.5 s check notices when the mod swaps the materials).
-- KEYS: Ctrl+F2 opens / closes the paint panel (toast). While open: Up/Down = channel, Left/Right = colour, Home = brightness,
-- End = RENK: SIFIRLA (every channel of this costume back to the original). Panel closes after 25 s without a key.
-- Off: Mods/GokuMod/u_paint.txt = off (every painted slot goes back to the original).
local M={}
M.MAT='/Game/GokuPaint/M_GokuPaint.M_GokuPaint'
M.SAVE='Mods/GokuMod/costume_paint.txt'
M.CHANNELS={
 {key='ana',label='ANA KUMAS',codes={'AMR','TOP','CLT'}},
 {key='ic',label='IC GIYSI',codes={'INR'}},
 {key='kemer',label='KEMER / KUSAK',codes={'OBI','BLT'}},
 {key='bot',label='BOTLAR',codes={'BTS'}}}
M.PALETTE={
 {'ORIJINAL'},{'KIRMIZI',.80,.04,.04},{'BORDO',.35,.02,.05},{'TURUNCU',1,.33,.02},{'SARI',1,.78,.05},{'ALTIN',.80,.55,.12},
 {'ACIK YESIL',.35,.88,.12},{'YESIL',.04,.45,.08},{'CAMGOBEGI',.04,.72,.78},{'ACIK MAVI',.22,.52,1},{'MAVI',.05,.18,.85},
 {'LACIVERT',.02,.05,.30},{'MOR',.38,.07,.68},{'PEMBE',1,.32,.62},{'BEYAZ',.92,.92,.92},{'GRI',.40,.40,.40},{'SIYAH',.025,.025,.025},
 {'KAHVE',.32,.16,.06}}
M.BRIGHT={.4,.6,.8,1,1.2,1.4}
M.DEFAULT_BRIGHT=4
M.KEY={CTRL_F2=0x71,LEFT=0x25,UP=0x26,RIGHT=0x27,DOWN=0x28,HOME=0x24,END=0x23}
local CODE2CH={};for i,c in ipairs(M.CHANNELS)do for _,k in ipairs(c.codes)do CODE2CH[k]=i end end
M.CODE2CH=CODE2CH
-- slot name -> SZ part code ('M_x_MI_0553_00_00_AMR000', 'M_x_MI_INR001', '..._OBI000_001')
function M.code(slot)
 if type(slot)~='string'then return end
 return slot:match('_MI_[%d_]*(%u%u%u)%d%d%d$')or slot:match('_MI_[%d_]*(%u%u%u)%d%d%d_%d%d%d$')
end
function M.parse(text)
 local d={}
 for line in(text or''):gmatch('[^\r\n]+')do
  local h,c,ch,ci,bi=line:match('^([^|]+)|([^|]+)|([^|]+)|(%d+)|(%d+)$')
  ci,bi=tonumber(ci),tonumber(bi)
  if h and ci and ci>1 and M.PALETTE[ci]then
   d[h]=d[h]or{};d[h][c]=d[h][c]or{};d[h][c][ch]={c=ci,b=(M.BRIGHT[bi]and bi)or M.DEFAULT_BRIGHT}
  end
 end
 return d
end
function M.serialize(d)
 local rows={}
 for h,cs in pairs(d)do for c,chs in pairs(cs)do for ch,v in pairs(chs)do
  if v.c and v.c>1 then rows[#rows+1]=h..'|'..c..'|'..ch..'|'..v.c..'|'..(v.b or M.DEFAULT_BRIGHT)end
 end end end
 table.sort(rows);return table.concat(rows,'\n')..(#rows>0 and'\n'or'')
end
function M.color(v)
 local p=M.PALETTE[v.c];local k=M.BRIGHT[v.b or M.DEFAULT_BRIGHT]or 1
 local function cl(x)x=x*k;if x>1 then x=1 end;return x end
 return{R=cl(p[2]),G=cl(p[3]),B=cl(p[4]),A=1}
end
local function pathOf(o)
 local ok,n=pcall(function()return o:GetFullName()end)
 if ok and type(n)=='string'then return n:match('%s(/%S+)$')or n end
end
M.pathOf=pathOf

function M.start(api,U)
 local okD,DATA=pcall(require,'goku_paint_data');if not okD or type(DATA)~='table'then DATA={}end
 local st={data={},open=false,ch=1,lastKey=0,comps={},hudAt=0,warned=false}
 do local t=U.readAll(M.SAVE);if t then st.data=M.parse(t)end end
 local function save()U.writeAll(M.SAVE,M.serialize(st.data))end
 local SMC=StaticFindObject('/Script/Engine.SkeletalMeshComponent')
 local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
 local keep,held=nil,{}
 local function root(o)
  if not U.valid(keep)then local c=StaticFindObject('/Script/Engine.ObjectLibrary');keep=StaticConstructObject(c,c:GetOuter(),FName('GokuPaintRetained'),0x80,0,false,false,nil)end
  held[#held+1]=o;if U.valid(keep)then pcall(function()keep:SetPropertyValue('Objects',held)end)end
 end
 local function load(path,class)
  local o=StaticFindObject(path);if U.valid(o)then return o end
  if not U.valid(registry)then registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')end
  if not U.valid(registry)then return end
  local pk,n=path:match('^(.*)%.([^%.]+)$')
  pcall(function()o=registry:GetAsset({ObjectPath=FName(path),PackageName=FName(pk),PackagePath=FName(pk:match('^(.*)/[^/]+$')),AssetName=FName(n),AssetClass=FName(class)})end)
  if U.valid(o)then root(o);return o end
 end
 local mat
 local function paintMat()
  if U.valid(mat)then return mat end
  mat=load(M.MAT,'Material')
  if not U.valid(mat)and not st.warned then st.warned=true;U.log('PAINT M_GokuPaint yok (ZZ_GokuPaint_P kurulu mu?)')end
  return U.valid(mat)and mat or nil
 end
 local function each(arr,fn)
  if arr==nil then return end
  if type(arr)=='table'then for _,v in ipairs(arr)do fn(v)end;return end
  pcall(function()arr:ForEach(function(_,v)local ok,x=pcall(function()return v:get()end);fn(ok and x or v)end)end)
 end
 -- current hero family + costume name
 local VEG={Vegeta=true,MiniVegeta=true,Trunks=true,Gohan=true,Gogeta=true,Vegito=true}
 local function costumeOf(fam)
  local name
  if fam=='Broly'then pcall(function()name=require('goku_broly_assets').selectedCostume()end)
  elseif VEG[fam]then pcall(function()name=require('goku_vegeta_assets').selectedCostume()end)
  else pcall(function()
   local W=require('wardrobe')
   for i=2,#(W.rows or{})do local mk=StaticFindObject('/Game/GokuWardrobe/Runtime/GokuWardrobeLibrary.GokuCostume'..W.rows[i].name)
    if U.valid(mk)and mk:GetPropertyValue('bIsFullyLoaded')==true then name=W.rows[i].name;break end end
  end)end
  return(type(name)=='string'and name~='')and name or'Original'
 end
 local function current()
  local a=U.api or api;local form;pcall(function()form=a.currentForm()end)
  local fam;pcall(function()fam=a.familyOf(form or'Base')end)
  fam=(type(fam)=='string'and fam~='')and fam or'Goku'
  return fam,costumeOf(fam),form
 end
 local function choices(fam,cos)
  local h=st.data[fam];return h and h[cos]or nil
 end
 -- every skeletal mesh component of our bodies that carries SZ cloth slots
 local function scan()
  local _,pawn,owner=U.player();local list={};local seen={}
  if not U.valid(SMC)then SMC=StaticFindObject('/Script/Engine.SkeletalMeshComponent')end
  for _,a in ipairs({pawn,owner})do if U.valid(a)then
   local ok,arr=pcall(function()return a:K2_GetComponentsByClass(SMC)end)
   if ok then each(arr,function(c)if U.valid(c)then local n=c:GetFullName();if not seen[n]then seen[n]=true;list[#list+1]={c=c,key=n}end end end)end
  end end
  return list
 end
 local function entryFor(c,key)
  local e=st.comps[key];local mesh=U.prop(c,'SkeletalMesh');local mn=U.valid(mesh)and mesh:GetFullName()or''
  if e and e.mesh==mn and U.valid(e.c)then return e end
  e={c=c,mesh=mn,slots={},orig={},applied={},count={0,0,0,0}};st.comps[key]=e
  local names={};pcall(function()each(c:GetMaterialSlotNames(),function(fn)local s;pcall(function()s=fn:ToString()end);names[#names+1]=s or tostring(fn)end)end)
  for i,s in ipairs(names)do local code=M.code(s);local ch=code and CODE2CH[code]
   if ch then e.slots[i-1]=ch;e.count[ch]=e.count[ch]+1 end end
  return e
 end
 local function isOurs(m)
  if not U.valid(m)then return false end
  local p=U.prop(m,'Parent');return U.valid(p)and(p:GetFullName():find('M_GokuPaint',1,true)~=nil)
 end
 local function applyEntry(e,chs)
  local any=false
  for idx,ch in pairs(e.slots)do
   local want=chs and chs[M.CHANNELS[ch].key]
   local cur;pcall(function()cur=e.c:GetMaterial(idx)end)
   local ours=isOurs(cur)
   if not ours and U.valid(cur)then e.orig[idx]=cur end
   if want and want.c and want.c>1 then
    local sig=want.c..':'..(want.b or M.DEFAULT_BRIGHT)
    local ap=e.applied[idx]
    if not(ours and ap and ap.sig==sig and U.valid(ap.mid)and cur:GetFullName()==ap.mid:GetFullName())then
     local pm=paintMat();if not pm then return end
     local mid=ours and cur or nil
     if not mid then pcall(function()mid=e.c:CreateDynamicMaterialInstance(idx,pm,FName('None'))end)end
     if U.valid(mid)then
      local info=DATA[pathOf(e.orig[idx])or'']
      pcall(function()mid:SetVectorParameterValue(FName('PaintColor'),M.color(want))end)
      local bt=info and info.b and load(info.b,'Texture2D');local dt=info and info.d and load(info.d,'Texture2D')
      pcall(function()if bt then mid:SetTextureParameterValue(FName('BaseTex'),bt)end;mid:SetScalarParameterValue(FName('UseTex'),bt and 1 or 0)end)
      pcall(function()if dt then mid:SetTextureParameterValue(FName('DecalTex'),dt)end;mid:SetScalarParameterValue(FName('UseDecal'),dt and 1 or 0)end)
      local now;pcall(function()now=e.c:GetMaterial(idx)end)
      if not(U.valid(now)and now:GetFullName()==mid:GetFullName())then pcall(function()e.c:SetMaterial(idx,mid)end)end
      e.applied[idx]={mid=mid,sig=sig};any=true
     end
    else any=true end
   elseif ours then
    local o=e.orig[idx];if U.valid(o)then pcall(function()e.c:SetMaterial(idx,o)end)end;e.applied[idx]=nil
   end
  end
  return any
 end
 local function tick()
  if not U.on('paint')then
   for _,e in pairs(st.comps)do if U.valid(e.c)then applyEntry(e,nil)end end
   st.comps={};st.open=false;return
  end
  -- job 1022 PERF: nothing painted and the panel closed -> no work at all (was ~13 ms every second: wardrobe marker walk + a
  -- component scan); otherwise the full pass runs every 2 s, or every tick while the panel is open / right after a change.
  if not st.open and next(st.data)==nil and next(st.comps)==nil then return end
  local now=os.clock()
  if not st.open and not st.dirty and now<(st.nextFull or 0)then return end
  st.nextFull=now+2;st.dirty=false
  local fam,cos=current();local chs=choices(fam,cos)
  local live={}
  for _,x in ipairs(scan())do
   live[x.key]=true
   local e=entryFor(x.c,x.key)
   if chs or next(e.applied)then applyEntry(e,chs)end
  end
  for k,e in pairs(st.comps)do if not live[k]or not U.valid(e.c)then st.comps[k]=nil end end
 end
 local function counts()
  local n={0,0,0,0};for _,e in pairs(st.comps)do if U.valid(e.c)then for i=1,4 do if e.count[i]>n[i]then n[i]=e.count[i]end end end end;return n
 end
 local function panel()
  local fam,cos=current();local chs=choices(fam,cos)or{};local c=M.CHANNELS[st.ch];local v=chs[c.key]
  local n=counts()
  local col=v and M.PALETTE[v.c][1]or'ORIJINAL';local br=v and math.floor((M.BRIGHT[v.b or M.DEFAULT_BRIGHT]or 1)*100+.5)or 100
  local miss=n[st.ch]==0 and' (bu kostumde yok)'or''
  local rgb='1,1,1';if v then local x=M.color(v);rgb=string.format('%.2f,%.2f,%.2f',math.max(.25,x.R),math.max(.25,x.G),math.max(.25,x.B))end
  U.toast(string.format('BOYA %s / %s  [%d/4 %s%s]: %s  parlaklik %%%d   Yukari/Asagi bolum, Sol/Sag renk, Home parlaklik, End RENK: SIFIRLA, Ctrl+F2 kapat',
   fam,cos,st.ch,c.label,miss,col,br),rgb,4.5)
  st.hudAt=os.clock()+4
 end
 local function change(fn)
  if not st.open or not U.on('paint')then return end
  st.lastKey=os.clock();fn();save();tick();panel()
 end
 local function setChoice(fam,cos,key,v)
  st.data[fam]=st.data[fam]or{};st.data[fam][cos]=st.data[fam][cos]or{}
  st.data[fam][cos][key]=(v and v.c>1)and v or nil
  if next(st.data[fam][cos])==nil then st.data[fam][cos]=nil end
  if next(st.data[fam])==nil then st.data[fam]=nil end
 end
 local function stepColor(d)
  local fam,cos=current();local key=M.CHANNELS[st.ch].key;local chs=choices(fam,cos)or{};local v=chs[key]or{c=1,b=M.DEFAULT_BRIGHT}
  local n=#M.PALETTE;local c=((v.c-1+d)%n)+1;setChoice(fam,cos,key,{c=c,b=v.b or M.DEFAULT_BRIGHT})
 end
 local function stepBright()
  local fam,cos=current();local key=M.CHANNELS[st.ch].key;local chs=choices(fam,cos)or{};local v=chs[key]
  if not v then U.toast('Once bir renk sec (Sol/Sag)','1,.8,.4',2);return end
  local b=(v.b or M.DEFAULT_BRIGHT)%#M.BRIGHT+1;setChoice(fam,cos,key,{c=v.c,b=b})
 end
 U.bind(M.KEY.CTRL_F2,'CONTROL',function()
  if not U.on('paint')then U.toast('Kostum boyama kapali (u_paint.txt)','.8,.8,.8',2);return end
  st.open=not st.open;st.lastKey=os.clock()
  if st.open then tick();panel()else U.toast('BOYA kapandi','.8,.8,.8',1.5)end
 end)
 local function plain(code,fn)
  pcall(RegisterKeyBind,code,function()U.api=U.api or api;if not st.open then return end
   require('goku_travel_guard').queue(function()local ok,e=pcall(change,fn);if not ok then U.log('PAINT key '..tostring(e))end end)end)
 end
 plain(M.KEY.UP,function()st.ch=(st.ch-2)%#M.CHANNELS+1 end)
 plain(M.KEY.DOWN,function()st.ch=st.ch%#M.CHANNELS+1 end)
 plain(M.KEY.LEFT,function()stepColor(-1)end)
 plain(M.KEY.RIGHT,function()stepColor(1)end)
 plain(M.KEY.HOME,stepBright)
 plain(M.KEY.END,function()local fam,cos=current();if st.data[fam]then st.data[fam][cos]=nil;if next(st.data[fam])==nil then st.data[fam]=nil end end
  U.toast('RENK: SIFIRLA - bu kostum orijinal renklerine dondu','1,1,1',2.5)end)
 U.loop(500,function()
  tick()
  if st.open then
   local now=os.clock()
   if now-st.lastKey>25 then st.open=false;U.toast('BOYA kapandi','.8,.8,.8',1.5)
   elseif now>=st.hudAt then panel()end
  end
 end)
 M.st=st;M.tick=tick;M.current=current
end
return M
