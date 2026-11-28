-- Claude 2026-10-29 (user 05:37/05:46): user music on top of 9 Days' own music system.
--  * Native MusicActor_C battle cue (CurrentAudio==BattleMusic) is muted and replaced by a user battle theme;
--    when the native battle music ends/fades the replacement fades out over 5 s (never cut; job 756).
--  * SSJ2 forms use the "ssj2 theme" files as battle music; "A Secret Plan..." only for the Vegeta family.
--  * Superman costumes: one Superman theme plays once to its end on equip (no auto-advance).
--  * Form tracks (non-base): first opening only / every opening / off (form_music.txt, Ki menu toggle).
-- Claude 2026-11-03 (user 17:50): FUSION_PLAYLIST - Gogeta* / Vegito* forms play their own pool as a playlist (next track when one
--   ends, wraps); every new fusion session starts one track later than the last one (fusion_music_start.txt). Off with form music OFF.
--   MUSIC_MIX (music_mix.txt): mixed = each fight picks the game's battle music or ours (never 3 times the same in a row; a fight
--   without the game's cue uses ours) / db = only ours (old behaviour) / game = only the game's battle music. Form/fusion tracks stay.
--   MUSIC_GAIN (music_gain.txt, 100-1000 %): multiplies every track we added (battle, form, fusion, Superman).
-- Claude 2026-11-04 job 739 (user 21:12): NO_OVERLAP - only one of our tracks is ever audible: starting a track first fades every other
--   one of ours (current or still fading) out in 0.8 s; a track counts as finished only after IsPlaying stayed false for 1 s (a
--   one-frame false used to drop a still-playing track and start a second one on top), and such a component is stopped explicitly.
--   VS_TRACK (combat_track.txt, KameMenu AYARLAR > MUZIK VE SES > VS MUZIGI): one chosen battle theme plays in every fight (any mix
--   mode, any form / fusion), repeated from the top while the fight lasts; empty / 'random' = the old random pick.
-- Lookup-only during play: every clip is retained at startup by preload().
-- Claude 2026-11-07 job 1388 MUSIC_LIST (user: 'sadece liste secenegi ... sarkiyi tekrarla ve devam et ... kisildigi anda vs ye
--  girilirse kaldigi yerden ... kilitli hedeften ciktigimda muzik bitip baskasina gecmesin'):
--  * MUZIK: SADECE LISTE (music_mix.txt 'list'): the game's own music never plays (MusicSoundClass volume 0 - our clips are moved
--    to the engine Master class meanwhile - and every MusicActor_C CurrentAudio at .001, for the whole session, also outside fights
--    and after map travel); fights play only the VS MUZIK LISTESI songs (empty list = random from our battle themes). Leaving the
--    mode gives the game its music back.
--  * SARKI TEKRARI (music_repeat.txt repeat | continue, default continue): TEKRARLA = the first song of a VS plays the whole VS (it
--    starts again when it ends); DEVAM ET = the next song of the list (combat_tracks_mode order / random).
--  * FADE_RESUME: a VS that ends fades its song out over FADE_END s; a new VS inside that fade continues the same song from where
--    it is and fades it back up. Only a fully stopped song lets the next VS pick a new one.
--  * VS_SESSION: a VS is 'the player is fighting' - the game's battle cue, damage taken, damage dealt to any enemy within 25 m,
--    an enemy attacking us, or a living hostile lock target. Starting needs the game's cue (VS MUZIK: OYUN GIBI) or a real fight
--    signal (OYUN + DOVUS); a lock switch / unlock never ends it. It ends BATTLE_GRACE s after the last signal.
--  * SPECIAL_PRECEDENCE: form / fusion / Superman tracks interrupt the VS song: it is faded down and paused (SetPaused; ducked if
--    that is unavailable) and continues from the same spot when the special track ends - the list does not advance on a
--    transformation. The VS list now follows the MUZIK mode (SADECE OYUNUN = the game's music, KARISIK = per fight).
--  * M.vanillaStop (GokuVisualPreview main restore: P / 9 Days character, F2): our music stops; the game's music comes back unless
--    SADECE LISTE is on. Superman SES live change keeps the MUZIK SESI gain.
-- Claude 2026-11-14 job 1487 MUSIC_CONT (user: MUZIK: SUREKLI): music_mix.txt 'cont' = the ticked VS MUZIK LISTESI songs play ALL
--  the time (in and outside fights, SIRAYLA / RASTGELE, SARKI TEKRARI and MUZIK SESI apply), the game's music is muted. Nothing of the
--  VS logic touches it: no session start / end, no lock handling, no 10 s fade, VS MUZIK ignored. Exactly one music component of ours:
--  contStart has a busy lock + 1 s duplicate guard, fades every other one of ours first and sweeps all playing AudioComponents with one
--  of our clips (also orphans of an older Lua state) every 5 s. Songs are persistent 2D sounds kept through the travel reset; a song
--  whose component died early (travel / GC) restarts at its tracked position. Form / fusion / Superman tracks keep their own switches:
--  the song is ducked + paused (SetPaused) meanwhile and continues at the same position. Empty list = DRAGON BALL pool. Log MUSIC_CONT.
-- Claude 2026-11-14 job 1499 MUSIC_SINGLE (user: 'ayni anda neden 2 muzik caldi'; log 20:51-20:52 MUZIK LISTE): one track of ours in
--  EVERY mode. Cause (log 20:51:46 PAWN GECISI): a GC destroyed the AudioComponent of the playing song (X_OrstedVsRudeus, 308 s long,
--  at 256 s); an invalid component counted as 'finished', the next song started, but UE does not stop a non-looping sound whose
--  component is destroyed, so the old song played on with no handle. Now such a LOST track's SoundWave is muted (Volume 0, + the muted
--  game music class in LISTE / DB / SUREKLI) until it would have ended, and it is not started again meanwhile. Plus a registry of
--  every component we create; every 1 s each one that
--  is not the current combat / form / fusion / Superman track (or a fade still within its time) is stopped whatever IsPlaying says;
--  full AudioComponent scan (orphans) before every start and every 3 s; busy lock on start; hard end of the VS fade-out; a dropped
--  fade-out entry is stopped; a VS song that ends inside the grace time waits for a fight signal instead of starting the next one.
-- Claude 2026-11-15 job 1504 MUSIC_HURT_GUARD (user: 'envanterime kristal ekleyince muzik caliyor'): a health drop that comes with a
--  max-health change (crystals / equipment stat refresh, form, transformation) is no 'damage taken' - same rule as goku_npc_power:
--  a max change 1.5 s before or 0.6 s after the drop cancels it (the drop waits 0.6 s as a candidate). 'Damage dealt'
--  ignores an enemy whose own max health changed (NPC rescale). Log MUSIC_HURT (budget 6 lines / 10 min).
local M={volume=.5,formVolume=.55,supermanVolume=.55,FADE_END=5,BATTLE_GRACE=10,FADE_FORM=5,MODE_FILE='Mods/GokuVisualPreview/form_music.txt',SEEN_FILE='Mods/GokuVisualPreview/form_music_seen.txt'}
local D=require('goku_music_data')
local Travel=require('goku_travel_guard')
-- Claude 2026-11-21 job 2148 MUSIC_SWAP_DUP (user: 'son logda neden ayni muzik ayni anda 2 defa caldi'; log 21:18:10-21:18:46): a VS song (M_SecretPlan, 170 s) was
--  started again 30 s in, twice: on each flight <-> ground pawn swap (PAWN GECISI BP_Player -> MannequinCharacter -> BP_Player, Goku re-init)
--  its AudioComponent reported IsPlaying false for > 1 s, the 1 s 'finished' rule (job 739) dropped it and TEKRARLA started a new copy
--  ('previous song ended, repeat'). The old copy kept sounding: Stop() on it did nothing (MUSIC_SINGLE only listed it 3 s later, 'IsPlaying
--  false but still alive') - two / three copies of the same song at once. Now a track that reports stopped while its own clip time
--  (Duration - tracked play position) is not over yet is never 'finished': it stays the current track ('detached',
--  log MUSIC_SINGLE ... kept as playing, not restarted) and ends at its own time; IsPlaying true again clears it. When such a song has to
--  stop / fade (VS end, special track, fade, character restore) its wave is muted until its time is over (job 1499 LOST rule; a start of
--  the same song waits meanwhile). Song choice, SUREKLI mode and everything else unchanged.
M.END_MARGIN=0 -- s before the clip end a quiet track counts as finished (0 = only after its whole time: never on top of itself)
local log=function()end
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function fullName(o)return valid(o)and o:GetFullName()or''end
local retained,helper,musicClass,masterClass;local sounds={};local reported={};local fusionRetained,extraRetained
local classMuted,classOld=false,nil
local function report(key,msg)if not reported[key]then reported[key]=true;log('MUSIC '..msg)end end
function M.preload(logger)
 log=logger or log
 if valid(retained)then return true end
 local p='/Game/GokuMusic/Runtime/GokuMusicLibrary';local n='GokuMusicLibrary';local source=StaticFindObject(p..'.'..n)
 if not valid(source)then
  local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers');assert(valid(registry),'Music registry unavailable')
  source=registry:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName('/Game/GokuMusic/Runtime'),AssetName=FName(n),AssetClass=FName('ObjectLibrary')})
 end
 assert(valid(source),'Music library unavailable')
 retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuMusicRetained'),0x80,0,false,false,source);assert(valid(retained))
 pcall(function()
  local fp='/Game/GokuFusionMusic/Runtime/GokuFusionMusicLibrary';local fn='GokuFusionMusicLibrary';local src=StaticFindObject(fp..'.'..fn)
  if not valid(src)then
   local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
   src=registry:GetAsset({ObjectPath=FName(fp..'.'..fn),PackageName=FName(fp),PackagePath=FName('/Game/GokuFusionMusic/Runtime'),AssetName=FName(fn),AssetClass=FName('ObjectLibrary')})
  end
  if valid(src)then fusionRetained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuFusionMusicRetained'),0x80,0,false,false,src)end
 end)
 pcall(function() -- job 740: EXTRA_MUSIC library (user songs, only as the chosen VS track)
  local fp='/Game/GokuExtraMusic/Runtime/GokuExtraMusicLibrary';local fn='GokuExtraMusicLibrary';local src=StaticFindObject(fp..'.'..fn)
  if not valid(src)then
   local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
   src=registry:GetAsset({ObjectPath=FName(fp..'.'..fn),PackageName=FName(fp),PackagePath=FName('/Game/GokuExtraMusic/Runtime'),AssetName=FName(fn),AssetClass=FName('ObjectLibrary')})
  end
  if valid(src)then extraRetained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuExtraMusicRetained'),0x80,0,false,false,src)end
 end)
 log('MUSIC library retained ('..#D.tracks..' tracks, fusion '..tostring(valid(fusionRetained))..', extra '..tostring(valid(extraRetained))..')');return true
end
local function findMusicClass()
 if musicClass==nil then musicClass=StaticFindObject('/Game/Quest_Game/Classes/MusicSoundClass.MusicSoundClass')or false end
 return musicClass and valid(musicClass)and musicClass or nil
end
-- job 1388: our clips use the game's music class (game music slider), or the engine Master class while SADECE LISTE mutes that class
local function ownClass()
 if classMuted and masterClass and valid(masterClass)then return masterClass end
 return findMusicClass()
end
local function sound(track)
 local id=track.id;local s=sounds[id];if valid(s)then return s end
 s=StaticFindObject((track.dir or'/Game/GokuMusic/Music')..'/'..id..'.'..id)
 if valid(s)then
  local cls=ownClass();if cls then pcall(function()s:SetPropertyValue('SoundClassObject',cls)end)end -- game music volume slider
  sounds[id]=s;return s
 end
end
local byPool={};local byKey={};local byId={}
for _,t in ipairs(D.tracks)do byPool[t.pool]=byPool[t.pool]or{};table.insert(byPool[t.pool],t);if t.key then byKey[t.key]=t end;if not byId[t.id]then byId[t.id]=t end end
-- current playback: {kind='combat'|'superman'|'form'|'fusion', comp, id}; combat entries also carry state play | held | fadeout
local cur,fading={},{}
local fadeDue,ours,keepCompName,singleGuard,startBusy,graceWaitLogged,sgLogLater,lostUntil,waveVol={},{},nil,nil,false,false,nil,{},{} -- job 1499 MUSIC_SINGLE
local lastCombatId,supermanIndex=nil,0
local function stopNow(c)if valid(c)then pcall(function()c:Stop()end)end end
local function fade(entry,seconds)
 if not entry or not valid(entry.comp)then return end
 if entry.detached and M._lost then M._lost(entry,'faded while detached')end -- Claude 2026-11-21 job 2148 MUSIC_SWAP_DUP
 local c=entry.comp;pcall(function()c:FadeOut(seconds,0,0)end);fading[#fading+1]=c;fadeDue[fullName(c)]=os.clock()+seconds+1.5 -- job 1499: hard end of the fade
end
local function playing(entry)
 if not entry or not valid(entry.comp)then return false end
 local ok,v=pcall(function()return entry.comp:IsPlaying()end);return ok and v==true
end
M.MIX_FILE='Mods/GokuVisualPreview/music_mix.txt';M.GAIN_FILE='Mods/GokuVisualPreview/music_gain.txt'
local mix,mixAt,gainV,gainAt='mixed',0,1,0
function M.mixMode()
 if os.clock()<mixAt then return mix end;mixAt=os.clock()+2
 local ok,f=pcall(io.open,M.MIX_FILE,'r');if ok and f then local v=(f:read('*l')or''):match('%a+');f:close();if v=='game'then v='vanilla'end -- job 1470: old SADECE OYUNUN = VANILLA
  if v=='mixed'or v=='db'or v=='vanilla'or v=='list'or v=='cont'then mix=v end else mix='mixed'end -- job 1487: + cont (SUREKLI)
 return mix
end
function M.gain()
 if os.clock()<gainAt then return gainV end;gainAt=os.clock()+1
 local ok,f=pcall(io.open,M.GAIN_FILE,'r');if ok and f then local v=tonumber((f:read('*l')or''):match('%d+'));f:close();gainV=math.max(0,math.min(10,(v or 100)/100))else gainV=1 end -- job 1434b SETTINGS_AUDIT: no file = default (MODU SIFIRLA)
 if gainV<0.002 then gainV=0.002 end -- CLAUDE 2520 MUSIC_GAIN_LOW: x0 - x10 (was x1 - x10); x0 = practically silent but the track keeps playing (a 0 multiplier could let the engine cull the sound and the list would skip on)
 return gainV
end
-- job 1388 SARKI TEKRARI
M.REPEAT_FILE='Mods/GokuVisualPreview/music_repeat.txt'
local repeatV,repeatAt='continue',0
function M.repeatMode()
 if os.clock()<repeatAt then return repeatV end;repeatAt=os.clock()+1
 local ok,f=pcall(io.open,M.REPEAT_FILE,'r');local v
 if ok and f then v=(f:read('*l')or''):match('%a+');f:close()end
 repeatV=v=='repeat'and'repeat'or'continue';return repeatV
end
-- job 1388 SPECIAL_PRECEDENCE: hold (fade down + pause) / continue the VS song
local function hold(e)
 if not e or e.state~='play'then return end
 if e.detached and M._lost then M._lost(e,'held for a special track while detached')end -- Claude 2026-11-21 job 2148 MUSIC_SWAP_DUP
 e.state='held';e.holdAt=os.clock();e.paused=false
 pcall(function()e.comp:AdjustVolume(.8,.01,0)end)
 log('MUSIC VS song held for a form / fusion / Superman track '..tostring(e.id))
end
local function unhold(e)
 if not e or e.state~='held'then return end
 if e.paused then pcall(function()e.comp:SetPaused(false)end)end
 e.paused=false;e.state='play';e.quietSince=nil;e.at=os.clock()
 pcall(function()e.comp:AdjustVolume(1.5,1,0)end)
 log('MUSIC VS song continues after the special track '..tostring(e.id))
end
local function silenceOthers(kind)
 for _,c in ipairs(fading)do if valid(c)then pcall(function()c:FadeOut(.8,0,0)end);local k=fullName(c);local d=os.clock()+1.8;if not fadeDue[k]or fadeDue[k]>d then fadeDue[k]=d end end end -- job 1499
 for k,e in pairs(cur)do
  if k~=kind and e then
   if k=='combat'and kind~='combat'and(e.state=='play'or e.state=='held')then hold(e) -- job 1388: never killed by a special track
   else fade(e,.8);cur[k]=nil end
  end
 end
end
-- Claude 2026-11-04 job 746 (user 21:57 'muzikler tekrar ardi ardina calismaya basladi'): MUSIC_KEEPALIVE - CreateSound2D gives an
-- AudioComponent nobody references; a garbage collection (they run often, e.g. on the flight <-> ground pawn switch) destroyed the
-- playing song, the module saw it as finished and started the next one (log 21:55:32 pawn switch -> 21:55:33 next VS song). Our
-- music components are now kept in a rooted ObjectLibrary while they exist (the last 6).
local keepLib,keepList=nil,{}
function keepAlive(c)
 pcall(function()
  if not valid(keepLib)then local cls=StaticFindObject('/Script/Engine.ObjectLibrary');keepLib=StaticConstructObject(cls,cls:GetOuter(),FName('GokuMusicComponentsRetained'),0x80,0,false,false,nil);keepList={}end
  local live={};for _,x in ipairs(keepList)do if valid(x)then live[#live+1]=x end end
  live[#live+1]=c;while #live>6 do table.remove(live,1)end
  keepList=live;keepLib:SetPropertyValue('Objects',keepList)
  if not M._keepChecked then M._keepChecked=true;local n;pcall(function()local a=keepLib:GetPropertyValue('Objects');n=a and(a.GetArrayNum and a:GetArrayNum()or #a)end);log('MUSIC_SINGLE keepalive check: retained library holds '..tostring(n)..' of '..#keepList..' components'..((n==#keepList)and''or' - NOT HELD: a GC can destroy a playing song (handled as LOST)'))end -- job 1499 diagnosis
 end)
end
local function startInner(kind,track,world,volume,opt) -- job 1487 opt: persist (survives the level transition), from (start position s)
 silenceOthers(kind)
 if singleGuard then singleGuard('before '..kind..' '..track.id,true)end -- job 1499: every other one of ours is stopped before a start
 local base=volume;volume=volume*M.gain()
 local s=sound(track);if not valid(s)then report('missing'..track.id,'missing clip '..track.id);return end
 helper=valid(helper)and helper or StaticFindObject('/Script/Engine.Default__GameplayStatics')
 local c=helper:CreateSound2D(world,s,volume,1,0,nil,(opt and opt.persist)==true,true);if not valid(c)then return end
 keepAlive(c);ours[#ours+1]=c;while #ours>40 do table.remove(ours,1)end -- job 1499 registry
 local from=opt and type(opt.from)=='number'and opt.from>0 and opt.from or 0
 pcall(function()c:FadeIn(kind=='combat'and(from>0 and .8 or 1.5)or .6,1,from,0)end)
 log('MUSIC play '..kind..' '..track.id..(from>0 and string.format(' from %.1f s',from)or''));return{kind=kind,comp=c,id=track.id,key=track.key,base=base,gain=M.gain(),at=os.clock(),state='play'}
end
-- job 1499: busy lock - a start while another start runs is refused (M.startBlocked tells the caller the clip is not bad)
local function start(kind,track,world,volume,opt)
 if startBusy then M.startBlocked=true;sgLogLater=('blocked duplicate start '..kind..' '..tostring(track and track.id));return end
 if track and lostUntil[track.id]and os.clock()<lostUntil[track.id]then M.startBlocked=true;return end -- job 1499: its lost sound still plays (muted)
 M.startBlocked=false;startBusy=true
 local ok,r=pcall(startInner,kind,track,world,volume,opt);startBusy=false
 if not ok then log('MUSIC start error '..tostring(r));return end
 return r
end
local function pick(list,avoid)
 if not list or #list==0 then return end
 if #list==1 then return list[1]end
 for _=1,6 do local t=list[math.random(#list)];if t.id~=avoid then return t end end
 return list[1]
end
-- native music (MusicActor_C): battle cues seen this sync (cues), every CurrentAudio (allAudio); muted = key -> component at .001
local actors,nextScan,muted={},0,{}
local cues,battleKeys,allAudio={},{},{}
local function setMute(audio,on)
 local key=fullName(audio);if key==''then return end
 if(muted[key]~=nil)~=on then
  muted[key]=on and audio or nil;pcall(function()audio:SetVolumeMultiplier(on and .001 or 1)end)
  log('MUSIC native '..(battleKeys[key]and'battle cue 'or'music ')..(on and'muted'or'restored'))
 end
end
-- job 1388: SADECE LISTE also silences the whole game music class (live: the audio device re-reads class properties every update)
local function setClassMute(on)
 local cls=findMusicClass();if not cls then if on then report('noclass','LIST_ONLY MusicSoundClass not found - only the music actors are muted')end;return end
 if on and classMuted then
  pcall(function()local p=cls:GetPropertyValue('Properties');if p.Volume~=0 then p.Volume=0 end end);return
 end
 if on==classMuted then return end
 if on then
  if masterClass==nil then masterClass=StaticFindObject('/Engine/EngineSounds/Master.Master')or false end
  if not(masterClass and valid(masterClass))then report('nomaster','LIST_ONLY engine Master sound class not found - only the music actors are muted');return end
  local ok,why=pcall(function()local p=cls:GetPropertyValue('Properties');classOld=p.Volume;p.Volume=0 end)
  if not ok then report('classfail','LIST_ONLY class volume not writable ('..tostring(why)..') - only the music actors are muted');return end
  classMuted=true
  for _,s in pairs(sounds)do if valid(s)then pcall(function()s:SetPropertyValue('SoundClassObject',masterClass)end)end end
  local now;pcall(function()now=cls:GetPropertyValue('Properties').Volume end)
  log('MUSIC LIST_ONLY game music class muted (was '..tostring(classOld)..', now '..tostring(now)..')')
 else
  pcall(function()local p=cls:GetPropertyValue('Properties');p.Volume=type(classOld)=='number'and classOld or 1 end)
  classMuted=false
  for _,s in pairs(sounds)do if valid(s)then pcall(function()s:SetPropertyValue('SoundClassObject',cls)end)end end
  log('MUSIC game music class restored ('..tostring(classOld)..')')
 end
end
local function restoreNativeAll()
 for _,a in pairs(muted)do if valid(a)then pcall(function()a:SetVolumeMultiplier(1)end)end end
 if next(muted)then log('MUSIC native music restored')end
 muted={};setClassMute(false)
end
-- listOnly: always muted; otherwise the music actors' audio is muted only while one of our tracks plays (old: the battle cue)
local function applyNative(listOnly,wantOurs)
 if not valid(retained)then return end
 setClassMute(listOnly)
 local seen={}
 for _,a in ipairs(allAudio)do
  if valid(a)then local k=fullName(a);seen[k]=true;setMute(a,listOnly or wantOurs)end
 end
 if not listOnly then
  for k,a in pairs(muted)do if not seen[k]then if valid(a)then pcall(function()a:SetVolumeMultiplier(1)end)end;muted[k]=nil end end
 end
end
local function nativeBattle()
 local now=os.clock()
 if now>=nextScan then
  nextScan=now+2;actors={}
  local ok,all=pcall(FindAllOf,'MusicActor_C')
  if ok and all then for _,a in ipairs(all)do if valid(a)and not fullName(a):find('Default__',1,true)then actors[#actors+1]=a end end end
 end
 local active=false;cues={};battleKeys={};allAudio={}
 for _,a in ipairs(actors)do
  if valid(a)then
   local audio=prop(a,'CurrentAudio');local battle=prop(a,'BattleMusic')
   if valid(audio)then allAudio[#allAudio+1]=audio end
   if valid(audio)and valid(battle)and fullName(prop(audio,'Sound'))==fullName(battle)then
    cues[#cues+1]=audio;battleKeys[fullName(audio)]=true
    local st;local ok=pcall(function()st=audio:GetPlayState()end)
    local live;if ok and type(st)=='number'then live=(st==0 or st==3)else local ok2,p=pcall(function()return audio:IsPlaying()end);live=ok2 and p==true end
    if live then active=true end
   end
  end
 end
 return active
end
-- Claude 2026-11-01 (user 13:33 'combat muzikleri devreye girmiyor'): COMBAT_DETECT - the native battle cue only plays where the map has a
-- MusicActor and a native enemy alerted it (not for spawned NPCs, our companions' enemies or the DBSZ stages). Our own fight signal also
-- starts the battle theme.
-- COMBAT_MODE (user 01.11 18:38): KameMenu option VS MUZIK writes Mods/GokuVisualPreview/combat_music.txt
--   native : only the game's own battle cue starts a VS
--   strict : the game's cue, or a real fight - the player loses health, an enemy within 25 m loses health (we hit it), or an enemy
--            within 25 m is after us (SeenActorAI / AttackerReferenceAI = us); lock-on alone never starts it.
-- job 1388 VS_SESSION: once started, any of these signals (or a living hostile lock target) keeps the VS going in both modes.
M.COMBAT_FILE='Mods/GokuVisualPreview/combat_music.txt'
local combatMode,combatModeAt='strict',0
function M.combatMode()
 if os.clock()<combatModeAt then return combatMode end;combatModeAt=os.clock()+2
 local ok,f=pcall(io.open,M.COMBAT_FILE,'r');if ok and f then local v=(f:read('*l')or''):match('%a+');f:close();if v=='native'or v=='strict'or v=='lock'then combatMode=v end else combatMode='strict'end -- job 1434b SETTINGS_AUDIT
 return combatMode
end
-- job 742 VS_LIST (user 21:38): KameMenu tick grid writes combat_tracks.txt (one id per line) + combat_tracks_mode.txt (random|order).
-- Empty list = the old random pick. The job 739 single choice (combat_track.txt) still counts as a one-song list until the grid is used.
-- job 1388: every track id of goku_music_data can be listed (battle, extra, SSJ2, Superman, fusion and form clips).
M.LIST_FILE='Mods/GokuVisualPreview/combat_tracks.txt';M.LIST_MODE_FILE='Mods/GokuVisualPreview/combat_tracks_mode.txt';M.TRACK_FILE='Mods/GokuVisualPreview/combat_track.txt'
local vsList,vsOrder,vsAt,vsIndex,vsLast={},false,0,0,nil
local bad={}
local function lines(path)local ok,f=pcall(io.open,path,'r');if not(ok and f)then return nil end;local t={};for l in f:lines()do local v=l:match('[%w_]+');if v then t[#t+1]=v end end;f:close();return t end
function M.vsList()
 if os.clock()<vsAt then return vsList,vsOrder end;vsAt=os.clock()+1
 local ids=lines(M.LIST_FILE)
 if not ids then local old=lines(M.TRACK_FILE);ids=(old and old[1]and old[1]~='random')and{old[1]}or{} end
 local out={};for _,id in ipairs(ids)do local t=byId[id];if t and not bad[id]then out[#out+1]=t end end
 vsList=out;local mode=lines(M.LIST_MODE_FILE);vsOrder=mode and mode[1]=='order'or false
 return vsList,vsOrder
end
local function nextFromList(list,order)
 if #list==1 then return list[1]end
 if order then vsIndex=vsIndex%#list+1;return list[vsIndex]end
 local t=pick(list,vsLast);return t
end
local lastHp=nil
-- job 1504 MUSIC_HURT_GUARD state: last max health, time of its last change, pending drop (confirmed after 0.6 s)
local HG={mx=nil,maxAt=nil,pend=nil,logs=0,win=-1e9}
local function hgLog(msg)local now=os.clock();if now-HG.win>600 then HG.win=now;HG.logs=0 end;HG.logs=HG.logs+1;if HG.logs<=6 then log('MUSIC_HURT '..msg)end end
local targetMx
local targetKey,targetHp,enemyScanAt,enemyNear,enemyHit,enemyHp=nil,nil,0,false,false,{}
local function same(a,b)return valid(a)and valid(b)and a:GetFullName()==b:GetFullName()end
local function hostile(a)return prop(a,'dead?')~=true and prop(a,'RealmAlly')~=true end
-- returns hurt, hit, enemyNear, lockedHostile, lock key
local function fightSignals(owner,pawn)
 local target=prop(owner,'LockONActor');if not valid(target)then target=prop(pawn,'LockONActor')end
 local hp=prop(owner,'HealthPlayer');local hurt=false -- job 1504 MUSIC_HURT_GUARD
 do
  local now=os.clock();local mx=tonumber(prop(owner,'HealthMaximumPlayer'))
  if type(mx)=='number'and type(HG.mx)=='number'and mx~=HG.mx then HG.maxAt=now
   if HG.pend then hgLog(string.format('health drop %.4g ignored: max health changed right after it (%.4g -> %.4g; crystals / equipment / form)',HG.pend.drop,HG.mx,mx));HG.pend=nil end
  end
  if type(mx)=='number'then HG.mx=mx end
  local drop=(type(hp)=='number'and type(lastHp)=='number')and lastHp-hp or 0
  if drop>0 then
   if HG.maxAt and now-HG.maxAt<1.5 then hgLog(string.format('health drop %.4g ignored: max health changed %.1f s before (crystals / equipment / form)',drop,now-HG.maxAt))
   elseif HG.pend then HG.pend.drop=HG.pend.drop+drop
   else HG.pend={at=now,drop=drop}end
  end
  if HG.pend and now-HG.pend.at>=.6 then hurt=true;HG.pend=nil end
 end
 lastHp=hp
 local hit,locked=false,false
 if valid(target)then
  local key=target:GetFullName();local th=prop(target,'Health')or prop(target,'HealthAI')
  local tmx=tonumber(prop(target,'HealthMax')or prop(target,'HealthMaximumAI')or prop(target,'MaxHealth')) -- job 1504: its own max changed = rescale, no hit
  if key==targetKey and type(th)=='number'and type(targetHp)=='number'and th<targetHp and not(tmx and targetMx and tmx~=targetMx)then hit=true end
  targetMx=tmx
  targetKey=key;targetHp=type(th)=='number'and th or nil
  locked=hostile(target)and(type(th)~='number'or th>0)
 else targetKey=nil;targetHp=nil end
 if os.clock()>=enemyScanAt then
  enemyScanAt=os.clock()+1;enemyNear=false;enemyHit=false;local hpNow={}
  local okP,P=pcall(function()return pawn:K2_GetActorLocation()end)
  if okP and P then
   local ok,all=pcall(FindAllOf,'Dajir_Character_C')
   for _,a in ipairs(ok and all or{})do
    if valid(a)and hostile(a)then
     local okq,q=pcall(function()return a:K2_GetActorLocation()end)
     if okq and q and(q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2<2500*2500 then
      local h=tonumber(prop(a,'Health'));local k=a:GetFullName()
      local hm=tonumber(prop(a,'HealthMax')or prop(a,'HealthMaximumAI'))
      if h then hpNow[k]=h;hpNow[k..'#max']=hm;local old=enemyHp[k];local om=enemyHp[k..'#max'];if old and h<old and not(hm and om and hm~=om)then enemyHit=true end end -- job 1504
      if not enemyNear and(h==nil or h>0)then
       local s1,s2=prop(a,'SeenActorAI'),prop(a,'AttackerReferenceAI')
       if same(s1,pawn)or same(s1,owner)or same(s2,pawn)or same(s2,owner)then enemyNear=true end
      end
     end
    end
   end
  end
  enemyHp=hpNow
 end
 return hurt,hit or enemyHit,enemyNear,locked,targetKey
end
-- form tracks
local mode,modeAt='first',0
local function readMode()
 if os.clock()<modeAt then return mode end
 modeAt=os.clock()+2;local ok,f=pcall(io.open,M.MODE_FILE,'r')
 if ok and f then local v=f:read('*l');f:close();if v=='first'or v=='every'or v=='off'then mode=v end else mode='first'end -- job 1434b SETTINGS_AUDIT
 return mode
end
local seen
local function loadSeen()
 if seen then return seen end
 seen={};local ok,f=pcall(io.open,M.SEEN_FILE,'r');if ok and f then for line in f:lines()do seen[line]=true end;f:close()end
 return seen
end
pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then seen=nil end end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot
local function markSeen(form)
 loadSeen()[form]=true;local ok,f=pcall(io.open,M.SEEN_FILE,'a');if ok and f then f:write(form..'\n');f:close()end
end
function M.formKey(form)
 if type(form)~='string'then return end
 if form:find('Rose',1,true)then return'Rose'end
 local s=form;s=s:gsub('^VegetaMini','');s=s:gsub('^Vegeta','');s=s:gsub('^Broly','');s=s:gsub('^Black','')
 -- Claude 2026-11-02 (user 21:07): MUI2 / MUI3 use the MUI track too (Ultra Divine stays without one)
 return({SSJ='SSJ',SSJ2='SSJ2',SSJ3='SSJ3',God='SSG',SSG='SSG',Blue='SSB',SSB='SSB',UI='UI',MUI='MUI',MUI2='MUI',MUI3='MUI'})[s]
end
local function superman(form,costume)
 local ok,eyes=pcall(require,'goku_superman_eyes');return ok and eyes.allowed(form,costume)==true
end
M.SUPERMAN_FILE='Mods/GokuVisualPreview/superman_music.txt'
local superEnabled,superReadAt=true,0
function M.supermanEnabled()
 if os.clock()>=superReadAt then
  superReadAt=os.clock()+.25;local ok,f=pcall(io.open,M.SUPERMAN_FILE,'r')
  if ok and f then local value=f:read('*l');f:close();superEnabled=value~='off' else superEnabled=true end -- job 1434b SETTINGS_AUDIT
 end
 return superEnabled
end
M.SUPERMAN_VOLUME_FILE='Mods/GokuVisualPreview/superman_volume.txt'
local superGain,superGainAt=1,0
function M.supermanGain()
 if os.clock()>=superGainAt then
  superGainAt=os.clock()+.25;local ok,f=pcall(io.open,M.SUPERMAN_VOLUME_FILE,'r')
  if ok and f then local v=tonumber(f:read('*l'));f:close();superGain=math.max(1,math.min(5,(v or 100)/100))else superGain=1 end -- job 1434b SETTINGS_AUDIT
 end
 return superGain
end
local lastForm,wasSuper=nil,false
local fightChoice,fightAt,choiceRun=nil,0,{}
local fusionKind,fusionIndex=nil,nil
M.FUSION_START_FILE='Mods/GokuVisualPreview/fusion_music_start.txt'
local function fusionOf(form)
 if type(form)~='string'then return end
 if form:find('^Gogeta')then return'gogeta'end
 if form:find('^Vegito')then return'vegito'end
end
local function nextFusionStart(kind,count)
 local last={};local ok,f=pcall(io.open,M.FUSION_START_FILE,'r')
 if ok and f then for line in f:lines()do local k,v=line:match('^(%a+)%s+(%d+)');if k then last[k]=tonumber(v)end end;f:close()end
 local n=((last[kind]or 0)%count)+1;last[kind]=n
 local ok2,w=pcall(io.open,M.FUSION_START_FILE,'w');if ok2 and w then for k,v in pairs(last)do w:write(k..' '..v..'\n')end;w:close()end
 return n
end
local supers={}
local superIdentity
-- job 1499 MUSIC_SINGLE guard (log budget: 20 lines per 10 min)
local SG={logs=0,win=-1e9,told=false,at=0,fullAt=0,seen={},done={},n=0}
local function sgLog(msg)
 local now=os.clock();if now-SG.win>600 then SG.win=now;SG.logs=0;SG.told=false end
 SG.logs=SG.logs+1
 if SG.logs<=20 then log('MUSIC_SINGLE '..msg)elseif not SG.told then SG.told=true;log('MUSIC_SINGLE log budget reached (20 lines / 10 min)')end
end
local SG_DIRS={'/Game/GokuMusic/','/Game/GokuFusionMusic/','/Game/GokuExtraMusic/'}
local function sgOurs(c)local n=fullName(prop(c,'Sound'));for _,d in ipairs(SG_DIRS)do if n:find(d,1,true)then return true end end;return false end
local function sgTrack(c)local n=fullName(prop(c,'Sound'));return n:match('%.([%w_]+)$')or(n~=''and n or'?')end
-- job 1499 LOST track: its component vanished before the clip's end -> the sound may still play without a handle: mute the wave
local function durOf(id)local t=byId[id];local s=t and sound(t);local d;if valid(s)then pcall(function()d=s:GetPropertyValue('Duration')end)end;return type(d)=='number'and d>5 and d<36000 and d or nil end
local function lostTrack(e,why)
 if not e or not e.id or e.state=='fadeout'then return false end -- a fading song fades out on its own (the fader is on the sound)
 local d=durOf(e.id);local pos=e.playT
 if not(d and pos and pos<d-3)then return false end
 local rest=d-pos;local s=sounds[e.id];lostUntil[e.id]=os.clock()+rest+2
 if valid(s)then
  if waveVol[e.id]==nil then local v;pcall(function()v=s:GetPropertyValue('Volume')end);waveVol[e.id]=type(v)=='number'and v or 1 end
  pcall(function()s:SetPropertyValue('Volume',0)end)
  local mc=findMusicClass();if classMuted and mc then pcall(function()s:SetPropertyValue('SoundClassObject',mc)end)end
 end
 sgLog(string.format('stopped extra %s (%s at %.0f / %.0f s: its sound plays on without a component -> muted for the remaining %.0f s, not started again meanwhile)',e.id,why,pos,d,rest))
 return true
end
M._lost=lostTrack -- Claude 2026-11-21 job 2148 MUSIC_SWAP_DUP
function M.timeLeft(e)if not e or not e.id then return 0 end;e.dur2=e.dur2 or durOf(e.id);if not e.dur2 then return 0 end;return e.dur2-(e.playT or 0)end -- Claude 2026-11-21 job 2148 MUSIC_SWAP_DUP (no duration = 0 = the old rule)
local function lostRestore(now)
 for id,u in pairs(lostUntil)do if now>=u then
  local s=sounds[id];if valid(s)then pcall(function()s:SetPropertyValue('Volume',waveVol[id]or 1)end);local cls=ownClass();if cls then pcall(function()s:SetPropertyValue('SoundClassObject',cls)end)end end
  lostUntil[id]=nil;sgLog(id..' unmuted (its lost sound has ended)')
 end end
end
singleGuard=function(why,full)
 local now=os.clock();local allow={}
 lostRestore(now)
 for _,e in pairs(cur)do if e and valid(e.comp)then allow[fullName(e.comp)]=true end end
 for _,c in ipairs(supers)do if valid(c)then allow[fullName(c)]=true end end
 for _,c in ipairs(fading)do if valid(c)then local k=fullName(c);if(fadeDue[k]or 0)>now then allow[k]=true end end end
 if keepCompName then allow[keepCompName]=true end
 local stopped=0
 local function kill(c,src)
  local k=fullName(c);if k==''or allow[k]then return end
  local okp,p=pcall(function()return c:IsPlaying()end);p=okp and p==true
  pcall(function()c:Stop()end)
  if SG.done[k]then return end
  local first=SG.seen[k];if not first then first=now;SG.seen[k]=now end
  if p or now-first>=3 then
   SG.done[k]=true;stopped=stopped+1;SG.n=SG.n+1
   sgLog('stopped extra '..sgTrack(c)..' ('..why..', '..src..(p and', it was playing'or', IsPlaying false but still alive 3 s after leaving the track list')..')')
  end
 end
 local live={}
 for _,c in ipairs(ours)do if valid(c)then live[#live+1]=c;kill(c,'left behind')end end
 ours=live
 if full then
  SG.fullAt=now+3
  local ok,all=pcall(FindAllOf,'AudioComponent')
  if ok and all then for _,a in ipairs(all)do if valid(a)then local k=fullName(a)
   if k~=''and not allow[k]and not k:find('Default__',1,true)and playing({comp=a})and sgOurs(a)then kill(a,'untracked / older Lua state')end end end end
 end
 local cnt=0;for _ in pairs(SG.seen)do cnt=cnt+1 end;if cnt>300 then SG.seen={};SG.done={}end
 return stopped
end
M._single=SG
-- job 1388 VS_SESSION state
local session,lastSigAt,graceLogged,sessTrack,retryAt,lockLogs=false,nil,false,nil,0,0
-- job 1487 MUSIC_CONT state (log budget: 40 lines + 5 blocked-duplicate lines per 10 min)
local C={logs=0,dup=0,win=-1e9,told=false,startAt=-99,busy=false,sweepAt=0,track=nil,ended=nil,emptyLogs=0,resumes={},retryAt=0,prevFading={}}
local function contLog(msg,dup)
 local now=os.clock();if now-C.win>600 then C.win=now;C.logs=0;C.dup=0;C.told=false end
 if dup then C.dup=C.dup+1;if C.dup>5 then return end end
 C.logs=C.logs+1
 if C.logs<=40 then log('MUSIC_CONT '..msg)elseif not C.told then C.told=true;log('MUSIC_CONT log budget reached (40 lines / 10 min) - quiet until the next window')end
end
local function reset(hard,keepMuted)
 if hard then local kr={};for _,c in ipairs(ours)do if valid(c)then if keepCompName and fullName(c)==keepCompName then kr[#kr+1]=c else stopNow(c)end end end;ours=kr end -- job 1499: also every component left behind
 for _,e in pairs(cur)do if hard then if e and e.detached and M._lost then M._lost(e,'stopped while detached')end;stopNow(e and e.comp)end end -- Claude 2026-11-21 job 2148 MUSIC_SWAP_DUP
 if hard then for _,c in ipairs(fading)do stopNow(c)end end
 if hard then for _,c in ipairs(supers)do stopNow(c)end end
 session=false;lastSigAt=nil;graceLogged=false;sessTrack=nil;retryAt=0
 lastHp=nil;HG.mx=nil;HG.maxAt=nil;HG.pend=nil;targetMx=nil;targetKey=nil;targetHp=nil;enemyNear=false;enemyHit=false;enemyHp={};fightChoice=nil;fusionKind=nil;fusionIndex=nil;cues={};battleKeys={};allAudio={}
 cur={};fading={};fadeDue={};actors={};if not keepMuted then muted={}end;nextScan=0;lastForm=nil;wasSuper=false;supers={};superIdentity=nil
 M.fightOn=false
end
Travel.listen(function() -- job 746: never keep a component across a map change; job 1487: except the SUREKLI song (persistent sound)
 local keepE=nil
 if M.mixMode()=='cont'then local e=cur.combat;if e and e.cont then keepE=e;cur.combat=nil end end
 keepCompName=keepE and valid(keepE.comp)and fullName(keepE.comp)or nil;reset(true,keepE~=nil);keepCompName=nil -- job 1499
 -- Claude 2026-11-19 job 1575 MUSIC_TRAVEL (scan 19.11f): with a SUREKLI song kept, reset(true,true) also kept 'muted' = the old world's
 --  native music AudioComponents. In the new world applyNative / restoreNativeAll called valid() on them (stale handle) and a new
 --  component with the same path counted as already muted (the game's music played under ours). The list is always emptied now (the old
 --  components die with their world); the next sync mutes the new world's music again. The class mute (classMuted) is kept as before.
 muted={}
 pcall(function()keepList={};if keepE and valid(keepE.comp)then keepList={keepE.comp}end;if valid(keepLib)then keepLib:SetPropertyValue('Objects',keepList)end end)
 if keepE then
  cur.combat=keepE;keepE.at=os.clock();keepE.quietSince=nil;C.sweepAt=0;C.prevFading={}
  contLog('map change / travel -> song kept '..tostring(keepE.id)..(valid(keepE.comp)and''or' (component gone - it restarts at its position)'))
 end
end)
local function special()return cur.form~=nil or cur.fusion~=nil or cur.superman~=nil end
-- job 1470 FUSION_MUSIC (fusion_music.txt off | on, no file = on): the Gogeta / Vegito playlist has its own switch
M.FUSION_FILE='Mods/GokuVisualPreview/fusion_music.txt'
local fusOn,fusAt=true,0
function M.fusionOn()if os.clock()<fusAt then return fusOn end;fusAt=os.clock()+1;local ok,f=pcall(io.open,M.FUSION_FILE,'r')
 if ok and f then local v=(f:read('*l')or''):lower();f:close();fusOn=not v:find('off',1,true)else fusOn=true end;return fusOn end
local listEmptyLogged=0
local function chooseVs(form,mm)
 local list,order=M.vsList()
 if mm~='list'then list={} -- job 1470: DRAGON BALL / VANILLA + DRAGON BALL = our battle themes (random pools), the list only in LISTE
 elseif #list==0 and listEmptyLogged<5 then listEmptyLogged=listEmptyLogged+1;log('MUSIC LISTE: the VS list is empty -> DRAGON BALL (random battle theme)')end
 if #list>0 then local t=nextFromList(list,order);if t then vsLast=t.id end;return t,'list'end
 local pool=byPool.combat;local vegeta=type(form)=='string'and form:find('^Vegeta')~=nil
 if M.formKey(form)=='SSJ2'and byPool.ssj2 then pool=byPool.ssj2
 elseif vegeta and byPool.vegeta and math.random()<.5 then pool=byPool.vegeta end
 local t=pick(pool,lastCombatId);if t then lastCombatId=t.id end;return t,'random'
end
-- job 1487 MUSIC_CONT --------------------------------------------------------------------------------------------------------------
local OUR_DIRS={'/Game/GokuMusic/','/Game/GokuFusionMusic/','/Game/GokuExtraMusic/'}
local function ourComp(c)local n=fullName(prop(c,'Sound'));for _,d in ipairs(OUR_DIRS)do if n:find(d,1,true)then return true end end;return false end
local function clipDur(t)local s=t and sound(t);local d;if valid(s)then pcall(function()d=s:GetPropertyValue('Duration')end)end;return type(d)=='number'and d>5 and d<36000 and d or nil end
-- every playing AudioComponent with one of our clips that is not a current / fading / Superman track of ours is faded out
local function contSweep(why)
 C.sweepAt=os.clock()+5
 local keep={}
 for _,x in pairs(cur)do if x and valid(x.comp)then keep[fullName(x.comp)]=true end end
 for _,c in ipairs(supers)do if valid(c)then keep[fullName(c)]=true end end
 local nowF,n={},0
 for _,c in ipairs(fading)do if valid(c)then local k=fullName(c)
  if C.prevFading[k]and playing({comp=c})then stopNow(c);n=n+1 else keep[k]=true;nowF[k]=true end end end -- still audible 5 s after its fade: stop
 C.prevFading=nowF
 local ok,all=pcall(FindAllOf,'AudioComponent')
 if ok and all then
  for _,a in ipairs(all)do
   if valid(a)then local k=fullName(a)
    if not keep[k]and not k:find('Default__',1,true)and playing({comp=a})and ourComp(a)then
     pcall(function()a:FadeOut(.5,0,0)end);fading[#fading+1]=a;keep[k]=true;n=n+1
    end
   end
  end
 end
 if n>0 then contLog('blocked-duplicate: '..n..' other music component(s) of ours were still playing -> stopped ('..why..')',true)end
 return n
end
local function contChoose(form)
 local list,order=M.vsList()
 if #list>0 then local t=nextFromList(list,order);if t then vsLast=t.id end;return t,'list'end
 if C.emptyLogs<3 then C.emptyLogs=C.emptyLogs+1;contLog('the VS music list is empty -> DRAGON BALL pool (random battle theme)')end
 local t=chooseVs(form,'db');return t,'DRAGON BALL pool'
end
-- the only place that starts a SUREKLI song
local function contStart(t,world,from,why)
 local now=os.clock();local e=cur.combat
 if C.busy then contLog('blocked-duplicate: a start is already running ('..t.id..')',true);return nil,'busy'end
 if e and valid(e.comp)and playing(e)then contLog('blocked-duplicate: '..tostring(e.id)..' still plays, '..t.id..' not started',true);return nil,'playing'end
 if now-C.startAt<1 then contLog('blocked-duplicate: second start within 1 s ('..t.id..')',true);return nil,'soon'end
 C.busy=true;C.startAt=now
 local ok,ne=pcall(function()
  if e then stopNow(e.comp);cur.combat=nil end
  silenceOthers('combat')
  contSweep('before '..why)
  return start('combat',t,world,M.volume,{persist=true,from=from})
 end)
 C.busy=false
 if not ok then contLog('start error '..tostring(ne));return nil,'error'end
 return ne
end
function M.contTick(now,world,form)
 if session then session=false;lastSigAt=nil;graceLogged=false;sessTrack=nil;fightChoice=nil;contLog('VS session closed - fights do not change the music in SUREKLI')end
 M.fightOn=false
 nativeBattle();applyNative(true,true) -- the game's music stays muted (class + music actors), also outside fights
 local e=cur.combat
 if e and not e.cont then -- switched into SUREKLI: a song of ours that still plays just continues
  if valid(e.comp)and(e.state=='held'or playing(e))then
   e.cont=true;e.playT=math.max(0,now-(e.at or now));e.lastT=now;e.dur=clipDur(e.track);C.track=e.track
   if e.state=='fadeout'then e.state='play';e.quietSince=nil;pcall(function()e.comp:AdjustVolume(1,1,0)end)end
   contLog('mode switched -> the current song continues '..tostring(e.id))
  else stopNow(e.comp);cur.combat=nil;e=nil end
 end
 if e then
  local dt=now-(e.lastT or now);e.lastT=now
  if dt>0 and(e.state=='play'or(e.state=='held'and not e.paused))then e.playT=(e.playT or 0)+dt end
 end
 if now>=C.sweepAt then contSweep('periodic')end
 if special()then -- form / fusion / Superman track: the list song waits (paused at its position)
  if e and e.state=='play'then hold(e)end
  if e and e.state=='held'and not e.paused and valid(e.comp)and now-(e.holdAt or now)>=.9 then
   local ok=pcall(function()e.comp:SetPaused(true)end);e.paused=ok
   contLog(string.format('%s paused at %.1f s for a form / fusion / Superman track%s',tostring(e.id),e.playT or 0,ok and''or' (SetPaused unavailable - ducked)'))
  end
  return
 end
 if e and e.state=='held'then
  for _,c in ipairs(fading)do if valid(c)then pcall(function()c:FadeOut(.8,0,0)end)end end -- NO_OVERLAP: a special track still fading (5 s) is cut to 0.8 s
  if valid(e.comp)then unhold(e);contLog(string.format('special track over -> %s continues at %.1f s',tostring(e.id),e.playT or 0))
  else e.state='play';e.comp=nil end
 end
 local resume
 if e then
  if valid(e.comp)and playing(e)then e.quietSince=nil
  elseif valid(e.comp)and now-(e.at or 0)<1.5 then -- just started
  else
   e.quietSince=e.quietSince or now
   if not valid(e.comp)or now-e.quietSince>=1 then -- NO_OVERLAP: 1 s of silence before it counts as finished
    stopNow(e.comp);cur.combat=nil
    local pos=e.playT or 0
    if not valid(e.comp)and lostTrack(e,'component destroyed (GC)')then -- job 1499: a vanished component is never restarted (its sound may still play)
    elseif e.dur and pos<e.dur-3 then
     local r=C.resumes;for i=#r,1,-1 do if now-r[i]>30 then table.remove(r,i)end end
     if #r<3 then r[#r+1]=now;resume={track=e.track,from=pos}
      contLog(string.format('%s stopped early at %.1f / %.1f s (map change / GC) -> resume at the same position',tostring(e.id),pos,e.dur))
     else contLog(tostring(e.id)..' stopped early 3 times within 30 s -> next song')end
    end
    if not resume then C.ended=e.id end
   end
  end
 end
 if cur.combat or now<C.retryAt then return end
 local t,from,why
 if resume then t,from,why=resume.track,resume.from,'resume'
 elseif C.track and C.ended and M.repeatMode()=='repeat'then t,why=C.track,'repeat'
 else local src;t,src=contChoose(form);why=(C.track and'next'or'start')..' ('..tostring(src)..')'end
 if not t then return end
 local ne,blk=contStart(t,world,from,why)
 if ne then
  ne.cont=true;ne.track=t;ne.playT=from or 0;ne.lastT=os.clock();ne.dur=clipDur(t);cur.combat=ne
  contLog(why..' -> '..t.id..(from and string.format(' at %.1f s',from)or'')..(C.ended and' (previous song ended: '..tostring(C.ended)..', '..M.repeatMode()..')'or''))
  C.track=t;C.ended=nil
 elseif blk==nil and not M.startBlocked then bad[t.id]=true;vsAt=0;C.retryAt=os.clock()+1;contLog('missing clip '..t.id..' -> skipped')
 else C.retryAt=C.startAt+1 end
end
M._cont=C
function M.sync(active,owner,logger)
 log=logger or log
 if not valid(retained)or not active then return end
 local world=active.actor;if not valid(world)then return end
 local now=os.clock()
 local contNow=M.mixMode()=='cont' -- job 1487 SUREKLI
 if not contNow and cur.combat and cur.combat.cont then cur.combat.cont=nil end -- left SUREKLI: the VS logic takes the song over
 -- drop finished fades
 local keep={};for _,c in ipairs(fading)do if valid(c)then local ok,p=pcall(function()return c:IsPlaying()end);if(ok and p)or(fadeDue[fullName(c)]or 0)>now then keep[#keep+1]=c end end end;fading=keep -- job 1499: kept until its fade time is over
 if sgLogLater then sgLog(sgLogLater);sgLogLater=nil end
 if now>=SG.at then SG.at=now+1;singleGuard('periodic',now>=SG.fullAt)end -- job 1499 MUSIC_SINGLE: every 1 s (full scan every 3 s)
 local fusionEnded,vsEnded=false,nil
 for k,e in pairs(cur)do if e and not(e.cont and contNow)then local dt=now-(e.lastT or now);e.lastT=now;if dt>0 and not e.paused then e.playT=(e.playT or 0)+dt end end end -- job 1499: play position of every track
 for k,e in pairs(cur)do
  if k=='combat'and e.cont and contNow then -- job 1487: the SUREKLI song is handled by M.contTick only
  elseif k=='combat'and e.state=='held'and valid(e.comp)then -- paused / ducked: never 'finished'
   if not e.paused and now-(e.holdAt or now)>=.9 then
    local ok=pcall(function()e.comp:SetPaused(true)end);e.paused=ok
    if ok then log('MUSIC VS song paused at its position '..tostring(e.id))else report('nopause','SetPaused unavailable - the held VS song stays ducked')end
   end
  elseif k=='combat'and e.state=='fadeout'and now-(e.fadeAt or now)>=M.FADE_END+1.5 then -- job 1499: hard end of the VS fade-out
   local was=playing(e);stopNow(e.comp);cur[k]=nil
   if was then sgLog('stopped extra '..tostring(e.id)..' (VS fade-out still playing '..(M.FADE_END+1.5)..' s after it began)')else log('MUSIC VS song fully faded out '..tostring(e.id))end
  elseif playing(e)then e.quietSince=nil;if e.detached then e.detached=nil;sgLog(string.format('%s plays again at %.0f s -> normal tracking',tostring(e.id),e.playT or 0))end -- Claude 2026-11-21 job 2148 MUSIC_SWAP_DUP
  elseif not(e and valid(e.comp)and now-(e.at or 0)<1.5)then
   e.quietSince=e.quietSince or now
   if valid(e.comp)and now-e.quietSince>=1 and e.state~='fadeout'and M.timeLeft(e)>M.END_MARGIN then -- Claude 2026-11-21 job 2148 MUSIC_SWAP_DUP: reports stopped before its end = still sounding
    if not e.detached then e.detached=now;sgLog(string.format('%s reports stopped at %.0f / %.0f s (pawn switch / Goku re-init) -> kept as playing, not restarted (ends at its own time)',tostring(e.id),e.playT or 0,e.dur2 or 0))end
   elseif not valid(e.comp)or now-e.quietSince>=1 then -- NO_OVERLAP: 1 s of silence before a track counts as finished
    if not valid(e.comp)then lostTrack(e,'component destroyed (GC, e.g. pawn switch)')end -- job 1499
    stopNow(e.comp)
    if k=='combat'then if e.state=='play'then vsEnded=e.track end;if e.state=='fadeout'then log('MUSIC VS song fully faded out '..tostring(e.id))end end
    if k=='fusion'then fusionEnded=true end;cur[k]=nil
   end
  end
 end
 local form=active.form
 -- FUSION_PLAYLIST
 local fk=fusionOf(form);if readMode()=='off'or not M.fusionOn()then fk=nil end -- job 1470 FUZYON MUZIGI
 local flist=fk and byPool[fk]
 if fk~=fusionKind then
  if cur.fusion then fade(cur.fusion,M.FADE_FORM);cur.fusion=nil;log('MUSIC fusion ended -> '..M.FADE_FORM..' s fade')end
  fusionKind=fk;fusionIndex=nil
  if flist and #flist>0 then
   fusionIndex=nextFusionStart(fk,#flist)
   fade(cur.form,1.5);fade(cur.superman,2);cur.form=nil;cur.superman=nil
   cur.fusion=start('fusion',flist[fusionIndex],world,M.formVolume)
  end
 elseif fk and flist and #flist>0 and not cur.fusion and(fusionEnded or not cur.combat and not M.fightOn)then
  fusionIndex=(fusionIndex or 0)%#flist+1;cur.fusion=start('fusion',flist[fusionIndex],world,M.formVolume);log('MUSIC fusion playlist -> '..fusionIndex..'/'..#flist)
 end
 -- form opening tracks
 if lastForm~=nil and form~=lastForm and not fk then
  local key=M.formKey(form);local m=readMode();local t=key and byKey[key]
  -- Claude 2026-10-29 (user 11:06): a form track belongs to its form; leaving that form fades it out over 5 s.
  if cur.form and cur.form.key~=key then fade(cur.form,M.FADE_FORM);log('MUSIC form changed -> form track '..M.FADE_FORM..' s fade');cur.form=nil end
  -- Claude 2026-11-02: MUI -> MUI2 -> MUI3 keeps the MUI track playing instead of restarting it
  local same=cur.form and cur.form.key==key and playing(cur.form)
  if same then if m=='first'then markSeen(form)end
  elseif t and m~='off'and(m=='every'or not loadSeen()[form])then
   if m=='first'then markSeen(form)end
   fade(cur.form,1.5);fade(cur.superman,2);cur.superman=nil
   cur.form=start('form',t,world,M.formVolume)
  elseif key and m=='first'and not loadSeen()[form]then markSeen(form)end
 end
 lastForm=form
 -- The theme belongs to the actual costume/family, never cursor/pause state.
 -- A radial menu keeps the same active costume; it must neither restart nor
 -- prevent an explicit costume or character change from stopping playback.
 local isSuper=M.supermanEnabled()and superman(form,active.gokuCostume)
 local identity=isSuper and('Goku:'..active.gokuCostume)or nil
 if identity~=superIdentity then
  local stopped={}
  for _,c in ipairs(supers)do stopNow(c);stopped[c]=true end
  if cur.superman and not stopped[cur.superman.comp]then stopNow(cur.superman.comp)end
  cur.superman=nil;supers={}
  if superIdentity then log('MUSIC Superman costume/family changed -> stopped')end
  superIdentity=identity
  if identity and not cur.form and not cur.fusion then
   local list=byPool.superman or{}
   if #list>0 then
    supermanIndex=supermanIndex%#list+1
    cur.superman=start('superman',list[supermanIndex],world,M.supermanVolume*M.supermanGain())
    if cur.superman then cur.superman.superGain=M.supermanGain()end
    if cur.superman then supers[#supers+1]=cur.superman.comp end
   end
  end
 end
 -- job 1388: SUPERMAN SES live change keeps the MUZIK SESI gain (base = volume * Superman gain, played at base * gain)
 local sg=M.supermanGain()
 if cur.superman and cur.superman.superGain~=sg and valid(cur.superman.comp)then
  local e=cur.superman;e.base=M.supermanVolume*sg;e.superGain=sg;local g0=M.gain();pcall(function()e.comp:SetVolumeMultiplier(e.base*g0)end);e.gain=g0
 end
 wasSuper=isSuper
 -- MUSIC_GAIN live: re-apply to everything playing when the setting changes
 local g=M.gain()
 for _,e in pairs(cur)do if e and e.base and e.gain~=g and valid(e.comp)then pcall(function()e.comp:SetVolumeMultiplier(e.base*g)end);e.gain=g end end
 if contNow then return M.contTick(now,world,form)end -- job 1487 SUREKLI: no VS session / lock / fade logic
 -- VS_SESSION
 local nativeLive=nativeBattle()
 local mm=M.mixMode();local listOnly=mm=='list'or mm=='db' -- job 1470: DRAGON BALL also keeps the game's music silent all session
 local strict=M.combatMode()=='strict'
 local lockMode=M.combatMode()=='lock' -- Claude 2026-11-14 job 1484 VS MUZIK: KILITLI HEDEF (only the lock-on starts / keeps the fight music)
 local hurt,hit,near,locked,lockKey=false,false,false,false,nil
 if session or strict or lockMode then
  local ok,a,b,c,d,k=pcall(fightSignals,owner,active.actor)
  if ok then hurt,hit,near,locked,lockKey=a==true,b==true,c==true,d==true,k end
 end
 if not session then
  local why=nativeLive and'game battle cue'or strict and(hurt and'damage taken'or hit and'damage dealt'or near and'enemy attacking')or nil
  if lockMode then why=locked and'lock-on (KILITLI HEDEF)'or nil end -- job 1484: the game cue / damage never start it in this mode
  if why then
   session=true;lastSigAt=now;graceLogged=false;sessTrack=nil;M.sessionLock=lockKey;lockLogs=0
   log('MUSIC VS session start ('..why..')')
  end
 else
  local alive=nativeLive or hurt or hit or near or locked;if lockMode then alive=locked end -- job 1484: only the lock keeps it; 10 s after the release it ends
  if alive then
   lastSigAt=now;if graceLogged then graceLogged=false;log('MUSIC fight resumed inside the grace time')end
  elseif now-(lastSigAt or now)>=M.BATTLE_GRACE then
   session=false;log('MUSIC VS session end (no fight signal for '..M.BATTLE_GRACE..' s)')
  elseif not graceLogged then graceLogged=true;log('MUSIC no fight signal -> waiting '..M.BATTLE_GRACE..' s before the battle music ends')end
  if session and lockKey~=M.sessionLock then
   if lockLogs<6 then lockLogs=lockLogs+1;log('MUSIC lock target '..(lockKey and'changed'or'released')..' -> same VS, song kept')end
   M.sessionLock=lockKey
  end
 end
 M.fightOn=session
 local e=cur.combat
 if session then
  if not fightChoice then
   fightChoice=mm=='vanilla'and'game'or'ours' -- job 1470: VANILLA = the game's battle music, every other mode = ours (no random pick)
   fightAt=now;log('MUSIC fight -> '..fightChoice..' ('..mm..')')
  end
  if fightChoice=='game'and mm=='mixed'and not nativeLive and now-fightAt>3 then fightChoice='ours';log('MUSIC fight -> ours (no game battle cue)')end
  do local want=mm=='vanilla'and'game'or'ours';if fightChoice~=want then fightChoice=want;log('MUSIC mode changed in the fight -> '..want)end end -- job 1470
 end
 -- the game's music: SADECE LISTE = always silent; otherwise its battle cue is silent while one of our tracks plays
 applyNative(listOnly,special()or(session and fightChoice=='ours'))
 if session and fightChoice=='ours'then
  if e and e.state=='fadeout'then
   if playing(e)then
    e.state='play';e.quietSince=nil;e.at=now;sessTrack=e.track
    pcall(function()e.comp:AdjustVolume(1.5,1,0)end);log('MUSIC VS resumed during the fade-out -> same song continues '..tostring(e.id))
   else stopNow(e.comp);cur.combat=nil;e=nil end -- job 1499: never drop a component without stopping it
  end
  if special()then if e and e.state=='play'then hold(e)end
  else
   if e and e.state=='held'then unhold(e)end
   if not cur.combat and now>=retryAt and graceLogged and sessTrack then -- job 1499: no auto-next inside the grace time (20:51:47 log)
    if not graceWaitLogged then graceWaitLogged=true;log('MUSIC VS song ended inside the grace time -> the next song waits for a fight signal')end
   elseif not cur.combat and now>=retryAt then graceWaitLogged=false
    local t,src
    if sessTrack and M.repeatMode()=='repeat'then t,src=sessTrack,'repeat' -- TEKRARLA: the first song of this VS again
    else t,src=chooseVs(form,mm)end -- DEVAM ET / first song (job 1470: by MUZIK mode)
    if t then
     cur.combat=start('combat',t,world,M.volume)
     if cur.combat then cur.combat.track=t;sessTrack=sessTrack or t;log('MUSIC VS '..src..' -> '..t.id..(vsEnded and' (previous song ended, '..M.repeatMode()..')'or''))
     else if not M.startBlocked then bad[t.id]=true;vsAt=0 end;retryAt=now+1;if sessTrack==t then sessTrack=nil end end -- job 1499
    end
   end
  end
 elseif session then -- the game's own battle music this fight
  if e then fade(e,3);cur.combat=nil end
 else
  fightChoice=nil;sessTrack=nil
  if e then
   if e.state=='held'then stopNow(e.comp);cur.combat=nil;log('MUSIC VS ended while held -> held song stopped')
   elseif e.state=='play'and e.detached then lostTrack(e,'VS ended while detached');stopNow(e.comp);cur.combat=nil -- Claude 2026-11-21 job 2148 MUSIC_SWAP_DUP
   elseif e.state=='play'then e.state='fadeout';e.fadeAt=now;pcall(function()e.comp:FadeOut(M.FADE_END,0,0)end);log('MUSIC battle ended -> '..M.FADE_END..' s fade (a new VS inside it continues the song)')end
  end
 end
end
-- job 1388: P / 9 Days character / F2 (GokuVisualPreview main restore): our music stops; the game's music comes back unless SADECE LISTE
function M.vanillaStop(logger)
 log=logger or log
 local mm0=M.mixMode();local lo=mm0=='list'or mm0=='db'or mm0=='cont' -- job 1487 -- job 1470
 if not lo then restoreNativeAll()end
 reset(true,lo)
 log('MUSIC character restored -> our music stopped'..(lo and' (SADECE LISTE: the game music stays muted)'or', game music restored'))
end
function M.stop()reset(true)end
M._test={hurt=function()return HG end,single=function()return SG end,ours=function()return ours end,start=function()return start end,cont=function()return C end,fading=function()return fading end,cur=function()return cur end,session=function()return session end,muted=function()return muted end,classMuted=function()return classMuted end,choice=function()return fightChoice end}
return M
