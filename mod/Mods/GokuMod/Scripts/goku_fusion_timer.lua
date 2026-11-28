-- Claude 2026-11-04 job 647 (user 00:07 '13: olsun'): on-screen fusion timer. While Gogeta / Vegito is limited (CC Goku not
-- unlocked) a small owned TextBlock on the native player HUD shows the time left (FUZYON m:ss); it disappears when the fusion ends.
-- Text is only ever written with SetText(FText(...)).
local M={};local serial=0
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local st={}
local function hud(pc)
 for _,w in pairs(FindAllOf('Player_HUD_C')or{})do
  if valid(w)and w:IsInViewport()then local ok,o=pcall(function()return w:GetOwningPlayer()end);if not ok or not valid(o)or o:GetFullName()==pc:GetFullName()then return w end end
 end
end
local function build(pc)
 local h=hud(pc);if not h then return end
 local parent=prop(h,'CanvasPanel_0');local tree=prop(h,'WidgetTree');if not valid(parent)or not valid(tree)then return end
 for i=parent:GetChildrenCount()-1,0,-1 do local old=parent:GetChildAt(i);if valid(old)and old:GetFName():ToString():find('^GokuFusionTimer_')then old:RemoveFromParent()end end
 serial=serial+1
 local t=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),tree,FName('GokuFusionTimer_'..serial),0,0,false,false,nil)
 if not valid(t)then return end
 local s=parent:AddChildToCanvas(t)
 s:SetAnchors({Minimum={X=.5,Y=0},Maximum={X=.5,Y=0}});s:SetAlignment({X=.5,Y=0});s:SetPosition({X=0,Y=28});s:SetAutoSize(true);s:SetZOrder(30)
 pcall(function()t:SetColorAndOpacity({SpecifiedColor={R=1,G=.78,B=.25,A=1},ColorUseRule=0})end)
 pcall(function()t:SetShadowOffset({X=1.5,Y=1.5})end);pcall(function()t:SetShadowColorAndOpacity({R=0,G=0,B=0,A=.85})end)
 pcall(function()t:SetJustification(1)end)
 t:SetVisibility(1);st.text=t;st.hud=h;st.shown=nil;st.last=nil
end
function M.update(pc,left)
 -- left = seconds left (number) or nil = hide
 if not valid(pc)then return end
 if left==nil then if valid(st.text)and st.shown then st.text:SetVisibility(1);st.shown=false end;return end
 if not valid(st.text)or not valid(st.hud)or not st.hud:IsInViewport()then st.text=nil;pcall(build,pc)end
 if not valid(st.text)then return end
 left=math.max(0,math.floor(left));local s=string.format('FUZYON %d:%02d',left//60,left%60)
 if st.last~=s then st.last=s;pcall(function()st.text:SetText(FText(s))end)end
 if not st.shown then st.text:SetVisibility(3);st.shown=true end
end
function M.clear()st={}end
return M
