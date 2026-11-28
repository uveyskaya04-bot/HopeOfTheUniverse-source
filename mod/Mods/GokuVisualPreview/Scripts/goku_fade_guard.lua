-- Claude 2026-11-15 job 1505 FADE_GUARD (user: new game, slot 5, flew to space -> everything dark). UE4SS.log 10:57:16: the game played its
--  own /Game/DeathBluePrint/LongFadeOut (the death / out-of-bounds fade: screen to black, then normally a respawn load a few seconds later)
--  while the player was alive (health 91/91 at 10:58:41) after a FAST FLIGHT x4 climb; the reload only came at 10:59:43, so the screen stayed
--  black for 2.5 minutes. Our day/night code (goku_power_extras DAY_NIGHT) only READS the sky's time of day, it changes no light.
-- Safety net: every 0.5 s the PlayerCameraManager fade is checked. A fade >= 90 % that lasts > M.HOLD s while the player is ALIVE, outside a
--  real cutscene (a playing LevelSequence that is not a fade sequence), outside travel / our own cameras, is cleared: the fade sequences
--  (DeathBluePrint / *Fade*) are stopped, StopCameraFade + SetManualCameraFade(0). A real death (health 0) is never touched. Log: FADE_GUARD.
local M={HOLD=8,STEP=.5,MAX=.9}
local log=function()end;local helpers
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function fname(o)local ok,v=pcall(function()return o:GetFullName()end);if ok then return v end end
-- pure: is this LevelSequence a plain screen fade (not a cutscene)?
function M.isFadeSeq(name)name=tostring(name or'');return name:find('/DeathBluePrint/',1,true)~=nil or name:find('Fade',1,true)~=nil end
-- pure: clear now? s = {fade, enabled, alive, darkSince, now, cutscene, blocked, camera}
function M.shouldClear(s)
 if s.blocked or s.camera or s.cutscene or not s.alive then return false end
 if not(s.enabled and(tonumber(s.fade)or 0)>=M.MAX)then return false end
 return s.darkSince~=nil and s.now-s.darkSince>=M.HOLD
end
local S={darkSince=nil,clears=0,seqAt=-1e9,seqs={}}
local function sequences(now)
 if now-S.seqAt<2 and now>=S.seqAt then return S.seqs end;S.seqAt=now
 local out={};local ok,list=pcall(FindAllOf,'LevelSequencePlayer')
 for _,p in ipairs(ok and list or{})do if valid(p)then local on=false;pcall(function()on=p:IsPlaying()or p:IsPaused()end)
  if on then local seq;pcall(function()seq=p:GetSequence()end);out[#out+1]={p=p,name=fname(seq)or'?'}end end end
 S.seqs=out;return out
end
function M.tick()
 local now=os.clock()
 local pc=helpers and helpers.GetPlayerController and helpers.GetPlayerController();if not valid(pc)then S.darkSince=nil;return end
 local pcm=prop(pc,'PlayerCameraManager');if not valid(pcm)then S.darkSince=nil;return end
 local fade=tonumber(prop(pcm,'FadeAmount'))or 0;local enabled=prop(pcm,'bEnableFading')==true
 if not(enabled and fade>=M.MAX)then S.darkSince=nil;return end
 S.darkSince=S.darkSince or now
 if now-S.darkSince<M.HOLD then return end
 local Travel=require('goku_travel_guard')
 local pawn;pcall(function()pawn=pc:K2_GetPawn()end);local owner=valid(pawn)and prop(pawn,'PlayerReference');if not valid(owner)then owner=pawn end
 local hp=tonumber(prop(owner,'HealthPlayer'))
 local cut,fades=false,{}
 for _,r in ipairs(sequences(now))do if M.isFadeSeq(r.name)then fades[#fades+1]=r else cut=true end end
 local s={fade=fade,enabled=enabled,alive=valid(owner)and(hp==nil or hp>0),darkSince=S.darkSince,now=now,cutscene=cut,blocked=Travel.blocked(),camera=Travel.cameraActive()}
 if not M.shouldClear(s)then return end
 local names={}
 for _,r in ipairs(fades)do pcall(function()r.p:Stop()end);names[#names+1]=tostring(r.name):match('([^/.]+)$')or r.name end
 pcall(function()pcm:StopCameraFade()end);pcall(function()pcm:SetManualCameraFade(0,{R=0,G=0,B=0,A=1},false)end)
 S.clears=S.clears+1;S.seqAt=-1e9
 if S.clears<=20 then log(string.format('FADE_GUARD cleared a black screen held %.0f s with the player alive (health %s, fade sequences stopped: %s)',now-S.darkSince,tostring(hp),#names>0 and table.concat(names,', ')or'none'))end
 S.darkSince=nil
end
function M.start(h,logger)
 if M.started then return end;M.started=true;helpers=h;log=logger or log
 local Travel=require('goku_travel_guard')
 Travel.listen(function()S.darkSince=nil;S.seqAt=-1e9 end)
 Travel.loop(math.floor(M.STEP*1000),function()local ok,e=pcall(M.tick);if not ok and not M.err then M.err=true;log('FADE_GUARD '..tostring(e))end end,'goku_fade_guard')
 log('FADE_GUARD on (a black screen held '..M.HOLD..' s with the player alive, outside cutscenes, is cleared)')
end
return M
