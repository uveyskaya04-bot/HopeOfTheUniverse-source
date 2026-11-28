-- Compact native-UMG charge HUD, attached above the existing health bar.
-- No new asset loads, viewport input handling, global clock or save edits.
local M={};local serial=0
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function sameWorld(a,b)return valid(a)and valid(b)and a:GetWorld():GetFullName()==b:GetWorld():GetFullName()end
function M.percent(r)return math.floor(math.max(0,math.min(1,r or 0))*100)end
function M.tier(r)return r>=1 and 'full'or r>=.75 and 'critical'or 'charge'end
-- Claude 2026-11-19 job 1621 GAUGE_ABOVE_HEX (user screenshot 19.11: the gauge sat right above the health bar, where the GUC KARSILASTIRMA
--  power bar of goku_target_hud (z 56) opens and covered it): the gauge now lives on the HUD root canvas (CanvasPanel_0) right ABOVE the
--  native skill hexagons (KiSelect and its cluster panel), left edge aligned with the hexes. Placed from the on-screen geometry of the
--  hexes and the health bar (same method as goku_target_hud), re-checked every 2 s while it is shown, so it follows the cluster. It never
--  overlaps the health / ki bars and, where it would reach over the health bar's x range, it moves above the power bar's area (66 + 6 px
--  above the health bar). Size, look and texts unchanged. Not hidden by F5 (job 1602: 'GokuCharge_' = mod widget).
M.GW,M.GH,M.GAP=160,27,6 -- on-screen gauge size (320 x 54 at render scale .5)
M.PBAR=72 -- goku_target_hud power bar: HB_H 8 + 58 high, HB_GAP 6 above the health bar
-- pure (tested): cl = hex cluster rect, hb = health bar rect ({x,y,w,h} viewport units); returns the gauge's top-left or nil
function M.place(cl,hb,gw,gh,gap)
 gw,gh,gap=gw or M.GW,gh or M.GH,gap or M.GAP
 local x,y
 if cl then x=cl.x;y=cl.y-gap-gh end
 if hb then
  if not x then x=math.max(8,hb.x-gw-12);y=hb.y-gap-gh end
  y=math.min(y,hb.y-gap-gh) -- never on the health / ki bars
  if x+gw>hb.x-2 then y=math.min(y,hb.y-M.PBAR-gap-gh)end -- reaches over the health bar's x range: above the power bar's area
 end
 if not x then return nil end
 return math.max(4,x),math.max(4,y)
end
function M.new(log,options)
 options=options or{}
 local h={};local state;local retry=0;local reset=false;local building
 require('goku_travel_guard').listen(function()reset=true end)
 local colors={charge={R=.08,G=.74,B=1,A=1},critical={R=1,G=.65,B=.12,A=1},full={R=.9,G=.98,B=1,A=1}}
 local function hide()if state and state.visible and valid(state.panel)then state.panel:SetVisibility(1);state.visible=false end end
 function h.clear()
  if state and valid(state.panel)then state.panel:RemoveFromParent()end
  state=nil;reset=false
 end
 local function create(pc)
  local hud
  local found,widgets=pcall(FindAllOf,'Player_HUD_C');if not found then widgets={}end
  for _,o in ipairs(widgets or{})do
   if valid(o)and o:IsInViewport()and sameWorld(o,pc)then
    local owning=o:GetOwningPlayer()
    if not valid(owning)or owning:GetFullName()==pc:GetFullName()then hud=o;break end
   end
  end
  if not hud then return end
  -- job 1621: always the root canvas (viewport coordinates); the old health-bar parent / position is kept below as a comment
  local parent=prop(hud,'CanvasPanel_0');local nativeSlot
  -- 1621 | local box=prop(hud,'SizeBox_Health');local parent=prop(hud,'CanvasPanel_0');local nativeSlot
  -- 1621 | if valid(box)then pcall(function()
  -- 1621 |  local p=box:GetParent()
  -- 1621 |  if valid(p)and p:GetClass():GetFName():ToString()=='CanvasPanel'then parent=p;nativeSlot=prop(box,'Slot')end
  -- 1621 | end)end
  if not valid(parent)then return end
  local outer=prop(hud,'WidgetTree');if not valid(outer)then return end
  serial=serial+1
  local function node(kind,name)
   local o=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),outer,FName('GokuCharge_'..name..'_'..serial),0,0,false,false,nil)
   assert(valid(o),'Charge HUD '..kind..' unavailable');return o
  end
  local panel=node('CanvasPanel','Panel');building=panel;local slot=parent:AddChildToCanvas(panel)
  local ax,ay,x,y=0,1,40,-230 -- job 1621: fallback bottom-left until the hexes' geometry is known (was 175,-270 in the health-bar canvas)
  if valid(nativeSlot)then pcall(function()
   local a=nativeSlot:GetAnchors();ax,ay=a.Minimum.X,a.Minimum.Y
   local p=nativeSlot:GetPosition();x,y=p.X,p.Y-60
   local al=nativeSlot:GetAlignment();local alignX,alignY=al.X,al.Y;local size=nativeSlot:GetSize();x=x-alignX*size.X;y=y-alignY*size.Y
  end)end
  slot:SetMinimum({X=ax,Y=ay});slot:SetMaximum({X=ax,Y=ay});slot:SetPosition({X=x,Y=y});slot:SetSize({X=320,Y=54});slot:SetZOrder(20)
  -- Half-size presentation; preserve every child and font proportion.
  panel:SetRenderTransformPivot({X=0,Y=0});panel:SetRenderScale({X=.5,Y=.5})
  panel:SetVisibility(3)
  local function place(child,x,y,w,z)
   local s=panel:AddChildToCanvas(child);s:SetPosition({X=x,Y=y});s:SetSize({X=w,Y=z});return child
  end
  local bg=place(node('Border','Back'),0,0,320,54);bg:SetBrushColor({R=.015,G=.025,B=.055,A=.94})
  local edge=place(node('Border','Edge'),0,0,3,54)
  local top=place(node('Border','Top'),3,0,317,1)
  local jewel=place(node('Border','Diamond'),12,13,7,7);jewel:SetRenderTransformAngle(45)
  local title=place(node('TextBlock','Title'),28,5,226,24);title:SetText(FText('KAMEHAMEHA'))
  local text=place(node('TextBlock','Percent'),252,3,58,27);text:SetJustification(2)
  local function font(label,size)
   pcall(function()
    local f=label:GetPropertyValue('Font');local ref=prop(hud,'MaxHealth');local source=valid(ref)and prop(ref,'Font')
    if source then f.FontObject=source.FontObject;f.TypefaceFontName=FName(source.TypefaceFontName:ToString())end
    f.Size=size;label:SetFont(f)
    label:SetShadowOffset({X=1,Y=1});label:SetShadowColorAndOpacity({R=0,G=0,B=0,A=.9})
   end)
  end
  font(title,14);font(text,18)
  local bar=place(node('ProgressBar','Fill'),12,35,296,8);bar:SetPercent(0)
  bar:SetPropertyValue('BorderPadding',{X=0,Y=0})
  local notch=place(node('Border','Threshold75'),12+296*.75,32,2,14);notch:SetBrushColor({R=1,G=.75,B=.22,A=.9})
  local rail=place(node('Border','Rail'),12,47,296,1);rail:SetBrushColor({R=.15,G=.28,B=.4,A=.8})
  state={slot=slot,panel=panel,hud=hud,pc=pc,bar=bar,text=text,edge=edge,top=top,jewel=jewel,title=title};building=nil
  log('KAME_HUD native health-bar charge gauge ready')
 end
 -- job 1621: on-screen rect of a native HUD widget (cached geometry -> viewport units), nil when unknown / collapsed
 local SBL
 local function finite(n)return type(n)=='number'and n==n and math.abs(n)<math.huge end
 local function rectOf(hud,w)
  if not valid(w)then return end
  local ok,x,y,sw,sh=pcall(function()
   if not valid(SBL)then SBL=StaticFindObject('/Script/UMG.Default__SlateBlueprintLibrary')end
   local geo=w:GetCachedGeometry();local size=SBL:GetLocalSize(geo)
   local px,vp={},{}
   local r=SBL:LocalToViewport(hud,geo,{X=0,Y=0},px,vp)
   if type(r)=='table'and r.ViewportPosition then vp=r.ViewportPosition end
   return vp.X,vp.Y,size and size.X,size and size.Y
  end)
  if ok and finite(x)and finite(y)and finite(sw)and finite(sh)and sw>4 and sh>4 and(x>0 or y>0)then return{x=x,y=y,w=sw,h=sh}end
 end
 local function placeGauge(s)
  local ki=prop(s.hud,'KiSelect');local cl=rectOf(s.hud,ki)
  local par;pcall(function()par=ki:GetParent()end)
  local pr=rectOf(s.hud,par)
  if pr and pr.w<=360 and pr.h<=360 and(not cl or pr.w>=cl.w)then cl=pr end -- the hexes' own panel (all three), not the whole HUD
  local sb=prop(s.hud,'SizeBox_Health');if not valid(sb)then sb=prop(s.hud,'healthbar')end
  local x,y=M.place(cl,rectOf(s.hud,sb))
  if not x then return end
  local key=math.floor(x)..':'..math.floor(y);if key==s.placeKey then return end;s.placeKey=key
  s.slot:SetMinimum({X=0,Y=0});s.slot:SetMaximum({X=0,Y=0});s.slot:SetAlignment({X=0,Y=0});s.slot:SetPosition({X=x,Y=y})
  log('KAME_HUD gauge above the skill hexes x='..math.floor(x)..' y='..math.floor(y)..(cl and''or' (no hex geometry: health bar)'))
 end
 h.place=function()if state then placeGauge(state)end end
 function h.update(owner,phase,ratio)
  if reset then h.clear()end
  if phase~='charging'or not owner or not valid(owner.pc)then hide();return end
  if state and(not valid(state.panel)or not valid(state.hud)or not state.hud:IsInViewport()or not sameWorld(state.hud,owner.pc))then h.clear()end
  if not state then
   if os.time()<retry then return end;retry=os.time()+2;local ok,why=pcall(create,owner.pc)
   if not ok then if valid(building)then building:RemoveFromParent()end;building=nil;error(why)end
  end
  if not state then return end
  ratio=math.max(0,math.min(1,ratio or 0));if not state.visible then state.panel:SetVisibility(3);state.visible=true;state.placeAt=0 end
  if os.clock()>=(state.placeAt or 0)or os.clock()<(state.placeAt or 0)-5 then state.placeAt=os.clock()+2;pcall(placeGauge,state)end -- job 1621
  local title=require('special_beams').title(options.mode);if state.titleText~=title then state.title:SetText(FText(title));state.titleText=title end
  state.bar:SetPercent(ratio)
  local percent=M.percent(ratio)
  if percent~=state.percent then state.text:SetText(FText(tostring(percent)..'%'));state.percent=percent end
  local tier=M.tier(ratio)
  if tier~=state.tier then
   local color=colors[tier];state.bar:SetFillColorAndOpacity(color);state.edge:SetBrushColor(color);state.top:SetBrushColor(color);state.jewel:SetBrushColor(color);state.tier=tier
  end
 end
 return h
end
return M
