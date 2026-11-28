-- EquipItem first calls native GetAllActorsOfClass (LoadGame), then ANDs its Prime flag with the
-- menu's "another Prime already equipped" flag. Clear only that UI gate;
-- the item row, native equip/unload calls and stat contributions stay intact.
local M={};local menu;local ready=false
local function valid(o)return o and o:IsValid()end
function M.observe(w)
 if not valid(w)then return end;menu=w
 if ready then return end
 local ok=pcall(RegisterHook,'/Script/Engine.GameplayStatics:GetAllActorsOfClass',function()end,function()
  -- Claude 2026-11-02 (optimisation audit): a stale widget during map exit is not a UserWidget any more; IsInViewport threw ~20x/s
  local shown=false;pcall(function()shown=valid(menu)and menu:IsInViewport()and menu:IsVisible()end)
  if not shown then menu=nil;return end
  local pc=menu:GetOwningPlayer()
  local mine=require('UEHelpers').GetPlayerController()
  if not valid(mine)then return end
  if valid(pc)then if mine:GetFullName()~=pc:GetFullName()then return end
  elseif menu:GetWorld():GetFullName()~=mine:GetWorld():GetFullName()then return end
  menu:SetPropertyValue('Prime?',false)
 end)
 ready=ok
end
require('goku_travel_guard').listen(function()menu=nil end)
return M
