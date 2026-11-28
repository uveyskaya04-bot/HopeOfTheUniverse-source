-- Owned photo controls, native environment preview and render-only NPC staging.
local Forms=require('goku_photo_forms')
local NPC=require('goku_photo_npcs')
local Env=require('goku_photo_environment')
local M={}
local function valid(o)if not o then return false end;local ok,r=pcall(function()return o:IsValid()end);return ok and r==true end
local Style=require('goku_photo_style') -- PHOTO_STYLE
local function text(v)if type(v)=='string'then return v end;local ok,s=pcall(function()return v:ToString()end);return ok and s or''end
local function num(v)return tonumber((text(v):gsub(',','.')))end
function M.new(o,log,formChange)
 local widget=o.widget;local tree=widget:GetPropertyValue('WidgetTree');local root=widget:GetPropertyValue('PhotoPanel'):GetParent()
 local api={editing=false};local controls={};local buttons={};local y=0;local serial=0
 local dark={R=.018,G=.03,B=.05,A=.62};local cyan={R=.25,G=.85,B=.96,A=1};local white={R=.92,G=.96,B=1,A=1} -- PHOTO_GLASS
 local function make(class,n)
  serial=serial+1;local w=StaticConstructObject(StaticFindObject('/Script/UMG.'..class),tree,FName('GokuPhotoExtra_'..n..serial),0,0,false,false,nil);assert(valid(w),'Photo control unavailable');return w
 end
 local panel=make('CanvasPanel','Panel');local slot=root:AddChildToCanvas(panel);slot:SetPosition({X=24,Y=44});slot:SetSize({X=420,Y=860});slot:SetZOrder(40)
 local layout=StaticFindObject('/Script/UMG.Default__WidgetLayoutLibrary');local size=layout:GetViewportSize(o.pc);local dpi=layout:GetViewportScale(o.pc)
 local scale=math.min(1,(size.Y/math.max(.1,dpi)-72)/860);panel:SetRenderTransformPivot({X=0,Y=0});panel:SetRenderScale({X=scale,Y=scale})
 local function put(w,x,yy,width,height)
  local s=panel:AddChildToCanvas(w);s:SetPosition({X=x,Y=yy});s:SetSize({X=width,Y=height});s:SetZOrder(2);return w
 end
 local font=widget:GetPropertyValue('PhotoValues'):GetPropertyValue('Font')
 local function label(n,value,x,yy,w,h,size,color)
  local t=make('TextBlock',n);local f=t:GetPropertyValue('Font');f.FontObject=font.FontObject;f.TypefaceFontName=font.TypefaceFontName;f.Size=(size or 12)+2;t:SetFont(f);t:SetText(FText(value));t:SetColorAndOpacity({SpecifiedColor=color or white,ColorUseRule=0});return put(t,x,yy,w,h)
 end
 local bg=make('Border','Background');bg:SetBrushColor(dark);put(bg,0,0,420,860):GetPropertyValue('Slot'):SetZOrder(0)
 local line=make('Border','Accent');line:SetBrushColor(cyan);put(line,0,0,420,3)
 local function heading(s)y=y+8;label('Heading',s,16,y,388,24,15,cyan);y=y+28 end
 local function combo(n,items,width,x)
  local c=make('ComboBoxString',n);for _,s in ipairs(items)do c:AddOption(s)end
  c:SetSelectedOption(items[1]or'');pcall(function()local fo=c:GetPropertyValue('Font');fo.Size=14;c:SetPropertyValue('Font',fo)end);put(c,x or 16,y,width or 388,30);pcall(Style.combo,c);controls[n]=c;return c -- READABLE
 end
 local function input(n,value,width,x)
  local c=make('EditableTextBox',n);c:SetText(FText(value));pcall(function()local s=c:GetPropertyValue('WidgetStyle');s.Font.Size=14;c:SetPropertyValue('WidgetStyle',s)end);put(c,x or 16,y,width or 388,30);pcall(Style.input,c);controls[n]=c;return c -- READABLE_INPUT
 end
 local function button(n,title,fn,width,x)
  local b=make('Button',n);b:SetPropertyValue('IsFocusable',false);b:SetBackgroundColor({R=.08,G=.24,B=.33,A=1});local t=make('TextBlock','ButtonLabel');local f=t:GetPropertyValue('Font');f.FontObject=font.FontObject;f.Size=14;t:SetFont(f);t:SetText(FText(title));t:SetJustification(1);b:SetContent(t);put(b,x or 16,y,width or 388,30);buttons[#buttons+1]={button=b,action=fn};return b
 end
 heading('FOTOGRAF SAHNESI');label('EditHint','1: fare / kamera (F7 de kullanilir)',16,y,388,22,12,cyan);y=y+26
 combo('Form',{'ACTUEL',table.unpack(Forms.visibleNames and Forms.visibleNames()or Forms.names)}) -- job 1539: no hidden non-canon form;y=y+38
 heading('YUZ IFADESI')
 button('FacePrev','ONCEKI YUZ',function()if o.face then o.face.cycle(-1)end end,184)
 button('FaceNext','SONRAKI YUZ',function()if o.face then o.face.cycle(1)end end,194,210);y=y+38
 heading('SAAT VE HAVA')
 local ok,environment=pcall(Env.new,o.pc,log);if ok then api.environment=environment else log('PHOTO_ENV unavailable '..tostring(environment))end
 local env=api.environment
 local hour=env and env.hour or 12;local minute=math.floor(hour*60+.5)%1440
 input('Time',string.format('%02d:%02d',math.floor(minute/60),minute%60),170)
 button('ApplyTime','SAATI UYGULA',function()
  if not env or not env.available then return end
  local value=text(controls.Time:GetText());local h,m=value:match('^(%d%d?):(%d%d)$');local t=h and tonumber(h)+tonumber(m)/60 or num(value)
  assert(t and t>=0 and t<24 and(not m or tonumber(m)<60),'Saat 00:00 ile23:59 olmali');env.time(t)
 end,210,194);y=y+38
 local weather={'MEVCUT HAVA'};for _,r in ipairs(Env.weather)do weather[#weather+1]=r.title end
 combo('Weather',weather);y=y+38
 if not env or not env.available then controls.Time:SetIsEnabled(false);controls.Weather:SetIsEnabled(false)
 elseif not env.weatherAvailable then controls.Weather:SetIsEnabled(false)end
 heading('YANINA KARAKTER EKLE')
 input('Search','');controls.Search:SetHintText(FText('Ara: Goku, Vegeta, Trunks, Broly, Black, Razul...'));y=y+38
 combo('NPC',{});y=y+38
 api.npcs=NPC.new(o.pc,log);local results,selection={},0;local selectedGroup
 local function refreshResults()
  results=NPC.search(text(controls.Search:GetText()));controls.NPC:ClearOptions()
  for _,r in ipairs(results)do controls.NPC:AddOption(r.title:gsub('[\r\n]',' ')..' ['..r.id..']')end
  if #results>0 then controls.NPC:SetSelectedIndex(0)end
 end
 local costumeRefresh -- PHOTO_COSTUMES
 local function fields()
  if costumeRefresh then pcall(costumeRefresh)end
  local g=api.npcs.groups[selection];if not g then return end
  for i,k in ipairs({'X','Y','Z'})do controls[k]:SetText(FText(string.format('%.2f',(g.pos[k]-api.origin[k])/100)))end
  controls.Yaw:SetText(FText(string.format('%.1f',g.yaw)));controls.Scale:SetText(FText(string.format('%.2f',g.scale)))
 end
 local function groups()
  controls.Group:ClearOptions();controls.Group:AddOption('0: KARAKTERIM')
  for i,g in ipairs(api.npcs.groups)do if not g.player then controls.Group:AddOption(i..': '..g.title)end end
  local g=api.npcs.groups[selection];if not g or g.player then selection=0 end
  local label=selection==0 and '0: KARAKTERIM'or(selection..': '..g.title)
  controls.Group:SetSelectedOption(label);selectedGroup=label;fields()
 end
 local function target()
  if selection>0 and api.npcs.groups[selection]then return selection end
  local i=api.npcs.addPlayer(o.pawn);groups();return i
 end
 button('Add','KARAKTERI EKLE',function()
  local index=controls.NPC:GetSelectedIndex();assert(results[index+1],'Once bir NPC sec');selection=api.npcs.add(results[index+1].id);groups()
 end,240)
 button('Remove','KALDIR',function()if selection>0 then api.npcs.remove(selection);groups()end end,140,264);y=y+38
 combo('Group',{},240);combo('Costume',{'ORIJINAL'},140,264);y=y+38 -- PHOTO_COSTUMES
 local costumeSel=0
 costumeRefresh=function()
  local c=controls.Costume;c:ClearOptions();local list=selection>0 and api.npcs.costumes(selection)or{}
  if #list==0 then c:AddOption('ORIJINAL')else for _,e in ipairs(list)do c:AddOption(e.title)end end
  local g=api.npcs.groups[selection];costumeSel=math.max(0,((g and g.costumeIndex)or 1)-1);c:SetSelectedIndex(costumeSel)
 end
 heading('KONUM VE POZ')
 local pos=o.pawn:K2_GetActorLocation();api.origin={X=pos.X,Y=pos.Y,Z=pos.Z}
 label('PositionHint','X / Y / Z: karakterden uzaklik (metre)',16,y,388,22,11);y=y+24
 input('X','0',122);input('Y','0',122,149);input('Z','0',122,282);y=y+38
 label('YawHint','Yon (derece) / Boyut',16,y,388,20,11);y=y+22
 input('Yaw','0',184);input('Scale','1',194,210);y=y+38
 button('Move','KONUMU UYGULA',function()
  local selected=target()
  local v={};for _,k in ipairs({'X','Y','Z'})do v[k]=num(controls[k]:GetText());assert(v[k]and math.abs(v[k])<=100,'Konum en fazla100 metre olabilir')end
  api.npcs.move(selected,api.origin.X+v.X*100,api.origin.Y+v.Y*100,api.origin.Z+v.Z*100,assert(num(controls.Yaw:GetText()),'Yon sayi olmali'),assert(num(controls.Scale:GetText()),'Boyut sayi olmali'))
 end);y=y+38
 combo('Pose',NPC.presets);y=y+38
 button('PoseApply','POZU UYGULA',function()local i=target();assert(api.npcs.preset(i,controls.Pose:GetSelectedIndex()+1),'Bu model bu poza uygun degil');log('PHOTO_POSE preset target='..api.npcs.groups[i].title)end);y=y+38
 local status=label('Status','Degisiklikler fotograf moduna ozeldir.',16,y,388,48,11,cyan);y=y+48
 assert(y<=860,'Photo settings exceeds panel')
 groups();refreshResults();local query='';local form='ACTUEL';local weatherIndex=0
 local ui=StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary')
 function api.typing()
  for _,name in ipairs({'Time','Search','X','Y','Z','Yaw','Scale'})do
   local c=controls[name];if valid(c)and(c:HasKeyboardFocus()or c:HasFocusedDescendants())then return true end
  end
  for _,name in ipairs({'Form','Weather','NPC','Group','Costume','Pose'})do local c=controls[name];if valid(c)and c:IsOpen()then return true end end
  return false
 end
 function api.edit(enabled)
  api.editing=enabled==true;if api.editing then form=o.previewForm or'ACTUEL';controls.Form:SetSelectedOption(form)end;o.editing=api.editing;o.pc:SetPropertyValue('bShowMouseCursor',api.editing)
  widget:SetVisibility(api.editing and 4 or 3);root:SetVisibility(api.editing and 4 or 3)
  ui:DismissAllMenus()
  if api.editing then ui:SetInputMode_GameAndUIEx(o.pc,nil,0,false)else ui:SetInputMode_GameOnly(o.pc)end
  ui:SetFocusToGameViewport()
 end
 function api.show(show)
  panel:SetVisibility(show and 4 or 1);if not show and api.editing then api.edit(false)end
 end
 function api.tick()
  if not api.editing then return end
  local function perform(fn)local ok,e=pcall(fn);if not ok then status:SetText(FText('Secim uygulanamadi. Girdiyi veya secilen modeli kontrol et.'));log('PHOTO_OPTIONS '..tostring(e))else status:SetText(FText('Sahne guncellendi. Oyunun kaydi degismez.'))end end
  local q=text(controls.Search:GetText());if q~=query then query=q;refreshResults()end
  local chosen=text(controls.Form:GetSelectedOption());if chosen~=form then form=chosen;perform(function()formChange(chosen)end)end
  local index=controls.Weather:GetSelectedIndex();if index~=weatherIndex then weatherIndex=index;if index>0 and env and env.weatherAvailable then perform(function()env.setWeather(index)end)end end
  local group=text(controls.Group:GetSelectedOption());if group~=selectedGroup then selectedGroup=group;selection=tonumber(group:match('^(%d+):'))or 0;fields()end
  do local ci=controls.Costume:GetSelectedIndex();if ci~=costumeSel then costumeSel=ci;if selection>0 and #api.npcs.costumes(selection)>0 then perform(function()api.npcs.setCostume(selection,ci+1)end)end end end -- PHOTO_COSTUMES
  -- Native Slate must release mouse capture before loads/spawns change the UI.
  -- A held/cancelled press never executes an action; buttons don't take keyboard focus.
  local released={}
  for _,row in ipairs(buttons)do
   local pressed=row.button:IsPressed()
   if row.pressed and not pressed and row.button:IsHovered()then released[#released+1]=row.action end
   row.pressed=pressed
  end
  if #released>0 then
   for _,action in ipairs(released)do perform(action)end
   -- Adding/removing a model rebuilds the companion picker. Release its popup/focus
   -- after the completed click while retaining the same editing/cursor state.
   ui:DismissAllMenus();ui:SetInputMode_GameAndUIEx(o.pc,nil,0,false);ui:SetFocusToGameViewport()
   o.pc:SetPropertyValue('bShowMouseCursor',true)
  end
 end
 function api.close(travel)
  local function cleanup(fn)local ok,e=pcall(fn);if not ok then log('PHOTO_OPTIONS cleanup '..tostring(e))end end
  if api.environment then cleanup(function()api.environment.close(travel)end)end
  if api.npcs then cleanup(function()api.npcs.close(travel)end)end
  if not travel then cleanup(function()api.edit(false)end);cleanup(function()panel:RemoveFromParent()end)end
 end
 -- Claude 2026-10-30 (user 21:31): PHOTO_BLAST second panel with every blast effect (size + animation moment)
 do
  local ok,b=pcall(function()return require('goku_photo_blast').new(o,log,{tree=tree,root=root,font=font,scale=scale,x=24+math.floor(420*scale)+12})end)
  if ok then api.blast=b else log('PHOTO_BLAST unavailable '..tostring(b))end
  local pok,pz=pcall(function()return require('goku_photo_pose').new(o,log,{tree=tree,root=root,font=font,scale=scale,npcs=api.npcs,x=24+math.floor(420*scale)+12,y=44+math.floor(372*scale)})end) -- PHOTO_POSE panel
  if pok then api.pose=pz else log('PHOTO_POSE unavailable '..tostring(pz))end
  local lok,lk=pcall(function()return require('goku_photo_look').new(o,log,{tree=tree,root=root,font=font,scale=scale})end) -- PHOTO_LOOK panel
  if lok then api.look=lk else log('PHOTO_LOOK unavailable '..tostring(lk))end
  if api.blast or api.pose or api.look then
   local show,tick,close,typing=api.show,api.tick,api.close,api.typing
   function api.show(s)show(s);if api.blast then pcall(api.blast.show,s)end;if api.pose then pcall(api.pose.show,s)end;if api.look then pcall(api.look.show,s)end end
   function api.tick()tick();if api.blast and api.editing then local ok2,e=pcall(api.blast.tick);if not ok2 then log('PHOTO_BLAST tick '..tostring(e))end end;if api.pose then local ok3,e3=pcall(api.pose.tick,api.editing);if not ok3 then log('PHOTO_POSE tick '..tostring(e3))end end;if api.look then local ok4,e4=pcall(api.look.tick,api.editing);if not ok4 then log('PHOTO_LOOK tick '..tostring(e4))end end end
   function api.close(t)if api.blast then pcall(api.blast.close,t)end;if api.pose then pcall(api.pose.close,t)end;if api.look then pcall(api.look.close,t)end;close(t)end
   function api.typing()return typing()or(api.blast and api.blast.typing()==true)or(api.pose and api.pose.typing()==true)or(api.look and api.look.typing()==true)end
  end
 end
 return api
end
return M
