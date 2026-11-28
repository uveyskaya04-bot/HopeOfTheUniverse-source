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
local function nearestVegeta(forms,name) -- job 1482 BEAST_SHELF: the enabled core Vegeta form nearest in power
 local m0;for _,r in ipairs(forms)do if r.name==name then m0=tonumber(r.multiplier)end end;if not(m0 and m0>0)then return nil end
 local bi,bd;for i,r in ipairs(forms)do local n=r.name or'';local m=tonumber(r.multiplier)
  if not r.disabled and m and m>0 and n:find('^Vegeta')and not(n:find('^VegetaTrunks')or n:find('^VegetaGohan')or n:find('^VegetaGogeta')or n:find('^VegetaVegito')or n:find('^VegetaKale')or n:find('^VegetaCaulifla')or n:find('^VegetaKefla')or n:find('^VegetaMini'))then
   local d=math.abs(math.log(m/m0));if not bd or d<bd then bi,bd=i,d end end end
 return bi end
M.nearestVegeta=nearestVegeta
function M.new(forms)
 local s={pending=nil}
 function s:suspend(session,epoch)
  if self.epoch==epoch and self.pending then return end
  if not session then return end
  -- Claude 2026-11-01 (user 12:19 'farkli haritaya gecince gorunus degismese de base statlarina donuyor'): FORM_TRAVEL every chosen form
  -- (Goku / Black too, not only Broly / Vegeta) is remembered and re-applied with fresh world stats; Goku Base (index 1) needs nothing.
  local idx=session.index;local row=forms[idx]
  if row and row.name=='VegetaBeast'then local i=nearestVegeta(forms,row.name);if i then idx=i;row=forms[i]end end -- job 1482 BEAST_SHELF: a remembered BEAST comes back as the nearest-power Vegeta form
  if row and row.name=='BrolyUltraLegendary'then for i,r in ipairs(forms)do if r.name=='BrolySSJ10'and not r.disabled then idx=i;row=r;break end end end -- job 1430b NO_UL: a remembered ULTRA LEGENDARY comes back as SSJ10
  if row and row.name=='SSB4'then for i,r in ipairs(forms)do if r.name=='SSB3'and not r.disabled then idx=i;row=r;break end end end -- job 1534b: a remembered (removed) SSB4 comes back as SSB3
  if row and row.name=='VegetaVegitoSSJ4B'then for i,r in ipairs(forms)do if r.name=='VegetaVegitoSSJ3'and not r.disabled then idx=i;row=r;break end end end -- Claude 2026-11-18 job 1539b: a remembered (removed) Vegito SSJ4 Blue comes back as Vegito SSJ3
  if row and type(row.name)=='string'and row.name:find('^VegetaMini')then for i,r in ipairs(forms)do if r.name=='VegetaBase'and not r.disabled then idx=i;row=r;break end end end -- job 1540: removed Mini Vegeta -> Vegeta Base
  if not row or idx==1 or row.disabled then return end
  local g=session.growth
  self.pending={name=row.name,index=idx,elapsed=g and g.elapsed or 0,strong=g and g.strong or 0}
  -- TRAVEL_VITALS (user 01.11 16:12 'bazen canim fast travel yaptiktan sonra 15e dusuyor'): the base vitals before the map change, so the
  -- restore waits until the new world has loaded the save's real stats (the first frames have the native 15 HP / 1 Ki defaults)
  local b=session.base or{};self.pending.baseHP=tonumber(b.HealthMaximumPlayer);self.pending.baseKi=tonumber(b.KiMeterMaximum)
  self.epoch=epoch;self.key=nil;self.signature=nil;self.stable=0;if row.name:find('^Broly')or row.name:find('^Vegeta')then M.bridge(forms,row.name)end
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
