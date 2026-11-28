-- Claude 2026-11-05 job 801 (user 11:39 '6 haric hepsini yap', item 1): COMPANION_RUSH - a friendly companion in a fight sometimes
-- (every 20-40 s, random, only with a target within 30 m and no beam running) performs one of ITS OWN hero's Sparking Zero rush
-- attacks from the job 781 pack (/Game/GokuRushAttacks, same clips / SE / voices and the same goku_rush_data timings as the player's
-- RUSH ATTACK). The clip plays on the visible companion body (the flight body while it flies, else the walking body), no camera cut;
-- phases SD dash-in -> HT strike (hit = target within 3.2 m in front) -> HD blows (the last launches) -> HI, or OT on a miss.
-- Damage through the same native route as the companion beams (goku_companion_skills api.damage: Health write + HealthSet + CheckDead).
-- Off: Mods/GokuMod/companion_rush.txt = off.
local M={MIN=20,MAX=40,RANGE=3000,HIT_X=8,ROOT='/Game/GokuRushAttacks',DATA='Mods/GokuKameMenu/Scripts/goku_rush_data.lua',
 LANG='Mods/GokuVisualPreview/voice_lang.txt',OFF='Mods/GokuMod/companion_rush.txt',TOAST='Mods/GokuKameMenu/toast.txt'}
-- Claude 2026-11-11 job 1414b: the energy finisher (last HD hit) x0.10 like the companion beams (BEAM_DMG); the SD dash-in ends 1.5 m
--  in front of a target within 9 m (log 10.11 20:33-20:40: 12 of 14 enemy rushes 'end miss').
M.FIN_BEAM=.1
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function rd(p)local f=io.open(p,'r');if not f then return nil end;local s=f:read('*a');f:close();return s end
-- Claude 2026-11-12 job 1425b RUSH_PARITY (user 10:30 'takip / rush combosu neredeyse tek atiyor'): a rush on the PLAYER (Numpad 3
--  rivals / sparring partner) hits like the normal rival melee: each blow = one normal parity hit (goku_companion_ai normalHit: native
--  Damage x parity k, +-10 %, no x8 / ratio / finisher / duo multipliers), the whole rush <= min(3 normal hits, 10 % of the player's max
--  health) spread over its blows. Rushes on NPCs / other companions unchanged. Log: COMPANION_RUSH player hit ...
M.P_HITS=3;M.P_SHARE=.10;M.pLogs=0
function M.playerAmount(s,raw,log)
 local b=s.pb
 if not b then
  local AI=package.loaded['goku_companion_ai'];local pl=s.skills and s.skills.playerOf and s.skills.playerOf(s.target)
  local hit;if type(AI)=='table'and AI.normalHit then local ok,v=pcall(AI.normalHit,s.e,s.e.actor,pl);if ok then hit=tonumber(v)end end
  if not(hit and hit>0 and hit<math.huge)then hit=(tonumber(s.e.hero.stats and s.e.hero.stats.damage)or 1)*(tonumber(s.e.hero.stats and s.e.hero.stats.vdk)or 1)end -- job 1491 VIRTUAL_STATS
  local mx=pl and tonumber(prop(pl,'HealthMaximumPlayer'))
  local budget=hit*M.P_HITS;if mx and mx>0 and mx<math.huge then budget=math.min(budget,mx*M.P_SHARE)end
  local n=1;for _,r in ipairs(s.def and s.def.HD or{})do n=n+#(r.hits or{})end
  b={hit=hit,left=budget,budget=budget,per=math.min(hit,budget/n),n=0,blows=n};s.pb=b
 end
 local x=b.per*(.9+.2*math.random());x=math.min(x,b.left);b.left=math.max(0,b.left-x);b.n=b.n+1
 if M.pLogs<40 and log then M.pLogs=M.pLogs+1;pcall(log,string.format('COMPANION_RUSH player hit %d/%d %.4g (was %.4g; normal hit %.4g, rush budget %.4g, left %.4g)',b.n,b.blows,x,tonumber(raw)or 0,b.hit,b.budget,b.left))end
 return x
end
local D
function M.data()
 if D then return D end
 local ok,d=pcall(dofile,M.DATA);D=(ok and type(d)=='table'and type(d.skills)=='table')and d or{heroes={},skills={}};return D
end
-- same hero mapping as GokuKameMenu goku_rush.hero (forms from the companion id OWN_<form>)
function M.hero(id)
 local form=(id or''):match('^OWN_(.+)$')or'Base'
 if form:find('^Broly')then return'Broly'end
 if form:find('^VegetaGogeta')then return'Gogeta'end
 if form:find('^VegetaVegito')then return'Vegito'end
 if form:find('^VegetaTrunks')then return'Trunks'end
 if form:find('^VegetaGohan')then return'Gohan'end
 if form:find('^VegetaMini')then return nil end
 if form:find('^Vegeta')then return'Vegeta'end
 if form:find('^Black')then return'Goku'end -- job 1434b BLACK_COMPANION: no Black SZ rush set -> Goku's rush moves (SFX only, see ownVoiceless)
 return'Goku'
end
-- job 1347: Kale / Caulifla / Kefla borrow the Vegeta rush moves but have no SZ rush voice of their own: SFX only (like goku_rush, job 1345)
function M.ownVoiceless(id)local f=(id or''):match('^OWN_(.+)$')or'';return(f:find('^VegetaKale')or f:find('^VegetaCaulifla')or f:find('^VegetaKefla')or f:find('^Black'))~=nil end -- job 1434b BLACK_COMPANION: Black = no Goku rush voice
-- job 1350: rush gap from the difficulty (KOLAY 30-50, NORMAL 20-40, ZOR 10-20, EFSANE 6-12 s); enemies rush the player too
local function gap()
 local lo,hi=M.MIN,M.MAX;pcall(function()local L=require('goku_companion_difficulty').get();lo=tonumber(L.rushMin)or lo;hi=tonumber(L.rushMax)or hi end)
 return lo+math.random()*math.max(0,hi-lo),hi
end
M.gap=gap
-- Claude 2026-11-07 job 1374 SKY_FIX (log 12:13-12:15 'COMPANION_SKYGUARD GOKU - BASE 152 m above the player [mode=3 ... rush=0000_33_ULT]'):
--  the SZ rush clips carry vertical root motion; in Falling mode it lifted the body ~150 m. During a rush the body never rises above
--  max(start Z, target Z) + Z_SLACK (vertical speed cleared); at the end GravityScale (when 0) and Walking (when not flying) come back.
M.Z_SLACK=100
function M.zStart(s,a)
 local ok,A=pcall(function()return a:K2_GetActorLocation()end);if ok and A and tonumber(A.Z)then s.z0=A.Z end
 pcall(function()local cm=a:GetPropertyValue('CharacterMovement');s.grav=tonumber(cm:GetPropertyValue('GravityScale'))end)
end
function M.holdZ(s,a,tgt)
 if not s or not s.z0 then return false end
 local P=a:K2_GetActorLocation();local top=s.z0
 -- the target height counts live in the dash-in (SD) and for the player; an NPC target is pinned to our height in HD (no ratchet)
 if tgt and(s.player or s.phase=='SD'or not s.tz)then local ok,q=pcall(function()return tgt:K2_GetActorLocation()end);if ok and q and tonumber(q.Z)then s.tz=q.Z end end
 if s.tz then top=math.max(top,s.tz)end
 top=top+M.Z_SLACK
 if not(tonumber(P.Z)and P.Z>top)then return false end
 local over=P.Z-top
 pcall(function()a:K2_SetActorLocation({X=P.X,Y=P.Y,Z=top},false,{},true)end)
 pcall(function()local cm=a:GetPropertyValue('CharacterMovement');local v=cm:GetPropertyValue('Velocity');cm:SetPropertyValue('Velocity',{X=v.X,Y=v.Y,Z=math.min(0,v.Z)})end)
 s.zFix=(s.zFix or 0)+1;s.zMax=math.max(s.zMax or 0,over);return true
end
function M.restoreMove(e,s)
 local a=e and e.actor;if not valid(a)then return end;local cm=prop(a,'CharacterMovement');if not valid(cm)then return end
 local g=tonumber(prop(cm,'GravityScale'));if g and g<=0 then local back=(s and tonumber(s.grav)and s.grav>0)and s.grav or 1;pcall(function()cm:SetPropertyValue('GravityScale',back)end)end
 local mode=prop(cm,'MovementMode')
 if not e.fbOn and mode==3 then pcall(function()cm:SetMovementMode(1,0)end)end -- Falling (not flying) -> Walking (falls on by itself without floor)
 pcall(function()local v=cm:GetPropertyValue('Velocity');if tonumber(v.Z)and v.Z>0 then cm:SetPropertyValue('Velocity',{X=v.X,Y=v.Y,Z=0})end end)
end
function M.new(log)
 local api={};local cache={};local retained;local gs
 local function find(path,class)
  local o=cache[path];if valid(o)then return o end
  do local okP,SP=pcall(require,'goku_skill_preload') -- Claude 2026-11-14 job 1492 SKILL_PRELOAD: no load inside a companion rush
   if okP and type(SP)=='table'then o=SP.get(path,class);if valid(o)then cache[path]=o;return o end;return nil end end
  o=StaticFindObject(path)
  if not valid(o)then local p,n=path:match('^(.*)%.([^%.]+)$');pcall(function()o=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path),PackageName=FName(p),PackagePath=FName(p:match('(.+)/[^/]+$')),AssetName=FName(n),AssetClass=FName(class)})end)end
  if valid(o)then cache[path]=o;return o end
 end
 local function preload()
  if valid(retained)then return true end
  local p=M.ROOT..'/Runtime/GokuRushAttacksLibrary';local src=StaticFindObject(p..'.GokuRushAttacksLibrary');if not valid(src)then return false end -- job 1492: was a synchronous load of the WHOLE rush library on the first companion rush
  pcall(function()retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuRushAttacksRetainedC'),0x80,0,false,false,src)end)
  return valid(retained)
 end
 local function clip(kind,name)return name and find(M.ROOT..'/Animations/'..kind..'/'..name..'.'..name,'AnimSequence')end
 local function lang()local v=(rd(M.LANG)or''):match('%u%u');return(v=='JP'or v=='US')and v or'US'end
 local function sound(path,actor)
  local s=find(path,'SoundWave');if not s then return end;gs=valid(gs)and gs or StaticFindObject('/Script/Engine.Default__GameplayStatics')
  pcall(function()gs:SpawnSoundAttached(s,prop(actor,'RootComponent'),FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,1.6,1,0,nil,nil,true)end)
 end
 local function kindOf(mesh)
  local sk;pcall(function()sk=mesh:GetPropertyValue('SkeletalMesh'):GetPropertyValue('Skeleton'):GetFullName()end)
  if sk and(sk:find('UE4_Mannequin',1,true)or sk:find('SuperheroFlight',1,true))then return'Flight'end
  return'ALS'
 end
 -- the body the player sees: the flight body while it is shown, else the walking body
 local function body(e,skills)
  if e.fbOn and valid(e.fb)then return e.fb,'Flight','Interaction'end
  local m=prop(e.actor,'Mesh');if not valid(m)then return nil end
  local slot=e.alsOn and'FullBody'or(skills and skills.slot and skills.slot())or'DefaultSlot'
  return m,kindOf(m),slot
 end
 local function playOn(s,row)
  if not row or not valid(s.mesh)then return end
  local a=clip(s.kind,row.a);if not a then return end
  pcall(function()s.mesh:GetAnimInstance():PlaySlotAnimationAsDynamicMontage(a,FName(s.slot),.08,.15,row.r or 1,1,-1,0)end)
 end
 local function sounds(s,phase,t)
  for kind,tbl in pairs({sfx=s.def.sfx,voice=(not M.ownVoiceless(s.e.hero and s.e.hero.id))and s.def.voice or nil})do
   for i,x in ipairs(tbl and tbl[phase]or{})do local k=kind..phase..i
    if not s.done[k]and t>=x.t then s.done[k]=true
     if kind=='sfx'then sound(M.ROOT..'/SFX/'..x.id..'.'..x.id,s.e.actor)
     else local L=s.lang;local id=x.id:gsub('^RV_%u%u_','RV_'..L..'_');local pth=M.ROOT..'/Voice/'..L..'/'..id..'.'..id
      if L~='US'and not find(pth,'SoundWave')then id=x.id:gsub('^RV_%u%u_','RV_US_');pth=M.ROOT..'/Voice/US/'..id..'.'..id end
      sound(pth,s.e.actor)end
    end
   end
  end
 end
 local function hit(s,mult,push)
  local t=s.target;if not valid(t)or not s.skills or not s.skills.damage then return end
  local amount=(s.e.hero.stats and s.e.hero.stats.damage or 1)*(s.e.hero.stats and tonumber(s.e.hero.stats.vdk)or 1)*M.HIT_X*mult*(s.e.duoUntil and s.vt<s.e.duoUntil and 2 or 1)
  if s.player then amount=M.playerAmount(s,amount,log);if not(amount>0)then return end end -- job 1425b RUSH_PARITY
  pcall(s.skills.damage,t,amount,s.e.actor,s.vt) -- job 1352: attacker + time (player damage through the native event)
  if push>0 and not s.player then pcall(function()local P=s.e.actor:K2_GetActorLocation();local q=t:K2_GetActorLocation();local dx,dy=q.X-P.X,q.Y-P.Y;local l=math.sqrt(dx*dx+dy*dy)
   if l>1 then t:LaunchCharacter({X=dx/l*push,Y=dy/l*push,Z=push*.17},true,true)end end)end
 end
 local function finish(e,why)
  local s=e.rushS;if not s then return end;e.rushS=nil
  pcall(function()s.mesh:GetAnimInstance():Montage_Stop(.15,nil)end)
  pcall(M.restoreMove,e,s) -- job 1374 SKY_FIX
  e.rushNext=s.vt+gap() -- job 1350
  log('COMPANION_RUSH '..s.id..' end '..tostring(why)..(s.zFix and string.format(' (z-lock %d x, max +%.1f m)',s.zFix,(s.zMax or 0)/100)or''))
 end
 function api.cancel(e)if e.rushS then finish(e,'cancel')end end
 function api.active(e)return e.rushS~=nil end
 local function step(e,vt)
  local s=e.rushS;local dt=math.min(.1,math.max(0,vt-s.last));s.last=vt;s.vt=vt
  local a=e.actor;if not valid(a)or not valid(s.mesh)then finish(e,'actor');return false end
  local tgt=valid(s.target)and prop(s.target,'dead?')~=true and s.target or nil
  pcall(M.holdZ,s,a,tgt) -- job 1374 SKY_FIX: no vertical root motion upwards
  local t=vt-s.pt;local def=s.def;local P=a:K2_GetActorLocation();local F=a:GetActorForwardVector()
  sounds(s,s.phase=='HD'and(s.hdKey or'HD1P')or s.phase,t)
  if s.phase=='SD'then
   if tgt then local q=tgt:K2_GetActorLocation();local dx,dy,dz=q.X-P.X,q.Y-P.Y,q.Z-P.Z;local l=math.sqrt(dx*dx+dy*dy)
    if l>1 then pcall(function()a:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(dy,dx)),Roll=0},false)end)end
    if l>170 then local st=math.min(l-170,4500*dt);pcall(function()a:K2_SetActorLocation({X=P.X+dx/l*st,Y=P.Y+dy/l*st,Z=P.Z+dz*(st/math.max(1,l))},false,{},true)end)end
   end
   if t>=(def.SD.d or 1)then -- job 1414b RUSH_SNAP
    if tgt then pcall(function()local q=tgt:K2_GetActorLocation();local B=a:K2_GetActorLocation();local dx,dy=q.X-B.X,q.Y-B.Y;local l=math.sqrt(dx*dx+dy*dy)
     if l>160 and l<900 then a:K2_SetActorLocation({X=q.X-dx/l*150,Y=q.Y-dy/l*150,Z=math.abs(q.Z-B.Z)<250 and B.Z or q.Z},false,{},true);a:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(dy,dx)),Roll=0},false)end end)end
    s.phase='HT';s.pt=vt;playOn(s,def.HT)end
  elseif s.phase=='HT'then
   if not s.checked and t>=math.min(def.HT.hit or .35,def.HT.d or .5)then
    s.checked=true;local ok=false
    if tgt then local q=tgt:K2_GetActorLocation();local dx,dy=q.X-P.X,q.Y-P.Y;local l=math.sqrt(dx*dx+dy*dy);ok=l<=320 and(dx*F.X+dy*F.Y)/math.max(1,l)>.25 end
    if ok and def.HD and #def.HD>0 then hit(s,1,0);s.phase='HD';s.pt=vt;s.hdi=1;s.hdKey=def.HD[1].ph;playOn(s,def.HD[1])
    else s.phase='OT';s.pt=vt;playOn(s,def.OT or def.HI)end
   end
  elseif s.phase=='HD'then
   local row=def.HD[s.hdi];local last=s.hdi==#def.HD
   if tgt and not s.launched and not s.player then pcall(function()tgt:K2_SetActorLocation({X=P.X+F.X*130,Y=P.Y+F.Y*130,Z=P.Z},false,{},true)end)
    pcall(function()local cm=prop(tgt,'CharacterMovement');if valid(cm)then cm:SetPropertyValue('Velocity',{X=0,Y=0,Z=0})end end)end
   for i,h in ipairs(row.hits or{})do local k=s.hdi..':'..i
    if not s.hits[k]and t>=h.t then s.hits[k]=true;local fin=last and i==#row.hits;if fin then s.launched=true end
     hit(s,math.max(.5,(h.ratio or .3)*6)*(fin and 2*M.FIN_BEAM or 1),fin and 3400 or 0)end
   end
   if t>=(row.d or 1)then
    if not last then s.hdi=s.hdi+1;s.pt=vt;s.hdKey=def.HD[s.hdi].ph;playOn(s,def.HD[s.hdi])
    else s.phase='HI';s.pt=vt;playOn(s,def.HI)end
   end
  else
   local row=s.phase=='HI'and def.HI or(def.OT or def.HI)
   if t>=((row and row.d)or .8)then finish(e,s.phase=='HI'and'done'or'miss');return false end
  end
  return true
 end
 -- called by goku_companions every tick before the beams; true while a rush owns the body
 function api.tick(e,vt,target,busy,skills)
  if e.rushS then local ok,r=pcall(step,e,vt);if not ok then log('COMPANION_RUSH error '..tostring(r));finish(e,'error');return false end;return r==true end
  if not busy or not valid(target)then return false end -- job 1350: enemies (and the sparring partner) rush too
  do local g,hi=gap();if not e.rushNext or(e.rushHi~=hi and e.rushNext>vt+hi+1)then e.rushNext=vt+g;e.rushHi=hi;return false end;e.rushHi=hi end -- difficulty change: re-roll a too far gap
  if vt<e.rushNext then return false end
  if e.skills and e.skills.state and e.skills.state~='idle'then return false end
  if(rd(M.OFF)or''):find('off')then e.rushNext=vt+10;return false end
  local A=e.actor:K2_GetActorLocation();local q=target:K2_GetActorLocation()
  if(q.X-A.X)^2+(q.Y-A.Y)^2+(q.Z-A.Z)^2>M.RANGE^2 then e.rushNext=vt+2;return false end
  local hero=M.hero(e.hero and e.hero.id);local ids=hero and M.data().heroes[hero]
  if not ids or #ids==0 then e.rushNext=vt+60;return false end
  local id=ids[math.random(#ids)];local def=M.data().skills[id];if not def or not def.SD then e.rushNext=vt+5;return false end
  preload()
  local mesh,kind,slot=body(e,skills);if not valid(mesh)then e.rushNext=vt+5;return false end
  do local okP,SP=pcall(require,'goku_skill_preload') -- Claude 2026-11-14 job 1492 SKILL_PRELOAD: only a rush whose clips are resident starts; the family's rushes load while idle
   if okP and type(SP)=='table'then
    local function clipsOf(d)local c={};local function walk(t)for k,v in pairs(t)do if k=='a'and type(v)=='string'then c[#c+1]=M.ROOT..'/Animations/'..kind..'/'..v..'.'..v elseif type(v)=='table'and k~='cam'and k~='sfx'and k~='voice'then walk(v)end end end;walk(d);return c end
    local function has(d)for _,p in ipairs(clipsOf(d))do if not SP.has(p)then return false end end;return true end
    if not e.rushWarm then e.rushWarm=true;for _,i2 in ipairs(ids)do local d2=M.data().skills[i2];if d2 then for _,p in ipairs(clipsOf(d2))do SP.want(p,'AnimSequence')end end end end
    if not has(def)then local alt;for _,i2 in ipairs(ids)do local d2=M.data().skills[i2];if d2 and d2.SD and has(d2)then alt=i2;break end end
     if not alt then for _,p in ipairs(clipsOf(def))do SP.want(p,'AnimSequence',true)end;e.rushNext=vt+3;return false end;id=alt;def=M.data().skills[alt] end
   end end
  if not clip(kind,def.SD.a)then e.rushNext=vt+60;log('COMPANION_RUSH clips missing '..kind..' '..id);return false end
  pcall(function()local acm=prop(e.actor,'CharacterMovement');acm:StopMovementImmediately()end)
  e.rushS={e=e,id=id,def=def,mesh=mesh,kind=kind,slot=slot,target=target,phase='SD',pt=vt,last=vt,vt=vt,done={},hits={},lang=lang(),skills=skills,player=(skills and skills.playerOf and skills.playerOf(target))~=nil}
  M.zStart(e.rushS,e.actor) -- job 1374 SKY_FIX
  playOn(e.rushS,def.SD)
  pcall(function()local f=io.open(M.TOAST,'a');if f then f:write(tostring(e.hero.skin and e.hero.skin.title or hero)..': '..(def.name or id)..'|.6,.9,1|2\n');f:close()end end)
  log('COMPANION_RUSH '..id..' start ('..hero..', '..kind..'/'..slot..')')
  return true
 end
 return api
end
return M
