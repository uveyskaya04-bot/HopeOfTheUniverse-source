-- Claude 2026-11-14 job 1457 SETTINGS_F1 (user: 'f1 su an bos ya ona bizim skill menusunde ki ayarlar menusunu ekle'):
-- F1 opens the AYARLAR panel (goku_settings_panel) directly, without the Ki / skill menu. F1 again, ESC or the panel's KAPAT close it.
-- F1 was checked first (14.11): no plain-F1 binding left in GokuMod / GokuKameMenu / GokuVisualPreview (job 1240 moved the form wheels to
--  T, job 1354 moved the 9 Days character toggle to P; Ctrl+F1 = key guide stays, F1 with Ctrl / Shift / Alt is ignored here), and the
--  user Input.ini has no key overrides.
-- Host: an own WBP_GokuPhoto_C instance (the Numpad 3 / Numpad 0 menu class; its photo controls are collapsed) whose root canvas takes the
--  panel through goku_settings_panel.attach (same widgets, same rows, same files). The Ki-menu AYARLAR keeps working: the next time the Ki
--  menu is on screen the panel is attached back to it (goku_settings_panel.ensureKi, which also closes this host first).
-- Input like the other mod menus: cursor on, GameAndUI input, move / look ignored, the player input off; all restored on close.
-- Ignored (safer than closing other things): during travel, photo / debug camera, any mod debug menu (Numpad 0 / 3, face menu), while a
--  cursor is already shown (Ki menu, F2 / F3 / T wheels, Kame menus, any text box), paused game, cinematics, ignored move / look input.
-- ESC is polled (IsInputKeyDown) - no second ESC keybind in this Lua state (GokuMod owns the ESC keybinds; two states on one key crashed
--  UE4SS before). While a typed value box of the panel has focus, F1 / ESC do nothing.
local M={DEBOUNCE=.35}
local Travel=require('goku_travel_guard')
local S=require('goku_settings_panel')
local st=nil;local ui,cls,marker,gs;local log=function()end;local helpers;local lastKey=-10;local started=false
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function keyDown(pc,name)local ok,v=pcall(function()return pc:IsInputKeyDown({KeyName=FName(name)})end);return ok and v==true end
local MODS={'LeftControl','RightControl','LeftShift','RightShift','LeftAlt','RightAlt'}
function M.modDown(pc)for _,m in ipairs(MODS)do if keyDown(pc,m)then return true end end;return false end
function M.isOpen()return st~=nil end
local function ready()
 if not valid(ui)then ui=StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary')end
 if not valid(gs)then gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')end
 if not valid(cls)then cls=StaticFindObject('/Game/GokuPhoto/UI/WBP_GokuPhoto.WBP_GokuPhoto_C')end
 if not valid(marker)then marker=StaticFindObject('/Script/Engine.GokuDebugMenuActive')end
 return valid(ui)and valid(cls)
end
-- pure: may F1 open the panel now? -> ok, why
function M.canOpen(s)
 if s.blocked then return false,'travel'end
 if s.camera then return false,'camera / other mod menu'end
 if s.mod then return false,'modifier (Ctrl+F1 = key guide)'end
 if not s.pc or not s.pawn then return false,'no player'end
 if s.cursor then return false,'cursor already shown (another menu / text box)'end
 if s.paused or s.cinematic then return false,'paused / cinematic'end
 if s.moveIgnored or s.lookIgnored then return false,'input already taken'end
 return true
end
function M.close(why,travel)
 local o=st;st=nil;if not o then return end
 local function safe(fn)local ok,e=pcall(fn);if not ok then log('SETTINGS_F1 cleanup '..tostring(e))end end
 safe(function()S.f1Detach()end)
 if valid(o.widget)then safe(function()o.widget:RemoveFromParent()end)end
 if valid(marker)and o.marker then safe(function()marker:SetPropertyValue('bIsFullyLoaded',false)end)end
 if valid(o.pc)then
  if o.move then safe(function()o.pc:SetIgnoreMoveInput(false)end)end
  if o.look then safe(function()o.pc:SetIgnoreLookInput(false)end)end
  if o.input then safe(function()o.pc:EnableInput(o.pc)end)end
  safe(function()o.pc:SetPropertyValue('bShowMouseCursor',o.cursor==true);ui:SetInputMode_GameOnly(o.pc);ui:SetFocusToGameViewport()end)
  local cur;pcall(function()cur=o.pc:K2_GetPawn()end)
  if not travel and o.pawnInput and valid(o.pawn)and valid(cur)and cur:GetFullName()==o.pawn:GetFullName()then safe(function()o.pawn:EnableInput(o.pc)end)end
 end
 log('SETTINGS_F1 closed ('..tostring(why or'-')..')')
end
local function open()
 local pc=helpers.GetPlayerController();local pawn=valid(pc)and pc:K2_GetPawn()or nil
 local s={blocked=Travel.blocked(),camera=Travel.cameraActive(),pc=valid(pc)and pc or nil,pawn=valid(pawn)and pawn or nil}
 if s.pc then s.mod=M.modDown(pc);s.cursor=prop(pc,'bShowMouseCursor')==true;s.cinematic=prop(pc,'bCinematicMode')==true
  pcall(function()s.moveIgnored=pc:IsMoveInputIgnored();s.lookIgnored=pc:IsLookInputIgnored()end)
  if ready()and valid(gs)then pcall(function()s.paused=gs:IsGamePaused(pc)end)end end
 local ok,why=M.canOpen(s);if not ok then log('SETTINGS_F1 ignored: '..why);return end
 if not ready()then log('SETTINGS_F1 not ready (menu class not loaded yet)');return end
 Travel.arm()
 local o={pc=pc,pawn=pawn,world=pc:GetWorld():GetFullName(),cursor=prop(pc,'bShowMouseCursor')==true}
 local w=ui:Create(pc,cls,pc);assert(valid(w),'settings host not created');o.widget=w
 local root=w:GetPropertyValue('PhotoPanel'):GetParent();local tree=w:GetPropertyValue('WidgetTree')
 w:SetVisibility(4);root:SetVisibility(4)
 for i=0,root:GetChildrenCount()-1 do pcall(function()root:GetChildAt(i):SetVisibility(1)end)end
 st=o
 local okA,e=pcall(S.f1Attach,tree,root,log)
 if not okA then st=nil;pcall(function()w:RemoveFromParent()end);error('attach: '..tostring(e))end
 pc:SetIgnoreMoveInput(true);o.move=true;pc:SetIgnoreLookInput(true);o.look=true;pc:DisableInput(pc);o.input=true
 if valid(prop(pawn,'InputComponent'))then pawn:DisableInput(pc);o.pawnInput=true end
 if valid(marker)then marker:SetPropertyValue('bIsFullyLoaded',true);o.marker=true end
 pc:SetPropertyValue('bShowMouseCursor',true);w:AddToViewport(2000);ui:SetInputMode_GameAndUIEx(pc,nil,0,false);ui:SetFocusToGameViewport()
 o.escWas=true -- an ESC held while opening does not close it at once
 log('SETTINGS_F1 opened')
end
function M.press()
 local now=os.clock();if now-lastKey<M.DEBOUNCE and now>=lastKey then return end;lastKey=now
 if st then
  if S.typing()then return end
  if M.modDown(st.pc)then return end
  M.close('F1');return
 end
 local ok,e=pcall(open);if not ok then log('SETTINGS_F1 '..tostring(e))end
end
function M.tick()
 local o=st;if not o then return end
 local ok,e=pcall(function()
  if not valid(o.pc)or not valid(o.widget)or not valid(o.pawn)then M.close('lost');return end
  if o.pc:GetWorld():GetFullName()~=o.world then M.close('travel',true);return end
  local cur=o.pc:K2_GetPawn();if not valid(cur)or cur:GetFullName()~=o.pawn:GetFullName()then M.close('pawn changed');return end
  local esc=keyDown(o.pc,'Escape')
  if esc and not o.escWas and not S.typing()then
   if S.f1Sub then o.escWas=esc;pcall(S.f1SubClose,true,log);return end -- Claude 2026-11-14 job 1496 F1_SUBGRIDS: ESC on a grid -> back to the panel
   M.close('ESC');return end;o.escWas=esc
  if S.f1Sub then pcall(S.f1SubTick,log);return end -- job 1496: VS MUZIK LISTESI / PATLAMA grid open
  pcall(S.tick,log)
  if not S.shown()and not S.f1Sub then M.close('KAPAT')end
 end)
 if not ok then M.close('error');log('SETTINGS_F1 '..tostring(e))end
end
function M.start(h,logger)
 if started then return end;started=true;helpers=h;log=logger or log
 local ok,e=pcall(function()RegisterKeyBind(Key.F1,function()Travel.queue(M.press,'goku_settings_f1')end)end)
 Travel.loop(50,function()if st then M.tick()end;return false end,'goku_settings_f1')
 Travel.listen(function()if st then M.close('travel',true)end end)
 log('SETTINGS_F1 '..(ok and'F1 = AYARLAR hazir'or('F1 baglanamadi '..tostring(e))))
end
return M
