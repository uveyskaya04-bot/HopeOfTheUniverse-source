-- Claude 2026-11-05 job 980 CHAR_DIALOG (user 16:28 '2: yap'): our heroes talk to each other with real Sparking ZERO lines.
--  * a fight starts while a friendly companion is near: the player calls out to it (an SZ line that names that hero, else a partner
--    line), the companion answers (a line naming the player's hero, else a partner line)
--  * a companion starts its rush or a duo (J) starts: the companion / the player says a partner line, the other may answer
--  * a fusion dance starts: the player calls the partner (Goku -> 'Vegeta!', Vegeta -> 'Kakarot!' lines), the partner answers if short
-- Clips: XL_<lang>_<variant>_<id> (ZZ_GokuExtraLines_P, retained by GokuVisualPreview goku_voice at boot; lookup only here).
-- English subtitle as a toast. The player voice (VisualPreview) stays quiet while a line plays (voice_quiet.txt).
-- Switch: Mods/GokuVisualPreview/char_dialog.txt = off (AYARLAR > OYNANIS > KARAKTER DIYALOGLARI).
local M={FILE='Mods/GokuVisualPreview/char_dialog.txt',VOICE_FILE='Mods/GokuVisualPreview/player_voice.txt',QUIET_FILE='Mods/GokuVisualPreview/voice_quiet.txt',
 FIGHT_FILE='Mods/GokuKameMenu/fight_state.txt',TOAST='Mods/GokuKameMenu/toast.txt',DIR='/Game/GokuExtraLines/Voice/',
 COOL_FIGHT=60,COOL_RUSH=25,REPLY=.35,NEAR=4000,VOLUME=.95,REPLY_CHANCE=.6}
local okD,D=pcall(require,'goku_voice_more_data');if not okD then D={cats={},dialog={},text={}}end
M.data=D
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function rd(p)local ok,f=pcall(io.open,p,'r');if not(ok and f)then return nil end;local v=f:read('*l');f:close();return v end
local function wr(p,s)pcall(function()local f=io.open(p,'w');if f then f:write(s);f:close()end end)end
local log=function()end
function M.setLog(l)log=l or log end
local onCache,onAt=true,-99
function M.on()local t=os.clock();if t-onAt>=3 then onAt=t;local v=rd(M.FILE);onCache=not(v and v:lower():match('off'))end;return onCache end
function M.family(v)
 v=tostring(v or'')
 if v:match('^%d%d$')then return'Goku'end
 if v:find('^R%d')then return'Broly'end
 if v:find('^V0020')or v:find('^V0021')or v:find('^V0022')or v:find('^V327')or v:find('^V306')or v:find('^V310')then return'Vegeta'end
 if v:find('^V0032')or v:find('^V300')then return'Gohan'end
 if v:find('^V008')then return'Trunks'end
 if v:find('^V0100')then return'Vegito'end
 if v:find('^V0110')then return'Gogeta'end
 if v:find('^B')then return'Black'end
end
local NAME={Goku='Goku',Vegeta='Vegeta',Gohan='Gohan',Trunks='Trunks',Broly='Broly',Gogeta='Gogeta',Vegito='Vegito',Black='Goku Black'}
-- the player's voice set, written by GokuVisualPreview goku_voice_more ('<variant> <lang> <form>')
local pv={at=-99}
function M.player()
 local t=os.clock();if t-pv.at>=2 then pv.at=t;local line=rd(M.VOICE_FILE)or'';local v,l,f=line:match('^(%S+)%s+(%S+)%s*(%S*)');pv.v=v;pv.l=(l=='JP')and'JP'or'US';pv.form=f end
 return pv.v,pv.l
end
function M.pick(v,targetFam)
 local d=D.dialog[v];if not d then return nil end
 local pool=targetFam and d[targetFam];if not pool or #pool==0 then pool=d._any end
 if not pool or #pool==0 then return nil end
 return pool[math.random(#pool)]
end
local sounds={}
function M.sound(lang,v,id)
 local name='XL_'..lang..'_'..v..'_'..id;local o=sounds[name]
 if valid(o)then return o end
 o=StaticFindObject(M.DIR..lang..'/'..name..'.'..name)
 if valid(o)then sounds[name]=o;return o end
end
local gs
local function toast(text,color,sec)
 local f=io.open(M.TOAST,'a');if not f then return end
 local tx=tostring(text):gsub('|','/')
 f:write(string.format('%s|%s|%d\n',tx,color,sec));f:close()
end
-- one line: returns its duration or nil
function M.say(mesh,v,lang,id,who,color)
 if not(v and id and valid(mesh))then return nil end
 local s=M.sound(lang,v,id);if not valid(s)then return nil end
 gs=valid(gs)and gs or StaticFindObject('/Script/Engine.Default__GameplayStatics');if not valid(gs)then return nil end
 local ok=pcall(function()gs:SpawnSoundAttached(s,mesh,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,M.VOLUME,1,0,nil,nil,true)end)
 if not ok then return nil end
 local d=2;pcall(function()d=s:GetPropertyValue('Duration')end);d=math.max(.4,math.min(12,type(d)=='number'and d or 2))
 wr(M.QUIET_FILE,tostring(os.time()+math.ceil(d)+1))
 local tx=D.text[v]and D.text[v][id]
 if tx and tx~=''then toast((NAME[M.family(v)]or'?')..': '..tx,color or'1,.85,.35',math.max(2,math.ceil(d)+1))end
 M.lines=(M.lines or 0)+1;if M.lines<=30 then log('CHAR_DIALOG '..tostring(who)..' '..v..'_'..id..string.format(' (%.1f s)',d))end
 return d
end
local queue={}
local function later(at,fn)queue[#queue+1]={at=at,fn=fn}end
local function run(now)
 local keep={}
 for _,q in ipairs(queue)do if now>=q.at then pcall(q.fn)else keep[#keep+1]=q end end
 queue=keep
end
local function body(a)local m=prop(a,'Mesh');return valid(m)and m or nil end
-- first speaker, then the answer once the first line ends
local function exchange(m1,v1,l1,f2,m2,v2,l2,f1,now,chance)
 local id1=M.pick(v1,f2);local d1=M.say(m1,v1,l1,id1,'first','1,.85,.35')
 if not d1 then return false end
 if not m2 or math.random()>(chance or 1)then return true end
 later(now+d1+M.REPLY,function()
  if not valid(m2)then return end
  M.say(m2,v2,l2,M.pick(v2,f1),'answer','.45,.85,1')
 end)
 return true
end
local st={fightAt=0,inFight=false,lastFight=-1e9,lastRush=-1e9}
M.st=st
-- called from goku_companions api.tick (game thread) with the live companions
function M.tick(list,vt,pawn)
 run(vt)
 if not M.on()then return end
 local pvv,pl=M.player();if not pvv then return end
 local pm=body(pawn);if not pm then return end
 local pf=M.family(pvv)
 local P;pcall(function()P=pawn:K2_GetActorLocation()end)
 local friends={}
 for _,e in ipairs(list or{})do
  if e.friend and e.voice and valid(e.actor)then
   local near=true
   if P then pcall(function()local A=e.actor:K2_GetActorLocation();near=(A.X-P.X)^2+(A.Y-P.Y)^2+(A.Z-P.Z)^2<M.NEAR*M.NEAR end)end
   if near then friends[#friends+1]=e end
  end
 end
 -- fight start
 if vt>=st.fightAt then st.fightAt=vt+1
  local f=(rd(M.FIGHT_FILE)or''):match('^(%d)');local inF=f=='1'
  if inF and not st.inFight and #friends>0 and vt-st.lastFight>=M.COOL_FIGHT then
   local e=friends[math.random(#friends)];local cm=body(e.actor)
   if cm and exchange(pm,pvv,pl,M.family(e.voice.variant),cm,e.voice.variant,e.voice.lang,pf,vt,1)then st.lastFight=vt;st.lastRush=vt end
  end
  st.inFight=inF
 end
 -- companion rush / duo start
 for _,e in ipairs(friends)do
  local rush=e.rushS~=nil
  if rush and not e.dlgRush and vt-st.lastRush>=M.COOL_RUSH then
   local cm=body(e.actor)
   if cm and exchange(cm,e.voice.variant,e.voice.lang,pf,pm,pvv,pl,M.family(e.voice.variant),vt,M.REPLY_CHANCE*.6)then st.lastRush=vt end
  end
  e.dlgRush=rush
  if e.duoUntil and e.duoUntil~=e.dlgDuo then
   e.dlgDuo=e.duoUntil
   if vt-st.lastRush>=8 then local cm=body(e.actor)
    if cm and exchange(pm,pvv,pl,M.family(e.voice.variant),cm,e.voice.variant,e.voice.lang,pf,vt,M.REPLY_CHANCE)then st.lastRush=vt end
   end
  end
 end
end
-- fusion dance partner voice set: same tier as the player's form
local GOKU_TO_VEGETA={['21']='V002061',['22']='V002032',['23']='V002061',['33']='V002050',['41']='V002262',['43']='V002063',['50']='V002063',['51']='V002063'}
local VEGETA_TO_GOKU={V002061='21',V002031='21',V002032='22',V002050='33',V002262='41',V002063='43'}
-- called from goku_fusion_dance M.start (game thread): mesh = the dancing body, vegetaRole = player is Vegeta, from = form before
function M.fusion(mesh,vegetaRole,from)
 if not M.on()then return end
 local okV,CV=pcall(require,'goku_companion_voice');if not okV then return end
 local _,l=M.player();local v=CV.variant(from or'Base')
 local partner=vegetaRole and(VEGETA_TO_GOKU[v]or'00')or(GOKU_TO_VEGETA[v]or'V002060')
 local pf=vegetaRole and'Vegeta'or'Goku';local qf=vegetaRole and'Goku'or'Vegeta'
 local id=M.pick(v,qf);if not(D.dialog[v]and D.dialog[v][qf])then id=nil end -- only a line that names the partner
 local d=M.say(mesh,v,l,id,'fusion','1,.85,.35');if not d then return end
 local okT,Travel=pcall(require,'goku_travel_guard');if not okT then return end
 local t0=os.clock()
 Travel.loop(100,function()
  if os.clock()-t0<d+M.REPLY then return false end
  local pid=D.dialog[partner]and D.dialog[partner][pf]and M.pick(partner,pf)
  if pid and valid(mesh)then local s=M.sound(l,partner,pid);local dur=9;pcall(function()dur=s:GetPropertyValue('Duration')end)
   if valid(s)and type(dur)=='number'and dur<=3.5 then M.say(mesh,partner,l,pid,'fusion partner','.45,.85,1')end end
  return true
 end)
end
return M
