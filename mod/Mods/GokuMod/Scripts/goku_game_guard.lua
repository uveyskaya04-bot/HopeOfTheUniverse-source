-- Claude 2026-11-12 job 1437b GAME_GUARD (user 12:54, decisions doc item 9 'oyun guncellemesine dayaniklilik'): after the game world has
--  loaded, check once per game start that what the mod depends on still exists, and compare the game's version signature with the last
--  known good one (Mods/GokuMod/game_signature.txt). The same file is copied into GokuMod/Scripts and GokuKameMenu/Scripts:
--   GokuKameMenu state  M.start(log): runs the checks, shows the on-screen warning (goku_toast, 8 s), writes GAME_GUARD log lines and
--                       Mods/GokuMod/game_guard_live.txt ("stamp=<os.time>" + "off=<features>"), stops its own affected HUD loops.
--   GokuMod state       M.follow(log): reads game_guard_live.txt every 2 s (only a file of this game start) and switches its own
--                       affected features off: forms (main.lua apply() refuses form changes, _G.GokuGuardOff('forms')), hp_bar
--                       (GokuHpBar.dead = true, native bar as before).
--  Checks (each one: id, what, features it disables):
--   player class ALS_BaseCharacter_C; player properties (HealthPlayer, HealthMaximumPlayer, KiMeter, KiMeterMaximum, TransformMultipler,
--   PlayRate, the 10 damage stats of main.lua apply()) read as numbers on the live player; form functions OriginalValueTransform /
--   OriginalValues / UpdateBarrierPower / TransformMultipliers on the player's class chain; Player_HUD_C (+ CanvasPanel_0, StartingHealth,
--   StartingKi); InGameMenuWidget_C class; the player's SaveBuffer stats; the ~mods paks: pak file present + its startup library object
--   found (StaticFindObject only - nothing is loaded; these libraries are retained at startup by GokuVisualPreview).
--  No false alarms: a check counts as MISSING only when it is 'sure' (always present in a working game: the core player stats, the
--  ALS class, Player_HUD_C, GokuForms_P) or when it passed in the last good start (baseline 'ok=' list of game_signature.txt).
--  Anything else that fails only gets a log line. Every failing check is retried until 150 s after gameplay was detected (late loads).
--  A pak file that is not there (user removed a hero pack) = one log line, never a warning (GokuForms_P excepted).
--  Version signature: FifteenDays-Win64-Shipping.exe size, its build stamp in Manifest_NonUFSFiles_Win64.txt, the size of
--  Manifest_UFSFiles_Win64.txt / FifteenDays-Windows.pak / .utoc, engine version, project version. Changed + all good -> yellow
--  note 'OYUN GUNCELLENDI: mod kontrolleri tamam' and the new signature is saved; changed or not, a missing dependency -> red warning
--  'OYUN GUNCELLENMIS OLABILIR: X bulunamadi - ...' (8 s), the good signature is kept, the current one goes to game_signature_last.txt.
--  First start (no file): saved silently. Off: AYARLAR > OYNANIS > HAZIR 'OYUN GUNCELLEME KONTROLU' (Mods/GokuKameMenu/game_guard.txt = off,
--  default ACIK; takes effect at the next game start).
local M={SIG='Mods/GokuMod/game_signature.txt',LAST='Mods/GokuMod/game_signature_last.txt',LIVE='Mods/GokuMod/game_guard_live.txt',
 FILE='Mods/GokuKameMenu/game_guard.txt',SETTLE=10,WINDOW=150,TICK_MS=1000,HUD_EVERY=3,FALLBACK=600,PAKDIR='../../Content/Paks/',ROOT='../../../',VERSION=1437}
local Travel=require('goku_travel_guard')
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(x)return type(x)=='number'and x==x and math.abs(x)<math.huge end
local log=function()end
local clock=os.clock
local ALS='/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C'
local MENU='/Game/AdvancedLocomotionV3/Blueprints/InGameMenuWidget.InGameMenuWidget_C'
-- features: what is switched off when one of its checks is MISSING (state = the Lua state that owns it)
M.FEATURES={forms={state='GokuMod',title='form degisimi'},hp_bar={state='GokuMod',title='can bari esitleme'},
 hud={state='GokuKameMenu',title='HUD ekleri',loops={'goku_target_hud','goku_radar','goku_combo'}}}
-- ---------------------------------------------------------------------------------------------------- check list
local C={}
local function add(id,kind,arg,feats,sure,extra)local c={id=id,kind=kind,arg=arg,feats=feats or{},sure=sure==true};if extra then for k,v in pairs(extra)do c[k]=v end end;C[#C+1]=c;return c end
add('class:ALS_BaseCharacter','class',ALS,{'forms'},true)
for _,k in ipairs({'HealthPlayer','HealthMaximumPlayer','KiMeter','KiMeterMaximum','TransformMultipler','PlayRate',
 'MeleeDamage','BigProjectileDamage','MultiProjectileDamage','ArrowProjectileDamage','BeamDamage',
 'Original Melee Damage','OriginalBig Projectile Damage','OriginalMulti Projectile Damage','OriginalArrow Projectile Damage','OriginalBeamDamage'})do
 add('player:'..k,'pnum',k,{'forms'},true)
end
for _,k in ipairs({'OriginalValueTransform','OriginalValues','UpdateBarrierPower','TransformMultipliers'})do add('func:'..k,'pfunc',k,{'forms'},false)end
add('player:SaveBuffer','psave','SpiritNumberStatF',{},false)
add('class:Player_HUD_C','hud',nil,{'hud','hp_bar'},true)
add('hud:CanvasPanel_0','hudobj','CanvasPanel_0',{'hud'},false)
add('hud:StartingHealth','hudnum','StartingHealth',{'hp_bar'},false)
add('hud:StartingKi','hudnum','StartingKi',{'hp_bar'},false)
add('class:InGameMenuWidget','menu',MENU,{},false)
-- ~mods paks retained at startup (GokuVisualPreview main.lua preload): pak name -> library object
M.PAKS={
 {'GokuForms_P','/Game/GokuForms/Runtime/GokuAssetLibrary.GokuAssetLibrary',true},
 {'GokuCC_P','/Game/GokuCC/Runtime/GokuCCLibrary.GokuCCLibrary'},
 {'GokuBlack_P','/Game/GokuBlack/Runtime/GokuBlackLibrary.GokuBlackLibrary'},
 {'ZZ_GokuBlackFaceCompat_P','/Game/GokuBlackFaceCompat/Runtime/GokuBlackFaceCompatLibrary.GokuBlackFaceCompatLibrary'},
 {'GokuAF6_P','/Game/GokuAF6/Runtime/GokuAF6Library.GokuAF6Library'},
 {'GokuFormMenu_P','/Game/GokuBlue4/Runtime/GokuBlue4Library.GokuBlue4Library'},
 {'GokuUltraDivine_P','/Game/GokuUltraDivine/Runtime/GokuUltraDivineLibrary.GokuUltraDivineLibrary'},
 {'GokuSSJ5_P','/Game/GokuSSJ5/Runtime/GokuSSJ5Library.GokuSSJ5Library'},
 {'ZZ_GokuSSJ7_P','/Game/GokuSSJ7/Runtime/GokuSSJ7Library.GokuSSJ7Library'},
 {'ZZ_GokuAFReal_P','/Game/GokuAFReal/Runtime/GokuAFRealLibrary.GokuAFRealLibrary'},
 {'ZZ_GokuAFFix_P','/Game/GokuAFFix/Runtime/GokuAFFixLibrary.GokuAFFixLibrary'},
 {'GokuExtraForms_P','/Game/GokuExtraForms/Runtime/GokuExtraLibrary.GokuExtraLibrary'},
 {'GokuSSJ3Cine_P','/Game/GokuSSJ3Cine/Runtime/GokuSSJ3CineLibrary.GokuSSJ3CineLibrary'},
 {'GokuMidSSJ_P','/Game/GokuMidSSJ/Runtime/GokuMidSSJLibrary.GokuMidSSJLibrary'},
 {'GokuMidBody_P','/Game/GokuMidBody/Runtime/GokuMidBodyLibrary.GokuMidBodyLibrary'},
 {'GokuFace_P','/Game/GokuFace/Runtime/GokuFaceLibrary.GokuFaceLibrary'},
}
for _,p in ipairs(M.PAKS)do add('pak:'..p[1],'pak',p[2],{},p[3]==true,{pak=p[1]})end
M.CHECKS=C
-- ---------------------------------------------------------------------------------------------------- files
local function readAll(p)local ok,s=pcall(function()local f=io.open(p,'rb');if not f then return nil end;local d=f:read('*a');f:close();return d end);if ok then return s end end
local function fileSize(p)local ok,n=pcall(function()local f=io.open(p,'rb');if not f then return nil end;local s=f:seek('end');f:close();return s end);if ok then return n end end
local function writeAll(p,s)return pcall(function()local f=assert(io.open(p,'w'));f:write(s);f:close()end)end
M._io={readAll=readAll,fileSize=fileSize,writeAll=writeAll}
function M.on()local v=readAll(M.FILE);return((v or''):lower():match('^%s*off'))==nil end
-- signature: parts "k=v" joined by ';' (unknown part = '?')
function M.signature()
 local parts={}
 local function put(k,v)parts[#parts+1]=k..'='..tostring(v==nil and'?'or v)end
 put('exe',fileSize('FifteenDays-Win64-Shipping.exe'))
 local man=readAll(M.ROOT..'Manifest_NonUFSFiles_Win64.txt')
 put('build',man and man:match('FifteenDays%-Win64%-Shipping%.exe%s+(%S+)')or nil)
 put('ufs',fileSize(M.ROOT..'Manifest_UFSFiles_Win64.txt'))
 put('pak',fileSize(M.PAKDIR..'FifteenDays-Windows.pak'))
 put('utoc',fileSize(M.PAKDIR..'FifteenDays-Windows.utoc'))
 local ev;pcall(function()local k=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary');local v=k:GetEngineVersion();ev=type(v)=='string'and v or v:ToString()end)
 put('engine',ev and ev:gsub('[;=%s]','_')or nil)
 local pv;pcall(function()local g=StaticFindObject('/Script/EngineSettings.Default__GeneralProjectSettings');local v=g:GetPropertyValue('ProjectVersion');pv=type(v)=='string'and v or v:ToString()end)
 put('project',pv and pv:gsub('[;=%s]','_')or nil)
 return table.concat(parts,';')
end
function M.parseSig(s)local t={};for k,v in tostring(s or''):gmatch('([%w_]+)=([^;]*)')do t[k]=v end;return t end
-- pure: changed parts (only parts known on both sides count)
function M.sigDiff(a,b)
 local A,B=M.parseSig(a),M.parseSig(b);local out={}
 for k,v in pairs(A)do local w=B[k];if w~=nil and v~='?'and w~='?'and v~=w then out[#out+1]=k..' '..v..' -> '..w end end
 table.sort(out);return out
end
function M.readBaseline()
 local s=readAll(M.SIG);if not s then return nil end
 local b={sig=s:match('\nsig=([^\r\n]*)')or s:match('^sig=([^\r\n]*)'),ok={}}
 for id in(s:match('\nok=([^\r\n]*)')or''):gmatch('[^,]+')do b.ok[id]=true end
 return b
end
function M.writeBaseline(sig,okSet,path)
 local ids={};for id in pairs(okSet)do ids[#ids+1]=id end;table.sort(ids)
 return writeAll(path or M.SIG,'# GokuMod game signature (job 1437b GAME_GUARD) - last start where every mod dependency was found\n'..
  'time='..os.date('%Y-%m-%d %H:%M:%S')..'\nsig='..sig..'\nok='..table.concat(ids,',')..'\n')
end
-- pure: evaluation of a finished check run. res[id] = true (found) | false (failed) | 'nopak' (pak file not there).
-- returns missing (ids), offFeatures (set), notes (ids that failed but are neither sure nor in the baseline)
function M.evaluate(checks,res,baseline)
 local missing,off,notes={},{},{}
 for _,c in ipairs(checks)do
  local r=res[c.id]
  if r==false then
   if c.sure or(baseline and baseline.ok[c.id])then missing[#missing+1]=c.id;for _,f in ipairs(c.feats)do off[f]=true end
   else notes[#notes+1]=c.id end
  elseif r=='nopak'then
   if c.sure then missing[#missing+1]=c.id else notes[#notes+1]=c.id end
  end
 end
 return missing,off,notes
end
-- pure: the on-screen text (X = at most 2 short names, then +N)
function M.shortName(id)return(id:gsub('^[%w]+:',''))end
function M.warnText(missing,anyOff)
 local names={};for i=1,math.min(2,#missing)do names[#names+1]=M.shortName(missing[i])end
 local x=table.concat(names,', ');if #missing>2 then x=x..' +'..(#missing-2)end
 return'OYUN GUNCELLENMIS OLABILIR: '..x..' bulunamadi - '..(anyOff and'mod bazi ozellikleri kapatti'or'ilgili ozellikler calismayabilir')
end
M.OK_TEXT='OYUN GUNCELLENDI: mod kontrolleri tamam (yeni surum kaydedildi)'
-- ---------------------------------------------------------------------------------------------------- live probes (game thread)
local function player()
 local pc=FindFirstOf('PlayerController');if not valid(pc)then return end
 local pawn=pc.Pawn;if not valid(pawn)then return end
 if type(prop(pawn,'HealthPlayer'))~='number'then local g=prop(pawn,'PlayerReference');if valid(g)and type(prop(g,'HealthPlayer'))=='number'then return g,pawn end end
 return pawn,pawn
end
local function hudObj()
 local ok,list=pcall(FindAllOf,'Player_HUD_C');if not ok then return end
 local any;for _,o in ipairs(list or{})do if valid(o)then local n='';pcall(function()n=o:GetFullName()end);if not n:find('Default__',1,true)then any=any or o;if o:IsInViewport()then return o end end end end
 return any
end
local function classPath(cls)local n;pcall(function()n=cls:GetFullName()end);return n and n:match('^%S+%s+(.+)$')end
local function findFunc(actor,name)
 local cls;pcall(function()cls=actor:GetClass()end)
 for _=1,10 do
  if not valid(cls)then return false end
  local p=classPath(cls);if p and valid(StaticFindObject(p..':'..name))then return true end
  local sup;pcall(function()sup=cls:GetSuperStruct()end);cls=sup
 end
 return false
end
local triedLoad={}
function M.probe(c,ctx)
 local k=c.kind
 if k=='class'then return valid(StaticFindObject(c.arg))end
 if k=='menu'then
  if valid(StaticFindObject(c.arg))then return true end
  if type(LoadAsset)~='function'then return'unknown'end -- not loaded yet and no way to load it: unchecked (never a false alarm)
  if not triedLoad[c.id]then triedLoad[c.id]=true;pcall(LoadAsset,c.arg);return valid(StaticFindObject(c.arg))end
  return false
 end
 if k=='pnum'then return ctx.actor~=nil and type(prop(ctx.actor,c.arg))=='number'end
 if k=='pfunc'then return ctx.actor~=nil and findFunc(ctx.actor,c.arg)end
 if k=='psave'then local b=ctx.actor and prop(ctx.actor,'SaveBuffer');return valid(b)and type(prop(b,c.arg))=='number'end
 if k=='hud'then return ctx.hud~=nil end
 if k=='hudobj'then return ctx.hud~=nil and valid(prop(ctx.hud,c.arg))end
 if k=='hudnum'then return ctx.hud~=nil and type(prop(ctx.hud,c.arg))=='number'end
 if k=='pak'then
  if not fileSize(M.PAKDIR..'~mods/'..c.pak..'.pak')and not fileSize(M.PAKDIR..'~mods/'..c.pak..'.utoc')then return'nopak'end
  return valid(StaticFindObject(c.arg))
 end
 return false
end
-- ---------------------------------------------------------------------------------------------------- KameMenu side
local run={phase='wait',res={},gameAt=nil,doneAt=nil}
M.run=run
local function killLoops(names)
 local S=Travel.sched;if not S then return 0 end;local n=0
 for _,name in ipairs(names)do S.disabled[name]=true;for _,x in ipairs(S.shared or{})do if x.name==name and not x.dead then x.dead=true;n=n+1 end end end
 return n
end
local function toast(text,color,sec)
 local ok=pcall(function()require('goku_toast').push(text,color,sec)end)
 if not ok then pcall(function()local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write(text..'|1,.3,.25|'..tostring(sec or 8)..'\n');f:close()end end)end
end
function M.writeLive(off)
 local ids={};for f in pairs(off or{})do ids[#ids+1]=f end;table.sort(ids)
 return writeAll(M.LIVE,'stamp='..os.time()..'\noff='..table.concat(ids,',')..'\n')
end
function M.finish()
 run.phase='done'
 if run.noHud then for _,c in ipairs(C)do if c.kind=='hud'or c.kind=='hudobj'or c.kind=='hudnum'then if run.res[c.id]==false then run.res[c.id]=nil;log('GAME_GUARD note: '..c.id..' not found (fallback start, not checked)')end end end end
 local base=M.readBaseline()
 local sig=M.signature()
 local missing,off,notes=M.evaluate(C,run.res,base)
 local okSet={};for _,c in ipairs(C)do if run.res[c.id]==true or(run.res[c.id]==nil and base and base.ok[c.id])then okSet[c.id]=true end end -- unchecked ids keep their baseline entry
 local diff=base and base.sig and M.sigDiff(base.sig,sig)or{}
 log(string.format('GAME_GUARD done: %d checks, %d found, %d missing, %d notes; signature %s%s',#C,(function()local n=0;for _ in pairs(okSet)do n=n+1 end;return n end)(),#missing,#notes,sig,
  base and(#diff>0 and(' CHANGED: '..table.concat(diff,', '))or' (unchanged)')or' (first start, saved)'))
 for _,id in ipairs(missing)do local c;for _,x in ipairs(C)do if x.id==id then c=x end end
  log('GAME_GUARD MISSING '..id..' ('..tostring(c and c.arg)..')'..((c and #c.feats>0)and(' -> off: '..table.concat(c.feats,','))or' (warning only)'))end
 for _,id in ipairs(notes)do log('GAME_GUARD note: '..id..(run.res[id]=='nopak'and' - pak file not installed (removed hero / feature pack?), nothing switched off'or' - not found (not in the last good baseline), nothing switched off'))end
 local anyOff=next(off)~=nil
 M.writeLive(off)
 if #missing>0 then
  M.writeBaseline(sig,okSet,M.LAST)
  if not base then M.writeBaseline(sig,okSet)end
  for f in pairs(off)do local F=M.FEATURES[f];if F and F.loops then log('GAME_GUARD '..f..' off in this state: '..killLoops(F.loops)..' loops stopped')end end
  toast(M.warnText(missing,anyOff),{R=1,G=.3,B=.25},8)
 else
  M.writeBaseline(sig,okSet)
  if base and#diff>0 then toast(M.OK_TEXT,{R=1,G=.85,B=.25},6)end
 end
 return missing,off,notes
end
local function step()
 local now=clock()
 if run.phase=='done'or run.phase=='disabled'then return true end
 if Travel.blocked()then return end
 local actor,pawn=player()
 local h=run.hud -- FindAllOf only every HUD_EVERY s (a full object scan; job 1000 hitch rule)
 if not(valid(h)and h:IsInViewport())then h=nil
  run.t0=run.t0 or now;local every=(now-run.t0>120)and 15 or M.HUD_EVERY -- long waits (main menu): scan less often
  if now-(run.hudAt or -99)>=every or now<(run.hudAt or 0)then run.hudAt=now;h=hudObj();run.hud=h end
 end
 -- gameplay = the native player HUD on screen. Fallback (HUD class gone?): a player pawn with HealthPlayer for FALLBACK s; then the HUD
 --  checks only log (a long stay in the main menu must never raise a false alarm)
 local hudOn=h~=nil and h:IsInViewport()
 local pawnOk=actor~=nil and type(prop(actor,'HealthPlayer'))=='number'
 if run.phase=='wait'then
  if hudOn then run.gameAt=run.gameAt or now;if now-run.gameAt>=M.SETTLE then run.phase='check';run.checkAt=now;log('GAME_GUARD gameplay detected, checking '..#C..' dependencies (retry window '..M.WINDOW..' s)')end
  else run.gameAt=nil end
  if pawnOk then run.pawnAt=run.pawnAt or now;if run.phase=='wait'and now-run.pawnAt>=M.FALLBACK then run.phase='check';run.checkAt=now;run.noHud=true
   log('GAME_GUARD Player_HUD_C not seen for '..M.FALLBACK..' s with a player pawn: checking without HUD (HUD checks only log)')end
  else run.pawnAt=nil end
  return
 end
 local busy=false;pcall(function()busy=require('goku_asset_loader').busy()end)
 local ctx={actor=actor,hud=h}
 local pending=0
 for _,c in ipairs(C)do
  if run.res[c.id]~=true and run.res[c.id]~='nopak'then
   if c.kind=='menu'and busy then pending=pending+1
   else local ok,r=pcall(M.probe,c,ctx)
    if ok and(r==true or r=='nopak')then run.res[c.id]=r elseif ok and r=='unknown'then run.res[c.id]=nil else run.res[c.id]=false;pending=pending+1 end end
  end
 end
 if pending==0 or now-run.checkAt>=M.WINDOW then M.finish();return true end
end
M._step=step
local started=false
function M.start(logger)
 if started then return end;started=true;log=logger or log
 if not M.on()then run.phase='disabled';M.writeLive({});log('GAME_GUARD off (AYARLAR > OYNANIS > HAZIR > OYUN GUNCELLEME KONTROLU)');return end
 M.writeLive({}) -- this game start: nothing off until the checks are done
 Travel.loop(M.TICK_MS,function()local ok,r=pcall(step);if not ok then log('GAME_GUARD step: '..tostring(r));return false end;return r==true end,'goku_game_guard')
end
-- ---------------------------------------------------------------------------------------------------- GokuMod side
local BOOT=os.time()
local followed={}
M.followed=followed
function M.parseLive(s)
 local stamp=tonumber((s or''):match('stamp=(%d+)'));local off={}
 for f in((s or''):match('off=([^\r\n]*)')or''):gmatch('[%w_]+')do off[f]=true end
 return stamp,off
end
function M.followTick(now)
 local s=readAll(M.LIVE);if not s then return end
 local stamp,off=M.parseLive(s)
 if not stamp or stamp<BOOT-30 then return end -- a file of an earlier game start
 for f in pairs(off)do
  if not followed[f]then followed[f]=true
   if f=='hp_bar'then local hb=rawget(_G,'GokuHpBar');if type(hb)=='table'then hb.dead=true end end
   log('GAME_GUARD '..f..' off in this state (game update check; AYARLAR > OYNANIS > HAZIR > OYUN GUNCELLEME KONTROLU)')
  end
 end
end
function M.off(feature)return followed[feature]==true end
local following=false
function M.follow(logger)
 if following then return end;following=true;log=logger or log
 _G.GokuGuardOff=function(f)return followed[f]==true end
 Travel.loop(2000,function()local ok,why=pcall(M.followTick);if not ok then log('GAME_GUARD follow: '..tostring(why))end end,'goku_game_guard')
end
M._setBoot=function(t)BOOT=t end
return M
