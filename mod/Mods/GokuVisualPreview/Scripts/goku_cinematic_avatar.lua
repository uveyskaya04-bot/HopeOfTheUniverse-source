-- Render-only avatar followers. Never replace a sequencer's mesh, animation or binding.
local M={HERO_HIDE_CM=2500} -- job 2590 ONE_HERO distance
local Face=require('goku_face')
-- Claude 2026-10-29 (user 17:22 'son erroru incele'): 'attempt to call a nil value (method IsValid)' x39 at the SSJ form
-- camera (17:19:48): a null element of a K2_GetComponentsByClass TArray reached hide() as a raw array param without
-- IsValid, so create() failed and the avatar was skipped every tick. valid() is now safe for any value and each()
-- skips null elements.
local function valid(o)
 if o==nil or type(o)~='userdata'and type(o)~='table'then return false end
 local ok,r=pcall(function()return o:IsValid()end);return ok and r==true
end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function text(v)
 if type(v)=='string'then return v end
 local ok,s=pcall(function()return v:ToString()end);return ok and s or ''
end
local function each(a,fn) -- job 2197: this UE4SS gives UObjects directly (x:get() on a UObject = an invalid object): try the element as a UObject first
 if not a then return end
 local function one(v)if v==nil then return end;local okv,alive=pcall(function()return v:IsValid()end)
  if okv then if alive then fn(v)end;return end
  local ok,x=pcall(function()return v:get()end);if ok then if x~=nil then fn(x)end else fn(v)end end
 if type(a)=='table'then for _,v in pairs(a)do one(v)end;return end
 a:ForEach(function(_,v)one(v)end)
end
local function playerRole(n)
 n=text(n):lower():gsub('[%s_%-]','')
 return n:find('muzaya',1,true)~=nil or n:find('maincharacter',1,true)~=nil or n:find('mannequincharacter',1,true)~=nil
  or n=='player' or n=='playercharacter' or n=='bpplayer' or n=='hero'
  or n:find('^cutsceneplayer')~=nil -- job 2197: the game's hero copy in story cutscenes (CutscenePlayer / CutscenePlayer2 spawnables)
end
M.playerRole=playerRole
-- job 2197: the game's hero copy (CutscenePlayer_C: Upperbody / LowerBody / Head / Hair / Beard, SetAppearance copies the look of the player's
--  ALS pawn, which may still wear an OLDER hero of ours, e.g. Goku while Vegeta is selected in flight). Our avatar wears the CURRENT hero /
--  form / costume on its Upperbody and every mesh of the copy is hidden, also the copied ones of ours.
-- Claude 2026-11-23 job 2590 STAND_IN (user 18:24 'he awaits adli gorevde de karakterle goku ic ice girdi'): ForestPlanet/Finalboss_cutscene_01
--  has NO CutscenePlayer: the hero's stand-in there is the spawnable 'CutsceneMuzaya' (CutsceneMuzaya_C, /Game/Main_Character_CC4/HeadOptimized/
--  AI_Characters/CutsceneMuzaya, the same Upperbody / LowerBody / Head / Hair actor as CutscenePlayer, its BeginPlay reads GetPlayerPawn and copies
--  the player's hair; the villain of that scene is 'AfranCutscene' = AfranCutscene_C, a MetaHuman with Face / SkeletalMesh). 'CutsceneMuzaya' was a
--  player role since job 2197, but isCopy() knew only CutscenePlayer_C, so follow() took the non-copy path, the skeleton test failed (CC4 Head_Skeleton)
--  and it returned without a log line; goku_cutscene_hide only looked for CutscenePlayer_C. Nothing hid or replaced it -> two heroes in one spot.
--  Now a copy = a known stand-in class (M.COPY_CLASSES) OR, generically, any actor bound to a PLAYER ROLE binding whose body is a CC4 'Upperbody'
--  (not a pawn 'Mesh'); NPC / villain bindings (AfranCutscene, SenseiCutscene, CutsceneRazul..) are never player roles and are never touched.
M.COPY_CLASSES={CutscenePlayer_C=true,CutsceneMuzaya_C=true}
M.roleCopies=M.roleCopies or{} -- full names of actors found as player stand-ins in a playing sequence (read by goku_cutscene_hide)
local function fullName(o)local ok,n=pcall(function()return o:GetFullName()end);if ok and type(n)=='string'then return n end end
function M.copyClass(full)local c=type(full)=='string'and full:match('^(%S+)%s')or nil;return c~=nil and M.COPY_CLASSES[c]==true end
local function isCopy(owner)local n=fullName(owner);return n~=nil and(M.copyClass(n)or M.roleCopies[n]==true)end
M.isCopy=isCopy
function M.new(options)
 M.options=options -- job 2192 CUTSCENE_HIDE reads enabled() / heroName / playing / followed from here
 local Travel=require('goku_travel_guard');local records,players={},{};local lastForm='Base';local lastState;local playingNow
 local active=false;local nextScan=0;local started=false;local bindAt=0;local lastRelevant=false;local lastError;local retryAt=0;local loggedSequences={}
 local function log(s)options.log('CINEMATIC_AVATAR '..s)end
 -- job 2590 ONE_HERO: while a stand-in wears our hero, our OTHER visible copies of the hero (controlled pawn, hero actor, their PlayerReference)
 --  within M.HERO_HIDE_CM of it are hidden (every mesh component: SetVisibility false + hidden in game, saved and restored exactly by path when no
 --  stand-in is taken over any more). One visible hero, never zero: the stand-in shows ours, the pawn is only hidden while that is true.
 local heroHide={parts={},actors={},count=0}
 local function heroCandidates(pc,pawn)
  local out,seenA={},{}
  local function add(a)local n=valid(a)and fullName(a);if n and not seenA[n]and not isCopy(a)then seenA[n]=true;out[#out+1]=a end end
  add(pawn);local hero=type(M.heroName)=='string'and Travel.refind and Travel.refind(M.heroName)or nil;add(hero)
  for _,x in ipairs({pawn,hero})do if valid(x)then add(prop(x,'PlayerReference'))end end
  return out
 end
 local function restoreHeroes(reason)
  if heroHide.count==0 and next(heroHide.actors)==nil then return end
  local back=0
  for path,p in pairs(heroHide.parts)do local c=Travel.refind and Travel.refind(path);if valid(c)then local ok=pcall(function()c:SetVisibility(p.visible,false);if p.hidden~=nil then c:SetHiddenInGame(p.hidden,false)end end);if ok then back=back+1 end end end
  local names={};for n in pairs(heroHide.actors)do names[#names+1]=(n:match('([^.:]+)$')or n)end
  log(string.format('ONE_HERO off %s (%s, %d/%d parts restored)',table.concat(names,','),reason,back,heroHide.count))
  heroHide={parts={},actors={},count=0}
 end
 local function hideHeroes(pc,pawn,copyRow,orig) -- orig: path -> state before an old pawn avatar row hid it (that row is cleaned later)
  local loc;pcall(function()loc=copyRow.owner:K2_GetActorLocation()end)
  local cls=StaticFindObject('/Script/Engine.MeshComponent')
  for _,a in ipairs(heroCandidates(pc,pawn))do
   local an=fullName(a);local d
   if not heroHide.actors[an]then
    local al;pcall(function()al=a:K2_GetActorLocation()end)
    if loc and al then local ok,v=pcall(function()local x,y,z=al.X-loc.X,al.Y-loc.Y,al.Z-loc.Z;return math.sqrt(x*x+y*y+z*z)end);if ok then d=v end end
   end
   if heroHide.actors[an]or(d and d<=M.HERO_HIDE_CM)then
    local ok,list=pcall(function()return a:K2_GetComponentsByClass(cls)end);local n=0
    if ok then each(list,function(c)local p=fullName(c);if not p then return end
     if not heroHide.parts[p]then local vis=true;pcall(function()vis=c:IsVisible()end);local h=prop(c,'bHiddenInGame');if type(h)~='boolean'then h=nil end;local o=orig and orig[p];if o then vis=o.visible;if o.hidden~=nil then h=o.hidden end end;heroHide.parts[p]={visible=vis,hidden=h};heroHide.count=heroHide.count+1;n=n+1 end
     local vis=false;pcall(function()vis=c:IsVisible()end);if vis or prop(c,'bHiddenInGame')~=true then pcall(function()c:SetVisibility(false,false);c:SetHiddenInGame(true,false)end)end end)end
    if not heroHide.actors[an]then heroHide.actors[an]=true;log(string.format('ONE_HERO on %s d=%.0fcm parts=%d (stand-in %s plays our hero)',an:match('([^.:]+)$')or an,d or -1,n,copyRow.ownerName and(copyRow.ownerName:match('([^.:]+)$'))or'?'))end
   elseif d and not heroHide.far then heroHide.far=true;log(string.format('ONE_HERO keep %s d=%.0fcm > %d (far from the stand-in)',an:match('([^.:]+)$')or an,d,M.HERO_HIDE_CM))end
  end
 end
 M.heroHidden=function()return heroHide.actors end
 local function cleanup(row,travel)
  if row.faceKey then Face.detachRenderTarget(row.faceKey);row.faceKey=nil end
  if travel or not valid(row.owner)or row.owner:IsActorBeingDestroyed()then return end
  if row.body then pcall(row.body.stop,true)end
  if valid(row.avatar)then pcall(function()row.avatar:K2_DestroyActor()end)end
  if row.copy and valid(row.source)and row.origMesh then pcall(function()row.source:SetSkeletalMesh(row.origMesh,true);for i,m in pairs(row.origMats or{})do row.source:SetMaterial(i,m)end end)end -- job 2198
  if row.copy and row.offsetState then pcall(function()require('goku_broly_assets').restoreOffset(row.offsetState)end)end -- job 2199: the copy's own height back
  for _,part in pairs(row.suppressed or{})do if valid(part.component)then pcall(function()part.component:SetVisibility(part.visible,false);if part.hidden~=nil then part.component:SetHiddenInGame(part.hidden,false)end end)end end
  if valid(row.source)then
   pcall(function()row.source:SetVisibility(row.visible,false)end)
   if row.tickOption~=nil then pcall(function()row.source:SetPropertyValue('VisibilityBasedAnimTickOption',row.tickOption)end)end
  end
 end
 local function clear(travel)
  for _,r in pairs(records)do cleanup(r,travel)end;records={};players={};active=false;nextScan=0;M.followed={}
  if travel then heroHide={parts={},actors={},count=0}else pcall(restoreHeroes,'scene end')end;M.roleCopies={} -- job 2590
 end
 local function component(o)
  local cls=StaticFindObject('/Script/Engine.SkeletalMeshComponent')
  if valid(o)and o:IsA(cls)then return o,o:GetOwner()end
  if not valid(o)then return end
  for _,name in ipairs({'Mesh','VisualMesh','SkeletalMeshComponent','Upperbody'})do -- job 2197: + Upperbody (CutscenePlayer_C body)
   local c=prop(o,name);if valid(c)and c:IsA(cls)then return c,o,name end -- job 2590: + the property name (Upperbody = CC4 stand-in)
  end
 end
 local function suppressOriginal(row)
  local function hide(c)
   if not valid(c)or c==row.view then return end
   local key=c:GetFullName()
   if row.viewName and key==row.viewName then return end -- job 2243 COPY_VISIBLE (user 14:08 'karakter yok'): the component list gives ANOTHER wrapper of the
   --  same Upperbody (c==row.view is false), so 2242 hid the Upperbody that wears our mesh. Compared by full name now.
   if not row.suppressed[key]then
    local mesh=prop(c,'SkeletalMesh')or prop(c,'StaticMesh')
    -- Exclude the DB wardrobe parts added by this mod after the source snapshot.
    if not row.copy and valid(mesh)and mesh:GetFullName():find('/Game/Goku',1,true)then return end -- job 2197: on the game's copy every mesh goes (its copied look of ours may be an older hero)
    row.suppressed[key]={component=c,visible=c:IsVisible(),hidden=prop(c,'bHiddenInGame')}
   end
   c:SetVisibility(false,false);c:SetHiddenInGame(true,false)
  end
  hide(row.source)
  if not row.scanned then
   row.scanned=true
   local ok,list=pcall(function()return row.owner:K2_GetComponentsByClass(StaticFindObject('/Script/Engine.MeshComponent'))end)
   if ok then each(list,hide)end
  else for _,part in pairs(row.suppressed)do if valid(part.component)then part.component:SetVisibility(false,false);part.component:SetHiddenInGame(true,false)end end end
 end
 local function create(source,owner,rig,mesh,materials)
  if owner:IsActorBeingDestroyed()then return end
  local row={copy=isCopy(owner),ownerName=owner:GetFullName(),suppressed={},source=source,owner=owner,visible=source:IsVisible(),tickOption=prop(source,'VisibilityBasedAnimTickOption'),form=lastForm,mesh=mesh,world=owner:GetWorld():GetFullName()}
  local ok,err=pcall(function()
   if row.copy then -- job 2198 COPY_MESH (user 13:32 'guzel ama model bozuk': master pose copied the copy's bone lengths = the copied Goku body ->
    --  Vegeta's neck stretched). Our mesh goes ON the copy's Upperbody itself (like enable() on the pawn): the sequence animation plays on our
    --  mesh with our own reference pose, exactly as gameplay animations do. The copy's own mesh / materials come back in cleanup().
    row.origMesh=prop(source,'SkeletalMesh');row.origMats={}
    local n=0;pcall(function()n=source:GetNumMaterials()end);for i=0,n-1 do local m;pcall(function()m=source:GetMaterial(i)end);if valid(m)then row.origMats[i]=m end end
    source:SetSkeletalMesh(mesh,true);for i,mat in ipairs(materials)do source:SetMaterial(i-1,mat)end
    source:SetVisibility(true,false);pcall(function()source:SetHiddenInGame(false,false)end)
    -- job 2199 COPY_HEIGHT (user: every hero, feet on the floor): the same pelvis height rule the hero uses in gameplay (main.lua Broly.offset:
    --  Vegeta family incl. Gohan / Trunks / Gogeta / Vegito / Kale / Caulifla / Kefla and Broly lift or lower the mesh by reference_pelvis_z - 100,
    --  Goku / Black forms: 0) is applied to the copy's Upperbody; restored in cleanup().
    row.offsetState={component=source,flightSkeleton=rig=='Flight'};local okO,eO=pcall(function()require('goku_broly_assets').offset(row.offsetState,lastForm)end)
    if okO then if row.offsetState.brolyOffset then log(string.format('copy height %s %+.1f cm',lastForm,row.offsetState.brolyOffset))end else log('copy height skipped: '..tostring(eO))end
    pcall(Face.applyTeeth,source);row.mats=materials;row.view=source;row.viewName=source:GetFullName();suppressOriginal(row);row.faceKey=Face.attachRenderTarget(source);row.body=options.body()
    row.bodyState={actor=owner,component=source,actorName=owner:GetFullName(),flightSkeleton=rig=='Flight',animationSkeletonName=mesh:GetSkeleton():GetFullName(),form=lastForm}
    row.body.update(row.bodyState);return
   end
   row.avatar=owner:GetWorld():SpawnActor(StaticFindObject('/Script/Engine.SkeletalMeshActor'),source:K2_GetComponentLocation(),{Pitch=0,Yaw=0,Roll=0});assert(valid(row.avatar),'avatar spawn failed')
   row.avatar:SetLifeSpan(5);row.avatar:SetActorEnableCollision(false)
   local c=row.avatar:GetPropertyValue('SkeletalMeshComponent');assert(valid(c),'avatar component missing')
   c:SetCollisionEnabled(0);c:SetAllowClothActors(false);c:SetSkeletalMesh(mesh,true)
   for i,mat in ipairs(materials)do c:SetMaterial(i-1,mat)end
   row.avatar:K2_AttachToComponent(source,FName('None'),2,2,2,false);c:SetMasterPoseComponent(source,true);c:SetVisibility(true,false)
   source:SetPropertyValue('VisibilityBasedAnimTickOption',0);source:SetVisibility(false,false)
   pcall(Face.applyTeeth,c);row.view=c;suppressOriginal(row);row.faceKey=Face.attachRenderTarget(c);row.body=options.body()
   row.bodyState={actor=owner,component=c,actorName=owner:GetFullName(),flightSkeleton=rig=='Flight',animationSkeletonName=source:GetPropertyValue('SkeletalMesh'):GetSkeleton():GetFullName(),form=lastForm}
   row.body.update(row.bodyState)
  end)
  if not ok then cleanup(row,false);log('skip '..tostring(err));return end
  log('selected '..lastForm..' follows '..owner:GetFullName()..(row.copy and' (our mesh on its Upperbody)'or''));return row
 end
 -- job 2242 COPY_DIAG: every early return for the game's copy is logged once (owner + reason)
 local copyDiag={}
 local function cdiag(owner,reason)local k=tostring(owner)..'|'..reason;if copyDiag[k]then return end;copyDiag[k]=true;local n='?';pcall(function()n=owner:GetFullName()end);log('copy '..n..': '..reason)end
 local function follow(source,owner,seen)
  local copy=isCopy(owner)
  if not valid(source)or not valid(owner)or owner:IsActorBeingDestroyed()then if copy then cdiag(owner,'skip: source / owner not valid')end;return end
  local pc=options.helpers.GetPlayerController();if not valid(pc)or source:GetWorld():GetFullName()~=pc:GetWorld():GetFullName()then if copy then cdiag(owner,'skip: other world')end;return end
  if prop(owner,'bHidden')==true then if copy then cdiag(owner,'skip: actor hidden')end;return end
  if not records[source:GetFullName()]and not source:IsVisible()and not isCopy(owner)then return end -- job 2197: a copy may already be hidden by goku_cutscene_hide
  local original=prop(source,'SkeletalMesh');if not valid(original)then if copy then cdiag(owner,'skip: Upperbody has no mesh')end;return end
  local skeleton=original:GetSkeleton();if not valid(skeleton)then if copy then cdiag(owner,'skip: no skeleton')end;return end
  local rig,mesh,materials
  if copy then -- job 2242: the copy's Upperbody is on the CC4 Head_Skeleton (ALS-compatible, neck 30.4 cm vs ALS 16.6 cm); its cutscene animation is an
   --  ALS_Mannequin_Skeleton animation, so our ALS mesh plays it with its own bone lengths. The old 'same skeleton' test always failed here.
   local ok,m,mats=pcall(options.assets,lastForm,false)
   if ok and valid(m)then rig,mesh,materials='ALS',m,mats else cdiag(owner,'skip: no ALS mesh for '..tostring(lastForm)..' '..tostring(m))end
  else
  for _,r in ipairs({'ALS','Flight'})do
   local ok,m,mats=pcall(options.assets,lastForm,r=='Flight')
   if ok and valid(m)and m:GetSkeleton():GetFullName()==skeleton:GetFullName()then rig,mesh,materials=r,m,mats;break end
  end
  end
  if not rig then return end
  local key=source:GetFullName();seen[key]=true
  local row=records[key]
  if row and not row.copy and not valid(row.avatar)then pcall(cleanup,row,false);records[key]=nil;row=nil end -- job 757: avatar expired while the tick was paused
  if row and (row.form~=lastForm or row.mesh:GetFullName()~=mesh:GetFullName())then cleanup(row,false);records[key]=nil;row=nil end
  if not row then row=create(source,owner,rig,mesh,materials);records[key]=row end
  if not row then return end
  if row.copy then -- job 2198: the game may put its look back on the copy (SetAppearance): ours again
   local cur=prop(source,'SkeletalMesh');if valid(cur)and cur:GetFullName()~=row.mesh:GetFullName()then pcall(function()source:SetSkeletalMesh(row.mesh,true);for i,mat in ipairs(row.mats or{})do source:SetMaterial(i-1,mat)end;pcall(Face.applyTeeth,source);source:SetVisibility(true,false)end)
    if not row.reapplied then row.reapplied=true;log('copy look put back by the game -> ours again on '..owner:GetFullName())end end
  else row.avatar:SetLifeSpan(5)end
  suppressOriginal(row)
  if row.copy then pcall(function()if not source:IsVisible()then source:SetVisibility(true,false)end;if prop(source,'bHiddenInGame')==true then source:SetHiddenInGame(false,false)end end) -- job 2243: ours stays shown
   if row.viewName then row.suppressed[row.viewName]=nil end end
  row.body.update(row.bodyState)
 end
 -- job 2242 PERF (avatar 724-1064 ms/min in the 13:50 scene): the binding list of a sequence is read ONCE (names, role, guid) and cached;
 --  only the role bindings are resolved (GetBoundObjects), and that every 0.25 s (tick), not every 32 ms.
 local seqCache={}
 local function bindings(seq,name)
  local c=seqCache[name];if c then return c end
  c={roles={},names={}};local movie=prop(seq,'MovieScene')
  if valid(movie)then for _,field in ipairs({'Possessables','Spawnables'})do each(prop(movie,field),function(binding)
   local n=text(binding.Name);c.names[#c.names+1]=n
   if playerRole(n)then local g=binding.Guid;if g then c.roles[#c.roles+1]={name=n,id={Guid={A=g.A,B=g.B,C=g.C,D=g.D},SequenceID=0,ResolveParentIndex=-1}}end end
  end)end end
  seqCache[name]=c;return c
 end
 local roleDiag={}
 local function boundRoles(player,seen)
  local seq=player:GetSequence();if not valid(seq)then return false end
  local name=seq:GetFullName()
  if playingNow then playingNow[#playingNow+1]=name end -- job 2192
  local c=bindings(seq,name)
  if not loggedSequences[name]then loggedSequences[name]=true;local rn={};for _,r in ipairs(c.roles)do rn[#rn+1]=r.name end;log('sequence '..name..' bindings='..table.concat(c.names,',')..' roles='..table.concat(rn,','))end
  local found=false
  for _,r in ipairs(c.roles)do
   local n,comp=0,nil
   each(player:GetBoundObjects(r.id),function(obj)n=n+1;local cc,a,via=component(obj);if valid(cc)and valid(a)then comp=cc;found=true
    local an=fullName(a) -- job 2590 STAND_IN: a player role whose body is a CC4 Upperbody is the game's stand-in of the hero, whatever its class
    if an and via=='Upperbody'and not M.roleCopies[an]then M.roleCopies[an]=true;log('STAND_IN '..r.name..' in '..(name:match('([^/.]+)$')or name)..': '..(an:match('^(%S+)')or'?')..' '..(an:match('([^.:]+)$')or an)..(M.copyClass(an)and' (known class)'or' (new class, by role)')..' -> our hero goes on its Upperbody')end
    follow(cc,a,seen)end end)
   local k=name..'|'..r.name..'|'..n..'|'..tostring(comp~=nil)
   if not roleDiag[k]then roleDiag[k]=true;log(string.format('role %s in %s: bound=%d component=%s',r.name,name:match('([^/.]+)$')or name,n,comp and(comp:GetFullName():match('([^%.]+)$')or'?')or'none'))end
  end
  return found
 end
 local api={}
 function api.sync(state)if state then lastState=state;lastForm=state.form or lastForm;if type(state.actorName)=='string'then M.heroName=state.actorName end end end -- job 2192: heroName
 function api.active()return active end
 function api.stop()clear(false)end
 local function tick()
  if options.enabled and not options.enabled()then if active then clear(false)end;return end
  local pc=options.helpers.GetPlayerController();if not valid(pc)then clear(false);return end
  if options.customCamera()then if active then clear(false)end;return end
  local pawn=pc:K2_GetPawn();local view=pc:GetViewTarget()
  local hint=prop(pc,'bCinematicMode')==true or valid(pawn)and valid(view)and pawn:GetFullName()~=view:GetFullName()and pc:IsMoveInputIgnored()
  if os.clock()>=nextScan then
   nextScan=os.clock()+(hint and .5 or 2)
   local fresh={};for _,p in pairs(FindAllOf('LevelSequencePlayer')or {})do if valid(p)then fresh[p:GetFullName()]=p end end;players=fresh -- job 1481 PERF: rebuilt each scan (it kept every player ever seen, by two keys)
  end
  local seen={};local relevant=hint;local pw=pc:GetWorld():GetFullName()
  local bindPass=os.clock()>=bindAt or os.clock()<bindAt-1;if bindPass then bindAt=os.clock()+.25;playingNow={}end -- job 2242 PERF
  if not bindPass then for key,row in pairs(records)do if row.fromSeq then seen[key]=true end end;relevant=relevant or lastRelevant end
  if bindPass then for k,p in pairs(players)do
   if not valid(p)then players[k]=nil
   elseif(p:IsPlaying()or p:IsPaused())and valid(p:GetWorld())and p:GetWorld():GetFullName()==pw then -- job 1481 PERF: playing first, the world name once
    local ok,found=pcall(boundRoles,p,seen);if ok and found then relevant=true end
   end
  end
  for key in pairs(seen)do if records[key]then records[key].fromSeq=true end end;lastRelevant=relevant end
  local function copyRow()for _,r in pairs(records)do if r.copy and valid(r.owner)then return r end end end -- job 2590 ONE_HERO
  local function origParts()local o={};for _,r in pairs(records)do if not r.copy then local sp=valid(r.source)and fullName(r.source);if sp and r.visible~=nil then o[sp]={visible=r.visible}end;for k,part in pairs(r.suppressed or{})do o[k]={visible=part.visible,hidden=part.hidden}end end end;return o end
  do local cr=copyRow();if cr then if bindPass or next(heroHide.actors)==nil then hideHeroes(pc,pawn,cr,origParts())end elseif heroHide.count>0 or next(heroHide.actors)then restoreHeroes('no stand-in')end end
  if hint and valid(pawn)and not pawn:IsActorBeingDestroyed()and not heroHide.actors[pawn:GetFullName()]then local c,a=component(pawn);if valid(c)then follow(c,a,seen)end end -- job 2590: a pawn hidden for a stand-in gets no avatar
  if bindPass then M.playing=playingNow;M.playingAt=os.clock();playingNow=nil end -- job 2192 CUTSCENE_HIDE: names of the playing sequences (strings only)
  local again=false;for key,row in pairs(records)do if not seen[key]then cleanup(row,false);records[key]=nil;if row.ownerName and heroHide.actors[row.ownerName]then again=true end end end
  if again then local cr=copyRow();if cr then hideHeroes(pc,pawn,cr,origParts())end end -- job 2590: an old avatar row of the hidden pawn gave its visibility back
  do local fo={};for _,r in pairs(records)do if r.ownerName then fo[r.ownerName]=true end end;M.followed=fo end -- job 2192: actors our avatar took over
  active=relevant and next(records)~=nil
 end
 function api.start()
  if started then return end;started=true
  -- job 1534 NOTIFY_THREAD: no NotifyOnNewObject (async loading thread + a tostring C call in the callback); the FindAllOf refresh in tick (0.5 / 2 s) finds the players
  Travel.listen(function()clear(true);lastState=nil end)
  pcall(function()require('goku_cutscene_hide').start(options.helpers,options.log)end) -- job 2192 CUTSCENE_HIDE
  local idleAt=0 -- job 2243 PERF: nothing followed -> the tick runs every 0.25 s, not every 32 ms (a scene still starts within 0.25 s)
  Travel.loop(32,function()if os.clock()<retryAt then return end;if next(records)==nil and not active then local now=os.clock();if now<idleAt and now>=idleAt-1 then return end;idleAt=now+.25 end;local ok,e=pcall(tick);if not ok then clear(false);retryAt=os.clock()+1;if lastError~=tostring(e)then lastError=tostring(e);log('safe exit '..lastError)end end end)
 end
 return api
end
return M
