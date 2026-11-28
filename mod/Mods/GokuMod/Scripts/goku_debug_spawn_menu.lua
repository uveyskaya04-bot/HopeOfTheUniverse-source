local function GokuLangL(s)local f=rawget(_G,'GokuL');if f and type(s)=='string'then return f(s)end;return s end -- Claude 2026-11-07 job 1366 MOD_ENGLISH: combo options follow the AYARLAR language (TR = unchanged)
-- Real NPC encounter controls; the world continues while this panel is open.
local Travel=require('goku_travel_guard')
local Order=require('goku_debug_order')
local M={};local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function str(v)if type(v)=='string'then return v end;return v and v:ToString()or''end
function M.new(helpers,core,log)
 local last={id=core.catalog[1]and core.catalog[1].id,search='',sort=0,count='1',interval='5',distance='10',limit='200',team=0,hero=0,costume=1,follow='4',height='0',power='100'} -- COMPANIONS
 local active,cls,retained,marker;local ui=StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary')
 local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics');local api={}
 function api.preload()
  if valid(cls)and valid(retained)and valid(marker)then return true end
  local p='/Game/GokuPhoto/Runtime/GokuPhotoLibrary';local lib=StaticFindObject(p..'.GokuPhotoLibrary')
  if not valid(lib)then lib=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(p..'.GokuPhotoLibrary'),PackageName=FName(p),PackagePath=FName('/Game/GokuPhoto/Runtime'),AssetName=FName('GokuPhotoLibrary'),AssetClass=FName('ObjectLibrary')})end
  assert(valid(lib),'Menu kutuphanesi hazir degil')
  cls=StaticFindObject('/Game/GokuPhoto/UI/WBP_GokuPhoto.WBP_GokuPhoto_C');assert(valid(cls),'Menu sinifi hazir degil')
  local base=StaticFindObject('/Script/Engine.ObjectLibrary');assert(valid(base));local outer=base:GetOuter();assert(valid(outer))
  retained=StaticConstructObject(base,outer,FName('GokuDebugMenuRetention'),0x80,0,false,false,nil);assert(valid(retained));retained:SetPropertyValue('Objects',{lib,cls})
  marker=StaticFindObject('/Script/Engine.GokuDebugMenuActive')
  if not valid(marker)then marker=StaticConstructObject(base,outer,FName('GokuDebugMenuActive'),0x80,0,false,false,nil);assert(valid(marker));marker:SetPropertyValue('bIsFullyLoaded',false)end
  return true
 end
 function api.close(travel)
  local o=active;active=nil;if valid(marker)then marker:SetPropertyValue('bIsFullyLoaded',false)end;if not o then return end
  local function safe(fn)local ok,e=pcall(fn);if not ok then log('DEBUG_MENU cleanup '..tostring(e))end end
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
  if not valid(cls)or not valid(marker)then log('DEBUG_MENU acilis hazirligini bekle');return end
  Travel.arm();local o={pc=pc,pawn=pawn,world=world:GetFullName(),cursor=prop(pc,'bShowMouseCursor'),buttons={},controls={},team='enemy'};active=o
  local w=ui:Create(pc,cls,pc);assert(valid(w),'Menu olusturulamadi');o.widget=w
  local root=w:GetPropertyValue('PhotoPanel'):GetParent();local tree=w:GetPropertyValue('WidgetTree')
  w:SetVisibility(4);root:SetVisibility(4)
  for i=0,root:GetChildrenCount()-1 do root:GetChildAt(i):SetVisibility(1)end
  local originalFont=w:GetPropertyValue('PhotoValues'):GetPropertyValue('Font');local serial=0
  local function make(kind,name)
   serial=serial+1;local c=StaticConstructObject(StaticFindObject('/Script/UMG.'..kind),tree,FName('Debug_'..name..serial),0,0,false,false,nil);assert(valid(c));return c
  end
  local panel=make('CanvasPanel','Panel');local slot=root:AddChildToCanvas(panel);slot:SetPosition({X=26,Y=44});slot:SetSize({X=620,Y=840});slot:SetZOrder(60)
  local layout=StaticFindObject('/Script/UMG.Default__WidgetLayoutLibrary');local viewport=layout:GetViewportSize(pc);local dpi=layout:GetViewportScale(pc)
  local scale=math.max(.3,math.min(1,(viewport.Y/math.max(.1,dpi)-70)/840));panel:SetRenderTransformPivot({X=0,Y=0});panel:SetRenderScale({X=scale,Y=scale})
  local function put(c,x,y,width,height)local s=panel:AddChildToCanvas(c);s:SetPosition({X=x,Y=y});s:SetSize({X=width,Y=height});s:SetZOrder(2);return c end
  local function label(name,value,x,y,width,size)
   local c=make('TextBlock',name);local font=c:GetPropertyValue('Font');font.FontObject=originalFont.FontObject;font.TypefaceFontName=originalFont.TypefaceFontName;font.Size=size or 14;c:SetFont(font);c:SetText(FText(value));c:SetColorAndOpacity({SpecifiedColor={R=.88,G=.97,B=1,A=1},ColorUseRule=0});return put(c,x,y,width,38)
  end
  local bg=make('Border','Background');bg:SetBrushColor({R=.012,G=.024,B=.042,A=.97});put(bg,0,0,620,840):GetPropertyValue('Slot'):SetZOrder(0)
  local line=make('Border','Accent');line:SetBrushColor({R=.15,G=.8,B=1,A=1});put(line,0,0,620,4)
  label('Title','DEBUG / NPC SPAWNER',18,16,580,24);label('Hint','NUMPAD 0: ac/kapat  |  ESC: kapat',18,52,580,13)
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
  label('SearchLabel','NPC ARA',18,94,350,14);input('Search',last.search,18,122,350):SetHintText(FText('Razul, troll, mage...'))
  label('SortLabel','SIRALAMA',388,94,214,14);combo('Sort',{'A - Z','GUCLUDEN GUCSUZE','GUCSUZDEN GUCLUYE'},388,122,214):SetSelectedIndex(last.sort)
  combo('NPC',{},18,170,584);local results={};local query,sortMode
  local function search()
   local q=str(o.controls.Search:GetText()):lower();local mode=o.controls.Sort:GetSelectedIndex();if q==query and mode==sortMode then return end
   local selected=results[o.controls.NPC:GetSelectedIndex()+1];local wanted=selected and selected.id or last.id
   query=q;sortMode=mode;results=Order.filtered(core.catalog,q,mode);o.controls.NPC:ClearOptions()
   local index=0
   for i,r in ipairs(results)do local title=(r.title:gsub('[\r\n]',' '));if mode~=0 and not r.power then title=title..' [guc verisi yok]'end;o.controls.NPC:AddOption(GokuLangL(title));if r.id==wanted then index=i-1 end end
   if #results>0 then o.controls.NPC:SetSelectedIndex(index)end
  end;search()
  label('Count','ADET',18,220,132);label('Interval','ARALIK (sn)',166,220,132);label('Distance','UZAKLIK (m)',314,220,132);label('Limit','AKTIF SINIR',462,220,142)
  input('Count',last.count,18,252,132);input('Interval',last.interval,166,252,132);input('Distance',last.distance,314,252,132);input('Limit',last.limit,462,252,140)
  label('TeamLabel','BIR SONRAKI GRUBUN TARAFI',18,302,584,14);combo('Team',{'DUSMAN','DOST'},18,334,584):SetSelectedIndex(last.team)
  -- COMPANION_MENU (user 01.11 09:59): our DB characters live in the NUMPAD 3 menu now
  local heroes={};local transList={};o.heroPoll=function()end
  label('MovedHint','BIZIM DB KARAKTERLERI: NUMPAD 3 MENUSU',18,382,584,15)
  label('WorldHint','Dunya devam eder. Test NPC omru: 15 oyun dakikasi (dost kahramanlar kalici).\nDost NPCler: asagidaki DOSTLARA SALDIRI ayari.',18,532,584,12)
  local function configure()
   local row=assert(results[o.controls.NPC:GetSelectedIndex()+1],'Once bir NPC sec')
   core.configure({id=row.id,count=str(o.controls.Count:GetText()),interval=str(o.controls.Interval:GetText()),distance=str(o.controls.Distance:GetText()),limit=str(o.controls.Limit:GetText())})
   core.setTeam(o.controls.Team:GetSelectedIndex()==1 and'friend'or'enemy')
  end
  local function remember()
   local row=results[o.controls.NPC:GetSelectedIndex()+1];if row then last.id=row.id end;last.search=str(o.controls.Search:GetText());last.sort=o.controls.Sort:GetSelectedIndex();last.team=o.controls.Team:GetSelectedIndex()
   for _,key in ipairs({'Count','Interval','Distance','Limit'})do last[key:lower()]=str(o.controls[key]:GetText())end
  end
  local function button(name,title,x,y,width,action)
   local b=make('Button',name);b:SetPropertyValue('IsFocusable',false);b:SetBackgroundColor({R=.05,G=.2,B=.29,A=1})
   local t=make('TextBlock',name..'Text');local font=t:GetPropertyValue('Font');font.FontObject=originalFont.FontObject;font.Size=14;t:SetFont(font);t:SetText(FText(title));t:SetColorAndOpacity(white);t:SetJustification(1);b:SetContent(t);put(b,x,y,width,42);o.buttons[#o.buttons+1]={button=b,action=action}
  end
  button('Once','HEMEN SPAWNLA',18,576,280,function()configure();core.once();remember();api.close(false)end)
  button('Repeat','OTOMATIK BASLAT',314,576,288,function()configure();core.start();remember();api.close(false)end)
  button('Stop','DURDUR',18,630,280,function()core.stop()end)
  button('Apply','AYARLARI UYGULA',314,630,288,configure)
  -- SPAWN_DELETE_LIST (user 01.11 01:47): HEPSI or one of the NPCs I spawned
  combo('Delete',{'HEPSI'},18,684,380);local deleteKeys={};local deleteSig;local deleteTick=0
  o.deletePoll=function(force)
   deleteTick=deleteTick+1;if not force and deleteTick%10~=0 then return end
   local c=o.controls.Delete;if c:IsOpen()then return end
   local list=core.owned();local sig={};for _,a in ipairs(list)do sig[#sig+1]=a.key or''end;sig=table.concat(sig,'|')
   if sig==deleteSig then return end;deleteSig=sig
   local was=deleteKeys[c:GetSelectedIndex()];c:ClearOptions();c:AddOption(GokuLangL('HEPSI'));deleteKeys={};local pick=0
   for i,a in ipairs(list)do c:AddOption(GokuLangL(i..'. '..tostring(a.title or'NPC'):gsub('[\r\n]',' ')..(a.team=='friend'and' (dost)'or' (dusman)')));deleteKeys[i]=a.key;if a.key and a.key==was then pick=i end end
   c:SetSelectedIndex(pick)
  end
  o.deletePoll(true)
  button('Clear','SIL',410,684,192,function()local k=deleteKeys[o.controls.Delete:GetSelectedIndex()];if k then core.removeKey(k)else core.clear()end;deleteSig=nil end)
  o.status=label('Status','Hazir',18,742,584,13);button('Close','KAPAT',18,786,584,function()api.close(false)end)
  o.search=search
  local ffText;ffText=nil -- COMPANION_MENU friendly-fire switch (user 01.11 09:54 'dost birimlere saldiriyi ac kapa')
  button('FriendlyFire','DOSTLARA SALDIRI: '..(core.companions.friendlyFire and'ACIK'or'KAPALI'),18,426,584,function()end)
  local ffRow=o.buttons[#o.buttons];ffRow.action=function()core.companions.friendlyFire=not core.companions.friendlyFire;log('FRIENDLY_FIRE '..tostring(core.companions.friendlyFire))
   pcall(function()ffRow.button:GetContent():SetText(FText('DOSTLARA SALDIRI: '..(core.companions.friendlyFire and'ACIK'or'KAPALI')))end)end
  pc:SetIgnoreMoveInput(true);o.move=true;pc:SetIgnoreLookInput(true);o.look=true;pc:DisableInput(pc);o.input=true
  if valid(prop(pawn,'InputComponent'))then pawn:DisableInput(pc);o.pawnInput=true end
  marker:SetPropertyValue('bIsFullyLoaded',true);pc:SetPropertyValue('bShowMouseCursor',true);w:AddToViewport(2000);ui:SetInputMode_GameAndUIEx(pc,nil,0,false);ui:SetFocusToGameViewport()
 end
 local function dispatch(fn)Travel.queue(function()local ok,e=pcall(fn);if not ok then api.close(false);log('DEBUG_MENU '..tostring(e))end end)end
 local function typing()
  if not active then return false end
  for _,name in ipairs({'Search','Count','Interval','Distance','Limit','Follow','Height','Power'})do local c=active.controls[name];if c and(c:HasKeyboardFocus()or c:HasFocusedDescendants())then return true end end
  for _,name in ipairs({'NPC','Team','Sort','Hero','HCostume','HTrans','Delete'})do local c=active.controls[name];if c and c:IsOpen()then return true end end
  return false
 end
 function api.start()
  core.startTimer();require('goku_keybinds').reg('spawnMenu',function()if not typing()then dispatch(open)end end);RegisterKeyBind(0x1B,function()if active then dispatch(function()api.close(false)end)end end)
  Travel.listen(function()api.close(true)end)
  Travel.loop(1000,function()local ok=pcall(api.preload);if ok then return true end end) -- CLAUDE 2650 KEYBINDS: Numpad 0 above = keybinds.txt spawnMenu
  Travel.loop(50,function()
   local o=active;if not o then return end
   local ok,e=pcall(function()
    if not valid(o.pc)or not valid(o.widget)or not valid(o.pawn)then api.close(false);return end
    if o.pc:GetWorld():GetFullName()~=o.world then api.close(true);return end
    local current=o.pc:K2_GetPawn();if not valid(current)or current:GetFullName()~=o.pawn:GetFullName()then api.close(false);return end
    o.search();o.heroPoll();o.deletePoll();local team=o.controls.Team:GetSelectedIndex()==1 and'friend'or'enemy';if team~=o.team then o.team=team;core.setTeam(team)end
    for _,row in ipairs(o.buttons)do
     local down=row.button:IsPressed()
     if row.pressed and not down and row.button:IsHovered()then
      local good,why=pcall(row.action);if not good then o.error=tostring(why)else o.error=nil end
      if active~=o then return end
      ui:DismissAllMenus();ui:SetInputMode_GameAndUIEx(o.pc,nil,0,false);ui:SetFocusToGameViewport()
     end;row.pressed=down
    end
    local state=core.state();o.status:SetText(FText(o.error or string.format('%s | Aktif %d | Sirada %d | %s',state.automatic and'OTOMATIK'or'TEK SEFER',state.alive,state.pending,state.message)))
   end)
   if not ok then api.close(false);log('DEBUG_MENU '..tostring(e))end
  end)
 end
 return api
end
return M
