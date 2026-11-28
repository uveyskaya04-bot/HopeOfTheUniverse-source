local function GokuLangL(s)local f=rawget(_G,'GokuL');if f and type(s)=='string'then return f(s)end;return s end -- Claude 2026-11-07 job 1366 MOD_ENGLISH: combo options follow the AYARLAR language (TR = unchanged)
local M={};local Choices=require('goku_melee_choices');local state;local nextScan=0;local lastError
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function same(a,b)return valid(a)and valid(b)and a:GetFullName()==b:GetFullName()end
local function attach(menu,pc)
 local canvas=prop(menu,'SKILLS_MELEE');if not valid(canvas)then return end
 local tree=prop(menu,'WidgetTree');if not valid(tree)then return end
 local fontSource=prop(menu,'TITLE');if not valid(fontSource)then return end
 local original=prop(fontSource,'Font');local serial=0
 local function make(kind,id)serial=serial+1;local w=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),tree,FName('GokuMelee_'..id..serial),0,0,false,false,nil);assert(valid(w));return w end
 local panel=make('CanvasPanel','Selectors');local slot=canvas:AddChildToCanvas(panel);slot:SetMinimum({X=.5,Y=.5});slot:SetMaximum({X=.5,Y=.5});slot:SetPosition({X=-640,Y=242});slot:SetSize({X=740,Y=198});slot:SetZOrder(12)
 local function put(w,x,y,width,height)local s=panel:AddChildToCanvas(w);s:SetPosition({X=x,Y=y});s:SetSize({X=width,Y=height});return w end
 local bg=make('Border','Background');bg:SetBrushColor({R=.012,G=.024,B=.042,A=.96});put(bg,0,0,740,198)
 local accent=make('Border','Accent');accent:SetBrushColor({R=.15,G=.8,B=1,A=1});put(accent,0,0,740,3)
 local white={SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0}
 local rows={}
 for index,channel in ipairs({'staff','staffLeft','sword','swordLeft'})do
  local y=13+(index-1)*44;local titles={staff='STAFF - SAG EL',staffLeft='STAFF - SOL EL',sword='SWORD - SAG EL',swordLeft='SWORD - SOL EL'};local title=titles[channel]
  local label=make('TextBlock',channel..'Label');local font=prop(label,'Font');font.FontObject=original.FontObject;font.TypefaceFontName=original.TypefaceFontName;font.Size=15;label:SetFont(font);label:SetText(FText(title));label:SetColorAndOpacity(white);put(label,14,y+8,240,32)
  local combo=make('ComboBoxString',channel);local cf=prop(combo,'Font');cf.FontObject=original.FontObject;cf.TypefaceFontName=original.TypefaceFontName;cf.Size=16;combo:SetPropertyValue('Font',cf);combo:SetPropertyValue('ForegroundColor',white);combo:SetPropertyValue('MaxListHeight',320)
  local style=prop(combo,'ItemStyle');style.TextColor=white;style.SelectedTextColor=white
  for _,key in ipairs({'EvenRowBackgroundBrush','OddRowBackgroundBrush','EvenRowBackgroundHoveredBrush','OddRowBackgroundHoveredBrush','ActiveBrush','ActiveHoveredBrush','InactiveBrush','InactiveHoveredBrush'})do local b=style[key];b.TintColor={SpecifiedColor={R=.035,G=.075,B=.11,A=1},ColorUseRule=0};b.DrawAs=3 end
  combo:SetPropertyValue('ItemStyle',style)
  local cs=prop(combo,'WidgetStyle');for _,key in ipairs({'Normal','Hovered','Pressed'})do cs.ComboButtonStyle.ButtonStyle[key].TintColor={SpecifiedColor={R=.045,G=.12,B=.18,A=1},ColorUseRule=0}end;combo:SetPropertyValue('WidgetStyle',cs)
  local selected=Choices.current(channel);local chosen=0;local options=Choices.options(channel)
  for i,r in ipairs(options)do combo:AddOption(GokuLangL(r.title));if r.id==selected then chosen=i-1 end end
  combo:SetSelectedIndex(chosen);put(combo,260,y,464,36);rows[channel]={widget=combo,index=chosen}
 end
 panel:SetVisibility(0);canvas:InvalidateLayoutAndVolatility();state={menu=menu,panel=panel,canvas=canvas,rows=rows};print('[GokuMelee] Independent right/left weapon selectors attached to native melee menu\n')
end
local function shown(w)local ok,v=pcall(function()return valid(w)and w:IsInViewport()end);return ok and v==true end
function M.tick(pc,candidate)
 if not valid(pc)then return end
 -- Claude 2026-11-02 (log audit): stale widgets on map exit are not UserWidgets any more -> every IsInViewport goes through shown()
 if not(state and shown(state.menu))then
  if os.clock()<nextScan then return end;nextScan=os.clock()+1
  local m=candidate
  if not shown(m)then
   m=nil;for _,w in ipairs(FindAllOf('InGameMenuWidget_C')or{})do if shown(w)and same(w:GetWorld(),pc:GetWorld())then m=w;break end end
  end
  if not valid(m)then return end
  local owner=m:GetOwningPlayer();if valid(owner)and not same(owner,pc)then return end
  Choices.preload();local ok,e=pcall(attach,m,pc);if not ok and tostring(e)~=lastError then lastError=tostring(e);print('[GokuMelee] '..lastError..'\n')end
 end
 if not state or not valid(state.canvas)then return end
 -- IsVisible does not account for a WidgetSwitcher parent: verify the active native page.
 local parent=state.canvas:GetParent();if valid(parent)then local ok,page=pcall(function()return parent:GetActiveWidget()end);if ok and not same(page,state.canvas)then return end end
 if not state.menu:IsVisible()then return end
 for channel,row in pairs(state.rows)do
  local index=row.widget:GetSelectedIndex()
  if index~=row.index then local options=Choices.options(channel);local choice=options[index+1];if choice and Choices.select(channel,choice.id)then row.index=index;print('[GokuMelee] '..channel..' = '..choice.id..'\n')else row.widget:SetSelectedIndex(row.index)end end
 end
end
local ok,Travel=pcall(require,'goku_travel_guard');if ok and Travel.listen then Travel.listen(function()state=nil;nextScan=0 end)end
return M
