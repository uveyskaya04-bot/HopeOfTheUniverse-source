-- Claude 2026-11-22 job 2260 CHARGE_TINT (user 22.11 14:28, screenshot: SSJ Goku charging with F4 off shows the game's own BLUE ki charge
--  aura: 'sarj alirken f4 kapali olunca oyunun kendi aurasi cikiyor ona ayarlarda iki secenek ekle: acik ve forma gore (renk)').
--  AYARLAR > AURA > OYUN SARJ AURASI: ACIK (default, the game's aura as it is) / FORMA GORE (painted in the current form's aura colour).
--  * The native aura: the game's ki charge (PowerUp) drives the Niagara components of ALS_BaseCharacter (the walking character / the
--    flight pawn's PlayerReference): AuraHead + AuraLegs = /Game/DynamicAuraVFX2/Niagara/SkeletalMesh/SpiritAura (one GPU emitter on the
--    skeletal mesh, ONE colour user parameter User.transformcolour, default 1,1,1,1, redirect 'transformcolour'; aura-component-source.jsonl +
--    transformations/claude-omen-aura-20261022/SpiritAura.json), AuraMain (AuraVFX NS_Aura3_SKM), AuraBodyMain / AuraStats (asset set at
--    run time by AuraPowerUp), Aura (NS_Body_Fire), ParticleSystem (Cascade KiCharge). The BP sets asset + colour when the charge starts,
--    so the tint is written while the charge runs, not once.
--  * FORMA GORE: while the player charges (the dbsz charge rule: walking PowerUp?, flight pawn AND PlayerReference PowerUp?) every active,
--    visible one of those components gets the form colour (family table below = the curated aura colours of goku_omen_aura v10; family from
--    goku_dbsz_aura.forms, i.e. the same family our F4 aura uses, hero donors included; Broly's uniqueNative green first) on the colour
--    parameters it really has (read from the component's OverrideParameters; unreadable -> transformcolour only). Niagara:
--    SetVariableLinearColor(User.<name>); Cascade: SetColorParameter. First 0.6 s of a charge every 0.1 s, then every 0.25 s.
--    Off while F4 is on and the dbsz NATIVE rule hides the native aura anyway (nothing to paint).
--  * ACIK / form change: the colour that was there before the first write (read from OverrideParameters, else the asset default white) is
--    written back once to every component this module painted; a form change during a charge simply paints the new colour.
--  * Cost: setting OFF -> one 1 s file read. FORMA GORE, not charging -> 2-3 property reads per 0.1 s. Charging -> component list every
--    0.5 s (cached per actor), 1 setter per colour parameter per write. One 'CHARGE_TINT' line per charge start (max 8 per session):
--    which components were painted, asset, parameters. Map change: handles dropped (Travel.listen).
--  Optional (read only): Mods/GokuVisualPreview/charge_aura_tune.txt  bright=2  (0.25 - 10, colour peak).  Undo: AYARLAR row ACIK.
local M={FILE='Mods/GokuVisualPreview/charge_aura_color.txt',TUNE_FILE='Mods/GokuVisualPreview/charge_aura_tune.txt',STEP_MS=100,
 KEYS={'AuraHead','AuraLegs','Auralegs','AuraMain','AuraBodyMain','AuraStats','Aura','AuraSystem','ParticleSystem'},
 NAMES={'transformcolour','ColorAura','EnergyColour'},CASCADE={'Color','ColorParam','ParticleColor'},
 BRIGHT=2,BURST=.6,FAST=.1,EVERY=.25,SCAN=.5,MAX_LOG=8,
 COLORS={Gold_A={1,.95,.32},Gold_B={1,.92,.28},Gold_C={1,.9,.25},Gold_D={1,.6,.12},White={.85,.9,1},
  White_B_Stencil_Purple={.75,.45,1},Tourmaline_B={.55,.1,1},Tourmaline={1,.18,.6},Crimson={1,.04,.02},Vermilion={1,.12,.05},
  Appetite={.02,.5,1},Opal={.72,.82,1},Opal_B={.88,.92,1},Onyx={.35,.05,.6},Pink={1,.3,.7},BrolyGreen={.12,1,.025}},
 -- the legendary green of the canon (our F4 aura draws these with the Gold_C family)
 OVERRIDE={VegetaKaleBerserk='BrolyGreen',VegetaKaleBerserkSSJ3='BrolyGreen',VegetaKeflaLSSJ3='BrolyGreen'}}
M.version=2260
-- pure helpers --------------------------------------------------------------------------------------------------------------------------
function M.parseSetting(text)return tostring(text or''):lower():match('^%s*form')~=nil end -- true = FORMA GORE
function M.parseTune(text)
 local b=tonumber((tostring(text or''):match('[Bb][Rr][Ii][Gg][Hh][Tt]%s*=%s*([%d%.]+)')))
 if not b or b~=b then b=M.BRIGHT end;return math.max(.25,math.min(10,b))
end
-- form -> {r,g,b} peak 1 (nil = unknown form: nothing painted)
function M.colorOf(form,forms,shared)
 if type(form)~='string'then return nil end
 local rgb=shared and shared.uniqueNative and shared.uniqueNative[form]
 if not rgb then
  local fam=M.OVERRIDE[form]or(forms and forms[form])
  if not fam and shared and shared.donors then local d=shared.donors[form];fam=d and forms and forms[d]end
  rgb=fam and M.COLORS[fam]
 end
 if not rgb then return nil end
 local p=math.max(rgb[1],rgb[2],rgb[3],1e-3);return{rgb[1]/p,rgb[2]/p,rgb[3]/p}
end
function M.linear(rgb,k)return{R=rgb[1]*k,G=rgb[2]*k,B=rgb[3]*k,A=1}end
-- 16 little-endian bytes -> {R,G,B,A} (nil on bad input)
function M.bytesColor(b)
 if type(b)~='table'or #b<16 then return nil end
 local s={};for i=1,16 do local v=tonumber(b[i]);if not v or v<0 or v>255 then return nil end;s[i]=string.char(math.floor(v))end
 local ok,r,g,bl,a=pcall(string.unpack,'<ffff',table.concat(s));if not ok then return nil end
 for _,x in ipairs({r,g,bl,a})do if x~=x or math.abs(x)>1e6 then return nil end end
 return{R=r,G=g,B=bl,A=a}
end
-- what to do now: 'paint' | 'idle' | 'restore' (pure)
function M.decide(s)
 if not s.setting then return s.painted and'restore'or'idle'end
 if not s.charging then return'idle'end
 if s.f4 and s.nativeHidden then return'idle'end
 if not s.rgb then return'idle'end
 return'paint'
end
-- runtime -------------------------------------------------------------------------------------------------------------------------------
function M.new(o)
 o=o or{}
 local log=o.log or function()end;local Travel=o.travel;local clock=o.clock or os.clock
 local valid=o.valid or function(x)if x==nil then return false end;local ok,v=pcall(function()return x:IsValid()end);return ok and v==true end
 local read=o.read or function(p)local ok,f=pcall(io.open,p,'r');if not ok or not f then return nil end;local s=f:read('a');f:close();return s end
 local shared;pcall(function()shared=require('goku_shared_aura')end)
 local api={};local S={setting=false,setAt=-1e9,bright=M.BRIGHT,tuneAt=-1e9,painted={},cache={},charging=false,since=0,writeAt=-1e9,
  scanAt=-1e9,comps={},form=nil,logs=0,err=nil,ue=0}
 api.S=S
 local function L(s)pcall(log,'CHARGE_TINT '..s)end
 local function ue(f)S.ue=S.ue+1;return pcall(f)end
 local function prop(x,k)local v;local ok=ue(function()v=x:GetPropertyValue(k)end);if ok then return v end end
 local function fname(x)local v;pcall(function()v=x:GetFullName()end);return type(v)=='string'and v or tostring(x)end
 local function addr(x)local v;pcall(function()v=x:GetAddress()end);return v or fname(x)end
 function api.drop()S.cache={};S.comps={};S.painted={};S.charging=false end
 local function settings(now)
  if now-S.setAt<1 and now>=S.setAt then return end;S.setAt=now
  local on=M.parseSetting(read(M.FILE))
  if on~=S.setting then L('setting '..(on and'FORMA GORE'or'ACIK'))end;S.setting=on
  if now-S.tuneAt>=5 or now<S.tuneAt then S.tuneAt=now;S.bright=M.parseTune(read(M.TUNE_FILE))end
 end
 local function f4On()
  if o.enabled then local ok,v=pcall(o.enabled);if ok then return v==true end end
  local ok,v=pcall(function()return ModRef:GetSharedVariable('GokuAuraF4')end);return not(ok and v=='off')
 end
 local function actorsOf(st)
  local a=st and st.actor;if not valid(a)then return{}end
  local out={a};local r=prop(a,'PlayerReference');if valid(r)then out[2]=r end;return out
 end
 local function chargingNow(acts)
  local pawn,ref=acts[1],acts[2];if not pawn then return false end
  local p=prop(pawn,'PowerUp?')==true;local r=ref and prop(ref,'PowerUp?')==true or false
  local rule=o.aura and o.aura.chargeSignal
  if type(rule)=='function'then local ok,v=pcall(rule,p,r,ref~=nil);if ok then return v==true end end
  if ref then return p and r end;return p
 end
 -- the parameters a component really has (+ their current colour) from its OverrideParameters; nil when unreadable
 local function store(c)
  local out={};local okAll=pcall(function()
   local st=c:GetPropertyValue('OverrideParameters');local offs=st.SortedParameterOffsets;local data=st.ParameterData
   local n=offs:GetArrayNum();local dn=data:GetArrayNum()
   for i=1,math.min(n,64)do local e=offs[i];local nm=e.Name:ToString();local off=tonumber(e.Offset)
    local short=nm:match('^User%.(.+)$')
    if short and off then for _,want in ipairs(M.NAMES)do if want==short then
     local b={};if off+16<=dn then for k=1,16 do b[k]=data[off+k]end end
     out[short]=M.bytesColor(b)or false
    end end end
   end
  end)
  if okAll then return out end
 end
 local function niagaraOf(c)
  local n=S.niagaraCls;if n==nil then n=StaticFindObject and StaticFindObject('/Script/Niagara.NiagaraComponent')or false;S.niagaraCls=n end
  if n and valid(n)then local ok,v=pcall(function()return c:IsA(n)end);if ok then return v==true end end
  local ok,cn=pcall(function()return c:GetClass():GetFName():ToString()end);return ok and tostring(cn):find('Niagara',1,true)~=nil
 end
 local function rescan(acts)
  local list={}
  for _,a in ipairs(acts)do
   local ak=addr(a);local cached=S.cache[ak]
   if not cached then cached={};S.cache[ak]=cached
    for _,k in ipairs(M.KEYS)do local c=prop(a,k);if valid(c)then cached[#cached+1]={key=k,c=c,niagara=niagaraOf(c),actor=a}end end
   end
   for _,e in ipairs(cached)do if valid(e.c)then
    local act,vis=false,false;ue(function()act=e.c:IsActive()==true end);if act then ue(function()vis=e.c:IsVisible()==true end)end
    if act and vis then list[#list+1]=e end
   end end
  end
  S.comps=list
 end
 local function paintOne(e,lc)
  local key=fname(e.c);local p=S.painted[key]
  if not p then p={c=e.c,niagara=e.niagara,key=e.key,orig={}}
   if e.niagara then local st=store(e.c);p.names={}
    if st then for _,nm in ipairs(M.NAMES)do if st[nm]~=nil then p.names[#p.names+1]=nm;p.orig[nm]=st[nm]or nil end end
    else p.names={'transformcolour'};p.unread=true end
    if #p.names==0 then p.names={'transformcolour'}end
   else p.names=M.CASCADE end
   S.painted[key]=p
  end
  for _,nm in ipairs(p.names)do
   if p.niagara then ue(function()p.c:SetVariableLinearColor(FName('User.'..nm),lc)end)
   else ue(function()p.c:SetColorParameter(FName(nm),lc)end)end
  end
  return p
 end
 local function restoreAll(why)
  local n=0
  for key,p in pairs(S.painted)do
   if valid(p.c)then n=n+1
    for _,nm in ipairs(p.names)do local col=p.orig[nm]or{R=1,G=1,B=1,A=1}
     if p.niagara then ue(function()p.c:SetVariableLinearColor(FName('User.'..nm),col)end)
     elseif col then ue(function()p.c:SetColorParameter(FName(nm),col)end)end
    end
   end
   S.painted[key]=nil
  end
  L('restore ('..why..'): '..n..' component(s) back to their own colour')
 end
 function api.tick()
  local ok,e=pcall(function()
   local now=clock()
   settings(now)
   local anyPainted=next(S.painted)~=nil
   if not S.setting and not anyPainted then return end
   local st;pcall(function()st=o.state()end)
   local acts=S.setting and actorsOf(st)or{}
   local charging=S.setting and chargingNow(acts)or false
   local form=st and st.form
   local rgb=M.colorOf(form,o.aura and o.aura.forms,shared)
   local f4=charging and f4On()or false;local hidden=false
   if f4 and o.aura and type(o.aura.nativeHidden)=='function'then local okH,v=pcall(o.aura.nativeHidden,st);hidden=okH and v==true end
   local what=M.decide({setting=S.setting,painted=anyPainted,charging=charging,f4=f4,nativeHidden=hidden,rgb=rgb})
   if what=='restore'then restoreAll('ACIK');return end
   if what~='paint'then if S.charging then S.charging=false end;return end
   if not S.charging then S.charging=true;S.since=now;S.scanAt=-1e9;S.writeAt=-1e9;S.logged=false end
   if form~=S.form then if S.form then L('form '..tostring(S.form)..' -> '..tostring(form)..': new colour')end;S.form=form;S.writeAt=-1e9 end
   if now-S.scanAt>=M.SCAN or now<S.scanAt then S.scanAt=now;rescan(acts)end
   local gap=(now-S.since<M.BURST)and M.FAST or M.EVERY
   if now-S.writeAt<gap-1e-3 and now>=S.writeAt then return end;S.writeAt=now
   local lc=M.linear(rgb,S.bright);local done={}
   for _,c in ipairs(S.comps)do if valid(c.c)then local p=paintOne(c,lc);done[#done+1]=p end end
   if not S.logged and #done>0 and S.logs<M.MAX_LOG then S.logged=true;S.logs=S.logs+1
    local parts={}
    for _,p in ipairs(done)do local asset='?'
     if p.niagara then pcall(function()local x=p.c:GetAsset();if valid(x)then asset=x:GetFName():ToString()end end)
     else pcall(function()local x=p.c:GetPropertyValue('Template');if valid(x)then asset=x:GetFName():ToString()end end)end
     parts[#parts+1]=string.format('%s asset=%s %s=%s%s',p.key,asset,p.niagara and'niagara'or'cascade',table.concat(p.names,'/'),p.unread and' (store unreadable)'or'')
    end
    L(string.format('charge %s colour %.2f %.2f %.2f x%.2f: %s',tostring(form),rgb[1],rgb[2],rgb[3],S.bright,table.concat(parts,', ')))
   end
  end)
  if not ok then local m=tostring(e);if m~=S.err then S.err=m;L('error '..m)end end
 end
 function api.start()
  if api.started then return end;api.started=true
  if Travel and Travel.listen then Travel.listen(api.drop)end
  if Travel and Travel.loop then Travel.loop(M.STEP_MS,function()api.tick()end,'goku_charge_tint')end
  L('ready (AYARLAR > AURA > OYUN SARJ AURASI; file '..M.FILE..': form = FORMA GORE, else ACIK)')
 end
 return api
end
function M.start(o)if M.api then return M.api end;local api=M.new(o);api.start();M.api=api;return api end
return M
