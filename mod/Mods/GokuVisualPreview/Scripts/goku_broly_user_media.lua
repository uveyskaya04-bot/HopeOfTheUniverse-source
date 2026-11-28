-- User-provided Broly-only clips; startup loads, lookup-only during combat.
local M={pools={["US"]={["attack"]={"BSC_US_attack_0200","BSC_US_attack_0201","BSC_US_attack_0202","BSC_US_attack_0246","BSC_US_attack_0248","BSC_US_attack_0256"},["heavy"]={"BSC_US_heavy_0204","BSC_US_heavy_0205","BSC_US_heavy_0206","BSC_US_heavy_0208","BSC_US_heavy_0209","BSC_US_heavy_0255"},["hurt"]={"BSC_US_hurt_0265","BSC_US_hurt_0266","BSC_US_hurt_0267","BSC_US_hurt_0268","BSC_US_hurt_0269","BSC_US_hurt_0270","BSC_US_hurt_0299"},["hurtHeavy"]={"BSC_US_hurtHeavy_0271","BSC_US_hurtHeavy_0272","BSC_US_hurtHeavy_0273","BSC_US_hurtHeavy_0274","BSC_US_hurtHeavy_0276","BSC_US_hurtHeavy_0287","BSC_US_hurtHeavy_0288"},["grab"]={"BSC_US_grab_1254","BSC_US_grab_1255","BSC_US_grab_1262","BSC_US_grab_1272"},["combatStart"]={"BSC_US_combatStart_0006","BSC_US_combatStart_0021","BSC_US_combatStart_0034","BSC_US_combatStart_0035","BSC_US_combatStart_1273"},["combatEnd"]={"BSC_US_combatEnd_0101","BSC_US_combatEnd_0103","BSC_US_combatEnd_0104","BSC_US_combatEnd_1203","BSC_US_combatEnd_1275"}},["JP"]={["attack"]={"BSC_JP_attack_0200","BSC_JP_attack_0201","BSC_JP_attack_0202","BSC_JP_attack_0246","BSC_JP_attack_0248","BSC_JP_attack_0256"},["heavy"]={"BSC_JP_heavy_0204","BSC_JP_heavy_0205","BSC_JP_heavy_0206","BSC_JP_heavy_0208","BSC_JP_heavy_0209","BSC_JP_heavy_0255"},["hurt"]={"BSC_JP_hurt_0265","BSC_JP_hurt_0266","BSC_JP_hurt_0267","BSC_JP_hurt_0268","BSC_JP_hurt_0269","BSC_JP_hurt_0270","BSC_JP_hurt_0299"},["hurtHeavy"]={"BSC_JP_hurtHeavy_0271","BSC_JP_hurtHeavy_0272","BSC_JP_hurtHeavy_0273","BSC_JP_hurtHeavy_0274","BSC_JP_hurtHeavy_0276","BSC_JP_hurtHeavy_0287","BSC_JP_hurtHeavy_0288"},["grab"]={"BSC_JP_grab_1254","BSC_JP_grab_1255","BSC_JP_grab_1262","BSC_JP_grab_1272"},["combatStart"]={"BSC_JP_combatStart_0006","BSC_JP_combatStart_0021","BSC_JP_combatStart_0034","BSC_JP_combatStart_0035","BSC_JP_combatStart_1273"},["combatEnd"]={"BSC_JP_combatEnd_0101","BSC_JP_combatEnd_0103","BSC_JP_combatEnd_0104","BSC_JP_combatEnd_1203","BSC_JP_combatEnd_1275"}}}}
local root='/Game/GokuBrolyCorrections'
local retained,fixRetained
local function valid(o)return o and o:IsValid()end
function M.isBroly(v)return type(v)=='string'and v:match('^R%d$')~=nil end
function M.pool(v,cat,original,lang)
 if not M.isBroly(v)then return original end
 local extra=(M.pools[lang or'US']or{})[cat]
 if not extra then return original end
 local merged={};for _,id in ipairs(original or{})do merged[#merged+1]=id end
 for _,id in ipairs(extra)do merged[#merged+1]=id end
 return merged
end
function M.isExtra(id)return type(id)=='string'and id:sub(1,4)=='BSC_'end
function M.path(id)if id=='BSC_FullPowerScream'then return '/Game/GokuBrolyHandVoiceFix/Voice/BSC_FullPowerScream.BSC_FullPowerScream'end;return root..'/Voice/'..id..'.'..id end
function M.grabMontage(name)
 local n=(name or''):lower()
 if n:find('ledge',1,true)or n:find('hitreact',1,true)or n:find('victim',1,true)then return false end
 return n:find('throw',1,true)~=nil or n:find('grab',1,true)~=nil or n:find('grapple',1,true)~=nil
end
function M.grabbed(owner,flight)
 for _,object in ipairs({owner or false,flight or false})do
  if valid(object)then local ok,value=pcall(function()return object:GetPropertyValue('GrabbedEnemy?')end);if ok and value==true then return true end end
 end
 return false
end
function M.preload()
 if not valid(fixRetained)then
  local p='/Game/GokuBrolyHandVoiceFix/Runtime/BrolyHandVoiceLibrary';local path=p..'.BrolyHandVoiceLibrary';local src=StaticFindObject(path)
  if not valid(src)then src=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path),PackageName=FName(p),PackagePath=FName('/Game/GokuBrolyHandVoiceFix/Runtime'),AssetName=FName('BrolyHandVoiceLibrary'),AssetClass=FName('ObjectLibrary')})end
  assert(valid(src),'Broly trimmed scream library unavailable');fixRetained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),src:GetOuter(),FName('BrolyTrimmedScreamRetained'),0x80,0,false,false,src);assert(valid(fixRetained))
 end
 if valid(retained)then return true end
 local p=root..'/Runtime/BrolyCorrectionsLibrary';local source=StaticFindObject(p..'.BrolyCorrectionsLibrary')
 if not valid(source)then
  local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers');assert(valid(registry),'Broly media registry unavailable')
  source=registry:GetAsset({ObjectPath=FName(p..'.BrolyCorrectionsLibrary'),PackageName=FName(p),PackagePath=FName(root..'/Runtime'),AssetName=FName('BrolyCorrectionsLibrary'),AssetClass=FName('ObjectLibrary')})
 end
 assert(valid(source),'Broly media library missing');retained=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('BrolyUserMediaRetained'),0x80,0,false,false,source);assert(valid(retained));return true
end

local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);return ok and v or nil end
function M.activity(state,cat,t)
 if not state.variant or state.variant:find('^B')then return end
 if cat=='attack'or cat=='heavy'or cat=='grab'or cat=='hurt'or cat=='hurtHeavy'then
  state.combat=state.combat or {};state.combat.activity=t
 end
end
function M.combatEvent(state,t,owner,pawn)
 if not state.variant or state.variant:find('^B')then state.combat=nil;return end
 local c=state.combat or {};state.combat=c
 local target=prop(owner,'LockONActor');if not valid(target)then target=prop(pawn,'LockONActor')end
 local locked=(prop(owner,'TargetLocked')==true or prop(pawn,'TargetLocked')==true)and valid(target)
 local hp=valid(target)and(prop(target,'Health')or prop(target,'HealthAI'))
 if type(hp)=='number'and hp<=0 then locked=false;c.activity=nil end
 local fighting=locked or(t-(c.activity or -99)<6)
 if fighting then c.lastFight=t end
 if fighting and not c.active then c.active=true;c.pending='combatStart'
 elseif c.active and not fighting and t-(c.lastFight or t)>=3 then c.active=false;c.pending='combatEnd'end
 return c.pending
end
function M.combatPlayed(state,event)
 if state.combat and state.combat.pending==event then state.combat.pending=nil end
end
return M
