-- Claude 2026-11-22 job 2340 ARMOR_ID (user 17:34 'zayif cikiyor, duzelt': the Shenron x5 armour copy came out weak). Who owns an armour
--  factor (Shenron wish 2 / wish 5 + tournament copy x5) and how much it adds. Before: main.lua keyed the factors by SaveBuffer
--  EquipedIndex<slot> (log 17:31:49: EquipedIndexUpperBody 0 while the worn b_curiass sat at inventory 12, the save object has
--  UpperBodyIndex 0 / UpperBodyIndexInventory 12: EquipedIndex is NOT the inventory position), the copy was written under its inventory
--  position (armor_boost.txt 'UpperBody 27 5') -> equipping the copy read 'UpperBody 0' = x1: the copy was a plain duplicate. Now:
--  * the worn piece = its inventory position (SaveBuffer <slot>IndexInventory-like property, found by name once; checked against the
--    item name; else the only inventory entry with that name; several same-name entries and no property -> the strongest), keyed by its
--    Inventory_IDs entry ('ID:<id>', stable when items are added / removed / sorted) or 'POS:<n>' when the game has no usable id.
--  * armor_boost.txt keeps the old lines ('<slot> <n> <f>', EquipedIndex keyed, still a fallback) and adds '<slot> ID:<id> <f> <name>'.
--  * the effect: a known piece (its own stats learned once from a stable 'slot empty <-> piece' change of the SaveBuffer totals, or
--    'piece A -> piece B' with A known; Mods/GokuMod/armor_stats.txt) adds exactly (f-1) x its own stats (x5 copy = 5 x that piece);
--    an unknown piece keeps the old rule (f-1)/3 of the whole equipment line (job 792 mean of the three slots).
--  * one-time migration per save: an old line with factor >= 5 whose inventory position holds a duplicated item name (= a copy, the
--    only writer of such keys) is moved onto that entry's id (the 17:31 copy 'UpperBody 27 5' -> its Inventory_IDs entry).
-- CLAUDE 2640 COPY_X2 (user 23.11 21:03 'SLOT 5 ... Harith Plates turnuvadan dustu ama statlari 5x degil; o 5x'i 2x olsun'): the Shenron
--  copy factor is x2 now (COPY_X, was 5; MIGRATE_X=5 keeps the one-time 2340 migration of the old x5 lines as it was). STICKY: the log
--  21:02:44 showed the ORIGINAL worn Harithplates getting the copy's factor: UpperBodyIndexInventory was stale (57, the piece at 56: the
--  game keeps that index from the equip and does not shift it when an earlier entry leaves), so with two same-name entries the worn one
--  was 'ambiguous' -> the strongest (ambiguous-max). Now a slot remembers the id it resolved for sure (prop / unique name) together with
--  the position property's value; ambiguous later + same name + the property unchanged (no new equip) -> that remembered id ('sticky').
--  Slot emptied -> forgotten; a new equip changes the property -> 'prop' as before; nothing remembered (fresh load) -> ambiguous-max.
--  Log tag ARMOR_ID. Shared by main.lua (stats) and goku_shenron_rival / the wish-2 request (writers) in the GokuMod Lua state.
local M={FILE='Mods/GokuMod/armor_boost.txt',STATS='Mods/GokuMod/armor_stats.txt',SLOTS={'Head','UpperBody','LowerBody'},COPY_X=2,MIGRATE_X=5,
 FIELDS={'H','EnergyNumberStatF','MeleeNumberStatF','SpiritNumberStatF','FuryNumberStatF','SolarNumberStatF','BeamNumberStatF'},
 MARK='#ARMOR_ID 2340 migrated',STABLE_N=3,LEARN_GAP=120,LATE_GAP=3,CACHE_S=2,VERSION=2340}
M.clock=os.clock
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(v)v=tonumber(v);return v~=nil and v==v and v>-math.huge and v<math.huge end
local function str(v)if v==nil then return nil end;if type(v)=='string'then return v end;if type(v)=='number'then return string.format('%.17g',v)end;local ok,x=pcall(function()return v:get()end);if ok and x~=nil then v=x end
 if type(v)=='string'then return v end;local ok2,s=pcall(function()return v:ToString()end);if ok2 and type(s)=='string'then return s end end
local function arrNum(a)local ok,n=pcall(function()return a:GetArrayNum()end);if ok and tonumber(n)then return tonumber(n)end;ok,n=pcall(function()return #a end);return ok and tonumber(n)or nil end
local function el(a,i)local v;pcall(function()v=a[i]end);local s=str(v);if(not s or s=='')and v~=nil and type(v)~='string'then pcall(function()s=tostring(v:get():ToString())end)end;return s end
M.log=function(s)print('[GokuMod] ARMOR_ID '..tostring(s)..'\n')end
local function log(s)pcall(M.log,s)end
M.toast=function(t)pcall(function()local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write(t..'|1,.85,.2|5\n');f:close()end end)end
function M.isNone(name)name=tostring(name or''):lower();return name==''or name=='none'or name=='nil'end
function M.san(s)s=tostring(s or''):gsub('[^%w_%-%.:]','_');return s end
-- pure: same item name (exact, case-insensitive) / loose (one contains the other)
function M.same(a,b)if not a or not b or a==''or b==''then return false end;return a:lower()==b:lower()end
function M.loose(a,b)if not a or not b or a==''or b==''then return false end;local x,y=a:lower(),b:lower();return x==y or x:find(y,1,true)~=nil or y:find(x,1,true)~=nil end
-- ---------- factor file ----------
local D -- {ids={key={slot,f,name}},legacy={['Slot n']=f},migrated}
function M.parse(text)
 local d={ids={},legacy={},migrated=false}
 for line in(text or''):gmatch('[^\r\n]+')do
  if line:find(M.MARK,1,true)==1 then d.migrated=true
  else local s,k,f,nm=line:match('^(%a+)%s+(%u+:%S+)%s+([%d%.eE%+%-]+)%s*(%S*)')
   if s and tonumber(f)then d.ids[k]={slot=s,f=tonumber(f),name=nm~=''and nm or nil}
   else local s2,i,v=line:match('^(%a+)%s+(%-?[%d%.]+)%s+([%d%.eE%+%-]+)');if s2 and tonumber(v)then d.legacy[s2..' '..tostring(math.floor(tonumber(i)))]=tonumber(v)end end
  end
 end
 return d
end
function M.format(d)
 local out={};if d.migrated then out[#out+1]=M.MARK end
 local lk={};for k in pairs(d.legacy)do lk[#lk+1]=k end;table.sort(lk)
 for _,k in ipairs(lk)do out[#out+1]=k..' '..string.format('%.6f',d.legacy[k])end
 local ik={};for k in pairs(d.ids)do ik[#ik+1]=k end;table.sort(ik)
 for _,k in ipairs(ik)do local r=d.ids[k];out[#out+1]=string.format('%s %s %.6f %s',r.slot,k,r.f,M.san(r.name or'-'))end
 return table.concat(out,'\n')..(#out>0 and'\n'or'')
end
function M.load()
 if D then return D end
 local t;pcall(function()local f=io.open(M.FILE,'r');if f then t=f:read('*a');f:close()end end);D=M.parse(t);return D
end
function M.save()
 if not D then return false end;local ok=false
 pcall(function()local f=io.open(M.FILE,'w');if f then f:write(M.format(D));f:close();ok=true end end)
 if not ok then log('armor_boost.txt not written')end;return ok
end
-- main.lua job 792 shares the old-format table (same reference), its armorSave() comes back here (ID lines kept)
function M.legacyTable()return M.load().legacy end
function M.saveLegacy(t)local d=M.load();if t and t~=d.legacy then d.legacy=t end;return M.save()end
-- ---------- learned piece stats (raw SaveBuffer units), global: Mods/GokuMod/armor_stats.txt 'N <name> v1..v7' / 'K <key> v1..v7' ----------
local ST
function M.statsLoad()
 if ST then return ST end;ST={N={},K={}}
 pcall(function()local f=io.open(M.STATS,'r');if not f then return end
  for line in f:lines()do local kind,name,rest=line:match('^([NK])%s+(%S+)%s+(.+)$')
   if kind then local v,i={},0;for x in rest:gmatch('%S+')do i=i+1;v[M.FIELDS[i]or('x'..i)]=tonumber(x)or 0 end;if i>=#M.FIELDS then ST[kind][name]=v end end end;f:close()end)
 return ST
end
function M.statsSave()
 local S=M.statsLoad();local out={}
 for _,kind in ipairs({'N','K'})do local ks={};for k in pairs(S[kind])do ks[#ks+1]=k end;table.sort(ks)
  for _,k in ipairs(ks)do local v=S[kind][k];local row={kind,k};for _,f in ipairs(M.FIELDS)do row[#row+1]=string.format('%.9g',v[f]or 0)end;out[#out+1]=table.concat(row,' ')end end
 pcall(function()local f=io.open(M.STATS,'w');if f then f:write(table.concat(out,'\n')..'\n');f:close()end end)
end
function M.statsOf(row)
 local S=M.statsLoad();if not row then return nil end
 if row.key and row.key:find('^ID:')and S.K[row.key]then return S.K[row.key],'id'end
 if row.name and S.N[M.san(row.name:lower())]then return S.N[M.san(row.name:lower())],'name'end
end
-- ---------- inventory + worn positions ----------
local C={} -- cache: inv snapshot
M.propName={} -- slot -> SaveBuffer property with the inventory position (false = none)
M.lastPos={}
M.CANDS={'%sIndexInventory','IndexInventory%s','InventoryIndex%s','EquipedInventoryIndex%s','EquipedIndexInventory%s','%sInventoryIndex'}
function M.discover(b)
 if M.discovered then return end;M.discovered=true
 for _,s in ipairs(M.SLOTS)do M.propName[s]=false
  for _,c in ipairs(M.CANDS)do local n=c:format(s);local v=prop(b,n);if finite(v)then M.propName[s]=n;break end end end
 local need=false;for _,s in ipairs(M.SLOTS)do if not M.propName[s]then need=true end end
 if need then -- the class chain, like GokuSlotProbe: any int property named <slot>...Index...Inventory
  local names={}
  pcall(function()local st=b:GetClass()
   for _=1,16 do if not valid(st)then break end
    pcall(function()st:ForEachProperty(function(fp)local ok,n=pcall(function()return fp:GetFName():ToString()end);if ok and type(n)=='string'then names[#names+1]=n end end)end)
    local okS,sup=pcall(function()return st:GetSuperStruct()end);st=okS and sup or nil end end)
  for _,s in ipairs(M.SLOTS)do if not M.propName[s]then local sl=s:lower()
   for _,n in ipairs(names)do local l=n:lower();if l:find(sl,1,true)and l:find('inventory',1,true)and l:find('index',1,true)and finite(prop(b,n))then M.propName[s]=n;break end end end end
  local idx={};for _,n in ipairs(names)do local l=n:lower();if l:find('index',1,true)or l:find('equip',1,true)then idx[#idx+1]=n end end
  log('SaveBuffer properties with index / equip: '..table.concat(idx,','))
 end
 log(string.format('inventory position properties: Head=%s UpperBody=%s LowerBody=%s',tostring(M.propName.Head),tostring(M.propName.UpperBody),tostring(M.propName.LowerBody)))
end
function M.inventory(b,force)
 local now=M.clock()
 local inv=prop(b,'Inventory');local n=inv and arrNum(inv);if not n then return nil end
 if not force and C.n==n and C.b==b and now-C.at<M.CACHE_S and now>=C.at then return C end
 local names,count={},{};for i=1,n do local s=el(inv,i)or'';names[i]=s;local l=s:lower();count[l]=(count[l]or 0)+1 end
 local ids,idc,nid={},{},nil;local ia=prop(b,'Inventory_IDs');nid=ia and arrNum(ia)
 if nid then for i=1,nid do local s=el(ia,i);ids[i]=s;if s and s~=''then idc[s]=(idc[s]or 0)+1 end end end
 C={b=b,n=n,at=now,names=names,count=count,ids=ids,idc=idc,nid=nid,inv=inv,ia=ia};return C
end
function M.keyAt(I,pos)
 local id=I.ids[pos+1];if id and id~=''and(I.idc[id]or 0)==1 and I.nid==I.n then return'ID:'..M.san(id)end
 return'POS:'..tostring(pos)
end
-- pure core: position of the worn `name` from the SaveBuffer position property (when the game has one) and the inventory names; two or more
--  entries with that name and no position property = ambiguous (M.factor then takes the strongest of them, so a worn copy is never x1)
function M.pick(names,name,hints)
 local function ok(p)p=tonumber(p);return p and p>=0 and p==math.floor(p)and names[p+1]and M.same(names[p+1],name)end
 if hints.prop~=nil and ok(hints.prop)then return hints.prop,'prop'end
 local c={};for i,s in ipairs(names)do if M.same(s,name)then c[#c+1]=i-1 end end
 if #c==0 then for i,s in ipairs(names)do if M.loose(s,name)then c[#c+1]=i-1 end end
  if #c==1 then return c[1],'name~'end end
 if #c==1 then return c[1],'name'end
 if #c==0 then return nil,'missing'end
 return nil,'ambiguous',c
end
function M.read(b,force)
 if not valid(b)then return nil end
 M.discover(b)
 local I=M.inventory(b,force);if not I then return nil end
 local rows={}
 for _,s in ipairs(M.SLOTS)do
  local nm=str(prop(b,'Equiped'..s));local ti=tonumber(prop(b,'EquipedIndex'..s))
  local r={slot=s,name=nm,typeIdx=ti,worn=ti~=nil and ti>=0 and ti==math.floor(ti)and not M.isNone(nm)}
  if r.worn then
   local h={};if M.propName[s]then h.prop=tonumber(prop(b,M.propName[s]))end
   local pos,how,cands=M.pick(I.names,nm,h);r.how=how;r.cands=cands
   if pos then r.pos=pos;r.key=M.keyAt(I,pos)end
   if not pos and cands then r.ckeys={};for _,p in ipairs(cands)do r.ckeys[#r.ckeys+1]=M.keyAt(I,p)end
    local lp=M.lastPos[s] -- CLAUDE 2640 STICKY: same name, position property unchanged since a sure read -> the same id
    if lp and h.prop~=nil and lp.prop==h.prop and M.same(lp.name,nm)then for i,k in ipairs(r.ckeys)do if k==lp.key then r.pos=cands[i];r.key=k;r.how='sticky';r.ckeys=nil;r.cands=nil;break end end end
   end
   if r.key and r.how~='sticky'then if r.key:find('^ID:')and h.prop~=nil then M.lastPos[s]={name=nm,key=r.key,prop=h.prop}else M.lastPos[s]=nil end end
  else M.lastPos[s]=nil end
  rows[s]=r
 end
 return rows,I
end
-- the factor of a worn row: its own id/pos entry, else (ambiguous) the strongest of the same-name candidates, else the old type key
function M.factor(r)
 local d=M.load();if not(r and r.worn)then return 1,'empty'end
 if r.key and d.ids[r.key]then return d.ids[r.key].f,'key'end
 if r.ckeys then local best;for _,k in ipairs(r.ckeys)do local e=d.ids[k];if e and(not best or e.f>best)then best=e.f end end;if best then return best,'ambiguous-max'end end
 local lk=r.typeIdx and(r.slot..' '..tostring(math.floor(r.typeIdx)));if lk and d.legacy[lk]then return d.legacy[lk],'type'end
 return 1,'none'
end
-- ---------- migration (once per save file) + POS -> ID re-key ----------
function M.migrate(I)
 local d=M.load();local changed=false
 if not d.migrated then
  for k,f in pairs(d.legacy)do local s,i=k:match('^(%a+) (%-?%d+)$');i=tonumber(i)
   if s and i and i>=0 and f>=M.MIGRATE_X*(1-1e-6)and I.names[i+1]and I.names[i+1]~=''and(I.count[I.names[i+1]:lower()]or 0)>=2 then
    local key=M.keyAt(I,i);if not d.ids[key]then d.ids[key]={slot=s,f=f,name=I.names[i+1]};d.legacy[k]=nil;changed=true
     log(string.format('migrated copy %s %d x%.4g -> %s (%s)',s,i,f,key,I.names[i+1]))end end end
  d.migrated=true;changed=true
 end
 for k,e in pairs(d.ids)do local p=tonumber(k:match('^POS:(%d+)$'))
  if p and I.names[p+1]and(not e.name or M.same(I.names[p+1],e.name))then local nk=M.keyAt(I,p);if nk~=k and not d.ids[nk]then d.ids[nk]=e;d.ids[k]=nil;changed=true;log('re-keyed '..k..' -> '..nk)end end end
 if changed then M.save()end
end
-- ---------- learning a piece's own stats from stable totals ----------
local L={cand=nil,stable=nil,lastLearn=nil}
M.L=L
local function ident(r)if not(r and r.worn)then return'-'end;return r.key or('?'..tostring(r.name))end
M.SANE=function(v,raw) -- CLAUDE 2342: own stats of one piece: finite, >= 0, never above the measured total of that stat
 for _,f in ipairs(M.FIELDS)do local x=tonumber(v[f])or 0;if x~=x or x<0 or x==math.huge then return false,f end;if raw and x>(tonumber(raw[f])or 0)*(1+1e-6)+1e-6 then return false,f end end;return true end
local function putStats(r,v,why)
 local mx=0;for _,f in ipairs(M.FIELDS)do mx=math.max(mx,math.abs(v[f]or 0))end
 if mx<=0 then log('learn '..r.slot..' '..tostring(r.name)..': no stat change ('..why..') - not stored');return false end
 for _,f in ipairs(M.FIELDS)do local x=v[f]or 0;if x<0 then if x>-1e-6*mx then v[f]=0 else log(string.format('learn %s %s: negative %s %.4g (%s) - not stored',r.slot,tostring(r.name),f,x,why));return false end end end
 do local okS,fS=M.SANE(v,M._raw);if not okS then log(string.format('learn %s %s: %s above the total / invalid (%s) - not stored (job 2342)',r.slot,tostring(r.name),tostring(fS),why));return false end end
 local S=M.statsLoad();S.N[M.san(tostring(r.name):lower())]=v;if r.key and r.key:find('^ID:')then S.K[r.key]=v end;M.statsSave()
 local t={};for _,f in ipairs(M.FIELDS)do if(v[f]or 0)~=0 then t[#t+1]=f..'='..string.format('%.4g',v[f])end end
 log(string.format('learned %s %s (%s): %s (%s)',r.slot,tostring(r.name),tostring(r.key),table.concat(t,' '),why));return true
end
function M.observe(raw,rows,now)
 local sig={};for _,s in ipairs(M.SLOTS)do sig[#sig+1]=ident(rows[s])end;for _,f in ipairs(M.FIELDS)do sig[#sig+1]=string.format('%.9g',raw[f]or 0)end;sig=table.concat(sig,'|')
 if L.stable and L.stable.sig==sig then L.stable.seen=now;L.cand=nil;return end
 if not L.cand or L.cand.sig~=sig then L.cand={sig=sig,n=1,t=now,rows=rows,raw=raw};return end
 L.cand.n=L.cand.n+1;if L.cand.n<M.STABLE_N then return end
 local S,P=L.cand,L.stable;L.stable={sig=S.sig,rows=S.rows,raw=S.raw,t=S.t,seen=now};L.cand=nil
 if not P or S.t-(P.seen or P.t)>M.LEARN_GAP or S.t<(P.seen or P.t)then return end
 local diff={};for _,s in ipairs(M.SLOTS)do if ident(S.rows[s])~=ident(P.rows[s])then diff[#diff+1]=s end end
 local d={};for _,f in ipairs(M.FIELDS)do d[f]=(S.raw[f]or 0)-(P.raw[f]or 0)end
 if #diff==0 then -- the stats of a piece that was just learned came in a bit later: add them
  local LL=L.lastLearn;if LL and S.t-LL.t<=M.LATE_GAP then local v=M.statsOf(LL.row);if v then local nv={};for _,f in ipairs(M.FIELDS)do nv[f]=(v[f]or 0)+LL.sign*d[f]end;putStats(LL.row,nv,'late totals')end end
  return
 end
 if #diff~=1 then return end
 local s=diff[1];local o,n=P.rows[s],S.rows[s]
 if not(o and o.worn)and n and n.worn then if putStats(n,d,'slot empty -> piece')then L.lastLearn={row=n,sign=1,t=S.t}end
 elseif o and o.worn and not(n and n.worn)then local v={};for _,f in ipairs(M.FIELDS)do v[f]=-d[f]end;if putStats(o,v,'piece -> slot empty')then L.lastLearn={row=o,sign=-1,t=S.t}end
 elseif o and o.worn and n and n.worn then local ov=M.statsOf(o);if ov then local v={};for _,f in ipairs(M.FIELDS)do v[f]=(ov[f]or 0)+d[f]end;if putStats(n,v,'swap from a known piece')then L.lastLearn={row=n,sign=1,t=S.t}end end end
end
-- ---------- main.lua: source fields for the stats ----------
-- source.ArmorShare = sum over unknown boosted pieces of (f-1)/3 (old rule), source.ArmorX_<field> = sum over known pieces of (f-1) x stat
local lastSig
function M.apply(source,b)
 local rows,I=M.read(b);if not rows then return false end
 M.migrate(I)
 pcall(M.audit,I);pcall(M.uiProbe) -- CLAUDE 2371 COPY_AUDIT: inventory log, copy survival, one-time ITEMS widget probe
 local raw={H=tonumber(source.HealthNumberStatF)or tonumber(source.HealthNumberStat)or 0}
 for _,f in ipairs(M.FIELDS)do if f~='H'then raw[f]=tonumber(source[f])or 0 end end
 local now=M.clock();M._raw=raw;pcall(M.observe,raw,rows,now)
 local share,x,fs,n,parts=0,{},0,0,{}
 for _,f in ipairs(M.FIELDS)do x[f]=0 end
 for _,s in ipairs(M.SLOTS)do local r=rows[s];local f,how=M.factor(r);fs=fs+f;n=n+1
  if not(tonumber(f)and f>=1 and f<math.huge)then f=1 end -- CLAUDE 2342: never below x1 / NaN
  if f~=1 and r.worn then local v,vk=M.statsOf(r)
   if v and not M.SANE(v,raw)then local S=M.statsLoad();S.N[M.san(tostring(r.name):lower())]=nil;if r.key then S.K[r.key]=nil end;M.statsSave() -- CLAUDE 2342: bad learned stats -> forgotten, re-learned
    log(string.format('learned stats of %s %s invalid against the totals - forgotten, re-learned on the next take off / put on (job 2342)',s,tostring(r.name)));v=nil end
   if v then for _,k in ipairs(M.FIELDS)do x[k]=x[k]+(f-1)*(v[k]or 0)end;parts[#parts+1]=string.format('%s %s x%.4g (%s, own stats %s)',s,tostring(r.name),f,how,vk)
   else share=share+(f-1)/3;parts[#parts+1]=string.format('%s %s x%.4g (%s, stats not learned yet: 1/3 of the equipment line)',s,tostring(r.name),f,how)end
  end
 end
 if not(share>=0 and share<math.huge)then share=0 end;source.ArmorShare=share -- CLAUDE 2342: extras are >= 0 and finite
 for _,k in ipairs(M.FIELDS)do local xv=x[k];if not(xv>0 and xv<math.huge)then xv=nil end;source['ArmorX_'..k]=xv end
 source.ArmorFactor=n>0 and fs/n or 1
 local sig={};for _,s in ipairs(M.SLOTS)do local r=rows[s];sig[#sig+1]=s..'='..ident(r)..'@'..tostring(r.pos)..'/'..tostring(r.how)end;sig=table.concat(sig,' ')..' | '..table.concat(parts,'; ')
 if sig~=lastSig then lastSig=sig;log('worn '..sig)
  if #parts>0 then local t={};for _,s in ipairs(M.SLOTS)do local r=rows[s];local f=M.factor(r);if f~=1 and r.worn then t[#t+1]=tostring(r.name)..string.format(' x%.4g',f)end end;if #t>0 then M.toast('ZIRH GUCU: '..table.concat(t,', '))end end
 end
 return true
end
-- ---------- writers ----------
-- Shenron wish 2 (main.lua armorRequest): every worn piece x(1+pct/100) on its own key; -> number of pieces boosted
function M.boostWorn(b,pct)
 local rows,I=M.read(b,true);if not rows then return 0 end;M.migrate(I)
 local d=M.load();local k0=0
 for _,s in ipairs(M.SLOTS)do local r=rows[s]
  if r.worn then local f=M.factor(r);local key=r.key or(r.ckeys and r.ckeys[1])
   if key then d.ids[key]={slot=s,f=f*(1+pct/100),name=r.name}else local lk=s..' '..tostring(math.floor(r.typeIdx));d.legacy[lk]=f*(1+pct/100)end
   k0=k0+1;log(string.format('wish boost %s %s %s x%.4g -> x%.4g',s,tostring(r.name),tostring(key or'type'),f,f*(1+pct/100)))end end
 if k0>0 then M.save()end;return k0
end
-- Shenron wish 5 / tournament reward: a copy of the worn piece of `slot` with COPY_X x its effective factor -> new pos, item, f0, fx | nil, why
-- CLAUDE 2370 SHENRON_DROP: split in two. snapshot(b, slot) = what would be copied, read at the rival's defeat (slot, item, effective
--  factor, own stats, id base; plain values, stored in shenron_drops.txt); copyFrom(b, snap) = the copy itself, made when the dropped reward
--  is picked up (x COPY_X the snapshot factor, the snapshot's own stats). copy(b, slot) = both at once (unchanged result / log line).
function M.snapshot(b,slot)
 local rows,I=M.read(b,true);if not rows then return nil,'Inventory okunamadi'end;M.migrate(I)
 local r=rows[slot];if not(r and r.worn)then return nil,'zirh yok'end
 local pos=r.pos or(r.cands and r.cands[#r.cands])
 local item=pos and I.names[pos+1];if not item or item==''then item=r.name end
 if not item or item==''then return nil,'item bos'end
 local f0,how=M.factor(r);if r.ckeys and not r.key then log('copy: '..slot..' '..tostring(r.name)..' position ambiguous ('..#r.ckeys..' entries) -> the strongest one x'..f0)end
 local base=(pos and I.ids[pos+1])or'SHENRON';if base==''then base='SHENRON'end
 local st;do local v=M.statsOf(r);if v then st={};for _,f in ipairs(M.FIELDS)do st[f]=tonumber(v[f])or 0 end end end
 return{slot=slot,item=item,f0=f0,how=how,pos=pos,rhow=r.how,idbase=base,stats=st}
end
function M.copyFrom(b,s)
 if type(s)~='table'or not s.slot or not s.item or s.item==''then return nil,'item bos'end
 if not valid(b)then return nil,'Inventory okunamadi'end
 local I=M.inventory(b,true);if not I then return nil,'Inventory okunamadi'end;M.migrate(I)
 local slot,item=s.slot,s.item;local f0=tonumber(s.f0)or 1;if not(finite(f0)and f0>0)then f0=1 end
 local inv,n=I.inv,I.n
 local okS=pcall(function()inv[n+1]=item end);local n2=arrNum(inv)
 if not okS or n2~=n+1 or el(inv,n+1)~=item then pcall(function()if arrNum(inv)==n+1 then inv[n+1]=''end end);return nil,'Inventory buyumedi ('..tostring(n2)..')'end
 local ia,nid=I.ia,I.nid
 if ia and nid and nid==n then
  pcall(function()b:CheckInventoryID()end)
  if arrNum(ia)==nid then local nidv=M.newId(I);pcall(function()ia[nid+1]=nidv end)end -- CLAUDE 2371: a plain numeric id like the game's own (was '<id>_S<time>')
 end
 local J=M.inventory(b,true)or I
 do local d0=M.load();local moved=0 -- the game's id check may have renumbered the old entries: move their factors along by position
  for p=1,n do local a,z=I.ids[p],J.ids[p];if a and a~=''and z and z~=''and a~=z then local ok0,nk='ID:'..M.san(a),M.keyAt(J,p-1);if d0.ids[ok0]and not d0.ids[nk]then d0.ids[nk]=d0.ids[ok0];d0.ids[ok0]=nil;moved=moved+1 end end end
  if moved>0 then log('copy: the game renumbered Inventory_IDs, '..moved..' factor(s) moved by position')end end
 local key=M.keyAt(J,n);local fx=f0*M.COPY_X
 local d=M.load();d.ids[key]={slot=slot,f=fx,name=item};local okF=M.save()
 do local v=s.stats;if type(v)=='table'and key:find('^ID:')then local S=M.statsLoad();local c={};for _,f in ipairs(M.FIELDS)do c[f]=tonumber(v[f])or 0 end;S.K[key]=c;M.statsSave()end end -- the copy has the same own stats
 log(string.format('copy %s %s (worn pos %s %s, factor x%.4g %s) -> new pos %d %s factor x%.4g%s',slot,item,tostring(s.pos),tostring(s.rhow),f0,tostring(s.how),n,key,fx,okF and''or' (file not written)'))
 return n,item,f0,fx,key
end
function M.copy(b,slot)local s,why=M.snapshot(b,slot);if not s then return nil,why end;return M.copyFrom(b,s)end
-- CLAUDE 2371 COPY_AUDIT (user 20:45 'sanirim 5x de degil, neredeyse ayni stattan cikardi, bazi statlari dusuktu bile'). Findings: the save object
--  (SavedGameVariables_C, SLOT_PROBE dump) holds per inventory entry ONLY a name (Inventory) and an id string (Inventory_IDs) - no per-item stat
--  fields; the ITEMS screen shows the item's own stats, never the mod factor (that is applied to the player stats only while the piece is worn).
--  So the copy cannot carry x5 stats natively. Done here: (1) the copy gets a plain numeric 7-digit id like the game's own ids (not
--  '<id>_S<time>', which a numeric check could re-roll); (2) every inventory change is logged (ARMOR_ID inventory n: pos name id ...) and each
--  boosted id is checked: id gone but (within this session) one NEW same-name entry with an id unknown to the factor file appeared -> the
--  factor follows it (re-key), else a one-time toast 'ZIRH KOPYASI BULUNAMADI'; (3) one-time UI probe: the widget blueprint classes whose name looks like an
--  item / inventory / tooltip screen are logged (for the ITEMS-screen 'ZIRH GUCU x5' line of the next job).
function M.newId(I)
 local used={};for i=1,(I and I.nid or 0)do local x=I.ids[i];if x then used[x]=true end end
 for _=1,50 do local v=tostring(math.random(1000000,9999999));if not used[v]then return v end end
 return tostring(1000000+((os.time()or 0)%8999999))
end
M.AUD={sig=nil,ids=nil,warned={},dumps=0,MAXDUMP=40}
-- pure core: factor keys whose id vanished -> re-key onto a new same-name entry (exactly one candidate) | missing list
function M.auditCore(d,I,prevIds)
 local have={};for i=1,I.n do local id=I.ids[i];if id and id~=''then have['ID:'..M.san(id)]=i-1 end end
 local moved,missing={},{}
 for k,e in pairs(d.ids)do if k:find('^ID:')and have[k]==nil then
  local c={};for i=1,I.n do local id=I.ids[i];local nk=id and id~=''and('ID:'..M.san(id))
   if nk and not d.ids[nk]and e.name and M.same(I.names[i],e.name)and prevIds and not prevIds[id]then c[#c+1]=i-1 end end
  if #c==1 then moved[#moved+1]={from=k,to=M.keyAt(I,c[1]),pos=c[1]}else missing[#missing+1]={key=k,name=e.name,f=e.f,cands=#c}end
 end end
 return moved,missing
end
function M.audit(I)
 if not I then return end
 local parts={};for i=1,I.n do parts[i]=tostring(I.names[i])..'='..tostring(I.ids[i])end;local sig=table.concat(parts,',')
 if sig==M.AUD.sig then return end
 local prev=M.AUD.ids;M.AUD.sig=sig;M.AUD.ids={};for i=1,I.n do if I.ids[i]then M.AUD.ids[I.ids[i]]=true end end
 if M.AUD.dumps<M.AUD.MAXDUMP then M.AUD.dumps=M.AUD.dumps+1;local t={};for i=1,I.n do t[#t+1]=(i-1)..' '..tostring(I.names[i])..' '..tostring(I.ids[i])end
  log('inventory '..I.n..' (ids '..tostring(I.nid)..'): '..table.concat(t,'; '))end
 local d=M.load();local moved,missing=M.auditCore(d,I,prev)
 for _,m in ipairs(moved)do d.ids[m.to]=d.ids[m.from];d.ids[m.from]=nil;log(string.format('copy id changed by the game: %s -> %s (pos %d), factor x%.4g kept',m.from,m.to,m.pos,d.ids[m.to].f))end
 if #moved>0 then M.save()end
 for _,x in ipairs(missing)do if not M.AUD.warned[x.key]and(tonumber(x.f)or 1)>1 then M.AUD.warned[x.key]=true
  log(string.format('boosted piece %s %s x%.4g not in the inventory (%d same-name candidates) - factor line kept',x.key,tostring(x.name),x.f,x.cands))
  if(tonumber(x.f)or 1)>=M.COPY_X*(1-1e-6)then M.toast('ZIRH KOPYASI BULUNAMADI: '..tostring(x.name)..' (envanterden cikmis olabilir, log)')end end end
end
M.UIP={done=false,at=nil}
function M.uiProbe()
 local now=M.clock();if M.UIP.done then return end;if not M.UIP.at then M.UIP.at=now+60;return end;if now<M.UIP.at then return end;M.UIP.done=true
 local ok,list=pcall(FindAllOf,'WidgetBlueprintGeneratedClass');if not ok or type(list)~='table'then log('ui probe: no widget class list ('..tostring(list)..')');return end
 local hit={};for _,c in ipairs(list)do local n;pcall(function()n=c:GetFullName()end)
  if n then local l=n:lower();if l:find('item',1,true)or l:find('inventor',1,true)or l:find('tooltip',1,true)or l:find('equip',1,true)or l:find('stat',1,true)or l:find('armor',1,true)then hit[#hit+1]=n:match('(%S+)$')or n end end end
 table.sort(hit);log('ui probe: '..#list..' widget classes, item-like: '..table.concat(hit,' | '))
end
-- save slot change: the per-save armor_boost.txt is another file now
pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then D=nil;M.lastPos={};C={};L.cand=nil;L.stable=nil;L.lastLearn=nil;lastSig=nil end end)end)
function M.reset()D=nil;ST=nil;C={};M.lastPos={};M.propName={};M.discovered=nil;L.cand=nil;L.stable=nil;L.lastLearn=nil;lastSig=nil end
return M
