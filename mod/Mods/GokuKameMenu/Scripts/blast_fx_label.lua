-- Claude 2026-10-30 (user 21:13): on-screen caption for the blast test ("TEST 14/61: Fx_Galaxy04"), added to the native Player_HUD
-- canvas like the charge gauge (owned TextBlock, FText only), hidden again after a few seconds.
local M={};local state;local serial=0
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function hud()
 local ok,list=pcall(FindAllOf,'Player_HUD_C');for _,o in ipairs(ok and list or{})do if valid(o)and o:IsInViewport()then return o end end
end
local function build()
 local h=hud();if not h then return end
 local canvas=prop(h,'CanvasPanel_0');local tree=prop(h,'WidgetTree');if not(valid(canvas)and valid(tree))then return end
 serial=serial+1
 local t=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),tree,FName('GokuBlastCaption'..serial),0,0,false,false,nil);if not valid(t)then return end
 local s=canvas:AddChildToCanvas(t);s:SetMinimum({X=.5,Y=0});s:SetMaximum({X=.5,Y=0});s:SetAlignment({X=.5,Y=0});s:SetPosition({X=0,Y=140});s:SetSize({X=1100,Y=60});s:SetZOrder(50)
 pcall(function()local f=t:GetPropertyValue('Font');f.Size=30;t:SetFont(f)end)
 pcall(function()t:SetJustification(1)end)
 pcall(function()t:SetColorAndOpacity({SpecifiedColor={R=1,G=.85,B=.3,A=1},ColorUseRule=0})end)
 pcall(function()t:SetShadowOffset({X=2,Y=2});t:SetShadowColorAndOpacity({R=0,G=0,B=0,A=1})end)
 state={text=t,hud=h,left=0}
end
function M.show(text,seconds)
 if not(state and valid(state.text)and valid(state.hud)and state.hud:IsInViewport())then state=nil;pcall(build)end
 if not state then return false end
 state.text:SetText(FText(text));state.text:SetVisibility(3);state.left=seconds or 6;return true
end
function M.tick(dt)
 if not state or state.left<=0 then return end
 state.left=state.left-(dt or 0)
 if state.left<=0 and valid(state.text)then pcall(function()state.text:SetVisibility(1)end)end
end
return M
