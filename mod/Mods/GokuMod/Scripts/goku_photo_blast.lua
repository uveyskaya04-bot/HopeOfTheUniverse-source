-- Claude 2026-10-30 (user 21:31 'foto moduna butun patlama efektlerini ekle; iki oran: boyut ve animasyonun basindan sonuna'):
-- photo-mode panel next to the photo settings. EKLE places the chosen native blast effect in front of the character; per placed effect
-- BOYUT (effect size) and ANIMASYON % (0 = first frame, 100 = last frame of its SURE seconds) are applied with UYGULA. The effect is
-- simulated in DesiredAge mode while the world is paused, so the chosen moment stays frozen for the photo. Render-only, removed on close.
local LIST=require('goku_photo_blast_list')
local M={}
local function valid(o)if not o then return false end;local ok,r=pcall(function()return o:IsValid()end);return ok and r==true end
local Style=require('goku_photo_style') -- PHOTO_STYLE
local function text(v)if type(v)=='string'then return v end;local ok,s=pcall(function()return v:ToString()end);return ok and s or''end
local function num(v)return tonumber((text(v):gsub(',','.')))end
local function short(r)return r[1]:match('NS_(.+)$')end
local DEF={size=20,scale=5,actor=3}
local systems,held={},nil
local function system(path)
 if valid(systems[path])then return systems[path]end
 local n=path:match('[^/]+$');local o=StaticFindObject(path..'.'..n)
 if not valid(o)then local r=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
  if valid(r)then pcall(function()o=r:GetAsset({ObjectPath=FName(path..'.'..n),PackageName=FName(path),PackagePath=FName(path:match('(.+)/[^/]+$')),AssetName=FName(n),AssetClass=FName('NiagaraSystem')})end)end end
 assert(valid(o),'Efekt yuklenemedi: '..n);systems[path]=o
 pcall(function()local cls=StaticFindObject('/Script/Engine.ObjectLibrary');local l={};for _,v in pairs(systems)do if valid(v)then l[#l+1]=v end end
  if not valid(held)then held=StaticConstructObject(cls,cls:GetOuter(),FName('GokuPhotoBlastRetained'),0x80,0,false,false,nil)end;held:SetPropertyValue('Objects',l)end)
 return o
end
function M.new(o,log,ctx)
 local tree,root,font=ctx.tree,ctx.root,ctx.font
 local api={};local controls={};local buttons={};local serial=0;local y=0;local placed={};local selection=0
 local dark={R=.018,G=.03,B=.05,A=.62};local accent={R=.75,G=.5,B=1,A=1};local white={R=.92,G=.96,B=1,A=1} -- PHOTO_GLASS
 local function make(class,n)serial=serial+1;local w=StaticConstructObject(StaticFindObject('/Script/UMG.'..class),tree,FName('GokuPhotoBlast_'..n..serial),0,0,false,false,nil);assert(valid(w),'Photo blast control unavailable');return w end
 local H=360
 local panel=make('CanvasPanel','Panel');local slot=root:AddChildToCanvas(panel);slot:SetPosition({X=ctx.x,Y=44});slot:SetSize({X=420,Y=H});slot:SetZOrder(40)
 panel:SetRenderTransformPivot({X=0,Y=0});panel:SetRenderScale({X=ctx.scale,Y=ctx.scale})
 local function put(w,x,yy,width,height)local s=panel:AddChildToCanvas(w);s:SetPosition({X=x,Y=yy});s:SetSize({X=width,Y=height});s:SetZOrder(2);return w end
 local function label(n,value,x,yy,w,h,size,color)
  local t=make('TextBlock',n);local f=t:GetPropertyValue('Font');f.FontObject=font.FontObject;f.TypefaceFontName=font.TypefaceFontName;f.Size=(size or 12)+2;t:SetFont(f);t:SetText(FText(value));t:SetColorAndOpacity({SpecifiedColor=color or white,ColorUseRule=0});return put(t,x,yy,w,h)
 end
 local bg=make('Border','Background');bg:SetBrushColor(dark);put(bg,0,0,420,H):GetPropertyValue('Slot'):SetZOrder(0)
 local line=make('Border','Accent');line:SetBrushColor(accent);put(line,0,0,420,3)
 local function heading(s)y=y+8;label('Heading',s,16,y,388,24,15,accent);y=y+28 end
 local function combo(n,items,width,x)local c=make('ComboBoxString',n);for _,s in ipairs(items)do c:AddOption(s)end;c:SetSelectedOption(items[1]or'');pcall(function()local fo=c:GetPropertyValue('Font');fo.Size=14;c:SetPropertyValue('Font',fo)end);put(c,x or 16,y,width or 388,30);pcall(Style.combo,c);controls[n]=c;return c end -- READABLE
 local function input(n,value,width,x)local c=make('EditableTextBox',n);c:SetText(FText(value));pcall(function()local s=c:GetPropertyValue('WidgetStyle');s.Font.Size=14;c:SetPropertyValue('WidgetStyle',s)end);put(c,x or 16,y,width or 388,30);pcall(Style.input,c);controls[n]=c;return c end -- READABLE_INPUT
 local function button(n,title,fn,width,x)
  local b=make('Button',n);b:SetPropertyValue('IsFocusable',false);b:SetBackgroundColor({R=.22,G=.12,B=.36,A=1})
  local t=make('TextBlock','ButtonLabel');local f=t:GetPropertyValue('Font');f.FontObject=font.FontObject;f.Size=14;t:SetFont(f);t:SetText(FText(title));t:SetJustification(1);b:SetContent(t)
  put(b,x or 16,y,width or 388,30);buttons[#buttons+1]={button=b,action=fn,pressed=false};return b
 end
 heading('PATLAMA EFEKTI')
 local names={};for i,r in ipairs(LIST)do names[i]=i..': '..short(r)end
 combo('Effect',names);y=y+38
 label('DistHint','Mesafe (m, karakterin onu) / yukseklik (m)',16,y,388,20,11);y=y+22
 input('Dist','30',184);input('Up','0',194,210);y=y+38
 local function list()
  controls.Placed:ClearOptions();for i,p in ipairs(placed)do controls.Placed:AddOption(i..': '..short(p.row))end
  selection=math.min(math.max(1,selection),#placed);if selection>0 then controls.Placed:SetSelectedIndex(selection-1)end
 end
 local function fields()
  local p=placed[selection];if not p then return end
  controls.Size:SetText(FText(string.format('%.2f',p.size)));controls.Pct:SetText(FText(string.format('%.0f',p.pct)));controls.Dur:SetText(FText(string.format('%.1f',p.dur)))
 end
 local function apply(p)
  local nc=p.nc;assert(valid(nc),'Efekt artik yok')
  if p.row[2]=='size'then for _,n in ipairs({'EffectSize','User.EffectSize'})do pcall(function()nc:SetVariableFloat(FName(n),p.size)end)end
  elseif p.row[2]=='scale'then for _,n in ipairs({'Scale','User.Scale','scale','User.scale'})do pcall(function()nc:SetVariableFloat(FName(n),p.size)end)end
  else nc:SetWorldScale3D({X=p.size,Y=p.size,Z=p.size})end
  local age=math.max(0,math.min(1,p.pct/100))*p.dur
  -- going back in time (or new size) restarts the simulation, then it is advanced to the requested moment and held there
  nc:ReinitializeSystem();pcall(function()nc:SetAgeUpdateMode(1)end);pcall(function()nc:SetSeekDelta(1/30)end)
  nc:Activate(true);pcall(function()nc:SetDesiredAge(age)end);pcall(function()nc:SeekToDesiredAge(age)end)
  p.age=age;log(string.format('PHOTO_BLAST %s size=%.2f anim=%.0f%% (%.2fs of %.1fs)',short(p.row),p.size,p.pct,age,p.dur))
 end
 button('Add','EFEKTI EKLE',function()
  local row=LIST[controls.Effect:GetSelectedIndex()+1];assert(row,'Once bir efekt sec')
  local d=assert(num(controls.Dist:GetText()),'Mesafe sayi olmali');local up=num(controls.Up:GetText())or 0
  assert(math.abs(d)<=2000 and math.abs(up)<=2000,'Mesafe en fazla 2000 m')
  local pos=o.pawn:K2_GetActorLocation();local f=o.pawn:GetActorForwardVector()
  local loc={X=pos.X+f.X*d*100,Y=pos.Y+f.Y*d*100,Z=pos.Z+up*100}
  local lib=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')
  local nc=lib:SpawnSystemAtLocation(o.pawn,system(row[1]),loc,{Pitch=0,Yaw=0,Roll=0},{X=1,Y=1,Z=1},false,false,0,false)
  assert(valid(nc),'Efekt olusturulamadi')
  pcall(function()nc:SetTickableWhenPaused(true)end);pcall(function()nc:SetForceSolo(true)end)
  local p={nc=nc,row=row,size=DEF[row[2]]or 3,pct=50,dur=5};placed[#placed+1]=p;selection=#placed;list();fields();apply(p)
 end,240)
 button('Remove','KALDIR',function()
  local p=placed[selection];if not p then return end
  if valid(p.nc)then pcall(function()p.nc:DeactivateImmediate()end);pcall(function()p.nc:DestroyComponent()end)end
  table.remove(placed,selection);list();fields()
 end,140,264);y=y+38
 combo('Placed',{});y=y+38
 label('SizeHint','BOYUT / ANIMASYON % (0-100) / SURE (sn)',16,y,388,20,11);y=y+22
 input('Size','20',122);input('Pct','50',122,149);input('Dur','5',122,282);y=y+38
 button('Apply','UYGULA',function()
  local p=placed[selection];assert(p,'Once bir efekt ekle')
  p.size=assert(num(controls.Size:GetText()),'Boyut sayi olmali');p.pct=assert(num(controls.Pct:GetText()),'Animasyon % sayi olmali');p.dur=assert(num(controls.Dur:GetText()),'Sure sayi olmali')
  assert(p.size>0 and p.size<=1000,'Boyut 0-1000');assert(p.pct>=0 and p.pct<=100,'Animasyon %0-100');assert(p.dur>0 and p.dur<=60,'Sure 0-60 sn')
  apply(p)
 end);y=y+38
 local status=label('Status','Animasyon %: 0 = ilk kare, 100 = SURE sonundaki kare.',16,y,388,40,11,accent);y=y+44
 assert(y<=H,'Photo blast panel overflow')
 local selected
 function api.typing()
  for _,n in ipairs({'Dist','Up','Size','Pct','Dur'})do local c=controls[n];if valid(c)and(c:HasKeyboardFocus()or c:HasFocusedDescendants())then return true end end
  for _,n in ipairs({'Effect','Placed'})do local c=controls[n];if valid(c)and c:IsOpen()then return true end end
  return false
 end
 function api.show(show)panel:SetVisibility(show and 4 or 1)end
 function api.tick()
  local s=text(controls.Placed:GetSelectedOption());if s~=selected then selected=s;selection=tonumber(s:match('^(%d+):'))or selection;fields()end
  for _,row in ipairs(buttons)do
   local pressed=row.button:IsPressed()
   if row.pressed and not pressed and row.button:IsHovered()then
    local ok,e=pcall(row.action);if ok then status:SetText(FText('Efekt guncellendi.'))else status:SetText(FText(tostring(e):match(':%d+: (.+)$')or tostring(e)));log('PHOTO_BLAST '..tostring(e))end
   end
   row.pressed=pressed
  end
 end
 function api.close(travel)
  if travel then placed={};return end
  for _,p in ipairs(placed)do if valid(p.nc)then pcall(function()p.nc:DeactivateImmediate()end);pcall(function()p.nc:DestroyComponent()end)end end
  placed={};pcall(function()panel:RemoveFromParent()end)
 end
 return api
end
return M
