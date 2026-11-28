-- Claude 2026-10-23 (user 22:05 'kamehameha icin sarj olma hizini artirabilecegim bir secenek, yazdigimiz sayiya gore hizlansin, maks 2 kat'):
-- typed Kamehameha charge-speed multiplier (1 = normal 15 s to full, 2 = twice as fast, 7.5 s). Text box + button in the ENERGY menu under
-- the camera distance; stored in kame_charge_speed.txt; kamehameha.lua multiplies its charge time step with M.factor().
-- 100-200 is also accepted as a percentage (150 = x1.5).
local Travel=require('goku_travel_guard')
local M={speed=1,MIN=1,MAX=2}
local path='Mods/GokuKameMenu/kame_charge_speed.txt'
local function valid(o)return o and o:IsValid()end
function M.parse(text)
 if type(text)~='string' then return nil end
 local s=text:match('^%s*(.-)%s*$'):gsub('[xX%%]',''):gsub(',','.')
 local n=tonumber(s);if not n or n~=n then return nil end
 if n>=100 and n<=200 then n=n/100 end
 if n<M.MIN or n>M.MAX then return nil end
 return n
end
function M.format(n)return (string.format('%.2f',n):gsub('0+$',''):gsub('%.$',''))end
do local f=io.open(path,'r');if f then local n=M.parse(f:read('*l') or '');f:close();if n then M.speed=n end end end
function M.set(text)
 local n=M.parse(text);if not n then return nil,'1 - 2 arasi yaz' end
 local f=io.open(path,'w');if f then f:write(tostring(n));f:close()end
 M.speed=n;return n
end
function M.factor()return M.speed end
local current
local function dress(input,button,label,color)
 -- Claude 2026-10-22 (user: the numbers are hard to read): bigger text, coloured button, shadowed label
 pcall(function()input:GetPropertyValue('WidgetStyle').Font.Size=20 end)
 pcall(function()input:SetRenderTransformPivot({X=0,Y=.5});input:SetRenderScale({X=1.3,Y=1.3})end)
 pcall(function()input:SetJustification(1)end)
 pcall(function()button:SetBackgroundColor(color)end)
 pcall(function()button:SetRenderTransformPivot({X=0,Y=.5});button:SetRenderScale({X=1.15,Y=1.15})end)
 pcall(function()label:SetJustification(1)end)
 pcall(function()label:SetShadowOffset({X=1.5,Y=1.5})end)
 pcall(function()label:SetShadowColorAndOpacity({R=0,G=0,B=0,A=.9})end)
end
local function slot(canvas,w,x,y,width,height)
 local s=canvas:AddChildToCanvas(w)
 s:SetMinimum({X=0,Y=.5});s:SetMaximum({X=0,Y=.5})
 s:SetPosition({X=x,Y=y});s:SetSize({X=width,Y=height});s:SetZOrder(10)
end
-- CLAUDE 2680 ECO_MOVE (user 23.11 23:36): the KAME SARJ HIZI row moved to AYARLAR > ISIN VE PATLAMA (goku_settings_panel, same file / range / M.set);
--  the ECO menu shows no KAME SARJ HIZI row any more. M.ECO_ROW=true brings the old ECO row back (goku_menu_layout then uses its 3-row panel again).
M.ECO_ROW=false
function M.closed()if current then current.pressed=false end end
function M.tick(menu,log)
 if not M.ECO_ROW then return end -- CLAUDE 2680
 if not valid(menu) or not menu:IsInViewport() or not menu:IsVisible()then M.closed();return end
 local canvas=menu:GetPropertyValue('ENERGY_MENU')
 if not valid(canvas) or not canvas:IsVisible()then M.closed();return end
 if not current or not valid(current.menu) or current.menu:GetFullName()~=menu:GetFullName() then
  local old=menu:GetPropertyValue('PERCENTAGE');if not valid(old)then return end
  local tree=menu:GetPropertyValue('WidgetTree');local outer=valid(tree) and tree or menu
  local function make(cls,name)return StaticConstructObject(StaticFindObject('/Script/UMG.'..cls),outer,FName(name),0,0,false,false,nil)end
  local input=make('EditableTextBox','GokuKameSpeedInput')
  local button=make('Button','GokuKameSpeedApply')
  local label=make('TextBlock','GokuKameSpeedLabel')
  assert(valid(input) and valid(button) and valid(label),'Sarj hizi girisi olusturulamadi')
  input:SetText(FText(M.format(M.speed)));input:SetHintText(FText('1 - 2 (x kat)'))
  label:SetText(FText('UYGULA'));button:SetContent(label)
  local p=old:GetPropertyValue('Slot'):GetPosition()
  -- Claude 2026-11-07 job 1375 MENU_LAYOUT: one tidy panel (goku_menu_layout) instead of loose render-scaled boxes
  local okL,errL=pcall(function()require('goku_menu_layout').row(menu,canvas,outer,3,'KAME SARJ HIZI x',input,button,label,{R=.85,G=.45,B=.05,A=1},p,log)end)
  if not okL then
   label:SetText(FText('KAME SARJ HIZI x'))
   slot(canvas,input,15,p.Y+192,150,40)
   slot(canvas,button,15,p.Y+244,150,34)
   dress(input,button,label,{R=.85,G=.45,B=.05,A=1})
   log('MENU_LAYOUT fallback row 3: '..tostring(errL))
  end
  current={menu=menu,input=input,button=button,label=label}
  log('Kamehameha sarj hizi ENERGY menusune eklendi')
 end
 pcall(function()require('goku_menu_layout').tick(menu,canvas,log)end) -- Claude 2026-11-07 job 1375 MENU_LAYOUT
 local c=current;local down=c.button:IsPressed()==true
 if down and not c.pressed then
  local n,why=M.set(c.input:GetText():ToString())
  if n then c.input:SetText(FText(M.format(n)));c.label:SetText(FText('UYGULA'));pcall(function()require('goku_menu_layout').status(menu,'',false)end);log('Kamehameha sarj hizi: x'..M.format(n))
  else pcall(function()require('goku_menu_layout').status(menu,why,true)end) end
 end
 c.pressed=down
end
Travel.listen(function()current=nil end)
return M
-- job 1375 MENU_LAYOUT
