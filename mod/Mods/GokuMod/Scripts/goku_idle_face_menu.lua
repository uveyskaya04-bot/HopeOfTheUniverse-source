local function GokuLangL(s)local f=rawget(_G,'GokuL');if f and type(s)=='string'then return f(s)end;return s end -- Claude 2026-11-07 job 1366 MOD_ENGLISH: combo options follow the AYARLAR language (TR = unchanged)
-- Claude 2026-11-01 (user 10:09 'PD ye de ekleme yapaydin'): IDLE_FACE_MENU - the Page Down idle-face picker as a list built at runtime
-- (the old radial widget had a fixed button per face), so every expression of goku_face_preferences is offered.
local Travel=require('goku_travel_guard')
local M={};local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function str(v)if type(v)=='string'then return v end;return v and v:ToString()or''end
function M.new(helpers,prefs,log)
 local active,cls,marker;local ui=StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary')
 local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics');local api={}
 local function ready()
  if not valid(cls)then cls=StaticFindObject('/Game/GokuPhoto/UI/WBP_GokuPhoto.WBP_GokuPhoto_C')end
  if not valid(marker)then marker=StaticFindObject('/Script/Engine.GokuDebugMenuActive')end
  return valid(cls)and valid(marker)
 end
 function api.close(travel)
  local o=active;active=nil;if valid(marker)then marker:SetPropertyValue('bIsFullyLoaded',false)end;if not o then return end
  local function safe(fn)local ok,e=pcall(fn);if not ok then log('IDLE_FACE_MENU cleanup '..tostring(e))end end
  if valid(o.widget)then safe(function()o.widget:RemoveFromParent()end)end
  if valid(o.pc)then
   if o.move then safe(function()o.pc:SetIgnoreMoveInput(false)end)end
   if o.look then safe(function()o.pc:SetIgnoreLookInput(false)end)end
   if o.input then safe(function()o.pc:EnableInput(o.pc)end)end
   safe(function()o.pc:SetPropertyValue('bShowMouseCursor',o.cursor);ui:DismissAllMenus();ui:SetInputMode_GameOnly(o.pc);ui:SetFocusToGameViewport()end)
   local current=o.pc:K2_GetPawn()
   if not travel and o.pawnInput and valid(o.pawn)and valid(current)and current:GetFullName()==o.pawn:GetFullName()then safe(function()o.pawn:EnableInput(o.pc)end)end
  end
 end
 local function open()
  if active then api.close(false);return end
  if Travel.blocked()or Travel.cameraActive()then return end
  local pc=helpers.GetPlayerController();if not valid(pc)then return end
  local pawn=pc:K2_GetPawn();local world=pc:GetWorld()
  if not valid(pawn)or not valid(world)or pawn:IsActorBeingDestroyed()then return end
  local owner=prop(pawn,'PlayerReference');if not valid(owner)then owner=pawn end
  if not valid(prop(owner,'SaveBuffer'))then log('DEBUG_MENU oyun dunyasinin hazir olmasini bekle');return end
  if gs:IsGamePaused(pc)or prop(pc,'bShowMouseCursor')==true or prop(pc,'bCinematicMode')==true or pc:IsMoveInputIgnored()or pc:IsLookInputIgnored()then log('DEBUG_MENU once diger menuyu/sahneyi kapat');return end
  if not ready()then log('IDLE_FACE_MENU acilis hazirligini bekle');return end
  Travel.arm();local o={pc=pc,pawn=pawn,world=world:GetFullName(),cursor=prop(pc,'bShowMouseCursor'),buttons={},controls={}};active=o
  local w=ui:Create(pc,cls,pc);assert(valid(w),'Menu olusturulamadi');o.widget=w
  local root=w:GetPropertyValue('PhotoPanel'):GetParent();local tree=w:GetPropertyValue('WidgetTree')
  w:SetVisibility(4);root:SetVisibility(4)
  for i=0,root:GetChildrenCount()-1 do root:GetChildAt(i):SetVisibility(1)end
  local originalFont=w:GetPropertyValue('PhotoValues'):GetPropertyValue('Font');local serial=0
  local function make(kind,name)
   serial=serial+1;local c=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),tree,FName('Debug_'..name..serial),0,0,false,false,nil);assert(valid(c));return c
  end
  local panel=make('CanvasPanel','Panel');local slot=root:AddChildToCanvas(panel);slot:SetPosition({X=26,Y=44});slot:SetSize({X=620,Y=300});slot:SetZOrder(60)
  local layout=StaticFindObject('/Script/UMG.Default__WidgetLayoutLibrary');local viewport=layout:GetViewportSize(pc);local dpi=layout:GetViewportScale(pc)
  local scale=math.max(.3,math.min(1,(viewport.Y/math.max(.1,dpi)-70)/300));panel:SetRenderTransformPivot({X=0,Y=0});panel:SetRenderScale({X=scale,Y=scale})
  local function put(c,x,y,width,height)local s=panel:AddChildToCanvas(c);s:SetPosition({X=x,Y=y});s:SetSize({X=width,Y=height});s:SetZOrder(2);return c end
  local function label(name,value,x,y,width,size)
   local c=make('TextBlock',name);local font=c:GetPropertyValue('Font');font.FontObject=originalFont.FontObject;font.TypefaceFontName=originalFont.TypefaceFontName;font.Size=size or 14;c:SetFont(font);c:SetText(FText(value));c:SetColorAndOpacity({SpecifiedColor={R=.88,G=.97,B=1,A=1},ColorUseRule=0});return put(c,x,y,width,38)
  end
  local bg=make('Border','Background');bg:SetBrushColor({R=.012,G=.024,B=.042,A=.97});put(bg,0,0,620,300):GetPropertyValue('Slot'):SetZOrder(0)
  local line=make('Border','Accent');line:SetBrushColor({R=.15,G=.8,B=1,A=1});put(line,0,0,620,4)
  label('Title','BOS DURUS YUZU',18,16,580,24);label('Hint','PAGE DOWN: ac/kapat | ESC: kapat | secim aninda uygulanir',18,52,584,12)
  local white={SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0}
  local function tint(brush,r,g,b)
   brush.TintColor={SpecifiedColor={R=r,G=g,B=b,A=1},ColorUseRule=0}
  end
  local function fontFor(c,size)
   local font=c:GetPropertyValue('Font');font.FontObject=originalFont.FontObject;font.TypefaceFontName=originalFont.TypefaceFontName;font.Size=size;return font
  end
  local function input(name,value,x,y,width)
   local c=make('EditableTextBox',name);local style=c:GetPropertyValue('WidgetStyle');local font=style.Font;font.FontObject=originalFont.FontObject;font.TypefaceFontName=originalFont.TypefaceFontName;font.Size=16;style.Font=font;style.ForegroundColor=white;style.FocusedForegroundColor=white;style.BackgroundColor={SpecifiedColor={R=.035,G=.065,B=.095,A=1},ColorUseRule=0};c:SetPropertyValue('WidgetStyle',style);c:SetText(FText(value));put(c,x,y,width,34);o.controls[name]=c;return c
  end
  local function combo(name,options,x,y,width)
   local c=make('ComboBoxString',name)
   -- Set before the underlying Slate widget is built, including popup row text.
   c:SetPropertyValue('Font',fontFor(c,16));c:SetPropertyValue('ForegroundColor',white)
   local rows=c:GetPropertyValue('ItemStyle');rows.TextColor=white;rows.SelectedTextColor=white
   for _,key in ipairs({'EvenRowBackgroundBrush','OddRowBackgroundBrush'})do local brush=rows[key];tint(brush,.025,.045,.07);brush.DrawAs=3 end
   for _,key in ipairs({'ActiveBrush','ActiveHoveredBrush','InactiveBrush','InactiveHoveredBrush','EvenRowBackgroundHoveredBrush','OddRowBackgroundHoveredBrush'})do local brush=rows[key];tint(brush,.06,.25,.35);brush.DrawAs=3 end
   c:SetPropertyValue('ItemStyle',rows)
   local style=c:GetPropertyValue('WidgetStyle');for _,key in ipairs({'Normal','Hovered','Pressed'})do tint(style.ComboButtonStyle.ButtonStyle[key],.045,.12,.18)end
   c:SetPropertyValue('WidgetStyle',style);c:SetPropertyValue('MaxListHeight',440)
   for _,s in ipairs(options)do c:AddOption(GokuLangL(s))end;c:SetSelectedIndex(0);put(c,x,y,width,36);o.controls[name]=c;return c
  end
  local titles={};local cur=0;local val=prefs.get()
  for i,r in ipairs(prefs.rows)do titles[i]=r.title;if r.name==val then cur=i-1 end end
  label('FaceLabel','YUZ IFADESI ('..#prefs.rows..' secenek)',18,82,584,13)
  combo('Face',titles,18,106,584):SetSelectedIndex(cur)
  local function button(name,title,x,y,width,action)
   local b=make('Button',name);b:SetPropertyValue('IsFocusable',false);b:SetBackgroundColor({R=.05,G=.2,B=.29,A=1})
   local t=make('TextBlock',name..'Text');local font=t:GetPropertyValue('Font');font.FontObject=originalFont.FontObject;font.Size=13;t:SetFont(font);t:SetText(FText(title));t:SetColorAndOpacity(white);t:SetJustification(1);b:SetContent(t);put(b,x,y,width,40);o.buttons[#o.buttons+1]={button=b,action=action};return t
  end
  local sel=cur
  o.poll=function()
   local i=o.controls.Face:GetSelectedIndex()
   if i~=sel and not o.controls.Face:IsOpen()then sel=i;local r=prefs.rows[i+1];if r then local ok=prefs.set(r.name);o.message='Bos durus yuzu: '..r.title..(ok and''or' (kaydedilemedi)');log('Bos durus yuzu: '..r.name)end end
  end
  button('Close','KAPAT',18,160,584,function()api.close(false)end)
  o.status=label('Status','Secili: '..(titles[cur+1]or'-'),18,214,584,13)
  pc:SetIgnoreMoveInput(true);o.move=true;pc:SetIgnoreLookInput(true);o.look=true;pc:DisableInput(pc);o.input=true
  if valid(prop(pawn,'InputComponent'))then pawn:DisableInput(pc);o.pawnInput=true end
  marker:SetPropertyValue('bIsFullyLoaded',true);pc:SetPropertyValue('bShowMouseCursor',true);w:AddToViewport(2000);ui:SetInputMode_GameAndUIEx(pc,nil,0,false);ui:SetFocusToGameViewport()
 end
 function api.preload()return ready()end
 local function dispatch(fn)Travel.queue(function()local ok,e=pcall(fn);if not ok then api.close(false);log('IDLE_FACE_MENU '..tostring(e))end end)end
 local started=false
 function api.start()
  if started then return end;started=true
  require('goku_keybinds').reg('faceMenu',function()if active and active.controls.Face and active.controls.Face:IsOpen()then return end;dispatch(open)end)
  RegisterKeyBind(0x1B,function()if active then dispatch(function()api.close(false)end)end end) -- CLAUDE 2650 KEYBINDS: PageDown above = keybinds.txt faceMenu
  Travel.listen(function()api.close(true)end)
  Travel.loop(50,function()
   local o=active;if not o then return end
   local ok,e=pcall(function()
    if not valid(o.pc)or not valid(o.widget)or not valid(o.pawn)then api.close(false);return end
    if o.pc:GetWorld():GetFullName()~=o.world then api.close(true);return end
    o.poll()
    for _,row in ipairs(o.buttons)do
     local down=row.button:IsPressed()
     if row.pressed and not down and row.button:IsHovered()then local good,why=pcall(row.action);if active~=o then return end end;row.pressed=down
    end
    if o.message then o.status:SetText(FText(o.message))end
   end)
   if not ok then api.close(false);log('IDLE_FACE_MENU '..tostring(e))end
  end)
 end
 api.start()
 return api
end
return M
