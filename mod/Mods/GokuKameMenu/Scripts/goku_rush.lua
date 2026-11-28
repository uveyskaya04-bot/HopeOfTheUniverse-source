-- Claude 2026-11-05 job 781 (user 09:30/09:35 RUSH ATTACK): Sparking Zero rush supers of our heroes on OUR bodies.
-- H with a locked-on (or the nearest) enemy plays the rush picked in the Ki menu RUSH ATTACK panel for the current HERO (pools per hero,
-- every SZ variant of that character; Mods/GokuKameMenu/rush_choice.txt "<hero>=<skill id>"). Phases like SZ: SD dash-in -> HT strike
-- (hit = enemy within 3 m in front) -> HD blows (SequentialAttack notifies; the last launches) -> HI recovery, or OT on a miss.
-- Clips: /Game/GokuRushAttacks/Animations/<ALS|Flight>/<SZ clip>, SE /Game/GokuRushAttacks/SFX/<id>, voice /Game/GokuRushAttacks/Voice/<lang>/<id>
-- (ZZ_GokuRushAttacks_P), timings + cut cameras from goku_rush_data (generated from the SZ montages / LSCAM / LSSND). Damage through
-- kamehameha_mana.damage like the beams; job 1080: every blow = 100 x Strength (MeleeNumberStatF). Cooldown 8 s. Off: Mods/GokuKameMenu/rush.txt = off.
-- Claude 2026-11-05 job 1021 (freeze on H, user 19:03/19:09): no whole-library load on the key press any more (it synchronously
-- loaded every rush clip / SE / voice of all 47 skills inside the key handler); only the picked skill's assets load, each timed, and the
-- press logs 'RUSH press' first. With the ZAMAN world slowed (global dilation < 0.5) camera blends are instant (a .12 s blend is
-- 33 h of world time at x1e-6).
-- Claude 2026-11-05 job 1060 (user 20:15 'kameralar standart, Goku'yu takip etmiyor'): the SZ LSCAM rows were placed relative to the
-- attacker's START point, so during our dash (pawn moved up to 45 m/s toward the target) the camera stayed behind. Now each track is
-- corrected by (real body motion - SZ look-target drift): when our body moves like SZ the camera is exactly SZ's, when it moves
-- differently (our dash, in-place clips, flight) the shot follows the body. Hard cuts in the 30 Hz LSCAM data are stepped, not
-- interpolated. Skills without SZ camera data (14 of 47) get a dynamic per-phase camera (close low chase on SD, side shot on HT,
-- orbit on HD, pull-back on the finisher). Small camera shake on every blow.
local M={COOLDOWN=8,ROOT='/Game/GokuRushAttacks',CHOICE='Mods/GokuKameMenu/rush_choice.txt',OFF='Mods/GokuKameMenu/rush.txt',LANG='Mods/GokuVisualPreview/voice_lang.txt'}
local Travel=require('goku_travel_guard')
local okD,D=pcall(require,'goku_rush_data');if not okD then D={heroes={},skills={}}end
M.data=D
local log=function(s)print('[GokuKameMenu] '..s..'\n')end
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function rd(p)local f=io.open(p,'r');if not f then return nil end;local s=f:read('*a');f:close();return s end
local function toast(t,c,s)local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write(t..'|'..(c or'1,.8,.2')..'|'..(s or 2.5)..'\n');f:close()end end
-- hero of the current form (Goku Black has no SZ rush set here)
function M.hero(form)
 form=form or'Base'
 if form:find('^Broly')then return'Broly'end
 if form:find('^VegetaGogeta')then return'Gogeta'end
 if form:find('^VegetaVegito')then return'Vegito'end
 if form:find('^VegetaTrunks')then return'Trunks'end
 if form:find('^VegetaGohan')then return'Gohan'end
 if form:find('^VegetaMini')then return nil end
 if form:find('^Vegeta')then return'Vegeta'end
 if form:find('^Black')then return nil end
 return'Goku'
end
-- job 1082 (user 20:23): the SZ energy supers (goku_energy, job 1081) share this picker, the choice file and H; ids start with 'E_'.
-- job 1135 (user 22:05): the 60 SZ energy supers were REMOVED (moved to V:\9DaysGokuBuildCache\removed-20261105\energy-supers); E() never loads them.
local function E()return nil end
local function isE(id)return type(id)=='string'and id:sub(1,2)=='E_'end
function M.list(hero)
 local ids={};for _,id in ipairs(hero and D.heroes[hero]or{})do ids[#ids+1]=id end
 local e=E();if e then for _,id in ipairs(e.list(hero))do ids[#ids+1]=id end end
 return ids
end
local choice
local function loadChoice()choice={};for l in(rd(M.CHOICE)or''):gmatch('[^\n]+')do local h,id=l:match('^(%w+)=(.+)$');if h then choice[h]=id end end end
function M.selected(hero)if not choice then loadChoice()end;local id=choice[hero];if id and(D.skills[id]or(isE(id)and E()and E().has(id)))then return id end;local l=M.list(hero);return l[1]end
function M.select(hero,id)if not choice then loadChoice()end;choice[hero]=id;pcall(function()M.warm(hero,true)end) -- job 1492 SKILL_PRELOAD: the new pick loads while idle
 local f=io.open(M.CHOICE,'w');if f then for h,v in pairs(choice)do f:write(h..'='..v..'\n')end;f:close()end end
function M.name(id)if isE(id)then local e=E();return e and e.name(id)or id end;local s=D.skills[id];return s and(s.name or id)or'?'end
-- assets
local cache={}
local function find(path,class)
 local o=cache[path];if valid(o)then return o end
 do local okP,SP=pcall(require,'goku_skill_preload') -- Claude 2026-11-14 job 1492 SKILL_PRELOAD: no load on the H press / during the rush
  if okP and type(SP)=='table'then o=SP.get(path,class);if valid(o)then cache[path]=o;return o end;return nil end end
 local t0=os.clock()
 o=StaticFindObject(path)
 if not valid(o)then local p,n=path:match('^(.*)%.([^%.]+)$');pcall(function()o=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path),PackageName=FName(p),PackagePath=FName(p:match('(.+)/[^/]+$')),AssetName=FName(n),AssetClass=FName(class)})end)end
 local dt=os.clock()-t0;if dt>.25 then log(string.format('RUSH slow load %.2f s %s',dt,path))end
 if valid(o)then cache[path]=o;return o end
end
local retained
function M.preload(full) -- job 1021: only with full=true (never from the key press)
 if not full then return true end
 if valid(retained)then return true end
 local p=M.ROOT..'/Runtime/GokuRushAttacksLibrary';local src=find(p..'.GokuRushAttacksLibrary','ObjectLibrary');if not valid(src)then return false end
 retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuRushAttacksRetained'),0x80,0,false,false,src);return valid(retained)
end
local function clip(kind,name)return find(M.ROOT..'/Animations/'..kind..'/'..name..'.'..name,'AnimSequence')end
local function lang()local v=(rd(M.LANG)or''):match('%u%u');return(v=='JP'or v=='US')and v or'US'end
-- Claude 2026-11-14 job 1492 SKILL_PRELOAD: every clip / SE / voice of one rush; warm = queue the picked rush of a hero for the idle loader
function M.assets(def,kind,L)
 local clips,sounds={},{}
 local function walk(t)for k,v in pairs(t)do if k=='a'and type(v)=='string'then clips[#clips+1]=M.ROOT..'/Animations/'..kind..'/'..v..'.'..v elseif type(v)=='table'and k~='cam'and k~='sfx'and k~='voice'then walk(v)end end end
 walk(def)
 for _,list in pairs(def.sfx or{})do for _,e in ipairs(list)do sounds[#sounds+1]=M.ROOT..'/SFX/'..e.id..'.'..e.id end end
 for _,list in pairs(def.voice or{})do for _,e in ipairs(list)do local id=tostring(e.id):gsub('^RV_%u%u_','RV_'..(L or'US')..'_');sounds[#sounds+1]=M.ROOT..'/Voice/'..(L or'US')..'/'..id..'.'..id end end
 return clips,sounds
end
function M.warm(hero,front)
 local ok,SP=pcall(require,'goku_skill_preload');if not ok or type(SP)~='table'then return end
 local id=M.selected(hero);local def=id and D.skills[id];if not def then return end
 for _,kind in ipairs({'ALS','Flight'})do local c,s=M.assets(def,kind,lang());for _,p in ipairs(c)do SP.want(p,'AnimSequence',front)end;for _,p in ipairs(s)do SP.want(p,'SoundWave',front)end end
end
local gs
local function play2d(path,actor)
 local s=find(path,'SoundWave');if not s then return end;gs=valid(gs)and gs or StaticFindObject('/Script/Engine.Default__GameplayStatics')
 pcall(function()local c=gs:SpawnSoundAttached(s,prop(actor,'RootComponent'),FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,2.0,1,0,nil,nil,true)end)
end
local function kindOf(mesh)
 local sk;pcall(function()sk=mesh:GetPropertyValue('SkeletalMesh'):GetPropertyValue('Skeleton'):GetFullName()end)
 if sk and(sk:find('UE4_Mannequin',1,true)or sk:find('SuperheroFlight',1,true))then return'Flight'end
 return'ALS'
end
local function playOn(mesh,row,kind)
 if not row or not valid(mesh)then return end
 local a=clip(kind,row.a);if not a then log('RUSH clip missing '..kind..' '..tostring(row.a));return end
 pcall(function()mesh:GetAnimInstance():PlaySlotAnimationAsDynamicMontage(a,FName(kind=='Flight'and'Interaction'or'FullBody'),.08,.15,row.r or 1,1,-1,0)end)
end
-- camera (SZ LSCAM rows {t,camX,camY,camZ,lookX,lookY,lookZ,fov} relative to the attacker's start, like dbsz_nhf_cam)
local cam={}
local function quatPY(P,Y,R)
 local hp,hy,hr=math.rad(P)/2,math.rad(Y)/2,math.rad(R)/2
 local SP,CP,SY,CY,SR,CR=math.sin(hp),math.cos(hp),math.sin(hy),math.cos(hy),math.sin(hr),math.cos(hr)
 return{X=CR*SP*SY-SR*CP*CY,Y=-CR*SP*CY-SR*CP*SY,Z=CR*CP*SY-SR*SP*CY,W=CR*CP*CY+SR*SP*SY}
end
local function camActor(pawn)
 if valid(cam.a)then return cam.a end
 gs=valid(gs)and gs or StaticFindObject('/Script/Engine.Default__GameplayStatics');local cls=StaticFindObject('/Script/Engine.CameraActor')
 local T={Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}};local a
 pcall(function()a=gs:BeginDeferredActorSpawnFromClass(pawn,cls,T,1,pawn);gs:FinishSpawningActor(a,T)end)
 if valid(a)then cam.a=a;cam.c=prop(a,'CameraComponent')end;return cam.a
end
local function camSample(rows,t)
 if t<=rows[1][1]then return rows[1]end;if t>=rows[#rows][1]then return rows[#rows]end
 for i=1,#rows-1 do local a,b=rows[i],rows[i+1];if a[1]<=t and t<=b[1]then
  local d=math.sqrt((b[2]-a[2])^2+(b[3]-a[3])^2+(b[4]-a[4])^2);if d>120 then return a end -- job 1060: hard cut, no swoop
  local u=(t-a[1])/math.max(1e-6,b[1]-a[1]);local r={};for k=1,8 do r[k]=a[k]+(b[k]-a[k])*u end;return r end end
 return rows[#rows]
end
-- job 1060: body tracking + shake + dynamic fallback
local function bodyPos(s)
 local p;pcall(function()p=s.mesh:GetSocketLocation(FName('pelvis'))end)
 if not p or not p.X or(p.X==0 and p.Y==0 and p.Z==0)then pcall(function()p=s.pawn:K2_GetActorLocation()end)end
 return p
end
local function toWorld(o,x,y,z)local c,sn=math.cos(math.rad(o.yaw)),math.sin(math.rad(o.yaw));return{X=o.X+x*c-y*sn,Y=o.Y+x*sn+y*c,Z=o.Z+z}end
local function lookRot(w,l,fallbackYaw)
 local dx,dy,dz=l.X-w.X,l.Y-w.Y,l.Z-w.Z;local hd=math.sqrt(dx*dx+dy*dy)
 local Y=hd>1 and math.deg(math.atan(dy,dx))or fallbackYaw;local P=math.deg(math.atan(dz,math.max(1,hd)));return P,Y
end
local function shake(s,w)
 if not s.shake then return w end;local a=os.clock()-s.shake;if a>.22 then return w end
 local k=12*(1-a/.22);return{X=w.X+(math.random()*2-1)*k,Y=w.Y+(math.random()*2-1)*k,Z=w.Z+(math.random()*2-1)*k*.7}
end
local function camSet(s,w,l,fov)
 local P,Y=lookRot(w,l,s.origin.yaw);w=shake(s,w)
 pcall(function()cam.a:K2_SetActorTransform({Translation=w,Rotation=quatPY(P,Y,0),Scale3D={X=1,Y=1,Z=1}},false,{},true)end)
 if valid(cam.c)then pcall(function()cam.c:SetFieldOfView(math.max(5,math.min(120,fov)))end)end
end
-- job 1061 (user 20:42 'kamera takibi kotu'): DINAMIK mode (default) frames both fighters through goku_rush_cam; SZ mode = job 1060 path
local RCm
local function RC()if RCm==nil then local ok,m=pcall(require,'goku_rush_cam');RCm=ok and type(m)=='table'and m or false end;if RCm and RCm.enabled()then return RCm end end
local function camPlace(s,rows,t,dt)
 local rc=RC();if rc then rc.place(s,rows,t,dt,cam);return end
 if not rows or #rows==0 or not valid(cam.a)then return end
 local o=s.origin;local r=camSample(rows,t)
 local B=bodyPos(s)
 if s.trk~=rows then s.trk=rows;s.b0=B;local r0=camSample(rows,t);s.l0=toWorld(o,r0[5],r0[6],r0[7]);s.corr=s.corr or{X=0,Y=0,Z=0}end
 local L=toWorld(o,r[5],r[6],r[7])
 local want={X=0,Y=0,Z=0}
 if B and s.b0 then want={X=(B.X-s.b0.X)-(L.X-s.l0.X),Y=(B.Y-s.b0.Y)-(L.Y-s.l0.Y),Z=(B.Z-s.b0.Z)-(L.Z-s.l0.Z)}
  local m=math.sqrt(want.X^2+want.Y^2+want.Z^2);if m>2500 then local f=2500/m;want={X=want.X*f,Y=want.Y*f,Z=want.Z*f}end end
 local c=s.corr;local k=math.min(1,(dt or .016)*12);c.X=c.X+(want.X-c.X)*k;c.Y=c.Y+(want.Y-c.Y)*k;c.Z=c.Z+(want.Z-c.Z)*k
 local w=toWorld(o,r[2],r[3],r[4]);w={X=w.X+c.X,Y=w.Y+c.Y,Z=w.Z+c.Z};L={X=L.X+c.X,Y=L.Y+c.Y,Z=L.Z+c.Z}
 camSet(s,w,L,r[8])
end
-- dynamic camera for skills without SZ camera data (positions in cm around the real bodies, smoothed)
local function camDyn(s,ph,t,dt)
 local rc=RC();if rc then rc.place(s,nil,t,dt,cam);return end
 if not valid(cam.a)then return end
 local B=bodyPos(s);if not B then return end
 local q;if valid(s.target)then pcall(function()q=s.target:K2_GetActorLocation()end)end
 local yaw=s.origin.yaw;pcall(function()yaw=s.pawn:K2_GetActorRotation().Yaw end)
 local c,sn=math.cos(math.rad(yaw)),math.sin(math.rad(yaw));local F={X=c,Y=sn};local R={X=-sn,Y=c}
 local w,l,fov
 if ph=='SD'then
  w={X=B.X-F.X*300+R.X*110,Y=B.Y-F.Y*300+R.Y*110,Z=B.Z+35};l={X=B.X+F.X*250,Y=B.Y+F.Y*250,Z=B.Z+10};fov=58
 else
  local M2=q and{X=(B.X+q.X)/2,Y=(B.Y+q.Y)/2,Z=(B.Z+q.Z)/2+10}or{X=B.X+F.X*80,Y=B.Y+F.Y*80,Z=B.Z+10}
  local ang,dist,h=90,330,60
  if ph=='HD'then ang=90+28*t;h=60+25*math.sin(t*1.3)end
  if s.launched or ph=='HI'or ph=='OT'then ang=(s.lastAng or 120)+6*t;dist=680;h=220;fov=62 end
  s.lastAng=ang
  local a=math.rad(yaw+ang);w={X=M2.X+math.cos(a)*dist,Y=M2.Y+math.sin(a)*dist,Z=M2.Z+h};l=M2;fov=fov or 50
 end
 local p=s.dynW;local k=math.min(1,(dt or .016)*7)
 if p then w={X=p.X+(w.X-p.X)*k,Y=p.Y+(w.Y-p.Y)*k,Z=p.Z+(w.Z-p.Z)*k}end;s.dynW=w
 camSet(s,w,l,fov)
end
-- target + damage (same formula as the DBSZ heavy hit / beams)
-- job 1022 (freeze on H, root cause): ipairs() over the UE4SS TArray userdata returned by GetPropertyValue('Tags') never ends (the
-- userdata's index never yields nil), so the very first friendly(LockONActor) check spun until the watchdog (8 s). Now: native
-- ActorHasTag, else ForEach over the TArray, else a hard bound of 64 entries.
local TAG_COMP
local function tagged(a)
 local yes
 pcall(function()TAG_COMP=TAG_COMP or FName('GokuCompanion');yes=a:ActorHasTag(TAG_COMP)==true end)
 if yes~=nil then return yes end
 yes=false
 local arr=prop(a,'Tags');if not arr then return false end
 local function chk(t)local ok,s=pcall(function()local v=t;if type(t)=='userdata'and t.get then v=t:get()end;return v:ToString()end);if ok and s=='GokuCompanion'then yes=true end end
 if type(arr)=='userdata'and arr.ForEach then pcall(function()arr:ForEach(function(_,t)chk(t)end)end);return yes end
 if type(arr)=='table'then for i=1,math.min(#arr,64)do chk(arr[i])end end
 return yes
end
-- job 1359: only FRIENDLY companions (RealmAlly) are skipped; an enemy / sparring DB character from the Numpad 3 menu is a rush target
local function friendly(a)return tagged(a)and prop(a,'RealmAlly')==true end
local function target(pawn)
 local t=prop(pawn,'LockONActor');if valid(t)and not friendly(t)then return t end
 local okP,P=pcall(function()return pawn:K2_GetActorLocation()end);if not okP then return end
 local best,bd=nil,2500*2500
 local me='';pcall(function()me=prop(pawn,'PlayerReference'):GetFullName()end)
 for _,cls in ipairs({'Dajir_Character_C','ALS_BaseCharacter_C','Insect_Character_C'})do
  local ok,all=pcall(FindAllOf,cls)
  for _,a in ipairs(ok and all or{})do
   if valid(a)and a:GetFullName()~=pawn:GetFullName()and a:GetFullName()~=me and not friendly(a)and prop(a,'dead?')~=true and prop(a,'RealmAlly')~=true and not prop(a,'PlayerReference')then
    local okq,q=pcall(function()return a:K2_GetActorLocation()end)
    if okq then local d=(q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2;if d<bd then best,bd=a,d end end
   end
  end
 end
 return best
end
local mana
local dmgLogged=false -- job 1080 (user 20:23): every rush blow = 100 x Strength (SaveBuffer MeleeNumberStatF), no form/fraction/last-blow multiplier
local function hit(pawn,tgt,mult,push)
 if not valid(tgt)then return end
 local src=prop(pawn,'PlayerReference');if not valid(src)then src=pawn end
 local buf=prop(src,'SaveBuffer');local str=valid(buf)and tonumber(prop(buf,'MeleeNumberStatF'))or 0
 if not(str>0)then buf=prop(pawn,'SaveBuffer');str=valid(buf)and tonumber(prop(buf,'MeleeNumberStatF'))or 0 end
 local dmg=100*str
 do local okS,S=pcall(require,'goku_skill_damage');if okS and type(S)=='table'and S.scale then local okX,x=pcall(S.scale,dmg);if okX and type(x)=='number'and x==x then dmg=x end end end -- CLAUDE 2420 SKILL_DMG x0.1
 if not(dmg>0)then return end
 if not dmgLogged then dmgLogged=true;log(string.format('RUSH dmg per hit = %.6g (STR %.6g)',dmg,str))end
 mana=mana or require('kamehameha_mana').new(function(x)log(x)end)
 local ok,applied=pcall(mana.damage,{},tgt,dmg)
 pcall(function()local P=pawn:K2_GetActorLocation();local q=tgt:K2_GetActorLocation();local dx,dy=q.X-P.X,q.Y-P.Y;local l=math.sqrt(dx*dx+dy*dy)
  if l>1 and push>0 and tgt.LaunchCharacter then tgt:LaunchCharacter({X=dx/l*push,Y=dy/l*push,Z=push*.17},true,true)end end)
 log(string.format('RUSH hit dmg=%.3g ok=%s',dmg,tostring(ok)))
end
-- skill state
local st
-- job 1345 (user test 19:33): Kale / Caulifla / Kefla borrow the Vegeta rush moves but have no SZ rush voice of their own: SFX only
function M.ownVoiceless(form)return type(form)=='string'and(form:find('^VegetaKale')or form:find('^VegetaCaulifla')or form:find('^VegetaKefla'))~=nil end
local function phaseSounds(s,phase,t)
 local def=s.def;local L=s.lang
 for kind,tbl in pairs({sfx=def.sfx,voice=(not M.ownVoiceless(s.form))and def.voice or nil})do
  local list=tbl and tbl[phase]
  for i,e in ipairs(list or{})do local k=kind..phase..i
   if not s.done[k]and t>=e.t then s.done[k]=true
    if kind=='sfx'then play2d(M.ROOT..'/SFX/'..e.id..'.'..e.id,s.pawn)else local id=e.id:gsub('^RV_%u%u_','RV_'..L..'_');local pth=M.ROOT..'/Voice/'..L..'/'..id..'.'..id;if L~='US'and not find(pth,'SoundWave')then id=e.id:gsub('^RV_%u%u_','RV_US_');pth=M.ROOT..'/Voice/US/'..id..'.'..id end;play2d(pth,s.pawn)end
   end
  end
 end
end
local function blend(t)local d=1;pcall(function()gs=valid(gs)and gs or StaticFindObject('/Script/Engine.Default__GameplayStatics');d=gs:GetGlobalTimeDilation(FindFirstOf('PlayerController'))end);if type(d)=='number'and d<.5 then return 0 end;return t end
local function finish(s,why)
 if st~=s then return end;st=nil
 if valid(s.pc)then pcall(function()s.pc:SetViewTargetWithBlend(s.pawn,blend(.35),0,0,false)end);pcall(function()s.pc:SetIgnoreMoveInput(false)end)end
 pcall(function()s.mesh:GetAnimInstance():Montage_Stop(.15,nil)end)
 log('RUSH '..s.id..' end '..tostring(why))
end
local function seqHD(s)return s.def.HD and s.def.HD[s.hdi]end
local function tick(s)
 if st~=s then return true end
 local now=os.clock();local t=now-s.pt;local dt=math.min(.1,now-s.last);s.last=now
 if not valid(s.pawn)or not valid(s.mesh)then finish(s,'pawn');return true end
 local def=s.def;local tgt=valid(s.target)and s.target or nil
 local P=s.pawn:K2_GetActorLocation();local F=s.pawn:GetActorForwardVector()
 local ph=s.phase;phaseSounds(s,ph=='HD'and(s.hdKey or'HD1P')or ph,t)
 if ph=='SD'then
  if tgt then local q=tgt:K2_GetActorLocation();local dx,dy,dz=q.X-P.X,q.Y-P.Y,q.Z-P.Z;local l=math.sqrt(dx*dx+dy*dy)
   if l>1 then pcall(function()s.pawn:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(dy,dx)),Roll=0},true)end)end
   if l>170 then local step=math.min(l-170,4500*dt);pcall(function()s.pawn:K2_SetActorLocation({X=P.X+dx/l*step,Y=P.Y+dy/l*step,Z=P.Z+dz*(step/math.max(1,l))},false,{},true)end)end
  end
  if s.camSD then camPlace(s,s.camSD,t,dt)else camDyn(s,'SD',t,dt)end
  if t>=(def.SD.d or 1)then s.phase='HT';s.pt=now;playOn(s.mesh,def.HT,s.kind)end
 elseif ph=='HT'then
  if s.camSD then camPlace(s,s.camSD,(def.SD.d or 1)+t,dt)else camDyn(s,'HT',t,dt)end
  if not s.checked and t>=math.min(def.HT.hit or .35,(def.HT.d or .5)) then
   s.checked=true;local ok=false
   if tgt then local q=tgt:K2_GetActorLocation();local dx,dy=q.X-P.X,q.Y-P.Y;local l=math.sqrt(dx*dx+dy*dy);ok=l<=320 and(dx*F.X+dy*F.Y)/math.max(1,l)>.25 end
   if ok and def.HD and #def.HD>0 then
    hit(s.pawn,tgt,1,0);s.shake=os.clock();s.phase='HD';s.pt=now;s.hdi=1;s.hdKey=def.HD[1].ph;s.hits={};s.origin={X=P.X,Y=P.Y,Z=s.origin.Z,yaw=s.pawn:K2_GetActorRotation().Yaw};s.corr={X=0,Y=0,Z=0}
    playOn(s.mesh,def.HD[1],s.kind);log('RUSH '..s.id..' connected')
   else s.phase='OT';s.pt=now;playOn(s.mesh,def.OT or def.HI,s.kind);log('RUSH '..s.id..' missed')end
  end
 elseif ph=='HD'then
  local row=seqHD(s)
  if tgt and not s.launched then pcall(function()tgt:K2_SetActorLocation({X=P.X+F.X*130,Y=P.Y+F.Y*130,Z=P.Z},false,{},true)end);pcall(function()local cm=prop(tgt,'CharacterMovement');if valid(cm)then cm:SetPropertyValue('Velocity',{X=0,Y=0,Z=0})end end)end
  if s.camHD then camPlace(s,s.camHD,s.hdT0 and(s.hdT0+t)or t,dt)else camDyn(s,'HD',(s.hdT0 or 0)+t,dt)end
  local last=s.hdi==#def.HD
  for i,h in ipairs(row.hits or{})do local k=s.hdi..':'..i
   if not s.hits[k]and t>=h.t then s.hits[k]=true;local fin=last and i==#row.hits;if fin then s.launched=true end;s.shake=os.clock();hit(s.pawn,tgt,1,fin and 3400 or 0)end
  end
  if t>=(row.d or 1)then
   if not last then s.hdT0=(s.hdT0 or 0)+(row.d or 1);s.hdi=s.hdi+1;s.pt=now;s.hdKey=def.HD[s.hdi].ph;playOn(s.mesh,def.HD[s.hdi],s.kind)
   else s.phase='HI';s.pt=now;playOn(s.mesh,def.HI,s.kind)end
  end
 elseif ph=='HI'or ph=='OT'then
  if(RC()or not s.camSD)and not s.camBack then camDyn(s,ph,t,dt)end
  if t>=.25 and not s.camBack then s.camBack=true;pcall(function()s.pc:SetViewTargetWithBlend(s.pawn,blend(.45),0,0,false)end)end
  local row=ph=='HI'and def.HI or(def.OT or def.HI)
  if t>=((row and row.d)or .8)then finish(s,ph=='HI'and'done'or'miss');return true end
 end
 return false
end
M.k={find=find,play2d=play2d,kindOf=kindOf,lang=lang,blend=blend,target=target,camActor=camActor,camPlace=camPlace,camDyn=camDyn,cam=function()return cam end} -- job 1082: shared with goku_energy
function M.start(pc,pawn,form,opts) -- job 886: opts {id, force (no cooldown), target} for the form finisher
 opts=opts or{}
 if st then return false,'busy'end
 log('RUSH press form='..tostring(form)) -- job 1021: evidence line before any work
 local hero=M.hero(form);if not hero then return false,'no hero'end
 local id=(opts.id and(D.skills[opts.id]or isE(opts.id))and opts.id)or M.selected(hero)
 if isE(id)then -- job 1082: energy super
  local e=E();if not e then return false,'energy supers removed'end
  local now=os.clock();if not opts.force and now-(M.lastAt or -99)<M.COOLDOWN then toast(string.format('RUSH ATTACK: %.0f sn bekle',M.COOLDOWN-(now-M.lastAt)),'1,.6,.2',1.5);return false,'cooldown'end
  local ok,started,why=pcall(e.start,pc,pawn,form,{id=id,target=opts.target});if ok and started then M.lastAt=now;return true end
  return false,ok and why or tostring(started)
 end
 local def=id and D.skills[id];if not def then toast('RUSH ATTACK: bu karakter icin yok','1,.4,.3',2);return false,'none'end
 local now=os.clock();if not opts.force and now-(M.lastAt or -99)<M.COOLDOWN then toast(string.format('RUSH ATTACK: %.0f sn bekle',M.COOLDOWN-(now-M.lastAt)),'1,.6,.2',1.5);return false,'cooldown'end
 local tgt=valid(opts.target)and opts.target or target(pawn);if not valid(tgt)then toast('RUSH ATTACK: hedef yok','1,.6,.2',1.5);return false,'no target'end
 M.preload()
 local mesh=prop(pawn,'Mesh');if not valid(mesh)then return false,'no mesh'end
 local kind=kindOf(mesh)
 do local okP,SP=pcall(require,'goku_skill_preload') -- Claude 2026-11-14 job 1492 SKILL_PRELOAD: the rush starts only with all its clips resident (never loads on H)
  if okP and type(SP)=='table'then local c,s=M.assets(def,kind,lang());for _,p in ipairs(s)do SP.want(p,'SoundWave',true)end
   if not SP.ready(c,'AnimSequence')then toast('RUSH ATTACK: hazirlaniyor, birkac sn sonra tekrar dene','1,.8,.2',2);log('RUSH '..tostring(id)..' not ready yet ('..#c..' clips) -> loading while idle (job 1492)');return false,'loading'end end end
 if not clip(kind,def.SD.a)then toast('RUSH ATTACK: animasyon paketi yok','1,.4,.3',2);return false,'clips missing'end
 local P=pawn:K2_GetActorLocation();local q=tgt:K2_GetActorLocation();local yaw=math.deg(math.atan(q.Y-P.Y,q.X-P.X))
 pcall(function()pawn:K2_SetActorRotation({Pitch=0,Yaw=yaw,Roll=0},true)end)
 local hh=88;pcall(function()hh=tonumber(prop(prop(pawn,'CapsuleComponent'),'CapsuleHalfHeight'))or 88 end)
 local s={form=form,id=id,def=def,pc=pc,pawn=pawn,mesh=mesh,kind=kind,target=tgt,phase='SD',pt=now,last=now,done={},hits={},lang=lang(),origin={X=P.X,Y=P.Y,Z=P.Z-hh,yaw=yaw}}
 local cams=def.cam or{};s.camSD=cams.SD;s.camHD=cams.HD1P or cams.HD
 if camActor(pawn)then s.corr={X=0,Y=0,Z=0};if s.camSD then camPlace(s,s.camSD,0,0)else camDyn(s,'SD',0,1)end;pcall(function()pc:SetViewTargetWithBlend(cam.a,blend(.12),0,0,false)end)end
 pcall(function()pc:SetIgnoreMoveInput(true)end)
 st=s;M.lastAt=now;dmgLogged=false;playOn(mesh,def.SD,kind)
 toast(def.name or id,'1,.85,.3',2.5);log('RUSH '..id..' start ('..hero..', '..kind..')')
 Travel.loop(16,function()local ok,e=pcall(tick,s);if not ok then log('RUSH error '..tostring(e));finish(s,'error');return true end;return e==true end)
 return true
end
function M.busy()if st~=nil then return true end;local e=E();return e~=nil and e.busy()end -- job 886 / 1082
local keyH,was
function M.start_input(helpers,logger)
 log=logger or log
 Travel.listen(function()st=nil;cam={};cache={}end)
 Travel.loop(50,function()
  -- job 1150 (user 22:13): H now eats the senzu. The shelved rush has no key by default; it only listens when rush.txt starts with "on"
  -- AND Mods/GokuKameMenu/rush_key.txt names a UE key (e.g. R). Both files are read once every 2 s, not every tick.
  local now=os.clock()
  if now>=(M._cfgAt or 0)then M._cfgAt=now+2
   M._on=((rd(M.OFF)or''):lower():match('^%s*on'))~=nil
   local k=(rd('Mods/GokuKameMenu/rush_key.txt')or''):match('^%s*(%S+)')
   if k~=M._keyName then M._keyName=k;keyH=k and{KeyName=FName(k)}or nil;was=false end
  end
  if not M._on or not keyH then return end
  local pc=helpers.GetPlayerController();if not valid(pc)then return end
  local down=false;pcall(function()down=pc:IsInputKeyDown(keyH)==true end)
  local edge=down and not was;was=down
  if edge and not M.busy()and prop(pc,'bShowMouseCursor')~=true then
   local pawn;pcall(function()pawn=pc:K2_GetPawn()end);if not valid(pawn)then return end
   local form='Base';pcall(function()form=require('special_beams').form()end)
   local ok,started,why=pcall(M.start,pc,pawn,form);if not ok then log('RUSH start error '..tostring(started))elseif not started then log('RUSH not started: '..tostring(why))end
  end
 end)
 log('RUSH ATTACK ready ('..(function()local n=0;for _ in pairs(D.skills)do n=n+1 end;return n end)()..' skills)')
end
return M
