-- Bounded scheduling and ownership for the native debug encounter spawner.
local M={}
local function integer(n,low,high,label)
 n=tonumber(n);assert(n and n==n and n%1==0 and n>=low and n<=high,label);return n
end
function M.new(ops)
 local api={};local cfg={count=1,interval=5,distance=10,limit=200};local team='enemy'
 local pending,owned={},{};local repeatAt;local world;local nextPrune=0;local removing=false
 local message='Hazir';local total=0
 local function copy(s)local r={};for k,v in pairs(s)do r[k]=v end;return r end
 local function prune()
  local out={};for _,a in ipairs(owned)do if ops.alive(a)then out[#out+1]=a end end;owned=out
 end
 function api.configure(s)
  assert(ops.known(s.id),'NPC sec');local c={id=s.id}
  if s.hero then -- COMPANIONS hero settings
   c.hero=s.hero;c.costume=tonumber(s.costume)or 1;c.trans=s.trans -- COMPANION_TRANSFORM
   c.follow=tonumber(s.follow);assert(c.follow and c.follow>=1 and c.follow<=100,'Takip mesafesi 1-100 metre olmali')
   c.height=tonumber(s.height);assert(c.height and c.height>=-50 and c.height<=200,'Yukseklik -50..200 metre olmali')
   c.power=tonumber(s.power);assert(c.power and c.power>0 and c.power<=100,'Guc % 1-100 olmali')
   c.dr=s.dr;c.cap=s.cap -- job 1355 COMPANION_DR (optional; checked / clamped in goku_companions)
   c.fixedMult=tonumber(s.fixedMult);c.shenron=s.shenron==true -- job 1511 SHENRON_RIVAL (only this spawn; the next configure clears it)
  end
  c.count=integer(s.count,1,200,'Adet 1-200 olmali')
  c.interval=integer(s.interval,1,3600,'Aralik 1-3600 saniye olmali')
  c.distance=integer(s.distance,5,200,'Uzaklik 5-200 metre olmali')
  c.limit=integer(s.limit,1,500,'Aktif sinir 1-500 olmali')
  cfg=c;return copy(cfg)
 end
 function api.setTeam(v)assert(v=='friend'or v=='enemy','Taraf sec');team=v end
 local function enqueue()
  assert(cfg.id,'NPC sec');assert(not removing,'Temizleme tamamlanmali')
  local n=0;for _,b in ipairs(pending)do n=n+b.left end
  assert(n+cfg.count<=500,'Bekleyen spawn siniri 500; onceki grubu bekle')
  local ctx=ops.context();assert(ctx,'Oyun dunyasi hazir degil')
  if world and ctx.world~=world then api.reset();return end;world=ctx.world
  local b=copy(cfg);b.team=team;b.left=b.count;b.index=0;b.ctx=ctx;pending[#pending+1]=b
  message='Grup siraya alindi'
 end
 function api.once()enqueue()end
 -- Claude 2026-11-15 job 1520 (audit #3): one spawn with its own settings (Shenron rival / tournament / dragon hunt); the menu and OTOMATIK config
 --  (cfg) and the team stay as they were - before, fixedMult=10x + shenron=true and team 'enemy' stayed in the user's spawner
 function api.onceWith(s,t)local c0,t0=cfg,team;local ok,e=pcall(function()api.configure(s);if t then api.setTeam(t)end;enqueue()end);cfg,team=c0,t0;if not ok then error(e,0)end end
 function api.start()enqueue();repeatAt=ops.now()+cfg.interval;message='Otomatik spawn acik'end
 function api.stop()repeatAt=nil;pending={};message='Otomatik spawn durdu'end
 function api.clear()api.stop();removing=true;message='Eklenen NPCler temizleniyor'end
 -- SPAWN_DELETE_LIST (user 01.11 01:47): spawned NPC list + delete one
 function api.owned()prune();return owned end
 function api.removeKey(key)
  for i,a in ipairs(owned)do if a.key==key then table.remove(owned,i);ops.remove(a);message='NPC silindi: '..tostring(a.title or'');return true end end
  message='NPC zaten yok';return false
 end
 function api.reset()repeatAt=nil;pending={};owned={};world=nil;removing=false;nextPrune=0;message='Dunya degisti; spawn durdu'end
 function api.state()
  local n=0;for _,b in ipairs(pending)do n=n+b.left end
  return {alive=#owned,pending=n,automatic=repeatAt~=nil,team=team,total=total,message=message}
 end
 function api.tick()
  if not repeatAt and #pending==0 and #owned==0 and not removing then return end
  local now=ops.now();local ctx=ops.context()
  if not ctx then return end
  if world and ctx.world~=world then api.reset();return end
  if not ops.running()then if repeatAt then repeatAt=now+cfg.interval end;return end
  if now>=nextPrune then prune();nextPrune=now+1 end
  if removing then
   for _=1,2 do local a=table.remove(owned);if not a then removing=false;message='Eklenen NPCler temizlendi';break end;ops.remove(a)end
   return
  end
  -- No catch-up burst after a pause, a slow frame, or a blocked live-NPC limit.
  if repeatAt and now>=repeatAt then
   repeatAt=now+cfg.interval
   if #pending==0 and #owned<cfg.limit then local ok,e=pcall(enqueue);if not ok then api.stop();message=tostring(e)end end
  end
  for _=1,2 do
   local b=pending[1];if not b then break end
   if #owned>=cfg.limit then message='Aktif NPC siniri dolu; bekleniyor';break end
   b.index=b.index+1;b.left=b.left-1
   local ok,a=pcall(ops.spawn,b,b.index,b.count,b.ctx)
   if ok and a then owned[#owned+1]=a;total=total+1;message='NPC eklendi: '..total
   else message='Spawn uygulanamadi: '..tostring(a);ops.log(message);repeatAt=nil;pending={};break end
   if b.left==0 then table.remove(pending,1)end
  end
 end
 return api
end
return M
