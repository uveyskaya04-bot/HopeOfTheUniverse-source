-- Claude 2026-11-04 job 655 (user 00:07 'skillere ozel ses paketleri ... skillerden cikan efektler-sfx'): Sparking ZERO battle SE for the
-- SZ moves (heavy smash, vanish, throw, perception, rush attack). Owned SoundWaves /Game/GokuSZSFX/SE/SZ_<cue> (ZZ_GokuSZSFX_P), kept
-- alive by their ObjectLibrary; played attached to the player's mesh. Missing pack = silent (no errors).
local M={volume=1.0}
local function valid(o)return o~=nil and(type(o)=='userdata'or type(o)=='table')and(function()local ok,r=pcall(function()return o:IsValid()end);return ok and r==true end)()end
local retained,cache,gs=nil,{},nil
local LIB='/Game/GokuSZSFX/Runtime/GokuSZSFXLibrary'
local function ready()
 if valid(retained)then return true end
 local n='GokuSZSFXLibrary';local src=StaticFindObject(LIB..'.'..n)
 if not valid(src)then
  local reg=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
  if valid(reg)then pcall(function()src=reg:GetAsset({ObjectPath=FName(LIB..'.'..n),PackageName=FName(LIB),PackagePath=FName('/Game/GokuSZSFX/Runtime'),AssetName=FName(n),AssetClass=FName('ObjectLibrary')})end)end
 end
 if not valid(src)then return false end
 retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuSZSFXRetained'),0x80,0,false,false,src)
 return valid(retained)
end
local function sound(id)
 local o=cache[id];if o~=nil then return o or nil end
 if not ready()then return nil end
 o=StaticFindObject('/Game/GokuSZSFX/SE/'..id..'.'..id);cache[id]=valid(o)and o or false;return cache[id]or nil
end
-- Claude 2026-11-14 job 1479 SESLER: while Mods/GokuVisualPreview/sfx_mode.txt is me / all (DRAGON BALL) our punch impact thuds use the
--  DBSZ Type B hits of ZZ_GokuSfx_P (loaded by GokuVisualPreview goku_sfx); not loaded / VANILLA = the SZ sound as before.
M.TYPEB={SZ_HitS='hitL',SZ_Jab='hitL',SZ_HitM='hitM',SZ_HitMB='hitM',SZ_HitL='hitH',SZ_HitLB='hitH',SZ_Smash='hitH',SZ_BlowOff='hitH'};local sfxAt,sfxOn,typeLogs=-10,false,0 -- job 1483: weights (punch tiers / heavy / launch = heavy)
M.VARIANTS={hitL={'DBSZ_HitL','DBSZ_HitL2'},hitM={'DBSZ_HitM','DBSZ_HitM2'},hitH={'DBSZ_HitH','DBSZ_HitH2'}};M.lastClip={} -- job 1483: 2 Type B variants per weight, never twice in a row
function M.pickClip(cat)local ok={};for _,id in ipairs(M.VARIANTS[cat]or{})do local o=StaticFindObject('/Game/GokuSfx/Sfx/'..id..'.'..id);if valid(o)then ok[#ok+1]={id,o}end end
 if #ok>1 then local k={};for _,x in ipairs(ok)do if x[1]~=M.lastClip[cat]then k[#k+1]=x end end;ok=k end;local x=ok[math.random(math.max(1,#ok))];if x then M.lastClip[cat]=x[1];return x[2],x[1]end end
local function dbOn()local now=os.clock();if now-sfxAt<1 and now>=sfxAt then return sfxOn end;sfxAt=now;local v
 pcall(function()local fh=io.open('Mods/GokuVisualPreview/sfx_mode.txt','r');if fh then v=fh:read('*l');fh:close()end end)
 v=tostring(v or''):lower():match('^%s*(%S*)')or'';sfxOn=(v=='me'or v=='all');return sfxOn end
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
  M.dlog(string.format('SFX dist %s vol %s %s%s',d and string.format('%.0fm',d/100)or'?',skip and'skip (past 75 m, not played)'or string.format('%.2f',g),tostring(clip),att or''))end end
M.dlog=function(s)print('[GokuKameMenu] '..s..'\n')end
function M.dbOn()return dbOn()end -- job 1489: SESLER is DRAGON BALL (me / all), for the goku_cs_punch bridge
function M.play(id,actor,vol,pitch)
 if type(id)=='table'then id=id[math.random(#id)]end
 local s
 if M.TYPEB[id]and dbOn()then local o,t=M.pickClip(M.TYPEB[id]) -- job 1483
  if valid(o)then s=o;vol=(vol or 1)*(1+(math.random()*2-1)*.10);pitch=(pitch or 1)*(1+(math.random()*2-1)*.05);if typeLogs<10 then typeLogs=typeLogs+1;print(string.format('[GokuKameMenu] SFX play %s (punch %s, vol %.2f, pitch %.2f)\n',t,id,vol,pitch))end end end -- job 1479 / 1483
 s=s or sound(id);if not s or not valid(actor)then return end
 if dbOn()then local g,dm=M.distGain(nil,actor);local att=M.attOf(id,s);if g<=0 then M.distLog(dm,0,id,true,att);return end;vol=(vol or 1)*g;M.distLog(dm,g,id,false,att)end -- Claude 2026-11-21 job 2135 SFX_DISTANCE (SESLER DRAGON BALL only)
 gs=valid(gs)and gs or StaticFindObject('/Script/Engine.Default__GameplayStatics');if not valid(gs)then return end
 local comp=actor;pcall(function()local m=actor:GetPropertyValue('Mesh');if valid(m)then comp=m end end)
 pcall(function()gs:SpawnSoundAttached(s,comp,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,(vol or 1)*M.volume,pitch or 1,0,nil,nil,true)end)
end
-- Claude 2026-11-14 job 1488 LAND_SFX (user: 'yere carpma / cakilma DB sesleri kalsin'): while SESLER is DRAGON BALL (me / all) a ground
--  impact of our Lua (punch flight landing, NPC_PUNCH player landing, RIVAL_SLAM) plays DBSZ Landing_S (DBSZ_Land) or, big,
--  JMP_BIG_LANDING (DBSZ_LandBig) of ZZ_GokuSfx_P: PlaySoundAtLocation with the player's pawn as world context (the path that works in
--  1483; fallbacks SpawnSoundAtLocation, SpawnSoundAttached), volume +-10 %, pitch +-5 %. The same crash is never played twice: the
--  last landing (os.clock, x y z) is shared with GokuVisualPreview goku_sfx through Mods/GokuVisualPreview/sfx_land_last.txt.
--  Returns true when it played (the caller then skips the SZ thud). Log: SFX play DBSZ_Land / DBSZ_LandBig (... ground impact ...).
M.LAND={small='DBSZ_Land',big='DBSZ_LandBig'};M.LAND_NAME={DBSZ_Land='Landing_S',DBSZ_LandBig='JMP_BIG_LANDING'}
M.LAND_FILE='Mods/GokuVisualPreview/sfx_land_last.txt';M.LAND_GAP=.8;M.LAND_DIST=2000;M.rnd=math.random
local landLogs,landErrs=0,0
local function plog(s)print('[GokuKameMenu] '..s..'\n')end
-- pure: was a landing played at (about) this place a moment ago? txt = '<os.clock> x y z'
function M.landRecent(at,now,txt)
 local t,x,y,z=tostring(txt or''):match('^(%S+)%s+(%S+)%s+(%S+)%s+(%S+)');t,x,y,z=tonumber(t),tonumber(x),tonumber(y),tonumber(z)
 if not(t and x and y and z and type(at)=='table'and tonumber(at.X))then return false end
 if now-t>M.LAND_GAP or now<t-.05 then return false end
 local dx,dy,dz=at.X-x,at.Y-y,at.Z-z;return dx*dx+dy*dy+dz*dz<M.LAND_DIST*M.LAND_DIST end
local function landRead()local v;pcall(function()local f=io.open(M.LAND_FILE,'r');if f then v=f:read('*l');f:close()end end);return v end
local function landMark(at,now)pcall(function()local f=io.open(M.LAND_FILE,'w');if f then f:write(string.format('%.3f %.1f %.1f %.1f',now,at.X,at.Y,at.Z));f:close()end end)end
function M.landVary()local r=M.rnd;return 1+(r()*2-1)*.10,1+(r()*2-1)*.05 end
function M.playLand(big,at,actor,why)
 if not dbOn()then return false end
 local id=big and M.LAND.big or M.LAND.small
 local s=StaticFindObject('/Game/GokuSfx/Sfx/'..id..'.'..id)
 if not valid(s)then if landErrs<5 then landErrs=landErrs+1;plog('SFX land clip missing '..id..' (ZZ_GokuSfx_P not loaded?) -> SZ thud')end;return false end
 local ctx;pcall(function()local pc=FindFirstOf('PlayerController');if valid(pc)then local p=pc.Pawn;if valid(p)then ctx=p end end end)
 if not valid(ctx)then ctx=actor end;if not valid(ctx)then return false end
 if type(at)~='table'or not tonumber(at.X)then pcall(function()local q=ctx:K2_GetActorLocation();at={X=q.X,Y=q.Y,Z=q.Z}end)end
 if type(at)~='table'or not tonumber(at.X)then return false end
 local now=os.clock();if M.landRecent(at,now,landRead())then return true end -- the same crash was already played (other Lua state)
 local vol,pitch=M.landVary()
 do local g,dm=M.distGain(at);local att=M.attOf(id,s);if g<=0 then M.distLog(dm,0,id,true,att);return true end;vol=vol*g;M.distLog(dm,g,id,false,att)end -- Claude 2026-11-21 job 2135 SFX_DISTANCE: past 75 m silent (true = the SZ thud is skipped too)
 gs=valid(gs)and gs or StaticFindObject('/Script/Engine.Default__GameplayStatics');if not valid(gs)then return false end
 local L={X=at.X,Y=at.Y,Z=at.Z};local R={Pitch=0,Yaw=0,Roll=0};local how
 local tries={
  -- job 1489: SpawnSoundAtLocation first (works); PlaySoundAtLocation has 11 parameters in UE5.0 (+ OwningActor, InitialParams)
  {'SpawnSoundAtLocation',function()gs:SpawnSoundAtLocation(ctx,s,L,R,vol,pitch,0,nil,nil,true)end},
  {'PlaySoundAtLocation',function()gs:PlaySoundAtLocation(ctx,s,L,R,vol,pitch,0,nil,nil,nil,nil)end},
  {'SpawnSoundAttached',function()local comp=ctx;pcall(function()local m=ctx:GetPropertyValue('Mesh');if valid(m)then comp=m end end)
    gs:SpawnSoundAttached(s,comp,FName('None'),{X=0,Y=0,Z=0},R,0,true,vol*M.volume,pitch,0,nil,nil,true)end}}
 for _,tr in ipairs(tries)do local ok,e=pcall(tr[2]);if ok then how=tr[1];break end
  if landErrs<8 then landErrs=landErrs+1;plog('SFX land play error '..tr[1]..' '..id..': '..tostring(e))end end
 if not how then return false end
 landMark(at,now)
 if landLogs<20 then landLogs=landLogs+1;plog(string.format('SFX play %s (%s, ground impact: %s, %s, vol %.2f, pitch %.2f)',id,M.LAND_NAME[id],tostring(why or'?'),how,vol,pitch))end
 return true
end
return M
