-- Retain semantic selection across LoadMap, never old actors or captured stats.
local M={}
local function valid(o)return o and o:IsValid()end
local cache={};local retry=0;local bridgeFlag
local function flag(create)
 if not valid(bridgeFlag)then bridgeFlag=StaticFindObject('/Script/Engine.GokuFamilyTravelActive')end
 if not valid(bridgeFlag)and create then
  local cls=StaticFindObject('/Script/Engine.ObjectLibrary');assert(valid(cls))
  bridgeFlag=StaticConstructObject(cls,cls:GetOuter(),FName('GokuFamilyTravelActive'),0x80,0,false,false,nil)
  assert(valid(bridgeFlag));bridgeFlag:SetPropertyValue('bIsFullyLoaded',false)
 end
 return bridgeFlag
end
local function marker(form,create)
 local path='/Script/Engine.GokuBrolyTravel_'..form;local o=cache[form]
 if not valid(o)then o=StaticFindObject(path)end
 if not valid(o)and create then
  local cls=StaticFindObject('/Script/Engine.ObjectLibrary');assert(valid(cls))
  o=StaticConstructObject(cls,cls:GetOuter(),FName('GokuBrolyTravel_'..form),0x80,0,false,false,nil)
  assert(valid(o));o:SetPropertyValue('bIsFullyLoaded',false)
 end
 if valid(o)then cache[form]=o end
 return o
end
function M.prepare()return flag(true)end
function M.bridge(forms,name)
 local active=flag(name~=nil);if valid(active)then active:SetPropertyValue('bIsFullyLoaded',false)end
 for _,row in ipairs(forms)do if (row.name:find('^Broly')or row.name:find('^Vegeta'))then
  local o=marker(row.name,name~=nil);if valid(o)then o:SetPropertyValue('bIsFullyLoaded',row.name==name)end
 end end
 if valid(active)then active:SetPropertyValue('bIsFullyLoaded',name~=nil)end
end
function M.visible(forms)
 local now=os.clock();local scan=now>=retry
 if not valid(bridgeFlag)and scan then flag(false);retry=now+1 end
 if not valid(bridgeFlag)or bridgeFlag:GetPropertyValue('bIsFullyLoaded')~=true then return end
 local scan=true
 for _,row in ipairs(forms)do
  local o=cache[row.name];if not valid(o)and scan then o=marker(row.name,false)end
  if valid(o)and o:GetPropertyValue('bIsFullyLoaded')==true then return row.name end
 end
 if scan then retry=os.clock()+1 end
end
function M.new(forms)
 local s={pending=nil}
 function s:suspend(session,epoch)
  if self.epoch==epoch and self.pending then return end
  if not session then return end
  local row=forms[session.index];if not row or not (row.name:find('^Broly')or row.name:find('^Vegeta'))then return end
  local g=session.growth
  self.pending={name=row.name,index=session.index,elapsed=g and g.elapsed or 0,strong=g and g.strong or 0}
  self.epoch=epoch;self.key=nil;self.signature=nil;self.stable=0;M.bridge(forms,row.name)
 end
 function s:settle(key,signature)
  if not self.pending then return end
  if self.key==key and self.signature==signature then self.stable=self.stable+1
  else self.key=key;self.signature=signature;self.stable=1 end
  if self.stable>=3 then return self.pending end
 end
 function s:clear()self.pending=nil;self.key=nil;self.signature=nil;self.stable=0;M.bridge(forms,nil)end
 return s
end
return M
