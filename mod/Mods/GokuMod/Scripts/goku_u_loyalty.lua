-- Claude 2026-11-05 job 940 (fork U, idea 'yoldas sadakat seviyesi'): COMPANION_LOYALTY. Every second of a fight (fight_state 1) with
-- at least one friendly companion within 60 m earns 1 loyalty point (saved: Mods/GokuMod/companion_loyalty.txt). Level L needs
-- 60*L*(L+1) points (L1 2 min, L3 12 min, L5 30 min, L10 110 min of joint fighting), max 10.
-- Smarter per level (all friends): melee time x(1+5 %*L) on top of the 2x melee rate, own rush attacks every 20-40 s -> down to 10-20 s
-- at L10, duo attack (J) cooldown 20 s -> 12 s at L10, dash-in range unchanged.
-- New commands (Alt+Numpad1 choose, Alt+Numpad2 run): L2 TOPLAN (all friends next to me), L4 GUC VER (each friend one form up),
-- L6 HEP BIRLIKTE (every friend fires its beam now), L8 CIFT HAZIR (duo attack ready now), L10 SON GUC (strongest unlocked form).
-- Off: Mods/GokuMod/u_loyalty.txt = off (bonuses back to the defaults).
local M={FILE='Mods/GokuMod/companion_loyalty.txt',MAX=10,RANGE=6000}
M.COMMANDS={{level=2,id='regroup',text='TOPLAN'},{level=4,id='powerup',text='GUC VER'},{level=6,id='volley',text='HEP BIRLIKTE'},
 {level=8,id='duo',text='CIFT HAZIR'},{level=10,id='max',text='SON GUC'}}
function M.need(level)return 60*level*(level+1)end
function M.level(points)
 local l=0;while l<M.MAX and(points or 0)>=M.need(l+1)do l=l+1 end
 return l
end
function M.unlocked(level)local out={};for _,c in ipairs(M.COMMANDS)do if level>=c.level then out[#out+1]=c end end;return out end
-- tuning applied to the shared companion modules (module tables are require-cached, so the live AI reads them)
local base
function M.apply(level)
 local okC,C=pcall(require,'goku_companions');local okR,R=pcall(require,'goku_companion_rush');local okD,D=pcall(require,'goku_companion_duo')
 if not base then base={melee=okC and C.MELEE_RATE or 2,min=okR and R.MIN or 20,max=okR and R.MAX or 40,duo=okD and D.COOLDOWN or 20}end
 level=math.max(0,math.min(M.MAX,level or 0))
 if okC then C.MELEE_RATE=base.melee*(1+.05*level)end
 if okR then R.MIN=base.min*(1-.05*level);R.MAX=base.max*(1-.05*level)end
 if okD then D.COOLDOWN=base.duo*(1-.04*level)end
 return {melee=okC and C.MELEE_RATE,min=okR and R.MIN,max=okR and R.MAX,duo=okD and D.COOLDOWN}
end
function M.start(api,U)
 local st={points=0,level=0,pick=1,saveAt=0,dirty=false}
 do local v=tonumber(U.readLine(M.FILE)or'');if v and v>=0 then st.points=math.floor(v)end end
 st.level=M.level(st.points)
 local function enabled()return U.on('loyalty')end
 M.apply(enabled()and st.level or 0)
 local function save()if st.dirty then U.writeAll(M.FILE,tostring(st.points));st.dirty=false end end
 local wasOn=enabled()
 pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='before'then save();return end;st.points=0;local v=tonumber(U.readLine(M.FILE)or'');if v and v>=0 then st.points=math.floor(v)end;st.level=M.level(st.points);st.dirty=false;M.apply(enabled()and st.level or 0) end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot
 U.loop(1000,function()
  local en=enabled()
  if en~=wasOn then wasOn=en;M.apply(en and st.level or 0)end
  if not en then return end
  if not U.fight()then if os.clock()>=st.saveAt then st.saveAt=os.clock()+30;save()end;return end
  local _,pawn=U.player();if not pawn then return end
  local P=pawn:K2_GetActorLocation();local near=false
  for _,e in ipairs((U.friends()))do local ok,q=pcall(function()return e.actor:K2_GetActorLocation()end)
   if ok and q and(q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2<M.RANGE^2 then near=true;break end end
  if not near then return end
  st.points=st.points+1;st.dirty=true
  local l=M.level(st.points)
  if l>st.level then st.level=l;M.apply(l);save()
   local new;for _,c in ipairs(M.COMMANDS)do if c.level==l then new=c end end
   U.toast(string.format('YOLDAS SADAKATI SEVIYE %d!%s',l,new and(' Yeni emir: '..new.text..' (Alt+Num1/Num2)')or''),'.4,1,.6',5)
   U.log(string.format('LOYALTY level %d points %d',l,st.points))
  end
  if os.clock()>=st.saveAt then st.saveAt=os.clock()+30;save()end
 end)
 local function status()
  local nxt=st.level<M.MAX and string.format(' (%d/%d)',st.points,M.need(st.level+1))or' (MAX)'
  return string.format('SADAKAT %d%s',st.level,nxt)
 end
 U.bind(U.KEY.ALT_NUM1,'ALT',function()
  if not enabled()then return end
  local list=M.unlocked(st.level)
  if #list==0 then U.toast(status()..' - emir icin seviye 2 gerekli','.8,.8,.8',3);return end
  st.pick=st.pick%#list+1
  U.toast(status()..' | EMIR: '..list[st.pick].text..' (Alt+Num2)','.4,.85,1',3)
 end)
 local function vt()local pc=U.player();local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
  local ok,t=pcall(function()return gs:GetTimeSeconds(pc)end);return ok and tonumber(t)or os.clock()end
 local RUN={}
 function RUN.regroup(friends,comp,P,yaw)
  for i,e in ipairs(friends)do local a=math.rad(yaw+180+(i-(#friends+1)/2)*35)
   pcall(function()e.actor:K2_SetActorLocation({X=P.X+math.cos(a)*300,Y=P.Y+math.sin(a)*300,Z=P.Z+40},false,{},true)end)end
  return #friends
 end
 function RUN.powerup(friends,comp)local n=0;local t=vt()
  for _,e in ipairs(friends)do local id=comp.nextForm and comp.nextForm(e);if id and comp.transform(e,id,t)then n=n+1 end end;return n end
 function RUN.volley(friends,comp)local n=0;local t=vt()
  if comp.skills and comp.skills.force then for _,e in ipairs(friends)do if pcall(comp.skills.force,e,t)then n=n+1 end end end;return n end
 function RUN.duo(friends,comp)if comp.duo then comp.duo.lastAt=nil;return 1 end;return 0 end
 function RUN.max(friends,comp)local n=0;local t=vt()
  for _,e in ipairs(friends)do local forms=comp.familyForms and comp.familyForms(e)or{};local best
   for i=#forms,1,-1 do if comp.unlocked(forms[i].id)then best=forms[i].id;break end end
   if best and best~=e.hero.id and comp.transform(e,best,t)then n=n+1 end end;return n end
 U.bind(U.KEY.ALT_NUM2,'ALT',function()
  if not enabled()then return end
  local list=M.unlocked(st.level);local c=list[math.min(st.pick,#list)]
  if not c then U.toast(status()..' - emir yok','.8,.8,.8',3);return end
  local friends,comp=U.friends()
  if #friends==0 or not comp then U.toast('YOLDAS YOK','1,.5,.4',2);return end
  local _,pawn=U.player();if not pawn then return end
  local P=pawn:K2_GetActorLocation();local yaw=tonumber(pawn:K2_GetActorRotation().Yaw)or 0
  local ok,n=pcall(RUN[c.id],friends,comp,P,yaw)
  U.toast(string.format('EMIR %s: %s',c.text,ok and(tostring(n)..' yoldas')or'olmadi'),ok and'.4,1,.6'or'1,.5,.4',3)
  U.log('LOYALTY command '..c.id..' '..tostring(ok)..' '..tostring(n))
 end)
 U.log(string.format('LOYALTY level %d points %d',st.level,st.points))
end
return M
