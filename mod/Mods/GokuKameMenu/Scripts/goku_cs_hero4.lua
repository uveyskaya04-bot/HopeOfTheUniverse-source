-- Claude 2026-11-07 job 1399 HERO_PASSIVES4, GokuKameMenu part (goku_combat_skills feature). One 'beam' = our beam hits with gaps < 1.2 s.
--  GENKI DAMA      bridge genki <id>: the next beam deals x3 (the whole beam); its id goes to Mods/GokuKameMenu/hero_used.txt
--  BIG BANG        bridge bigbang <id>: the next Kamehameha-engine charge fills at once (charge speed x1000), used when it is full
--  CILGIN ENERJI   bridge en_kefla_crazy: every beam has a 20 % chance -> that beam +30 % (stand-in for a second small beam)
local M={GAP=1.2,GENKI_X=3,CRAZY_P=.20,CRAZY_X=1.3,USED='Mods/GokuKameMenu/hero_used.txt'}
local Hub,L,H2
local used={}
local cur={at=-10,genki=false,crazy=false}
local function save()local t={};for k,v in pairs(used)do t[#t+1]=k..' '..v end;pcall(function()local f=io.open(M.USED,'w');if f then f:write(table.concat(t,'\n'));f:close()end end)end
function M.init(h,l)Hub,L=h,l
 local ok,m=pcall(require,'goku_cs_hero2');if not ok or type(m)~='table'or not m.beamHooks then return end;H2=m
 pcall(function()local f=io.open(M.USED,'r');if f then for x in f:lines()do local k,v=x:match('^(%S+)%s+(%S+)');if k then used[k]=v end end;f:close()end end)
 table.insert(H2.beamHooks,function(src,target)
  if not H2.isBeam(src)then return 1 end
  local s=H2.state();local now=os.clock()
  if now-cur.at>M.GAP or now<cur.at then
   cur.genki=s.genki~=nil and s.genki~=used.genki
   if cur.genki then used.genki=s.genki;save();L.toast('@hero2@GENKI DAMA! x3','1,.95,.5',2);L.log('HERO_PASSIVE Goku GENKI DAMA isin x3 #'..s.genki)end
   cur.crazy=s.en_kefla_crazy=='1'and math.random()<M.CRAZY_P
   if cur.crazy then L.toast('@hero2@CILGIN ENERJI! isin +%30','1,.5,.8',1.5);L.log('HERO_PASSIVE Kefla CILGIN ENERJI isin +%30')end
  end
  cur.at=now
  return(cur.genki and M.GENKI_X or 1)*(cur.crazy and M.CRAZY_X or 1)
 end)
 table.insert(H2.chargeHooks,function()
  local s=H2.state()
  if s.bigbang and s.bigbang~=used.bigbang then
   local r=rawget(_G,'GokuKameRatio');if type(r)=='number'and r<.999 then cur.bbLow=true end
   if cur.bbLow and type(r)=='number'and r>=.999 then cur.bbLow=false;used.bigbang=s.bigbang;save();L.toast('@hero2@BIG BANG! aninda tam sarj','.4,.6,1',1.5);L.log('HERO_PASSIVE Vegeta BIG BANG HAMLESI aninda sarj')return 1 end
   return 1000
  end
  return 1
 end)
end
function M.reset()cur.at=-10 end
function M.tick(c)end
return M
