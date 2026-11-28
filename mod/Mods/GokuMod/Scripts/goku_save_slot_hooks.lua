-- Claude 2026-11-21 job 2181 SAVE_SLOT_HOOKS (GokuMod only): binds goku_save_slot to the SAVE (not just the slot number) and handles the
--  game's Dimensional Reset. User (21.11): 'save slotu uzerinden yapmayacak save'in uzerinden yapacak' + 'orp seviyesi 6 olan save
--  ilerlemeleri vs sifirlasin' (Dimensional Reset restarts the story inside the same save, orb capacity back to 6).
--  Facts from the job 2180 SLOT_PROBE log: the main menu PRELOADS every slot (LoadGameFromSlot GameSave1..5 -> SavedGameVariables_C
--  objects); picking a save: DoesSaveGameExist(X) -> LoadGameFromSlot(X) -> SaveGameToSlot(X, object) -> LoadMap, and
--  BP_MyGameInstance.GameSave = "X" (kept after a return to the menu). Post-hook parameters start with the return value.
--  SAVE IDENTITY (nothing is written into a .sav): a snapshot of the save object - appearance fingerprint (head_beard / Head_Hair /
--  HAIR_MATERIAL / Hair_Opacity) + progress counters (NEWGAMEPLUSLEVEL, CheckPointsActivated / ArrayQuestsCompleted? counts) + EnergyCapcity.
--  Mod progress lives in Mods/GokuMod/saves/<id>/ (id = s<unix time>-<slot at creation>); saves/index.txt lists every id with its
--  fingerprint, last slot and last snapshot. Resolving a save in slot X:
--   1 DoesSaveGameExist(X) said NO (a new game)                   -> a NEW id (an id that used X before is kept, marked displaced)
--   2 an id last seen in X with the same fingerprint whose progress the save has reached (same / later)  -> that id
--   3 a legacy folder claiming X (the migrated global progress claims GameSave2) -> claimed, fingerprint recorded
--   4 an id of ANOTHER slot with the same fingerprint and the SAME counters, not a fresh start -> a copied save:
--     a new id forked from it (files COPIED; the two saves never share progress afterwards)
--   5 otherwise -> a NEW id (fresh)
--  DIMENSIONAL RESET: NEWGAMEPLUSLEVEL went up, or a persisted EnergyCapcity dropped from > 6 to 6 (values read from the save objects the
--   game writes / loads; 0 / missing ignored) for the same id -> its folder is kept as <id>.reset-<stamp> and the id starts fresh:
--   'SAVE_RESET dimensional: capacity X -> 6, archived to ...'.
--  Menu -> _unknown (never merged into a save). A world without a known save -> _new until the first save. Folders: Lua cannot make
--  folders, new ids take a spare folder (saves/_spare<N>, made by the install jobs).
local M={SLOT_PATTERN='^GameSave%d+$',WAIT=20,MENU='Main_Menu',BASE_CAP=6}
local Slot=require('goku_save_slot')
local function log(s)print('[GokuMod] SAVE_SLOT '..tostring(s)..'\n')end
M.log=log
local function unwrap(p)if p==nil then return nil end;local ok,x=pcall(function()return p:get()end);if ok and x~=nil then return x end;return p end
local function str(p)if p==nil then return nil end;local v=unwrap(p);if type(v)=='string'then return v end;local ok,s=pcall(function()return v:ToString()end);if ok and type(s)=='string'then return s end end
M.str=str
local S={exists={},snaps={},worldAt=nil,inWorld=false,started=false,cur=nil}
M.S=S
M.clock=os.clock;M.time=os.time
M.INDEX=Slot.ROOT..'index.txt'
function M.isSlot(name)return type(name)=='string'and name:match(M.SLOT_PATTERN)~=nil end
-- ---------- save object snapshot ----------
local APPEAR={'head_beard','Head_Hair','HAIR_MATERIAL','Hair_Opacity'}
function M.snapshot(obj)
 obj=unwrap(obj);if obj==nil then return nil end
 local okV,v=pcall(function()return obj:IsValid()end);if not(okV and v)then return nil end
 local function get(k)local ok,x=pcall(function()return obj:GetPropertyValue(k)end);if ok then return unwrap(x)end end
 local function num(k)local x=tonumber(get(k));return x end
 local function count(k)local x=get(k);local ok,n=pcall(function()return x:GetArrayNum()end);if ok then return tonumber(n)end end
 local fp={}
 for _,k in ipairs(APPEAR)do local x=get(k);local nm;pcall(function()nm=x:GetFullName()end);nm=type(nm)=='string'and(nm:match('([^%./]+)$')or nm)or'-';fp[#fp+1]=nm end
 local s={fp=table.concat(fp,'|'),ng=num('NEWGAMEPLUSLEVEL'),cap=num('EnergyCapcity'),cp=count('CheckPointsActivated')or 0,q=count('ArrayQuestsCompleted?')or 0}
 if s.ng==nil and s.cap==nil then return nil end
 s.ng=s.ng or 1
 return s
end
-- ---------- index ----------
local function readIndex()
 local raw=Slot.raw();local f=raw.open(M.INDEX,'r');local list={}
 if f then for line in f:lines()do local e={};for k,v in line:gmatch('(%w+)=([^;]*)')do e[k]=v end
  if e.id and e.id~=''then e.ng=tonumber(e.ng);e.cap=tonumber(e.cap);e.cp=tonumber(e.cp);e.q=tonumber(e.q);list[#list+1]=e end end;f:close()end
 return list
end
local function writeIndex(list)
 local raw=Slot.raw();local f=raw.open(M.INDEX,'w');if not f then log('index.txt yazilamadi');return end
 for _,e in ipairs(list)do f:write(string.format('id=%s;fp=%s;slot=%s;ng=%s;cap=%s;cp=%s;q=%s;claim=%s;state=%s;seen=%s\n',e.id,e.fp or'',e.slot or'',
  tostring(e.ng or''),tostring(e.cap or''),tostring(e.cp or''),tostring(e.q or''),e.claim or'',e.state or'live',tostring(e.seen or'')))end
 f:close()
end
M.readIndex=readIndex;M.writeIndex=writeIndex
local function find(list,id)for i,e in ipairs(list)do if e.id==id then return e,i end end end
-- the save has reached the progress recorded for e (same or later): a dimensional reset (NG+ up) counts as later
function M.reached(s,e)
 if not e.ng then return true end
 if(s.ng or 1)>e.ng then return true end
 if(s.ng or 1)<e.ng then return false end
 return(s.cp or 0)>=(e.cp or 0)and(s.q or 0)>=(e.q or 0)
end
-- a COPY of a save: identical counters (an unrelated save with the same default look and the same counters is very unlikely, a fresh start is excluded)
function M.same(s,e)return e.ng~=nil and(s.ng or 1)==e.ng and(s.cp or 0)==(e.cp or 0)and(s.q or 0)==(e.q or 0)end
function M.freshStart(s)return(s.ng or 1)<=1 and(s.cp or 0)<=1 and(s.q or 0)<=0 end
local function record(e,s,slot)if s then e.fp=s.fp;e.ng=s.ng;e.cp=s.cp;e.q=s.q;if s.cap and s.cap>0 then e.cap=s.cap end end;e.slot=slot or e.slot;e.seen=M.time()end
local function newId(slot)return string.format('s%d-%s',M.time(),slot or'x')end
local function makeFolder(id)return Slot.ensureFolder(id)end
-- -> id (folder ready) or nil ; how = 'load' | 'new' | 'save'
function M.resolve(slot,s,isNew)
 local list=readIndex()
 local function create(why,from)
  local id=newId(slot);local n=0;while find(list,id)do n=n+1;id=string.format('s%d.%d-%s',M.time(),n,slot)end
  if not makeFolder(id)then log('yeni kayit klasoru yok (yedek klasor kalmadi): '..slot);return nil end
  local copied=0;if from then copied=Slot.copyFolder(from,id)end
  for _,o in ipairs(list)do if o.slot==slot and o.state=='live'then o.state='displaced'end end
  local e={id=id,state='live'};record(e,s,slot);list[#list+1]=e;writeIndex(list)
  log('kayit '..slot..' -> '..id..' ('..why..(from and(', '..from..' kopyalandi: '..copied..' dosya')or'')..')')
  return id
 end
 if isNew then return create('yeni oyun')end
 if not s then
  -- no snapshot (should not happen: the game loads / saves the object first): the id last seen in this slot, else a new one
  for _,e in ipairs(list)do if e.slot==slot and e.state=='live'then return e.id end end
  for _,e in ipairs(list)do if e.claim==slot and e.state=='claim'then e.state='live';e.claim='';record(e,nil,slot);writeIndex(list);return e.id end end
  return create('anlik goruntu yok')
 end
 for _,e in ipairs(list)do if e.slot==slot and e.state=='live'and e.fp==s.fp and M.reached(s,e)then return e.id end end
 for _,e in ipairs(list)do if e.claim==slot and e.state=='claim'then
  e.state='live';e.claim='';record(e,s,slot);writeIndex(list);log('kayit '..slot..' -> '..e.id..' (eski global ilerleme bu kayda baglandi)');return e.id end end
 local best
 for _,e in ipairs(list)do if e.slot~=slot and e.state=='live'and e.fp==s.fp and M.same(s,e)and not M.freshStart(s)then
  if not best or(e.ng or 0)>(best.ng or 0)or((e.ng or 0)==(best.ng or 0)and(e.cp or 0)+(e.q or 0)>(best.cp or 0)+(best.q or 0))then best=e end end end
 if best then return create('kopyalanmis kayit',best.id)end
 return create('yeni / tanimsiz kayit')
end
-- dimensional reset check for the current id with a persisted snapshot -> true when archived
function M.checkReset(id,s,slot)
 if not(id and s)then return false end
 local list=readIndex();local e=find(list,id);if not e then return false end
 local capDrop=s.cap~=nil and s.cap==M.BASE_CAP and(e.cap or 0)>M.BASE_CAP
 local ngUp=e.ng~=nil and(s.ng or 1)>e.ng
 if not(capDrop or ngUp)then
  local changed=(s.cap and s.cap>0 and s.cap~=e.cap)or s.ng~=e.ng or s.cp~=e.cp or s.q~=e.q or e.slot~=slot
  if changed then record(e,s,slot);writeIndex(list)end
  return false
 end
 local stamp=os.date('%Y%m%d-%H%M%S')
 local name=Slot.archive(id,stamp)
 log(string.format('SAVE_RESET dimensional: capacity %s -> %s, NG+ %s -> %s, archived to %s',tostring(e.cap),tostring(s.cap),tostring(e.ng),tostring(s.ng),tostring(name)))
 if name then local a={};for k,v in pairs(e)do a[k]=v end;a.id=name;a.state='archived';list[#list+1]=a end
 record(e,s,slot);e.cap=s.cap or e.cap;writeIndex(list)
 return name~=nil
end
-- ---------- event rules (tests drive them directly) ----------
function M.onExists(slot,yes)if M.isSlot(slot)and type(yes)=='boolean'then S.exists[slot]=yes end end
function M.onObject(slot,obj)if M.isSlot(slot)then local s=M.snapshot(obj);if s then S.snaps[slot]=s end;return s end end
function M.onWorld(worldName,giSlot)
 local menu=type(worldName)=='string'and worldName:find(M.MENU,1,true)~=nil
 if menu then S.inWorld=false;S.cur=nil;Slot.unbind('menu');return end
 local was=S.inWorld;S.inWorld=true;S.worldAt=M.clock()
 if M.isSlot(giSlot)then
  if S.cur and S.cur.slot==giSlot and Slot.state()=='bound'then return end -- travel inside the same session
  local isNew=S.exists[giSlot]==false;S.exists[giSlot]=nil
  local s=S.snaps[giSlot];if isNew then s=nil;S.snaps[giSlot]=nil end -- a new game: the preview snapshot of that slot was the OLD save
  local id=M.resolve(giSlot,s,isNew)
  if id then
   if not isNew and s then M.checkReset(id,s,giSlot)end
   S.cur={slot=giSlot,id=id};Slot.bind(id,isNew and'new'or'load')
  end
  return
 end
 if not was and Slot.state()~='bound'then Slot.unbind('new')end
end
function M.onSave(slot,obj)
 local s=M.onObject(slot,obj)
 if not M.isSlot(slot)or not S.inWorld then return end
 local st=Slot.state()
 if st=='bound'and S.cur and S.cur.slot==slot then M.checkReset(S.cur.id,s,slot);return end
 if st=='bound'and S.cur and S.cur.slot~=slot then log('oyun baska slota kaydediyor: '..S.cur.slot..' -> '..slot)end
 local id=M.resolve(slot,s,st=='new')
 if id then S.cur={slot=slot,id=id};Slot.bind(id,st=='new'and'new'or'save')end
end
function M.wait()
 if not S.inWorld or Slot.state()~='unknown'then return false end
 return M.clock()-(S.worldAt or 0)<M.WAIT
end
_G.GokuSaveSlotWait=M.wait
function M.start()
 if S.started then return end;S.started=true
 local n=0
 local function hook(path,pre,post)
  local okF,obj=pcall(StaticFindObject,path);local okV,isV=false,false;if okF and obj then okV,isV=pcall(function()return obj:IsValid()end)end
  if not(okV and isV==true)then log('fonksiyon yok '..path);return end
  local ok,e=pcall(RegisterHook,path,function(ctx,...)if pre then local a={...};local okP,err=pcall(pre,a);if not okP then log('hook: '..tostring(err))end end end,
   function(ctx,...)if post then local a={...};local okP,err=pcall(post,a);if not okP then log('hook: '..tostring(err))end end end)
  if ok then n=n+1 else log('hook kurulamadi '..path..': '..tostring(e))end
 end
 -- post hooks: return value first (probe: 'LoadGameFromSlot post SlotName=obj SavedGameVariables_C ... UserIndex="GameSave5"')
 hook('/Script/Engine.GameplayStatics:DoesSaveGameExist',nil,function(a)M.onExists(str(a[2]),unwrap(a[1]))end)
 hook('/Script/Engine.GameplayStatics:LoadGameFromSlot',nil,function(a)M.onObject(str(a[2]),a[1])end) -- snapshot only (menu preloads all)
 hook('/Script/Engine.GameplayStatics:SaveGameToSlot',function(a)M.onSave(str(a[2]),a[1])end,nil)
 hook('/Script/Engine.AsyncActionHandleSaveGame:AsyncSaveGameToSlot',function(a)M.onSave(str(a[3]),a[2])end,nil)
 if type(RegisterLoadMapPostHook)=='function'then
  RegisterLoadMapPostHook(function()pcall(function()
   local w='?';pcall(function()local H=require('UEHelpers');w=H.GetWorld():GetFullName()end)
   local g;pcall(function()local H=require('UEHelpers');local gi=H.GetGameInstance and H.GetGameInstance();if not(gi and gi:IsValid())then gi=FindFirstOf('GameInstance')end;g=str(gi:GetPropertyValue('GameSave'))end)
   M.onWorld(w,g)
  end)end)
 end
 log('hooks '..n..'/4 + LoadMap (job 2181: kayit kimligi + Dimensional Reset)')
end
return M
