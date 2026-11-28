-- Claude 2026-11-14 job 1474 SFX_TYPEB (user: 'sesler dogru ekle'): AYARLAR > MUZIK VE SES 'SESLER: VANILLA / DRAGON BALL (SADECE BEN) /
-- DRAGON BALL (HERKES)' (Mods/GokuVisualPreview/sfx_mode.txt: vanilla | me | all, no file = VANILLA = nothing changes).
-- Sounds (ZZ_GokuSfx_P, /Game/GokuSfx/Sfx, decoded from DBSZ se_battle): Type B hits fxSE_HIT_00_00_00/01/02_TypeB (light / medium /
--  heavy, the BlowS/M/L ground blows share them), parry fxSE_Act_09_03_03_parry_TypeB; shared A/B sounds: swing SmashWind_Swing_Lv1,
--  guard HIT_02_01_02_GuardExpL, dash DEMO_NoAuraDash_0, teleport / vanish fxSE_CMN_SC, landing FootStep_2_Landing_S, big landing
--  JMP_BIG_LANDING. Not used: the HIT_02_00 TypeB group (meaning unclear), beam and aura sounds (unchanged).
-- How: the game's sound calls (GameplayStatics PlaySoundAtLocation / SpawnSoundAtLocation / SpawnSoundAttached / PlaySound2D) are
--  watched. A game sound whose name reads as a hit / swing / guard / parry / dash / teleport / landing (never beam, aura, ki, voice,
--  music, UI, footsteps) is muted at its asset (VolumeMultiplier 0, restored when SESLER goes back to VANILLA) and the DBSZ sound plays
--  at the same place with the game sound's own sound class + attenuation. A sound only gets muted after it was seen once (sounds the
--  game plays without these calls are never muted - no silent hits). SADECE BEN: only sounds used by the player (its pawn, flight pawn,
--  player reference) and never by an NPC; a sound both use stays vanilla. HERKES: every matching sound (NPCs, Numpad 3 rivals too).
--  Log: SFX seen <asset> by <class> -> <category> (first 80), SFX mode ... .
-- Claude 2026-11-14 job 1479 SFX_FIX (user: DBSZ hits never played; log 12:16-12:30: hits seen, only teleports played): ROOT CAUSE - the
--  replacement was played from INSIDE the PlaySoundAtLocation hook with PlaySoundAtLocation itself (a re-entrant call of the hooked
--  function, failed silently); teleports came through SpawnSoundAttached and worked. Now every replacement is queued and played on
--  the next game-thread tick (ExecuteInGameThread), errors logged, 'SFX play <clip> (<cat>)' logged per category (10 each, the 20-line
--  budget was eaten by teleports). Rock / stone / projectile impacts are not melee hits (skipped). SADECE BEN: a hit sound in an NPC's
--  context (the NPC is hit) is the player's hit -> DBSZ; the player's own hurt sounds (PLAYER_HIT / Player_Hurt in the player's
--  context = an NPC hit the player) stay vanilla; dash / teleport / landing / guard / swing only in the player's context (walking body
--  MannequinCharacter_C and flight pawn both count). Works from the first occurrence. Unclassified player sounds: 'SFX other <asset>'
--  (first 40) so the guard / dash / landing names can be added.
-- Claude 2026-11-14 job 1483 SFX_HITS (user: 'vurus sesleri hala calismiyor' + 'sadece duz vurus sesleri kalsin'; log 13:44: PLAYER_HIT seen,
--  'SFX play failed DBSZ_HitM' every time, teleports played). What was wrong: (1) the player's own punches / kicks never reach the
--  GameplayStatics sound calls we watch (the struck NPC plays its ImpactSFX inside its Blueprint), so there was nothing to replace;
--  only PLAYER_HIT (an NPC hitting the player) was seen, and (2) its replacement was played with the hidden walking body as the world
--  context and failed (the teleport ones used the flight pawn). The pak is fine (ZZ_GokuSfx_P lists DBSZ_HitL/M/H .uasset + .ubulk).
--  Now ONLY the plain melee hit sounds change (Type B light / medium / heavy): swing, guard, parry, dash, teleport and landing are the
--  game's own again. The hits come from the struck character's HealthDecrease (Dajir_Character: every NPC and Numpad 3 rival; Melee?
--  = true, attacker = Owner): SADECE BEN = the player is the attacker, HERKES = any attacker, + the NPC / rival hits on the player
--  (PLAYER_HIT and the other hit sounds seen in the sound calls). Heavy = launch / knock-down / guard break / hit-back, light = a fast
--  follow-up (< 0.3 s), else medium. The struck NPC's own ImpactSFX is muted for that one hit (0.4 s) so only the DBSZ hit is heard.
--  Played at the hit with PlaySoundAtLocation, world = the player's pawn (fallbacks SpawnSoundAtLocation, PlaySound2D; the first error
--  texts are logged). Our Lua punches (GokuKameMenu goku_cs_punch / dbsz_avatar -> dbsz_sfx) map their SZ hit ids to the same three.
-- Claude 2026-11-14 job 1489 SFX_FIX2 (log 15:34-15:38): (1) PlaySoundAtLocation takes 11 parameters in UE5.0 - 10 were passed, every play
--  errored and fell back; now SpawnSoundAtLocation first. (2) RegisterHook on the Blueprint HealthDecrease fails in this UE4SS (the
--  player's DBSZ hits never played): the game's own hit sound of the struck character (seen through the GameplayStatics hooks) is the
--  player's hit when the player's attack montage ran within 0.6 s (M.attTick, goku_cs_punch classify rules + heavy flags) and the
--  struck one is within 9 m: that vanilla sound muted 0.8 s, DBSZ Type B hit played (heavy / combo light / medium). HERKES: every hit
--  sound. Hit hook: 3 tries, then given up (one line). Log: SFX hit <weight> (player) on <class> via <asset>.
-- Claude 2026-11-14 job 1488 LAND_SFX (user: 'yere carpma / cakilma DB sesleri kalsin'): a character launched / knocked down by a melee
--  hit (HealthDecrease Launch? / KnockDown?; SADECE BEN: the player's hits, HERKES: any attacker - companions, NPCs, Numpad 3 rivals)
--  is followed for 6 s: when it falls (MovementMode Falling) and lands again after >= 0.35 s in the air -> DBSZ Landing_S (DBSZ_Land),
--  >= 1.2 s in the air -> JMP_BIG_LANDING (DBSZ_LandBig), at its feet with the 1483 play path (player pawn, pitch +-5 %, vol +-10 %).
--  Ordinary landings (no hit before) stay vanilla. A crash already played by GokuKameMenu (punch flight crater, NPC_PUNCH, rival slam)
--  is skipped (Mods/GokuVisualPreview/sfx_land_last.txt). Plain hits unchanged. The hit hook error is now logged once.
local M={FILE='Mods/GokuVisualPreview/sfx_mode.txt',SEEN_LOG=80,ME_MIN=2,LIB='/Game/GokuSfx/Runtime/GokuSfxLibrary',DIR='/Game/GokuSfx/Sfx/'}
M.CLIPS={hitL='DBSZ_HitL',hitM='DBSZ_HitM',hitH='DBSZ_HitH'} -- job 1483: plain hits only
-- job 1483 (user 'her seferinde ayni vurus sesini vermicek degil mi'): every Type B hit variant of DBSZ se_battle per weight (the bank has
--  two: fxSE_HIT_00_00_0x and fxSE_HIT_02_00_0x TypeB), a random pick never the same clip twice in a row (per weight), pitch +-5 %, volume +-10 %
M.VARIANTS={hitL={'DBSZ_HitL','DBSZ_HitL2'},hitM={'DBSZ_HitM','DBSZ_HitM2'},hitH={'DBSZ_HitH','DBSZ_HitH2'}};M.PITCH=.05;M.VOL=.10;M.rnd=math.random
M.VARIANTS.land={'DBSZ_Land'};M.VARIANTS.landBig={'DBSZ_LandBig'} -- job 1488 LAND_SFX: Landing_S / JMP_BIG_LANDING
M.lastClip={}
-- pure: next clip id for a weight, never the previous one when there is a choice (have(id) = loaded)
function M.pickClip(cat,have,r)local list=M.VARIANTS[cat];if not list then return nil end;local ok={}
 for _,id in ipairs(list)do if not have or have(id)then ok[#ok+1]=id end end
 if #ok==0 then return nil end;if #ok>1 then local o={};for _,id in ipairs(ok)do if id~=M.lastClip[cat]then o[#o+1]=id end end;ok=o end
 local id=ok[math.floor((r or M.rnd())*#ok)+1]or ok[#ok];M.lastClip[cat]=id;return id end
function M.vary()local r=M.rnd;return 1+(r()*2-1)*M.VOL,1+(r()*2-1)*M.PITCH end
M.SKIP={'beam','kame','aura','charge','chg','blast','ki_','_ki','kiball','energy','voice','vocal','vo_','grunt','pain','laugh','scream','shout',
 'music','mus_','ui_','_ui','menu','click','footstep','foot_step','step_','amb','wind_loop','explosion','explode','thunder','spark','scouter','transform',
 'ssj','powerup','power_up','genki','galick','final','spirit','flame','fire','electric','lightning','/gokusfx/',
 'stone','rock','/waves/','projectile','debris','crumble','destruct', -- job 1479: rock / projectile impacts are no melee hits
 'parry','perfectblock','block','guard','shield','teleport','vanish','warp','instant','afterimage','dash','boost','zoom','land','whoosh','swoosh',
 'swing','woosh','swish','sword','slash','blade'} -- job 1483: only plain hits change; these stay the game's own
M.RULES={ -- order matters: the first match wins (job 1483: hits only)
 {'heavy','hitH'},{'strong','hitH'},{'big','hitH'},{'finisher','hitH'},{'knockback','hitH'},{'launch','hitH'},
 {'light','hitL'},{'small','hitL'},{'weak','hitL'},{'jab','hitL'},
 {'punch','hitM'},{'kick','hitM'},{'hit','hitM'},{'impact','hitM'},{'smack','hitM'},{'slap','hitM'},{'melee','hitM'},{'strike','hitM'}}
local log=function()end
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function fname(o)local ok,n=pcall(function()return o:GetFullName()end);return ok and n or''end
local function unwrap(v)local ok,o=pcall(function()return v:get()end);if ok and o~=nil then return o end;return v end
-- pure: sound asset path -> category | nil
function M.classify(path)
 local p=tostring(path or''):lower();local leaf=p:match('([^/%.]+)$')or p
 for _,w in ipairs(M.SKIP)do if p:find(w,1,true)then return nil end end
 for _,r in ipairs(M.RULES)do if leaf:find(r[1],1,true)then return r[2]end end
 return nil
end
function M.parseMode(s)s=tostring(s or''):lower():match('^%s*(%S*)')or'';if s=='me'or s=='all'then return s end;return'vanilla'end
local modeV,modeAt='vanilla',-10
function M.mode()local now=os.clock();if now-modeAt<1 and now>=modeAt then return modeV end;modeAt=now
 local v;pcall(function()local f=io.open(M.FILE,'r');if f then v=f:read('*l');f:close()end end);modeV=M.parseMode(v);return modeV end
-- per asset: {obj, cat, field, orig, muted, me=count, npc=count}
local assets={};M.assets=assets
M.other={}
local clips={};local retained,helper;local seenN=0;local playN=0;local started=false;local lastMode=nil;local errs=0
local function lib()
 if valid(retained)then return true end
 local ok=pcall(function()
  local p=M.LIB;local n=p:match('([^/]+)$');local src=StaticFindObject(p..'.'..n)
  if not valid(src)then local reg=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
   src=reg:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName('/Game/GokuSfx/Runtime'),AssetName=FName(n),AssetClass=FName('ObjectLibrary')})end
  assert(valid(src),'sfx library missing')
  retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuSfxRetained'),0x80,0,false,false,src)
 end)
 return ok and valid(retained)
end
local function find(id)local c=clips[id];if valid(c)then return c end;c=StaticFindObject(M.DIR..id..'.'..id);if valid(c)then clips[id]=c;return c end end
local function clip(cat)
 local id=M.pickClip(cat,function(x)return find(x)~=nil end);if not id then return nil end
 return find(id),id
end
local function setVol(a,v)
 if a.field then pcall(function()a.obj:SetPropertyValue(a.field,v)end)end
end
local function mute(a,on)
 if on==a.muted or not valid(a.obj)then return end
 if not a.field then for _,k in ipairs({'VolumeMultiplier','Volume'})do local v=prop(a.obj,k);if type(v)=='number'then a.field=k;a.orig=v;break end end end
 if not a.field then return end
 setVol(a,on and 0 or a.orig);a.muted=on
end
function M.restoreAll()for _,a in pairs(assets)do mute(a,false)end;for _,a in pairs(M.impacts or{})do mute(a,false)end end
-- pure-ish decision: should this asset be replaced for this caller in this mode?
function M.wants(mode,a,isPlayer)
 if mode=='all'then return true end
 if mode=='me'then -- job 1479: a hit sound in an NPC's context = the NPC is hit (by the player); the player's own hurt sound = an NPC hit
  return false -- job 1483: SADECE BEN = the player's own hits, they come through the hit hook (onHit), not the sound calls
 end
 return false
end
local function isPlayerActor(o)
 if not valid(o)then return false end
 local n=fname(o)
 for _,k in ipairs(M.playerNames or{})do if k~=''and n==k then return true end end
 local ow;pcall(function()ow=o:GetOwner()end);if valid(ow)then n=fname(ow);for _,k in ipairs(M.playerNames or{})do if k~=''and n==k then return true end end end
 return false
end
function M.setPlayers(list)M.playerNames=list end
local function refreshPlayers()
 local ok=pcall(function()
  local pc=FindFirstOf('PlayerController');local pawn=valid(pc)and pc.Pawn or nil;local out={}
  if valid(pawn)then out[#out+1]=fname(pawn);local r=prop(pawn,'PlayerReference');if valid(r)then out[#out+1]=fname(r)end end
  M.playerNames=out
 end)
 return ok
end
-- Claude 2026-11-21 job 2135 SFX_DISTANCE (user: 'rakipler birbiriyle vs atarken dragonball vurus sesleri vs geliyor ya, 5 metre icinde o ses normal gelsin ve 75 metreden
--  otedeki db vurus sesleri tamamen kesilsin. 5m %100 ses ise 75m %0'): every DRAGON BALL sound this module plays gets a distance gain from the
--  listener (the player camera, PlayerCameraManager:GetCameraLocation; fallback the player pawn): <= NEAR 5 m = 1 (exactly as before),
--  linear down to 0 at FAR 75 m, and at / past 75 m the sound is not spawned at all (a muted vanilla sound stays muted = silence there).
--  The gain multiplies the +-10 % volume variation. These sounds are spawned with no attenuation (job 1483: none copied), so the gain is the
--  only distance rule - near sounds keep today's level. The first play of each clip logs its own AttenuationSettings (att=none | <asset>).
--  Log: 'SFX dist <m> vol <x> <clip>' (first DIST_LOGS, then at most one per DIST_EVERY s). Explosion, jump, cloth, music, voices: not here.
M.NEAR=500;M.FAR=7500;M.DIST_LOGS=20;M.DIST_EVERY=10;M.attSeen={}
function M.gain(d)d=tonumber(d);if not d or d~=d then return 1 end;if d<=M.NEAR then return 1 end;if d>=M.FAR then return 0 end;return(M.FAR-d)/(M.FAR-M.NEAR)end -- pure
function M.listener()local L
 pcall(function()local pc=FindFirstOf('PlayerController');if not(pc and pc:IsValid())then return end
  pcall(function()local cm=pc.PlayerCameraManager;if cm and cm:IsValid()then local q=cm:GetCameraLocation();if q and tonumber(q.X)then L={X=q.X,Y=q.Y,Z=q.Z}end end end)
  if not L then pcall(function()local p=pc.Pawn;if p and p:IsValid()then local q=p:K2_GetActorLocation();L={X=q.X,Y=q.Y,Z=q.Z}end end)end end)
 return L end
function M.distGain(at,actor) -- at = {X,Y,Z} or nil (then the actor's location); no listener / place = 1 (as before)
 if not(type(at)=='table'and tonumber(at.X))and actor then pcall(function()local q=actor:K2_GetActorLocation();at={X=q.X,Y=q.Y,Z=q.Z}end)end
 if not(type(at)=='table'and tonumber(at.X))then return 1,nil end
 local L=M.listener();if not(L and tonumber(L.X))then return 1,nil end
 local dx,dy,dz=at.X-L.X,at.Y-L.Y,at.Z-L.Z;local d=math.sqrt(dx*dx+dy*dy+dz*dz);return M.gain(d),d end
function M.attOf(clip,s)if M.attSeen[clip]then return''end;M.attSeen[clip]=true;local n='none'
 pcall(function()local a=s:GetPropertyValue('AttenuationSettings');if a and a:IsValid()then n=a:GetFullName():match('([^%./]+)$')or'?'end end);return' att='..n end
function M.distLog(d,g,clip,skip,att)local now=os.clock();M.distN=(M.distN or 0)+1
 if M.distN<=M.DIST_LOGS or now>=(M.distAt or 0)or now<(M.distAt or 0)-60 then M.distAt=now+M.DIST_EVERY
  log(string.format('SFX dist %s vol %s %s%s',d and string.format('%.0fm',d/100)or'?',skip and'skip (past 75 m, not played)'or string.format('%.2f',g),tostring(clip),att or''))end end
local playErrs=0
local function pawnCtx()local ok,p=pcall(function()local pc=FindFirstOf('PlayerController');return valid(pc)and pc.Pawn or nil end);if ok and valid(p)then return p end end
local function playAt(world,cat,loc,orig,twoD)
 local c,cid=clip(cat);if not valid(c)then if errs<5 then errs=errs+1;log('SFX clip missing for '..cat..' (pak not loaded?)')end;return end
 local vol,pitch=M.vary()
 pcall(function()if valid(orig)then local cls=prop(orig,'SoundClassObject');if valid(cls)then c:SetPropertyValue('SoundClassObject',cls)end end end) -- job 1483: no attenuation copy
 helper=valid(helper)and helper or StaticFindObject('/Script/Engine.Default__GameplayStatics')
 local ctx=pawnCtx()or world -- job 1483: the hidden walking body failed as world context
 if not loc then pcall(function()local q=ctx:K2_GetActorLocation();loc={X=q.X,Y=q.Y,Z=q.Z}end)end
 do local g,dm=M.distGain(loc);local att=M.attOf(cid,c);if g<=0 then M.distLog(dm,0,cid,true,att);return end;vol=vol*g;M.distLog(dm,g,cid,false,att)end -- Claude 2026-11-21 job 2135 SFX_DISTANCE
 local tries={
  {'SpawnSoundAtLocation',function()helper:SpawnSoundAtLocation(ctx,c,{X=loc.X,Y=loc.Y,Z=loc.Z},{Pitch=0,Yaw=0,Roll=0},vol,pitch,0,nil,nil,true)end}, -- job 1489: first
  {'PlaySoundAtLocation',function()helper:PlaySoundAtLocation(ctx,c,{X=loc.X,Y=loc.Y,Z=loc.Z},{Pitch=0,Yaw=0,Roll=0},vol,pitch,0,nil,nil,nil,nil)end}, -- job 1489: 11 parameters
  {'PlaySound2D',function()helper:PlaySound2D(ctx,c,vol,pitch,0,nil,nil,false)end}}
 local ok,how=false,nil
 for i,tr in ipairs(tries)do if i<3 and not loc then else local good,e=pcall(tr[2]);if good then ok=true;how=tr[1];break end
  if playErrs<6 then playErrs=playErrs+1;log('SFX play error '..tr[1]..' '..tostring(cid)..': '..tostring(e))end end end
 local n=(M.playLog[cat]or 0)
 if ok then M.plays=(M.plays or 0)+1;if n<10 then M.playLog[cat]=n+1;log(string.format('SFX play %s (%s, %s, vol %.2f, pitch %.2f)',tostring(cid),cat,tostring(how),vol,pitch))end
 elseif errs<10 then errs=errs+1;log('SFX play failed '..tostring(cid)..' ('..cat..')')end
end
M.playAt=playAt
M.playLog={}
-- job 1479: never call the hooked GameplayStatics functions from inside their own hook - play on the next game-thread tick
local queue={}
local function later(fn)
 if type(ExecuteInGameThread)=='function'then local ok=pcall(ExecuteInGameThread,function()local ok2,e=pcall(fn);if not ok2 and errs<10 then errs=errs+1;log('SFX play error '..tostring(e))end end);if ok then return end end
 queue[#queue+1]=fn
end
function M.flush()local q=queue;queue={};for _,fn in ipairs(q)do local ok,e=pcall(fn);if not ok and errs<10 then errs=errs+1;log('SFX play error '..tostring(e))end end end
local function vec(v)local ok,t=pcall(function()local x=unwrap(v);return{X=x.X,Y=x.Y,Z=x.Z}end);if ok and t and type(t.X)=='number'then return t end end
-- job 1483: the hits themselves (the struck character's HealthDecrease), heavy / light / medium
M.HIT_HOOK='/Game/AdvancedLocomotionV3/Blueprints/Dajir_Character.Dajir_Character_C:HealthDecrease'
local lastHitAt=-10;local hitN=0;local unmute={};M.impacts={}
local function bool(v)local x=unwrap(v);return x==true end
local function num(v)local x=unwrap(v);return tonumber(x)or 0 end
function M.hitCat(launch,amount,down,guardBreak,hitback,dt)
 if launch or(tonumber(amount)or 0)>0 or down or guardBreak or hitback then return'hitH'end
 if dt and dt>=0 and dt<.6 then return'hitL'end -- a combo follow-up
 return'hitM'end
-- job 1488 LAND_SFX: launched / knocked-down characters until they land
M.lands={};M.LAND_MAX=12;M.LAND_T=6;M.LAND_MIN_AIR=.35;M.LAND_BIG_AIR=1.2
M.LAND_FILE='Mods/GokuVisualPreview/sfx_land_last.txt';M.LAND_GAP=.8;M.LAND_DIST=2000
function M.landRecent(at,now,txt) -- pure: the same crash was played a moment ago (same format as GokuKameMenu dbsz_sfx)
 local t,x,y,z=tostring(txt or''):match('^(%S+)%s+(%S+)%s+(%S+)%s+(%S+)');t,x,y,z=tonumber(t),tonumber(x),tonumber(y),tonumber(z)
 if not(t and x and y and z and type(at)=='table'and tonumber(at.X))then return false end
 if now-t>M.LAND_GAP or now<t-.05 then return false end
 local dx,dy,dz=at.X-x,at.Y-y,at.Z-z;return dx*dx+dy*dy+dz*dz<M.LAND_DIST*M.LAND_DIST end
-- pure: one tracked character, its movement mode now -> nil (keep) | 'drop' | 'land', big
function M.landStep(e,md,now)
 if now-e.t0>M.LAND_T or now<e.t0 then return'drop'end
 if md==3 then if not e.air then e.air=true;e.airAt=now end;return nil end
 if e.air and(md==1 or md==2)then local air=now-(e.airAt or now);if air>=M.LAND_MIN_AIR then return'land',air>=M.LAND_BIG_AIR end;return'drop'end
 if not e.air and now-e.t0>1.5 then return'drop'end
 return nil end
function M.trackLand(a,why)if not valid(a)then return end;local k=fname(a);local e=M.lands[k]
 if e then e.t0=os.clock();return end;local n=0;for _ in pairs(M.lands)do n=n+1 end;if n>=M.LAND_MAX then return end
 M.lands[k]={a=a,t0=os.clock(),why=why}end
local landN=0
function M.landTick()
 local now=os.clock()
 for k,e in pairs(M.lands)do
  local md;if valid(e.a)then local cm=prop(e.a,'CharacterMovement');if valid(cm)then md=tonumber(prop(cm,'MovementMode'))end end
  local r,big='drop',false;if valid(e.a)then r,big=M.landStep(e,md,now)end
  if r then M.lands[k]=nil end
  if r=='land'and lib()then
   local L;pcall(function()local q=e.a:K2_GetActorLocation();L={X=q.X,Y=q.Y,Z=q.Z-90}end)
   if L then local txt;pcall(function()local f=io.open(M.LAND_FILE,'r');if f then txt=f:read('*l');f:close()end end)
    if M.landRecent(L,now,txt)then if landN<10 then landN=landN+1;log('SFX land skipped (already played) '..((k:match('^(%S+)'))or'?'))end
    else pcall(function()local f=io.open(M.LAND_FILE,'w');if f then f:write(string.format('%.3f %.1f %.1f %.1f',now,L.X,L.Y,L.Z));f:close()end end)
     if landN<20 then landN=landN+1;log(string.format('SFX land %s %s after %.2f s in the air (%s)',big and'DBSZ_LandBig (JMP_BIG_LANDING)'or'DBSZ_Land (Landing_S)',((k:match('^(%S+)'))or'?'),now-(e.airAt or now),tostring(e.why)))end
     local a=e.a;later(function()playAt(a,big and'landBig'or'land',L,nil,false)end)end end
  end
 end
end
function M.onHit(npc,melee,owner,launch,amount,down,guardBreak,hitback)
 local mode=M.mode();if mode=='vanilla'or not melee then return end
 local isP=isPlayerActor(owner)
 if(launch or down)and(mode=='all'or isP)then pcall(M.trackLand,npc,(launch and'launch'or'knock-down')..(isP and' by the player'or''))end -- job 1488 LAND_SFX
 if mode=='me'and not isP then return end
 local now=os.clock();local cat=M.hitCat(launch,amount,down,guardBreak,hitback,now-lastHitAt);lastHitAt=now
 if not lib()then return end
 -- the struck NPC's own impact sound (spawned by its HealthDecrease) is muted for this hit only
 local s=prop(npc,'ImpactSFX');if valid(s)then local p=fname(s):match('^%S+%s+(.+)$')or fname(s);local a=M.impacts[p];if not a then a={obj=s};M.impacts[p]=a end;mute(a,true);unmute[p]=now+.4 end
 local L;pcall(function()local q=npc:K2_GetActorLocation();L={X=q.X,Y=q.Y,Z=q.Z}end)
 if hitN<10 then hitN=hitN+1;log('SFX hit '..cat..' on '..((fname(npc):match('^(%S+)'))or'?')..' by '..((fname(owner):match('^(%S+)'))or'?')..(isP and' (player)'or''))end
 later(function()playAt(npc,cat,L,nil,false)end)
end
local function unmuteTick()local now=os.clock();for p,t in pairs(unmute)do if now>=t or now<t-1 then unmute[p]=nil;local a=M.impacts[p];if a then mute(a,false)end end end end
local hitHooked=false
local function hookHits()
 if hitHooked or type(RegisterHook)~='function'then return hitHooked end
 local ok,e=pcall(RegisterHook,M.HIT_HOOK,function(self,damage,montage,delay,spread,launch,amount,hitstop,melee,head,owner,rate,hitback,down,gb)
  if M.mode()=='vanilla'then return end
  pcall(M.onHit,unwrap(self),bool(melee),unwrap(owner),bool(launch),num(amount),bool(down),bool(gb),bool(hitback))end)
 hitHooked=ok;M.hookErr=not ok and tostring(e)or nil;if ok then log('SFX hit hook on (Dajir_Character HealthDecrease)')end
 if not ok and not M.hookErrLogged then M.hookErrLogged=true;log('SFX hit hook unavailable (Blueprint HealthDecrease; this UE4SS cannot hook it, not retried): '..(tostring(e):match('^[^\n]*')or'?'))end -- job 1488; job 1534: one try, one line
 return hitHooked
end
-- job 1489: the player's own attack (montage / heavy flags of the pawn and its walking body), sampled every tick (0.1 s)
M.att={fl={}};M.ATT_WIN=.6;M.ATT_RANGE=900;M.HOLD=.8;M.hold={};M.HOOK_TRIES=1;M.HEAVY_FLAGS={'Crushing?','IsStrongMelee?','PlayerCrush'}
M.MPAT={{'dodge',{'dodge','roll','evade','teleport','dash','step'}},{'block',{'block','guard','parry','defen','shield'}},
 {'heavy',{'heavy','kick','smash','finish','charged','uppercut','slam','throw','grab','stomp','hammer'}},{'ki',{'kiblast','ki_','blast','shoot','projectile','cast','kod','fire','energy','beam'}},
 {'attack',{'attack','punch','combo','melee','strike','jab','hook','atk','hit_','slash','swing','string'}}}
M.MIGN={'kame','goku_','transform','hitreact','hit_react','react','stun','knock','death','getup','get_up','powerup','power_up','charge'}
function M.classifyMontage(name) -- pure, the goku_cs_punch rules
 local n=tostring(name or''):lower();if n==''or n:find('^animmontage_')then return nil end
 for _,w in ipairs(M.MIGN)do if n:find(w,1,true)then return nil end end
 for _,p in ipairs(M.MPAT)do for _,w in ipairs(p[2])do if n:find(w,1,true)then return p[1]end end end end
local function montageName(a)local ok,n=pcall(function()local m=a:GetPropertyValue('Mesh');local ai=m:GetAnimInstance();if not valid(ai)then return nil end
 local mt=ai:GetCurrentActiveMontage();if not valid(mt)then return nil end;return mt:GetFName():ToString()end);if ok then return n end end
function M.attTick(now)
 if not valid(M.att.pawn)or now>=(M.att.pawnAt or 0)or now<(M.att.pawnAt or 0)-5 then M.att.pawnAt=now+.5;M.att.pawn=pawnCtx()end
 local pawn=M.att.pawn;if not valid(pawn)then return end
 local list={pawn};local r=prop(pawn,'PlayerReference');if valid(r)then list[2]=r end
 local atk,heavy=false,false
 for _,a in ipairs(list)do local c=M.classifyMontage(montageName(a));if c=='attack'then atk=true elseif c=='heavy'then atk=true;heavy=true end
  for _,f in ipairs(M.HEAVY_FLAGS)do local v=prop(a,f);local k=fname(a)..f;if v==true and M.att.fl[k]~=true then heavy=true end;M.att.fl[k]=v end end
 if atk then M.att.at=now;pcall(function()local q=pawn:K2_GetActorLocation();M.att.pos={X=q.X,Y=q.Y,Z=q.Z}end)end
 if heavy then M.att.heavyAt=now end
end
-- job 1489: bridge files written by GokuKameMenu goku_cs_punch (os.clock is the same process clock in every Lua state):
--  sfx_player_att.txt '<t> <heavy 0|1> x y z' (the player attacking, <= 10 writes/s), sfx_player_hit.txt '<t> <kind> <victim full name>'
M.BR_ATT='Mods/GokuVisualPreview/sfx_player_att.txt';M.BR_HIT='Mods/GokuVisualPreview/sfx_player_hit.txt';M.HIT_WIN=.3;M.br={at=-10}
local function rl(p)local v;pcall(function()local f=io.open(p,'r');if f then v=f:read('*l');f:close()end end);return v end
function M.parseBridge(att,hit) -- pure
 local B={};local t,h,x,y,z=tostring(att or''):match('^(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)')
 t,x,y,z=tonumber(t),tonumber(x),tonumber(y),tonumber(z);if t then B.attT=t;if x and y and z then B.attPos={X=x,Y=y,Z=z}end;if h=='1'then B.heavyT=t end end
 local ht,k,n=tostring(hit or''):match('^(%S+)%s+(%S+)%s+(.+)$');ht=tonumber(ht);if ht then B.hitT=ht;B.hitKind=k;B.hitName=n or''
  if k=='heavy'and(not B.heavyT or ht>B.heavyT)then B.heavyT=ht end end
 return B end
function M.bridge(now)if now-M.br.at<.05 and now>=M.br.at then return M.br.B end;M.br.at=now;M.br.B=M.parseBridge(rl(M.BR_ATT),rl(M.BR_HIT));return M.br.B end
-- pure-ish: is this game hit sound the player's hit? (the player attacked a moment ago and the struck one is near)
function M.playerHit(isP,who,loc,path,now)
 now=now or os.clock();local p=tostring(path or''):lower()
 if p:find('player_hit',1,true)or p:find('hurt',1,true)then return false end -- an NPC hitting the player
 local B=M.bridge(now) -- job 1489: GokuKameMenu goku_cs_punch's view (its player attack + the player hits it detected)
 if B.hitT and now-B.hitT<=M.HIT_WIN and now>=B.hitT-.05 and B.hitName~=''and B.hitName==fname(who)then return true end
 local t,P=M.att.at,M.att.pos;if B.attT and B.attT<=now+.05 and(not t or B.attT>t)then t=B.attT;P=B.attPos or P end -- a stale file of an earlier session (larger clock) is ignored
 if not(t and now-t<=M.ATT_WIN and now>=t-.05)then return false end
 if isP then return true end
 if not P then return false end
 local q=loc;if not(type(q)=='table'and tonumber(q.X))then pcall(function()local v=who:K2_GetActorLocation();q={X=v.X,Y=v.Y,Z=v.Z}end)end
 if not(type(q)=='table'and tonumber(q.X))then return false end
 local dx,dy,dz=q.X-P.X,q.Y-P.Y,q.Z-P.Z;return dx*dx+dy*dy+dz*dz<=M.ATT_RANGE*M.ATT_RANGE end
-- weight of the player's hit: heavy montage / flag (0.8 s) -> heavy, a combo follow-up (< 0.6 s after the last one) -> light, else medium
function M.hitWeight(cat,now)now=now or os.clock()
 local B=M.bridge(now);if B.heavyT and now-B.heavyT<=.8 and now>=B.heavyT-.05 then return'hitH'end -- job 1489: goku_cs_punch heavy
 if cat=='hitH'or(M.att.heavyAt and now-M.att.heavyAt<=.8 and now>=M.att.heavyAt-.05)then return'hitH'end
 if M.lastMine and now-M.lastMine<.6 and now>=M.lastMine then return'hitL'end
 return'hitM'end
local mineN=0
local function noteHit(who,isP,mine,cat,path)local now=os.clock();if mine then M.lastMine=now end
 if mineN<12 then mineN=mineN+1;log('SFX hit '..cat..(mine and' (player)'or'')..' on '..((fname(who):match('^(%S+)'))or'?')..' via '..(tostring(path):match('([^/%.]+)$')or'?'))end
 if not isP and valid(who)then pcall(M.trackLand,who,mine and'hit by the player'or'hit')end end
-- one observed game sound call
function M.observe(snd,caller,loc,twoD,world)
 local s=unwrap(snd);if not valid(s)then return end
 local path=fname(s):match('^%S+%s+(.+)$')or fname(s)
 if path:find('/Game/GokuSfx/',1,true)then return end
 if M.impacts[path]then return end -- job 1483: an NPC impact sound of a hit the hit hook already replaced
 local cat=M.classify(path)
 if not cat then -- job 1479: names the player's sounds use, to extend the rules (guard / dash / landing)
  if(M.otherN or 0)<40 and not M.other[path]then local w=unwrap(caller);if isPlayerActor(w)then M.other[path]=true;M.otherN=(M.otherN or 0)+1;log('SFX other '..path..' by '..((fname(w):match('^(%S+)'))or'?'))end end
  return end
 local a=assets[path];if not a then a={obj=s,cat=cat,me=0,npc=0};assets[path]=a end
 local who=unwrap(caller);local isP=isPlayerActor(who)
 if isP then a.me=a.me+1 else a.npc=a.npc+1 end
 if seenN<M.SEEN_LOG and not a.logged then a.logged=true;seenN=seenN+1;log('SFX seen '..path..' by '..((fname(who):match('^(%S+)'))or'?')..(isP and' (player)'or'')..' -> '..cat)end
 local mode=M.mode()
 local mine=M.playerHit(isP,who,loc,path) -- job 1489
 if mode=='me'and mine then -- job 1489 SADECE BEN: the player's hit -> this vanilla sound muted for 0.8 s, DBSZ Type B instead
  mute(a,true);M.hold[path]=os.clock()+M.HOLD;local c2=M.hitWeight(cat);noteHit(who,isP,true,c2,path)
  if lib()then local w=world or who;later(function()playAt(w,c2,loc,s,twoD)end)end
 elseif M.wants(mode,a,isP)then
  mute(a,true)
  local c2=mine and M.hitWeight(cat)or cat;noteHit(who,isP,mine,c2,path) -- job 1489
  if lib()then local w=world or who;later(function()playAt(w,c2,loc,s,twoD)end)end
 elseif a.muted then
  M.hold[path]=nil -- job 1489: a hit that is not the player's keeps its vanilla sound
  -- SADECE BEN and an NPC uses this sound too: back to vanilla for everyone
  if mode~='all'then mute(a,false)end
 end
end
function M.tick()
 local mode=M.mode()
 if mode~=lastMode then
  if lastMode~=nil then log('SFX mode '..tostring(lastMode)..' -> '..mode)end
  if mode=='vanilla'then M.restoreAll()
  elseif mode=='me'then for _,a in pairs(assets)do if not M.wants('me',a,true)then mute(a,false)end end end
  if mode~='vanilla'then lib()end
  lastMode=mode
 end
 unmuteTick();do local ok,e=pcall(M.landTick);if not ok and errs<5 then errs=errs+1;log('SFX land '..tostring(e))end end;M.flush() -- job 1488
 do local now=os.clock() -- job 1489: the player's attack + the 0.8 s mutes of the player's hits
  if mode~='vanilla'then local ok,e=pcall(M.attTick,now);if not ok and errs<5 then errs=errs+1;log('SFX att '..tostring(e))end end
  for p,t in pairs(M.hold)do if now>=t or now<t-5 then M.hold[p]=nil;local a=assets[p];if a and mode~='all'then mute(a,false)end end end
 end
 local now=os.clock();if now>=(M.slowAt or 0)or now<(M.slowAt or 0)-5 then M.slowAt=now+.5;refreshPlayers();if mode~='vanilla'and not hitHooked and(M.hookTries or 0)<M.HOOK_TRIES and now>=(M.hookAt or 0)then M.hookAt=now+5;M.hookTries=(M.hookTries or 0)+1;hookHits() -- job 1489: 3 tries
  if not hitHooked and M.hookTries>=M.HOOK_TRIES and M.HOOK_TRIES>1 then log('SFX hit hook given up after '..M.HOOK_TRIES..' tries (this UE4SS cannot hook the Blueprint HealthDecrease) - hits come from the game sound calls + the player attack montage')end end end
end
-- Claude 2026-11-19 job 1576 SFX_TRAVEL (scan 19.11f): goku_sfx had no map-change listener. The cached player pawn (M.att.pawn, attTick)
--  and the knocked-down characters waiting for their landing sound (M.lands, landTick) belonged to the old world; the first tick after
--  the map change called valid() on them (stale-handle crash pattern). They, the player names and the deferred plays are dropped now.
--  Sound assets (assets / impacts / clips) are kept (packages, not world objects). No feature change.
do local okT,T=pcall(require,'goku_travel_guard');if okT and type(T)=='table'and T.listen then T.listen(function()
 M.lands={};M.att.pawn=nil;M.att.pawnAt=0;M.att.pos=nil;M.att.fl={};M.playerNames={};queue={}
end)end end
function M.start(logger)
 if started then return end;started=true;log=logger or log
 local hooks=0
 if type(RegisterHook)=='function'then
  local G='/Script/Engine.GameplayStatics:'
  if pcall(RegisterHook,G..'PlaySoundAtLocation',function(_,ctx,snd,loc)if M.mode()~='vanilla'then pcall(M.observe,snd,ctx,vec(loc),false,unwrap(ctx))end end)then hooks=hooks+1 end
  if pcall(RegisterHook,G..'SpawnSoundAtLocation',function(_,ctx,snd,loc)if M.mode()~='vanilla'then pcall(M.observe,snd,ctx,vec(loc),false,unwrap(ctx))end end)then hooks=hooks+1 end
  if pcall(RegisterHook,G..'PlaySound2D',function(_,ctx,snd)if M.mode()~='vanilla'then pcall(M.observe,snd,ctx,nil,true,unwrap(ctx))end end)then hooks=hooks+1 end
  if pcall(RegisterHook,G..'SpawnSoundAttached',function(_,snd,comp,_pt,loc)if M.mode()~='vanilla'then
   local c=unwrap(comp);local ow;pcall(function()ow=c:GetOwner()end);local L;pcall(function()L=c:K2_GetComponentLocation()end)
   pcall(M.observe,snd,ow or c,L and{X=L.X,Y=L.Y,Z=L.Z}or vec(loc),false,ow or c)end end)then hooks=hooks+1 end
 end
 local Travel=require('goku_travel_guard')
 Travel.loop(100,function()local ok,e=pcall(M.tick);if not ok and errs<5 then errs=errs+1;log('SFX tick '..tostring(e))end;return false end,'goku_sfx')
 log('SFX ready (mode '..M.mode()..', '..hooks..'/4 sound hooks)')
end
return M
