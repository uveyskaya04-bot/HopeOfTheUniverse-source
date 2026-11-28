-- Claude 2026-11-22 job 2250 BACK_WEAPONS (user 14:26 'kiliclarimiz ve sopamiz secildiginde sirtimizda durmaliydi'):
-- registry of the mesh components OUR modules add to the player pawn (back holsters of the Power Pole / Black scythe /
-- Trunks + Janemba sword / catalog weapons, the hand sword, the left-hand and crossed-back copies). main.lua's native-part
-- hider (hidePlayerPart / maintainHidden, job 2194 HIDE_LOCK) scans every Skeletal/StaticMeshComponent of the pawn once a
-- second; our components are named StaticMeshComponent_N (no 'staff' / 'sword' in the name), so they were hidden and locked
-- with bHiddenInGame=true - SetVisibility(true) from the weapon modules could never show them again (IsVisible() stays false
-- while bHiddenInGame is set). Components marked here are skipped by that hider. Keyed by full name (UE4SS gives a new Lua
-- wrapper for the same component on every list call, so wrapper identity cannot be used).
local M={names={},count=0}
local function full(c)local ok,n=pcall(function()return c:GetFullName()end);if ok and type(n)=='string'and n~=''then return n end end
function M.mark(c)
 local n=c and full(c);if not n then return false end
 if not M.names[n]then M.names[n]=true;M.count=M.count+1 end
 return true
end
function M.is(name)
 if type(name)~='string'then name=name and full(name)end
 return name~=nil and M.names[name]==true
end
-- show helper for the weapon modules: clears a hidden-in-game lock left by anything else, then the visibility flag
function M.show(c,on)
 if not c then return end
 if on then pcall(function()if c:GetPropertyValue('bHiddenInGame')==true then c:SetHiddenInGame(false,false)end end)end
 pcall(function()if c:GetPropertyValue('bVisible')~=on then c:SetVisibility(on,false)end end)
end
return M
