-- Claude 2026-11-06 job 1400 COSTUME_SHOP (user 10:28 'her bir kostum 500 kristal harcicak'). The game's own crystal count lives in
-- the player's SaveVariableBuffer: QUEST_PROGRESS (TMap<FString,int32>) key "AMOUNTC" (InGameMenuWidget sets CRYSTALSNUMBER from it;
-- the save holds AMOUNTC=1402 on 6 Nov). Read and spent at runtime only, through that live map; the save file is never touched here -
-- the game writes the new value with its own next save. Every failure returns nil/false and changes nothing.
local M={KEY='AMOUNTC'}
local H,log
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function unwrap(p)local ok,x=pcall(function()return p:get()end);if ok and x~=nil then return x end;return p end
local function str(k)local v=unwrap(k);if type(v)=='string'then return v end;local ok,s=pcall(function()return v:ToString()end);if ok and type(s)=='string'then return s end;return tostring(v)end
function M.init(helpers,logfn)H=helpers;log=logfn or function()end end
local function buffer()
 local pc=H and H.GetPlayerController();if valid(pc)then
  local pawn=pc:K2_GetPawn()
  if valid(pawn)then local owner=prop(pawn,'PlayerReference');if not valid(owner)then owner=pawn end;local b=prop(owner,'SaveBuffer');if valid(b)then return b end end
 end
 local ok,b=pcall(FindFirstOf,'SaveVariableBuffer_C');if ok and valid(b)then return b end
end
local function questMap()local b=buffer();if not b then return nil,'buffer yok'end;local m=prop(b,'QUEST_PROGRESS');if not m then return nil,'QUEST_PROGRESS yok'end;return m end
-- -> count (number) | nil,why ; second/third results: value param (for :set) and the map
function M.read()
 local m,why=questMap();if not m then return nil,why end
 local count,param
 local ok,err=pcall(function()m:ForEach(function(k,v)if count==nil and str(k)==M.KEY then param=v;count=tonumber(unwrap(v))end end)end)
 if not ok or count==nil then
  local ok2,v=pcall(function()return m:Find(M.KEY)end)
  if ok2 and v~=nil then count=tonumber(unwrap(v));param=param or v end
  if count==nil and not ok then return nil,'map okunamadi: '..tostring(err)end
 end
 return math.floor(count or 0),param,m -- key missing = the player has no crystals yet
end
local function write(n,param,m)
 if param then pcall(function()param:set(n)end)end
 if M.read()==n then return true end
 pcall(function()m:Add(M.KEY,n)end)
 return M.read()==n
end
-- -> true,newCount | false,'yetersiz'|'okunamadi'|'yazilamadi',have
-- Claude 2026-11-15 job 1511: Shenron wish 4 adds crystals the same way (live map, the game saves it itself) -> true,newCount | false,why
function M.add(n)
 n=math.floor(tonumber(n)or 0);if n<=0 then return false,'miktar'end
 local have,param,m=M.read();if have==nil then if log then log('CRYSTALS read failed: '..tostring(param))end;return false,'okunamadi'end
 local want=have+n;if not write(want,param,m)then pcall(write,have,param,m);if log then log('CRYSTALS add failed have='..have)end;return false,'yazilamadi',have end
 if log then log('CRYSTALS added '..n..': '..have..' -> '..want)end;return true,want
end
function M.spend(cost)
 local have,param,m=M.read()
 if have==nil then log('CRYSTALS read failed: '..tostring(param));return false,'okunamadi'end
 if have<cost then return false,'yetersiz',have end
 local want=have-cost
 if not write(want,param,m)then pcall(write,have,param,m);log('CRYSTALS write failed have='..have);return false,'yazilamadi',have end
 log('CRYSTALS spent '..cost..': '..have..' -> '..want);return true,want
end
return M
