-- Claude 2026-11-21 job 2181 SAVE_SLOT (coordinator, user-approved: 'yeni bir save actigimda bir onceki savenin ustaliklari ve acik formlariyla
--  devam etti ... ek can ve ki'): mod PROGRESS is kept per game save slot. The same file is installed in GokuMod, GokuKameMenu and
--  GokuVisualPreview (each mod has its own Lua state). install() wraps io.open / io.lines / os.rename / os.remove once per Lua state: a path of
--  M.FILES (the per-save progress files) is redirected to Mods/GokuMod/saves/<slot>/<file>; every other path (settings, live bridges, toasts)
--  is untouched. GokuMod is the WRITER (it sees the game's save / load calls and writes saves/active.txt); KameMenu / VisualPreview READ
--  active.txt (1 s cache, gen counter). Slots: GameSave<N> (bound), _new (a new game before its first save), _unknown (menu / not identified:
--  starts empty and is never merged into a real slot). Folders are made by the install job (Lua cannot make folders): a folder counts only
--  with its .slot marker; a slot without one takes a spare folder (saves/_spare<N>) by rename, else stays _unknown. Nothing is deleted: a
--  slot folder that a NEW game takes over is renamed to <slot>.old-<stamp>. onChange(fn) listeners run fn('before',old,new) with the OLD
--  mapping (flush) and fn('after',old,new) with the new one (reload).
local M={VERSION=2181}
M.ROOT='Mods/GokuMod/saves/'
M.ACTIVE=M.ROOT..'active.txt'
M.MARK='.slot'
M.UNKNOWN='_unknown';M.NEW='_new'
-- per-save progress files (logical path as the modules write it) -> file name inside the slot folder
M.LIST={
 'Mods/GokuMod/form_mastery.txt','Mods/GokuMod/noncanon_unlocked.txt','Mods/GokuMod/shenron_forms.txt','Mods/GokuMod/shenron_unlock.txt',
 'Mods/GokuMod/costume_unlocks.txt','Mods/GokuMod/zenkai.txt','Mods/GokuMod/zenkai_log.txt','Mods/GokuMod/zenkai_stats.txt',
 'Mods/GokuMod/treasure.txt','Mods/GokuMod/quest_power.txt','Mods/GokuMod/quest_reward.txt','Mods/GokuMod/shenron_power_bonus.txt',
 'Mods/GokuMod/crystal_rain.txt','Mods/GokuMod/time_chamber.txt','Mods/GokuMod/armor_boost.txt','Mods/GokuMod/companion_loyalty.txt',
 'Mods/GokuMod/senzu.txt','Mods/GokuMod/dragonballs.txt','Mods/GokuMod/wish_log.txt','Mods/GokuMod/hp_caulifla_seen.txt',
 'Mods/GokuKameMenu/achievements.txt','Mods/GokuKameMenu/fight_stats.txt',
 'Mods/GokuVisualPreview/form_music_seen.txt','Mods/GokuVisualPreview/mastery_dodge.txt',
 'Mods/GokuMod/mercy_power.txt', -- Claude 2026-11-21 job 2213 MERHAMET: sparing bonus count (mercy.txt itself stays global)
 'Mods/GokuMod/shenron_drops.txt', -- CLAUDE 2370 SHENRON_DROP: dropped Shenron rival rewards not picked up yet
}
M.SET={}
local function key(p)p=p:gsub('\\','/'):gsub('^%./',''):lower();return p end
for _,p in ipairs(M.LIST)do M.SET[key(p)]=p:match('([^/]+)$')end
local raw={}
local S={role=nil,slot=M.UNKNOWN,gen=0,state='unknown',how='start',readAt=-1e9,listeners={},missLogged={},log=function()end,clock=os.clock,time=os.time}
M.S=S
local function rawLine(p)local f=raw.open(p,'r');if not f then return nil end;local t=f:read('*a');f:close();return t end
function M.exists(p)local f=raw.open(p,'r');if f then f:close();return true end;return false end
function M.hasFolder(slot)return M.exists(M.ROOT..slot..'/'..M.MARK)end
local function validName(s)return type(s)=='string'and s~=''and #s<=64 and s:match('^[%w_%-%.]+$')~=nil and s~='.'and s~='..'end
M.validName=validName
-- ---------- the slot this Lua state maps to ----------
local function fire(phase,old,new)for _,fn in ipairs(S.listeners)do local ok,e=pcall(fn,phase,old,new);if not ok then S.log('SAVE_SLOT listener '..phase..': '..tostring(e))end end end
local function switch(new,state,how,gen)
 local old=S.slot
 if new==old then S.state=state;S.how=how;if gen then S.gen=gen end;return false end
 fire('before',old,new)
 S.slot=new;S.state=state;S.how=how;if gen then S.gen=gen end
 fire('after',old,new)
 S.log('SAVE_SLOT '..old..' -> '..new..' ('..state..', '..how..', gen '..S.gen..')')
 return true
end
local function parseActive(t)
 local r={};for k,v in(t or''):gmatch('(%w+)=([^\r\n]*)')do r[k]=v end
 if not validName(r.slot)then return nil end;r.gen=tonumber(r.gen)or 0;return r
end
M.parseActive=parseActive
-- reader: follow active.txt (1 s cache)
function M.refresh(force)
 if S.role~='reader'then return S.slot end
 local now=S.clock();if not force and now-S.readAt<1 and now>=S.readAt then return S.slot end;S.readAt=now
 local r=parseActive(rawLine(M.ACTIVE))
 if not r then switch(M.UNKNOWN,'unknown','no active.txt');return S.slot end
 local slot=r.slot;if slot~=M.UNKNOWN and slot~=M.NEW and not M.hasFolder(slot)then slot=M.UNKNOWN end
 if r.gen~=S.gen or slot~=S.slot then switch(slot,r.state or'?',r.how or'?',r.gen)end
 return S.slot
end
function M.current()if S.role=='reader'then return M.refresh(false)end;return S.slot end
function M.map(p)
 if type(p)~='string'then return p end
 local name=M.SET[key(p)];if not name then return p end
 return M.ROOT..M.current()..'/'..name
end
function M.onChange(fn)S.listeners[#S.listeners+1]=fn;return fn end
-- ---------- writer (GokuMod) ----------
local function writeActive()
 local f=raw.open(M.ACTIVE,'w');if not f then S.log('SAVE_SLOT active.txt yazilamadi');return false end
 f:write(string.format('slot=%s\nstate=%s\nhow=%s\ngen=%d\nat=%d\n',S.slot,S.state,S.how,S.gen,S.time()));f:close();return true
end
M.writeActive=writeActive
local function stamp()return os.date('%Y%m%d-%H%M%S')end
-- a folder for `slot` (marker present) or a spare renamed to it -> true
function M.ensureFolder(slot)
 if M.hasFolder(slot)then return true end
 for i=1,M.SPARES or 40 do local sp=M.ROOT..'_spare'..i
  if M.exists(sp..'/'..M.MARK)then if os.rename(sp,M.ROOT..slot)and M.hasFolder(slot)then S.log('SAVE_SLOT klasor '..slot..' <- _spare'..i);return true end end end
 return false
end
local function folderEmpty(slot)for _,n in pairs(M.SET)do if M.exists(M.ROOT..slot..'/'..n)then return false end end;return true end
M.folderEmpty=folderEmpty
-- writer: bind this game session to `slot`. how: 'load' (the game loaded it), 'save' (first save of a session), 'new' (first save of a new game)
function M.bind(slot,how)
 if S.role~='writer'then return false end
 if not validName(slot)or slot==M.UNKNOWN or slot==M.NEW or slot:find('^_')then S.log('SAVE_SLOT gecersiz slot adi: '..tostring(slot));return false end
 if S.slot==slot and S.state=='bound'then return false end
 if how=='new'then
  -- a NEW game saving into a slot that still holds progress (an old save of that name was deleted / overwritten): keep it aside
  if M.hasFolder(slot)and not folderEmpty(slot)then
   local aside=slot..'.old-'..stamp()
   if os.rename(M.ROOT..slot,M.ROOT..aside)then S.log('SAVE_SLOT yeni oyun '..slot..': eski ilerleme '..aside..' olarak kenara alindi')
   else S.log('SAVE_SLOT '..slot..' kenara alinamadi -> _unknown');S.gen=S.gen+1;switch(M.UNKNOWN,'unknown','reuse-failed');writeActive();return false end
  end
 end
 if not M.ensureFolder(slot)then
  if not S.missLogged[slot]then S.missLogged[slot]=true;S.log('SAVE_SLOT '..slot..' icin klasor yok (yedek klasor kalmadi) -> _unknown')end
  S.gen=S.gen+1;switch(M.UNKNOWN,'unknown','no-folder');writeActive();return false
 end
 local from=S.slot
 S.gen=S.gen+1
 if how=='new'and from==M.NEW then
  -- flush the new game's progress, then move its files into the slot (rename = no copy, no delete)
  fire('before',from,slot)
  local moved=0
  for _,n in pairs(M.SET)do local a=M.ROOT..M.NEW..'/'..n;if M.exists(a)and not M.exists(M.ROOT..slot..'/'..n)then if os.rename(a,M.ROOT..slot..'/'..n)then moved=moved+1 end end end
  S.slot=slot;S.state='bound';S.how=how
  fire('after',from,slot)
  S.log('SAVE_SLOT _new -> '..slot..' (yeni oyun, '..moved..' dosya tasindi, gen '..S.gen..')')
 else
  switch(slot,'bound',how)
 end
 writeActive()
 return true
end
-- writer: the session is no longer a known slot ('menu' -> _unknown, 'new' -> _new). The _new folder must be empty first: leftovers of an
--  earlier new game that never saved are kept aside (_new.old-<stamp>) and a spare becomes _new.
function M.unbind(state)
 if S.role~='writer'then return false end
 local target=state=='new'and M.NEW or M.UNKNOWN
 if target==M.NEW and S.slot~=M.NEW then
  if M.hasFolder(M.NEW)and not folderEmpty(M.NEW)then
   if os.rename(M.ROOT..M.NEW,M.ROOT..M.NEW..'.old-'..stamp())then S.log('SAVE_SLOT eski _new kenara alindi')end
  end
  if not M.ensureFolder(M.NEW)then S.log('SAVE_SLOT _new klasoru yok -> _unknown');target=M.UNKNOWN;state='unknown'end
 end
 if S.slot==target and S.state==state then return false end
 S.gen=S.gen+1
 switch(target,state=='new'and'new'or'unknown',state)
 writeActive()
 return true
end
-- copy every progress file of folder `from` into folder `to` (fork of a copied save; raw io, nothing removed) -> count
function M.copyFolder(from,to)
 local n=0
 for _,name in pairs(M.SET)do local f=raw.open(M.ROOT..from..'/'..name,'rb')
  if f then local t=f:read('*a');f:close();local w=raw.open(M.ROOT..to..'/'..name,'wb');if w then w:write(t);w:close();n=n+1 end end end
 return n
end
-- Dimensional Reset: folder `id` is kept as <id>.reset-<stamp> and `id` starts again from a spare folder (empty = fresh progress).
--  When `id` is the current folder the listeners flush first ('before') and reload the empty folder ('after'). -> archive name | nil
function M.archive(id,stamp)
 if S.role~='writer'or not validName(id)or not M.hasFolder(id)then return nil end
 local cur=S.slot==id
 if cur then fire('before',id,id)end
 local name=id..'.reset-'..(stamp or os.date('%Y%m%d-%H%M%S'))
 if not os.rename(M.ROOT..id,M.ROOT..name)then S.log('SAVE_SLOT '..id..' arsivlenemedi');if cur then fire('after',id,id)end;return nil end
 local ok=M.ensureFolder(id)
 if cur then
  if not ok then S.gen=S.gen+1;S.slot=M.UNKNOWN;S.state='unknown';S.how='reset-no-folder';fire('after',id,M.UNKNOWN);writeActive()
  else S.gen=S.gen+1;S.how='reset';fire('after',id,id);writeActive()end
 end
 return name
end
function M.state()return S.state end
function M.slot()return S.slot end
-- ---------- wrappers ----------
function M.install(o)
 o=o or{}
 if o.log then S.log=o.log end
 if o.clock then S.clock=o.clock end
 if o.time then S.time=o.time end
 S.role=o.role or'reader'
 local G=_G.GokuSaveSlotIO
 if G then raw=G.raw else
  raw={open=io.open,lines=io.lines,rename=os.rename,remove=os.remove}
  _G.GokuSaveSlotIO={raw=raw,mod=M}
  io.open=function(p,mode)if S.role=='reader'then M.refresh(false)end;return raw.open(M.map(p),mode)end -- reader: active.txt followed at most once a second
  io.lines=function(p,...)if p==nil then return raw.lines()end;return raw.lines(M.map(p),...)end
  os.rename=function(a,b)return raw.rename(M.map(a),M.map(b))end
  os.remove=function(p)return raw.remove(M.map(p))end
 end
 if S.role=='writer'then
  -- a fresh start of the game: the menu is not a slot yet
  S.slot=M.UNKNOWN;S.state='unknown';S.how='start'
  local prev=parseActive(rawLine(M.ACTIVE));S.gen=(prev and prev.gen or 0)+1
  writeActive()
 else M.refresh(true)end
 S.log('SAVE_SLOT hazir ('..S.role..'): '..S.slot..', '..#M.LIST..' ilerleme dosyasi kayit basina')
 return M
end
M.raw=function()return raw end
return M
