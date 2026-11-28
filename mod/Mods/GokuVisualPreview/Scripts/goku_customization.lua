-- Open the exact native appearance-scroll menu, without a physical scroll actor.
local M={};local Helpers=require('UEHelpers');local Travel=require('goku_travel_guard')
local cls,retained,active
local path='/Game/AdvancedLocomotionV3/Blueprints/Widget_Menu/StashMenu'
local back='BndEvt__StashMenu_BACKMAINMENU_K2Node_ComponentBoundEvent_0_OnButtonClickedEvent__DelegateSignature'
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
-- SHOWN_FIX (Claude 2026-11-01 03:13): IsInViewport is not callable on UE5 widgets here; fall back to IsVisible / parent-less.
local function shown(w)local ok,v=pcall(function()return w:IsInViewport()end);if ok and type(v)=='boolean'then return v end;ok,v=pcall(function()return w:IsVisible()end);return ok and v==true end
function M.preload()
 if valid(cls)and valid(retained)then return end
 cls=StaticFindObject(path..'.StashMenu_C')
 if not valid(cls)then cls=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path..'.StashMenu_C'),PackageName=FName(path),PackagePath=FName(path:match('(.+)/[^/]+$')),AssetName=FName('StashMenu_C'),AssetClass=FName('WidgetBlueprintGeneratedClass')})end
 assert(valid(cls),'Native appearance menu unavailable')
 retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),cls:GetOuter(),FName('GokuNativeCustomizationRetained'),0x80,0,false,false,nil)
 assert(valid(retained),'Appearance menu retention unavailable');retained:SetPropertyValue('Objects',{cls})
end
function M.toggle(log)
 if Travel.blocked()or Travel.cameraActive()then return end
 local pc=Helpers.GetPlayerController();if not valid(pc)then return end
 local ui=StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary');local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
 if active and valid(active.menu)and shown(active.menu)then
  if pc:GetWorld():GetFullName()==active.world then active.menu[back](active.menu)end
  active=nil;return
 end
 active=nil
 if gs:IsGamePaused(pc)or prop(pc,'bShowMouseCursor')==true or prop(pc,'bCinematicMode')==true then return end
 local pawn=pc:K2_GetPawn();if not valid(pawn)or pawn:IsActorBeingDestroyed()then return end
 local owner=prop(pawn,'PlayerReference');if not valid(owner)then owner=pawn end
 if not valid(prop(owner,'SaveBuffer'))then return end
 M.preload();Travel.arm()
 local oldCursor=prop(pc,'bShowMouseCursor');local menu
 local ok,e=pcall(function()
  menu=ui:Create(pc,cls,pc);assert(valid(menu),'Appearance menu creation failed')
  -- Same ExposeOnSpawn flags as native StashActor.PressStash's appearance branch.
  menu:SetPropertyValue('transmog',true);menu:SetPropertyValue('FocusedForge?',false)
  menu:SetPropertyValue('bIsFocusable',true)
  assert(gs:SetGamePaused(pc,true)==true,'Appearance menu pause failed')
  pc:SetPropertyValue('bShowMouseCursor',true)
  menu:AddToViewport(1000)
  -- Construct initializes the original buffer, inventory, colors, wings and flight style.
  ui:SetInputMode_UIOnlyEx(pc,menu,0);menu:SetKeyboardFocus()
  active={menu=menu,pc=pc,world=pc:GetWorld():GetFullName(),cursor=oldCursor}
 end)
 if not ok then
  if valid(menu)then pcall(function()menu:RemoveFromParent()end)end
  pcall(function()gs:SetGamePaused(pc,false);pc:SetPropertyValue('bShowMouseCursor',oldCursor);ui:SetInputMode_GameOnly(pc);ui:SetFocusToGameViewport()end)
  error(e)
 end
 log('PAGE UP: Orijinal gorunus/parsomen menusu acildi')
end
Travel.listen(function()
 local o=active;active=nil;if not o then return end
 if valid(o.menu)then pcall(function()o.menu:RemoveFromParent()end)end
 if valid(o.pc)then pcall(function()o.pc:SetPropertyValue('bShowMouseCursor',o.cursor);StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary'):SetInputMode_GameOnly(o.pc)end)end
end)
return M
