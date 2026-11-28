-- Poll the native recharge state; no new input binding, native hook or stat write.
local M={}
M.muted=false -- Claude 2026-10-18: set by the F10 aura toggle (main.lua); no charge aura sound while muted
M.families={SSJ='SSJ',SSJ2='SSJ2',SSJ3='SSJ3',SSJ4='SSJ3',SSJ5='SSJ3',SSJ6='SSJ3',SSJ6Primal='SSJ3',SSJ7Hell='SSJ3',GokuAFSSJ8='SSJ3',GokuAFSSJ9='SSJ3',GokuAFSSJ12='SSJ3',GokuTBSSJ4='SSJ3',GokuAFSSJ10='SSJ3',SSG='SSG',SSB='SSB',SSB2='SSB',SSB3='SSB',SSB4='SSB',UltraDivine='SSB',CCGoku='SSB'}
for name,donor in pairs(require('goku_black_assets').donors) do M.families[name]=M.families[donor] end
local shared=require('goku_shared_aura')
for name in pairs(shared.donors)do M.families[name]=shared.charge(name)end
M.families.BrolyFullPowerSSJ=shared.charge('BrolyFullPowerSSJ');M.families.BrolyFullPowerSSJ3=shared.charge('BrolyFullPowerSSJ3')
local durations={SSJ=2,SSJ2=2.5,SSJ3=2.7,SSG=2.95,SSB=2.7}
local function valid(o)return o and o:IsValid()end
-- Claude 2026-11-19 job 1588 AURA_VOLUME: AYARLAR > AURA SESI (x0 - x10, goku_aura_volume) multiplies the charge aura sound (.7), live.
local function auraVol(base)local ok,v=pcall(function()return require('goku_aura_volume').vol(base)end);if ok and type(v)=='number'then return v end;return base end
local function read(o,key)local ok,value=pcall(function()return o:GetPropertyValue(key)end);if ok then return value end end
function M.new(asset,log)
 local source=asset('/Game/GokuKiAudio/Runtime/GokuKiAudioLibrary.GokuKiAudioLibrary')
 local library=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuKiAudioRetained'),0x80,0,false,false,source)
 assert(valid(library),'Ki audio retention failed')
 local helper=StaticFindObject('/Script/Engine.Default__GameplayStatics');assert(valid(helper),'Ki audio gameplay helper unavailable')
 local state,retryAt,lastError;local sounds={}
 local function stop()
  local old=state;state=nil;if not old then return end
  for _,key in ipairs({'intro','loop'}) do local c=old[key];if valid(c) then pcall(function()c:Stop()end) end end
 end
 local function play(family,kind,parent)
  local name=family..'_'..kind;local sound=sounds[name]
  if not valid(sound) then sound=StaticFindObject('/Game/GokuKiAudio/Sounds/'..name..'.'..name);assert(valid(sound),'Ki sound missing: '..name);sounds[name]=sound end
  local component=helper:SpawnSoundAttached(sound,parent,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,auraVol(.7),1,0,nil,nil,true) -- job 1588 AURA SESI
  assert(valid(component),'Ki audio spawn failed: '..name);return component
 end
 local function update(active)
  if not active or not valid(active.actor) or active.actor:IsActorBeingDestroyed() or not valid(active.component) then stop();return false end
  local owner=read(active.actor,'PlayerReference');if not valid(owner) then owner=active.actor end
  if M.muted then stop();return false end
  local family=M.families[active.form]
  -- Claude 2026-11-20 job 1750 CHARGE_SIGNAL: flight pawn = its own PowerUp? AND the PlayerReference's (the walking character's flag alone stays
  --  true after a charge in flight: the sound ran for minutes); walking = the character's own flag. Same rule as goku_dbsz_aura chargeSignal.
  -- 1750 old | if not family or read(owner,'PowerUp?')~=true or ...
  local hasRef=owner~=active.actor;local on=read(active.actor,'PowerUp?')==true;if hasRef then on=on and read(owner,'PowerUp?')==true end
  if not family or not on or read(owner,'IsDead')==true or helper:IsGamePaused(active.actor) then stop();return false end
  local now=active.actor:GetGameTimeSinceCreation();local parentName=active.component:GetFullName();local actorName=active.actor:GetFullName()
  if state and (state.family~=family or state.parent~=parentName or state.actor~=actorName) then stop() end
  if not state then
   if retryAt and now<retryAt then return false end
   state={family=family,parent=parentName,actor=actorName,loopAt=now+durations[family]-.2}
   state.intro=play(family,'Start',active.component);log('KI_CHARGE_AUDIO start '..family)
  elseif not valid(state.loop) and now>=state.loopAt then
   state.loop=play(family,'Loop',active.component)
  end
  do local m=auraVol(.7);if state.vol~=m then local first=state.vol==nil;state.vol=m -- job 1588: AURA SESI changed -> live
   if not first then for _,k in ipairs({'intro','loop'})do local c=state[k];if valid(c)then pcall(function()c:SetVolumeMultiplier(m)end)end end end end end
  return true
 end
 return {library=library,stop=stop,isPlaying=function()return state~=nil end,update=function(active)
  local ok,value=pcall(update,active)
  if not ok then
   stop();retryAt=valid(active and active.actor) and active.actor:GetGameTimeSinceCreation()+3 or nil
   if lastError~=tostring(value) then lastError=tostring(value);log('Ki charge audio: '..lastError) end
   return false
  end
  return value
 end}
end
return M
-- Claude 2026-11-11 job 1413b GOKU_AF_REAL: GokuAFSSJ9 added like GokuAFSSJ8 (comment after the final statement)
-- Claude 2026-11-11 job 1413c GOKU_SSJ12: GokuAFSSJ12 added like GokuAFSSJ9 (comment after the final statement)
-- Claude 2026-11-12 job 1429b GOKU_TB_SSJ4: GokuTBSSJ4 / TB staff added (comment after the final statement)
