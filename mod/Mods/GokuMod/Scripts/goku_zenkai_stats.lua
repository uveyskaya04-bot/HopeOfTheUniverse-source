-- Claude 2026-11-07 job 1376 ZENKAI_STATS (user: 'zenkai boost bu 7 stati da artirsin, sadece carpan gibi degil'):
--  the 7 stats of the stats page (SaveBuffer HealthNumberStatF / EnergyNumberStatF / MeleeNumberStatF / SpiritNumberStatF /
--  FuryNumberStatF / SolarNumberStatF / BeamNumberStatF = CANLILIK / ENERGY / STRENGTH / SPIRIT / FURY / CEVIKLIK / ARCANE) carry
--  the Zenkai factor: shown value = Zenkai-free base x Zenkai. The base is never taken from an already boosted value: a ledger
--  (Mods/GokuMod/zenkai_stats.txt, one line per state: z, 7 bases, 7 written values) recognises a boosted save / buffer after
--  save-load, travel, death or F1/F3 and rewrites base x Zenkai (no compounding). goku_fun divides its Zenkai multiplier by the
--  factor the stats carry (carried()), so the TOTAL effect stays = Zenkai. Writes only after main.lua captured its base snapshot
--  with equipment tracking (so its base follows the stats), never during travel. P vanilla / Zenkai off: target 1 (Zenkai-free
--  stats, the old multiplier path). The game saves the buffer itself; no save file is touched.
local M={}
local Travel=require('goku_travel_guard')
M.FIELDS={'HealthNumberStatF','EnergyNumberStatF','MeleeNumberStatF','SpiritNumberStatF','FuryNumberStatF','SolarNumberStatF','BeamNumberStatF'}
M.LABEL={'CANLILIK','ENERGY','STRENGTH','SPIRIT','FURY','CEVIKLIK','ARCANE'}
M.FILE='Mods/GokuMod/zenkai_stats.txt'
M.MAX=64
M.applied=nil -- factor the buffer stats carry right now (nil = unknown -> 1)
local N=#M.FIELDS
-- Claude 2026-11-07 job 1380 ZENKAI_STATS_OFF (crash hash 5E7CB582 x2, 13:41:47 <1 s after a ZENKAI_STATS write, 14:13:04 after the
--  post-travel base snapshot; both faults inside UE4SS.dll): writes are OFF unless Mods/GokuMod/zenkai_stats_enabled.txt says 'on'.
--  Off = READ-ONLY: the buffer is still classified so carried() = the factor the stats really carry (no double Zenkai); no
--  SetPropertyValue on SaveBuffer, no InGameMenuWidget / POWERRATING mirror, no ledger write.
M.SWITCH='Mods/GokuMod/zenkai_stats_enabled.txt'
local swAt,swOn=-1e9,false
function M.enabled()
 local now=os.clock();if now-swAt<5 then return swOn end;swAt=now
 local f=io.open(M.SWITCH,'r');local v=f and f:read('*l');if f then f:close()end
 swOn=type(v)=='string'and v:match('^%s*on')~=nil;return swOn
end
function M.resetSwitch()swAt=-1e9 end -- tests
local function finite(x)return type(x)=='number'and x==x and math.abs(x)<math.huge end
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function near(a,b)return math.abs(a-b)<=math.max(1e-6,math.abs(b)*1e-9)end
M.near=near
local ledger
function M.load()
 if ledger then return ledger end
 ledger={}
 local f=io.open(M.FILE,'r')
 if f then
  for line in f:lines()do
   local t={};for x in line:gmatch('%S+')do t[#t+1]=tonumber(x)end
   local ok=#t==1+2*N
   for i=1,#t do if not finite(t[i])then ok=false end end
   if ok and t[1]>0 then
    local e={z=t[1],b={},w={}};for i=1,N do e.b[i]=t[1+i];e.w[i]=t[1+N+i]end
    ledger[#ledger+1]=e
   end
  end
  f:close()
 end
 return ledger
end
function M.save()
 local f=io.open(M.FILE,'w');if not f then return false end
 for _,e in ipairs(ledger or{})do
  local p={string.format('%.17g',e.z)}
  for i=1,N do p[#p+1]=string.format('%.17g',e.b[i])end
  for i=1,N do p[#p+1]=string.format('%.17g',e.w[i])end
  f:write(table.concat(p,' ')..'\n')
 end
 f:close();return true
end
function M.reset()ledger=nil;M.applied=nil;M.diag=nil end -- tests
pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then ledger=nil;M.applied=nil;M.diag=nil end end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot
local function sameVec(a,b)for i=1,N do if not near(a[i],b[i])then return false end end;return true end
function M.remember(z,b,w)
 local L=M.load();local keep={{z=z,b=b,w=w}}
 for _,e in ipairs(L)do if not sameVec(e.w,w)and #keep<M.MAX then keep[#keep+1]=e end end
 ledger=keep;M.save()
end
-- state of the current buffer values: W = boosted with entry.z, B = Zenkai-free (entry base), fresh = unknown -> taken as Zenkai-free
function M.classify(cur)
 local L=M.load();local best,score,kind=nil,0,nil
 for _,e in ipairs(L)do
  local w,b=0,0
  for i=1,N do if near(cur[i],e.w[i])then w=w+1 end;if near(cur[i],e.b[i])then b=b+1 end end
  local s,k=w,'W';if b>w then s,k=b,'B'end
  if s>score then best,score,kind=e,s,k end
  if s==N then break end
 end
 local base={}
 if best and score>=4 then
  for i=1,N do
   if kind=='W'then base[i]=near(cur[i],best.w[i])and best.b[i]or cur[i]/best.z -- a changed stat (points) counts as already boosted
   else base[i]=near(cur[i],best.b[i])and best.b[i]or cur[i]end
  end
  return{kind=kind,entry=best,base=base,z=kind=='W'and best.z or 1,score=score}
 end
 -- stats only grow: >= 4 stats at least at the latest boosted values -> that save carries the latest Zenkai (+ new points).
 -- Conservative on purpose: an unknown save is never boosted twice.
 local e=L[1]
 if e and e.z~=1 then
  local n=0;for i=1,N do if cur[i]>=e.w[i]*(1-1e-9)then n=n+1 end end
  if n>=4 then for i=1,N do base[i]=cur[i]/e.z end;return{kind='W~',entry=e,base=base,z=e.z,score=n}end
 end
 for i=1,N do base[i]=cur[i]end
 return{kind='fresh',base=base,z=1,score=0}
end
function M.read(buf)
 local cur={}
 for i,k in ipairs(M.FIELDS)do local v=prop(buf,k);if not finite(v)or v<0 then return nil,k end;cur[i]=v end
 return cur
end
function M.carried()local z=M.applied;if finite(z)and z>0 then return z end;return 1 end
-- the open stats page mirrors the buffer: only widget values equal to the old buffer value are moved (POWERRATING = sum of the 7)
local function mirrorWidgets(cur,want,log)
 if type(FindAllOf)~='function'then return end
 local list=FindAllOf('InGameMenuWidget_C')or{}
 local sc,sw=0,0;for i=1,N do sc=sc+cur[i];sw=sw+want[i]end
 local n=0
 for _,w in ipairs(list)do if valid(w)then
  for i,k in ipairs(M.FIELDS)do local v=prop(w,k);if finite(v)and near(v,cur[i])then pcall(function()w:SetPropertyValue(k,want[i])end);n=n+1 end end
  local rf=prop(w,'POWERRATINGF');if finite(rf)and near(rf,sc)then pcall(function()w:SetPropertyValue('POWERRATINGF',sw)end)end
  local ri=prop(w,'POWERRATING');if type(ri)=='number'and math.abs(ri-sc)<=math.max(8,sc*1e-9)and sw<9.2e18 then pcall(function()w:SetPropertyValue('POWERRATING',math.floor(sw))end)end
 end end
 if n>0 and log then log('ZENKAI_STATS stat sayfasi guncellendi ('..n..' alan)')end
end
-- api: main.lua api (session()), owner: player character, target: wanted factor (Zenkai, or 1 in vanilla / Zenkai off)
function M.tick(api,owner,target,log)
 log=log or function()end
 local s=api and api.session and api.session()
 local actor=s and s.actor
 local src=valid(actor)and actor or owner
 local buf=src and prop(src,'SaveBuffer');if not valid(buf)then return end
 local cur,bad=M.read(buf)
 if not cur then M.applied=1;if M.badLogged~=bad then M.badLogged=bad;log('ZENKAI_STATS '..tostring(bad)..' okunamadi; Zenkai eski carpan yolunda')end;return end
 local c=M.classify(cur)
 M.applied=c.z;M.base=c.base;M.kind=c.kind
 if M.diag and os.clock()>=M.diag.at then
  local d=M.diag;M.diag=nil
  local b=s and s.base
  if b then local function r(k)local a,x=tonumber(d[k]),tonumber(b[k]);if a and x and a>0 then return string.format('%.4g',x/a)end;return'?'end
   log(string.format('ZENKAI_STATS taban kontrol x%.6g -> x%.6g: Can x%s Ki x%s Melee x%s Beam x%s (beklenen x%.6g)',d.from,d.to,r('HealthMaximumPlayer'),r('KiMeterMaximum'),r('MeleeDamage'),r('BeamDamage'),d.to/d.from))end
 end
 if not M.enabled()then return end -- job 1380 ZENKAI_STATS_OFF: read-only, nothing is written
 if not(finite(target)and target>0)then return end
 local canWrite=s~=nil and s.source~=nil and valid(actor)and not Travel.blocked()
 if not canWrite then return end
 local want,need={},false
 for i=1,N do want[i]=c.base[i]*target;if not finite(want[i])then return end;if not near(cur[i],want[i])then need=true end end
 if need then
  for i,k in ipairs(M.FIELDS)do buf:SetPropertyValue(k,want[i])end
  local back=M.read(buf);local ok=back~=nil
  if ok then for i=1,N do if not near(back[i],want[i])then ok=false end end end
  if not ok then
   for i,k in ipairs(M.FIELDS)do pcall(function()buf:SetPropertyValue(k,cur[i])end)end
   error('ZENKAI_STATS read-back uyusmazligi; eski statlar geri yazildi')
  end
  M.applied=target;M.kind='W'
  M.remember(target,c.base,back)
  pcall(mirrorWidgets,cur,back,log)
  local b=s.base
  if b and c.z~=target then M.diag={at=os.clock()+4,from=c.z,to=target,HealthMaximumPlayer=b.HealthMaximumPlayer,KiMeterMaximum=b.KiMeterMaximum,MeleeDamage=b.MeleeDamage,BeamDamage=b.BeamDamage}end
  log(string.format('ZENKAI_STATS %s x%.6g -> x%.6g: %s %.6g -> %.6g (taban %.6g), %s %.6g -> %.6g',c.kind,c.z,target,M.LABEL[1],cur[1],back[1],c.base[1],M.LABEL[3],cur[3],back[3]))
  return'write'
 end
 if c.kind~='W'or c.score<N then M.remember(c.z,c.base,cur)end -- this exact state is recognised on the next load
end
Travel.listen(function()M.diag=nil;if M.enabled()then M.applied=nil end end) -- unknown until the new world's buffer is read again; job 1380: off keeps the last read factor
_G.GokuZenkaiStats=M
return M
