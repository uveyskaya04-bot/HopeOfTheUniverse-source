-- Claude 2026-11-05 job 760 TOAST: short messages on the native player HUD (Player_HUD_C CanvasPanel_0), top-centre, up to 4 lines,
-- plus one multi-line panel (fight summary) and one fixed label (rival power). Other Lua states append "text|R,G,B|seconds" lines to
-- Mods/GokuKameMenu/toast.txt; this module reads and empties it every 0.5 s. Game-thread work only through goku_travel_guard.loop.
-- Claude 2026-11-19 job 1600 TOAST_FADE (user: 'ayar menusu haric diger metinler biraz daha estetik olsun; direk acilmak yerine saydam
--  acilip ayni sekilde kapansin'): every text of this module (toast lines, SAVAS OZETI / key guide panel, rival label, big line, Shenron
--  wish menu) now fades in (0 -> 1 in 0.25 s, small slide up) and fades out (1 -> 0 in 0.3 s) through goku_fx_present, each on a
--  semi-transparent dark rounded box with padding, soft shadow + thin outline, colours snapped to one palette per message type. Lines
--  stack top-down without overlap and glide into place when one above leaves. The loop runs every 40 ms but touches widgets only while
--  something is shown or fading. Same API (push / panel / label / passiveAlerts), same texts, same durations.
--  RADAR_NOTICES (user, same day: 'dragonball radarindaki nesneler icin cikan bildirimler haritanin altinda olsun'): the notices about
--  radar objects (dragon balls, senzu, costume pieces, the dragon hunt distance line) stack DOWNWARD right under the radar (goku_radar.anchor(),
--  follows its position / size); when the radar is off or hidden they use the normal top-centre lines. Other toasts do not move.
--  Map change: Travel.listen drops every widget handle (also the ones mid-fade) without touching them; the next tick builds new ones.
local M={FILE='Mods/GokuKameMenu/toast.txt',MAX=4,RMAX=3}
local Travel=require('goku_travel_guard')
local FX=require('goku_fx_present')
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local queue,lines,rlines,state={},{},{},nil
local plines={} -- job 1620: passive trigger lines (left-middle)
local panelText,panelUntil,labelText=nil,0,nil
-- Claude 2026-11-15 job 1511: '@big@text' = one large centre line (Shenron rival result), '@menu@a // b // c' = one multi-line block
--  (the Shenron wish menu, top to bottom); seconds 0 or text ' ' clears it
local bigText,bigUntil,menuText,menuUntil=nil,0,nil,0
local serial=0;local log=function()end
local WHITE={R=.95,G=.95,B=1}
-- job 1600 layout (HUD canvas units, 1920 x 1080 design)
M.TOP=100;M.STEP=42;M.SIZE=19     -- top-centre lines
M.RSTEP=32;M.RSIZE=14;M.RGAP=8    -- lines under the radar
M.MENU_Y=284;M.BIG_Y=330;M.PANEL_X=40;M.PANEL_Y=260;M.PANEL_WRAP=600
-- Claude 2026-11-19 job 1620 PASSIVE_LEFT (user: 'pasif tetiklenince cikan bildirim ekranin sol ortasinda olsun, %30 kucuk'): the passive
--  trigger lines (slots hero2 = hero / companion passives, passive = form / costume passive, ue = Ultra Ego; the PASIF BILDIRIMLERI slots)
--  stack downward at the LEFT-MIDDLE of the screen (anchored to the left edge / vertical centre, so on screen at any resolution), at 70 %
--  size (font 19 -> 13, padding, line step). Same fade, same texts, same durations; every other toast stays where it was.
M.LEFT_X=24;M.LEFT_Y=-60;M.LSTEP=30;M.LSIZE=13;M.LMAX=3;M.LPAD={10,4,10,5}
-- radar object notices (matched on the unchanged message text; the text itself is never changed)
M.RADAR_PATTERNS={'^Bu gezegende %d+ EJDERHA TOPU var','^EJDERHA TOPU %d+/7','SENZU FASULYESI parliyor','^SENZU FASULYESI alindi',
 '^Zaten bir senzun var','^Senzu kesesi dolu','KOSTUM PARCASI','^EJDERHA: %d+ m','^ODUL: %d+ m','^ODUL yere dustu','bu haritada bekliyor'} -- CLAUDE 2370: dropped Shenron reward notices
-- CLAUDE 2553 RADAR_NOTICES: RADAR BILDIRIMLERI KAPALI (Mods/GokuKameMenu/radar_notices.txt = off) drops the radar object notices
--  (M.isRadar texts, plain or @slot@) before they are queued; read at most once a second. Everything else is unchanged.
M.RADAR_NOTICE_FILE='Mods/GokuKameMenu/radar_notices.txt'
local rnC={at=-10,on=true}
function M.radarNotices()
 local now=os.clock()
 if now-rnC.at>=1 or now<rnC.at then rnC.at=now;local v
  pcall(function()local f=io.open(M.RADAR_NOTICE_FILE,'r');if f then v=f:read('*l');f:close()end end)
  rnC.on=((v or''):lower():match('^%s*off'))==nil end
 return rnC.on
end
function M.isRadar(text)
 if type(text)~='string'then return false end
 for _,p in ipairs(M.RADAR_PATTERNS)do if text:find(p)then return true end end
 return false
end
local function radarAnchor()
 local R=package.loaded['goku_radar'];if type(R)~='table'or type(R.anchor)~='function'then return nil end
 local ok,a=pcall(R.anchor);if ok and type(a)=='table'and tonumber(a.x)and tonumber(a.y)then return a end
end
M.radarAnchor=radarAnchor
-- Claude 2026-11-07 job 1402b PASSIVE_ALERTS (user 23:09): AYARLAR > OYNANIS > PASIFLER 'PASIF BILDIRIMLERI' (Mods/GokuKameMenu/
--  passive_alerts.txt, 'off' = off, default on). KAPALI drops the in-place passive lines: slot hero2 (hero passives, jobs 1397-1400),
--  passive ('Pasif: ...' form / costume passive) and ue (Ultra Ego). The passives keep working and keep logging.
M.ALERT_FILE='Mods/GokuKameMenu/passive_alerts.txt';M.PASSIVE_SLOTS={hero2=true,passive=true,ue=true}
-- Claude 2026-11-19 job 1656 FORM_TIMER: slot formtimer (GokuMod goku_form_mastery, the current form's mastery countdown, once per second)
--  uses the same left-middle stack as the passive lines, but is not part of PASIF BILDIRIMLERI (own switch FORM SAYACI)
M.SIDE_SLOTS={formtimer=true}
local alertC={at=-10,on=true}
function M.passiveAlerts()
 local now=os.clock()
 if now-alertC.at>=1 or now<alertC.at then alertC.at=now;local v
  pcall(function()local f=io.open(M.ALERT_FILE,'r');if f then v=f:read('*l');f:close()end end)
  alertC.on=((v or''):lower():match('^%s*off'))==nil end
 return alertC.on
end
-- a shown line (main or radar list) with this slot / text
local function findShown(slot,text)
 for _,list in ipairs({lines,rlines,plines})do for _,l in ipairs(list)do
  if(slot and l.slot==slot)or(not slot and l.text==text)then return l end end end
end
function M.push(text,color,seconds)
 if type(text)~='string'or text==''then return end
 if not M.radarNotices()and M.isRadar((text:gsub('^@[%w_]+@','')))then return end -- CLAUDE 2553 RADAR_NOTICES KAPALI
 local now=os.clock()
 -- job 1033 (user 20:06 toast spam): "@slot@text" = one line per slot, updated in place (Kaioken steps, passives, Ultra Ego)
 local slot,rest=text:match('^@([%w_]+)@(.*)$')
 if slot then
  if rest==''then return end
  if slot=='big'or slot=='menu'then -- job 1511
   local t=rest~=' 'and(seconds or 3)>0 and(rest:gsub(' // ','\n'))or nil;local u=now+(seconds or 3)
   if slot=='big'then if t then bigText=t end;bigUntil=t and u or 0 else if t then menuText=t end;menuUntil=t and u or 0 end;return -- job 1600: the old text stays while it fades out
  end
  if M.PASSIVE_SLOTS[slot]and not M.passiveAlerts()then return end -- job 1402b PASIF BILDIRIMLERI KAPALI
  local l=findShown(slot)
  if l then if l.text~=rest then l.dirty=true end;l.text=rest;l.color=color or WHITE;l.untilT=now+(seconds or 3);FX.show(l.anim,now);return end
  for _,q in ipairs(queue)do if q.slot==slot then q.text=rest;q.color=color or WHITE;q.seconds=seconds or 3;return end end
  queue[#queue+1]={text=rest,color=color or WHITE,seconds=seconds or 3,slot=slot,side=(M.PASSIVE_SLOTS[slot]or M.SIDE_SLOTS[slot])==true};return -- job 1620: side = left-middle; job 1656: + SIDE_SLOTS
 end
 for _,q in ipairs(queue)do if q.text==text then return end end
 local l=findShown(nil,text);if l then l.untilT=now+(seconds or 3);FX.show(l.anim,now);return end
 queue[#queue+1]={text=text,color=color or WHITE,seconds=seconds or 3}
end
function M.panel(text,seconds)
 local u=os.clock()+(seconds or 8)
 if type(text)=='string'and text~=''and(seconds or 8)>0 then panelText=text;panelUntil=u else panelUntil=0 end -- job 1600: '' / 0 = fade the last text out
end
function M.label(text)labelText=text end
local function clear()
 if state and valid(state.root)then pcall(function()state.root:RemoveFromParent()end)end
 state=nil
end
-- job 1600: the reset forgets the widgets (also those mid-fade) and the shown lines; it never calls a method on them
local fixed={} -- fade records of the single widgets (panel / label / big / menu): pure Lua, no handles
Travel.listen(function()state=nil;lines={};rlines={};plines={};fixed={}end) -- job 1620: + plines
local function hud()
 local ok,list=pcall(FindAllOf,'Player_HUD_C');if not ok then return end
 for _,o in ipairs(list or{})do if valid(o)and o:IsInViewport()then return o end end
end
local function build()
 local h=hud();if not h then return end
 local canvas=prop(h,'CanvasPanel_0');local outer=prop(h,'WidgetTree');if not(valid(canvas)and valid(outer))then return end
 serial=serial+1
 local function node(kind,name)
  local o=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),outer,FName('GokuToast_'..name..'_'..serial),0,0,false,false,nil)
  assert(valid(o),'toast '..kind);return o
 end
 local root=node('CanvasPanel','Root');local rs=canvas:AddChildToCanvas(root)
 rs:SetMinimum({X=0,Y=0});rs:SetMaximum({X=1,Y=1});rs:SetOffsets({Left=0,Top=0,Right=0,Bottom=0});rs:SetZOrder(60)
 pcall(function()root:SetVisibility(3)end)
 -- one box = Border (dark rounded, padded, autosized to its text) holding a TextBlock; starts hidden
 local function box(name,ax,ay,alx,x,y,size,just,wrap,pad)
  local b=node('Border',name..'Box');local s=root:AddChildToCanvas(b)
  s:SetMinimum({X=ax,Y=ay});s:SetMaximum({X=ax,Y=ay});s:SetAlignment({X=alx,Y=0});s:SetPosition({X=x,Y=y})
  pcall(function()s:SetAutoSize(true)end)
  FX.styleBox(b,nil,pad and 6 or nil,pad) -- job 1620: pad = smaller box (passive lines)
  local t=node('TextBlock',name)
  local cs=b:SetContent(t)
  pcall(function()cs:SetHorizontalAlignment(just==0 and 0 or(just==2 and 2 or 1));cs:SetVerticalAlignment(1)end)
  FX.styleText(t,size)
  pcall(function()t:SetJustification(just or 1)end)
  if wrap then pcall(function()t:SetPropertyValue('WrapTextAt',wrap)end)end
  pcall(function()b:SetVisibility(1)end);pcall(function()t:SetVisibility(3)end)
  return{w=b,t=t,s=s,vis=1}
 end
 local rows,rrows={},{}
 for i=1,M.MAX do rows[i]=box('Line'..i,.5,0,.5,0,M.TOP+(i-1)*M.STEP,M.SIZE,1)end
 for i=1,M.RMAX do rrows[i]=box('Radar'..i,0,0,0,30,300+(i-1)*M.RSTEP,M.RSIZE,0)end
 local lrows={};for i=1,M.LMAX do lrows[i]=box('Side'..i,0,.5,0,M.LEFT_X,M.LEFT_Y+(i-1)*M.LSTEP,M.LSIZE,0,nil,M.LPAD)end -- job 1620
 local panel=box('Panel',0,0,0,M.PANEL_X,M.PANEL_Y,17,0,M.PANEL_WRAP)
 local label=box('Label',1,0,1,-40,40,18,2)
 local big=box('Big',.5,0,.5,0,M.BIG_Y,46,1);local menu=box('Menu',.5,0,.5,0,M.MENU_Y,21,1) -- job 1511
 pcall(function()big.w:SetRenderTransformPivot({X=.5,Y=.5})end)
 state={root=root,rows=rows,rrows=rrows,lrows=lrows,panel=panel,label=label,big=big,menu=menu,hud=h}
 log('TOAST hud ready')
end
local function setText(rec,s,color)
 if rec.text~=s then pcall(function()rec.t:SetText(FText(s))end);rec.text=s end
 if color and rec.color~=color then FX.textColor(rec.t,color);FX.boxAccent(rec.w,color);rec.color=color end
end
-- Claude 2026-11-15 job 1520 (audit #12): read + truncate could drop a line another Lua state appended in between. Now the file is renamed to
--  toast.txt.rd first (writers append to a fresh toast.txt), the .rd copy is read and removed. A rename that fails (a writer has the
--  file open) is retried next round; after 4 failed rounds in a row the old read + truncate is used once (never stuck).
local renameFails=0
local function takeFile()
 local rd=M.FILE..'.rd'
 local f=io.open(rd,'r') -- left over from an earlier round (remove failed): read it first
 if f then local data=f:read('*a');f:close();if not os.remove(rd)then local w=io.open(rd,'w');if w then w:close()end end;if data and data~=''then return data end end
 local p=io.open(M.FILE,'r');if not p then return end;local size=p:seek('end');p:close();if not size or size==0 then return end
 if os.rename(M.FILE,rd)then
  renameFails=0;f=io.open(rd,'r');if not f then return end
  local data=f:read('*a');f:close();if not os.remove(rd)then local w=io.open(rd,'w');if w then w:close()end end
  return data
 end
 renameFails=renameFails+1;if renameFails<4 then return end;renameFails=0
 local o=io.open(M.FILE,'r');if not o then return end;local data=o:read('*a');o:close();local w=io.open(M.FILE,'w');if w then w:close()end;return data
end
local function readFile()
 local data=takeFile()
 if not data or data==''then return end
 for line in data:gmatch('[^\r\n]+')do
  local text,col,sec=line:match('^(.-)|([%d%.]+,[%d%.]+,[%d%.]+)|([%d%.]+)$')
  local color
  if col then local r,g,b=col:match('([%d%.]+),([%d%.]+),([%d%.]+)');color={R=tonumber(r),G=tonumber(g),B=tonumber(b)}else text=line end
  M.push(text,color,tonumber(sec)or 3)
 end
end
-- ---------- pure line bookkeeping (tested) ----------
local function freeRow(list,max)
 local used={};for _,l in ipairs(list)do if l.row then used[l.row]=true end end
 for i=1,max do if not used[i]then return i end end
end
-- expire / remove / activate; returns true while a line is shown or fading
function M.step(now)
 for _,list in ipairs({lines,rlines,plines})do
  for i=#list,1,-1 do local l=list[i]
   if now>=l.untilT then FX.hide(l.anim,now)end
   FX.alpha(l.anim,now)
   if FX.gone(l.anim)then table.remove(list,i)end
  end
 end
 local anchor=radarAnchor()
 local i=1
 while i<=#queue do
  local q=queue[i];local toRadar=anchor~=nil and M.isRadar(q.text)
  local list,max=lines,M.MAX;if toRadar then list,max=rlines,M.RMAX elseif q.side then list,max=plines,M.LMAX end -- job 1620
  if #list<max then table.remove(queue,i)
   q.untilT=now+q.seconds;q.anim=FX.new(now);q.row=freeRow(list,max);q.dirty=true;q.radar=toRadar;list[#list+1]=q
  else i=i+1 end
 end
 return #lines>0 or #rlines>0 or #plines>0
end
M._lists=function()return lines,rlines,queue,plines end
-- ---------- drawing ----------
local function fixedAnim(key,want,now,o)
 local a=fixed[key]
 if want then if not a then a=FX.new(now,o);fixed[key]=a else FX.show(a,now)end
 elseif a then FX.hide(a,now)end
 if a then FX.alpha(a,now);if FX.gone(a)then fixed[key]=nil;return nil end end
 return a
end
local function drawFixed(rec,a,now,text,color)
 if not a then FX.apply(rec,0);return end
 if text then setText(rec,text,color)end
 local al=FX.alpha(a,now)
 FX.apply(rec,al,0,FX.offset(a,al),a.scale and FX.scaleOf(a,al)or nil)
end
local function drawList(list,rows,now,dt,x0,y0,step,isRadar)
 local used={}
 for idx,l in ipairs(list)do
  local rec=l.row and rows[l.row]
  if rec then used[l.row]=true
   if l.dirty or rec.line~=l then setText(rec,l.text,FX.palette(l.color));rec.line=l;l.dirty=false end
   local ty=y0+(idx-1)*step
   if l.y==nil then l.y=ty else l.y=l.y+(ty-l.y)*math.min(1,dt*14)end -- glide up when a line above leaves
   if math.abs(l.y-ty)<.5 then l.y=ty end
   if rec.px~=x0 or rec.py==nil or math.abs(rec.py-l.y)>.4 then pcall(function()rec.s:SetPosition({X=x0,Y=l.y})end);rec.px,rec.py=x0,l.y end
   local al=FX.alpha(l.anim,now)
   FX.apply(rec,al,0,FX.offset(l.anim,al))
  end
 end
 for i,rec in ipairs(rows)do if not used[i]then rec.line=nil;FX.apply(rec,0)end end
end
local lastFile,lastNow,idle=0,nil,true
local lastAnchor={x=30,y=256} -- goku_radar default spot (x 30, y 40 + 190 + 26)
local C_PANEL,C_LABEL,C_BIG,C_MENU=FX.palette({R=.95,G=.9,B=.55}),FX.palette({R=1,G=.75,B=.3}),FX.palette({R=1,G=.3,B=.25}),FX.palette({R=1,G=.85,B=.2})
local function tick()
 local now=os.clock()
 local dt=lastNow and math.max(0,math.min(.2,now-lastNow))or .04;lastNow=now
 if now-lastFile>=.5 or now<lastFile then lastFile=now;pcall(readFile)end
 local any=M.step(now)
 local aP=fixedAnim('panel',panelText~=nil and now<panelUntil,now)
 local aL=fixedAnim('label',labelText~=nil,now)
 local aB=fixedAnim('big',bigText~=nil and now<bigUntil,now,{scale=.9,slide=0})
 local aM=fixedAnim('menu',menuText~=nil and now<menuUntil,now)
 local need=any or aP or aL or aB or aM
 if not need then
  -- job 1600: everything faded out: hide once, then no widget calls while idle
  if state and not idle then idle=true;if valid(state.root)and valid(state.hud)then pcall(function()for _,r in ipairs(state.rows)do r.line=nil;FX.apply(r,0)end;for _,r in ipairs(state.rrows)do r.line=nil;FX.apply(r,0)end;for _,r in ipairs(state.lrows)do r.line=nil;FX.apply(r,0)end
   FX.apply(state.panel,0);FX.apply(state.label,0);FX.apply(state.big,0);FX.apply(state.menu,0)end)end end
  return
 end
 idle=false
 if state and(not valid(state.root)or not valid(state.hud)or not state.hud:IsInViewport())then clear()end
 if not state then local ok,why=pcall(build);if not ok then log('TOAST build failed: '..tostring(why))end;if not state then return end end
 drawList(lines,state.rows,now,dt,0,M.TOP,M.STEP,false)
 drawList(plines,state.lrows,now,dt,M.LEFT_X,M.LEFT_Y,M.LSTEP,false) -- job 1620: passive lines, left-middle
 local an=radarAnchor();if an then lastAnchor=an end -- radar hidden while its lines fade: they finish where the radar was
 drawList(rlines,state.rrows,now,dt,lastAnchor.x,lastAnchor.y+M.RGAP,M.RSTEP,true)
 drawFixed(state.panel,aP,now,panelText,C_PANEL)
 drawFixed(state.label,aL,now,labelText,C_LABEL)
 drawFixed(state.big,aB,now,bigText,C_BIG) -- job 1511
 drawFixed(state.menu,aM,now,menuText,C_MENU)
end
M._tick=tick;M._state=function()return state end
local started=false
function M.start(logger)
 if started then return end;started=true;log=logger or log
 Travel.loop(40,function()local ok,why=pcall(tick);if not ok then log('TOAST tick: '..tostring(why))end end,'goku_toast')
end
return M
