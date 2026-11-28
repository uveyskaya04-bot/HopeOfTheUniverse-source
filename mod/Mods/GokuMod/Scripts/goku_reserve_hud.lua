-- Owned, non-interactive reserve gauge attached to the native health HUD.
local M={};local serial=0
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function sameWorld(a,b)return valid(a)and valid(b)and a:GetWorld():GetFullName()==b:GetWorld():GetFullName()end
function M.amount(n,unit)
 unit=unit or 1
 if type(n)=='number'and n>0 and unit>1 then
  local exponent=math.log(n,10)+math.log(unit,10);local whole=math.floor(exponent)
  return string.format('%.3f e%d',10^(exponent-whole),whole)
 end
 if type(n)~='number'or n~=n or n<0 or n==math.huge then return '0'end
 local value=string.format('%.0f',n)
 if #value>60 then return string.format('%.3g',n)end
 local first=#value%3;if first==0 then first=3 end
 local text=value:sub(1,first);for i=first+1,#value,3 do text=text..'.'..value:sub(i,i+2)end
 return text
end
function M.new(log)
 local state,building,icon,retained;local retry=0;local cache
 local api={}
 function api.preload()
  if valid(icon)then return end
  local p='/Game/GokuReserveHUD/Runtime/GokuReserveHUDLibrary';local src=StaticFindObject(p..'.GokuReserveHUDLibrary')
  if not valid(src)then local reg=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers');src=reg:GetAsset({ObjectPath=FName(p..'.GokuReserveHUDLibrary'),PackageName=FName(p),PackagePath=FName('/Game/GokuReserveHUD/Runtime'),AssetName=FName('GokuReserveHUDLibrary'),AssetClass=FName('ObjectLibrary')})end
  assert(valid(src),'Kalkan ikon kutuphanesi bulunamadi');retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuReserveHUDRetained'),0x80,0,false,false,src)
  icon=StaticFindObject('/Game/GokuReserveHUD/UI/M_ReserveShield.M_ReserveShield');assert(valid(icon),'Kalkan ikon materyali bulunamadi')
 end
 function api.clear(travel)
  if not travel and state and valid(state.panel)then state.panel:RemoveFromParent()end
  state=nil;building=nil;cache=nil
 end
 local function hide()if state and state.visible and valid(state.panel)then state.panel:SetVisibility(1);state.visible=false end end
 local function create(pc)
  if not valid(icon)then return end
  local hud
  for _,w in pairs(FindAllOf('Player_HUD_C')or {})do
   if valid(w)and w:IsInViewport()and sameWorld(w,pc)then local owner=w:GetOwningPlayer();if not valid(owner)or owner:GetFullName()==pc:GetFullName()then hud=w;break end end
  end
  if not hud then return end
  local box=prop(hud,'SizeBox_Health');local parent=prop(hud,'CanvasPanel_0');local nativeSlot
  if valid(box)then pcall(function()local p=box:GetParent();if valid(p)and p:GetClass():GetFName():ToString()=='CanvasPanel'then parent=p;nativeSlot=prop(box,'Slot')end end)end
  local tree=prop(hud,'WidgetTree');if not valid(parent)or not valid(tree)then return end
  -- A persistent native HUD can survive map travel. Remove only our older roots.
  for i=parent:GetChildrenCount()-1,0,-1 do local old=parent:GetChildAt(i);if valid(old)and old:GetFName():ToString():find('^GokuReserve_Panel_')then old:RemoveFromParent()end end
  serial=serial+1
  local function node(kind,name)local o=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),tree,FName('GokuReserve_'..name..'_'..serial),0,0,false,false,nil);assert(valid(o),'Kalkan HUD '..kind..' olusturulamadi');return o end
  local ax,ay,x,y,width=0,1,175,-225,960
  if valid(nativeSlot)then pcall(function()
   local a=nativeSlot:GetAnchors();ax,ay=a.Minimum.X,a.Minimum.Y
   local p=nativeSlot:GetPosition();local size=nativeSlot:GetSize();local align=nativeSlot:GetAlignment();x=p.X-align.X*size.X;y=p.Y-align.Y*size.Y-25
   if size.X>=200 then width=math.max(320,math.min(1100,size.X))end
  end)end
  local panel=node('CanvasPanel','Panel');building=panel;local root=parent:AddChildToCanvas(panel)
  root:SetMinimum({X=ax,Y=ay});root:SetMaximum({X=ax,Y=ay});root:SetPosition({X=x,Y=y});root:SetSize({X=width,Y=20});root:SetZOrder(19);panel:SetVisibility(3)
  local function place(o,x,y,w,h,z)local s=panel:AddChildToCanvas(o);s:SetPosition({X=x,Y=y});s:SetSize({X=w,Y=h});s:SetZOrder(z or 0);return o end
  local back=place(node('Border','Back'),0,0,width,20,0);back:SetBrushColor({R=.008,G=.025,B=.07,A=.97})
  local bar=place(node('ProgressBar','Fill'),1,1,width-2,18,1);bar:SetPropertyValue('BorderPadding',{X=0,Y=0});bar:SetFillColorAndOpacity({R=.025,G=.38,B=1,A=1});bar:SetPercent(1)
  pcall(function()local style=bar:GetPropertyValue('WidgetStyle');style.BackgroundImage.TintColor.SpecifiedColor={R=.015,G=.05,B=.14,A=1};style.BackgroundImage.TintColor.ColorUseRule=0;style.FillImage.TintColor.SpecifiedColor={R=1,G=1,B=1,A=1};style.FillImage.TintColor.ColorUseRule=0 end)
  local top=place(node('Border','Edge'),1,0,width-2,1,3);top:SetBrushColor({R=.22,G=.78,B=1,A=.85})
  local glyph=place(node('Image','Icon'),-27,-5,26,26,4);glyph:SetBrushFromMaterial(icon)
  local text=place(node('TextBlock','Amount'),8,0,width-16,20,5);text:SetJustification(1);text:SetColorAndOpacity({SpecifiedColor={R=.87,G=.98,B=1,A=1},ColorUseRule=0});text:SetShadowOffset({X=1,Y=1});text:SetShadowColorAndOpacity({R=0,G=0,B=0,A=1})
  local source=prop(hud,'MaxHealth');local font=prop(text,'Font');local original=valid(source)and prop(source,'Font')
  if font then if original then font.FontObject=original.FontObject;local face=original.TypefaceFontName;font.TypefaceFontName=type(face)=='string'and FName(face)or FName(face:ToString())end;font.Size=12;text:SetFont(font)end
  state={panel=panel,hud=hud,pc=pc,bar=bar,text=text,visible=true};building=nil;log('KALKAN_HUD can barina baglandi')
 end
 function api.update(pc,pool)
  if not valid(pc)or not pool or not valid(pool.actor)or pool.actor:IsActorBeingDestroyed()or not sameWorld(pool.actor,pc)or (prop(pool.actor,'HealthPlayer')or 0)<=0 or pool.capacity<=0 then hide();return end
  if state and(not valid(state.panel)or not valid(state.hud)or not state.hud:IsInViewport()or not sameWorld(state.hud,pc)or not valid(state.pc)or state.pc:GetFullName()~=pc:GetFullName())then api.clear(not sameWorld(state.hud,pc))end
  if not state then
   if os.time()<retry then return end;retry=os.time()+2
   local ok,why=pcall(create,pc)
   if not ok then if valid(building)then building:RemoveFromParent()end;building=nil;error(why)end
  end
  if not state then return end
  local remaining=math.max(0,pool.capacity-pool.spent);local ratio=math.max(0,math.min(1,remaining/pool.capacity))
  if not state.visible then state.panel:SetVisibility(3);state.visible=true end
  local label='KALKAN  '..M.amount(remaining,pool.unitScale)
  if label~=cache then state.text:SetText(FText(label));cache=label end
  if ratio~=state.ratio then state.bar:SetPercent(ratio);state.ratio=ratio end
 end
 return api
end
return M
