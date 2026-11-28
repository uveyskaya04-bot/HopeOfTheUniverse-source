-- Claude 2026-11-01 (user 10:37 'gayet kullanisli bir surumunu cikar sadece yerde veya melee de degil'):
-- INSTINCT_LUA v3 - UI/MUI automatic dodge WITHOUT the native bridge DLL (V1 crashed at startup, V2 never ran in game).
-- Lua Blueprint hooks are post-only in this UE4SS build, so the decision is made BEFORE the hit lands:
--  1) anticipation: every 50 ms the enemies around the player are watched; a new attack montage (melee, ki, beam,
--     ground or air) rolls the dodge chance once. On success Invincible=true / bCanBeDamaged=false is held on the
--     walking body and the flight pawn for that attack's length, hit reaction / stun are cleared, and a DBSZ Sway clip
--     plus a dodge shout plays. No death is possible inside a dodge window.
--  2) fallback: damage that no enemy montage announced (projectile, area, unknown attack) rolls on the health drop;
--     on success the lost health is written back, the hit reaction is cleared and a short afterimage window protects
--     the rest of that combo.
-- Chance per form: UI 55, MUI 70, MUI2 80, MUI3 90 percent, softened by the power ratio (2x stronger enemy ~84 percent of
-- that, 100x ~32 percent), never under 10 or over 95 percent. No Ki cost. Transformation immunity keeps ownership of the
-- flags while a transformation runs. Set DODGE_ENABLED=false to turn it off.
local Travel=require('goku_travel_guard');local Fraction=require('goku_power_fraction')
local M={DODGE_ENABLED=true,TAKE={UI=.60,MUI=.40,MUI2=.25,MUI3=.10},BASE={UI=.55,MUI=.70,MUI2=.80,MUI3=.90},MIN=0,MAX=1,MELEE=1400,CHASE=4000,RANGED=9000,TICK=50,AFTER=.8,WATCH=16}
-- Claude 2026-11-02 (user 21:59 'tarama islemi sadece ui formlarinda olsun'): uiOn = the current form is UI / MUI / MUI2 / MUI3
-- (Black ones too); the new-object callbacks return at once and keep nothing while it is false.
local uiOn=false
local state={saved={}};local clips={};local hostiles={};local scanAt=0;local scanIndex=1;local loopStarted=false;local errors=0;local library
local log=function(s)print('[GokuInstinct] '..s..'\n')end
local gameplay
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function finite(x)return type(x)=='number'and x==x and math.abs(x)<math.huge end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function addr(o)local ok,v=pcall(function()return o:GetAddress()end);if ok then return v end end
local function same(a,b)return valid(a)and valid(b)and addr(a)==addr(b)end
local function clock()if valid(gameplay)and valid(state.owner)then local ok,t=pcall(function()return gameplay:GetRealTimeSeconds(state.owner)end);if ok and finite(t)then return t end end;return os.clock()end
-- Claude 2026-11-03 (user 00:09 'ultra vegito + ui pasifi'): fusion forms that use the UI / MUI dodge
M.ALIAS={VegetaVegitoUltra='UI',VegetaGogetaUI='UI',VegetaGogetaMUI='MUI',BrolyUI='MUI',VegetaKaleUI='UI',VegetaKaleMUI='MUI',VegetaKaleMUI2='MUI',VegetaKaleMUI3='MUI',VegetaCauliflaUI='UI',VegetaCauliflaMUI='MUI',VegetaCauliflaMUI2='MUI',VegetaCauliflaMUI3='MUI',VegetaKeflaMUI='MUI',VegetaKeflaMUI2='MUI',VegetaKeflaMUI3='MUI'} -- Claude 2026-11-04 job 749 (user 22:21): Broly's (M)UI form dodges too
function M.rate(form)local key=(form or''):gsub('^Black','');key=M.ALIAS[key]or key;local b=M.BASE[key];return b and b*(M.POWER or 1)end
-- Claude 2026-11-13 job 1453 DODGE_REWORK (user, coordinator 13.11): the per-form base chance and the ratio^-0.25 softening are gone.
--  r = enemy power / our power (same measure). r <= 10 -> 100 %; above it the chance drops linearly by M.STEP points per +5x:
--  UI 12.5 (0 % at 50x), MUI 5 (110x), MUI2 2.5 (210x), MUI3 1.25 (410x); aliases use their family (Black, fusions, Broly, KKK).
--  Low health: below 50 % of max, +2 points per missing 1 % (40 % -> +20, 10 % -> +80). Then x GUC % (AYARLAR), clamp 0 .. 100 %.
--  No 10 % floor / 95 % cap any more. TAKE (damage on a failed dodge) unchanged. Kale BERSERK -10 / Gogeta first hit unchanged (wrapper).
M.STEP={UI=.125,MUI=.05,MUI2=.025,MUI3=.0125};M.FREE_RATIO=10;M.STEP_X=5;M.LOWHP_AT=.5;M.LOWHP_PTS=2
function M.familyOf(form)local key=(form or''):gsub('^Black','');return M.ALIAS[key]or key end
function M.curve(ratio,step)
 step=tonumber(step)or 0
 if not(finite(ratio)and ratio>0)or ratio<=M.FREE_RATIO then return 1 end
 return math.max(0,math.min(1,1-(ratio-M.FREE_RATIO)/M.STEP_X*step))
end
function M.lowHpBonus(hp,mx)
 hp,mx=tonumber(hp),tonumber(mx);if not(finite(hp)and finite(mx)and mx>0)then return 0 end
 return math.max(0,(M.LOWHP_AT-hp/mx)*100)*M.LOWHP_PTS/100
end
function M.chance(ratio,form,hp,mx)
 local step=M.STEP[M.familyOf(form)];if not step then return 0 end
 -- unknown attacker (e.g. a projectile without instigator): use the last measured enemy ratio
 if not finite(ratio)then ratio=state.lastRatio end
 if hp==nil and valid(state.owner)then hp,mx=prop(state.owner,'HealthPlayer'),prop(state.owner,'HealthMaximumPlayer')end
 local c=(M.curve(ratio,step)+M.lowHpBonus(hp,mx))*(M.POWER or 1)
 return math.max(0,math.min(1,c))
end
-- Claude 2026-11-07 job 1397 HERO_PASSIVES2: GokuMod bridge Mods/GokuMod/hero_passive_state.txt (0.5 s cache, stamp <= 10 s, 'on 1').
--  dodge_pen  Kale BERSERK: every dodge chance -10 points (not below 0, a negative value raises it up to MAX); dodge_off 1 = none
--  gogeta     Gogeta KUSURSUZ FUZYON: '<fight id>' = the first hit of that fight is dodged (once) and Mods/GokuVisualPreview/hero_counter.txt
--             '<seq> <fight>' asks GokuKameMenu goku_cs_hero2 for the instant counter strike
M.HERO_FILE='Mods/GokuMod/hero_passive_state.txt';M.HERO_COUNTER='Mods/GokuVisualPreview/hero_counter.txt'
local heroAt,heroSt,heroUsed,heroSeq=-10,{},nil,0
function M.heroState()local t=os.clock();if t-heroAt<.5 and t>=heroAt then return heroSt end;heroAt=t;local s={}
 pcall(function()local f=io.open(M.HERO_FILE,'r');if f then for l in f:lines()do local k,v=l:match('^(%S+)%s+(.-)%s*$');if k then s[k]=v end end;f:close()end end)
 local st=tonumber(s.stamp);if not(st and math.abs(os.time()-st)<=10 and s.on=='1')then s={}end;heroSt=s;return s end
do local chance0=M.chance
 function M.chance(ratio,form)local c=chance0(ratio,form);local hs=M.heroState();if c>0 and hs.dodge_off=='1'then return 0 end;local p=tonumber(hs.dodge_pen)or 0;if c>0 and p~=0 then c=math.max(0,math.min(M.MAX,c-p))end;return c end
end
function M.gogetaReady()local g=M.heroState().gogeta;return g~=nil and g~='0'and g~=heroUsed end
function M.gogetaUse()local g=M.heroState().gogeta;if not g or g=='0'or g==heroUsed then return false end;heroUsed=g;heroSeq=heroSeq+1
 if heroSeq==1 then pcall(function()local f=io.open(M.HERO_COUNTER,'r');if f then heroSeq=(tonumber((f:read('*l')or''):match('^(%d+)'))or 0)+1;f:close()end end)end
 pcall(function()local f=io.open(M.HERO_COUNTER,'w');if f then f:write(heroSeq..' '..g);f:close()end end)
 log('HERO_PASSIVE Gogeta KUSURSUZ FUZYON: dovus '..g..' ilk darbe kacinildi -> karsi saldiri');return true end
local damageKeys={'Damage','MeleeDamage','BeamDamage','BigProjectileDamage','MultiProjectileDamage','ArrowProjectileDamage','ExtinctionDamage'}
local function damage(a)local best=0;for _,k in ipairs(damageKeys)do local v=prop(a,k);if finite(v)and v>best then best=v end end;return best end
local function positive(a,keys)for _,k in ipairs(keys)do local v=prop(a,k);if finite(v)and v>0 then return v end end end
function M.playerPR(a)
 local hp=positive(a,{'HealthMaximumPlayer'});local dmg=damage(a);if not hp then return end
 if hp>=1900000000 then local b=prop(a,'SaveBuffer');local base=valid(b)and prop(b,'HealthNumberStat');local factor=prop(a,'TransformMultipler')
  if finite(base)and base>0 and finite(factor)and factor>0 then local virtual=math.max(6,math.min(1900000000,base))*factor;if finite(virtual)then hp=math.max(hp,virtual)end end
 end
 local fraction=Fraction.fraction();if fraction==0 then return 1e-150 end
 if dmg<=0 then return end;return math.sqrt(hp*fraction)*math.sqrt(dmg)
end
function M.enemyPR(a)
 if not valid(a)or prop(a,'dead?')==true or prop(a,'IsDead')==true or prop(a,'IsDead?')==true or prop(a,'AIHealthEmpty')==true then return end
 local cur,channel;for _,k in ipairs({'Health','HealthAI','Health64'})do local v=prop(a,k);if finite(v)then cur=v;channel=k;break end end
 if not cur or cur<=0 then return end
 local hp=positive(a,channel=='Health64'and{'HealthMax64','HealthMax','HealthMaximum','MaxHealth','HealthMaximumAI'}or{'HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','HealthMax64'})
 state.maxHealth=state.maxHealth or {};local key=addr(a)or 0
 if not hp then hp=math.max(state.maxHealth[key]or 0,cur)end
 state.maxHealth[key]=hp;local dmg=damage(a);if dmg>0 then return math.sqrt(hp)*math.sqrt(dmg)end
end
local function ratioAgainst(a)
 local me,enemy=M.playerPR(state.owner),M.enemyPR(a)
 if finite(me)and me>0 and finite(enemy)then state.lastRatio=enemy/me;return state.lastRatio end
end

-- player bodies: walking ALS owner (HealthPlayer) + shown pawn (flight) + their PlayerReference
local function bodies()
 local list,seen={},{}
 local function add(o)local k=valid(o)and addr(o);if k and not seen[k]then seen[k]=true;list[#list+1]=o end end
 add(state.owner);add(state.actor);add(prop(state.actor,'PlayerReference'));add(prop(state.owner,'PlayerReference'))
 local okH,H=pcall(require,'UEHelpers');if okH then local pc=H.GetPlayerController();if valid(pc)then add(prop(pc,'Pawn'))end end
 state.mine=seen;return list
end
local function mine(o)local k=addr(o);return k and state.mine and state.mine[k]==true end
local function transforming()return state.active and state.active.transition~=nil end
local FLAGS={Invincible=true,bCanBeDamaged=false}
local function hold()
 if transforming()then return end
 for _,b in ipairs(bodies())do for k,want in pairs(FLAGS)do
  local cur=prop(b,k)
  if type(cur)=='boolean'and cur~=want then
   local key=tostring(addr(b))..k
   if not state.saved[key]then state.saved[key]={actor=b,k=k,before=cur,forced=want}end
   pcall(function()b:SetPropertyValue(k,want)end)
  end
 end end
end
local function release()
 if not next(state.saved)or transforming()then return end
 for _,row in pairs(state.saved)do
  if valid(row.actor)and prop(row.actor,row.k)==row.forced then pcall(function()row.actor:SetPropertyValue(row.k,row.before)end)end
 end
 state.saved={}
end
local function meshes()
 local list,seen={},{}
 local function add(m)local k=valid(m)and addr(m);if k and not seen[k]then seen[k]=true;list[#list+1]=m end end
 add(state.mesh);for _,b in ipairs(bodies())do add(prop(b,'Mesh'));add(prop(b,'VisualMesh'))end
 return list
end
-- Claude 2026-11-02 (user 21:19 'hala calismiyor'): the 21:12 log shows the dodge restored the health but the enemy hit montage
-- HIT_05 started 9 ms later and was never stopped ('hit_' was not in the list), so the hit still looked like it landed.
local REACT={'hitreact','hit_react','react','stun','flinch','stagger','knock','hurt','impact','damage','getup','get_up','launch','stagger'}
local function isReact(n)
 local short=n:match('[%.:]([^%.:]+)$')or n
 if short:find('^hit')or short:find('_hit',1,true)then return true end
 for _,w in ipairs(REACT)do if short:find(w,1,true)then return true end end
end
local function clearReact()
 local stopped=false
 for _,b in ipairs(bodies())do if prop(b,'Stunned')==true then pcall(function()b:SetPropertyValue('Stunned',false)end)end end
 for _,m in ipairs(meshes())do
  pcall(function()
   local ai=m:GetAnimInstance();if not valid(ai)then return end
   local cur=ai:GetCurrentActiveMontage();if not valid(cur)then return end
   local n=cur:GetFullName():lower();if n:find('animmontage_',1,true)then return end
   if isReact(n)then ai:Montage_Stop(.05,cur);stopped=true;if not state.reactLogged then state.reactLogged=true;log('DODGE hit reaction stopped: '..n)end end
  end)
 end
 return stopped
end
-- Claude 2026-11-02 (user 21:33 'HASAR almiyor ama dodge de atmiyor'): at 5e23 health many hits no longer lower HealthPlayer at all,
-- so the health-drop roll never ran and the enemy HIT_* montage just played. The hit reaction montage itself is now a dodge trigger:
-- when one starts on our mesh the chance is rolled (unless the health path already rolled for this hit); success = montage stopped,
-- Stunned cleared, dodge window opened and the dodge pose + shout played; failure = the reaction plays as before.
-- Claude 2026-11-02 (user 21:44 'oyunun performansini etkiledi gibi'): montage names cached per asset address
local montageNames={}
local function currentReact()
 for _,m in ipairs(meshes())do
  local n
  pcall(function()local ai=m:GetAnimInstance();local cur=valid(ai)and ai:GetCurrentActiveMontage();if valid(cur)then local k=cur:GetAddress();n=montageNames[k];if not n then n=cur:GetFullName():lower();montageNames[k]=n end end end)
  if n and not n:find('animmontage_',1,true)and isReact(n)then return n end
 end
end
-- Claude 2026-11-02 (user 21:51 'dodgelese bile karsi tarafin vurma animasyonlarindan cikan tepki - kamera sarsilmasi, etrafindaki
-- efektler - devreye giriyor'): HIT_CLEAN. A dodged melee hit still started the hit camera shake and the impact effects around
-- Goku in the same frame. For 0.45 s after a dodged hit the camera shakes are stopped and Niagara / Cascade components created in
-- the last 0.4 s within 7 m of Goku that are not ours (not owned by our bodies, not /Game/Goku* assets, not while our own
-- dynamic-montage skill plays) are deactivated and hidden. New effect components are collected by NotifyOnNewObject (no scans).
local fxNew,fxNotify,fxLogs={},false,0
-- Claude 2026-11-18 job 1534 NOTIFY_THREAD: NotifyOnNewObject callbacks also fire while the async loading thread builds Blueprint component
--  templates (Lua off the game thread; the Lua-VM crashes of 14.-17.11 sit in that path). New hit effects now come from post-hooks on the
--  four spawn functions (game thread; the ReturnValue is the 2nd callback argument, as in goku_owned_skill_time).
local function fxRegister()
 if fxNotify or type(RegisterHook)~='function'then return end
 fxNotify=true
 local function add(_,result)
  if not uiOn then return end
  local ok,c=pcall(function()return result:get()end);if not ok then c=result end
  if c then fxNew[#fxNew+1]={c=c,at=os.clock()};if #fxNew>96 then table.remove(fxNew,1)end end
 end
 local n=0
 for _,p in ipairs({'/Script/Niagara.NiagaraFunctionLibrary:SpawnSystemAtLocation','/Script/Niagara.NiagaraFunctionLibrary:SpawnSystemAttached','/Script/Engine.GameplayStatics:SpawnEmitterAtLocation','/Script/Engine.GameplayStatics:SpawnEmitterAttached'})do
  if pcall(RegisterHook,p,function()end,add)then n=n+1 end
 end
 log('DODGE hit fx watcher: '..n..'/4 spawn hooks')
end
local function ownSkillPlaying()
 local busy=false
 pcall(function()local ai=state.mesh:GetAnimInstance();local cur=valid(ai)and ai:GetCurrentActiveMontage();busy=valid(cur)and cur:GetFName():ToString():find('AnimMontage_',1,true)~=nil end)
 return busy
end
local function hitClean(t)
 fxRegister()
 if not state.cleanUntil or t>=state.cleanUntil then return end
 pcall(function()
  local pc=StaticFindObject('/Script/Engine.Default__GameplayStatics'):GetPlayerController(state.owner,0)
  local cam=valid(pc)and pc.PlayerCameraManager
  if valid(cam)then if not pcall(function()cam:StopAllCameraShakes(true)end)then pcall(function()cam:StopAllInstancesOfCameraShake(nil,true)end)end end
 end)
 if ownSkillPlaying()then return end
 local P;pcall(function()P=(valid(state.actor)and state.actor or state.owner):K2_GetActorLocation()end);if not P then return end
 local now=os.clock();local keep={}
 for _,e in ipairs(fxNew)do
  local age=now-e.at
  if age<=.4 and not e.done and valid(e.c)then
   keep[#keep+1]=e
   local own;pcall(function()own=e.c:GetOwner()end)
   local asset=prop(e.c,'Asset')or prop(e.c,'Template')
   local an=valid(asset)and asset:GetFullName():lower()or''
   if not(valid(own)and mine(own))and not an:find('/game/goku',1,true)then
    local L;pcall(function()L=e.c:K2_GetComponentLocation()end)
    if L and finite(L.X)then
     local dx,dy,dz=L.X-P.X,L.Y-P.Y,L.Z-P.Z
     if dx*dx+dy*dy+dz*dz<700*700 then
      e.done=true
      pcall(function()e.c:Deactivate()end);pcall(function()e.c:SetVisibility(false,true)end)
      if fxLogs<15 then fxLogs=fxLogs+1;log('DODGE hit fx hidden: '..(an~=''and an:match('([^%.:/]+)$')or e.c:GetFName():ToString()))end
     end
    end
   end
  elseif age<=.4 and valid(e.c)then keep[#keep+1]=e end
 end
 fxNew=keep
end
local function reactWatch(t)
 local n=currentReact()
 if not n then state.reactName=nil;return end
 if n==state.reactName then return end
 state.reactName=n
 if state.windowUntil and t<state.windowUntil then return end
 if state.hpRolledAt and t-state.hpRolledAt<.6 then return end
 local a=(state.attacker and valid(state.attacker)and state.attackerAt and t-state.attackerAt<3)and state.attacker or(state.nearest and state.nearest.actor)
 local ratio=a and ratioAgainst(a);local chance=M.chance(ratio,state.form)
 state.attempts=(state.attempts or 0)+1
 if math.random()<chance then
  state.successes=(state.successes or 0)+1;state.windowUntil=t+M.AFTER;clearReact();state.cleanUntil=t+.45;state.swayedIn=state.windowUntil;state.swayAt=t+.12
  state.reactLogs=(state.reactLogs or 0)+1
  if state.reactLogs<=40 then log(string.format('DODGE react KACTI %s chance=%.0f%% (%d/%d)',n:match('([^%.:/]+)$')or n,chance*100,state.successes,state.attempts))end
 elseif(state.reactLogs or 0)<=40 then log(string.format('DODGE react yedi %s chance=%.0f%%',n:match('([^%.:/]+)$')or n,chance*100))end
end
local function sway()
 pcall(function()require('goku_voice').play('dodge')end)
 if not valid(state.mesh)then return end
 -- UI_MATH (02.11 user 'kamehameha ilk sarjda takiliyor'): no dodge pose while any montage (skill, Kamehameha, transform) runs
 local busy=false;pcall(function()local ai=state.mesh:GetAnimInstance();busy=valid(ai)and valid(ai:GetCurrentActiveMontage())end)
 if busy then return end
 local model=prop(state.mesh,'SkeletalMesh');local sk=valid(model)and model:GetSkeleton();if not valid(sk)then return end
 local rig=sk:GetFullName():find('/SuperheroFlight/',1,true)and'Flight'or'ALS'
 state.sequence=(state.sequence or 0)%4+1;local anim=clips[rig..state.sequence]
 if valid(anim)then
  local ai=state.mesh:GetAnimInstance()
  if valid(ai)then local rate=state.swayRate or 1.1;state.swayRate=nil;ai:PlaySlotAnimationAsDynamicMontage(anim,FName(rig=='Flight'and'Interaction'or'FullBody'),.02,.08,rate,1,-1,0)end
 end
end
-- Claude 2026-11-02 (user 21:41 'dodge atildigi icin skill yanindan gecmeli ... dodge hizi gelen skillin hiziyla uyumlu olsun'):
-- PROJECTILE_PASS. Every 0.1 s the enemy projectiles (any actor with a ProjectileMovementComponent that is not ours) are checked;
-- one that will pass within MISS of Goku in the next TTC seconds rolls the dodge chance once. Success = its collision is switched
-- off until it has flown past (so it does not explode or play its hit on Goku and keeps flying), and the dodge pose plays just
-- before arrival with a play rate taken from the projectile speed (faster skill = faster dodge).
local PROJ={MISS=900,TTC=.4,KEEP=.9,SCAN=.1,MAXD=20000}
local projSeen,projOff,projAt,projLogs={},{},0,0
-- PERF (user 21:44): FindAllOf walks every UObject; new ProjectileMovementComponents are collected once at creation instead
-- (NotifyOnNewObject). Without it a FindAllOf fallback runs at most every 0.5 s and only with an enemy near.
local projList,projNotify,projFindAt={},false,0
local function projRegister() end -- job 1534 NOTIFY_THREAD: no NotifyOnNewObject; projWatch uses its FindAllOf list (every 0.5 s, only with an enemy near)
local function projOwnedByUs(a)
 for _,k in ipairs({'Owner','Instigator'})do local o=prop(a,k);if valid(o)and mine(o)then return true end end
 local ok,i=pcall(function()return a:GetInstigator()end);if ok and valid(i)and mine(i)then return true end
end
local function projWatch(t)
 for k,r in pairs(projOff)do
  if t>=r.untilT or not valid(r.actor)then if valid(r.actor)then pcall(function()r.actor:SetActorEnableCollision(true)end)end;projOff[k]=nil end
 end
 if t<projAt then return end;projAt=t+PROJ.SCAN
 for k,s in pairs(projSeen)do if t-s>15 then projSeen[k]=nil end end
 local P;pcall(function()P=(valid(state.actor)and state.actor or state.owner):K2_GetActorLocation()end);if not P then return end
 projRegister()
 local near=state.nearest and valid(state.nearest.actor)
 if not projNotify then
  if not near or t<projFindAt then return end;projFindAt=t+.5
  local ok,l=pcall(FindAllOf,'ProjectileMovementComponent');projList=ok and type(l)=='table'and l or{}
 else
  local keep={};for _,c in ipairs(projList)do if valid(c)then keep[#keep+1]=c end end;projList=keep
 end
 local list=projList
 for i,c in ipairs(list)do
  if i>300 then break end
  local a;if valid(c)then pcall(function()a=c:GetOwner()end)end -- job 1534: the polled list is up to 0.5 s old
  local k=valid(a)and addr(a)
  if k and not projSeen[k]and not mine(a)then
   local V,L=prop(c,'Velocity');pcall(function()L=a:K2_GetActorLocation()end)
   local vx,vy,vz=V and V.X,V and V.Y,V and V.Z
   if L and finite(vx)and finite(vy)and finite(vz)then
    local sp2=vx*vx+vy*vy+vz*vz;local dx,dy,dz=P.X-L.X,P.Y-L.Y,P.Z-L.Z
    if sp2>40000 and dx*dx+dy*dy+dz*dz<PROJ.MAXD*PROJ.MAXD then
     local tc=(dx*vx+dy*vy+dz*vz)/sp2
     if tc>0 and tc<PROJ.TTC then
      local cx,cy,cz=dx-vx*tc,dy-vy*tc,dz-vz*tc
      if cx*cx+cy*cy+cz*cz<PROJ.MISS*PROJ.MISS and not projOwnedByUs(a)then
       projSeen[k]=t
       local src=prop(a,'Instigator');if not valid(src)then src=state.nearest and state.nearest.actor end
       local ratio=valid(src)and ratioAgainst(src);local chance=M.chance(ratio,state.form)
       -- user 21:59 'cok fazla saldiri oldugunda darbe yiyor': a projectile roll does not set rolledAt (that blocked the melee roll of
       -- another attacker for 0.6 s) and inside an open dodge window every projectile passes without a new roll
       state.attempts=(state.attempts or 0)+1
       local sp=math.sqrt(sp2);local hit=(state.windowUntil~=nil and t<state.windowUntil)or math.random()<chance
       if hit then
        state.successes=(state.successes or 0)+1
        pcall(function()a:SetActorEnableCollision(false)end)
        projOff[k]={actor=a,untilT=t+tc+PROJ.KEEP}
        state.windowUntil=math.max(state.windowUntil or 0,t+tc+.5)
        -- 2000 cm/s -> x1.0, 6000 -> x2.0, capped 0.9..2.6
        state.swayRate=math.max(.9,math.min(2.6,.5+sp/4000))
        state.swayedIn=state.windowUntil;state.swayAt=t+math.max(0,tc-.25/state.swayRate)
       end
       if projLogs<30 then projLogs=projLogs+1;log(string.format('DODGE proj %s %s speed=%.0f tc=%.2fs chance=%.0f%% rate=%.2f',a:GetFName():ToString(),hit and'KACTI'or'yedi',sp,tc,chance*100,state.swayRate or 0))end
      end
     end
    end
   end
  end
 end
end
local function arm(untilT)state.armUntil=math.max(state.armUntil or 0,untilT);hold()end

-- enemy attack classification (montage names differ per enemy; anything that is not a reaction/movement counts)
local SKIP={'hit','impact','react','death','die_','_die','dead','getup','get_up','stun','knock','idle','taunt','spawn','intro','emote',
 'dodge','block','guard','walk','run_','jog','jump','land','fall','flinch','stagger','hurt','pain','powerup','power_up','transform','sit','sleep','talk'}
local RANGED={'ranged','range','shoot','shot','blast','beam','fire','cast','projectile','ki_','kiblast','magic','spell','throw','breath','laser','wave','sniper','arrow','bomb','orb'}
local function attackKind(a,m)
 local n=m:GetFullName():lower()
 if same(m,prop(a,'BlockAttackMontage'))then return nil end
 for _,w in ipairs(SKIP)do if n:find(w,1,true)then return nil end end
 if same(m,prop(a,'RangedMontage'))then return'ranged'end
 if n:find('teleport',1,true)then return'teleport'end
 for _,w in ipairs(RANGED)do if n:find(w,1,true)then return'ranged'end end
 return'melee'
end
local leftWorlds={} -- job 2187 TARGET_SUBLEVEL: UWorld addresses the player has left (filled in M.sync); an NPC of any other UWorld (a streamed sub-level of
--  this map: UE4SS GetWorld returns the sub-level UWorld) is hostile-eligible - before, the UI / MUI dodge ignored every sub-level NPC
local function hostile(a)
 if not valid(a)then return false end
 local ok,r=pcall(function()
  if a:IsActorBeingDestroyed()or mine(a)then return false end
  if a:GetFullName():find('Default__',1,true)then return false end
  if a:IsPlayerControlled()then return false end
  if prop(a,'DisableLockOn?')==true or prop(a,'RealmAlly')==true or prop(a,'dead?')==true then return false end
  local wa=addr(a:GetWorld());return wa~=nil and(wa==state.world or not leftWorlds[wa]) -- job 2187 TARGET_SUBLEVEL: sub-level NPCs of this map count (was wa==state.world)
 end)
 return ok and r==true
end
local CLASSES={'Dajir_Character_C','Insect_Character_C','ALS_BaseCharacter_C'}
local function scan(t)
 scanAt=t+1;local ok,list=pcall(FindAllOf,CLASSES[scanIndex]) -- job 1490 PERF: one class walk per 1 s (was 0.4 s);scanIndex=scanIndex%#CLASSES+1
 if not ok or type(list)~='table'then return end
 for _,a in ipairs(list)do local k=addr(a);if k and not hostiles[k]and hostile(a)then hostiles[k]={actor=a}end end
end
local function here()
 local p=valid(state.actor)and state.actor or state.owner;local ok,v=pcall(function()return p:K2_GetActorLocation()end);if ok then return v end
end
local function onAttack(a,kind,m,d,t)
 local len=1;pcall(function()len=m:GetPlayLength()end);if not finite(len)or len<=0 then len=prop(m,'SequenceLength')or 1 end
 len=math.max(.4,math.min(2.4,len))
 local ratio=ratioAgainst(a);local chance=M.chance(ratio,state.form);local success=math.random()<chance
 state.attempts=(state.attempts or 0)+1;if success then state.successes=(state.successes or 0)+1 end
 if success then
  arm(t+len+(kind=='ranged'and .9 or .3));state.swayRate=math.max(1,math.min(2.2,1.4/len))
  local delay=kind=='ranged'and .35 or math.max(.12,math.min(.45,len*.3))
  if not state.swayAt or state.swayAt<t then state.swayAt=t+delay end
 else
  state.failedUntil=math.max(state.failedUntil or 0,t+len+.3)
 end
 if state.attempts<=16 or state.attempts%25==0 then
  log(string.format('DODGE %s %s d=%.0f ratio=%s chance=%.0f%% %s (%d/%d)',kind,a:GetFName():ToString(),d,ratio and string.format('%.3g',ratio)or'?',chance*100,success and'KACTI'or'yedi',state.successes or 0,state.attempts))
 end
end
local function watch(t,P)
 local list={}
 for k,h in pairs(hostiles)do
  local a=h.actor
  if not valid(a)or not hostile(a)then hostiles[k]=nil
  else
   local ok,L=pcall(function()return a:K2_GetActorLocation()end)
   if ok and L then
    local dx,dy,dz=P.X-L.X,P.Y-L.Y,P.Z-L.Z;local d=math.sqrt(dx*dx+dy*dy+dz*dz)
    if d>M.RANGED*1.5 then hostiles[k]=nil elseif d<=M.RANGED then h.d=d;h.L=L;h.dir={X=dx/math.max(d,1),Y=dy/math.max(d,1),Z=dz/math.max(d,1)};list[#list+1]=h end
   end
  end
 end
 table.sort(list,function(x,y)return x.d<y.d end)
 state.nearest=list[1]
 for i=1,math.min(#list,M.WATCH)do
  local h=list[i];local a=h.actor
  pcall(function()
   if not valid(h.ai)then
    h.ai=nil
    for _,c in ipairs({'Mesh','VisualMesh'})do local mc=prop(a,c);if valid(mc)then local ai=mc:GetAnimInstance();if valid(ai)then h.ai=ai;break end end end
   end
   if not h.ai then return end
   local m=h.ai:GetCurrentActiveMontage()
   if not valid(m)then h.key=nil;h.pos=0;return end
   local key=addr(m);local pos=h.ai:Montage_GetPosition(m)or 0
   local fresh=key~=h.key or pos+.05<(h.pos or 0)
   h.key=key;h.pos=pos
   if not fresh then return end
   local kind=attackKind(a,m);if not kind then return end
   local targeted=mine(prop(a,'SeenActorAI'))
   local reach=math.max(M.MELEE,(tonumber(prop(a,'AttackRange'))or 0)*1.5)
   local aimed
   if kind=='melee'then aimed=h.d<=reach or targeted and h.d<=M.CHASE
   elseif kind=='teleport'then aimed=targeted or h.d<=M.CHASE
   else
    local fwd=a:GetActorForwardVector();local dot=fwd.X*h.dir.X+fwd.Y*h.dir.Y+fwd.Z*h.dir.Z
    aimed=targeted or dot>=.75
   end
   -- UI_MATH (02.11): anticipation only remembers who is attacking (ratio); the result is fixed on the health change
   if aimed then state.attacker=a;state.attackerAt=t end
  end)
 end
end
-- Claude 2026-11-02 (user 20:44 SETTINGS_PANEL): Ki menu AYARLAR > OYNANIS writes Mods/GokuVisualPreview/instinct_settings.txt
-- (line 1 on/off, line 2 strength %); read every 2 s. Off = no dodge and every forced flag is given back.
M.POWER=1;local settingsAt=0
local function readSettings()
 if os.clock()<settingsAt then return end;settingsAt=os.clock()+2
 local f=io.open('Mods/GokuVisualPreview/instinct_settings.txt','r');if not f then M.DODGE_ENABLED=true;M.POWER=1;return end -- job 1434b SETTINGS_AUDIT: no file = default (MODU SIFIRLA)
 local a=f:read('*l');local b=tonumber(f:read('*l')or'');f:close()
 local on=a~='off';local p=math.max(.25,math.min(2,(b or 100)/100))
 if on~=M.DODGE_ENABLED or p~=M.POWER then log('INSTINCT settings: '..(on and'on'or'off')..' strength '..math.floor(p*100)..'%')end
 M.DODGE_ENABLED=on;M.POWER=p
end
-- job 1190 COSTUME_PASSIVE GrandPriest (user 22:24): in a NON-UI Goku / Black form, every health drop has a 25 % chance to be
-- dodged like a UI dodge (all lost health given back + the short after-window); no projectile scan, no damage cut on failure.
local gpMarker,gpAt,gpOn=nil,-10,false
local function grandPriest()
 local f=state.form or'';if f==''or f:find('^Vegeta')or f:find('^Broly')then return false end
 local t=os.clock();if t-gpAt<.5 then return gpOn end;gpAt=t
 if not valid(gpMarker)then gpMarker=StaticFindObject('/Game/GokuWardrobe/Runtime/GokuWardrobeLibrary.GokuCostumeGrandPriest')end
 local sw=io.open('Mods/GokuMod/fun_costumepassives.txt','r');local off=false;if sw then off=((sw:read('*l')or''):lower():match('^%s*off'))~=nil;sw:close()end
 gpOn=not off and valid(gpMarker)and prop(gpMarker,'bIsFullyLoaded')==true
 return gpOn
end
M.GP_CHANCE=.25
M.grandPriest=grandPriest
-- Claude 2026-11-07 job 1395 GOKU_PASSIVE (user 21:31 / 21:48): every Goku form except UI / MUI / MUI2 / MUI3 has a FLAT 20 % chance
-- per incoming hit (health drop) to be dodged with the same UI dodge as GrandPriest above (lost health given back, hit reaction
-- cleared, sway pose + after-window). Same chance in every form, no stacking (with GrandPriest worn: max(25 %, 20 %)). Off with
-- FORM PASIFLERI (Mods/GokuMod/fun_passives.txt off) and in 9 Days vanilla mode (Mods/GokuVisualPreview/vanilla.txt = 1).
M.GOKU_CHANCE=.20
M.GOKU_FORMS={Base=true,SSJ=true,SSJ2=true,SSJ3=true,SSJ4=true,SSJ5=true,SSJ6=true,SSJ6Primal=true,SSJ7Hell=true,SSG=true,SSB=true,SSB2=true,SSB3=true,SSB4=true,UltraDivine=true,CCGoku=true,GokuAFSSJ8=true,GokuAFSSJ9=true,GokuAFSSJ12=true,GokuTBSSJ4=true,GokuAFSSJ10=true}
local fpAt,fpOn,fpForm=-10,false,nil
local function gokuPassive()
 local f=state.form or'';if not M.GOKU_FORMS[f]then return false end
 local t=os.clock();if t-fpAt<.5 and fpForm==f then return fpOn end;fpAt=t;fpForm=f
 local function first(p)local h=io.open(p,'r');if not h then return''end;local s=h:read('*l')or'';h:close();return s end
 fpOn=first('Mods/GokuMod/fun_passives.txt'):lower():find('off',1,true)==nil and first('Mods/GokuVisualPreview/vanilla.txt'):match('^%s*1')==nil
 return fpOn
end
M.gokuPassive=gokuPassive
-- Claude 2026-11-18 job 1540 MUI_REWARD (user 22:25): Goku's MUI mastery complete (GokuMod goku_form_mastery writes
--  Mods/GokuVisualPreview/mastery_dodge.txt = '1 <chance>') -> the UI dodge at that chance (75 %) in every other Goku form (GOKU_FORMS,
--  i.e. not UI / MUI / MUI2 / MUI3, which keep their own rules) and in the Gogeta / Vegito / Kefla forms that are not UI forms (ALIAS).
--  Same health-drop dodge as GOKU_PASSIVE (flat, no stacking: max of the flat chances), no FORM PASIFLERI switch, off in vanilla mode.
-- Claude 2026-11-27 job 3005 COMPANION_DODGE (user 12:14 'son logda ui kacisim olmaliydi neden tek yedim'): Numpad 3 rivals hit through
--  goku_companion_ai applyHit (HP set directly + a 1-HP native hit), so this module only ever saw a 1-HP loss and the dodge could not save
--  the player. Bridge for GokuMod (other Lua state): every 0.25 s Mods/GokuVisualPreview/dodge_bridge.txt =
--  'os.clock enabled flat step power window_until(os.clock) dodge_off dodge_pen take'; GokuMod rolls the same chance for its own hits and
--  on a dodge writes Mods/GokuVisualPreview/dodge_force.txt '<os.clock>' + a 1-HP native hit, which this module then counts as a success
--  (pose, shout, afterimage window) instead of rolling again.
M.BRIDGE='Mods/GokuVisualPreview/dodge_bridge.txt';M.FORCE='Mods/GokuVisualPreview/dodge_force.txt'
local brAt,forceLast=-10,0
function M.bridge(t,isUI,gp,fp,mp)
 local now=os.clock();if now-brAt<.25 and now>=brAt then return end;brAt=now
 local flat=(gp or fp or(mp or 0)>0)and M.flatSum(gp,fp,mp)or 0 -- CLAUDE 3006
 local fam=M.familyOf(state.form);local step=isUI and M.STEP[fam]or 0
 local take=(flat>0 or not isUI)and 1 or math.min(1,(M.TAKE[fam]or 1)/(M.POWER or 1))
 local win=0;if state.windowUntil and finite(t)and state.windowUntil>t then win=now+(state.windowUntil-t)end
 local hs=M.heroState()
 local f=io.open(M.BRIDGE,'w');if f then f:write(string.format('%.3f %d %.4f %.4f %.4f %.3f %s %s %.4f\n',now,M.DODGE_ENABLED==false and 0 or 1,flat,step or 0,M.POWER or 1,win,tostring(hs.dodge_off or'0'),tostring(tonumber(hs.dodge_pen)or 0),take));f:close()end
end
-- Claude 2026-11-27 job 3006 FLAT_DODGE_SUM (user 12:20 'grand priest kostumunden ve gokunun normal pasifinden de ui % si gelmeliydi'):
--  the flat UI dodges of non-UI forms ADD UP (Grand Priest 25 + Goku passive 20 + MUI reward 75 ...), capped at 100 %; before (job 1395)
--  only the largest one counted. Used by the roll below and by the GokuMod companion bridge.
function M.flatSum(gp,fp,mp)return math.max(0,math.min(1,(gp and M.GP_CHANCE or 0)+(fp and M.GOKU_CHANCE or 0)+(tonumber(mp)or 0)))end
function M.takeForce()
 local f=io.open(M.FORCE,'r');if not f then return false end;local v=tonumber((f:read('*l')or''):match('^%s*([%d%.]+)'));f:close()
 if v and v>forceLast and os.clock()-v<.6 and os.clock()>=v then forceLast=v;return true end;return false
end
M.MASTERY_FILE='Mods/GokuVisualPreview/mastery_dodge.txt'
local mdAt,mdChance=-10,0
function M.masteryForm(f)f=f or'';if M.GOKU_FORMS[f]then return true end
 return(f:find('^VegetaVegito')or f:find('^VegetaGogeta')or f:find('^VegetaKefla'))~=nil and M.ALIAS[f]==nil end
function M.masteryChance()
 if not M.masteryForm(state.form)then return 0 end
 local t=os.clock();if t-mdAt<.5 and t>=mdAt then return mdChance end;mdAt=t
 local function first(p)local h=io.open(p,'r');if not h then return''end;local s=h:read('*l')or'';h:close();return s end
 local on,c=first(M.MASTERY_FILE):match('^%s*(%d)%s*([%d%.]*)')
 local was=mdChance;mdChance=(on=='1'and first('Mods/GokuVisualPreview/vanilla.txt'):match('^%s*1')==nil)and math.max(0,math.min(1,tonumber(c)or .75))or 0
 if mdChance~=was then log('INSTINCT MUI_REWARD '..(mdChance>0 and('UI kacinma %'..math.floor(mdChance*100+.5)..' ('..tostring(state.form)..')')or'kapali'))end
 return mdChance
end
-- Claude 2026-11-07 job 1398 HERO_PASSIVES3: bridge no_react 1 (Broly DURDURULAMAZ / Gogeta SOGUKKANLI): hit reactions + stun cleared at
--  most every 0.1 s while health drops; endure 1 (Vegeta PRENSIN DAYANIKLILIGI): a lethal drop (health <= 1 % of max) is kept at 1 HP with
--  25 %, at most once per 120 s. Own path for the forms without a dodge, so the UI 1 % floor never makes it immortal.
local heroOnly={hp=nil,reactAt=0,endureAt=-1e9}
function M.heroWatch()local s=M.heroState();return s.no_react=='1'or s.endure=='1'end
function M.heroOnly(t,hp)
 local s=M.heroState();local max=prop(state.owner,'HealthMaximumPlayer');local last=heroOnly.hp;heroOnly.hp=hp
 if not(finite(last)and finite(hp)and hp<last)then return end
 if s.endure=='1'and finite(max)and max>0 and hp<=max*.01 and os.clock()-heroOnly.endureAt>=120 then
  if math.random()<.25 then heroOnly.endureAt=os.clock();pcall(function()state.owner:SetPropertyValue('HealthPlayer',math.min(max,1))end);heroOnly.hp=1
   log('HERO_PASSIVE Vegeta PRENSIN DAYANIKLILIGI: olumcul darbe -> 1 can')
   pcall(function()local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write('@hero2@PRENSIN DAYANIKLILIGI! 1 canla kaldin|.4,.6,1|3\n');f:close()end end)
  else log('HERO_PASSIVE Vegeta PRENSIN DAYANIKLILIGI: %25 tutmadi')end
 end
 if s.no_react=='1'and t>=heroOnly.reactAt then heroOnly.reactAt=t+.1;clearReact()end
end
local function tick()
 readSettings()
 if not M.DODGE_ENABLED then if uiOn then uiOn=false;projList={};fxNew={}end;if next(state.saved)then pcall(release)end;state.hp=nil;return end
 if not valid(state.owner)then return end
 if next(state.saved)then pcall(release)end
 local t=clock()
 local hp=prop(state.owner,'HealthPlayer')
 local isUI=M.rate(state.form)~=nil
 if isUI~=uiOn then uiOn=isUI;if not isUI then projList={};fxNew={}end;log('INSTINCT tarama '..(isUI and'acik ('..tostring(state.form)..')'or'kapali'))end
 local gp=not isUI and grandPriest() -- job 1190
 local fp=not isUI and gokuPassive() -- job 1395 GOKU_PASSIVE
 local mp=not isUI and M.masteryChance()or 0 -- job 1540 MUI_REWARD
 pcall(M.bridge,t,isUI,gp,fp,mp) -- CLAUDE 3005 COMPANION_DODGE
 local gg=M.gogetaReady() -- job 1397 Gogeta KUSURSUZ FUZYON
 if not isUI and not gp and not fp and not gg and finite(hp)and M.heroWatch()then pcall(M.heroOnly,t,hp)end -- job 1398
 if(not isUI and not gp and not fp and not gg and mp<=0)or not finite(hp)or Travel.cameraActive()then state.hp=hp;state.max=nil;return end
 if isUI then
 bodies()
 if t>=scanAt then scan(t)end
 local P=here();if P then watch(t,P)end
 end
 local max=prop(state.owner,'HealthMaximumPlayer')
 -- UI_MATH (user 02.11 20:59): the game ignores Invincible / bCanBeDamaged for many attacks, so the RESULT is corrected instead.
 -- Every health drop rolls the dodge chance: success = all lost health written back in the same tick, hit reaction cleared,
 -- dodge pose + shout (only when no montage runs) and a 0.45 s afterimage window in which every drop is given back; failure = the
 -- form still takes only part of the damage (UI 60%, MUI 40%, MUI2 25%, MUI3 10%, divided by the AYARLAR strength). job 1543: no
 -- health floor any more (a lethal hit can kill in every form). Form / max-health changes are not treated as hits.
 local maxOk=finite(state.max)and finite(max)and state.max>0 and math.abs(max-state.max)<=state.max*.01
 if finite(state.hp)and maxOk and hp<state.hp then
  local before,loss=state.hp,state.hp-hp;local fixed
  if state.windowUntil and t<state.windowUntil then fixed=before
  elseif gg and M.gogetaUse()then fixed=before;state.windowUntil=t+M.AFTER;state.cleanUntil=t+.45;state.swayAt=t;state.successes=(state.successes or 0)+1 -- job 1397
  else
   local a=(state.attacker and valid(state.attacker)and state.attackerAt and t-state.attackerAt<3)and state.attacker or(state.nearest and state.nearest.actor)
   local ratio=a and ratioAgainst(a);local chance=(gp or fp or mp>0)and M.flatSum(gp,fp,mp)or M.chance(ratio,state.form) -- job 1395 / 1540 flat UI dodges; CLAUDE 3006: they add up (cap 100 %)
   state.attempts=(state.attempts or 0)+1;state.hpRolledAt=t
   local forced=M.takeForce() -- CLAUDE 3005: GokuMod already dodged this companion hit
   if forced or math.random()<chance then
    state.successes=(state.successes or 0)+1;fixed=before;state.windowUntil=t+M.AFTER;state.cleanUntil=t+.45;state.swayAt=t
    if state.attempts<=20 or state.attempts%50==0 then log(string.format('DODGE KACTI loss=%.3g chance=%.0f%% ratio=%s (%d/%d)',loss,chance*100,ratio and string.format('%.3g',ratio)or'?',state.successes,state.attempts))end
   else
    local take=(gp or fp or mp>0)and 1 or math.min(1,(M.TAKE[M.ALIAS[(state.form or''):gsub('^Black','')]or(state.form or''):gsub('^Black','')]or 1)/(M.POWER or 1))
    fixed=before-loss*take
    if not(hp>0)then fixed=hp end -- job 1543: a hit that took health to 0 is lethal (the game clamps at 0, the partial-damage give-back would revive)
    if state.attempts<=20 or state.attempts%50==0 then log(string.format('DODGE yedi loss=%.3g -> %.3g (%.0f%%) chance=%.0f%%',loss,loss*take,take*100,chance*100))end
   end
  end
  -- Claude 2026-11-18 job 1543 (user-approved): the 1 % health floor is gone in every form, UI / MUI / MUI2 / MUI3 (and the UI aliases) too;
  --  the dodge roll and the partial damage of a failed roll (UI 60 / MUI 40 / MUI2 25 / MUI3 10 %) are unchanged, a lethal hit can kill.
  --  (job 1542 had removed it for the flat Goku / Grand Priest / MUI reward / fusion rolls.)
  if fixed>hp then pcall(function()state.owner:SetPropertyValue('HealthPlayer',fixed)end);hp=fixed end
  if fixed>=before then clearReact()end
  state.verifyAt=t+.5;state.verifyHp=hp
 end
 if state.verifyAt and t>=state.verifyAt then
  state.verifyAt=nil;state.verifies=(state.verifies or 0)+1
  if state.verifies<=10 then local now=prop(state.owner,'HealthPlayer');log(string.format('DODGE verify hp written=%.4g now=%.4g',state.verifyHp or 0,now or -1))end
 end
 state.hp=hp;state.max=max
 pcall(reactWatch,t)
 local okC,eC=pcall(hitClean,t);if not okC and errors<5 then errors=errors+1;log('DODGE clean '..tostring(eC))end
 local okP,eP=pcall(projWatch,t);if not okP and errors<5 then errors=errors+1;log('DODGE proj '..tostring(eP))end
 if state.windowUntil and t<state.windowUntil then if clearReact()and not state.swayAt and state.swayedIn~=state.windowUntil then state.swayedIn=state.windowUntil;state.swayAt=t end end
 if state.swayAt and t>=state.swayAt then state.swayAt=nil;local ok,e=pcall(sway);if not ok and errors<5 then errors=errors+1;log('DODGE sway '..tostring(e))end end
end

-- Claude 2026-11-05 job 761: session dodge totals for the KameMenu fight summary (Mods/GokuVisualPreview/instinct_stats.txt
-- "<successes> <attempts>"), written at most once per second and only when they change.
local statsAt,statsLast=0,nil
local function writeStats()
 local t=os.clock();if t<statsAt then return end;statsAt=t+1
 local line=tostring(state.successes or 0)..' '..tostring(state.attempts or 0);if line==statsLast then return end
 local ok,f=pcall(io.open,'Mods/GokuVisualPreview/instinct_stats.txt','w');if ok and f then f:write(line);f:close();statsLast=line end
end
function M.sync(active,owner,logger)
 pcall(writeStats)
 log=logger or log;if not valid(owner)or not valid(active.component)then return end
 gameplay=gameplay or StaticFindObject('/Script/Engine.Default__GameplayStatics')
 if not same(owner,state.owner)or state.form~=active.form or not same(active.actor,state.actor)then
  local w=addr(owner:GetWorld())
  local keep=same(owner,state.owner)and w==state.world
  if not keep and state.world and state.world~=w then leftWorlds[state.world]=true end -- job 2187 TARGET_SUBLEVEL
  -- flags we forced stay recorded so they are restored once the transformation finishes
  state={owner=owner,actor=active.actor,mesh=active.component,form=active.form,active=active,world=w,saved=state.saved or {},
   maxHealth={},attempts=state.attempts,successes=state.successes}
  if not keep then hostiles={}end
  if w~=nil then for k in pairs(leftWorlds)do if k==w then leftWorlds[k]=nil end end end -- job 2187 TARGET_SUBLEVEL: the current world is never 'left'
  if M.rate(active.form)then log('INSTINCT '..tostring(active.form)..' otomatik kacinma aktif (job 1453: guc orani <= 10x %100, her +5x -'..tostring((M.STEP[M.familyOf(active.form)]or 0)*100)..' puan)')end
  return
 end
 state.mesh=active.component;state.actor=active.actor;state.active=active
end
-- Claude 2026-11-02: goku_voice skips the hurt grunt while a dodge window is open
function M.dodging()return state.windowUntil~=nil and clock()<state.windowUntil end
function M.tick()end
local function loadClips()
 local path='/Game/GokuInstinct/GokuInstinctLibrary';local source=StaticFindObject(path..'.GokuInstinctLibrary')
 if not valid(source)then local r=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers');source=r:GetAsset({ObjectPath=FName(path..'.GokuInstinctLibrary'),PackageName=FName(path),PackagePath=FName('/Game/GokuInstinct'),AssetName=FName('GokuInstinctLibrary'),AssetClass=FName('ObjectLibrary')})end
 assert(valid(source),'Instinct library unavailable')
 library=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuInstinctRetained'),0x80,0,false,false,source)
 local n=0
 for _,rig in ipairs({'ALS','Flight'})do for i=1,4 do local s='Sway'..i;clips[rig..i]=StaticFindObject('/Game/GokuInstinct/'..rig..'/'..s..'.'..s);if valid(clips[rig..i])then n=n+1 end end end
 return n
end
function M.preload(logger)
 log=logger or log
 if not M.DODGE_ENABLED then log('INSTINCT automatic dodge disabled');return end
 local ok,n=pcall(loadClips)
 if ok then log('INSTINCT sway clips '..tostring(n)..'/8')else log('INSTINCT sway clips unavailable ('..tostring(n)..'); dodge works without the pose')end
 if not loopStarted then
  loopStarted=true
  Travel.loop(M.TICK,function()
   local good,e=pcall(tick)
   if not good and errors<5 then errors=errors+1;log('DODGE tick '..tostring(e))end
   return false
  end)
 end
 log('INSTINCT v3 Lua dodge ready: no native DLL; melee + ki + beam, ground + flight; Ki cost 0')
end
-- Claude 2026-11-19 job 1573 PROJ_TRAVEL (scan 19.11d): the dodged projectiles (projOff, collision off until they fly past), the projectile
--  list and the hit-effect list of the old world are dropped on a map change too; projWatch used to call valid() on an old projOff actor in
--  the new world (its time is over -> 'restore collision' branch = stale-handle crash pattern). The engine destroys them with the world.
Travel.listen(function()state={saved={}};hostiles={};scanAt=0;projOff={};projSeen={};projList={};fxNew={}end)
return M
-- Claude 2026-11-11 job 1413b GOKU_AF_REAL: GokuAFSSJ9 added like GokuAFSSJ8 (comment after the final statement)
-- Claude 2026-11-11 job 1413c GOKU_SSJ12: GokuAFSSJ12 added like GokuAFSSJ9 (comment after the final statement)
-- Claude 2026-11-12 job 1429b GOKU_TB_SSJ4: GokuTBSSJ4 / TB staff added (comment after the final statement)
