-- Claude 2026-11-05 job 1150 QUEST_BOARD (user 22:13 'rakip gorev tahtasi olsun ama o panel bir tusla acilip kapatilsin').
-- N toggles a panel (left side of the native Player_HUD_C canvas, like goku_radar / goku_target_hud) listing the 5 strongest living
-- rivals currently on the map, by the same power rating goku_tempo uses (sqrt(maxHP) * sqrt(best damage)), with name, power, distance
-- and how they compare to us. While the panel is open it refreshes every 5 s (one FindAllOf pass of the 3 enemy classes per refresh).
-- Rivals that were on the list are remembered; when one of them dies (dead flags, or it vanishes after being close to us with low health)
-- the quest counts as done: toast GOREV TAMAMLANDI and a reward request for GokuMod (Mods/GokuMod/quest_reward.txt "<seq> <name>"):
-- GokuMod (goku_world_fun) gives a senzu if you carry none, otherwise a permanent +1 % power (capped, Mods/GokuMod/quest_power.txt).
-- The panel is ignored while Ctrl / Shift / Alt are held, in photo mode and in menus (mouse cursor on). Display only, no balance change
-- except the reward. Off: Mods/GokuKameMenu/quest_board.txt = off (the key does nothing then). Key: Mods/GokuKameMenu/quest_board_key.txt
-- (UE key name, default N; N is only used inside photo mode, where this panel is blocked anyway).
local M={FILE='Mods/GokuKameMenu/quest_board.txt',KEY_FILE='Mods/GokuKameMenu/quest_board_key.txt',REWARD='Mods/GokuMod/quest_reward.txt',
 TOP=5,REFRESH=5,W=360,ROW=22,CLASSES={'Dajir_Character_C','ALS_BaseCharacter_C','Insect_Character_C'}}
local Travel=require('goku_travel_guard')
-- Claude 2026-11-19 job 1601 QUEST_FADE (user: 'metinler saydam acilip ayni sekilde kapansin'): N opens the panel with a 0.25 s fade in
--  (slides in a few pixels from the left) and closes it with a 0.3 s fade out (goku_fx_present); rounded background, text outline.
--  Same rows, same refresh, same key. A map change drops the panel handle and the fade (Travel.listen) without touching them.
local FX=require('goku_fx_present')
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(x)return type(x)=='number'and x==x and math.abs(x)<math.huge end
local function readLine(path)local f=io.open(path,'r');if not f then return nil end;local s=f:read('*l');f:close();return s end
local log=function()end

-- ---------- pure helpers (tested) ----------
local damageKeys={'Damage','MeleeDamage','BeamDamage','BigProjectileDamage','MultiProjectileDamage','ArrowProjectileDamage','ExtinctionDamage'}
function M.rating(hp,dmg)if not(finite(hp)and finite(dmg))or hp<=0 or dmg<=0 then return end;local r=math.sqrt(hp)*math.sqrt(dmg);if finite(r)and r>0 then return r end end
function M.dead(a)return prop(a,'dead?')==true or prop(a,'IsDead')==true or prop(a,'IsDead?')==true or prop(a,'AIHealthEmpty')==true end
function M.hp(a)for _,k in ipairs({'Health','HealthAI','Health64'})do local v=prop(a,k);if finite(v)then return v end end end
function M.maxHp(a,cur)for _,k in ipairs({'HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','HealthMax64'})do local v=prop(a,k);if finite(v)and v>0 then return v end end;return cur end
function M.power(a)
 if M.dead(a)then return end
 local cur=M.hp(a);if not cur or cur<=0 then return end
 local hp=M.maxHp(a,cur)
 local best=0;for _,k in ipairs(damageKeys)do local v=prop(a,k);if finite(v)and v>best then best=v end end
 return M.rating(hp,best),cur/math.max(hp,cur)
end
function M.short(n)
 if not finite(n)then return'?'end
 if n>=1e12 then return string.format('%.2e',n)elseif n>=1e9 then return string.format('%.1fB',n/1e9)elseif n>=1e6 then return string.format('%.1fM',n/1e6)elseif n>=1e3 then return string.format('%.1fK',n/1e3)end
 return tostring(math.floor(n))
end
function M.niceName(full)
 local s=tostring(full or'')
 s=s:match('[%.:]([^%.:]+)$')or s:match('(%S+)$')or s
 s=s:gsub('_C_%d+$',''):gsub('_C$',''):gsub('^BP_',''):gsub('^B_',''):gsub('^Char_',''):gsub('_%d+$','')
 s=s:gsub('_',' '):gsub('%s+',' '):gsub('^%s+',''):gsub('%s+$','')
 if s==''then s='RAKIP'end
 if #s>20 then s=s:sub(1,20)end
 return s:upper()
end
-- rows = {{name=,pr=,dist=}...}; returns the TOP strongest, strongest first
function M.top(rows,n)
 table.sort(rows,function(a,b)if a.pr~=b.pr then return a.pr>b.pr end return(a.dist or 0)<(b.dist or 0)end)
 local out={};for i=1,math.min(n or M.TOP,#rows)do out[i]=rows[i]end;return out
end
function M.vs(me,pr)
 if not(finite(me)and finite(pr))or me<=0 or pr<=0 then return''end
 local r=pr/me
 if r>=1.1 then return string.format('x%s guclu',r>=1e4 and string.format('%.1e',r)or string.format('%.3g',r))end
 if r<=1/1.1 then return string.format('x%s zayif',(1/r)>=1e4 and string.format('%.1e',1/r)or string.format('%.3g',1/r))end
 return'esit'
end

-- ---------- state ----------
local open=false
local st=nil
local serial=0
local listed={}     -- full name -> {actor=,name=,nice=,near=,low=,at=}
local doneSet={}    -- full name -> true (one reward per rival)
local done=0
local nextRefresh=0
local rows={}
local seq=0
do local f=io.open(M.REWARD,'r');if f then for l in f:lines()do local n=tonumber(l:match('^(%d+)'));if n and n>seq then seq=n end end;f:close()end end
local anim=nil -- job 1601: fade record (pure Lua, no handles)
Travel.listen(function()st=nil;listed={};rows={};nextRefresh=0;anim=nil end)

local function hud()
 local ok,list=pcall(FindAllOf,'Player_HUD_C');if not ok then return end
 for _,o in ipairs(list or{})do if valid(o)and o:IsInViewport()then return o end end
end
local function vis(w,on)pcall(function()w:SetVisibility(on and 3 or 1)end)end
local function brush(w,c,a)pcall(function()w:SetBrushColor({R=c.R,G=c.G,B=c.B,A=a or 1})end)end
local function build()
 local h=hud();if not h then return end
 local canvas=prop(h,'CanvasPanel_0');local outer=prop(h,'WidgetTree');if not(valid(canvas)and valid(outer))then return end
 serial=serial+1
 local function node(kind,nm)local o=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),outer,FName('GokuQuest_'..nm..'_'..serial),0,0,false,false,nil);assert(valid(o),'quest board '..kind);return o end
 local function place(s,ax,ay,al,x,y,w,hh,z)s:SetMinimum({X=ax,Y=ay});s:SetMaximum({X=ax,Y=ay});s:SetAlignment(al);s:SetPosition({X=x,Y=y});s:SetSize({X=w,Y=hh});s:SetZOrder(z or 0)end
 local function child(root,kind,nm,x,y,w,hh,z)local o=node(kind,nm);local s=root:AddChildToCanvas(o);place(s,0,0,{X=0,Y=0},x,y,w,hh,z);vis(o,true);return o,s end
 local function label(root,nm,x,y,w,hh,size)
  local t=child(root,'TextBlock',nm,x,y,w,hh,5)
  pcall(function()local f=t:GetPropertyValue('Font');f.Size=size;t:SetFont(f)end)
  FX.styleText(t,size) -- job 1601: soft shadow + thin outline
  pcall(function()t:SetColorAndOpacity({SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0})end)
  return t
 end
 local H=44+M.TOP*M.ROW+26
 local panel=node('CanvasPanel','Panel');local ps=canvas:AddChildToCanvas(panel)
 place(ps,0,.5,{X=0,Y=.5},24,-40,M.W,H,57);vis(panel,false)
 local bg=child(panel,'Border','Bg',0,0,M.W,H,0);brush(bg,{R=.02,G=.03,B=.06},.78)
 pcall(function()local br=bg:GetPropertyValue('Background');br.DrawAs=4;br.OutlineSettings.CornerRadii={X=8,Y=8,Z=8,W=8};br.OutlineSettings.RoundingType=0;bg:SetBrush(br);brush(bg,{R=.02,G=.03,B=.06},.78)end) -- job 1601 rounded
 local edge=child(panel,'Border','Edge',0,0,M.W,2,1);brush(edge,{R=1,G=.75,B=.2},.9)
 local s={hud=h,panel=panel,lines={},rec={w=panel,vis=1}} -- job 1601: rec = fade cache of the panel
 s.title=label(panel,'Title',10,6,M.W-20,22,14)
 for i=1,M.TOP do s.lines[i]=label(panel,'Row'..i,10,34+(i-1)*M.ROW,M.W-20,M.ROW,12)end
 s.foot=label(panel,'Foot',10,40+M.TOP*M.ROW,M.W-20,20,11)
 pcall(function()s.title:SetText(FText('RAKIP PANOSU (N: kapat)'))end)
 st=s;log('QUEST_BOARD panel ready')
end
local function clear()if st and valid(st.panel)then pcall(function()st.panel:RemoveFromParent()end)end;st=nil end

local function writeReward(n)
 seq=seq+1
 local f=io.open(M.REWARD,'a');if f then f:write(seq..' '..tostring(n):gsub('%s','_')..'\n');f:close()end
end
local function toast(t,c,s)local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write(t..'|'..(c or'1,.85,.25')..'|'..(s or 4)..'\n');f:close()end end

local function player()
 local pc=FindFirstOf('PlayerController');if not valid(pc)then return end
 local pawn;pcall(function()pawn=pc:K2_GetPawn()end);if not valid(pawn)then return end
 local ground=prop(pawn,'PlayerReference');if not valid(ground)then ground=pawn end
 return pc,pawn,ground
end
local function myPower(ground)
 local T=package.loaded['goku_tempo'];local c=T and T.comparison
 if c and finite(c.player)and c.player>0 then return c.player end
 local hp=prop(ground,'HealthMaximumPlayer');local best=0
 for _,k in ipairs(damageKeys)do local v=prop(ground,k);if finite(v)and v>best then best=v end end
 return M.rating(hp,best)
end
-- quest completion check for listed rivals (runs every refresh, panel open or not, only for remembered rivals)
local function checkDone(P)
 for full,e in pairs(listed)do
  if not doneSet[full]then
   local finished=false
   if not valid(e.actor)then finished=e.near and e.low
   elseif M.dead(e.actor)then finished=true end
   if finished then
    doneSet[full]=true;done=done+1;writeReward(e.nice)
    toast('GOREV TAMAMLANDI: '..e.nice..' yenildi! Odul geliyor','1,.85,.25',5);log('QUEST_BOARD done '..e.nice)
   end
   if finished or not valid(e.actor)then listed[full]=nil end
  end
 end
end
local function refresh()
 local pc,pawn,ground=player();if not pc then rows={};return end
 local P;pcall(function()P=pawn:K2_GetActorLocation()end);if not P then return end
 checkDone(P)
 local seen,all={},{}
 local pn,gn='',''
 pcall(function()pn=pawn:GetFullName()end);pcall(function()gn=ground:GetFullName()end)
 for _,cls in ipairs(M.CLASSES)do
  local ok,list=pcall(FindAllOf,cls)
  for _,a in ipairs(ok and list or{})do
   local full='';pcall(function()full=a:GetFullName()end)
   if full~=''and not seen[full]and full~=pn and full~=gn and not full:find('Default__',1,true)and not full:find('MannequinCharacter_C',1,true)then
    seen[full]=true
    local friend=false;pcall(function()friend=a:ActorHasTag(FName('GokuCompanion'))or a:ActorHasTag(FName('GokuDummy'))end)
    if not friend then
     local pr,frac=M.power(a)
     if pr then
      local d;pcall(function()local q=a:K2_GetActorLocation();d=math.sqrt((q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2)end)
      all[#all+1]={actor=a,full=full,name=M.niceName(full),pr=pr,dist=d or 0,frac=frac or 1}
     end
    end
   end
  end
 end
 rows=M.top(all,M.TOP)
 for _,r in ipairs(rows)do
  local e=listed[r.full]or{actor=r.actor,nice=r.name}
  e.actor=r.actor;e.near=(r.dist or 1e9)<8000;e.low=(r.frac or 1)<.3;listed[r.full]=e
 end
 -- remembered rivals that dropped out of the top list keep being watched only while valid
 for full,e in pairs(listed)do if valid(e.actor)then local pr,frac=M.power(e.actor);if pr then
  local d;pcall(function()local q=e.actor:K2_GetActorLocation();d=math.sqrt((q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2)end)
  e.near=(d or 1e9)<8000;e.low=(frac or 1)<.3 end end end
 local me=myPower(ground)
 if st then
  for i=1,M.TOP do
   local r=rows[i];local txt=''
   if r then txt=string.format('%d. %s  |  GUC %s  |  %.0f m  %s',i,r.name,M.short(r.pr),(r.dist or 0)/100,M.vs(me,r.pr))end
   pcall(function()st.lines[i]:SetText(FText(txt))end)
  end
  pcall(function()st.foot:SetText(FText(#rows==0 and'Haritada rakip yok'or('Listedeki bir rakibi yen = odul   |   Tamamlanan: '..done)))end)
 end
end

local keyCache={}
local function down(pc,n)local k=keyCache[n];if not k then k={KeyName=FName(n)};keyCache[n]=k end;local ok,d=pcall(function()return pc:IsInputKeyDown(k)end);return ok and d==true end
local qbPC -- CLAUDE 2433 QUEST_PC (PERF 'goku_quest_board 215-257 ms / 1865 calls' per 60 s): the PlayerController is kept between rounds;
--  FindFirstOf (a walk over the object array) only when the kept one is gone, and never across a world change (Travel.listen below)
local en={on=true,key='N',at=-99}
local was=false
local function tick()
 local now=os.clock()
 if now-en.at>=2 then en.at=now
  en.on=not((readLine(M.FILE)or''):lower():match('^%s*off'))
  local k=(readLine(M.KEY_FILE)or''):match('^%s*(%S+)');en.key=k or'N'
  pcall(function()local KB=require('goku_keybinds');en.key=KB.ue('board',en.key);en.kbm=KB.hasMods('board')end) -- CLAUDE 2650 KEYBINDS: a changed key wins over quest_board_key.txt (live)
 end
 if not en.on then if open then open=false;if st then M._fadeHide()end end;return end -- job 1601: fades out
 local pc=qbPC;if not valid(pc)then pc=FindFirstOf('PlayerController');qbPC=pc end;if not valid(pc)then qbPC=nil;return end -- CLAUDE 2433
 local d=down(pc,en.key)
 local edge=d and not was;was=d
 local blocked=Travel.photoActive()or prop(pc,'bShowMouseCursor')==true
 if edge and not blocked and(en.kbm and require('goku_keybinds').modsHeld(pc,'board',down)or not en.kbm and not(down(pc,'LeftControl')or down(pc,'RightControl')or down(pc,'LeftShift')or down(pc,'RightShift')or down(pc,'LeftAlt')or down(pc,'RightAlt')))then -- CLAUDE 2650 KEYBINDS
  open=not open;nextRefresh=0;log('QUEST_BOARD '..(open and'open'or'closed'))
 end
 if open and not blocked then
  if st and(not valid(st.panel)or not valid(st.hud)or not st.hud:IsInViewport())then clear()end
  if not st then local ok,why=pcall(build);if not ok then log('QUEST_BOARD build failed: '..tostring(why))end end
  if st then M._fadeShow()end -- job 1601: fade in (no-op while shown)
 elseif st then M._fadeHide()end
 -- refresh while open; while closed, only keep checking remembered rivals (cheap, no FindAllOf)
 if now>=nextRefresh then
  nextRefresh=now+M.REFRESH
  if open then refresh()
  elseif next(listed)then local pc2,pawn=player();local P;if pawn then pcall(function()P=pawn:K2_GetActorLocation()end)end;if P then checkDone(P)end end
 end
end
-- job 1601 fade: show / hide only change the Lua record; fadeStep (40 ms) writes the panel's opacity while it changes
function M._fadeShow()local now=os.clock();if not anim then anim=FX.new(now,{slide=0})else FX.show(anim,now)end end
function M._fadeHide()if anim then FX.hide(anim,os.clock())end end
local function fadeStep()
 if not(st and anim and st.rec)then return end
 local now=os.clock();local al=FX.alpha(anim,now)
 if anim.state=='hold'and st.rec.al==1 and st.rec.vis==3 then return end
 if not valid(st.panel)then return end
 if anim.state=='gone'then FX.apply(st.rec,0);anim=nil;return end
 FX.apply(st.rec,al,-(1-al)*14,0)
end
M._fadeStep=fadeStep;M._build=build;M._st=function()return st end;M._anim=function()return anim end
local started=false
function M.start(logger)
 if started then return end;started=true;log=logger or log
 Travel.loop(100,function()local ok,why=pcall(tick);if not ok then log('QUEST_BOARD tick: '..tostring(why))end end,'goku_quest_board')
 Travel.loop(40,function()local ok,why=pcall(fadeStep);if not ok then log('QUEST_BOARD fade: '..tostring(why))end end,'goku_quest_board') -- job 1601
 Travel.listen(function()qbPC=nil end) -- CLAUDE 2433: no PlayerController handle from the old world
 log('QUEST_BOARD ready (N: rakip panosu)')
end
M._tick=tick;M._refresh=refresh;M._state=function()return{open=open,rows=rows,listed=listed,done=done,seq=seq}end
return M
