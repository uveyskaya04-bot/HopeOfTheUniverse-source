-- Claude 2026-11-15 job 1511 SHENRON_RIVAL (coordinator, user-approved) + job 1513 SHENRON_POWER (user: 'hic zirhim yoksa beni %25
--  guclendirsin'). Shenron wish 5 GUCLU RAKIP CAGIR and the armour helpers of the wishes, run from goku_fun (GokuMod state).
--  * One enemy Numpad 3 rival at a time, spawned through the companion spawner (_G.GokuDebugCore, enemy team, ~20 m in front of the
--    player; the spawner snaps it to the ground or keeps the player's flight height; goku_companions' under-world safety applies) with
--    the current Numpad 3 AI settings. Hero: a random roster family other than the player's current one; form: the family form whose
--    power is closest to the target. Power = 10 x the player's STRONGEST unlocked form (api.playerMaxMult, whatever is worn now): the
--    spawn carries fixedMult = that power, goku_companions power() uses it instead of the form multiplier (1491 virtual stats above
--    3e38, so 10x is real). RAKIP TAKIBI / auto form are off for it (no refill through transformations).
--  * Its hits on the player: at most 10 % of the player's max health each (goku_companion_ai balHit, the REKABET cap), and the REKABET
--    player guard runs for it with a 1 % floor (scoped: rivals of other modes keep their own rules). Player health <= 1 % from any
--    source during the fight -> health held at 1 %, the rival vanishes (Teleport clip) and is deleted, big toast 'Bir dahaki sefere basarabilirsin!' (job 2184, was 'Acinasi...'), no reward.
--  * Rival defeated -> 'ZAFER! Odul dustu' + reward: a COPY of one worn armour piece x5 (UpperBody / body 40 %, Head 30 %, LowerBody
--    30 %, renormalised over the worn ones). This game has no item drop the mod can use, so the copy goes straight into the inventory:
--    the worn item string is appended to SaveBuffer.Inventory (+ an Inventory_IDs entry), and its factor (5 x the worn piece's job 792
--    armour factor) goes to main.lua through Mods/GokuMod/armor_copy_request.txt (armor_boost.txt "<slot> <index> <factor>"). Checks:
--    the worn index must point at the worn item's string, the arrays must grow by exactly one; anything else -> 500 crystals instead.
--    Nothing worn -> permanent +25 % power (job 1513).
--  * Map change / the rival deleted from the Numpad 3 list -> gone, no reward. Log tag SHENRON_RIVAL.
--  * job 1513: Mods/GokuMod/shenron_power_bonus.txt = the permanent factor (x1.25 per grant, multiplied), _G.GokuShenronPower ->
--    goku_fun's FUN multiplier (player health / damage through the form power stack, like the treasure pieces) and goku_companions'
--    global power (companions scale with the player, like the treasure). Progress reset moves the file away (AYARLAR).
-- CLAUDE 2341 RIVAL_EQUAL (user 22.11 17:35 'rakip en guclu formumuzdan ziyade bizimle ayni gucte ciksin (o anki); form atlarsak o da
--  atlasin ama SSJB'dan Base'e indik, o inmesin'): power = MULT (now 1, was 10) x the player's CURRENT power (current form multiplier x
--  POWER %, the RAKIP TAKIBI measure goku_companion_ai.playerPower x playerFraction), not 10 x the strongest unlocked form. During the fight
--  (riseTick, every 0.5 s) a stronger player raises it to x (same factor) the new power: fixedMult up, the family form closest to the new
--  power when that form is stronger than the one it shows (the RAKIP TAKIBI transformation, health % kept), else the same form re-powered;
--  a weaker player (SSJB -> Base) changes nothing (rise only). Tournament: x1 / x2 / x10 of the current power, rising the same way.
--  10 % per hit cap / 1 % lose rule unchanged. CLAUDE 2340 ARMOR_ID: the reward copy goes through goku_armor_id (worn piece by inventory
--  position / Inventory_IDs, x5 its effective factor).
-- CLAUDE 2370 SHENRON_DROP (user 22.11 20:31 'envantere eklemek yerine yenilen dusmandan dussun'): the wish 5 reward and the tournament
--  armour reward (and their fallbacks: power bonus when nothing is worn, 500 crystals when the armour cannot be read) DROP from the
--  defeated rival (goku_shenron_drop: a glowing gold orb at its location, falls to the ground, radar dot, picked up within 2.5 m). What
--  drops is decided at the defeat (goku_armor_id.snapshot); the x5 copy / bonus / crystals are given only at the pickup. The pending drops
--  survive map change / reload / save slot change (per-save shenron_drops.txt). Without the drop module: the old direct reward.
local M={MULT=1,CAP=.10,FLOOR=.01,DIST='20',SPAWN_WAIT=15,REMOVE_AFTER=4,BONUS_FILE='Mods/GokuMod/shenron_power_bonus.txt',BONUS_STEP=1.25,
 COPY_FILE='Mods/GokuMod/armor_copy_request.txt',COPY_X=2,CRYSTALS=500} -- CLAUDE 2640 COPY_X2 (user 23.11 21:03 'o 5x'i 2x olsun'): armour copy x2 (was x5)
M.SLOTS={{slot='UpperBody',w=40,tr='GOVDE ZIRHI'},{slot='Head',w=30,tr='KASK'},{slot='LowerBody',w=30,tr='BACAK ZIRHI'}}
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(v)v=tonumber(v);return v~=nil and v==v and v>-math.huge and v<math.huge end
local function str(v)if v==nil then return nil end;local ok,x=pcall(function()return v:get()end);if ok and x~=nil then v=x end
 if type(v)=='string'then return v end;local ok2,s=pcall(function()return v:ToString()end);if ok2 and type(s)=='string'then return s end end
local ctx,st={},nil
local Drop;do local okD,D=pcall(require,'goku_shenron_drop');if okD and type(D)=='table'then Drop=D else print('[GokuMod] SHENRON_RIVAL goku_shenron_drop: '..tostring(D)..'\n')end end -- CLAUDE 2370 SHENRON_DROP
local function log(s)pcall(ctx.log,'SHENRON_RIVAL '..tostring(s))end
local function toast(s,r,g,b,sec)if ctx.toast then pcall(ctx.toast,s,r or 1,g or .85,b or .2,sec or 5)end end
-- 1513 permanent power ------------------------------------------------------------------------------------------------------------
local function readBonus()local v;pcall(function()local f=io.open(M.BONUS_FILE,'r');if f then v=tonumber((f:read('*l')or''):match('[%d%.eE%+]+'));f:close()end end)
 if not(finite(v)and v>=1)then v=1 end;return math.min(v,1e300)end
function M.loadBonus()_G.GokuShenronPower=readBonus();return _G.GokuShenronPower end
pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then M.loadBonus()end end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot
function M.grantPower(prefix)
 local v=readBonus()*M.BONUS_STEP;if not finite(v)then v=1e300 end
 local okW=false;pcall(function()local f=io.open(M.BONUS_FILE,'w');if f then f:write(string.format('%.17g',v));f:close();okW=true end end)
 _G.GokuShenronPower=v;if ctx.refresh then pcall(ctx.refresh)end
 toast(string.format('%s: zirh yok, gucun kalici %%25 artti! (toplam x%.4g)',prefix or'DILEK',v),1,.85,.2,7)
 log(string.format('power bonus x%.4g (%s)%s',v,tostring(prefix),okW and''or' (file not written)'));return v
end
-- worn armour (SaveBuffer EquipedIndex<slot> / Equiped<slot>) ----------------------------------------------------------------------
local function buffer(owner)local b=prop(owner,'SaveBuffer');if valid(b)then return b end;local ok,x=pcall(FindFirstOf,'SaveVariableBuffer_C');if ok and valid(x)then return x end end
function M.isNone(name)name=tostring(name or''):lower();return name==''or name=='none'or name=='nil'end
-- pure: slot rows from raw values {slot={idx=,name=}} -> worn list
function M.wornFrom(raw)
 local out={};for _,s in ipairs(M.SLOTS)do local r=raw[s.slot];local idx=r and tonumber(r.idx)
  if idx and idx>=0 and idx==math.floor(idx)and not M.isNone(r.name)then out[#out+1]={slot=s.slot,idx=idx,name=r.name,w=s.w,tr=s.tr}end end
 return out
end
function M.worn(owner)
 local b=buffer(owner);if not b then return nil,'buffer'end;local raw={}
 for _,s in ipairs(M.SLOTS)do raw[s.slot]={idx=tonumber(prop(b,'EquipedIndex'..s.slot)),name=str(prop(b,'Equiped'..s.slot))}end
 return M.wornFrom(raw),b
end
-- pure: weighted pick (renormalised over the eligible slots), r in [0,1)
function M.pickSlot(list,r)
 local sum=0;for _,x in ipairs(list)do sum=sum+x.w end;if sum<=0 then return nil end
 local t=(r or math.random())*sum;for _,x in ipairs(list)do if t<x.w then return x end;t=t-x.w end;return list[#list]
end
local function arrNum(a)local ok,n=pcall(function()return a:GetArrayNum()end);if ok and tonumber(n)then return tonumber(n)end;ok,n=pcall(function()return #a end);return ok and tonumber(n)or nil end
local function armorFactorOf(slot,idx)
 local v=1;pcall(function()local f=io.open('Mods/GokuMod/armor_boost.txt','r');if f then for l0 in f:lines()do local s,i,x=l0:match('^(%a+)%s+(%-?%d+)%s+([%d%.eE%+%-]+)')
  if s==slot and tonumber(i)==idx and tonumber(x)then v=tonumber(x)end end;f:close()end end);return v end
-- the copy: Inventory (+ Inventory_IDs) grows by one entry = the worn item, factor x5 through main.lua
function M.copyArmor(b,w)
 do local okA,A=pcall(require,'goku_armor_id') -- CLAUDE 2340 ARMOR_ID: position / id of the worn piece, x5 of its effective factor
  if okA and type(A)=='table'and A.copy then local n,item,f0,fx,key=A.copy(b,w.slot)
   if n then log(string.format('reward copy %s %s -> new idx %d %s, factor %.4g (worn %.4g x%d) (job 2340)',w.slot,tostring(item),n,tostring(key),fx,f0,M.COPY_X));return n,item end
   log('reward copy (job 2340) failed: '..tostring(item));return nil,item end
  log('goku_armor_id missing ('..tostring(A)..') - old copy path')end
 local inv=prop(b,'Inventory');local n=inv and arrNum(inv);if not n then return nil,'Inventory okunamadi'end
 -- Claude 2026-11-16 job 1532 (user: 'turnuvada zirh kopyalanamiyor', log 'item bos'): read every element with several accessors and,
 --  when EquipedIndex does not point at the worn item, find the worn item by NAME in the Inventory (last match wins).
 local function el(i)local v;pcall(function()v=inv[i]end);local s=str(v);if(not s or s=='')and v~=nil then pcall(function()s=tostring(v:get():ToString())end)end;return s end
 local nm=tostring(w.name):lower()
 local function same(s)if not s or s==''then return false end;local il=s:lower();return il==nm or il:find(nm,1,true)~=nil or nm:find(il,1,true)~=nil end
 local item=(w.idx+1<=n)and el(w.idx+1)or nil
 if not same(item)then
  local found;for i=n,1,-1 do local s=el(i);if same(s)then found=i;item=s;break end end
  if not found then log(string.format('copy: worn %s idx %d, inventory %d, element at idx=%s -> name not found',tostring(w.name),w.idx,n,tostring((w.idx+1<=n)and el(w.idx+1)or'-')));return nil,'item bos'end
  log(string.format('copy: EquipedIndex %d is not %s, found it at inventory %d',w.idx,tostring(w.name),found-1))
 end
 local ids=prop(b,'Inventory_IDs');local nid=ids and arrNum(ids)
 local okS=pcall(function()inv[n+1]=item end);local n2=arrNum(inv)
 if not okS or n2~=n+1 or str(inv[n+1])~=item then pcall(function()if arrNum(inv)==n+1 then inv[n+1]=''end end);return nil,'Inventory buyumedi ('..tostring(n2)..')'end
 if nid and nid==n then -- one id per inventory entry: the game's own check first, else a unique copy of the worn one's id
  pcall(function()b:CheckInventoryID()end)
  if arrNum(ids)==nid then local base=str(ids[w.idx+1])or'SHENRON';pcall(function()ids[nid+1]=base..'_S'..os.time()end)end
 end
 local f0=armorFactorOf(w.slot,w.idx);local fx=f0*M.COPY_X
 local okF=false;pcall(function()local f=io.open(M.COPY_FILE,'a');if f then f:write(string.format('%s %d %.6f\n',w.slot,n,fx));f:close();okF=true end end)
 log(string.format('reward copy %s %s idx %d -> new idx %d, factor %.4g (worn %.4g x%d), ids %s -> %s%s',w.slot,item,w.idx,n,fx,f0,M.COPY_X,tostring(nid),tostring(ids and arrNum(ids)),okF and''or' (factor request not written)'))
 return n,item
end
-- the spawn --------------------------------------------------------------------------------------------------------------------------
local function comp()local core=rawget(_G,'GokuDebugCore');return core,core and core.companions end
function M.active()return st~=nil end
-- pure: family -> form rows; the form whose multiplier is closest to target (log distance)
function M.closest(rows,multOf,target)
 local best,bd
 for _,r in ipairs(rows)do local m=tonumber(multOf(r.id));if m and m>0 then local d=math.abs(math.log(m)-math.log(target));if not bd or d<bd then best,bd=r,d end end end
 return best or rows[1]
end
-- pure: random family other than own (any when that is the only one)
function M.pickFamily(fams,own,r,used)
 local keys={};for k in pairs(fams)do if k~=own and not(used and used[k])then keys[#keys+1]=k end end
 if #keys==0 then for k in pairs(fams)do if k~=own then keys[#keys+1]=k end end end -- job 1516: repeat a family only when all were used
 if #keys==0 then for k in pairs(fams)do keys[#keys+1]=k end end;table.sort(keys);if #keys==0 then return nil end
 return keys[math.min(#keys,math.floor((r or math.random())*#keys)+1)]
end
-- CLAUDE 2341 RIVAL_EQUAL: the player's current power (current form multiplier x POWER %) -> power, form name, POWER % fraction
function M.curPower(C,owner)
 local AI=package.loaded['goku_companion_ai'];local p,n
 if AI and AI.playerPower then local ok,a,b=pcall(AI.playerPower,C,owner);if ok then p,n=tonumber(a),b end end
 if not(finite(p)and p>0)and C and C.playerCurMult then local ok,a,b=pcall(C.playerCurMult);if ok then p,n=tonumber(a),b end end
 if not(finite(p)and p>0)then p,n=1,'?'end
 local pf=1;if AI and AI.playerFraction then local ok,v=pcall(AI.playerFraction);if ok and finite(v)and v>0 then pf=v end end
 return p*pf,n,pf
end
-- pure: rise only -> the new power (x times the player's power) when it is above the current one, else nil
function M.riseTarget(cur,x,player)cur,x,player=tonumber(cur)or 0,tonumber(x)or 1,tonumber(player);if not(finite(player)and player>0)then return nil end
 local t=x*player;if not finite(t)then t=1e300 end;if t>cur*(1+1e-6)then return t end end
-- job 1516: one rival of power factor x (times the player's CURRENT power, job 2341), families in `used` avoided when possible
local function spawnRival(x,used,why)
 local core,C=comp();if not(core and C and C.heroes and C.familyOf and C.playerMaxMult)then return nil,'yoldas sistemi hazir degil'end
 local fams={};for _,r in ipairs(C.heroes()or{})do local f=C.familyOf(r.id);if f then fams[f]=fams[f]or{};fams[f][#fams[f]+1]=r end end
 local own;pcall(function()own=C.familyOf('OWN_'..tostring(ctx.api.currentForm()or'Base'))end)
 local fam=M.pickFamily(fams,own,nil,used);if not fam then return nil,'kahraman listesi bos'end
 local pm,pn,pf=M.curPower(C);local target=x*pm;if not finite(target)then target=1e300 end -- job 2341: current power (was C.playerMaxMult)
 local row=M.closest(fams[fam],function(id)return C.formMult and C.formMult(id)end,target)
 local spec={id=row.id,hero=row.id,costume=1,follow='4',height='0',power='100',count='1',interval='5',distance=M.DIST,limit='200',fixedMult=target,shenron=true}
 if core.onceWith then core.onceWith(spec,'enemy')else core.configure(spec);core.setTeam('enemy');core.once()end -- Claude 2026-11-15 job 1520 (audit #3): no shenron / fixedMult / team left in the user's spawner config
 log(string.format('%s: %s (%s, family %s; player family %s) power x%.4g = %g x current power x%.4g (%s, POWER %%%.0f; job 2341)',why or'summon',tostring(row.title),row.id,fam,tostring(own),target,x,pm,tostring(pn),(pf or 1)*100))
 return{fam=fam,id=row.id,title=row.title,target=target,pm=pm}
end
function M.summon(pc,pawn,owner)
 if st or M.dragonActive()then return false,'zaten var'end
 local r,why=spawnRival(M.MULT,nil,'summon');if not r then return false,why end
 st={phase='spawn',at=os.clock(),fam=r.fam,id=r.id,title=r.title,target=r.target,pm=r.pm,x=M.MULT}
 return true,r.title
end
-- Claude 2026-11-15 job 1516 TURNUVA: three rivals one after the other (x1, x2, x10 the player's strongest form), different families
--  when possible, the same rules as wish 5 (10 % cap, 1 % -> 'Bir dahaki sefere basarabilirsin!' + the tournament ends without a reward); the next one ~3 s
--  after a win ('TURNUVA: 2/3'); after the third: 'TURNUVA SAMPIYONU!' + ALL rewards (job 2552; was one random: next form / random costume / x5 armour
--  copy with the wish 5 rules), an unavailable one is rerolled among the others.
M.TOUR={1,2,10}
function M.tournament(pc,pawn,owner)
 if st or M.dragonActive()then return false,'zaten var'end
 local used={};local r,why=spawnRival(M.TOUR[1],used,'tournament 1/3');if not r then return false,why end;used[r.fam]=true
 st={phase='spawn',at=os.clock(),fam=r.fam,id=r.id,title=r.title,target=r.target,pm=r.pm,x=M.TOUR[1],tour={round=1,used=used}}
 return true,r.title
end
local function remove(e,why)
 local core=comp();local done=false
 pcall(function()for _,o in ipairs(core.owned())do if o.actor==e.actor or(valid(o.actor)and valid(e.actor)and o.actor:GetFullName()==e.actor:GetFullName())then done=core.removeKey(o.key);break end end end)
 if not done then e.removed=true;pcall(function()e.actor:K2_DestroyActor()end)end
 log('removed ('..tostring(why)..')')
end
local function vanish(e)
 local AI=package.loaded['goku_companion_ai']
 if AI and AI.dodgeFx and valid(e.actor)then pcall(AI.dodgeFx,e,e.actor,nil,nil,true)end
 pcall(function()e.actor:SetActorHiddenInGame(true)end)
end
-- CLAUDE 2370 SHENRON_DROP: the reward drops at loc (the rival's location) when the drop module is there -> true; else the old direct reward
local function dropReward(owner,loc,src)
 if not(Drop and loc)then return false end
 local list,b=M.worn(owner);local d
 if not list or #list==0 then d={kind='power'};log('reward: no armour worn -> power bonus drop')
 else local w=M.pickSlot(list);local okA,A=pcall(require,'goku_armor_id');local s,why
  if okA and type(A)=='table'and A.snapshot then local okS,a,c=pcall(A.snapshot,b,w.slot);if okS then s,why=a,c else why=a end else why='goku_armor_id '..tostring(A)end
  if s then d={kind='armor',slot=s.slot,item=s.item,f0=s.f0,tr=w.tr,idbase=s.idbase,stats=s.stats}
   log(string.format('reward: %s %s x%.4g -> drop (copy x%d at the pickup)',s.slot,tostring(s.item),tonumber(s.f0)or 1,M.COPY_X))
  else d={kind='crystals',n=M.CRYSTALS};log('reward snapshot failed: '..tostring(why)..' -> '..M.CRYSTALS..' crystals drop')end
 end
 d.src=src or'rival';local okD,r,e=pcall(Drop.add,d,loc)
 if okD and r then return true end
 log('drop failed ('..tostring(okD and e or r)..') -> direct reward');return false
end
local function reward(owner,loc,src)
 if dropReward(owner,loc,src)then return true end -- CLAUDE 2370
 local list,b=M.worn(owner)
 if not list or #list==0 then M.grantPower('ZAFER');log('reward: no armour worn -> power bonus');return end
 local w=M.pickSlot(list);local idx,why=M.copyArmor(b,w)
 if idx then toast('ODUL: '..w.tr..' kopyasi x'..M.COPY_X..' envantere eklendi',1,.85,.2,7);toast('Yere dusurme yok: dogrudan envantere eklendi',.9,.9,.9,7);return end
 log('reward copy failed: '..tostring(why)..' -> '..M.CRYSTALS..' crystals')
 local okC,Cr=pcall(require,'goku_crystals');local ok=okC and Cr.add and Cr.add(M.CRYSTALS)
 toast(ok and('ODUL: zirh kopyalanamadi, yerine '..M.CRYSTALS..' kristal')or'ODUL verilemedi (log)',1,.85,.2,7)
end
-- pure: order of the tournament rewards to try (random first, the others as rerolls)
function M.rewardOrder(r)local all={'form','costume','armor'};local i=math.min(3,math.floor((r or math.random())*3)+1);local out={all[i]};for j,k in ipairs(all)do if j~=i then out[#out+1]=k end end;return out end
-- CLAUDE 2552 TOUR_ALL (user 23.11 17:54 'hepsi ayni anda olsa?'): the champion gets ALL three rewards at once instead of one random:
--  form (mastery buff / next form), a random locked costume, and the armour reward (x2 copy drop since job 2640, same fallbacks). One that cannot be
--  given (all forms / costumes open) is skipped; the armour reward is always given. M.rewardOrder kept (unused) for old callers.
local function tourReward(owner,loc)
 local got=0
 if ctx.rewardForm then local okF,t=pcall(ctx.rewardForm);if okF and t then got=got+1;toast('ODUL: '..tostring(t)..' formu acildi!',1,.85,.2,7);log('tournament reward form '..tostring(t))else log('tournament reward form skipped ('..tostring(t)..')')end end
 if ctx.rewardCostume then local okC,t=pcall(ctx.rewardCostume);if okC and t then got=got+1;toast('ODUL: '..tostring(t)..' acildi!',1,.85,.2,7);log('tournament reward costume '..tostring(t))else log('tournament reward costume skipped ('..tostring(t)..')')end end
 log('tournament reward armour (all rewards, job 2552: '..got..' + armour)');return(M.tourArmour or reward)(owner,loc,'tournament') -- CLAUDE 2370: drops
end
M.tourReward=tourReward -- CLAUDE 2552 (tests)
-- CLAUDE 2341 RIVAL_EQUAL: rise only follow of the Shenron / tournament rival (its AI ladder stays off: e.shenron)
M.RISE_EVAL=.5
function M.riseTick(e,C,owner,now)
 if not st or st.phase~='fight'or st.e~=e or not(e and e.hero)then return end
 if st.riseAt and now<st.riseAt and now>=st.riseAt-5 then return end;st.riseAt=now+M.RISE_EVAL
 if e.pendingForm then return end
 local p,pn=M.curPower(C,owner);local t=M.riseTarget(st.target,st.x or M.MULT,p);if not t then return end
 local old=st.target;st.target=t;e.hero.fixedMult=t
 local rows={};pcall(function()rows=C.familyForms(e)or{}end)
 local fm=function(id)local m;pcall(function()m=tonumber(C.formMult(id))end);return m end
 local best=#rows>0 and M.closest(rows,fm,t)or nil;local bm=best and fm(best.id);local cm=fm(e.hero.id)
 local how='same form re-powered'
 if best and best.id~=e.hero.id and bm and(not cm or bm>cm)and C.transform then local ok,r=pcall(C.transform,e,best.id,C.lastVt,false);if ok and r then how='transform -> '..tostring(best.id)end end
 if how=='same form re-powered'then local ok,er=pcall(C.setPower,e,e.hero.powerPct or 100);if not ok then how='re-power failed: '..tostring(er)end end
 toast('RAKIP YETISIYOR: '..tostring((how:find('transform',1,true)and best and best.title)or(e.hero.skin and e.hero.skin.title)or st.title),1,.6,.25,2.5)
 log(string.format('rise: player x%.4g (%s) -> rival power x%.4g -> x%.4g (x%g), %s',p,tostring(pn),old,t,st.x or M.MULT,how))
end
-- CLAUDE 2370 SHENRON_DROP: where the rival fell (its actor location) -> the drop spot
local function deadAt(e,pc)local L;pcall(function()L=e.actor:K2_GetActorLocation()end);if L and finite(L.X)and finite(L.Y)and finite(L.Z)then return{X=L.X,Y=L.Y,Z=L.Z,pc=pc,actor=e.actor}end end
-- pure: the player's health at / under the floor
function M.lost(hp,mx,k)hp,mx=tonumber(hp),tonumber(mx);return finite(hp)and finite(mx)and mx>0 and hp<=mx*(k or M.FLOOR)*1.000001 end
function M.tick(pc,pawn,owner,now)
 if Drop then local okD,eD=pcall(Drop.tick,pc,pawn,owner,now);if not okD and(M.dropErr or 0)<5 then M.dropErr=(M.dropErr or 0)+1;log('drop '..tostring(eD))end end -- CLAUDE 2370 SHENRON_DROP: dropped rewards (spawn / pickup)
 if not st then return end
 local core,C=comp();if not C then st=nil;return end
 local AI=package.loaded['goku_companion_ai']
 if st.phase=='spawn'then
  for _,e in ipairs(C.list()or{})do if e.shenron and not e.friend and not e.shenTaken then e.shenTaken=true;st.e=e;st.phase='fight';st.t0=now
   log(string.format('in the world: %s hp=%.4g dmg=%.4g (virtual %.4g / %.4g) x%.4g',tostring(e.hero.skin and e.hero.skin.title),e.hero.stats.health,e.hero.stats.damage,tonumber(e.hero.stats.vhealth)or 0,tonumber(e.hero.stats.vdamage)or 0,tonumber(e.hero.stats.mult)or 0));return end end
  if now-st.at>M.SPAWN_WAIT or now<st.at-5 then log('spawn not seen in '..M.SPAWN_WAIT..' s ('..tostring(core.state and core.state().message)..')');toast(st.tour and'TURNUVA yarida kaldi'or'GUCLU RAKIP gelemedi',1,.5,.4,5);st=nil end
  return
 end
 local e=st.e
 if st.phase=='end'then if now>=st.removeAt or now<st.removeAt-10 then if valid(e.actor)and not e.removed then remove(e,st.why)end;if AI then AI.shenLose=nil end
   if st.tour and st.why=='defeated'and st.tour.round<#M.TOUR then st.phase='wait';st.nextAt=(st.wonAt or now)+3 else st=nil end end;return end
 if st.phase=='wait'then -- job 1516: the next tournament rival
  if now<st.nextAt and now>=st.nextAt-10 then return end
  local T=st.tour;T.round=T.round+1;local r,why=spawnRival(M.TOUR[T.round],T.used,'tournament '..T.round..'/'..#M.TOUR)
  if not r then log('tournament next failed: '..tostring(why));toast('TURNUVA yarida kaldi',1,.5,.4,5);st=nil;return end
  T.used[r.fam]=true;toast('@big@TURNUVA: '..T.round..'/'..#M.TOUR,1,.85,.2,4)
  st={phase='spawn',at=now,fam=r.fam,id=r.id,title=r.title,target=r.target,pm=r.pm,x=M.TOUR[T.round],tour=T};return
 end
 if e.removed or not valid(e.actor)then log('gone (deleted / despawned) - no reward');toast('GUCLU RAKIP kayboldu',.9,.9,.9,4);if AI then AI.shenLose=nil end;st=nil;return end
 do local okR,eR=pcall(M.riseTick,e,C,owner,now);if not okR and(M.riseErr or 0)<5 then M.riseErr=(M.riseErr or 0)+1;log('rise '..tostring(eR))end end -- CLAUDE 2341 RIVAL_EQUAL
 -- the player at 1 %: hold there, the rival vanishes
 local hp,mx=tonumber(prop(owner,'HealthPlayer')),tonumber(prop(owner,'HealthMaximumPlayer'))
 if(AI and AI.shenLose)or M.lost(hp,mx)then
  if finite(mx)and mx>0 and finite(hp)and hp<mx*M.FLOOR then pcall(function()owner:SetPropertyValue('HealthPlayer',mx*M.FLOOR);owner:WidgetHealth()end)end
  log(string.format('player at 1 %% (%s) -> rival vanishes, no reward',tostring(AI and AI.shenLose or'health')))
  vanish(e);toast('@big@Bir dahaki sefere basarabilirsin!',1,.25,.2,5); -- Claude 2026-11-22 job 2184 (user): was 'Acinasi...'
 if st.tour then toast('TURNUVA bitti - odul yok',.9,.9,.9,5)end;st.phase='end';st.why='lose';st.removeAt=now+.6;return
 end
 -- rival defeated
 local rh;pcall(function()rh=C.realHp(e)end);rh=tonumber(rh)
 if(rh and rh<=0)or prop(e.actor,'dead?')==true then
  log(string.format('defeated after %.0f s',now-(st.t0 or now)))
  st.phase='end';st.why='defeated';st.wonAt=now
  if st.tour then -- job 1516
   if st.tour.round<#M.TOUR then toast('ZAFER! ('..st.tour.round..'/'..#M.TOUR..') Siradaki rakip geliyor...',.5,1,.5,3);st.removeAt=now+1;return end
   toast('@big@TURNUVA SAMPIYONU!',.5,1,.5,6);pcall(tourReward,owner,deadAt(e,pc));st.removeAt=now+M.REMOVE_AFTER;return -- CLAUDE 2370: the reward drops here
  end
  local okR,dropped=pcall(reward,owner,deadAt(e,pc),'rival') -- CLAUDE 2370 SHENRON_DROP: dropped at the rival, given at the pickup
  toast((okR and dropped==true)and'@big@ZAFER! Odul dustu - topla'or'@big@ZAFER! Odul dustu',.5,1,.5,5);st.removeAt=now+M.REMOVE_AFTER;return
 end
end
-- Claude 2026-11-15 job 1515: SENZU KESESI (senzu.txt line 1 = count) and KRISTAL YAGMURU (crystal_rain.txt = seconds left, counted
--  while the game runs; every rise of the game's crystal count is added once more; map change / load: the base is read again)
M.SENZU_FILE='Mods/GokuMod/senzu.txt';M.RAIN_FILE='Mods/GokuMod/crystal_rain.txt'
M.SENZU_MAX=3 -- Claude 2026-11-22 job 2320 SENZU_MAX3 (user 17:29: 've senzu'yu maks 3 yapalim'): the pouch holds at most 3 (goku_fun SENZU_MAX)
function M.addSenzu(n) -- job 2320: returns the new count (max 3) and how many were added (0 = the pouch was already full, file untouched)
 local h,nx=0,'0';pcall(function()local f=io.open(M.SENZU_FILE,'r');if f then h=tonumber(f:read('*l')or'')or 0;nx=f:read('*l')or'0';f:close()end end)
 local h0=math.max(0,math.floor(h));h=math.min(M.SENZU_MAX,h0+math.max(0,math.floor(tonumber(n)or 0)));local okW=false
 if h<=h0 then log('senzu +'..tostring(n)..': pouch full ('..h0..')');return math.min(h0,M.SENZU_MAX),0 end
 pcall(function()local f=io.open(M.SENZU_FILE,'w');if f then f:write(tostring(h)..'\n'..tostring(nx));f:close();okW=true end end)
 if not okW then return nil end;log('senzu +'..tostring(n)..' -> '..h..'/'..M.SENZU_MAX);return h,h-h0
end
-- 1584 crystal rain removed (job 1584): KRISTAL YAGMURU left the mod in job 1544 (no wish, no tick in goku_fun.lua). Nothing in GokuMod /
--  GokuKameMenu / GokuVisualPreview calls rainLoad / rainSave / M.rainLeft / M.rainGrant / M.rainTick, so the rain state and the x2
--  crystal counter are commented out (not deleted). crystal_rain.txt and the settings reset entry stay; the crystal economy is untouched.
-- 1584 crystal rain removed | local rain={left=nil,at=nil,last=nil,saveAt=0,readAt=0}
-- 1584 crystal rain removed | local function rainLoad()if rain.left~=nil then return end;local v;pcall(function()local f=io.open(M.RAIN_FILE,'r');if f then v=tonumber((f:read('*l')or''):match('[%d%.]+'));f:close()end end);rain.left=(v and v>0)and v or 0 end
-- 1584 crystal rain removed | local function rainSave()pcall(function()local f=io.open(M.RAIN_FILE,'w');if f then f:write(string.format('%.0f',math.max(0,rain.left or 0)));f:close()end end)end
-- 1584 crystal rain removed | function M.rainLeft()rainLoad();return rain.left end
-- 1584 crystal rain removed | function M.rainGrant(sec)rainLoad();rain.left=rain.left+(tonumber(sec)or 0);rain.at=os.clock();rainSave();log(string.format('crystal rain %.0f s left',rain.left));return rain.left end
-- 1584 crystal rain removed | function M.rainTick(now)
-- 1584 crystal rain removed |  rainLoad();if rain.left<=0 then rain.at=nil;return end
-- 1584 crystal rain removed |  local dt=rain.at and now-rain.at or 0;if dt<0 or dt>2 then dt=0 end;rain.at=now;rain.left=rain.left-dt
-- 1584 crystal rain removed |  if rain.left<=0 then rain.left=0;rainSave();rain.last=nil;toast('KRISTAL YAGMURU bitti',.5,.8,1,5);log('crystal rain over');return end
-- 1584 crystal rain removed |  if now>=rain.saveAt or now<rain.saveAt-60 then rain.saveAt=now+10;rainSave()end
-- 1584 crystal rain removed |  if now<rain.readAt and now>=rain.readAt-5 then return end;rain.readAt=now+1
-- 1584 crystal rain removed |  local okC,Cr=pcall(require,'goku_crystals');if not(okC and Cr.read)then return end
-- 1584 crystal rain removed |  local n=Cr.read();if not n then return end
-- 1584 crystal rain removed |  if rain.last and n>rain.last then local d=n-rain.last;local ok,nn=Cr.add(d)
-- 1584 crystal rain removed |   if ok then rain.last=nn;toast('KRISTAL YAGMURU: +'..d..' kristal daha (x2)',.5,.8,1,3);log('crystal rain +'..d..' -> '..tostring(nn))else rain.last=n end
-- 1584 crystal rain removed |  else rain.last=n end
-- 1584 crystal rain removed | end
-- Claude 2026-11-15 job 1516 EJDERHA AVI: the game's dragon NPC (debug spawn catalogue id Dragon_Character_Child, the enemy dragon;
--  DragonArctic_Character_Child1 as a fallback) spawned through the same native spawner, enemy team, ~60 m in front of the player. After
--  the game / NPC_POWER have set it up (2 s) its health fields are raised to 5 x the player's max health in the strongest unlocked form
--  (capped 3e38: a native NPC has float health; NPC_POWER's difficulty damage stays as for every NPC). Marked: a toast with distance /
--  direction (every 20 s) and a red dot on the dragon ball radar (D line). Killed -> crystals = 25 % of the lock level of the current
--  hero's next locked form (the form unlock 'price' is a level, there is no crystal price table), min 125 / max 5000; nothing locked ->
--  125 (= 25 % of the 500-crystal costume price). Added straight to the crystal count (no item drop the mod can use). Map change -> gone.
M.DRAGON_IDS={'Dragon_Character_Child','DragonArctic_Character_Child1'};M.DRAGON_X=5;M.DRAGON_DIST='60'
M.HEALTH_FIELDS={'Health','HealthMax','HealthMaximum','MaxHealth','HealthAI','HealthMaximumAI'}
local dragon
function M.dragonActive()return dragon~=nil end
-- pure: crystals for the dragon (next locked form level)
function M.dragonCrystals(level)level=tonumber(level);if not(level and level>0)then return 125 end;return math.max(125,math.min(5000,math.floor(level*.25+.5)))end
-- pure: direction word of a target relative to the facing yaw (degrees)
function M.dirWord(px,py,yaw,tx,ty)
 local a=math.deg(math.atan(ty-py,tx-px))-(yaw or 0);a=(a+540)%360-180
 if math.abs(a)<=45 then return'onunde'elseif math.abs(a)>=135 then return'arkanda'elseif a>0 then return'saginda'else return'solunda'end
end
function M.dragonHunt(pc,pawn,owner)
 if st or dragon then return false,'zaten var'end
 local core=comp();if not(core and core.configure)then return false,'spawn sistemi hazir degil'end
 -- Claude 2026-11-15 job 1520 (audit #3): one-shot spawn with its own config (onceWith); the first dragon class the spawner knows is used
 local id,lastE;for _,x in ipairs(M.DRAGON_IDS)do local spec={id=x,count='1',interval='5',distance=M.DRAGON_DIST,limit='200'}
  local ok,e=pcall(function()if core.onceWith then core.onceWith(spec,'enemy')else core.configure(spec);core.setTeam('enemy');core.once()end end);if ok then id=x;break end;lastE=e end
 if not id then if lastE then log('dragon hunt: '..tostring(lastE))end;return false,'ejderha sinifi yok'end
 dragon={phase='spawn',at=os.clock(),id=id}
 log('dragon hunt: '..id..' queued')
 return true,id
end
function M.liveLines()
 local out={};if dragon and dragon.actor and valid(dragon.actor)then local ok,L=pcall(function()return dragon.actor:K2_GetActorLocation()end);if ok and L then out[#out+1]=string.format('D %.0f %.0f %.0f',L.X,L.Y,L.Z)end end
 if st and st.e and valid(st.e.actor)then local ok,L=pcall(function()return st.e.actor:K2_GetActorLocation()end);if ok and L then out[#out+1]=string.format('D %.0f %.0f %.0f',L.X,L.Y,L.Z)end end
 if Drop and Drop.liveLines then local ok,t=pcall(Drop.liveLines);if ok and type(t)=='table'then for _,l in ipairs(t)do out[#out+1]=l end end end -- CLAUDE 2370: dropped rewards (radar R)
 return out
end
local function dragonHp(a)local h;for _,k in ipairs({'Health','HealthAI'})do local v=tonumber(prop(a,k));if v then h=v;break end end;return h end
function M.dragonTick(pc,pawn,owner,now)
 if not dragon then return end
 local core,C=comp();if not core then dragon=nil;return end
 if dragon.phase=='spawn'then
  for _,o in ipairs(core.owned and core.owned()or{})do local n;pcall(function()n=o.actor:GetFullName()end)
   if n and n:find(dragon.id,1,true)and not o.shenTaken then o.shenTaken=true;dragon.actor=o.actor;dragon.key=o.key;dragon.phase='scale';dragon.scaleAt=now+2;log('dragon in the world: '..n);break end end
  if dragon.phase=='spawn'and(now-dragon.at>M.SPAWN_WAIT or now<dragon.at-5)then log('dragon spawn not seen ('..tostring(core.state and core.state().message)..')');toast('EJDERHA gelemedi',1,.5,.4,5);dragon=nil end
  return
 end
 local a=dragon.actor
 if not valid(a)then
  if not(dragon.phase=='hunt'and dragon.wasDead)then log('dragon gone - no reward');toast('EJDERHA kayboldu',.9,.9,.9,4);dragon=nil;return end
  dragon.goneDead=true -- Claude 2026-11-15 job 1520 (audit #7): killed (<= 2 % health seen) and removed between two ticks -> still the reward
 end
 if dragon.phase=='scale'then
  if now<dragon.scaleAt and now>=dragon.scaleAt-10 then return end
  local mx=tonumber(prop(owner,'HealthMaximumPlayer'))or 1;local pm=1;local cm=1
  pcall(function()pm=tonumber((C.playerMaxMult()))or 1;cm=tonumber((C.playerCurMult()))or 1 end)
  local target=math.min(3e38,M.DRAGON_X*mx*math.max(1,pm/math.max(1e-300,cm)))
  for _,k in ipairs(M.HEALTH_FIELDS)do local v=tonumber(prop(a,k));if v and v>0 then pcall(function()a:SetPropertyValue(k,target)end)end end
  dragon.max=target;dragon.phase='hunt';dragon.markAt=now
  log(string.format('dragon health %.4g = %d x player max %.4g x (strongest x%.4g / current x%.4g)',target,M.DRAGON_X,mx,pm,cm))
 end
 if now>=(dragon.markAt or 0)then dragon.markAt=now+20
  pcall(function()local P=pawn:K2_GetActorLocation();local L=a:K2_GetActorLocation();local yaw=0;pcall(function()yaw=pc:GetControlRotation().Yaw end)
   local d=math.sqrt((L.X-P.X)^2+(L.Y-P.Y)^2)/100;toast(string.format('EJDERHA: %.0f m %s',d,M.dirWord(P.X,P.Y,yaw,L.X,L.Y)),1,.4,.2,4)end)
 end
 local h=dragonHp(a);if h and dragon.max and h<=dragon.max*.02 then dragon.wasDead=true end -- Claude 2026-11-15 job 1520 (audit #7): wasDead was never set
 if(h and h<=0)or dragon.goneDead or prop(a,'dead?')==true then
  local lvl;if ctx.nextLevel then pcall(function()lvl=ctx.nextLevel()end)end
  local n=M.dragonCrystals(lvl);local okC,Cr=pcall(require,'goku_crystals');local ok=okC and Cr.add and Cr.add(n)
  toast('@big@EJDERHA AVLANDI!',.5,1,.5,5);toast(ok and('ODUL: +'..n..' kristal (dogrudan eklendi)')or'ODUL verilemedi (log)',1,.85,.2,7)
  log(string.format('dragon killed -> %d crystals (next lock level %s)%s',n,tostring(lvl),ok and''or' (add failed)'));dragon=nil
 end
end
function M.setFx(f)if Drop and Drop.setFx then return Drop.setFx(f)end end -- CLAUDE 2370: the senzu / dragon ball engine helpers of goku_fun
function M.start(c)
 ctx=c or{};M.loadBonus()
 if Drop then local okS,eS=pcall(Drop.start,{log=ctx.log,toast=ctx.toast,buffer=buffer,grantPower=M.grantPower,dirWord=M.dirWord});if not okS then log('drop start '..tostring(eS))end end -- CLAUDE 2370
-- 1584 crystal rain removed | local okT,T=pcall(require,'goku_travel_guard');if okT and T.listen then T.listen(function()rain.last=nil;dragon=nil;if st then st=nil;local AI=package.loaded['goku_companion_ai'];if AI then AI.shenLose=nil end end end)end
 local okT,T=pcall(require,'goku_travel_guard');if okT and T.listen then T.listen(function()dragon=nil;if st then st=nil;local AI=package.loaded['goku_companion_ai'];if AI then AI.shenLose=nil end end end)end -- 1584 crystal rain removed: rain.last reset dropped (rain state commented out)
 log(string.format('ready (power bonus x%.4g)',_G.GokuShenronPower or 1))
 return M
end
return M
