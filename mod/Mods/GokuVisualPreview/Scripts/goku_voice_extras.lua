local M={};local retained
local function valid(o)return o and o:IsValid()end
function M.preload(log)
 if valid(retained)then return end
 local path='/Game/GokuWardrobe/Voice/GokuVoiceExtrasLibrary'
 local source=StaticFindObject(path..'.GokuVoiceExtrasLibrary')
 if not valid(source)then
  local helper=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
  source=helper:GetAsset({ObjectPath=FName(path..'.GokuVoiceExtrasLibrary'),PackageName=FName(path),PackagePath=FName('/Game/GokuWardrobe/Voice'),AssetName=FName('GokuVoiceExtrasLibrary'),AssetClass=FName('ObjectLibrary')})
 end
 assert(valid(source),'Extra voice library missing')
 retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuVoiceExtrasRetained'),0x80,0,false,false,source)
 assert(valid(retained),'Extra voice retention failed')
 if log then log('VOICE transformation/laugh source clips ready')end
end
return M
