local power=require('goku_power_fraction')
local M={}
local current
local function valid(o)return o and o:IsValid()end
local event='BndEvt__InGameMenuWidget_POWERPERCENTAGE_K2Node_ComponentBoundEvent_214_OnFloatValueChangedEvent__DelegateSignature'
local function nativeFull(menu)
    -- Native damage receivers read an integer POWERRMETER from this buffer.
    -- Keep that route at 100; GokuMod applies the precise fraction exactly once.
    menu[event](menu,100)
end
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
function M.closed()if current then current.open=false;current.pressed=false end end
function M.tick(menu,log)
    if not valid(menu) or not menu:IsInViewport() or not menu:IsVisible()then M.closed();return end
    local canvas=menu:GetPropertyValue('ENERGY_MENU')
    if not valid(canvas) or not canvas:IsVisible()then M.closed();return end
    if not current or not valid(current.menu) or current.menu:GetFullName()~=menu:GetFullName() then
        local slider=menu:GetPropertyValue('POWERPERCENTAGE')
        local old=menu:GetPropertyValue('PERCENTAGE')
        if not valid(slider) or not valid(old)then return end
        if not power.enabled then assert(power.set(tostring(slider:GetValue())))end
        local tree=menu:GetPropertyValue('WidgetTree');local outer=valid(tree) and tree or menu
        local function make(cls,name)
            return StaticConstructObject(StaticFindObject('/Script/UMG.'..cls),outer,FName(name),0,0,false,false,nil)
        end
        local input=make('EditableTextBox','GokuPrecisePowerInput')
        local button=make('Button','GokuPrecisePowerApply')
        local label=make('TextBlock','GokuPrecisePowerLabel')
        assert(valid(input) and valid(button) and valid(label),'Guc girisi olusturulamadi')
        input:SetText(FText(power.format(power.percent)))
        input:SetHintText(FText('0 - 100 %'))
        -- font size now set in dress()
        label:SetText(FText('UYGULA'));button:SetContent(label)
        -- Native ENERGY_MENU uses a left / vertical-center anchor.
        local oslot=old:GetPropertyValue('Slot');local p=oslot:GetPosition()
        -- Claude 2026-11-07 job 1375 MENU_LAYOUT: one tidy panel (goku_menu_layout) instead of loose render-scaled boxes
        local okL,errL=pcall(function()require('goku_menu_layout').row(menu,canvas,outer,1,'GUC %',input,button,label,{R=.12,G=.32,B=.9,A=1},p,log)end)
        if not okL then
         slot(canvas,input,15,p.Y-24,150,40)
         slot(canvas,button,15,p.Y+30,150,34)
         dress(input,button,label,{R=.12,G=.32,B=.9,A=1})
         log('MENU_LAYOUT fallback row 1: '..tostring(errL))
        end
        old:SetVisibility(1) -- Collapsed; the editable percentage replaces it.
        slider:SetValue(power.percent);nativeFull(menu)
        current={menu=menu,input=input,button=button,label=label,slider=slider,lastSlider=slider:GetValue(),open=true}
        log('Hassas guc yuzdesi ENERGY menusune eklendi')
    end
    pcall(function()require('goku_menu_layout').tick(menu,canvas,log)end) -- Claude 2026-11-07 job 1375 MENU_LAYOUT
    local c=current
    if not c.open then
        -- SETPOWERMETER restores native integer 100 when reopening this tab.
        -- That is not a new user choice; restore the precise field first.
        c.slider:SetValue(power.percent);nativeFull(menu)
        c.lastSlider=c.slider:GetValue();c.input:SetText(FText(power.format(power.percent)));c.open=true
    end
    local value=c.slider:GetValue()
    if value~=c.lastSlider then
        assert(power.set(string.format('%.12f',value)))
        c.input:SetText(FText(power.format(power.percent)));nativeFull(menu)
        c.lastSlider=value
    end
    local down=c.button:IsPressed()==true
    if down and not c.pressed then
        local raw=c.input:GetText():ToString();local n,why=power.set(raw)
        local over=tonumber(((tostring(raw):gsub('%%',''):gsub(',','.')):match('^%s*(.-)%s*$')));over=over and over>100 -- job 1434b SETTINGS_AUDIT: >100 is applied as 100 with a warning
        if n then
            nativeFull(menu);c.slider:SetValue(n);nativeFull(menu)
            c.lastSlider=c.slider:GetValue();c.input:SetText(FText(power.format(n)))
            c.label:SetText(FText('UYGULA'));pcall(function()require('goku_menu_layout').status(menu,over and"GUC % en fazla 100 olabilir: 100 uygulandi"or'',over)end);log('Kullanilan guc: %'..power.format(n))
        else pcall(function()require('goku_menu_layout').status(menu,why,true)end) end
    end
    c.pressed=down
end
require('goku_travel_guard').listen(function()current=nil end)
return M
-- job 1375 MENU_LAYOUT
