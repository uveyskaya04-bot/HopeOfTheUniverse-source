-- Isolated freeze-frame photography; native pause plus a real-time EngineTick camera.
-- CLAUDE 1720 PHOTO_FRAME (user 20.11 'foto menu neden kasiyor???'; UE4SS.log 20.11 00:57:00-00:57:14):
--  * cadence: the camera ran on a 16 ms game-thread timer. Such a timer only fires on whole frames once 16 ms have passed, so with the
--    world paused (photo = SetGamePaused, the frame gets cheaper / faster) and with normal 14-19 ms frame jitter it skipped every 2nd
--    frame in an uneven pattern: the view stood still one frame and jumped two frames' worth the next (the stutter). Same cause as
--    job 1690 FACE_FRAME (20 ms face timer -> ~38 updates/s). The timer now asks for every frame (M.TICK) and the world's real time
--    (GetRealTimeSeconds: one value per frame, runs on while paused) gives one camera step per rendered frame with the real frame time;
--  * cost per frame: world / pawn / view-target / pause checks every M.CHECK s with the names cached at open (were 4-6 GetFullName per
--    frame); the camera transform is only written when it moved; the panel texts / visibilities are written only when they change
--    (were 2 SetText + 8 SetVisibility every 0.1 s, a Slate re-layout each time); the edit-mode UI polling (sliders / buttons) every
--    M.UI_DT s instead of every frame;
--  * PHOTO_CADENCE log line at close: camera updates per second, longest frame gap, Lua cost per update (to verify on the PC).
local Core=require('goku_photo_core')
local PhotoFace=require('goku_photo_face')
local M={MARKER='/Game/GokuPhoto/Runtime/GokuPhotoLibrary.GokuPhotoFrozen'}
M.TICK=4;M.MIN_DT=.003;M.CHECK=.1;M.UI_DT=.025 -- CLAUDE 1720 PHOTO_FRAME
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function quat(P,Y,R)
 local p,y,r=math.rad(P)/2,math.rad(Y)/2,math.rad(R)/2
 local sp,cp,sy,cy,sr,cr=math.sin(p),math.cos(p),math.sin(y),math.cos(y),math.sin(r),math.cos(r)
 return {X=cr*sp*sy-sr*cp*cy,Y=-cr*sp*cy-sr*cp*sy,Z=cr*cp*sy-sr*sp*cy,W=cr*cp*cy+sr*sp*sy}
end
function M.active()local o=StaticFindObject(M.MARKER);return valid(o)and prop(o,'bIsFullyLoaded')==true end
function M.new(helpers,log)
 local st,retained,marker,widgetClass,started,cameraMarker
 local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
 local ui=StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary')
 local Travel=require('goku_travel_guard')
 local keys={};local function key(n)keys[n]=keys[n]or {KeyName=FName(n)};return keys[n]end
 local function queue(fn)
  ExecuteInGameThread(function()local ok,e=pcall(fn);if not ok then if st then M.close('error')end;log('PHOTO '..tostring(e))end end,
   EngineTickAvailable and EGameThreadMethod and EGameThreadMethod.EngineTick or nil)
 end
 local function preload()
  if valid(widgetClass)and valid(marker)and valid(cameraMarker)then return end
  local path='/Game/GokuPhoto/Runtime/GokuPhotoLibrary';local name='GokuPhotoLibrary'
  local src=StaticFindObject(path..'.'..name)
  if not valid(src)then local reg=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers');src=reg:GetAsset({ObjectPath=FName(path..'.'..name),PackageName=FName(path),PackagePath=FName('/Game/GokuPhoto/Runtime'),AssetName=FName(name),AssetClass=FName('ObjectLibrary')})end
  assert(valid(src),'Foto mod kutuphanesi bulunamadi')
  local cls=StaticFindObject('/Script/Engine.ObjectLibrary')
  retained=StaticConstructObject(cls,src:GetOuter(),FName('GokuPhotoRetained'),0x80,0,false,false,src)
  marker=StaticFindObject(M.MARKER)
  if not valid(marker)then marker=StaticConstructObject(cls,src:GetOuter(),FName('GokuPhotoFrozen'),0x80,0,false,false,nil);marker:SetPropertyValue('bIsFullyLoaded',false)end
  cameraMarker=StaticFindObject('/Game/GokuPhoto/Runtime/GokuPhotoLibrary.GokuPhotoCameraActive')
  if not valid(cameraMarker)then cameraMarker=StaticConstructObject(cls,src:GetOuter(),FName('GokuPhotoCameraActive'),0x80,0,false,false,nil);cameraMarker:SetPropertyValue('bIsFullyLoaded',false)end
  widgetClass=StaticFindObject('/Game/GokuPhoto/UI/WBP_GokuPhoto.WBP_GokuPhoto_C');assert(valid(widgetClass),'Foto paneli bulunamadi')
  require('goku_photo_forms').preload()
 end
 local function safe(fn)local ok,e=pcall(fn);if not ok then log('PHOTO cleanup '..tostring(e))end end
 function M.close(reason)
  local o=st;st=nil
  require('goku_photo_forms').select('ACTUEL')
  if valid(marker)then marker:SetPropertyValue('bIsFullyLoaded',false)end
  if valid(cameraMarker)then cameraMarker:SetPropertyValue('bIsFullyLoaded',false)end
  if not o then return end
  do local cd=o.cad -- CLAUDE 1720 PHOTO_CADENCE (Lua only)
   if cd and cd.n>0 then local span=math.max(.001,(o.last or cd.from)-cd.from)
    log(string.format('PHOTO_CADENCE %.1f s: %d camera updates (%.0f/s), longest frame gap %.0f ms, gaps over 50 ms %d, Lua %.2f ms per update (%d timer calls)',span,cd.n,cd.n/span,cd.gap*1000,cd.long,cd.lua*1000/cd.n,cd.calls))end
  end
  if o.extras then safe(function()o.extras.close(reason=='travel')end)end
  if o.face then safe(function()o.face.close(reason=='travel')end)end
  if valid(o.widget)then safe(function()o.widget:RemoveFromParent()end)end
  -- Before LoadMap, release only the controller's owned native input flags.
  -- Never resolve the old pawn/view target or destroy actors across that boundary.
  if reason=='travel'then
   if valid(o.pc)then
    if o.moveOwned then safe(function()o.pc:SetIgnoreMoveInput(false)end)end
    if o.lookOwned then safe(function()o.pc:SetIgnoreLookInput(false)end)end
    if o.inputOwned then safe(function()o.pc:EnableInput(o.pc)end)end
    safe(function()o.pc:SetPropertyValue('bShowMouseCursor',o.cursor);ui:SetInputMode_GameOnly(o.pc)end)
    safe(function()o.pc:SetPropertyValue('bAutoManageActiveCameraTarget',o.autoCamera)end)
    safe(function()o.pc:SetPropertyValue('bShouldPerformFullTickWhenPaused',o.fullTick);o.pc:SetTickableWhenPaused(o.tickPaused)end)
   end
   return
  end
  local pc=o.pc
  if valid(pc)and pc:GetWorld():GetFullName()==o.world then
   if reason~='view-changed'then
    local target=reason=='pawn-change'and pc:K2_GetPawn()or o.previousView
    if valid(target)then safe(function()pc:SetViewTargetWithBlend(target,0,0,0,false)end)end
   end
   if o.pausedOwned then safe(function()gs:SetGamePaused(pc,o.wasPaused)end)end
   if o.moveOwned then safe(function()pc:SetIgnoreMoveInput(false)end)end
   if o.lookOwned then safe(function()pc:SetIgnoreLookInput(false)end)end
   safe(function()pc:SetPropertyValue('bShowMouseCursor',o.cursor);ui:SetInputMode_GameOnly(pc)end)
   safe(function()pc:SetPropertyValue('bAutoManageActiveCameraTarget',o.autoCamera)end)
   safe(function()pc:SetPropertyValue('bShouldPerformFullTickWhenPaused',o.fullTick);pc:SetTickableWhenPaused(o.tickPaused)end)
   if o.inputOwned then safe(function()pc:EnableInput(pc)end)end
   if o.pawnInputOwned and valid(o.pawn)and pc:K2_GetPawn():GetFullName()==o.pawn:GetFullName()then safe(function()o.pawn:EnableInput(pc)end)end
   for _,v in ipairs(o.hud or {})do if valid(v.widget)then safe(function()v.widget:SetVisibility(v.visibility)end)end end
   if valid(o.nativeHud)then safe(function()o.nativeHud:SetPropertyValue('bShowHUD',o.showHUD)end)end
  end
  if valid(o.cam)then safe(function()o.cam:K2_DestroyActor()end)end
  log('PHOTO kapandi: '..tostring(reason))
 end
 local function hideHUD(o)
  o.hud={}
  for _,w in pairs(FindAllOf('UserWidget')or {})do
   if valid(w)and w:IsInViewport()and w:IsVisible()and w:GetWorld():GetFullName()==o.world then
    local owner=w:GetOwningPlayer()
    if not valid(owner)or owner:GetFullName()==o.pc:GetFullName()then
     o.hud[#o.hud+1]={widget=w,visibility=prop(w,'Visibility')};w:SetVisibility(1)
    end
   end
  end
  o.nativeHud=o.pc:GetHUD();if valid(o.nativeHud)then o.showHUD=prop(o.nativeHud,'bShowHUD');o.nativeHud:SetPropertyValue('bShowHUD',false)end
 end
 local function place(o)
  local c=o.camera;local p=o.placed -- CLAUDE 1720: the transform is written only when the camera moved
  if not p or p.X~=c.pos.X or p.Y~=c.pos.Y or p.Z~=c.pos.Z or p.pitch~=c.pitch or p.yaw~=c.yaw or p.roll~=c.roll then
   o.cam:K2_SetActorTransform({Translation=c.pos,Rotation=quat(c.pitch,c.yaw,c.roll),Scale3D={X=1,Y=1,Z=1}},false,{},true)
   o.placed={X=c.pos.X,Y=c.pos.Y,Z=c.pos.Z,pitch=c.pitch,yaw=c.yaw,roll=c.roll}
  end
  o.comp:SetFieldOfView(c.fov)
  if o.appliedEV~=c.ev then
   local ps=o.comp:GetPropertyValue('PostProcessSettings');ps.bOverride_AutoExposureBias=true;ps.AutoExposureBias=c.ev
   o.comp:SetPostProcessBlendWeight(1);o.appliedEV=c.ev
  end
 end
 local function refresh(o)
  local w=o.widget;local c=o.camera
  -- CLAUDE 1720 PHOTO_UI: the 4 panel widgets are looked up once per photo session (children of o.widget, same lifetime; looked up
  --  again if one is no longer valid) and a visibility / text is written only when it changes
  local u=o.ui
  if not(u and valid(u.panel)and valid(u.grid)and valid(u.values)and valid(u.status))then
   u={panel=w:GetPropertyValue('PhotoPanel'),grid=w:GetPropertyValue('PhotoGrid'),values=w:GetPropertyValue('PhotoValues'),status=w:GetPropertyValue('PhotoStatus')};o.ui=u
  end
  local panel=c.panel and true or false;local grid=(c.panel and c.grid)and true or false
  if u.panelOn~=panel then u.panelOn=panel;u.panel:SetVisibility(panel and 3 or 1);if o.extras then o.extras.show(c.panel)end end
  if u.gridOn~=grid then u.gridOn=grid;u.grid:SetVisibility(grid and 3 or 1)end
  local values=string.format('FOV %.0f    EGIM %.0f\nHIZ %.1f m/s    POZLAMA %+.1f',c.fov,c.roll,c.speed/100,c.ev)..'\nYUZ: '..(o.face and o.face.label()or 'YOK')..' [3/4]'..'\nFORM: '..(o.previewForm or 'ACTUEL')..' [5/6]'
  if u.valuesText~=values then u.valuesText=values;u.values:SetText(FText(values))end
  local status=(o.frozen and 'DUNYA DONDU' or 'CANLI SERBEST KAMERA')..' / '..(c.orbit and 'YORUNGE' or 'SERBEST KAMERA')
  if u.statusText~=status then u.statusText=status;u.status:SetText(FText(status))end
 end
 local function selectForm(o,name)
  if not o.frozen then return end
  if o.face then o.face.close(false);o.face=nil end
  local forms=require('goku_photo_forms');local index=0
  if name~='ACTUEL'then for i,n in ipairs(forms.names)do if n==name then index=i;break end end;assert(index>0,'Unknown photo form')end
  o.previewIndex=index;o.previewForm=name;forms.select(name);o.rebindFaceAt=gs:GetRealTimeSeconds(o.pc)+.15
 end
 local function open(freeze)
  if st then M.close('toggle');return end
  if Travel.blocked()then log('PHOTO harita gecisi bitmeden acilmaz');return end -- PHOTO_OPEN_FIX
  local pc=helpers.GetPlayerController();if not valid(pc)then return end
  local pawn=pc:K2_GetPawn();if not valid(pawn)or pawn:IsActorBeingDestroyed()then log('PHOTO oyuncu hazir degil');return end
  -- a stuck ignore-input counter (no menu, no cursor, not paused, not a cinematic) must not block the photo mode forever
  if(pc:IsMoveInputIgnored()or pc:IsLookInputIgnored())and prop(pc,'bShowMouseCursor')~=true and not gs:IsGamePaused(pc)and prop(pc,'bCinematicMode')~=true then
   pcall(function()pc:ResetIgnoreMoveInput()end);pcall(function()pc:ResetIgnoreLookInput()end);log('PHOTO takili kalan giris kilidi sifirlandi')
  end
  if prop(pc,'bCinematicMode')==true or gs:IsGamePaused(pc)or pc:IsMoveInputIgnored()or pc:IsLookInputIgnored()or prop(pc,'bShowMouseCursor')==true then log('PHOTO once menuyu veya donusum sahnesini kapat');return end
  local view=pc:GetViewTarget();local ref=prop(pawn,'PlayerReference')
  if valid(view)and view:GetFullName()~=pawn:GetFullName()and not(valid(ref)and view:GetFullName()==ref:GetFullName())then log('PHOTO once kamera sahnesi bitsin ('..view:GetFName():ToString()..')');return end
  if not valid(widgetClass)or not valid(marker)then local ok,e=pcall(preload);if not ok then log('PHOTO preload '..tostring(e))end end
  if not valid(widgetClass)or not valid(marker)then log('PHOTO kutuphane henuz hazir degil; acilis yuklemesini bekle');return end;Travel.arm()
  local manager=prop(pc,'PlayerCameraManager');assert(valid(manager),'Oyuncu kamerasi bulunamadi')
  local rawPos=manager:GetCameraLocation();local pos={X=rawPos.X,Y=rawPos.Y,Z=rawPos.Z}
  local rawRot=manager:GetCameraRotation();local rot={Pitch=tonumber(rawRot.Pitch)or 0,Yaw=tonumber(rawRot.Yaw)or 0,Roll=tonumber(rawRot.Roll)or 0}
  local target=pawn:K2_GetActorLocation();target={X=target.X,Y=target.Y,Z=target.Z+75}
  local o={pc=pc,pawn=pawn,world=pc:GetWorld():GetFullName(),previousView=view,wasPaused=false,cursor=prop(pc,'bShowMouseCursor'),
   frozen=freeze~=false,autoCamera=prop(pc,'bAutoManageActiveCameraTarget'),fullTick=prop(pc,'bShouldPerformFullTickWhenPaused'),tickPaused=pc:GetTickableWhenPaused()}
  o.camera=Core.new(pos,rot,manager:GetFOVAngle(),target);o.initial=Core.new(pos,rot,manager:GetFOVAngle(),target);st=o
  local T={Translation=o.camera.pos,Rotation=quat(o.camera.pitch,o.camera.yaw,o.camera.roll),Scale3D={X=1,Y=1,Z=1}}
  o.cam=gs:BeginDeferredActorSpawnFromClass(pawn,StaticFindObject('/Script/Engine.CameraActor'),T,1,pawn);assert(valid(o.cam),'Foto kamera olusturulamadi');gs:FinishSpawningActor(o.cam,T)
  o.camName=o.cam:GetFullName();o.pawnName=pawn:GetFullName() -- CLAUDE 1720: compared by name every M.CHECK s
  o.comp=o.cam:GetPropertyValue('CameraComponent');assert(valid(o.comp),'Foto kamera bileseni yok');o.comp:SetPropertyValue('bConstrainAspectRatio',false)
  hideHUD(o)
  o.widget=ui:Create(pc,widgetClass,pc);assert(valid(o.widget),'Foto panel olusturulamadi');o.widget:AddToViewport(10000);o.widget:SetVisibility(3)
  local values=o.widget:GetPropertyValue('PhotoValues');local font=values:GetPropertyValue('Font');font.Size=12;values:SetFont(font)
  local help={
   'W A S D / Q E     Kamera hareketi','SAG FARE / OKLAR   Kamerayi cevir',
   '1: Fare / kamera   2: Paneli gizle','3 / 4             Yuz ifadesi',
   '5 / 6             Form onizlemesi','7 / 8             Pozlama',
   '9 / 0             Gorus acisi','R / F             Kamera egimi',
   'NUM + / -         Hareket hizi','F8: Donuk / canli   G: Izgara',
   'P: Kaydet / F12: Steam SS','DELETE / ESC      Oyuna don'}
  for i,line in ipairs(help)do local w=prop(o.widget,'Help'..(i-1));if valid(w)then w:SetText(FText(line))end end
  pc:SetPropertyValue('bAutoManageActiveCameraTarget',false);pc:SetPropertyValue('bShouldPerformFullTickWhenPaused',true);pc:SetTickableWhenPaused(true)
  pc:SetIgnoreMoveInput(true);o.moveOwned=true;pc:SetIgnoreLookInput(true);o.lookOwned=true
  -- No native menu/actions execute while using photo controls. Raw PlayerInput key state remains readable.
  pc:DisableInput(pc);o.inputOwned=true
  o.pawnInput=prop(pawn,'InputComponent');if valid(o.pawnInput)then pawn:DisableInput(pc);o.pawnInputOwned=true end
  place(o);pc:SetViewTargetWithBlend(o.cam,0,0,0,false)
  if o.frozen then assert(gs:SetGamePaused(pc,true)==true,'Dunya duraklatilamadi');o.pausedOwned=true end
  cameraMarker:SetPropertyValue('bIsFullyLoaded',true);marker:SetPropertyValue('bIsFullyLoaded',o.frozen);if o.frozen then local faceOK,face=pcall(PhotoFace.new,pc,log);if faceOK then o.face=face else log('PHOTO face '..tostring(face))end end;o.last=gs:GetRealTimeSeconds(pc)
  if o.frozen then local ok,x=pcall(function()return require('goku_photo_extras').new(o,log,function(name)selectForm(o,name)end)end);if ok then o.extras=x else log('PHOTO_OPTIONS unavailable '..tostring(x))end end
  refresh(o)
  log('PHOTO acildi: Delete/Esc cikis; WASD/QE hareket; sag fare/oklar bakis; Cift tirnak temiz kadraj')
 end
 local function down(pc,n)return pc:IsInputKeyDown(key(n))==true end
 local function axis(pc,a,b)return (down(pc,a)and 1 or 0)-(down(pc,b)and 1 or 0)end
 local function tick()
  if not st then return end
  local o=st
  -- CLAUDE 1720 PHOTO_FRAME: one camera step per rendered frame at most (a 3 ms os.clock guard, then the world real time, which has
  --  one value per frame and keeps running while the world is paused); dt = the real frame time
  do local c0=os.clock();if o.cbT and c0>=o.cbT and c0-o.cbT<M.MIN_DT then return end;o.cbT=c0 end
  if Travel.blocked()then M.close('travel');return end
  if not valid(o.pc)or not valid(o.pawn)or not valid(o.cam)then M.close('invalid');return end
  local t=gs:GetRealTimeSeconds(o.pc);if t==o.last then return end -- same frame: nothing new to show
  if not o.checkAt or t>=o.checkAt or t<o.checkAt-1 then o.checkAt=t+M.CHECK -- CLAUDE 1720: these checks every M.CHECK s (were every frame)
  if o.pc:GetWorld():GetFullName()~=o.world then M.close('travel');return end
  if o.pc:K2_GetPawn():GetFullName()~=(o.pawnName or o.pawn:GetFullName())then M.close('pawn-change');return end
  local view=o.pc:GetViewTarget();if valid(view)and view:GetFullName()~=(o.camName or o.cam:GetFullName())then M.close('view-changed');return end
  if gs:IsGamePaused(o.pc)~=o.frozen then M.close('pause-changed');return end
  end
  local dt=t-o.last;o.last=t
  do local cd=o.cad;if not cd then cd={n=0,gap=0,long=0,lua=0,calls=0,from=t-dt};o.cad=cd end -- CLAUDE 1720 PHOTO_CADENCE
   cd.n=cd.n+1;if dt>cd.gap then cd.gap=dt end;if dt>.05 then cd.long=cd.long+1 end end
  if o.capture then
   if not o.capture.sent and t>=o.capture.ready then
    local sys=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary');assert(valid(sys),'Ekran goruntusu sistemi bulunamadi')
    local ui=false;pcall(function()ui=o.extras and o.extras.look and o.extras.look.overlay and o.extras.look.overlay()==true end) -- job 835 DB_SHOT
    sys:ExecuteConsoleCommand(o.pc,ui and'Shot showui'or'HighResShot 1',o.pc);o.capture.sent=true;o.capture.restore=t+(ui and .4 or .25)
    log('PHOTO ekran goruntusu: Saved/Screenshots'..(ui and' (cerceve/cikartma dahil)'or''))
   elseif o.capture.sent and t>=o.capture.restore then
    o.camera.panel=o.capture.panel;o.camera.grid=o.capture.grid;o.capture=nil;refresh(o)
   end
   return
  end
  if o.rebindFaceAt and t>=o.rebindFaceAt then o.rebindFaceAt=nil;local ok,face=pcall(PhotoFace.new,o.pc,log);if ok then o.face=face end end
  if o.extras and(not o.editing or not o.uiAt or t>=o.uiAt or t<o.uiAt-1)then if o.editing then o.uiAt=t+M.UI_DT end;o.extras.tick()end -- CLAUDE 1720: edit-mode UI polling every M.UI_DT s
  if o.editing then return end
  local i={forward=axis(o.pc,'W','S'),right=axis(o.pc,'D','A'),up=axis(o.pc,'E','Q'),turn=axis(o.pc,'Right','Left'),tilt=axis(o.pc,'Up','Down'),
   roll=axis(o.pc,'R','F'),zoom=axis(o.pc,'X','Z')+axis(o.pc,'Zero','Nine'),speed=axis(o.pc,'Equals','Hyphen')+axis(o.pc,'Add','Subtract'),exposure=axis(o.pc,'RightBracket','LeftBracket')+axis(o.pc,'Eight','Seven'),
   fast=down(o.pc,'LeftShift'),fine=down(o.pc,'LeftControl'),look=down(o.pc,'RightMouseButton')}
  if i.look then local d={};o.pc:GetInputMouseDelta(d,d);i.mx=d.DeltaX or d.X or d[1]or 0;i.my=d.DeltaY or d.Y or d[2]or 0 end
  Core.step(o.camera,i,dt);place(o)
  if t>=(o.nextUI or 0)then refresh(o);o.nextUI=t+.1 end
 end
 local function change(fn)if st then queue(function()if st and not st.capture and not st.editing then fn(st);place(st);refresh(st)end end)end end
 function M.start()
  if started then return end;started=true
  Travel.listen(function()M.close('travel')end)
  require('goku_keybinds').reg('photo',function()if st and st.editing then return end;queue(function()local pc=helpers.GetPlayerController();if valid(pc)then open(not(pc:IsInputKeyDown(key('LeftControl'))or pc:IsInputKeyDown(key('RightControl'))))end end)end)
  RegisterKeyBind(0x1B,function()if st then queue(function()M.close('escape')end)end end) -- CLAUDE 2650 KEYBINDS: Delete above = keybinds.txt photo; keys inside photo mode stay fixed
  RegisterKeyBind(0xC0,function()if st then queue(function()if st and not st.capture then st.camera.panel=not st.camera.panel;refresh(st)end end)end end)
  RegisterKeyBind(0x76,function()if st then queue(function()if st and st.extras and not st.capture then st.camera.panel=true;refresh(st);st.extras.edit(not st.editing)end end)end end)
  RegisterKeyBind(0x42,function()change(function(o)if o.face then o.face.cycle(-1)end end)end)
  RegisterKeyBind(0x4E,function()change(function(o)if o.face then o.face.cycle(1)end end)end)
  local function preview(o,d)
   if not o.frozen then return end
   local forms=require('goku_photo_forms');local index=o.previewIndex or 0
   for _=1,#forms.names+1 do index=(index+d)%(#forms.names+1);if index==0 or not(forms.hidden and forms.hidden(forms.names[index]))then break end end -- job 1539: skip hidden non-canon forms
   selectForm(o,index==0 and 'ACTUEL'or forms.names[index])
  end
  local function notTyping(o)return not(o.extras and o.extras.typing and o.extras.typing())end
  local function discrete(fn)
   if st then queue(function()if st and not st.capture and notTyping(st)then fn(st);place(st);refresh(st)end end)end
  end
  RegisterKeyBind(0x31,function()discrete(function(o)if o.extras then o.camera.panel=true;refresh(o);o.extras.edit(not o.editing)end end)end)
  RegisterKeyBind(0x32,function()discrete(function(o)o.camera.panel=not o.camera.panel end)end)
  RegisterKeyBind(0x33,function()discrete(function(o)if o.face then o.face.cycle(-1)end end)end)
  RegisterKeyBind(0x34,function()discrete(function(o)if o.face then o.face.cycle(1)end end)end)
  RegisterKeyBind(0x35,function()discrete(function(o)preview(o,-1)end)end)
  RegisterKeyBind(0x36,function()discrete(function(o)preview(o,1)end)end)
  -- F8 is owned only while this camera is open; gameplay's F8 form key stays intact.
  RegisterKeyBind(0x77,function()if st then queue(function()
   if not st or st.capture then return end
   local old=st;local camera=old.camera;local freeze=not old.frozen
   M.close('camera-mode');open(freeze)
   if st then st.camera=camera;place(st);refresh(st)end
  end)end end)
  RegisterKeyBind(0x54,function()change(function(o)preview(o,1)end)end)
  RegisterKeyBind(0x59,function()change(function(o)preview(o,-1)end)end)
  RegisterKeyBind(0x47,function()change(function(o)o.camera.grid=not o.camera.grid end)end)
  RegisterKeyBind(0x4F,function()change(function(o)o.camera.orbit=not o.camera.orbit;if o.camera.orbit then Core.aim(o.camera)end end)end)
  RegisterKeyBind(0x08,function()change(function(o)local i=o.initial;o.camera=Core.new(i.pos,{Pitch=i.pitch,Yaw=i.yaw,Roll=i.roll},i.fov,i.target)end)end)
  RegisterKeyBind(0x50,function()change(function(o)
   o.capture={panel=o.camera.panel,grid=o.camera.grid,ready=gs:GetRealTimeSeconds(o.pc)+.08}
   o.camera.panel=false;o.camera.grid=false
  end)end)
  -- 1720 PHOTO_FRAME: was | LoopInGameThreadWithDelay(16,function()if st then local ok,e=pcall(tick);if not ok then M.close('error');log('PHOTO tick '..tostring(e))end end end)
  LoopInGameThreadWithDelay(M.TICK,function()if st then local c0=os.clock();local o=st;local ok,e=pcall(tick);if o.cad then o.cad.calls=o.cad.calls+1;o.cad.lua=o.cad.lua+(os.clock()-c0)end;if not ok then M.close('error');log('PHOTO tick '..tostring(e))end end end) -- CLAUDE 1720: every frame
  ExecuteWithDelay(5500,function()queue(function()local ok,e=pcall(preload);if not ok then log('PHOTO preload '..tostring(e))end end)end)
  log('Fotograf: DELETE / CANLI SERBEST KAMERA: CTRL+DELETE')
 end
 return M
end
return M
