-- Claude 2026-11-05 job 810 RADAR: Bulma-style dragon ball radar on the native player HUD (Player_HUD_C CanvasPanel_0), top-left.
-- GokuMod (goku_fun) writes Mods/GokuMod/dragonballs_live.txt every 0.5 s: "P x y z" then one "B x y z" per uncollected ball;
-- an empty file = no balls on this map = radar hidden. Range 1500 m; further balls sit on the rim. Up on the radar = camera forward.
-- Off with Mods/GokuKameMenu/radar.txt = off. Job 1032 (user 19:55): key M flips that same file (same as the OYNANIS row) + toast. Game-thread work only through goku_travel_guard.loop.
local M={LIVE='Mods/GokuMod/dragonballs_live.txt',TOGGLE='Mods/GokuKameMenu/radar.txt',RANGE=150000,SIZE=190,DOT=12,MAXB=7}
local Travel=require('goku_travel_guard')
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local log=function()end
local state,serial=nil,0
local data={P=nil,B={},S={},C={}} -- job 900: S = senzu (green), C = costume piece (purple)
local enabled,toggleAt,liveAt=true,0,0
-- Claude 2026-11-19 job 1600 RADAR_ANCHOR (user: radar object notices under the radar): M.anchor() = the screen spot right under the
--  radar (its info line included) while the radar is shown, else nil. Pure Lua (no widget read): goku_toast stacks the dragon ball /
--  senzu / costume piece / dragon notices there. Position / size are the radar's own M.X / M.Y / M.SIZE (unchanged values).
M.X,M.Y,M.INFO=30,40,26;M.shown=false
function M.anchor()if M.shown then return{x=M.X,y=M.Y+M.SIZE+M.INFO,w=M.SIZE}end end
-- CLAUDE 2561 LOAD_LIGHT (user 24.11 'yuku hafiflet'; UE4SS.log 12:42-13:06 PERF 'goku_radar 265-340 ms / 600' per 60 s): (1) the camera yaw
--  looked the PlayerController up with FindFirstOf (a walk over the object list) 10 times a second - the controller found is kept while it
--  is valid (new world / invalid -> looked up again); (2) every tick sent ~30 widget values (7 dots + 4 extras: position, colour,
--  visibility; root visibility; the info text as a new FText) even when nothing moved - each value now goes to the engine only when it
--  differs from the last value this radar build set (state.sent; a failed call is retried next tick as before). Same picture.
local yawPc=nil
local function once(st,key,val,fn)local s=st.sent;if not s then s={};st.sent=s end;if s[key]==val then return end;local ok=pcall(fn);if ok then s[key]=val else s[key]=nil end end
local function xy(x,y)return string.format('%.17g,%.17g',x,y)end
local function rgba(r,g,b,a)return string.format('%.17g,%.17g,%.17g,%.17g',r,g,b,a)end
Travel.listen(function()state=nil;data={P=nil,B={},S={},C={}};M.shown=false;yawPc=nil end) -- CLAUDE 2561: + yawPc

-- pure math (testable): ball offset -> radar pixel offset from centre (x right, y down), clamped to the rim
function M.project(px,py,bx,by,yawDeg,radiusPx,range)
 local dx,dy=bx-px,by-py
 local y=math.rad(yawDeg or 0)
 local fwd=dx*math.cos(y)+dy*math.sin(y)
 local rgt=-dx*math.sin(y)+dy*math.cos(y)
 local d=math.sqrt(fwd*fwd+rgt*rgt)
 local s=radiusPx/(range or M.RANGE)
 local x,yy=rgt*s,-fwd*s
 local len=math.sqrt(x*x+yy*yy)
 local rim=false
 if len>radiusPx then x,yy=x*radiusPx/len,yy*radiusPx/len;rim=true end
 return x,yy,d,rim
end
function M.parse(text)
 local P,B,S,C,D,R=nil,{},{},{},{},{} -- job 1516: D = the Shenron rival / dragon hunt target (red); CLAUDE 2370: R = a dropped rival reward (gold)
 for l in (text or''):gmatch('[^\r\n]+')do
  local k,x,y,z=l:match('^([PBSCDR])%s+(%-?[%d%.]+)%s+(%-?[%d%.]+)%s+(%-?[%d%.]+)')
  local v=k and{X=tonumber(x),Y=tonumber(y),Z=tonumber(z)}
  if k=='P'then P=v elseif k=='B'then B[#B+1]=v elseif k=='S'then S[#S+1]=v elseif k=='C'then C[#C+1]=v elseif k=='D'then D[#D+1]=v elseif k=='R'then R[#R+1]=v end
 end
 return P,B,S,C,D,R
end
local function readLive()
 local f=io.open(M.LIVE,'r');if not f then data={P=nil,B={},S={},C={}};return end
 local s=f:read('*a');f:close()
 local P,B,S,C,D,R=M.parse(s);data={P=P,B=B,S=S,C=C,D=D,R=R} -- CLAUDE 2370: R
end
local function hud()
 local ok,list=pcall(FindAllOf,'Player_HUD_C');if not ok then return end
 for _,o in ipairs(list or{})do if valid(o)and o:IsInViewport()then return o end end
end
local function yaw()
 local y
 pcall(function()local pc=yawPc;if not valid(pc)then pc=FindFirstOf('PlayerController');yawPc=valid(pc)and pc or nil end;if not valid(pc)then return end -- CLAUDE 2561
  local cm=prop(pc,'PlayerCameraManager')
  if valid(cm)then local r=cm:GetCameraRotation();if r and r.Yaw then y=r.Yaw end end
  if not y then local r=pc:GetControlRotation();if r and r.Yaw then y=r.Yaw end end
 end)
 return y or 0
end
local function clear()
 M.shown=false -- job 1600
 if state and valid(state.root)then pcall(function()state.root:RemoveFromParent()end)end
 state=nil
end
local function color(w,r,g,b,a)pcall(function()w:SetBrushColor({R=r,G=g,B=b,A=a})end)end
local function build()
 local h=hud();if not h then return end
 local canvas=prop(h,'CanvasPanel_0');local outer=prop(h,'WidgetTree');if not(valid(canvas)and valid(outer))then return end
 serial=serial+1
 local function node(kind,name)
  local o=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),outer,FName('GokuRadar_'..name..'_'..serial),0,0,false,false,nil)
  assert(valid(o),'radar '..kind);return o
 end
 local S=M.SIZE
 local root=node('CanvasPanel','Root');local rs=canvas:AddChildToCanvas(root)
 rs:SetMinimum({X=0,Y=0});rs:SetMaximum({X=0,Y=0});rs:SetAlignment({X=0,Y=0});rs:SetPosition({X=M.X,Y=M.Y});rs:SetSize({X=S,Y=S+M.INFO});rs:SetZOrder(55)
 pcall(function()root:SetVisibility(3)end)
 local function box(name,x,y,w,hh,z)
  local b=node('Border',name);local s=root:AddChildToCanvas(b)
  s:SetMinimum({X=0,Y=0});s:SetMaximum({X=0,Y=0});s:SetAlignment({X=.5,Y=.5});s:SetPosition({X=x,Y=y});s:SetSize({X=w,Y=hh});s:SetZOrder(z or 0)
  pcall(function()b:SetVisibility(3)end)
  return b,s
 end
 local c=S/2
 -- round face: try a rounded-box brush (UE 4.27+/5), otherwise it stays a soft square
 local face=box('Face',c,c,S,S,0);color(face,.05,.22,.12,.72)
 pcall(function()local br=face:GetPropertyValue('Background');br.DrawAs=4;br.OutlineSettings.CornerRadii={X=S/2,Y=S/2,Z=S/2,W=S/2};br.OutlineSettings.RoundingType=0;face:SetBrush(br)end)
 local rings={}
 for i,f in ipairs({1,.5})do -- grid: cross lines
  if i==1 then local a=box('LineH',c,c,S*.92,1,1);color(a,.4,1,.6,.35);local b=box('LineV',c,c,1,S*.92,1);color(b,.4,1,.6,.35);rings[#rings+1]=a;rings[#rings+1]=b end
 end
 local me=box('Me',c,c,8,8,3);color(me,1,1,1,.95)
 local nose=box('Nose',c,c-9,2,8,3);color(nose,1,1,1,.8)
 local dots={}
 for i=1,M.MAXB do local d,s=box('Ball'..i,c,c,M.DOT,M.DOT,4);color(d,1,.55,.05,1);dots[i]={w=d,s=s}end
 local extra={};for i,k in ipairs({'S','C','D','R'})do local d,s=box('Extra'..k,c,c,M.DOT-2,M.DOT-2,4);extra[k]={w=d,s=s}end -- job 900
 local t=node('TextBlock','Info');local ts=root:AddChildToCanvas(t)
 ts:SetMinimum({X=0,Y=0});ts:SetMaximum({X=0,Y=0});ts:SetAlignment({X=0,Y=0});ts:SetPosition({X=0,Y=S+2});ts:SetSize({X=S,Y=24})
 pcall(function()local f=t:GetPropertyValue('Font');f.Size=13;t:SetFont(f)end)
 pcall(function()t:SetJustification(0)end) -- job 1600: left-aligned from the radar's left edge (a long EN line ran off the screen's left edge)
 pcall(function()t:SetShadowOffset({X=1,Y=1});t:SetShadowColorAndOpacity({R=0,G=0,B=0,A=.95})end)
 pcall(function()t:SetColorAndOpacity({SpecifiedColor={R=1,G=.7,B=.25,A=1},ColorUseRule=0})end)
 state={root=root,hud=h,dots=dots,extra=extra,info=t,c=c}
 log('RADAR hud ready')
end
local function hide()M.shown=false;if state then local st=state;once(st,'root.vis',1,function()st.root:SetVisibility(1)end)end end -- CLAUDE 2561: once
local function tick()
 local now=os.clock()
 if now-toggleAt>=2 then toggleAt=now
  local f=io.open(M.TOGGLE,'r');local s=f and f:read('*l')or'';if f then f:close()end
  enabled=not((s or''):lower():match('off'))
 end
 if now-liveAt>=.5 then liveAt=now;pcall(readLive)end
 local nS,nC,nD,nR=#(data.S or{}),#(data.C or{}),#(data.D or{}),#(data.R or{}) -- CLAUDE 2370: R
 if not enabled or not data.P or(#data.B==0 and nS==0 and nC==0 and nD==0 and nR==0)then hide();return end -- job 1516
 if state and(not valid(state.root)or not valid(state.hud)or not state.hud:IsInViewport())then clear()end
 if not state then local ok,why=pcall(build);if not ok then log('RADAR build failed: '..tostring(why))end;if not state then return end end
 do local st=state;once(st,'root.vis',3,function()st.root:SetVisibility(3)end)end;M.shown=true -- job 1600 (CLAUDE 2561: once)
 local yw=yaw();local R=state.c-M.DOT/2-2
 local blink=(math.floor(now*2.5)%2==0)
 local nearest=math.huge
 for i,d in ipairs(state.dots)do
  local b=data.B[i]
  if b then
   local x,y,dist,rim=M.project(data.P.X,data.P.Y,b.X,b.Y,yw,R,M.RANGE)
   if dist<nearest then nearest=dist end
   local st=state -- CLAUDE 2561: each value only when it changed
   once(st,'p'..i,xy(st.c+x,st.c+y),function()d.s:SetPosition({X=st.c+x,Y=st.c+y})end)
   local a=blink and 1 or(rim and .25 or .45)
   local g=rim and .4 or .6
   once(st,'c'..i,rgba(1,g,.05,a),function()d.w:SetBrushColor({R=1,G=g,B=.05,A=a})end)
   once(st,'v'..i,3,function()d.w:SetVisibility(3)end)
  else local st=state;once(st,'v'..i,1,function()d.w:SetVisibility(1)end)end
 end
 local RGB={S={.3,1,.25},C={.75,.35,1},D={1,.15,.1},R={1,.8,.1}} -- job 1516; CLAUDE 2370: R gold
 for k,e in pairs(state.extra or{})do
  local v=(data[k]or{})[1]
  if v then local x,y,dist,rim=M.project(data.P.X,data.P.Y,v.X,v.Y,yw,R,M.RANGE)
   local st,c3,al=state,RGB[k],(blink or not rim)and 1 or .4 -- CLAUDE 2561: each value only when it changed
   once(st,'p'..k,xy(st.c+x,st.c+y),function()e.s:SetPosition({X=st.c+x,Y=st.c+y})end)
   once(st,'c'..k,rgba(c3[1],c3[2],c3[3],al),function()e.w:SetBrushColor({R=c3[1],G=c3[2],B=c3[3],A=al})end)
   once(st,'v'..k,3,function()e.w:SetVisibility(3)end)
  else local st=state;once(st,'v'..k,1,function()e.w:SetVisibility(1)end)end
 end
 local info=#data.B>0 and string.format('%d top  -  en yakin %.0f m',#data.B,nearest/100)or''
 if nS>0 then info=info..(info~=''and'  'or'')..'senzu'end
 if nC>0 then info=info..(info~=''and'  'or'')..'parca'end
 if nR>0 then info=info..(info~=''and'  'or'')..'odul'end -- CLAUDE 2370
 do local st=state;once(st,'text',info,function()st.info:SetText(FText(info))end)end -- CLAUDE 2561: only a changed text
end
local started=false
function M.start(logger)
 if started then return end;started=true;log=logger or log
 Travel.loop(100,function()local ok,why=pcall(tick);if not ok then log('RADAR tick: '..tostring(why))end end)
 pcall(function(f)return require('goku_keybinds').reg('radar',f)end,function()Travel.queue(function() -- CLAUDE 2650 KEYBINDS (no file = M)
  if Travel.cameraActive()then return end
  local f=io.open(M.TOGGLE,'r');local s=f and f:read('*l')or'';if f then f:close()end
  local was=not((s or''):lower():match('off'))
  local w=io.open(M.TOGGLE,'w');if w then w:write(was and'off'or'on');w:close()end
  enabled=not was;toggleAt=os.clock()
  local t=io.open('Mods/GokuKameMenu/toast.txt','a');if t then t:write((enabled and'RADAR: ACIK'or'RADAR: KAPALI')..'|1,.6,.1|1.5\n');t:close()end
  log('RADAR key M -> '..(enabled and'on'or'off'))
 end)end)
end
return M
