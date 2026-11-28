-- Claude 2026-11-22 job 2196 CUTSCENE_HIDE2 (user 13:03 screenshot, Quest_3_P4 dojo, hero VEGETA: our hero and the game's robed copy inside
--  each other; log 'CUTSCENE_HIDE skip CutscenePlayer_C_2147452866 Quest_3_P4 hero-hidden'). The player was in the FLIGHT pawn (BP_Player_C,
--  since 12:54:30) when the scene started: that pawn is hidden by the scene, but the visible hero is our appearance on another actor (the
--  parked ground pawn = its PlayerReference, which still wears our mesh). 2192 only looked at the one pawn named by the avatar module.
--  Now 'our appearance visible' = ANY of: the controlled pawn, the hero actor, their PlayerReference, an actor the cinematic avatar took
--  over, or the copy itself shows a visible (visible + not hidden in game) mesh component of ours (/Game/Goku..., the root of EVERY hero we
--  ship: Goku, Vegeta family incl. Gohan / Trunks / Gogeta / Vegito, Broly, Kale / Caulifla / Kefla, Black, costumes, DBSZ parts); the nearest
--  one gives the distance. Only the copy's NATIVE parts are hidden (ours on it stay). Also fixed: component arrays hold UObjects directly in
--  this UE4SS (x:get() gives an invalid object), so 2192 would have hidden 0 parts; elements are now tried as UObjects first.
-- Claude 2026-11-21 job 2192 CUTSCENE_HIDE (user 21.11: 'ara sahnelerde karakterimiz ile ana oyunun karakterinin ic ice girmesini engellemek
--  icin bizim karakterimiz seciliyken oyunun karakterini gorunmez yaparak cozebilir miyiz?' + 'hangileri bilmiyorum sen bi bak').
-- Why it overlaps (jobs 2190/2191, CUE4Parse scan of the 9 Days paks): story cutscenes do not move the player pawn; they SPAWN a copy of the
--  game's own hero, /Game/Main_Character_CC4/HeadOptimized/AI_Characters/CutscenePlayer (an Actor with Upperbody / LowerBody / Head / Hair /
--  Beard skeletal meshes, SetAppearance copies the player's look), at the authored spot. Our hero (the pawn with our mesh) stays where it was
--  and stays visible, so when the cutscene was authored around the player's spot both stand inside each other. goku_cinematic_avatar cannot
--  take that copy over (binding names 'CutscenePlayer' / 'CutscenePlayer2' are not player roles there and the actor has no 'Mesh').
--  Sequences with a CutscenePlayer spawnable: FinalChapter/AYAZUMcutscene + AYAZUMEndingcutscene (God_city ORCALE_PLANET), FinalChapter/
--  QueenTraining (VolumetricNebula UniversalOrder), ForestPlanet/Quest_3_P4 (QUEST_3_P4_DOJO), ForestPlanet/Finalboss_cutscene_04 +
--  Finalboss_cutscene_05 (FinalBoss_Part_03); placed CutscenePlayer actors also in ORCALE_PLANET and BOSS_BODY_FIND (level script).
-- What this does: while one of our heroes is selected (the cinematic avatar's enabled(): F2 hero on and the Goku package ready) and a cutscene
--  runs (a playing non-fade LevelSequence, or the controller is in cinematic mode / views another actor / possesses another pawn), every
--  M.SCAN s the game's copies (M.CLASSES) are looked up (FindAllOf, only then) and the copy's OWN mesh components get SetVisibility(false) +
--  SetHiddenInGame(true) - never ours (meshes under /Game/Goku are skipped), never the pawn, never a copy the cinematic avatar already took
--  over. Only when our hero is really visible (not hidden, its mesh visible or followed by the cinematic avatar) and within M.NEAR_CM of the
--  copy: a scene where our hero is hidden or far away keeps the game's copy, so the scene never goes empty. Once hidden it stays hidden until
--  the cutscene ends; every 0.5 s the parts are found again BY PATH (no old handle is touched) and hidden again if the sequence showed them.
--  Restored exactly (saved visibility / hidden-in-game) when the cutscene ends (M.LOST s without one), when our hero is hidden or deselected,
--  when the setting is turned off, or after an error. On a map change the records are dropped without touching anything (the objects die).
-- Setting: AYARLAR > GORSEL 'ARA SAHNE: OYUN KARAKTERINI GIZLE: ACIK / KAPALI' = Mods/GokuVisualPreview/cutscene_hide.txt (off = KAPALI,
--  no file / anything else = ACIK; read every 2 s). Log: 'CUTSCENE_HIDE on|off|skip <actor> <sequence> ...' in UE4SS.log.
local M={STEP=.5,SCAN=2,NEAR_CM=1200,LOST=1.0,FILE='Mods/GokuVisualPreview/cutscene_hide.txt',CLASSES={'CutscenePlayer_C','CutsceneMuzaya_C'},SKIP_LOG_MAX=40}
local log=function()end;local helpers
local function valid(o)
 if o==nil or type(o)~='userdata'and type(o)~='table'then return false end
 local ok,r=pcall(function()return o:IsValid()end);return ok and r==true
end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function fname(o)local ok,v=pcall(function()return o:GetFullName()end);if ok and type(v)=='string'then return v end end
local function each(a,fn)
 if not a then return end
 local function one(v)if v==nil then return end;local okv,alive=pcall(function()return v:IsValid()end)
  if okv then if alive then fn(v)end;return end
  local ok,x=pcall(function()return v:get()end);if ok and x~=nil then fn(x)end end
 if type(a)=='table'and type(a.ForEach)~='function'then for _,v in pairs(a)do one(v)end;return end
 pcall(function()a:ForEach(function(_,v)one(v)end)end)
end
-- pure helpers (tested) -------------------------------------------------------------------------------------------------------------
function M.settingOn(text)return not(tostring(text or''):lower():match('^%s*off'))end
function M.short(full)full=tostring(full or'?');local p=full:match('^%S+%s+(.+)$')or full;return p:match('([^%.:/]+)$')or p end
function M.isDouble(className)className=tostring(className or'');for _,c in ipairs(M.CLASSES)do if className==c then return true end end;return false end
function M.isOurMesh(path)return type(path)=='string'and path:find('/Game/Goku',1,true)~=nil end
function M.dist(a,b)
 if type(a)~='table'and type(a)~='userdata'or type(b)~='table'and type(b)~='userdata'then return nil end
 local ok,d=pcall(function()local x,y,z=a.X-b.X,a.Y-b.Y,a.Z-b.Z;return math.sqrt(x*x+y*y+z*z)end);if ok then return d end
end
-- s = {enabled, setting, context, followed, heroVisible, dist, hidden}: hide (true) or keep visible (false) + reason
function M.decide(s)
 if not s.enabled then return false,'hero-off' end
 if not s.setting then return false,'setting-off' end
 if not s.context then return false,'scene-end' end
 if s.followed then return false,'avatar' end
 if not s.heroVisible then return false,'hero-hidden' end
 if s.hidden then return true,'keep' end
 if type(s.dist)~='number'then return false,'no-position' end
 if s.dist>M.NEAR_CM then return false,'far' end
 return true,'near'
end
-- runtime ---------------------------------------------------------------------------------------------------------------------------
local S={rows={},nextScan=0,ctxLostAt=nil,setAt=-1e9,setVal=true,skipLogged={},skipCount=0,err=nil}
M.S=S
local function Avatar()local ok,A=pcall(require,'goku_cinematic_avatar');if ok and type(A)=='table'then return A end end
local function settingNow(now)
 if now-S.setAt>=2 or now<S.setAt then
  S.setAt=now;local f=io.open(M.FILE,'r');local t=nil;if f then t=f:read('*l');f:close()end;S.setVal=M.settingOn(t)
 end
 return S.setVal
end
local function enabledNow()
 local A=Avatar();if not(A and A.options and type(A.options.enabled)=='function')then return false end
 local ok,v=pcall(A.options.enabled);return ok and v==true
end
local function sequenceNow(now)
 local A=Avatar();if not A or type(A.playing)~='table'then return nil end
 if not A.playingAt or now-A.playingAt>3 or now<A.playingAt then return nil end
 local Fade;do local ok,F=pcall(require,'goku_fade_guard');if ok then Fade=F end end
 for _,n in ipairs(A.playing)do if not(Fade and Fade.isFadeSeq and Fade.isFadeSeq(n))then return n end end
end
local function restoreRow(key,row,reason,quiet)
 local Travel=require('goku_travel_guard');local back=0
 for path,part in pairs(row.parts)do
  local c=Travel.refind(path)
  if c then local ok=pcall(function()c:SetVisibility(part.visible,false);if part.hidden~=nil then c:SetHiddenInGame(part.hidden,false)end end);if ok then back=back+1 end end
 end
 S.rows[key]=nil
 if not quiet then log(string.format('CUTSCENE_HIDE off %s %s (%s, %d/%d parts restored)',M.short(key),M.short(row.seq),reason,back,row.count or 0))end
end
local function restoreAll(reason)for k,r in pairs(S.rows)do pcall(restoreRow,k,r,reason)end;S.rows={}end
M.restoreAll=restoreAll
local function hidePart(row,c)
 if not valid(c)then return end
 local path=fname(c);if not path then return end
 local mesh=prop(c,'SkeletalMesh')or prop(c,'StaticMesh')
 if valid(mesh)and M.isOurMesh(fname(mesh))then return end
 if not row.parts[path]then
  local vis=true;pcall(function()vis=c:IsVisible()end)
  local hid=prop(c,'bHiddenInGame');if type(hid)~='boolean'then hid=nil end
  row.parts[path]={visible=vis,hidden=hid};row.count=(row.count or 0)+1
 end
 pcall(function()c:SetVisibility(false,false);c:SetHiddenInGame(true,false)end)
end
-- Claude 2026-11-23 job 2590 STAND_IN: + CutsceneMuzaya_C (Finalboss_cutscene_01 'He Awaits': the hero's stand-in there) and every actor the
--  cinematic avatar found as a player-role stand-in (goku_cinematic_avatar M.roleCopies) are hidden the same way when the avatar did not take them over.
local function hideActor(actor,key,row)
 local cls=StaticFindObject('/Script/Engine.MeshComponent');if not valid(cls)then return end
 local ok,list=pcall(function()return actor:K2_GetComponentsByClass(cls)end)
 if ok then each(list,function(c)hidePart(row,c)end)end
end
local function rehide(row)
 local Travel=require('goku_travel_guard')
 for path in pairs(row.parts)do
  local c=Travel.refind(path)
  if c then local vis=false;pcall(function()vis=c:IsVisible()end);if vis then pcall(function()c:SetVisibility(false,false);c:SetHiddenInGame(true,false)end)end end
 end
end
local function skipLog(key,seq,reason,d)
 local k=key..'|'..reason;if S.skipLogged[k]or S.skipCount>=M.SKIP_LOG_MAX then return end
 S.skipLogged[k]=true;S.skipCount=S.skipCount+1
 log(string.format('CUTSCENE_HIDE skip %s %s %s%s',M.short(key),M.short(seq),reason,d and string.format(' d=%.0fcm',d)or''))
end
-- our appearance on an actor: a visible (visible + not hidden in game) mesh component of ours; actor not hidden
local function oursOn(actor)
 if not valid(actor)then return false end
 if prop(actor,'bHidden')==true then return false end
 local cls=StaticFindObject('/Script/Engine.MeshComponent');if not valid(cls)then return false end
 local ok,list=pcall(function()return actor:K2_GetComponentsByClass(cls)end);if not ok then return false end
 local found=false
 each(list,function(c)
  if found or not valid(c)then return end
  local mesh=prop(c,'SkeletalMesh')or prop(c,'StaticMesh')
  if not(valid(mesh)and M.isOurMesh(fname(mesh)))then return end
  local vis=false;pcall(function()vis=c:IsVisible()end)
  if vis and prop(c,'bHiddenInGame')~=true then found=true end
 end)
 return found
end
M.oursOn=oursOn
-- every actor that may carry our hero in a scene: controlled pawn, hero actor, their PlayerReference, actors our avatar took over
local function heroCandidates(pc)
 local A=Avatar();local Travel=require('goku_travel_guard');local out,seen={},{}
 local function add(a)local n=valid(a)and fname(a);if n and not seen[n]then seen[n]=true;out[#out+1]={actor=a,name=n}end end
 local pawn;pcall(function()pawn=pc:K2_GetPawn()end);add(pawn)
 local hero=A and type(A.heroName)=='string'and Travel.refind(A.heroName);add(hero)
 for _,x in ipairs({pawn,hero})do if valid(x)then add(prop(x,'PlayerReference'))end end
 for n in pairs(A and A.followed or{})do add(Travel.refind(n))end
 return out
end
-- {name, loc, followed} of the candidates that show our appearance (avatar-followed owners count: the avatar shows ours on them)
local function heroesVisible(pc)
 local A=Avatar();local list={}
 for _,c in ipairs(heroCandidates(pc))do
  local fol=A and A.followed and A.followed[c.name]
  if fol or oursOn(c.actor)then local loc;pcall(function()loc=c.actor:K2_GetActorLocation()end);list[#list+1]={name=c.name,loc=loc}end
 end
 return list
end
local function nearest(list,loc)local best,who;for _,h in ipairs(list)do local d=M.dist(loc,h.loc);if d and(not best or d<best)then best,who=d,h.name end end;return best,who end
function M.tick()
 local now=os.clock();local Travel=require('goku_travel_guard')
 if Travel.blocked()then return end
 if Travel.cameraActive()then return end -- our own cameras (photo mode, debug camera): not a cutscene
 local enabled=enabledNow();local setting=settingNow(now)
 if not enabled or not setting then if next(S.rows)then restoreAll(not enabled and'hero-off'or'setting-off')end;return end
 local pc=helpers and helpers.GetPlayerController and helpers.GetPlayerController();if not valid(pc)then if next(S.rows)then restoreAll('no-controller')end;return end
 local seq=sequenceNow(now)
 local heroes=heroesVisible(pc);local heroVisible=#heroes>0
 local heroName=(function()local A=Avatar();return A and A.heroName end)()
 local hint=prop(pc,'bCinematicMode')==true
 if not hint then
  local pawn,view;pcall(function()pawn=pc:K2_GetPawn()end);pcall(function()view=pc:GetViewTarget()end)
  local pn,vn=valid(pawn)and fname(pawn),valid(view)and fname(view)
  hint=(heroName~=nil and pn~=nil and pn~=heroName)or(pn~=nil and vn~=nil and pn~=vn)
 end
 local context=seq~=nil or hint==true
 if not context then
  if next(S.rows)then S.ctxLostAt=S.ctxLostAt or now;if now-S.ctxLostAt>=M.LOST then restoreAll('scene-end')end end
  S.nextScan=0;return
 end
 S.ctxLostAt=nil
 local A=Avatar();local followed=A and A.followed or{}
 if not heroVisible and next(S.rows)then local any=false;for k in pairs(S.rows)do local c=require('goku_travel_guard').refind(k);if c and oursOn(c)then any=true end end;if not any then restoreAll('hero-hidden')end end
 for _,row in pairs(S.rows)do rehide(row)end
 if now<S.nextScan then return end
 S.nextScan=now+M.SCAN
 local pw;pcall(function()pw=pc:GetWorld():GetFullName()end)
 local seen={}
 for _,cn in ipairs(M.CLASSES)do
  local ok,list=pcall(FindAllOf,cn);list=ok and list or{}
  if cn==M.CLASSES[#M.CLASSES]then local Tg=require('goku_travel_guard');local extra={};for _,x in ipairs(list)do extra[#extra+1]=x end -- job 2590: + role stand-ins
   for n in pairs(A and A.roleCopies or{})do if not M.isDouble(n:match('^(%S+)'))then local x=Tg.refind(n);if x then extra[#extra+1]=x end end end;list=extra end
  for _,a in ipairs(list)do
   local key=valid(a)and fname(a)
   if key and not seen[key]then seen[key]=true
    local okW,aw=pcall(function()return a:GetWorld():GetFullName()end)
    local dying=false;pcall(function()dying=a:IsActorBeingDestroyed()end)
    if okW and aw==pw and not dying and key~=heroName then -- (the copy is never our hero actor)
     local loc;pcall(function()loc=a:K2_GetActorLocation()end)
     local d,who=nearest(heroes,loc);local onCopy=oursOn(a);if onCopy then d,who=0,key end -- our appearance attached to the copy itself
     local row=S.rows[key]
     local hide,why=M.decide{enabled=true,setting=true,context=true,followed=followed[key],heroVisible=heroVisible or onCopy,dist=d,hidden=row~=nil}
     if hide then
      if not row then row={parts={},count=0,seq=seq or'cinematic_mode'};S.rows[key]=row end
      hideActor(a,key,row)
      if not row.logged then row.logged=true;log(string.format('CUTSCENE_HIDE on %s %s d=%s parts=%d ours=%s',M.short(key),M.short(row.seq),d and string.format('%.0fcm',d)or'?',row.count,M.short(who)))end
     else
      if row then restoreRow(key,row,why)end
      skipLog(key,seq or'cinematic_mode',why..(why=='hero-hidden'and(' checked='..#heroCandidates(pc))or''),d)
     end
    end
   end
  end
 end
 for key,row in pairs(S.rows)do if not seen[key]then S.rows[key]=nil;log(string.format('CUTSCENE_HIDE off %s %s (copy removed by the game)',M.short(key),M.short(row.seq)))end end
end
function M.start(h,logger)
 if M.started then return end;M.started=true;helpers=h;log=logger or log
 local Travel=require('goku_travel_guard')
 Travel.listen(function()S.rows={};S.nextScan=0;S.ctxLostAt=nil end) -- map change: the copies die with the world; never touch them
 Travel.loop(math.floor(M.STEP*1000),function()
  local ok,e=pcall(M.tick)
  if not ok then pcall(restoreAll,'error');if S.err~=tostring(e)then S.err=tostring(e);log('CUTSCENE_HIDE safe exit '..S.err)end end
 end,'goku_cutscene_hide')
 log('CUTSCENE_HIDE ready (hides the game\'s hero stand-in ('..table.concat(M.CLASSES,' / ')..' + player-role stand-ins) near our visible hero during cutscenes; file '..M.FILE..')')
end
return M
