local M={};local clips={};local retained
local function valid(o)return o and o:IsValid()end
function M.variant(form)
 if type(form)~='string'or not form:find('^Broly')then return end
 if form=='BrolyBase'or form=='BrolyIkari'then return'0553'end
 if form=='BrolyFullPowerSSJ'or form=='BrolyFullPowerSSJ3'or form=='BrolySSJ5'or({BrolySSJ6=1,BrolySSJ7=1,BrolySSJ8=1,BrolySSJ9=1,BrolySSJ10=1,BrolyUltraLegendary=1})[form]~=nil then return'0555'end
 return'0554'
end
function M.get(form,lang)
 local v=M.variant(form);if not v then return end
 return clips['BrolyLaugh_'..v..'_'..(lang=='JP'and'JP'or'US')]
end
function M.preload()
 local root='/Game/GokuCharacterExpansion/';local path=root..'ExpansionLibrary';local src=StaticFindObject(path..'.ExpansionLibrary')
 if not valid(src)then
  src=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path..'.ExpansionLibrary'),PackageName=FName(path),PackagePath=FName(root:sub(1,-2)),AssetName=FName('ExpansionLibrary'),AssetClass=FName('ObjectLibrary')})
 end
 assert(valid(src),'Broly source laugh library unavailable')
 if not valid(retained)then retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('GokuExpansionRetained'),0x80,0,false,false,src)end
 for _,variant in ipairs({'0553','0554','0555'})do for _,lang in ipairs({'US','JP'})do
  local n='BrolyLaugh_'..variant..'_'..lang;clips[n]=StaticFindObject(root..'Audio/'..n..'.'..n);assert(valid(clips[n]),'Missing source laugh '..n)
 end end
end
return M
-- Claude 2026-11-12 job 1418b BROLY_UL: BrolyUltraLegendary = large Broly
