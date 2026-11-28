-- Claude 2026-11-07 job 1375 MENU_LAYOUT (user: 'buraya ekledigimiz ayarlar daha duzenli daha estetik olsun'):
-- one tidy panel on the native ENERGY page (InGameMenuWidget.ENERGY_MENU) for the three typed settings of the mod:
--   row 1 GUC %             [input] [UYGULA]   goku_power_input.lua      (power_percent.txt)
--   row 2 KAMERA UZAKLIGI % [input] [UYGULA]   goku_camera_distance.lua  (camera_percent.txt)
--   row 3 KAME SARJ HIZI x  [input] [UYGULA]   goku_kame_speed.lua       (kame_charge_speed.txt)
--   status line (red: the module's error text, e.g. '0 ile 100 arasinda bir sayi yaz'; cleared after a good apply)
-- Before: three loose boxes at x=15 with RenderScale 1.3 / 1.15 (render scale does not change the layout box, so they grew over
-- the native power slider, the stat columns and the native TRANSFORM STATS / STAT DETAILS buttons, and the long button texts were
-- clipped). Now: real sizes, no render scale, equal widths, one left edge, caption + input + button per row, dark translucent
-- background with a thin frame and an accent strip per row (blue / green / gold as before).
-- Place: the native widgets of ENERGY_MENU are measured (cached geometry, canvas-local units, recursing into big containers;
-- collapsed ones by their canvas slot) and the panel goes to the free spot closest to the old place (left side, old height) with a
-- 10 unit margin to every native rect, inside the visible part of the canvas. Two shapes: WIDE (one line per row, 445 x 140) or
-- NARROW (caption above the input, 245 x 203) when WIDE does not fit. No geometry yet -> retried for ~3 s, then canvas slots, then
-- a fixed spot under the native STAT DETAILS button. Units are canvas (DPI-scaled Slate) units like the old code, so 1920x1080 and
-- 2560x1440 give the same layout (DPI 1.0 / 1.333). One log line 'MENU_LAYOUT ...' per distinct result with every rect.
-- Behaviour unchanged: the modules keep their files, parsing, slider sync and apply logic; only position / style / where the
-- error text shows changed. Captions go through FText (goku_lang: GUC % -> POWER %, KAMERA UZAKLIGI % -> CAMERA DISTANCE %,
-- KAME SARJ HIZI x -> KAME CHARGE SPEED x, UYGULA -> APPLY); widths fit the longer English texts.
local M={VERSION=1375,PAD=10,ROW=30,GAP=6,STRIP=4,CAPW=215,INW=96,BTW=88,STATUSH=16,MARGIN=10,STEP=24,TRIES=30,NARROW_PENALTY=120}
local function valid(o)return o and o:IsValid()end
local function finite(v)return type(v)=='number'and v==v and v>-1e9 and v<1e9 end
local S=nil -- state of the current ENERGY menu
local SBL,WLL
local function sbl()if not valid(SBL)then SBL=StaticFindObject('/Script/UMG.Default__SlateBlueprintLibrary')end;return SBL end
local function wll()if not valid(WLL)then WLL=StaticFindObject('/Script/UMG.Default__WidgetLayoutLibrary')end;return WLL end

-- ---------- shapes (relative to the panel's top-left, canvas units) ----------
-- CLAUDE 2680 ECO_LEFT (user 23.11 23:36 screenshot: KAMERA UZAKLIGI -> AYARLAR > KAMERA, KAME SARJ HIZI -> AYARLAR > ISIN VE PATLAMA, GUC % to
--  the red box drawn LEFT of the big 'ECO MENU' title, ~x 20-175 / y 130-325 at 1920x1080, 'guc' on top and the box under it): with only the
--  GUC row left the panel is a narrow vertical STACK (caption / input / UYGULA / status, one under the other, 142 units wide) placed at the
--  top-left of the free band between the left screen edge and the title (TextBlock at x~172): x = 20 .. title left - 10, y = 130 .. the first
--  native below it (MIN POWER at y~338) - 10, 0 overlap required; else a free-spot search with the stack shape (tab bar / HUD band blocked);
--  until measured the same spot as a fixed slot. The old centre box (job 2330 ECO_GAP) is gone with rows 2 / 3. M.stackMode() is false
--  only when goku_camera_distance / goku_kame_speed set ECO_ROW=true again (then the old 3-row panel and its placement run unchanged).
M.STACK_W=142;M.STACK_MINW=120;M.STACK_X=20;M.STACK_Y=130;M.STACK_CAPH=22;M.STACK_INH=34;M.STACK_BTH=30;M.STACK_STH=44;M.STACK_CANVAS_H=1080
function M.stackMode()for _,n in ipairs({'goku_camera_distance','goku_kame_speed'})do local m=package.loaded[n];if type(m)=='table'and m.ECO_ROW then return false end end;return true end
function M.shape(kind,sw)
 local P,R,G,SW=M.PAD,M.ROW,M.GAP,M.STRIP
 local cx=P+SW+6
 local rows={}
 local w,h
 if kind=='stack'then -- CLAUDE 2680: row 1 only, everything stacked; sw = available width (clamped to STACK_MINW .. STACK_W)
  w=math.floor(math.max(M.STACK_MINW,math.min(M.STACK_W,tonumber(sw)or M.STACK_W)))
  local iw=w-cx-P;local yi=P+M.STACK_CAPH+6;local yb=yi+M.STACK_INH+6;local sy=yb+M.STACK_BTH+6
  rows[1]={strip={P,P,SW,yb+M.STACK_BTH-P},cap={cx,P,iw,M.STACK_CAPH},input={cx,yi,iw,M.STACK_INH},button={cx,yb,iw,M.STACK_BTH}}
  rows.status={cx,sy,iw,M.STACK_STH};h=sy+M.STACK_STH+P
  return{kind=kind,w=w,h=h,rows=rows}
 end
 if kind=='wide'then
  local ix=cx+M.CAPW+8;local bx=ix+M.INW+8
  for i=1,3 do local y=P+(i-1)*(R+G)
   rows[i]={strip={P,y,SW,R},cap={cx,y+6,M.CAPW,20},input={ix,y,M.INW,R},button={bx,y,M.BTW,R}}
  end
  w=bx+M.BTW+P
  local sy=P+3*R+2*G+4
  rows.status={cx,sy,w-cx-P,M.STATUSH};h=sy+M.STATUSH+8
 else
  local RH=18+3+R
  local bx=cx+M.INW+6
  for i=1,3 do local y=P+(i-1)*(RH+G)
   rows[i]={strip={P,y,SW,RH},cap={cx,y,M.CAPW,18},input={cx,y+21,M.INW,R},button={bx,y+21,M.BTW,R}}
  end
  w=cx+math.max(M.CAPW,M.INW+6+M.BTW)+P
  local sy=P+3*RH+2*G+4
  rows.status={cx,sy,w-cx-P,M.STATUSH};h=sy+M.STATUSH+8
 end
 return{kind=kind,w=w,h=h,rows=rows}
end

-- ---------- free-spot search (pure; mock-tested) ----------
local function overlap(ax,ay,aw,ah,b,m)
 local x1=math.max(ax,b[1]-m);local y1=math.max(ay,b[2]-m)
 local x2=math.min(ax+aw,b[1]+b[3]+m);local y2=math.min(ay+ah,b[2]+b[4]+m)
 if x2<=x1 or y2<=y1 then return 0 end
 return(x2-x1)*(y2-y1)
end
M.overlap=overlap
-- area={x,y,w,h} search region (canvas-local), natives={{x,y,w,h},...}, pref={x,y} wanted top-left. Returns best {x,y,shape,cost,score}.
function M.place(area,natives,pref,kinds)
 local best
 for _,kind in ipairs(kinds or{'wide','narrow'})do -- CLAUDE 2680: kinds ({'stack'} for the GUC-only panel)
  local sh=M.shape(kind)
  local x0,y0=area[1]+8,area[2]+8
  local x1,y1=area[1]+area[3]-sh.w-8,area[2]+area[4]-sh.h-8
  if x1>=x0 and y1>=y0 then
   local xs,ys={},{}
   local x=x0;while x<=x1 do xs[#xs+1]=x;x=x+M.STEP end;xs[#xs+1]=x1
   local y=y0;while y<=y1 do ys[#ys+1]=y;y=y+M.STEP end;ys[#ys+1]=y1
   -- the wanted spot itself and the spots right after each native rect are candidates too (tight fits)
   local px=math.max(x0,math.min(x1,pref[1]));local py=math.max(y0,math.min(y1,pref[2]))
   xs[#xs+1]=px;ys[#ys+1]=py
   for _,n in ipairs(natives)do
    local ex=n[1]+n[3]+M.MARGIN;if ex>=x0 and ex<=x1 then xs[#xs+1]=ex end
    local bx=n[1]-M.MARGIN-sh.w;if bx>=x0 and bx<=x1 then xs[#xs+1]=bx end
    local ey=n[2]+n[4]+M.MARGIN;if ey>=y0 and ey<=y1 then ys[#ys+1]=ey end
    local by=n[2]-M.MARGIN-sh.h;if by>=y0 and by<=y1 then ys[#ys+1]=by end
   end
   -- CLAUDE 2160 LAYOUT_FAST: per column only the natives whose x range can touch it (overlap() is 0 for the others, so cost, the early
   --  break and the chosen spot are exactly the old ones); the y part of overlap() inline. Was ~37 000 cells x 64 natives of function calls.
   local mg,w,h=M.MARGIN,sh.w,sh.h
   for _,cx in ipairs(xs)do
    local col,wx={},{}
    for _,n in ipairs(natives)do
     local a1=math.max(cx,n[1]-mg);local a2=math.min(cx+w,n[1]+n[3]+mg)
     if a2>a1 then col[#col+1]=n;wx[#col]=a2-a1 end
    end
    local nc=#col
    for _,cy in ipairs(ys)do
     local cost=0
     for i=1,nc do local n=col[i]
      local y1=math.max(cy,n[2]-mg);local y2=math.min(cy+h,n[2]+n[4]+mg)
      if y2>y1 then cost=cost+wx[i]*(y2-y1)end
      if best and cost>best.cost then break end
     end
     local score=math.abs(cx-pref[1])+.75*math.abs(cy-pref[2])+(kind=='narrow'and M.NARROW_PENALTY or 0)
     if not best or cost<best.cost or(cost==best.cost and score<best.score)then best={x=cx,y=cy,shape=sh,cost=cost,score=score}end
    end
   end
  end
 end
 return best
end

-- ---------- measuring the native page ----------
local function vpPos(ctx,geo,lx,ly)
 local px,vp={},{}
 local r=sbl():LocalToViewport(ctx,geo,{X=lx,Y=ly},px,vp)
 if type(r)=='table'and r.ViewportPosition then vp=r.ViewportPosition end
 return vp.X,vp.Y
end
local function nameOf(w)local ok,n=pcall(function()return w:GetFName():ToString()end);return ok and n or'?'end
local function slotRect(w,cw,ch)
 local ok,x,y,ww,hh=pcall(function()
  local sl=w.Slot;if not valid(sl)then return end
  local an=sl:GetAnchors();local p=sl:GetPosition();local z=sl:GetSize();local al=sl:GetAlignment()
  if an.Minimum.X~=an.Maximum.X or an.Minimum.Y~=an.Maximum.Y then
   -- stretched: offsets are margins
   local l=an.Minimum.X*cw+p.X;local t=an.Minimum.Y*ch+p.Y
   return l,t,an.Maximum.X*cw-z.X-l,an.Maximum.Y*ch-z.Y-t
  end
  return an.Minimum.X*cw+p.X-al.X*z.X,an.Minimum.Y*ch+p.Y-al.Y*z.Y,z.X,z.Y
 end)
 if ok and finite(x)and finite(y)and finite(ww)and finite(hh)and ww>0 and hh>0 then return{x,y,ww,hh}end
end
local function fmtKey(r)return string.format('@%.0f,%.0f,%.0f,%.0f',r[1],r[2],r[3],r[4])end
local function children(w)
 local out={}
 pcall(function()local n=w:GetChildrenCount();for i=0,n-1 do local c=w:GetChildAt(i);if valid(c)then out[#out+1]=c end end end)
 return out
end
-- natives in canvas-local units; mode 'geometry' or 'slot'
local function measure(menu,canvas,skip)
 local cg=canvas:GetCachedGeometry();local cs=sbl():GetLocalSize(cg)
 local list={}
 if cs and finite(cs.X)and finite(cs.Y)and cs.X>100 and cs.Y>100 then
  local ox,oy=vpPos(menu,cg,0,0);local ex,ey=vpPos(menu,cg,cs.X,cs.Y)
  if finite(ox)and finite(ex)and ex-ox>1 then
   local kx,ky=(ex-ox)/cs.X,(ey-oy)/cs.Y
   local CA=cs.X*cs.Y
   local cfull=canvas:GetFullName()
   local function same(c)local ok,v=pcall(function()return c:GetFullName()==cfull end);return ok and v end
   local function rectOf(c)
    local g=c:GetCachedGeometry();local s=sbl():GetLocalSize(g)
    if s and finite(s.X)and s.X>0 and s.Y>0 then
     local ax,ay=vpPos(menu,g,0,0);local bx,by=vpPos(menu,g,s.X,s.Y)
     if finite(ax)and finite(bx)then return{(ax-ox)/kx,(ay-oy)/ky,(bx-ax)/kx,(by-ay)/ky}end
    end
   end
   -- walks the whole menu tree (tab bar / page header outside ENERGY_MENU count too); big containers are opened, big leaves
   -- (backdrops) ignored; collapsed direct children of ENERGY_MENU count by their slot box (they may show later)
   local function walk(w,depth,isCanvas)
    for _,c in ipairs(children(w))do
     local nm=nameOf(c)
     if not nm:find('^Goku')and not skip[nm]then
      local vis=false;pcall(function()vis=c:IsVisible()end)
      if same(c)then
       if vis and depth<8 then walk(c,depth+1,true)end
      else
       local r
       if vis then local okr,rr=pcall(rectOf,c);if okr then r=rr end
       elseif isCanvas then r=slotRect(c,cs.X,cs.Y)end
       if r and r[3]>0 and r[4]>0 then
        if r[3]*r[4]>=.45*CA then if vis and depth<8 then walk(c,depth+1,false)end
        else r.name=nm;list[#list+1]=r end
       end
      end
     end
    end
   end
   local root;pcall(function()root=menu:GetPropertyValue('WidgetTree').RootWidget end)
   if valid(root)and not same(root)then
    local holder={GetChildrenCount=function()return 1 end,GetChildAt=function()return root end}
    if not pcall(walk,holder,0,false)then list={}end
   end
   walk(canvas,0,true) -- the page itself (again if the root walk reached it: duplicates are dropped below)
   local dedup,keep={},{}
   for _,n in ipairs(list)do local k=n.name..fmtKey(n);if not dedup[k]then dedup[k]=true;keep[#keep+1]=n end end
   list=keep
   if #list==0 then return nil end -- nothing measured yet (not painted): try again / fall back, never place blind
   -- visible part of the canvas (viewport in canvas-local units)
   local area={0,0,cs.X,cs.Y}
   pcall(function()
    local vs=wll():GetViewportSize(menu);local sc=wll():GetViewportScale(menu)
    if finite(vs.X)and finite(sc)and sc>0 then
     local vw,vh=vs.X/sc,vs.Y/sc
     local l=math.max(0,-ox/kx);local t=math.max(0,-oy/ky)
     local r=math.min(cs.X,(vw-ox)/kx);local b=math.min(cs.Y,(vh-oy)/ky)
     if r-l>200 and b-t>200 then area={l,t,r-l,b-t}end
    end
   end)
   return{mode='geometry',cw=cs.X,ch=cs.Y,k=kx,ox=ox,oy=oy,area=area,natives=list}
  end
 end
end
local function measureSlots(menu,canvas,skip)
 local cw,ch
 pcall(function()local vs=wll():GetViewportSize(menu);local sc=wll():GetViewportScale(menu);if finite(vs.X)and sc>0 then cw,ch=vs.X/sc,vs.Y/sc end end)
 if not(cw and cw>200 and ch>200)then return end
 local list={};local seen,got=0,0
 for _,c in ipairs(children(canvas))do
  local nm=nameOf(c)
  if not nm:find('^Goku')and not skip[nm]then seen=seen+1
   local r=slotRect(c,cw,ch);if r then got=got+1;if r[3]*r[4]<.45*cw*ch then r.name=nm;list[#list+1]=r end end end
 end
 -- only when most native children gave a slot box; a half-known page would be placed blind -> fixed spot instead
 if got<3 or got<.6*seen or #list==0 then return end
 return{mode='slot',cw=cw,ch=ch,k=1,ox=0,oy=0,area={0,0,cw,ch},natives=list}
end

-- ---------- widgets ----------
local function newW(cls,name)return StaticConstructObject(StaticFindObject('/Script/UMG.'..cls),S.outer,FName(name),0,0,false,false,nil)end
local function font(t,size)pcall(function()local f=t:GetPropertyValue('Font');f.Size=size;t:SetFont(f)end)end
local function color(t,c)pcall(function()t:SetColorAndOpacity({SpecifiedColor=c,ColorUseRule=0})end)end
local function shadow(t)pcall(function()t:SetShadowOffset({X=1,Y=1})end);pcall(function()t:SetShadowColorAndOpacity({R=0,G=0,B=0,A=.85})end)end
local function add(w,z)
 local s=S.canvas:AddChildToCanvas(w)
 s:SetMinimum({X=0,Y=.5});s:SetMaximum({X=0,Y=.5});pcall(function()s:SetAlignment({X=0,Y=0})end);s:SetZOrder(z)
 return s
end
local function put(item)
 -- item.rel = {x,y,w,h} relative to the panel; panel origin in canvas-local units -> slot offset from the left / vertical-centre anchor
 local r=item.rel
 pcall(function()item.slot:SetPosition({X=S.ox+r[1],Y=S.oy+r[2]-S.half});item.slot:SetSize({X=r[3],Y=r[4]})end)
end
local function rel(key,i)local sh=S.shape;if key=='status'then return sh.rows.status end;return sh.rows[i][key]end
local function relayout()
 for _,it in ipairs(S.items)do it.rel=it.key=='bg'and{0,0,S.shape.w,S.shape.h}or it.key=='frame'and it.frame(S.shape)or rel(it.key,it.row);put(it)end
end
local FRAME={R=.55,G=.65,B=.9,A=.35}
local function frameRects(sh)return{top={0,0,sh.w,1},bottom={0,sh.h-1,sh.w,1},left={0,0,1,sh.h},right={sh.w-1,0,1,sh.h}}end
local function ensurePanel()
 if S.bg then return end
 local bg=newW('Image','GokuMenuPanelBg');assert(valid(bg),'panel bg')
 pcall(function()bg:SetColorAndOpacity({R=.02,G=.03,B=.06,A=.72})end);pcall(function()bg:SetVisibility(3)end)
 S.bg=bg;S.items[#S.items+1]={key='bg',w=bg,slot=add(bg,9)}
 for _,side in ipairs({'top','bottom','left','right'})do
  local im=newW('Image','GokuMenuPanelFrame_'..side)
  if valid(im)then pcall(function()im:SetColorAndOpacity(FRAME)end);pcall(function()im:SetVisibility(3)end)
   S.items[#S.items+1]={key='frame',w=im,slot=add(im,10),frame=function(sh)return frameRects(sh)[side]end}end
 end
 local st=newW('TextBlock','GokuMenuPanelStatus')
 if valid(st)then font(st,11);pcall(function()st:SetAutoWrapText(true)end);color(st,{R=1,G=.45,B=.4,A=1});shadow(st);pcall(function()st:SetText(FText(''))end);pcall(function()st:SetVisibility(3)end)
  S.status=st;S.items[#S.items+1]={key='status',w=st,slot=add(st,11)}end
end
local function newState(menu,canvas,outer,p)
 S={menu=menu,name=menu:GetFullName(),canvas=canvas,outer=outer,items={},rows={},tries=0,final=false,
    p=p,ox=10,oy=0,half=0,shape=M.shape('narrow'),lang=nil}
 -- until measured: the fixed spot (left edge, under the native STAT DETAILS button of the screenshot), relative to the
 -- vertical-centre anchor (half=0 so oy is the slot Y directly)
 S.oy=(p and p.Y or 0)+262
 if M.stackMode()then S.shape=M.shape('stack');S.ox=M.STACK_X;S.oy=M.STACK_Y-M.STACK_CANVAS_H/2 end -- CLAUDE 2680: until measured, the user's spot (1080-unit canvas, vertical-centre anchor)
end

-- row i: caption + the module's own input / button / label (unchanged objects, files and logic)
function M.row(menu,canvas,outer,i,caption,input,button,label,accent,p,log)
 if not S or S.name~=menu:GetFullName()or not valid(S.canvas)then newState(menu,canvas,outer,p)end
 if p and not S.p then S.p=p end
 ensurePanel()
 local cap=newW('TextBlock','GokuMenuCaption'..i);local strip=newW('Image','GokuMenuStrip'..i)
 assert(valid(cap)and valid(strip),'panel caption')
 pcall(function()cap:SetText(FText(caption))end);font(cap,12);color(cap,{R=.92,G=.94,B=1,A=1});shadow(cap)
 pcall(function()cap:SetVisibility(3)end)
 pcall(function()strip:SetColorAndOpacity(accent)end);pcall(function()strip:SetVisibility(3)end)
 -- input: real font size, no render scale (render scale is what made the old boxes cover their neighbours)
 pcall(function()input:SetRenderScale({X=1,Y=1})end)
 pcall(function()input:GetPropertyValue('WidgetStyle').Font.Size=14 end)
 pcall(function()input:SetJustification(1)end)
 pcall(function()button:SetRenderScale({X=1,Y=1})end)
 pcall(function()button:SetBackgroundColor(accent)end)
 font(label,13);pcall(function()label:SetJustification(1)end);shadow(label);color(label,{R=1,G=1,B=1,A=1})
 S.items[#S.items+1]={key='strip',row=i,w=strip,slot=add(strip,10)}
 S.items[#S.items+1]={key='cap',row=i,w=cap,slot=add(cap,11)}
 S.items[#S.items+1]={key='input',row=i,w=input,slot=add(input,11)}
 S.items[#S.items+1]={key='button',row=i,w=button,slot=add(button,11)}
 S.rows[i]={cap=cap,caption=caption,label=label}
 relayout()
 M.tick(menu,canvas,log)
end

function M.status(menu,text,bad)
 if not S or not valid(S.status)then return end
 if menu and S.name~=menu:GetFullName()then return end
 pcall(function()S.status:SetText(FText(text or''))end)
 color(S.status,bad and{R=1,G=.45,B=.4,A=1}or{R=.6,G=.95,B=.6,A=1})
end

local logged={}
local function fmt(r)return string.format('%.0f,%.0f %.0fx%.0f',r[1],r[2],r[3],r[4])end
local function report(log,m,best)
 local dpi=1;pcall(function()local v=wll():GetViewportScale(S.menu);if finite(v)and v>0 then dpi=v end end)
 local vs;pcall(function()vs=wll():GetViewportSize(S.menu)end)
 local half=0;if not m and vs and finite(vs.Y)and dpi>0 then half=vs.Y/dpi/2 end -- static: slot Y is relative to the vertical centre
 local px=function(x,y)return((m and m.ox or 0)+x*(m and m.k or 1))*dpi,((m and m.oy or 0)+(y+half)*(m and m.k or 1))*dpi end
 local ax,ay=px(S.ox,S.oy);local bx,by=px(S.ox+S.shape.w,S.oy+S.shape.h)
 local parts={string.format('MENU_LAYOUT %s %s panel=%s (units, canvas-local) px=%.0f,%.0f-%.0f,%.0f dpi=%.3f viewport=%s canvas=%s overlap=%s natives=%d',
  m and m.mode or'static',S.shape.kind,fmt({S.ox,S.oy,S.shape.w,S.shape.h}),ax,ay,bx,by,dpi,
  vs and string.format('%.0fx%.0f',vs.X,vs.Y)or'?',m and string.format('%.0fx%.0f k=%.3f',m.cw,m.ch,m.k)or'?',
  best and string.format('%.0f',best.cost)or'?',m and #m.natives or 0)}
 if m then for i,n in ipairs(m.natives)do if i<=80 then -- CLAUDE 2330: all natives (was 28)
 parts[#parts+1]=n.name..'='..fmt(n)end end end
 local sh=S.shape
 for i=1,3 do local r=sh.rows[i];if r then parts[#parts+1]=string.format('row%d cap=%s in=%s btn=%s',i,fmt(r.cap),fmt(r.input),fmt(r.button))end end -- CLAUDE 2680: stack = row 1 only
 local line=table.concat(parts,' | ')
 if logged[line]then return end;logged[line]=true
 if log then log(line)else print('[GokuKameMenu] '..line..'\n')end
end

-- CLAUDE 2160 LAYOUT_CACHE (UE4SS.log 21.11 13:10:57 / 13:11:24 / 13:12:07 / 13:13:17: every opening of the game menu 'SLOW_LOOP main
--  (key/queue) 459-552 ms' ~1.4 s after 'KAMEHAMEHA entry attached' = the first round with painted geometry, when this panel measured the
--  ENERGY page and searched its free spot): the measured page (canvas size, area, every native rect) + wanted spot -> the chosen spot is kept
--  for the session; the same page again = no search. One MENU_LAYOUT_PERF line per placement (max 20 per session).
M.placeCache={};M.perfLogs=0
local function placeKey(area,natives,pref)
 local p={string.format('%.1f,%.1f,%.1f,%.1f|%.1f,%.1f',area[1],area[2],area[3],area[4],pref[1],pref[2])}
 for _,n in ipairs(natives)do p[#p+1]=string.format('%.1f,%.1f,%.1f,%.1f',n[1],n[2],n[3],n[4])end
 return table.concat(p,';')
end
function M.placeCached(area,natives,pref)
 local key=placeKey(area,natives,pref);local c=M.placeCache[key]
 if c then return{x=c.x,y=c.y,shape=M.shape(c.kind),cost=c.cost,score=c.score},true end
 local best=M.place(area,natives,pref)
 if best then M.placeCache[key]={x=best.x,y=best.y,kind=best.shape.kind,cost=best.cost,score=best.score}end
 return best,false
end
-- CLAUDE 2330 ECO_GAP (22.11, user 17:34 screenshot: 'bu secenekleri o ortada belirledigim bosluga tasiyabilir misin'): the panel
--  (GUC % / KAMERA UZAKLIGI % / KAME SARJ HIZI x) sat top-left over the game HUD 'Day / Time' + coins (that HUD and the top tab bar
--  FAST TRAVEL..SETTINGS are not children of ENERGY_MENU, so the free-spot search could not see them). Now it goes to the empty strip
--  between the page title 'ECO MENU' (native TextBlock) and 'EXPERIENCE:' (TextBlock_126): x = title right .. EXPERIENCE left, y = under
--  the top tab bar (NAV canvas units, DPI-scaled like everything here, so 720p / 1080p / 1440p / 4K give the same layout) .. above the
--  first native below it in that x range (ECO COMPOSITION / CURRENT row), centred, 0 overlap required (else the old search runs, now
--  with the tab bar + HUD band as a blocked rect). Ultrawide: the gap comes from the measured rects, so it follows the native anchors.
M.NAV=105;M.HEADER_MAXY=400
local function pickNative(natives,name,test)
 local best
 for _,n in ipairs(natives)do if n.name==name and test(n)and(not best or n[3]*n[4]>best[3]*best[4])then best=n end end
 return best
end
-- m={cw,ch,area,natives}; returns the gap rect {x,y,w,h} (canvas-local) or nil
function M.gapArea(m)
 if not m or not m.natives then return nil end
 local hdr=function(n)return n[2]>=M.NAV-20 and n[2]+n[4]<=M.HEADER_MAXY end
 local title=pickNative(m.natives,'TextBlock',function(n)return hdr(n)and n[1]+n[3]/2<m.cw/2 end)
 if not title then return nil end
 local exp=pickNative(m.natives,'TextBlock_126',function(n)return hdr(n)and n[1]>title[1]+title[3]end)
 if not exp then return nil end
 local a=m.area or{0,0,m.cw,m.ch}
 local L=math.max(a[1],title[1]+title[3]+M.MARGIN);local R=math.min(a[1]+a[3],exp[1]-M.MARGIN)
 local T=math.max(a[2],M.NAV)
 local B=math.min(a[2]+a[4],math.max(title[2]+title[4],exp[2]+exp[4])+60)
 for _,n in ipairs(m.natives)do
  if n~=title and n~=exp and n[1]<R and n[1]+n[3]>L and n[2]-M.MARGIN>=T then B=math.min(B,n[2]-M.MARGIN)end
 end
 if R-L<100 or B-T<60 then return nil end
 return{L,T,R-L,B-T}
end
-- CLAUDE 2680 ECO_LEFT: the band left of the page title 'ECO MENU' (native TextBlock in the header, left half): x = STACK_X .. title left - MARGIN,
--  y = STACK_Y (pushed below any native that crosses it) .. the first native below in that x range - MARGIN. Returns {x,y,w,h} or nil.
function M.leftArea(m)
 if not m or not m.natives then return nil end
 local hdr=function(n)return n[2]>=M.NAV-20 and n[2]+n[4]<=M.HEADER_MAXY end
 local title=pickNative(m.natives,'TextBlock',function(n)return hdr(n)and n[1]+n[3]/2<m.cw/2 end)
 if not title then return nil end
 local a=m.area or{0,0,m.cw,m.ch}
 local L=a[1]+M.STACK_X;local R=math.min(a[1]+a[3],title[1]-M.MARGIN)
 local T=math.max(a[2],M.STACK_Y);local B=a[2]+a[4]
 for _,n in ipairs(m.natives)do if n~=title and n[1]<R and n[1]+n[3]>L and n[2]<T and n[2]+n[4]+M.MARGIN>T then T=n[2]+n[4]+M.MARGIN end end
 for _,n in ipairs(m.natives)do if n~=title and n[1]<R and n[1]+n[3]>L and n[2]>=T then B=math.min(B,n[2]-M.MARGIN)end end
 if R-L<M.STACK_MINW or B-T<60 then return nil end
 return{L,T,R-L,B-T}
end
-- best {x,y,shape,cost,score} for the stack panel + a 'where' text: the left band (top-left, 0 overlap), else a free-spot search
function M.stackPlace(m)
 local la=M.leftArea(m)
 if la then
  local sh=M.shape('stack',la[3])
  if sh.w<=la[3]+.5 and sh.h<=la[4]+.5 then
   local cost=0;for _,n in ipairs(m.natives)do cost=cost+overlap(la[1],la[2],sh.w,sh.h,n,0)end
   if cost==0 then return{x=la[1],y=la[2],shape=sh,cost=0,score=0},string.format('left %.0f,%.0f %.0fx%.0f',la[1],la[2],la[3],la[4])end
  end
 end
 local nat={{0,0,m.cw,M.NAV,name='~TOPBAR_HUD'}};for _,n in ipairs(m.natives)do nat[#nat+1]=n end
 local best=M.place(m.area or{0,0,m.cw,m.ch},nat,{M.STACK_X,M.STACK_Y},{'stack'})
 return best,'free stack'..(la and' (left blocked)'or' (no left)')
end
function M.tick(menu,canvas,log)
 if not S or not valid(menu)or S.name~=menu:GetFullName()then return end
 -- language switched: captions again (button labels are set by the modules on apply; re-set here too)
 local lg=rawget(_G,'GokuLang');local cur=(lg and lg.enabled())or false
 if cur~=S.lang then S.lang=cur
  for _,r in pairs(S.rows)do pcall(function()r.cap:SetText(FText(r.caption))end);pcall(function()r.label:SetText(FText('UYGULA'))end)end
 end
 if S.final then return end
 S.tries=S.tries+1
 local skip={PERCENTAGE=true}
 local tm=os.clock();local ok,m=pcall(measure,menu,canvas,skip);tm=(os.clock()-tm)*1000 -- CLAUDE 2160: measure time for MENU_LAYOUT_PERF
 if not ok then m=nil end
 if not m and S.tries>=M.TRIES then local ok2,m2=pcall(measureSlots,menu,canvas,skip);if ok2 then m=m2 end end
 if m then
  local t1=os.clock();local best,hit
  local stack=M.stackMode() -- CLAUDE 2680 ECO_LEFT: GUC only -> the stack left of the title (no centre box any more)
  if stack then best,S.where=M.stackPlace(m);hit=false else
  local gap=M.gapArea(m) -- CLAUDE 2330 ECO_GAP: centred in the title / EXPERIENCE gap, only with 0 overlap
  if gap then local sh=M.shape('wide');best,hit=M.placeCached(gap,m.natives,{gap[1]+(gap[3]-sh.w)/2,gap[2]+(gap[4]-sh.h)/2});if best and best.cost>0 then best=nil end end
  S.where=best and string.format('gap %.0f,%.0f %.0fx%.0f',gap[1],gap[2],gap[3],gap[4])or('free'..(gap and' (gap blocked)'or' (no gap)'))
  end
  if not best and not stack then
   local pref={15,m.ch/2+(S.p and S.p.Y or 0)-24}
   local nat={{0,0,m.cw,M.NAV,name='~TOPBAR_HUD'}};for _,n in ipairs(m.natives)do nat[#nat+1]=n end -- CLAUDE 2330: tab bar + Day/Time HUD band
   best,hit=M.placeCached(m.area,nat,pref) -- CLAUDE 2160 LAYOUT_CACHE
  end
  if M.perfLogs<20 then M.perfLogs=M.perfLogs+1;local msg=string.format('MENU_LAYOUT_PERF measure %.0f ms + place %.0f ms (%s), %d natives, try %d (job 2160) where=%s (job 2330)',tm,(os.clock()-t1)*1000,hit and'cached'or'searched',#m.natives,S.tries,tostring(S.where));if log then log(msg)else print('[GokuKameMenu] '..msg..'\n')end end
  if best then
   S.shape=best.shape;S.ox=best.x;S.oy=best.y;S.half=m.ch/2;relayout()
   S.final=true;report(log,m,best);return
  end
 end
 if S.tries>=M.TRIES then S.final=true;report(log,nil,nil)end
end
function M.reset()S=nil end
pcall(function()require('goku_travel_guard').listen(function()S=nil end)end)
M._state=function()return S end
return M
