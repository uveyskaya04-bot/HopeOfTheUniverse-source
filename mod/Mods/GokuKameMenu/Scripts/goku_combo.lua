-- Claude 2026-11-12 job 1437b COMBO_COUNTER (user 12:54, decisions doc item 7 'kombo hasar sayaci, opsiyonel'): DBSZ style combo counter.
--  While the player keeps hitting, right side mid-screen (native Player_HUD_C canvas, like goku_target_hud / goku_toast): big
--  "12 VURUS" (EN "12 HITS") and below it the total damage of the chain ("TOPLAM HASAR 1,2 milyar" / "1,23e15"; EN "TOTAL DAMAGE
--  1.2 billion" / "1.23e15"). Shown from the 2nd hit on; the chain ends 1.75 s after the last hit, then the counter fades out (0.6 s).
--  Hits counted (GokuKameMenu Lua state, no RegisterHook - polled in a Travel.loop like the rest of the mod):
--   * every hit of the mod's own damage route kamehameha_mana.damage (punch launches / YUMRUK GUCU, rush blows, combat skills,
--     detonation, Kamehameha / special beams): kamehameha_mana calls M.onDamage(target, applied, options) after the hit.
--     Beams / explosions damage every frame: one hit per target per 0.25 s, the damage of every tick still adds up
--     (a 3 s beam on one rival = about 12 hits).
--   * native hits (the game's own melee / ki blasts): the health of a few candidate targets (LockONActor / ClosestActor / VanishTarget
--     of the player, goku_tempo comparison target, targets of the last mod hits) is read every 100 ms; a drop that the mod's own
--     damage does not explain counts as one player hit when the player is in a melee swing ('MeleeAttack?' now or in the last 0.5 s,
--     same flag as COMPANION_PARITY) within 8 m, or the player spent ki in the last 1.5 s (native ki blast) and the target is the
--     locked / compared one. A changed max health (difficulty, companion pools) only re-reads the value, no hit.
--  Never counted: the player himself, friendly companions (GokuCompanion + RealmAlly), heals. Display only: nothing changes damage.
--  Off: AYARLAR > OYNANIS > DOVUS 'KOMBO SAYACI' (Mods/GokuKameMenu/combo_counter.txt = off, read every 2 s, default ACIK).
--  Log: 'COMBO chain N hits total X (mod a / melee b / ki c)' for chains of 5+ hits (first 20, then every 10th).
local M={FILE='Mods/GokuKameMenu/combo_counter.txt',RESET=1.75,FADE=.6,MIN_SHOW=2,BEAM_GAP=.25,MELEE_WINDOW=.5,KI_WINDOW=1.5,MELEE_RANGE=800,
 KI_RANGE=8000,TICK_MS=100,W=420,H=112}
local Travel=require('goku_travel_guard')
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(x)return type(x)=='number'and x==x and math.abs(x)<math.huge end
local function nameOf(o)local ok,n=pcall(function()return o:GetFullName()end);if ok and type(n)=='string'then return n end end
local log=function()end
local clock=os.clock
M._clock=function()return clock()end
-- ---------------------------------------------------------------------------------------------------- pure helpers (tested)
local EN_NAMES={'thousand','million','billion','trillion'}
local function dec1(v,en)local s=string.format('%.1f',v):gsub('%.0$','');if en then return s end;return(s:gsub('%.',','))end
function M.fmt(n,en)
 if not finite(n)or n<0 then return'?'end
 if n<1000 then return string.format('%d',math.floor(n+.5))end
 if n>=1e15 then
  local m,e=string.format('%.2e',n):match('^(%d%.%d+)e%+?(%d+)$')
  if not m then return tostring(n)end
  m=m:gsub('0+$',''):gsub('%.$','')
  if not en then m=m:gsub('%.',',')end
  return m..'e'..tonumber(e)
 end
 if en then
  local k=math.floor(math.log(n,10)/3+1e-9);if k>#EN_NAMES then k=#EN_NAMES end
  local v=n/10^(3*k);if tonumber(string.format('%.1f',v))>=1000 and k<#EN_NAMES then k=k+1;v=n/10^(3*k)end
  return dec1(v,true)..' '..EN_NAMES[k]
 end
 local ok,T=pcall(require,'goku_target_hud') -- job 1272 Turkish short-scale names ('1,2 milyar'), same Lua state
 if ok and type(T)=='table'and type(T.words)=='function'then local ok2,s=pcall(T.words,n);if ok2 and type(s)=='string'then return s end end
 return dec1(n/1e3)..' bin'
end
function M.hitsText(n,en)return string.format('%d %s',n,en and'HITS'or'VURUS')end
function M.dmgText(d,en)return(en and'TOTAL DAMAGE 'or'TOPLAM HASAR ')..M.fmt(d,en)end
local function langEN()local lg=rawget(_G,'GokuLang');local ok,v=pcall(function()return lg~=nil and lg.enabled()end);return ok and v==true end
-- ---------------------------------------------------------------------------------------------------- switch
local en={on=true,at=-99}
function M.enabled()
 local now=clock()
 if now-en.at>=2 or now<en.at then en.at=now;local v
  pcall(function()local f=io.open(M.FILE,'r');if f then v=f:read('*l');f:close()end end)
  en.on=((v or''):lower():match('^%s*off'))==nil end
 return en.on
end
-- ---------------------------------------------------------------------------------------------------- chain state
local C={hits=0,dmg=0,last=-99,start=-99,mod=0,melee=0,ki=0,shownHits=-1,shownDmg=-1,ended=true}
M.C=C
local chains=0
local lastBeam={} -- target name -> clock of the last counted beam / explosion hit
local modDealt={} -- target name -> mod damage since the last health read (subtracted from the native drop)
local recent={} -- target name -> {a=actor, t=clock} targets of the last mod hits (native follow-up hits are read on them)
local function endChain()
 if C.hits>=5 then chains=chains+1
  if chains<=20 or chains%10==0 then log(string.format('COMBO chain %d hits total %.6g (mod %d / melee %d / ki %d) %.1f s [chain %d]',C.hits,C.dmg,C.mod,C.melee,C.ki,math.max(0,C.last-C.start),chains))end
 end
 C.hits,C.dmg,C.mod,C.melee,C.ki,C.ended=0,0,0,0,0,true
end
function M.add(amount,kind,count,now)
 now=now or clock()
 if not finite(amount)or amount<0 then amount=0 end
 if C.hits>0 and(now-C.last>M.RESET or now<C.last)then endChain()end
 if C.hits==0 then C.start=now;C.ended=false end
 if count~=false then C.hits=C.hits+1;if kind=='melee'then C.melee=C.melee+1 elseif kind=='ki'then C.ki=C.ki+1 else C.mod=C.mod+1 end end
 C.dmg=C.dmg+amount;C.last=now
 return C.hits
end
-- player identity (names cached 1 s)
local me={at=-99,names={}}
local function playerNames(now)
 if now-me.at<1 and now>=me.at then return me.names,me.pawn,me.ground end
 me.at=now;me.names={};me.pawn=nil;me.ground=nil
 pcall(function()
  local pc=FindFirstOf('PlayerController');if not valid(pc)then return end
  local pawn=pc.Pawn;if not valid(pawn)then return end
  me.pawn=pawn;local n=nameOf(pawn);if n then me.names[n]=true end
  local g=prop(pawn,'PlayerReference');if valid(g)then me.ground=g;local n2=nameOf(g);if n2 then me.names[n2]=true end else me.ground=pawn end
 end)
 return me.names,me.pawn,me.ground
end
M._playerNames=playerNames
local TAG
local function friendly(a)
 local ok,yes=pcall(function()TAG=TAG or FName('GokuCompanion');return a:ActorHasTag(TAG)end)
 return ok and yes==true and prop(a,'RealmAlly')==true
end
-- called by kamehameha_mana after every applied hit of the mod's own damage route (beams, rush, punch, skills, explosions)
function M.onDamage(target,applied,options,src)
 if not M.enabled()then return end
 if not finite(applied)or applied<=0 or not valid(target)then return end
 local now=clock()
 local n=nameOf(target);if not n then return end
 local names=playerNames(now);if names[n]then return end
 if friendly(target)then return end
 modDealt[n]=(modDealt[n]or 0)+applied
 recent[n]={a=target,t=now}
 local sustained=(options and options.explosion)or src=='beam'or src=='explosion'or src=='clash'
 local count=true
 if sustained then local t=lastBeam[n];if t and now-t<M.BEAM_GAP and now>=t then count=false else lastBeam[n]=now end end
 M.add(applied,'mod',count,now)
end
-- ---------------------------------------------------------------------------------------------------- native hits (health polling)
local hpSeen={} -- name -> {hp=, mx=}
local function hpOf(t)
 local h=tonumber(prop(t,'HealthAI'));if finite(h)and(h>0 or tonumber(prop(t,'HealthMaximumAI')))then return h,tonumber(prop(t,'HealthMaximumAI'))end
 h=tonumber(prop(t,'Health'));if finite(h)then return h,tonumber(prop(t,'HealthMax'))end
end
local function loc(a)local ok,p=pcall(function()return a:K2_GetActorLocation()end);if ok and p and finite(p.X)then return p end end
local function dist(a,b)local p,q=loc(a),loc(b);if not(p and q)then return math.huge end;return math.sqrt((p.X-q.X)^2+(p.Y-q.Y)^2+(p.Z-q.Z)^2)end
local act={meleeAt=-99,kiAt=-99,ki=nil}
-- pure decision (tested): native health drop -> 'melee' | 'ki' | nil
function M.classify(drop,mod,meleeAgo,kiAgo,d,isLocked)
 if not(finite(drop)and drop>0)then return nil end
 local native=drop-(mod or 0)
 if native<=math.max(1e-9,drop*1e-6)then return nil end
 if meleeAgo and meleeAgo>=0 and meleeAgo<=M.MELEE_WINDOW and d<=M.MELEE_RANGE then return'melee',native end
 if kiAgo and kiAgo>=0 and kiAgo<=M.KI_WINDOW and isLocked and d<=M.KI_RANGE then return'ki',native end
 return nil
end
local function candidates(pawn,ground,now)
 local out,seen={},{}
 local function add(a,locked)if not valid(a)then return end;local n=nameOf(a);if not n then return end
  if seen[n]then if locked then seen[n].locked=true end;return end;local e={a=a,n=n,locked=locked==true};seen[n]=e;out[#out+1]=e end
 for _,o in ipairs({ground,pawn})do if valid(o)then add(prop(o,'LockONActor'),true);add(prop(o,'ClosestActor'));add(prop(o,'VanishTarget'))end end
 local T=package.loaded['goku_tempo'];local c=T and T.comparison;if c and valid(c.actor)then add(c.actor,true)end
 for n,r in pairs(recent)do if now-r.t>3 or now<r.t then recent[n]=nil else add(r.a)end end
 return out
end
function M.poll(now)
 now=now or clock()
 local names,pawn,ground=playerNames(now);if not valid(pawn)then modDealt={};return end
 -- player activity: melee swing flag, ki spent (native ki blast)
 if prop(pawn,'MeleeAttack?')==true or(ground and prop(ground,'MeleeAttack?')==true)then act.meleeAt=now end
 local ki=tonumber(prop(ground or pawn,'KiMeter'))
 if finite(ki)then if act.ki and ki<act.ki-1e-9 then act.kiAt=now end;act.ki=ki end
 local list=candidates(pawn,ground,now)
 local live={}
 for _,e in ipairs(list)do
  if not names[e.n]and not friendly(e.a)then
   live[e.n]=true
   local hp,mx=hpOf(e.a)
   local old=hpSeen[e.n]
   if finite(hp)then
    hpSeen[e.n]={hp=hp,mx=mx}
    if old and old.mx==mx and hp<old.hp then
     local kind,native=M.classify(old.hp-hp,modDealt[e.n],now-act.meleeAt,now-act.kiAt,dist(ground or pawn,e.a),e.locked)
     if kind then M.add(native,kind,true,now)end
    end
   end
  end
 end
 for n in pairs(hpSeen)do if not live[n]then hpSeen[n]=nil end end
 modDealt={}
end
-- ---------------------------------------------------------------------------------------------------- widgets
local st=nil;local serial=0
Travel.listen(function()st=nil;hpSeen={};recent={};modDealt={};lastBeam={};C.hits=0;C.dmg=0;C.ended=true end)
local function hud()
 local ok,list=pcall(FindAllOf,'Player_HUD_C');if not ok then return end
 for _,o in ipairs(list or{})do if valid(o)and o:IsInViewport()then return o end end
end
local function build()
 local h=hud();if not h then return end
 local canvas=prop(h,'CanvasPanel_0');local outer=prop(h,'WidgetTree');if not(valid(canvas)and valid(outer))then return end
 serial=serial+1
 local function node(kind,nm)
  local o=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),outer,FName('GokuCombo_'..nm..'_'..serial),0,0,false,false,nil)
  assert(valid(o),'combo '..kind);return o
 end
 local root=node('CanvasPanel','Root');local rs=canvas:AddChildToCanvas(root)
 rs:SetMinimum({X=1,Y=.5});rs:SetMaximum({X=1,Y=.5});rs:SetAlignment({X=1,Y=.5});rs:SetPosition({X=-48,Y=-70});rs:SetSize({X=M.W,Y=M.H});rs:SetZOrder(57)
 pcall(function()root:SetVisibility(1)end)
 local function label(nm,y,hh,size)
  local t=node('TextBlock',nm);local s=root:AddChildToCanvas(t)
  s:SetMinimum({X=0,Y=0});s:SetMaximum({X=0,Y=0});s:SetAlignment({X=0,Y=0});s:SetPosition({X=0,Y=y});s:SetSize({X=M.W,Y=hh})
  pcall(function()local f=t:GetPropertyValue('Font');f.Size=size;t:SetFont(f)end)
  pcall(function()t:SetJustification(2)end)
  pcall(function()t:SetShadowOffset({X=2,Y=2});t:SetShadowColorAndOpacity({R=0,G=0,B=0,A=.95})end)
  pcall(function()t:SetVisibility(3)end)
  return t
 end
 st={hud=h,root=root,hits=label('Hits',0,62,40),dmg=label('Dmg',64,34,17),alpha=-1,vis=false}
 log('COMBO hud ready')
end
local function clear()if st and valid(st.root)then pcall(function()st.root:RemoveFromParent()end)end;st=nil end
local function show(on)if st and st.vis~=on then st.vis=on;pcall(function()st.root:SetVisibility(on and 3 or 1)end)end end
local RAW=nil
local function ftext(s)RAW=RAW or rawget(_G,'GokuLangRawFText')or FText;return RAW(s)end -- texts are built per language here
local function color(n)
 if n>=50 then return{R=1,G=.3,B=.2}elseif n>=20 then return{R=1,G=.55,B=.12}end
 return{R=1,G=.85,B=.2}
end
-- pure (tested): alpha of the counter for the time since the last hit
function M.alpha(since,hits)
 if hits<M.MIN_SHOW or since<0 then return 0 end
 if since<=M.RESET then return 1 end
 local a=1-(since-M.RESET)/M.FADE;if a<0 then a=0 end;return a
end
local photo={on=false,at=-99}
local function tick()
 local now=clock()
 if not M.enabled()then if C.hits>0 then endChain()end;if st then show(false)end;return end
 local ok,why=pcall(M.poll,now);if not ok then log('COMBO poll: '..tostring(why))end
 if C.hits>0 and(now-C.last>M.RESET+M.FADE or now<C.last)then endChain()end
 local a=M.alpha(now-C.last,C.hits)
 if now-photo.at>=1 then photo.at=now;local p=false;pcall(function()local w=FindFirstOf('WBP_GokuPhoto_C');p=valid(w)and w:IsInViewport()end);photo.on=p end
 if a<=0 or photo.on then if st then show(false)end;return end
 if st and(not valid(st.root)or not valid(st.hud)or not st.hud:IsInViewport())then clear()end
 if not st then local okb,whyb=pcall(build);if not okb then log('COMBO build failed: '..tostring(whyb))end;if not st then return end end
 local enOn=langEN()
 if C.hits~=C.shownHits or enOn~=C.shownEn then C.shownHits=C.hits;C.shownEn=enOn;local col=color(C.hits)
  pcall(function()st.hits:SetText(ftext(M.hitsText(C.hits,enOn)));st.hits:SetColorAndOpacity({SpecifiedColor={R=col.R,G=col.G,B=col.B,A=1},ColorUseRule=0})end)end
 if C.dmg~=C.shownDmg or enOn~=C.shownEnD then C.shownDmg=C.dmg;C.shownEnD=enOn
  pcall(function()st.dmg:SetText(ftext(M.dmgText(C.dmg,enOn)));st.dmg:SetColorAndOpacity({SpecifiedColor={R=.95,G=.95,B=1,A=1},ColorUseRule=0})end)end
 if math.abs(a-st.alpha)>.02 then st.alpha=a;pcall(function()st.root:SetRenderOpacity(a)end)end
 show(true)
end
M._tick=tick
local started=false
function M.start(logger)
 if started then return end;started=true;log=logger or log
 Travel.loop(M.TICK_MS,function()local ok,why=pcall(tick);if not ok then log('COMBO tick: '..tostring(why))end end,'goku_combo')
 log('COMBO counter ready (AYARLAR > OYNANIS > DOVUS > KOMBO SAYACI; job 1437b)')
end
return M
