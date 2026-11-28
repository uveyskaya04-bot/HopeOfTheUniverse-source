-- Claude 2026-11-22 job 2280 SKILL_SPAWN (user 15:05 screenshot: SSJ Goku, ALTERNATIF bare body, flight pawn in a hover / jump pose,
--  native special move SpecialMove_007 (UE4SS.log 15:03:57): the beam starts ~10 m ahead and below the hands; 've hala cogu skiller yanlis
--  yerden cikiyor'). Our own beams (Kamehameha engine, special beams, finisher) already read the VISIBLE hands (job 1281 goku_visible_body),
--  but the GAME's skills (ALS SpawnRayBeam / ki blasts / flight special moves) read sockets of HIDDEN components: the parked ALS mannequin
--  (PlayerReference) Mesh, which goku_skill_origins only frame-aligns (frameOnly: its own pose + Goku size), TransformBody, handRSocket /
--  rightHandSocket / ArrowSocket, or the parked ALS actor itself (the walking pawn stays parked while the flight pawn is played). The
--  never-installed job 1531 SKILL_SPAWN_FIX handled only the socket case for spawned actors; this module (called from goku_skill_origins.bind
--  with the same mesh / owner / visible actor) does it for every player skill spawn:
--   * GameplayStatics:FinishSpawningActor (post): a non-pawn actor of a player skill (Instigator / Owner = the player, or no owner and a
--     skill-like class) that spawned closer to a hidden reference point than to the visible body is moved by (visible twin - hidden point):
--     hidden sockets -> the same hand / head of the visible body, the parked ALS actor -> the controlled pawn. Velocity / rotation unchanged.
--     Fallback: a player beam / blast / ray / wave class spawned FAR_ACTOR+ from every visible point with no hidden match goes to the hands.
--   * NiagaraFunctionLibrary:SpawnSystemAtLocation / GameplayStatics:SpawnEmitterAtLocation (post, player world context): same rule on the
--     returned component (no fallback: impacts at the target are legal far away; impact / explosion assets are never touched).
--   * SpawnSystemAttached / SpawnEmitterAttached (post): an effect attached to a hand / head / arrow socket of a hidden player component whose
--     socket is off the visible one is re-attached to the visible body (same or twin socket, its relative offset kept).
--  Logs: SKILL_SPAWN (first LOGS lines: kind, class / asset, reference, distances, offset, moved / ok / log), SKILL_SPAWN 30 s summary,
--  SKILL_ORIGIN_PROBE (max one per 20 s at a player skill spawn: every hidden reference vs its visible twin, in cm).
--  Mods/GokuVisualPreview/skill_spawn_fix.txt: on (default) | log (measure only, nothing moved) | off.
-- Claude 2026-11-22 job 2286 SOCKET_COPY (user 18:59 Rapid Volley + 19:00 'oyunun normal karakteri sorun yok, Goku'ya gecince sorun'): ROOT
--  CAUSE - the game's blueprints read NATIVE sockets (handRSocket, handLSocket, ArrowSocket, BeamSocket ...) on the pawn's Mesh; with our
--  hero that Mesh renders OUR skeletal mesh asset, which shares the native skeleton (bones) but has no such sockets, so
--  GetSocketLocation answered the mesh origin = the FEET (ProjectileMulti 'ok' at d=100 from the actor centre = the feet: the volley
--  started on the ground, hit it 3 m ahead (sparks + rocks), charge balls at the feet). Fix at the source: every native socket of the
--  native mesh (read from the TransformBody carrier's mesh: name, bone, relative location / rotation / scale) that our hero asset lacks is
--  ADDED to our asset once (USkeletalMesh.AddSocket); the game then finds the socket on our hero exactly where it would be on its own body
--  (same bone, same offset) - ground and flight, every hero / form / costume asset. Log SOCKET_COPY <asset>: n added (names) verified=n.
--  Kept as fallbacks: 2283-2285 re-attach / FEET rules, plus SKILL_HAND: a player projectile spawned at our mesh origin (<= ORIGIN_NEAR cm)
--  goes to the native hand socket on our pose (if a copy ever fails). Mods/GokuVisualPreview/skill_spawn_fix.txt off = nothing copied.
-- Claude 2026-11-22 job 2285 SOCKET_SAFE + FEET (user 18:16 video: the charge ball still at Goku's FEET in flight; log 18:13:54: the 2283
--  scan also re-attached the ALS pawn's HeadShotCollision, FP_Camera, DLWE foot interaction, KiBlastSpawn and our back holster holder):
--  * only effects (Niagara / Cascade, not our own /Game/Goku assets, no aura / trail) and named skill points (KiBlastSpawn,
--    HandLocationBeam, BEAMLOC, AttachBeam, ArrowSpawn, KodFire ...) are ever re-attached; collisions, cameras, interaction, audio,
--    holsters (goku_own_parts) and every mesh part of our pawns stay where the game put them;
--  * whatever we re-attached goes back to its own parent / socket when the hero, pawn (takeoff / landing) or world changes;
--  * the posed carriers are read fresh (the first scan after a bind used a list cached before the carriers were posed -> visible.X);
--  * FEET rule: an energy / charge / ki / orb / spark effect of the player that sits within FEET_NEAR cm of the mesh origin (= the feet)
--    because it hangs on no socket or on one nobody has -> the native hand socket on our pose (hand_r, hand_l for left names);
--  * SKILL_FX_DUMP: at each charge start (PowerUp?, max once per 20 s) one line with every effect of both pawns: parent.socket, cm to
--    our right hand / to the feet - so the next log names the exact component if one is still wrong.
-- Claude 2026-11-22 job 2284 SOCKET_ALL_HEROES (user 17:38 'ayaktaki sarj Trunks'a ozel degil'): 2283's rule was already per mesh (any
--  hero / form / alt body / wardrobe body, ground + flight), but parts re-attached by the game's own blueprint at charge start (K2_AttachTo-
--  Component) waited up to 1 s for the scan and charge-ball ACTORS whose root is a mesh were skipped. Now: SceneComponent / Actor
--  K2_AttachToComponent post hooks fix it in the same frame, the scan runs every 0.25 s, and only OUR pawn's own mesh parts (body, hair,
--  weapons) are skipped - a skill actor's root (orb mesh) attached to a missing socket is moved too.
-- Claude 2026-11-22 job 2283 NATIVE_SOCKETS (user 17:28 Trunks screenshot: a skill's charge ball at his FEET; 'bizim belirledigimiz yerlere
--  yerlestirmekten ziyade oyunda normalde nereden atmasi / sarj almasi gerekiyorsa orijinal yerlerine aktar'). Every skill now uses the GAME's
--  own socket, carried onto our hero: the TransformBody of the flight pawn / ALS owner is master-posed to the visible hero (goku_skill_origins),
--  so its native sockets (handRSocket, ArrowSocket, hand_r ...) ARE the original places on our pose. (a) spawns already at such a native
--  socket are left alone (2280 had moved handRSocket shots 55 cm to our bare hand_r); (b) hidden sockets of the frame-only ALS Mesh map to
--  the same socket of that posed carrier (else our mesh's same-named socket; no socket -> nothing moved); (c) an effect / scene part attached
--  to a socket OUR mesh does not have (it rendered at the mesh origin = the feet) is re-attached to the same native socket of the posed
--  carrier, its offset kept - at spawn (SpawnSystemAttached hook) and for parts already attached (scan every 1 s); restored on clear();
--  (d) the 'hands midpoint' fallback of 2280 is gone. Log: SKILL_SOCKET <part> native <socket> -> <carrier>.<socket>.
-- Claude 2026-11-22 job 2281 SKILL_FOLLOW (user 15:33 'hala bozuk', SpecialMove_007 = ProjectileBeamBlast_C (NiagaraStart sparks, Niagara ray,
--  NiagaraEnd ball, BeamEnd)): a held beam can be put back on the hidden hand by its owner every tick, so an actor moved at spawn is now
--  FOLLOWED for FOLLOW_MAX s (16 ms game-thread loop): whenever it is closer to its hidden reference again than to the visible twin it is
--  moved by the same (visible - hidden) offset (log SKILL_FOLLOW once per actor + the 30 s summary 'refollowed').
local M={FOLLOW_MAX=20,follow={},NEAR_SOCKET=170,NEAR_ACTOR=450,OFF=35,RANGE=6000,FAR_ACTOR=250,FAR_MAX=2500,LOGS=60,PROBE_EVERY=20,SUMMARY_EVERY=30,
 FILE='Mods/GokuVisualPreview/skill_spawn_fix.txt',mode='on',cur=nil,hooked=false,stats={seen=0,moved=0,ok=0,logonly=0,reattached=0}}
M.SOCKETS={'hand_r','hand_l','head','handRSocket','handLSocket','rightHandSocket','leftHandSocket','RightHandSocket','LeftHandSocket',
 'hand_rSocket','hand_lSocket','ArrowSocket','Muzzle','muzzle','MuzzleSocket'}
M.SKILL_CLASS={'projectile','beam','blast','ki','energy','wave','ball','laser','ray','bullet','spell','skill','attack','kame','special','orb','disc'}
M.BEAM_CLASS={'beam','blast','ray','wave','kame','laser'}
M.NEVER={'impact','explosion','explo','detonat','boom','crater','debris','decal','smoke','dust','nuke','shockwave','ns_hit','_hit','hit_','hitfx','scorch','damage','sound','camera'}
local function object(o)
 local kind=type(o);if kind~='userdata'and kind~='table'then return end
 local ok,t=pcall(function()return o:type()end)
 if ok and(t=='RemoteUnrealParam'or t=='LocalUnrealParam')then local g,v=pcall(function()return o:get()end);if not g then return end;o=v;ok,t=pcall(function()return o:type()end)end
 if ok and t=='FWeakObjectPtr'then local g,v=pcall(function()return o:Get()end);if not g then return end;o=v end
 if not o then return end
 local good,alive=pcall(function()return o:IsValid()end);if good and alive==true then return o end
end
M.object=object
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
-- CLAUDE 2561 LOAD_LIGHT (user 24.11 12:50 / 13:12 'yuku hafiflet'; UE4SS.log 12:42-13:06 PERF 'goku_skill_follow 3332-3712 ms / ~2450' +
--  'hook goku_skill_spawn_fix:SpawnEmitterAttached 534-611 ms / 7200' + 'K2_AttachToComponent 418-472 ms / 1850' per 60 s): one scan / hook
--  call is a ROUND; inside it the full name of the same Lua handle is read once (roundNames) and the asset of the same component once
--  (roundOwn): the scan asked GetFullName of the same child, parent and mesh 3-4 times and the asset twice. Nothing changes a name inside
--  one round. Outside a round (bind / set) every call reads fresh as before.
local roundNames,roundOwn=nil,nil
local function name(o)local rn=roundNames;if rn and o~=nil then local c=rn[o];if c~=nil then return c end end;local v=object(o);local r='';if v then local ok,n=pcall(function()return v:GetFullName()end);r=ok and n or''end;if rn and o~=nil then rn[o]=r end;return r end
local function rawAddr(o)if o==nil then return nil end;local ok,a=pcall(function()return o:GetAddress()end);if ok and a~=nil then return tostring(a)end end -- CLAUDE 2561: o is already a valid object
local function addr(o)local v=object(o);if not v then return nil end;local ok,a=pcall(function()return v:GetAddress()end);if ok then return a end end
local function vec(v)if v and tonumber(v.X)and tonumber(v.Y)and tonumber(v.Z)then return{X=v.X,Y=v.Y,Z=v.Z}end end
local function dist(a,b)local x,y,z=a.X-b.X,a.Y-b.Y,a.Z-b.Z;return math.sqrt(x*x+y*y+z*z)end
local function sock(c,s)local ok,v=pcall(function()return c:GetSocketLocation(FName(s))end);if ok then return vec(v)end end
local hasCache={}
-- CLAUDE 2432 SPAWNFIX_PERF (UE4SS.log 23.11 01:36-01:39 PERF 'goku_skill_follow 833 / 1439 / 1603 ms' per 60 s = the 0.25 s socket scan of
--  this 16 ms loop; the follow part itself returns at once without a followed projectile): has() built its cache key from two GetFullName
--  + one GetPropertyValue on EVERY call (15 sockets x every carrier per collect); the key prefix of a component is now made once per collect
--  round (reset in M.collect), and the scan takes a child's class from the first word of its GetFullName (was GetClass + GetFName + ToString,
--  and movable / the log text asked GetFullName again). Same answers, same order, same moves.
local hasKey={}
local function has(c,s)
 local pre=hasKey[c];if not pre then pre=name(c)..'|'..name(prop(c,'SkeletalMesh'))..'|';hasKey[c]=pre end -- CLAUDE 2432
 local key=pre..s
 local v=hasCache[key];if v~=nil then return v end
 local ok,r=pcall(function()return c:DoesSocketExist(FName(s))end);v=ok and r==true;hasCache[key]=v;return v
end
local function lower(s)return tostring(s or''):lower()end
local function anyOf(s,list)s=lower(s);for _,w in ipairs(list)do if s:find(w,1,true)then return true end end;return false end
-- short asset / class name ('NS_Beam', 'ProjectileBeamBlast_C')
local function short(s)s=tostring(s or'');return s:match('([^%./:]+)$')or s end
function M.twinSocket(s)
 local l=lower(s)
 if l=='head'then return'head'end
 if l:find('left',1,true)or l:match('^hand_l')or l=='handlsocket'then return'hand_l'end
 return'hand_r'
end
local logs=0
local function log(t)print('[GokuVisualPreview] '..t..'\n')end
local function slog(t)if logs<M.LOGS then logs=logs+1;log(t)end end
M.log=log
local fileAt=-1e9
local function readMode()
 local now=os.clock();if now-fileAt<2 and now>=fileAt then return M.mode end;fileAt=now
 local f=io.open(M.FILE,'r');local v=f and f:read('*l');if f then f:close()end
 v=lower(v):match('^%s*(%a+)')
 M.mode=(v=='off'or v=='log')and v or'on';return M.mode
end
M.readMode=readMode
-- called by goku_skill_origins.bind (120 ms loop, game thread); nil = no hero
function M.set(mesh,owner,visible)
 if not object(mesh)or not object(visible)then M.cur=nil;return end
 local c=M.cur
 if not(c and c.meshName==name(mesh)and c.ownerName==name(owner)and c.visibleName==name(visible))then
  if c then pcall(M.restoreMoved)end -- job 2285: hero / pawn changed (takeoff, landing, new hero): our re-attachments go back first
  M.cur={mesh=mesh,owner=object(owner)or visible,visible=visible,meshName=name(mesh),ownerName=name(owner),visibleName=name(visible)}
  M.cur.addrs={[tostring(addr(visible))]=true};if object(owner)then M.cur.addrs[tostring(addr(owner))]=true end
 end
 M.refs=nil -- job 2285: bind() just (re)posed the carriers: never reuse a list read before that
 if not M.hooked then M.hook()end
end
function M.clear()pcall(M.restoreMoved);M.cur=nil;M.refsAt=nil;M.refs=nil end -- job 2283: re-attached parts back
-- reference points of the current hero, cached for one frame-ish (50 ms)
function M.collect(force)
 local c=M.cur;if not c then return end
 local now=os.clock()
 if not force and M.refs and M.refsAt and now-M.refsAt<.05 and now>=M.refsAt then return M.refs end
 local mesh,pawn,ref=object(c.mesh),object(c.visible),object(c.owner)
 if not mesh or not pawn then M.cur=nil;return end
 hasKey={} -- CLAUDE 2432: fresh component keys for this round (a mesh swapped on the same component is seen)
 local R={mesh=mesh,pawn=pawn,ref=ref,visible={},hidden={},comps={},addrs={},poses={},native={},compAddr={}}
 R.meshAddr=rawAddr(mesh) -- CLAUDE 2561: the hooks compare a parent by address (was two GetFullName per call); compAddr mirrors R.comps
 for _,s in ipairs({'hand_r','hand_l','head'})do if has(mesh,s)then R.visible[s]=sock(mesh,s)end end
 local okP,P=pcall(function()return pawn:K2_GetActorLocation()end);R.pawnLoc=okP and vec(P)or nil
 if not R.visible.hand_r and not R.pawnLoc then return end
 R.addrs[tostring(addr(pawn))]=true
 local actors={{a=pawn,label='pawn'}}
 if ref and name(ref)~=name(pawn)then actors[#actors+1]={a=ref,label='owner'};R.addrs[tostring(addr(ref))]=true end
 local meshName=name(mesh)
 -- job 2283: carriers master-posed to the visible hero = the native skeleton on our pose (their sockets are the original places)
 local frame={}
 for _,e in ipairs(actors)do
  for _,field in ipairs({'TransformBody','Mesh'})do
   local comp=object(prop(e.a,field))
   if comp and name(comp)~=meshName then
    local lead=object(prop(comp,'MasterPoseComponent'))or object(prop(comp,'LeaderPoseComponent'))
    if lead and name(lead)==meshName then R.poses[#R.poses+1]={c=comp,label=e.label..'.'..field}
    else frame[#frame+1]={c=comp,label=e.label..'.'..field}end
   end
  end
 end
 for _,pc in ipairs(R.poses)do do local e={c=pc.c,label=pc.label,pose=true};R.comps[name(pc.c)]=e;local ca=rawAddr(pc.c);if ca then R.compAddr[ca]=e end end -- CLAUDE 2561
  for _,s in ipairs(M.SOCKETS)do if R.native[s]==nil and has(pc.c,s)then R.native[s]=sock(pc.c,s);R.nativeBy=R.nativeBy or{};R.nativeBy[s]=pc end end end
 for _,f in ipairs(frame)do
  do local e={c=f.c,label=f.label};R.comps[name(f.c)]=e;local ca=rawAddr(f.c);if ca then R.compAddr[ca]=e end end -- CLAUDE 2561
  for _,s in ipairs(M.SOCKETS)do if has(f.c,s)then
   local p=sock(f.c,s);local t=R.native[s]or(has(mesh,s)and(R.visible[s]or sock(mesh,s)))or nil -- job 2283: the SAME socket, never another one
   if p and t then R.hidden[#R.hidden+1]={p=p,t=t,label=f.label..'.'..s,near=M.NEAR_SOCKET,socket=s,comp=f.c,to=R.native[s]and(R.nativeBy[s].label..'.'..s)or('visible.'..s)}end
  end end
 end
 if ref and name(ref)~=name(pawn)and R.pawnLoc then
  local okR,Q=pcall(function()return ref:K2_GetActorLocation()end);Q=okR and vec(Q)or nil
  if Q then R.refLoc=Q;R.hidden[#R.hidden+1]={p=Q,t=R.pawnLoc,label='owner.actor',near=M.NEAR_ACTOR,actorRef=true,to='pawn.actor'}end
 end
 M.refs=R;M.refsAt=now
 if #R.poses>0 then pcall(M.copySockets,R)end -- job 2286
 return R
end
-- job 2286 SOCKET_COPY: the native sockets our hero asset lacks are added to it (once per asset)
M.copied={};M.ORIGIN_NEAR=45
local function fname(v)if type(v)=='string'then return v end;local ok,x=pcall(function()return v:ToString()end);return ok and type(x)=='string'and x or'None'end
function M.copySockets(R)
 if readMode()=='off'then return end
 local ours=object(prop(R.mesh,'SkeletalMesh'));if not ours then return end
 local key=name(ours);if M.copied[key]~=nil then return end
 if M.noAddSocket then M.copied[key]=true;return end -- CLAUDE 2436 SOCKET_COPY_ONCE: AddSocket not callable here -> no new socket objects / cache resets per mesh
 local native;for _,pc in ipairs(R.poses)do local m=object(prop(pc.c,'SkeletalMesh'));if m and name(m)~=key then native=m;break end end
 if not native then return end
 M.copied[key]=false
 local cls=StaticFindObject('/Script/Engine.SkeletalMeshSocket');if not object(cls)then log('SOCKET_COPY no SkeletalMeshSocket class');return end
 local n=0;pcall(function()n=native:NumSockets()end)
 local added,ok,fail={},0,{}
 for i=0,(tonumber(n)or 0)-1 do
  local src;pcall(function()src=object(native:GetSocketByIndex(i))end)
  if src then
   local sn=fname(prop(src,'SocketName'));local bn=fname(prop(src,'BoneName'))
   if sn~='None'and not has(R.mesh,sn)and has(R.mesh,bn)then
    local okC,e=pcall(function()
     local sock=StaticConstructObject(cls,ours)
     sock:SetPropertyValue('SocketName',FName(sn));sock:SetPropertyValue('BoneName',FName(bn))
     local l,r,sc=prop(src,'RelativeLocation'),prop(src,'RelativeRotation'),prop(src,'RelativeScale')
     if l then sock:SetPropertyValue('RelativeLocation',{X=l.X,Y=l.Y,Z=l.Z})end
     if r then sock:SetPropertyValue('RelativeRotation',{Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll})end
     if sc then sock:SetPropertyValue('RelativeScale',{X=sc.X,Y=sc.Y,Z=sc.Z})end
     ours:AddSocket(sock,false)
    end)
    if okC then hasCache={}end -- the answers for this asset change now (CLAUDE 2436: only when AddSocket really ran)
    if okC and has(R.mesh,sn)then ok=ok+1;added[#added+1]=sn..'@'..bn else fail[#fail+1]=sn..(okC and''or(' '..tostring(e):sub(1,80)))end
    if not okC and tostring(e):find('attempt to call',1,true)then M.noAddSocket=true;break end -- CLAUDE 2436: detected once for the session
   end
  end
 end
 M.copied[key]=true;M.refs=nil
 log(string.format('SOCKET_COPY %s: %d native socket(s) added from %s%s%s',short(key),ok,short(name(native)),#added>0 and(' ('..table.concat(added,', ')..')')or'',#fail>0 and(' FAILED: '..table.concat(fail,'; '))or''))
 if M.noAddSocket and not M.noAddLogged then M.noAddLogged=true;log('SOCKET_COPY off for this session (job 2436): SkeletalMesh AddSocket is not callable in this UE4SS - skills keep using the native sockets of the posed carrier (SKILL_SOCKET / SKILL_HAND rules)')end
end
-- job 2283: the carrier (posed native skeleton) that has socket s
function M.poseFor(R,s)for _,pc in ipairs(R.poses or{})do if has(pc.c,s)then return pc end end end
-- decision for one world point p; kind = 'actor' | 'fx'; beamClass = fallback allowed
function M.decide(R,p,kind,beamClass)
 local dv=math.huge;for _,v in pairs(R.visible)do dv=math.min(dv,dist(p,v))end
 for _,v in pairs(R.native or{})do dv=math.min(dv,dist(p,v))end -- job 2283: a native socket on our pose is an original place
 local dp=R.pawnLoc and dist(p,R.pawnLoc)or math.huge
 local best
 for _,h in ipairs(R.hidden)do
  local d=dist(p,h.p)
  if d<=h.near and(not best or d<best.d)then best={d=d,h=h}end
 end
 if best then
  local own=best.h.actorRef and dp or dv
  local off=dist(best.h.p,best.h.t)
  if best.d<own and off>M.OFF then
   return{move=true,d=best.d,dv=dv,off=off,label=best.h.label,to=best.h.to,delta={X=best.h.t.X-best.h.p.X,Y=best.h.t.Y-best.h.p.Y,Z=best.h.t.Z-best.h.p.Z}}
  end
  return{move=false,d=best.d,dv=dv,off=off,label=best.h.label}
 end
 return{move=false,d=-1,dv=dv,off=0,label='none'} -- job 2283: no 'hands midpoint' fallback any more
end
local probeAt=-1e9
function M.probe(R,why)
 local now=os.clock();if now-probeAt<M.PROBE_EVERY and now>=probeAt then return end;probeAt=now
 local parts={}
 for _,h in ipairs(R.hidden)do if h.actorRef or h.socket=='hand_r'or h.socket=='head'or not h.socket:find('^hand_')then
  parts[#parts+1]=string.format('%s %.0f',h.label,dist(h.p,h.t))end end
 log(string.format('SKILL_ORIGIN_PROBE (%s) visible=%s hidden->visible cm: %s',why,short(name(prop(R.mesh,'SkeletalMesh'))),#parts>0 and table.concat(parts,', ')or'none'))
end
local function fmt(r)return string.format('ref %s d=%.0f visible=%.0f off=%.0f',r.label,r.d,r.dv==math.huge and -1 or r.dv,r.off)end
-- the player-skill check for spawned actors
function M.playerActor(R,a)
 local okp,isPawn=pcall(function()return a:IsA(StaticFindObject('/Script/Engine.Pawn'))end);if okp and isPawn then return false end
 local cls='';pcall(function()cls=a:GetClass():GetFullName()end)
 if anyOf(short(cls),M.NEVER)then return false,cls end
 local inst,own=object(prop(a,'Instigator')),nil;pcall(function()own=object(a:GetOwner())end)
 if inst then return R.addrs[tostring(addr(inst))]==true,cls end
 if own then return R.addrs[tostring(addr(own))]==true,cls end
 return anyOf(cls,M.SKILL_CLASS)or cls:find('/AdvancedLocomotionV3/Projectile/',1,true)~=nil or cls:find('/SuperheroFlight/',1,true)~=nil,cls
end
function M.onActor(a)
 a=object(a);if not a or not M.cur or readMode()=='off'then return end
 local mine,cls=M.playerActor(M.cur,a);if not mine then return end -- cheap checks first (every actor of the world passes here)
 local R=M.collect();if not R then return end
 local okl,p=pcall(function()return a:K2_GetActorLocation()end);p=okl and vec(p)or nil;if not p or not R.pawnLoc then return end
 if dist(p,R.pawnLoc)>M.RANGE then return end
 M.stats.seen=M.stats.seen+1;M.probe(R,'actor '..short(cls))
 local r=M.decide(R,p,'actor',anyOf(short(cls),M.BEAM_CLASS))
 -- job 2286 SKILL_HAND: spawned at our mesh origin (a native socket our asset still lacks) -> the native hand socket on our pose
 if not r.move then local okO,o=pcall(function()return R.mesh:K2_GetComponentLocation()end);o=okO and vec(o)or nil
  if o and dist(p,o)<=M.ORIGIN_NEAR then
   local best,bs;for _,sn in ipairs({'handRSocket','hand_r'})do local q=R.native and R.native[sn]or R.visible[sn];if q and not best then best,bs=q,sn end end -- the game's shooting socket first
   if best then r={move=true,d=dist(p,o),dv=r.dv,off=dist(p,best),label='mesh.origin',to='native.'..bs,delta={X=best.X-p.X,Y=best.Y-p.Y,Z=best.Z-p.Z}}end
  end
 end
 if not r.move then M.stats.ok=M.stats.ok+1;slog('SKILL_SPAWN actor '..short(cls)..' ok ('..fmt(r)..')');return r end
 if M.mode=='log'then M.stats.logonly=M.stats.logonly+1;slog('SKILL_SPAWN actor '..short(cls)..' WOULD MOVE ('..fmt(r)..') [log mode]');return r end
 local moved=pcall(function()a:K2_SetActorLocation({X=p.X+r.delta.X,Y=p.Y+r.delta.Y,Z=p.Z+r.delta.Z},false,{},true)end)
 if moved then M.stats.moved=M.stats.moved+1 end
 if moved and r.label~='fallback.hands'and r.label~='mesh.origin'then M.follow[#M.follow+1]={a=a,label=r.label,t0=os.clock(),cls=short(cls)};if #M.follow>16 then table.remove(M.follow,1)end end -- job 2281
 slog(string.format('SKILL_SPAWN actor %s %s (%s -> %s) offset (%.0f, %.0f, %.0f)',short(cls),moved and'moved to the native socket on our pose'or'MOVE FAILED',fmt(r),tostring(r.to),r.delta.X,r.delta.Y,r.delta.Z))
 r.moved=moved;return r
end
function M.onFx(comp,context,niagara)
 comp=object(comp);if not comp or not M.cur or not M.cur.addrs[tostring(addr(context))]or readMode()=='off'then return end
 local R=M.collect();if not R then return end
 local asset='';pcall(function()asset=name(niagara and comp:GetAsset()or prop(comp,'Template'))end)
 if anyOf(short(asset),M.NEVER)then return end
 local okl,p=pcall(function()return comp:K2_GetComponentLocation()end);p=okl and vec(p)or nil;if not p or not R.pawnLoc then return end
 if dist(p,R.pawnLoc)>M.RANGE then return end
 M.stats.seen=M.stats.seen+1
 local r=M.decide(R,p,'fx',false)
 if r.label=='none'then return r end
 M.probe(R,'fx '..short(asset))
 if not r.move then M.stats.ok=M.stats.ok+1;slog('SKILL_SPAWN fx '..short(asset)..' ok ('..fmt(r)..')');return r end
 if M.mode=='log'then M.stats.logonly=M.stats.logonly+1;slog('SKILL_SPAWN fx '..short(asset)..' WOULD MOVE ('..fmt(r)..') [log mode]');return r end
 local moved=pcall(function()comp:K2_SetWorldLocation({X=p.X+r.delta.X,Y=p.Y+r.delta.Y,Z=p.Z+r.delta.Z},false,{},true)end)
 if moved then M.stats.moved=M.stats.moved+1 end
 slog(string.format('SKILL_SPAWN fx %s %s (%s)',short(asset),moved and'moved to the visible body'or'MOVE FAILED',fmt(r)))
 r.moved=moved;return r
end
local function sockName(socket)if type(socket)=='string'then return socket end;local ok,v=pcall(function()return socket:ToString()end);return ok and type(v)=='string'and v or'None'end
M.moved={} -- job 2283: parts re-attached by us {c, parent, socket} (restored by clear)
-- job 2283: target for a part attached to (parent, s): the same native socket on the posed carrier
function M.target(R,parent,s)
 if s=='None'or s==''then return end
 local pn=name(parent)
 if pn==name(R.mesh)then if has(R.mesh,s)then return end;local pc=M.poseFor(R,s);if pc then return pc.c,s,pc.label,'our mesh has no '..s end;return nil,nil,nil,'missing' end
 local e=R.comps[pn];if not e or e.pose then return end
 local pc=M.poseFor(R,s);if pc then return pc.c,s,pc.label,e.label..' (own pose)'end
 if has(R.mesh,s)then return R.mesh,s,'visible',e.label..' (own pose)'end
end
function M.reattach(R,comp,parent,s,what)
 local tc,ts,tl,why=M.target(R,parent,s)
 if not tc then if why=='missing'and not M.missingLogged[s]then M.missingLogged[s]=true;slog('SKILL_SOCKET '..what..': native socket '..s..' exists neither on our mesh nor on the native carriers - left as is')end;return end
 if M.mode=='log'then M.stats.logonly=M.stats.logonly+1;slog(string.format('SKILL_SOCKET %s native %s (%s) WOULD go to %s.%s [log mode]',what,s,why,tl,ts));return{move=true}end
 local wasBusy=M.busy;M.busy=true;local ok=pcall(function()comp:K2_AttachToComponent(tc,FName(ts),0,0,0,false)end);M.busy=wasBusy -- job 2284: our own attach does not re-enter
 if ok then M.stats.reattached=M.stats.reattached+1;M.moved[#M.moved+1]={c=comp,parent=parent,socket=s};if #M.moved>64 then table.remove(M.moved,1)end end
 slog(string.format('SKILL_SOCKET %s native %s (%s) -> %s.%s %s',what,s,why,tl,ts,ok and'(native socket on our pose)'or'RE-ATTACH FAILED'))
 return{move=true,moved=ok}
end
M.missingLogged={}
function M.onAttached(comp,parent,socket,niagara)
 comp=object(comp);parent=object(parent);if not comp or not parent or readMode()=='off'then return end
 local R=M.collect();if not R then return end
 -- CLAUDE 2561: parent compared by address with this round's mesh / carriers (same objects as the old full-name test; no address -> old test);
 --  the socket name is read after it (pure), the asset once (M.ownAsset gives the same name the old second read gave)
 do local pa=R.meshAddr and rawAddr(parent);if pa then if pa~=R.meshAddr and not R.compAddr[pa]then return end
  else local pn=name(parent);if pn~=name(R.mesh)and not R.comps[pn]then return end end end
 local s=sockName(socket)
 M.dropScan(comp)
 local own,asset=M.ownAsset(comp,niagara and'NiagaraComponent'or'ParticleSystemComponent')
 M.stats.seen=M.stats.seen+1;M.probe(R,'attached '..short(asset))
 if own then return{move=false}end -- job 2285: our own effects are placed by us
 if M.feet(R,comp,parent,s,niagara and'NiagaraComponent'or'ParticleSystemComponent','fx '..short(asset))then return{move=true}end
 local r=M.reattach(R,comp,parent,s,'fx '..short(asset))
 if not r then M.stats.ok=M.stats.ok+1 end
 return r or{move=false}
end
-- job 2283: parts already attached (charge balls, hand FX, beam scene points) to a socket our mesh lacks -> once per second
local function children(c)
 local out={};local arr=prop(c,'AttachChildren');if not arr then return out end
 local function add(x)local o=object(x);if o then out[#out+1]=o end end
 if type(arr)=='table'and type(arr.ForEach)~='function'then for _,x in pairs(arr)do add(x)end else pcall(function()arr:ForEach(function(_,x)add(x)end)end)end
 return out
end
M.SCAN_EVERY=.25;M.scanAt=-1e9 -- job 2284: was 1 s
M.FEET_NEAR=60;M.FEET_NAMES={'energy','charge','ki','orb','ball','spark','blast','beam','hand','power'}
-- job 2285: a player effect hanging at the mesh origin (= the feet) on no socket / on a socket nobody has
function M.feet(R,ch,p,s,cls,what)
 if not M.FX_CLASS[cls]then return end
 local own,asset=M.ownAsset(ch,cls);if own then return end
 local nm=lower((name(ch):match('([^%.:]+)$')or'')..' '..short(asset))
 if not anyOf(nm,M.FEET_NAMES)or anyOf(nm,M.NEVER_PART)then return end
 if s~='None'and s~=''and(has(p,s)or M.poseFor(R,s))then return end
 local okL,l=pcall(function()return ch:K2_GetComponentLocation()end);l=okL and vec(l)or nil
 local okO,o=pcall(function()return p:K2_GetComponentLocation()end);o=okO and vec(o)or nil
 if not l or not o or dist(l,o)>M.FEET_NEAR then return end
 local ts=M.twinSocket(s=='None'and'hand_r'or s);if ts=='head'then ts='hand_r'end
 local pc=M.poseFor(R,ts);local tc,tl=pc and pc.c,pc and pc.label
 if not tc and has(R.mesh,ts)then tc,tl=R.mesh,'visible'end
 if not tc then return end
 if M.mode=='log'then slog(string.format('SKILL_SOCKET %s at the FEET (%s.%s, %.0f cm from the origin) WOULD go to %s.%s [log mode]',what,R.comps[name(p)]and R.comps[name(p)].label or'visible',s,dist(l,o),tl,ts));return true end
 local wasBusy=M.busy;M.busy=true;local ok=pcall(function()ch:K2_AttachToComponent(tc,FName(ts),2,2,1,false)end);M.busy=wasBusy -- snap onto the hand socket, own scale kept
 if ok then M.stats.reattached=M.stats.reattached+1;M.moved[#M.moved+1]={c=ch,parent=p,socket=s};if #M.moved>64 then table.remove(M.moved,1)end end
 slog(string.format('SKILL_SOCKET %s at the FEET (%s.%s, %.0f cm from the origin) -> %s.%s %s',what,R.comps[name(p)]and R.comps[name(p)].label or'visible',s,dist(l,o),tl,ts,ok and'(charge rule, native hand socket on our pose)'or'RE-ATTACH FAILED'))
 return true
end
M.DUMP_EVERY=20;M.dumpAt=-1e9;M.wasCharging=false
function M.dump(R)
 local hand=R.native and R.native.hand_r or R.visible.hand_r;local okO,o=pcall(function()return R.mesh:K2_GetComponentLocation()end);o=okO and vec(o)or nil
 local parts={}
 local function walk(p,label,depth)
  for _,ch in ipairs(children(p))do
   local cls='';pcall(function()cls=ch:GetClass():GetFName():ToString()end)
   if M.FX_CLASS[cls]then
    local _,asset=M.ownAsset(ch,cls);local s='None';pcall(function()s=sockName(ch:GetAttachSocketName())end)
    local okL,l=pcall(function()return ch:K2_GetComponentLocation()end);l=okL and vec(l)or nil
    local act=false;pcall(function()act=ch:IsActive()==true end)
    if #parts<24 then parts[#parts+1]=string.format('%s[%s] %s.%s %s hand=%s feet=%s',(name(ch):match('([^%.:]+)$')or'?'),short(asset),label,s,act and'ON'or'off',l and hand and string.format('%.0f',dist(l,hand))or'?',l and o and string.format('%.0f',dist(l,o))or'?')end
   end
   if depth<2 then walk(ch,label..'>'..(name(ch):match('([^%.:]+)$')or'?'),depth+1)end
  end
 end
 walk(R.mesh,'visible',0)
 for _,e in pairs(R.comps)do walk(e.c,e.label,0)end
 for _,a in ipairs({{R.pawn,'pawn.root'},{R.ref,'owner.root'}})do if a[1]then local r;pcall(function()r=a[1]:K2_GetRootComponent()end);r=object(r);if r then walk(r,a[2],0)end end end
 log('SKILL_FX_DUMP charge start: '..(#parts>0 and table.concat(parts,' | ')or'no effects'))
end
function M.charging(R)
 for _,a in ipairs({R.pawn,R.ref})do if a then local v=prop(a,'PowerUp?');if v==true then return true end end end
 return false
end
-- CLAUDE 2561 SCAN_CACHE: the 0.25 s scan read GetFullName + owner / class / asset of EVERY child of our mesh and the hidden carriers each round
--  (~60-100 parts: hair, body, aura, trails, collisions ...). What never changes for one live component - its full name, class and owner, so
--  the 'never' / skill-point / owner rules of M.movable - is kept per component ADDRESS (M.scanCache); the goku_own_parts mark, the effect asset,
--  the socket, the FEET / re-attach rules are still read every round. A part not seen in a round is dropped (detached / destroyed), a part
--  the spawn / attach hooks see is dropped (a new component at a reused address is read fresh), everything is re-read every SCAN_REFRESH s
--  and when the pawn / owner set changes. Same parts move to the same sockets in the same rounds; SKILL_SCAN_PERF (60 s) = rounds, ms, parts.
M.scanCache={};M.scanSig=nil;M.scanFullAt=-1e9;M.SCAN_REFRESH=2
M.CLS_NEVER={'Collision','Camera','Audio','SpringArm','Box','Capsule','Sphere','Arrow','Widget','Light','Decal'}
function M.dropScan(c)local a=rawAddr(c);if a and M.scanCache then M.scanCache[a]=nil end end
-- the part of M.movable that cannot change while the component lives: 'no' | 'yes' | 'fx' (then: not our own asset, read every round)
function M.staticKind(R,ch,cls,full)
 local nm=lower(full:match('([^%.:]+)$')or'')
 if anyOf(nm,M.NEVER_PART)or anyOf(cls,M.CLS_NEVER)then return'no'end
 if M.FX_CLASS[cls]then return'fx'end
 if cls=='SceneComponent'and anyOf(nm,M.POINT_NAMES)then return'yes'end
 local o;pcall(function()o=object(ch:GetOwner())end)
 if o and not R.addrs[tostring(addr(o))]then local oc='';pcall(function()oc=o:GetClass():GetFullName()end);return(anyOf(short(oc),M.SKILL_CLASS)and not anyOf(short(oc),M.NEVER))and'yes'or'no'end
 return'no'
end
local function addrSig(R)local t={};for k in pairs(R.addrs or{})do t[#t+1]=tostring(k)end;table.sort(t);return table.concat(t,',')end
M.sp={t=0,n=0,ch=0,new=0,c=0,at=nil}
function M.scanRound(now)
 if readMode()=='off'then if #M.moved>0 then pcall(M.restoreMoved)end;return end -- job 2285: switching off puts our re-attachments back
 if not M.cur then return end
 local R=M.collect();if not R then return end
 if #(R.poses or{})==0 then R=M.collect(true);if not R then return end end -- job 2285: read the carriers fresh
 local parents={R.mesh};for _,e in pairs(R.comps)do if not e.pose then parents[#parents+1]=e.c end end
 local sig=addrSig(R)
 if sig~=M.scanSig or now-M.scanFullAt>=M.SCAN_REFRESH or now<M.scanFullAt then M.scanCache={};M.scanSig=sig;M.scanFullAt=now end
 local cache,seen=M.scanCache,{}
 local okO,O=pcall(require,'goku_own_parts');if not(okO and type(O)=='table'and O.is)then O=nil end
 for _,p in ipairs(parents)do for _,ch in ipairs(children(p))do
  local a=rawAddr(ch);local e=a and cache[a]
  if not e then local full=name(ch);e={full=full,cls=full:match('^(%S+) ')or''};M.sp.new=M.sp.new+1 end -- CLAUDE 2432: class = first word of GetFullName
  if a then seen[a]=e end;M.sp.ch=M.sp.ch+1
  local full,cls=e.full,e.cls
  local mv=false -- = M.movable(R,ch,cls,full) (job 2285: effects + named skill points only)
  if not(O and O.is(full))then
   if e.kind==nil then e.kind=M.staticKind(R,ch,cls,full)end
   if e.kind=='fx'then mv=not M.ownAsset(ch,cls)else mv=e.kind=='yes'end
  end
  if mv then
   local s='None';pcall(function()s=sockName(ch:GetAttachSocketName())end)
   local what=cls..' '..(full:match('([^%.:]+)$')or'?')
   if not M.feet(R,ch,p,s,cls,what)and s~='None'then M.reattach(R,ch,p,s,what)end
  end
 end end
 M.scanCache=seen -- parts not seen this round are gone from the cache (detached / destroyed)
 local ch=M.charging(R)
 if ch and not M.wasCharging and(now-M.dumpAt>=M.DUMP_EVERY or now<M.dumpAt)then M.dumpAt=now;pcall(M.dump,R)end
 M.wasCharging=ch
end
function M.scanTick()
 local now=os.clock();if now-M.scanAt<M.SCAN_EVERY and now>=M.scanAt then return end;M.scanAt=now
 local pn,po=roundNames,roundOwn;roundNames=pn or{};roundOwn=po or{}
 local ok,e=pcall(M.scanRound,now)
 roundNames,roundOwn=pn,po
 local sp=M.sp;sp.t=sp.t+(os.clock()-now);sp.n=sp.n+1
 if not sp.at or now<sp.at then sp.at=now elseif now-sp.at>=60 then
  log(string.format('SKILL_SCAN_PERF 60 s: %d rounds %.0f ms, parts %d (%d read new), job 2561 cache',sp.n,sp.t*1000,sp.ch,sp.new))
  M.sp={t=0,n=0,ch=0,new=0,c=0,at=now}end
 if not ok then error(e,0)end
end
-- job 2284: our pawn / owner's own mesh parts never move; everything else (FX, scene points, a skill actor's root mesh) may
M.FX_CLASS={NiagaraComponent=true,ParticleSystemComponent=true}
M.POINT_NAMES={'kiblastspawn','handlocationbeam','beamloc','attachbeam','arrowspawn','kodfire','muzzle','spawnpoint','beamstart','firepoint'}
M.NEVER_PART={'collision','camera','dlwe','interaction','audio','sound','spring','holster','aura','trail','wing','foot','step','capsule','dust','smoke','wind','water','splash'}
function M.ownAsset(c,cls)local ro=roundOwn;local k=ro and c~=nil and tostring(cls) -- CLAUDE 2561: one asset read per component and round
 if k then local m=ro[c];if m and m[k]then return m[k][1],m[k][2]end end
 local a='';pcall(function()a=name(cls=='NiagaraComponent'and c:GetAsset()or prop(c,'Template'))end);local own=a:find('/Game/Goku',1,true)~=nil
 if k then local m=ro[c];if not m then m={};ro[c]=m end;m[k]={own,a}end
 return own,a end
-- job 2285: only effects and named skill points move; collisions / cameras / interaction / audio / holsters / our meshes never
function M.movable(R,ch,cls,known)
 local full=known or name(ch); -- CLAUDE 2432: the scan passes the name it already has
local nm=lower(full:match('([^%.:]+)$')or'')
 do local ok,O=pcall(require,'goku_own_parts');if ok and type(O)=='table'and O.is and O.is(full)then return false end end
 if anyOf(nm,M.NEVER_PART)or anyOf(cls,{'Collision','Camera','Audio','SpringArm','Box','Capsule','Sphere','Arrow','Widget','Light','Decal'})then return false end
 if M.FX_CLASS[cls]then local own=M.ownAsset(ch,cls);return not own end
 if cls=='SceneComponent'and anyOf(nm,M.POINT_NAMES)then return true end
 -- the root of a SKILL actor (charge orb / projectile, not one of our pawns) may move too
 local o;pcall(function()o=object(ch:GetOwner())end)
 if o and not R.addrs[tostring(addr(o))]then local oc='';pcall(function()oc=o:GetClass():GetFullName()end);return anyOf(short(oc),M.SKILL_CLASS)and not anyOf(short(oc),M.NEVER)end
 return false
end
-- job 2284: the game attached something itself (BP K2_AttachToComponent) -> checked in the same frame
M.busy=false
function M.onAttachCall(c)
 if M.busy then return end
 c=object(c);if not c or readMode()=='off'then return end
 local R=M.collect();if not R then return end
 local p;pcall(function()p=object(c:GetAttachParent())end);if not p then return end
 do local pa=R.meshAddr and rawAddr(p) -- CLAUDE 2561: by address (same objects as the old full-name test; no address -> old test)
  if pa then local e=R.compAddr[pa];if pa~=R.meshAddr and not(e and not e.pose)then return end
  else local pn=name(p);if pn~=name(R.mesh)and not(R.comps[pn]and not R.comps[pn].pose)then return end end end
 M.dropScan(c)
 local cls='';pcall(function()cls=c:GetClass():GetFName():ToString()end)
 if not M.movable(R,c,cls)then return end
 local s='None';pcall(function()s=sockName(c:GetAttachSocketName())end)
 local what=cls..' '..(name(c):match('([^%.:]+)$')or'?')..' (attached by the game)'
 if M.feet(R,c,p,s,cls,what)then return end -- job 2285
 if s=='None'then return end
 M.busy=true;local ok,e=pcall(M.reattach,R,c,p,s,what);M.busy=false
 if not ok then error(e)end
end
function M.restoreMoved()
 local list=M.moved;M.moved={};M.busy=true -- job 2284: putting parts back must not trigger our attach hook
 for _,m in ipairs(list)do local c,p=object(m.c),object(m.parent);if c and p then pcall(function()c:K2_AttachToComponent(p,FName(m.socket),0,0,0,false)end)end end
 M.busy=false
end
-- job 2281: one follow round (16 ms loop): the hidden reference is looked up by its label in this frame's reference list
function M.followTick()
 if #M.follow==0 then return end
 if not M.cur or readMode()~='on'then M.follow={};return end
 local R=M.collect();if not R then return end
 local now=os.clock();local keep={}
 for _,f in ipairs(M.follow)do
  local a=object(f.a)
  if a and now-f.t0<M.FOLLOW_MAX and now>=f.t0 then
   keep[#keep+1]=f
   local h;for _,x in ipairs(R.hidden)do if x.label==f.label then h=x;break end end
   local okl,p=pcall(function()return a:K2_GetActorLocation()end);p=okl and vec(p)or nil
   if h and p then
    local dh,dt=dist(p,h.p),dist(p,h.t)
    if dh<=h.near and dh+1<dt and dist(h.p,h.t)>M.OFF then
     if pcall(function()a:K2_SetActorLocation({X=p.X+h.t.X-h.p.X,Y=p.Y+h.t.Y-h.p.Y,Z=p.Z+h.t.Z-h.p.Z},false,{},true)end)then
      M.stats.refollowed=(M.stats.refollowed or 0)+1
      if not f.logged then f.logged=true;slog(string.format('SKILL_FOLLOW %s was put back on hidden %s by its owner (%.0f cm) -> visible body again, followed every frame',f.cls,f.label,dh))end
     end
    end
   end
  end
 end
 M.follow=keep
end
local summaryAt=os.clock()
function M.summary()
 local now=os.clock();if now-summaryAt<M.SUMMARY_EVERY and now>=summaryAt then return end;summaryAt=now
 local s=M.stats;if s.seen==0 then return end
 log(string.format('SKILL_SPAWN %d s: player skill spawns %d, moved %d, re-attached %d, already right %d, log-only %d, refollowed %d (mode %s)',M.SUMMARY_EVERY,s.seen,s.moved,s.reattached,s.ok,s.logonly,s.refollowed or 0,M.mode))
 M.stats={seen=0,moved=0,ok=0,logonly=0,reattached=0}
end
local Travel;do local ok,t=pcall(require,'goku_travel_guard');if ok and type(t)=='table'then Travel=t end end
local function blocked()if Travel and Travel.blocked then local ok,b=pcall(Travel.blocked);return ok and b end;return false end
local function guard(fn,...)if not M.cur or blocked()then return end
 local pn,po=roundNames,roundOwn;roundNames=pn or{};roundOwn=po or{} -- CLAUDE 2561: one hook call = one round (names / asset read once)
 local ok,e=pcall(fn,...);roundNames,roundOwn=pn,po
 if not ok then slog('SKILL_SPAWN error '..tostring(e))end;pcall(M.summary)end
-- UE4SS 3.0.1 post callbacks: (context, ReturnValue, arguments...) - see goku_owned_skill_time.lua (job 1181)
function M.hook()
 if M.hooked or type(RegisterHook)~='function'then return end;M.hooked=true
 local list={
  {'/Script/Engine.GameplayStatics:FinishSpawningActor',function(_,result,a)guard(M.onActor,object(result)or object(a))end},
  {'/Script/Niagara.NiagaraFunctionLibrary:SpawnSystemAtLocation',function(_,result,context)guard(M.onFx,object(result),object(context),true)end},
  {'/Script/Engine.GameplayStatics:SpawnEmitterAtLocation',function(_,result,context)guard(M.onFx,object(result),object(context),false)end},
  {'/Script/Niagara.NiagaraFunctionLibrary:SpawnSystemAttached',function(_,result,_t,attach,point)guard(M.onAttached,object(result),object(attach),(function()local ok,v=pcall(function()return point:get()end);return ok and v or point end)(),true)end},
  {'/Script/Engine.SceneComponent:K2_AttachToComponent',function(self)guard(M.onAttachCall,object(self))end}, -- job 2284
  {'/Script/Engine.Actor:K2_AttachToComponent',function(self)guard(function(a)a=object(a);if a then local r;pcall(function()r=a:K2_GetRootComponent()end);M.onAttachCall(r)end end,self)end}, -- job 2284
  {'/Script/Engine.GameplayStatics:SpawnEmitterAttached',function(_,result,_t,attach,point)guard(M.onAttached,object(result),object(attach),(function()local ok,v=pcall(function()return point:get()end);return ok and v or point end)(),false)end},
 }
 local n=0
 for _,h in ipairs(list)do local ok=pcall(RegisterHook,h[1],function()end,h[2]);if ok then n=n+1 end end
 log(string.format('SKILL_SPAWN fix on (job 2280): %d/%d spawn hooks; mode %s (Mods/GokuVisualPreview/skill_spawn_fix.txt on|log|off)',n,#list,readMode()))
 if Travel and Travel.loop then local okL=pcall(Travel.loop,16,function()if blocked()then return end;local ok,e=pcall(M.followTick);if not ok then slog('SKILL_FOLLOW error '..tostring(e))end;local ok2,e2=pcall(M.scanTick);if not ok2 then slog('SKILL_SOCKET error '..tostring(e2))end end,'goku_skill_follow');log('SKILL_FOLLOW loop '..(okL and'on (16 ms, job 2281)'or'unavailable'))end
end
if Travel and Travel.listen then pcall(Travel.listen,function()M.cur=nil;M.refs=nil;M.refsAt=nil;hasCache={};M.moved={};M.scanCache={};M.scanSig=nil end)end -- CLAUDE 2561: + scan cache -- job 2285: old-world parts are never touched
return M
