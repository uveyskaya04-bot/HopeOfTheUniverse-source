-- Claude 2026-11-05 job 943 (fork U, idea 'Hiperbolik Zaman Odasi', no own map yet): TIME_CHAMBER. Shift+F11 enters / leaves the
-- chamber mode, only outside a fight (a rest point). Inside, the world runs at 1/4 speed (GameplayStatics SetGlobalTimeDilation .25)
-- while our own walking / flight body gets CustomTimeDilation 4, so we move at normal speed and everything else is slow.
-- Training: every hit on the training dummy (Numpad 8, tag GokuDummy) while inside gives +0.02 % power for good, at most +3 % per day
-- (calendar day), saved in Mods/GokuMod/time_chamber.txt ("factor date gainedToday"), applied always through _G.GokuExtraPower.
-- Leaving / a map change / a fight start restores time 1 and our body 1. Later a real chamber map: set M.MAP to its world name
-- (only allowed there). Off: Mods/GokuMod/u_chamber.txt = off (mode closes; the earned bonus stays unless the file says 'reset').
local M={WORLD=.25,PER_HIT=.0002,DAY_CAP=.03,TOTAL_CAP=10,FILE='Mods/GokuMod/time_chamber.txt',MAP=nil}
function M.parse(text)
 local f,d,g=(text or''):match('^%s*([%d%.eE%+]+)%s+(%S+)%s+([%d%.eE%+%-]+)')
 return math.max(1,math.min(M.TOTAL_CAP,tonumber(f)or 1)),d or'',tonumber(g)or 0
end
-- the day's gain is linear on the factor the day started with (dayBase * (1 + gained)), so the daily cap is exact
function M.gain(factor,gained,hits)
 local add=0
 for _=1,hits do if gained+add>=M.DAY_CAP then break end;add=math.min(M.DAY_CAP-gained,add+M.PER_HIT)end
 local dayBase=factor/(1+gained)
 return math.min(M.TOTAL_CAP,dayBase*(1+gained+add)),gained+add,add
end
function M.start(api,U)
 local Travel=require('goku_travel_guard')
 local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
 local st={on=false,hits=0,lastHp=nil,dummy=nil}
 local factor,day,gained=M.parse(U.readAll(M.FILE))
 if U.readLine('Mods/GokuMod/u_chamber.txt')=='reset'then factor,gained=1,0 end
 local function today()local ok,d=pcall(os.date,'%Y-%m-%d');return ok and d or'?'end
 local function save()U.writeAll(M.FILE,string.format('%.9f %s %.9f\n',factor,day,gained))end
 pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then factor,day,gained=M.parse(U.readAll(M.FILE));U.setFactor('chamber',factor)end end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot
 U.setFactor('chamber',factor)
 local function bodies()local _,pawn,owner=U.player();local out={};if U.valid(pawn)then out[#out+1]=pawn end;if U.valid(owner)and owner~=pawn then out[#out+1]=owner end;return out end
 local function setTime(world,own)
  local pc=U.player();if gs and U.valid(pc)then pcall(function()gs:SetGlobalTimeDilation(pc,world)end)end
  for _,b in ipairs(bodies())do U.set(b,'CustomTimeDilation',own)end
 end
 local function leave(why)
  if not st.on then return end
  st.on=false;setTime(1,1);save()
  U.toast('ZAMAN ODASI kapandi'..(why and(' ('..why..')')or'')..string.format(' | kalici guc x%.4f',factor),'.6,.8,1',4)
  U.log('CHAMBER off '..tostring(why))
 end
 Travel.listen(function()if st.on then st.on=false;U.log('CHAMBER travel reset')end end) -- a new world starts at time 1
 local function worldName()local pc=U.player();local ok,n=pcall(function()return pc:GetWorld():GetFName():ToString()end);return ok and n or''end
 U.bind(U.KEY.SHIFT_F11,'SHIFT',function()
  if not U.on('chamber')then return end
  if st.on then leave();return end
  if U.fight()then U.toast('ZAMAN ODASI: once dovusu bitir (dinlenme noktasi gerekli)','1,.6,.3',3);return end
  if M.MAP and worldName()~=M.MAP then U.toast('ZAMAN ODASI sadece kendi haritasinda','1,.6,.3',3);return end
  st.on=true;st.lastHp=nil;setTime(M.WORLD,1/M.WORLD)
  U.toast(string.format('ZAMAN ODASI acik: dunya x%.2f | Numpad 8 kukla ile antrenman (bugun +%.2f%%/%g%%)',M.WORLD,gained*100,M.DAY_CAP*100),'.6,.8,1',5)
  U.log('CHAMBER on')
 end)
 local function findDummy()
  local core=rawget(_G,'GokuDebugCore');if not core or not core.owned then return end
  local ok,list=pcall(core.owned);if not ok then return end
  for _,o in ipairs(list or{})do if U.valid(o.actor)then
   local tagged=false
   pcall(function()local raw=o.actor:GetPropertyValue('Tags')
    local function chk(v)local ok2,x=pcall(function()return v:get()end);if ok2 then v=x end;local s=type(v)=='string'and v or v:ToString();if s=='GokuDummy'then tagged=true end end
    if type(raw)=='table'and rawget(raw,'ForEach')==nil then for _,v in ipairs(raw)do chk(v)end elseif raw then raw:ForEach(function(_,v)chk(v)end)end end)
   if tagged then return o.actor end end end
 end
 local nextFind=0
 U.loop(250,function()
  if not U.on('chamber')then if st.on then leave('kapali')end;return end
  if not st.on then return end
  if U.fight()and not st.dummy then leave('dovus');return end
  setTime(M.WORLD,1/M.WORLD) -- keep it (the game or a form change may reset our body)
  local now=os.clock()
  if not U.valid(st.dummy)and now>=nextFind then nextFind=now+2;st.dummy=findDummy();st.lastHp=nil end
  if not U.valid(st.dummy)then st.dummy=nil;return end
  local hp=U.num(U.prop(st.dummy,'Health'))or U.num(U.prop(st.dummy,'HealthAI'));if not hp then return end
  if st.lastHp and hp<st.lastHp then
   local d=today();if d~=day then day=d;gained=0 end
   local add;factor,gained,add=M.gain(factor,gained,1)
   st.hits=st.hits+1
   if add>0 then U.setFactor('chamber',factor)end
   if st.hits%25==0 then save();U.toast(string.format('ZAMAN ODASI: %d vurus | kalici guc x%.4f%s',st.hits,factor,gained>=M.DAY_CAP and' (gunluk sinir doldu)'or''),'.6,.8,1',3)end
  end
  st.lastHp=hp
 end)
end
return M
