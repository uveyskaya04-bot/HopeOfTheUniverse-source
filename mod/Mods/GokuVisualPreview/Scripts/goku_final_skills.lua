local M={};local sounds={};local library
local log -- job 1534 scan: 'log=logger or log' wrote a global log into the GokuVisualPreview state
local function valid(o)return o and o:IsValid()end
function M.bind(mesh,owner,visibleActor)return require('goku_skill_origins').bind(mesh,owner,visibleActor)end
function M.stop()require('goku_skill_origins').stop();require('goku_superman_eyes').stop()end
function M.giggle(form,lang)if type(form)=='string'and form:find('^Broly')then return require('goku_broly_laugh').get(form,lang)end;return sounds['Giggle_'..((form or''):find('^Black')and'Black_'or'Goku_')..lang]end
function M.preload(logger)
 require('goku_broly_laugh').preload()
 require('goku_superman_eyes').preload(logger)
 log=logger or log
 local path='/Game/GokuFinalSkills/GokuFinalSkillsLibrary';local source=StaticFindObject(path..'.GokuFinalSkillsLibrary')
 if not valid(source)then
  local r=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
  source=r:GetAsset({ObjectPath=FName(path..'.GokuFinalSkillsLibrary'),PackageName=FName(path),PackagePath=FName('/Game/GokuFinalSkills'),AssetName=FName('GokuFinalSkillsLibrary'),AssetClass=FName('ObjectLibrary')})
 end
 assert(valid(source),'Final skills library unavailable')
 if not valid(library)then library=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuFinalSkillsRetained'),0x80,0,false,false,source)end
 for _,name in ipairs({'Giggle_Goku_US','Giggle_Goku_JP','Giggle_Black_US','Giggle_Black_JP'})do sounds[name]=StaticFindObject('/Game/GokuFinalSkills/Audio/'..name..'.'..name)end
 logger('Custom Instant Transmission disabled; giggle library retained')
end
return M
