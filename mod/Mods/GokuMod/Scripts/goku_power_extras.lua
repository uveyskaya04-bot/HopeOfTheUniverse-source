-- Claude 2026-11-05 job 860 POWER_EXTRAS (user 14:11 "not ettiğim fikirleri kur"), GokuMod player only. main.lua calls M.tick() from its
-- 200 ms equipment watch and multiplies M.damage into the damage stats, M.playRate into PlayRate (both re-applied only when they move >= 2 %).
--  PASSIVES   every hero (Broly / Vegeta Ultra Ego stay in goku_form_passives):
--             Goku / Black UI line  successful dodge -> +15..35 % damage for 5 s (Mods/GokuVisualPreview/instinct_stats.txt success counter)
--             Gohan Beast           attack speed (PlayRate) +0..50 % as health falls
--             Trunks (all forms)    crit chance 5 % + 1 % per form rank (max 25 %), x2 on the hit, only within 6 m of the lock-on target
--             Gogeta / Vegito       +10 % power per minute fused (max +100 %)
--             every other form      Saiyan pride +1 % damage per form rank (max 20 %)
--  KAIOKEN    job 1032 (user 19:55): key T (G is the game's own key; 1030 had G, before that Shift+F7), only in Goku Base and the SSJ Blue forms (SSB..SSB4); any other form turns
--             it off. Job 1031 (user 19:28): tiers x1..x20 one step at a time: holding G adds +1 every 0.3 s (x20 after ~6 s), release
--             keeps the tier, a short tap turns it off (or on at x1). Damage x tier, drains 0.1 % + 0.1 % x tier of max health per second
--             (x20 = 2.1 %/s), never below 25 %; aura ScaleAura 1.5 (x1) .. 15 (x20); the camera pulls back with the tier (GokuKameMenu
--             goku_camera_distance reads kaioken_state.txt); while draining Mods/GokuMod/zenkai_block.txt = "1 <unix until>" and _G.GokuZenkaiBlockUntil (Zenkai ignores it).
--             The red aura lives in GokuVisualPreview (goku_kaioken_aura.lua) and reads Mods/GokuMod/kaioken_state.txt "<tier> <scale>".
--  ENEMY_FORM SHELVED (user 16:16 "rafa kaldir", job 861): default OFF and not part of the GUC SISTEMLERI switch; it runs only when
--             Mods/GokuMod/fun_enemyform.txt says "on". A strong lock-on enemy (boss or >= 30 % of our power) below 40 % health
--             then transforms once: damage x3, flash, toast.
--  SHOCKWAVE  on form end (to a weaker form) and on Zenkai: enemies within 20 m are launched away.
--  DAY_NIGHT  Ultra Dynamic Sky time of day: night +10 % damage; every 3rd night is a full moon (Mods/GokuMod/full_moon.txt 1/0 for Oozaru).
--  STATS      Mods/GokuMod/passive_live.txt for the AYARLAR > ISTATISTIK tab.
--  OFF        Mods/GokuMod/fun_<passives|kaioken|shockwave|daynight>.txt containing "off" (enemyform: opt-in, see above).
--  Majin mode was removed completely by job 861 (user 16:16 "kaldir").
local M={damage=1,playRate=1,kaioken=0}
local function valid(o)if type(o)~='userdata'and type(o)~='table'then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local function name(o)return valid(o)and o:GetFullName()or''end
local function line(path)local f=io.open(path,'r');if not f then return nil end;local v=f:read('*l');f:close();return v end
local function write(path,text)pcall(function()local f=io.open(path,'w');if f then f:write(text);f:close()end end)end
local log=function(s)print('[GokuMod] '..s..'\n')end
local offCache,offAt={},0
local function on(key)
 if os.clock()>=offAt then offAt=os.clock()+5;offCache={}end
 if offCache[key]==nil then offCache[key]=((line('Mods/GokuMod/fun_'..key..'.txt')or''):lower():match('off')==nil)end
 return offCache[key]
end
M.on=on
-- job 861: enemy transformation is shelved -> opt-in only (file must say "on")
local function optIn(key)
 if os.clock()>=offAt then offAt=os.clock()+5;offCache={}end
 local k='+'..key
 if offCache[k]==nil then offCache[k]=((line('Mods/GokuMod/fun_'..key..'.txt')or''):lower():match('^%s*on')~=nil)end
 return offCache[k]
end
M.optIn=optIn
-- job 1033 (user 20:06 toast spam): "Pasif: ..." lines share one in-place slot; the generic Saiyan pride and the fusion line only show
-- when the passive TYPE changes (numbers ignored); at most one passive toast per 2 s (a newer one waits in the same slot).
local ptoast={type=nil,at=-10}
function M.passiveType(text)return(tostring(text or''):gsub('[%d%%%+%-%.]+',''):gsub('%s+',' '))end
local function rawToast(text,rgb,sec)pcall(function()local t=io.open('Mods/GokuKameMenu/toast.txt','a');if t then t:write(text..'|'..(rgb or'1,1,1')..'|'..tostring(sec or 3)..'\n');t:close()end end)end
local function toast(text,rgb,sec)
 if type(text)=='string'and text:find('^Pasif:')then
  local ty=M.passiveType(text);local now=os.clock()
  local generic=text:find('Saiyan gururu',1,true)or text:find('Fuzyon suresi',1,true)
  if generic and ty==ptoast.type then return end
  if ty==ptoast.type and now-ptoast.at<2 then return end
  ptoast.type=ty;ptoast.at=now;return rawToast('@passive@'..text,rgb,sec)
 end
 if type(text)=='string'and(text:find('^KAIOKEN')or text:find('^Kaioken'))then return rawToast('@kaioken@'..text,rgb,sec)end
 return rawToast(text,rgb,sec)
end
M.toast=toast
-- Claude 2026-11-07 job 1397 HERO_PASSIVES2: goku_hero_core (new hero passives of jobs 1397-1399) is driven from this file's hooks
function M.hero()if M._hc==nil then local ok,c=pcall(require,'goku_hero_core');M._hc=ok and type(c)=='table'and c or false;if not ok then log('HERO_PASSIVE core: '..tostring(c))end end;return M._hc or nil end

-- ranks: position of a form inside its family by multiplier (Base = 0)
local rank,famOf={},{}
M.UI_LINE={UI=.15,MUI=.20,MUI2=.25,MUI3=.30,UltraDivine=.35,BlackUI=.15,BlackMUI=.20,BlackMUI2=.25,BlackMUI3=.30}
M.BEAST={VegetaGohanBeast=true}
function M.init(forms,familyOf)
 local by,idx={},{} -- job 1332: equal multipliers keep the data order (stable ranks, like goku_form_passives job 1105)
 for i,r in ipairs(forms or{})do local ok,f=pcall(familyOf,r.name);f=ok and f or'Goku';famOf[r.name]=f;idx[r]=i;if tonumber(r.multiplier)and r.multiplier>1 and not r.disabled then by[f]=by[f]or{};table.insert(by[f],r)end end
 for _,rows in pairs(by)do table.sort(rows,function(a,b)if a.multiplier~=b.multiplier then return a.multiplier<b.multiplier end return idx[a]<idx[b]end);for i,r in ipairs(rows)do rank[r.name]=i end end
end
function M.family(n)return famOf[n]or'Goku'end
function M.rank(n)return rank[n]or 0 end

-- pure passive maths (unit tested)
-- job 1106 (user 21:31): Saiyan pride shelved (rafa kaldirildi). Back on only if Mods/GokuMod/fun_pride.txt starts with "on".
local prideOn,prideAt=false,-1
local function prideEnabled()local t=os.clock();if t-prideAt>2 then prideAt=t;prideOn=false;local f=io.open('Mods/GokuMod/fun_pride.txt','r');if f then local l=f:read('*l')or'';f:close();prideOn=l:lower():match('^%s*on')~=nil end end;return prideOn end
function M.pride(n)if not prideEnabled()then return 0 end return math.min(.20,.01*(rank[n]or 0))end
function M.critChance(n)return math.min(.25,.05+.01*(rank[n]or 0))end
function M.fusionFactor(minutes)return 1+math.min(1,.10*math.max(0,minutes or 0))end
function M.beastRate(hp,mx)if not finite(hp)or not finite(mx)or mx<=0 then return 1 end;return 1+.5*math.max(0,math.min(1,1-hp/mx))end
M.KAIOKEN_MAX=20;M.DRAIN_FLOOR=.25
function M.drainRate(tier)tier=tonumber(tier)or 0;if tier<=0 then return nil end;return .001+.001*math.min(M.KAIOKEN_MAX,tier)end
function M.nextKaioken(t)if t>=M.KAIOKEN_MAX then return 0 end;return t+1 end
function M.drained(hp,mx,tier,dt)
 local r=M.drainRate(tier);if not r or not finite(hp)or not finite(mx)or mx<=0 then return hp end
 local floor=mx*M.DRAIN_FLOOR;if hp<=floor then return hp end
 return math.max(floor,hp-mx*r*dt)
end
function M.isNight(tod,dawn,dusk)
 if not finite(tod)then return false end
 dawn=finite(dawn)and dawn or 600;dusk=finite(dusk)and dusk or 1800
 if dawn<=24 then dawn=dawn*100 end;if dusk<=24 then dusk=dusk*100 end
 if tod<=24 and dawn>24 then tod=tod*100 end
 return tod<dawn or tod>=dusk
end

local S={uiUntil=0,dodges=nil,dodgeAt=0,fuseStart=nil,crit=nil,kaiAt=nil,enemyAt=0,transformed={},sky=nil,skyAt=0,night=false,
 nights=0,moon=false,zenkai=nil,zenAt=0,liveAt=0,liveLast=nil,form=nil}
M.state=S
M.SKY_BACKOFF_MAX=120 -- CLAUDE 1840 SKY_SCAN: longest wait between two sky scans of a world without an Ultra Dynamic Sky

local function playerPawn(pc)local p=prop(pc,'AcknowledgedPawn');if not valid(p)then pcall(function()p=pc:K2_GetPawn()end)end;return valid(p)and p or nil end
local function health(a)for _,k in ipairs({'Health','HealthAI','Health64'})do local v=prop(a,k);if finite(v)then return v,k end end end
local function maxHealth(a)for _,k in ipairs({'HealthMax','HealthMaximumAI','HealthMaximum','MaxHealth','HealthMax64'})do local v=prop(a,k);if finite(v)and v>0 then return v end end end
local function setHealth(a,k,v)if k=='Health64'and math.type then v=math.floor(v)end;pcall(function()a:SetPropertyValue(k,v)end)end
local function dist2(a,b)return(a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2 end
local function tagged(a,t)local ok,v=pcall(function()return a:ActorHasTag(FName(t))end);return ok and v==true end
local function flash(pc,at,scale)
 pcall(function()
  local fx=StaticFindObject('/Game/SpatialCracks/Niagara/StarrySky/NS_Fx_Galaxy04.NS_Fx_Galaxy04');local nl=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')
  if valid(fx)and valid(nl)then nl:SpawnSystemAtLocation(pc,fx,at,{Pitch=0,Yaw=0,Roll=0},{X=scale,Y=scale,Z=scale},true,true,0,false)end
 end)
end
local leftWorlds,curWorld={},nil -- job 2187 TARGET_SUBLEVEL: worlds the player has LEFT; an actor of any other UWorld counts as this map
--  (UE4SS GetWorld walks the outer chain: an NPC placed in a streamed sub-level returns the sub-level UWorld, e.g. SublevelForest/Dragon_Den)
local function okWorld(a,w)if curWorld~=w then if curWorld then leftWorlds[curWorld]=true end;leftWorlds[w]=nil;curWorld=w end
 local ok,n=pcall(function()return a:GetWorld():GetFullName()end);if not ok or type(n)~='string'then return false end;return n==w or not leftWorlds[n]end
local function enemies(pawn,radius)
 local out,o=({}),pawn:K2_GetActorLocation();local w=name(pawn:GetWorld());local me=name(pawn)
 for _,class in ipairs({'Dajir_Character_C','ALS_BaseCharacter_C','Insect_Character_C'})do
  for _,a in ipairs(FindAllOf(class)or{})do
   if #out>=64 then return out end
   if valid(a)and name(a)~=me and not tagged(a,'GokuCompanion')and not tagged(a,'GokuDummy')and okWorld(a,w)then -- job 2187 TARGET_SUBLEVEL (was name(a:GetWorld())==w)
    local okp,pc=pcall(function()return a:IsPlayerControlled()end)
    local h=health(a)
    if not(okp and pc)and h and h>0 then local p=a:K2_GetActorLocation();if dist2(p,o)<=radius*radius then out[#out+1]=a end end
   end
  end
 end
 return out
end

function M.shockwave(pc,why)
 if not optIn('shockwave')then return end -- job 1120 (user 21:53): shelved, runs only if fun_shockwave.txt starts with "on"
 local pawn=playerPawn(pc);if not pawn then return end
 local o=pawn:K2_GetActorLocation();local n=0
 for _,a in ipairs(enemies(pawn,2000))do
  local p=a:K2_GetActorLocation();local dx,dy=p.X-o.X,p.Y-o.Y;local l=math.sqrt(dx*dx+dy*dy);if l<1 then dx,dy,l=1,0,1 end
  if pcall(function()a:LaunchCharacter({X=dx/l*3500,Y=dy/l*3500,Z=900},true,true)end)then n=n+1 end
 end
 flash(pc,o,1.5);toast('KI SOK DALGASI!','.6,.9,1',2);log('SHOCKWAVE '..why..' pushed '..n)
end

-- called by main.lua on every form change (not on refresh): shockwave when the new form is weaker
function M.formChanged(pc,from,to,fromMul,toMul)
 S.form=to
 do local HC=M.hero();if HC then pcall(HC.formChanged,from,to)end end -- job 1397 HERO_PASSIVES2
 if from and to and from~=to and tonumber(fromMul)and tonumber(toMul)and toMul<fromMul and fromMul>1 then pcall(M.shockwave,pc,'form end '..tostring(from))end
 local f=M.family(to);if f=='Gogeta'or f=='Vegito'then if not S.fuseStart or(M.family(from or'')~=f)then S.fuseStart=os.clock()end else S.fuseStart=nil end
end

-- job 1030: Kaioken only in Goku Base + the SSJ Blue forms
M.KAIOKEN_FORMS={Base=true,SSB=true,SSB2=true,SSB3=true,SSB4=true}
M.TAP=.25;M.STEP=.3;M.SCALE_MIN=1.5;M.SCALE_MAX=15
function M.kaiokenAllowed(n)return M.KAIOKEN_FORMS[n or S.form or'']==true end
-- job 1031: tier after holding for t seconds: +1 at TAP, then +1 every STEP, capped at x20
function M.holdTier(t,start)
 start=start or 0;if t<M.TAP then return start end
 return math.min(M.KAIOKEN_MAX,start+1+math.floor((t-M.TAP)/M.STEP+1e-9))
end
-- aura size per tier: 1.5 at x1 .. 15 at x20 (slightly eased)
function M.tierScale(t)
 if not t or t<=0 then return 0 end
 local f=(math.min(M.KAIOKEN_MAX,t)-1)/(M.KAIOKEN_MAX-1)
 return M.SCALE_MIN+(M.SCALE_MAX-M.SCALE_MIN)*f^.9
end
local kaiState={last=nil,at=0}
local function kaiWrite()
 local s=string.format('%d %.2f',M.kaioken,M.tierScale(M.kaioken))
 if s~=kaiState.last then kaiState.last=s;write('Mods/GokuMod/kaioken_state.txt',s)end
end
M.kaiWrite=kaiWrite
local function setKaioken(t,why)
 if t==M.kaioken then return end
 M.kaioken=t;S.kaiAt=os.clock()
 if t>0 then toast('KAIOKEN x'..t,'1,.15,.1',1.2)else toast(why or'Kaioken birakildi','1,.6,.6',2);write('Mods/GokuMod/zenkai_block.txt','0');_G.GokuZenkaiBlockUntil=nil end
 log('KAIOKEN x'..t..(why and(' ('..why..')')or''))
end
M.setKaioken=setKaioken
function M.cycleKaioken()
 if not optIn('kaioken')then toast('KAIOKEN kapali (fun_kaioken.txt)','1,.5,.5',2);return end
 M.kaioken=M.nextKaioken(M.kaioken);S.kaiAt=os.clock()
 if M.kaioken>0 then toast('KAIOKEN x'..M.kaioken..'!','1,.15,.1',2)else toast('Kaioken birakildi','1,.6,.6',2);write('Mods/GokuMod/zenkai_block.txt','0');_G.GokuZenkaiBlockUntil=nil end
 log('KAIOKEN x'..M.kaioken)
end

-- describes the current passive for the toast / stats tab
function M.describe(n)
 local f=M.family(n)
 do local okG,FPg=pcall(require,'goku_form_passives') -- job 1395 GOKU_PASSIVE: flat 20 % UI dodge + speed ladder (Goku family)
  if okG and type(FPg)=='table'and FPg.isGoku and FPg.isGoku(n)then
   local parts={}
   if M.UI_LINE[n]then parts[#parts+1]=string.format('Kacis sonrasi 5 sn +%d%% hasar',math.floor(M.UI_LINE[n]*100+.5))end
   local d=FPg.gokuDodge(n);if d>0 then parts[#parts+1]=string.format('%%%d UI kacisi',math.floor(d*100+.5))end
   parts[#parts+1]=string.format('Hiz +%%%d (form basina +%%3)',math.floor((FPg.speedBonus(n)or 0)*100+.5))
   local p=M.pride(n);if p>0 then parts[#parts+1]=string.format('Saiyan gururu +%d%% hasar',math.floor(p*100+.5))end
   return table.concat(parts,' | ')
  end
 end
 if M.UI_LINE[n]then return string.format('Kacis sonrasi 5 sn +%d%% hasar',math.floor(M.UI_LINE[n]*100+.5))end
 if M.BEAST[n]then return'Can azaldikca saldiri hizi (max +50%)'end
 if f=='Trunks'then return string.format('Kritik sans %%%d (x2 hasar, yakin dovus)',math.floor(M.critChance(n)*100+.5))end
 if f=='Gogeta'or f=='Vegito'then return'Fuzyon suresi gectikce +%10/dk guc (max +%100)'end
 if f=='Caulifla'then local ok,FP=pcall(require,'goku_form_passives');local b=ok and FP.speedBonus and FP.speedBonus(n)or 0;return string.format('Hiz +%%%d (form basina +%%5)',math.floor(b*100+.5))end -- job 1332 (user 17:55): Caulifla speed ladder
 if f=='Broly'or f=='Kale'or f=='Kefla'or n=='VegetaUltraEgo2'or n=='VegetaMasteredUltraEgo'then return nil end -- job 1332: Broly-type damage reduction
 local p=M.pride(n);if p>0 then return string.format('Saiyan gururu +%d%% hasar',math.floor(p*100+.5))end
end

-- job 1030/1032: T key, polled 20x a second (hold = grow). Returns nothing; writes the aura bridge file.
local hold={down=false,at=0,start=0}
-- job 1210 (user 22:46): Kaioken SHELVED (opt-in fun_kaioken.txt = on) and T now opens the form menu (form_radial). Kaioken no longer
-- owns a key: when opted in it listens only to the key named in Mods/GokuMod/kaioken_key.txt (UE key name, default none).
local kkey,kkeyAt=nil,-10
local function kaiKey()local t=os.clock();if t-kkeyAt>2 then kkeyAt=t;kkey=nil;local v=line('Mods/GokuMod/kaioken_key.txt');v=v and v:match('^%s*([%w_]+)');if v and v:upper()~='T'and v:lower()~='none'then kkey=v end end;return kkey end
function M.keyTick(pc,now)
 now=now or os.clock()
 local down=false
 if not optIn('kaioken')then hold.down=false;return end
 local kn=kaiKey();if not kn then hold.down=false;return end
 pcall(function()down=pc:IsInputKeyDown({KeyName=FName(kn)})==true end)
 if down then
  local ok,cam=pcall(function()return require('goku_travel_guard').cameraActive()end)
  if ok and cam then down=false end
  if down then pcall(function()if pc:IsInputKeyDown({KeyName=FName('LeftControl')})or pc:IsInputKeyDown({KeyName=FName('LeftAlt')})or pc:IsInputKeyDown({KeyName=FName('LeftShift')})then down=false end end)end
 end
 if down and not hold.down then
  hold.down=true;hold.at=now;hold.start=M.kaioken;hold.blocked=nil
  if not optIn('kaioken')then hold.blocked=true;toast('KAIOKEN kapali (ayarlar)','1,.5,.5',2)
  elseif not M.kaiokenAllowed()then hold.blocked=true;toast("Kaioken sadece Base ve SSJ Blue'da",'1,.5,.5',2)end
 elseif down and hold.down then
  if not hold.blocked then
   local t=now-hold.at
   if t>=M.TAP then
    local tier=M.holdTier(t,hold.start);if tier~=M.kaioken then setKaioken(tier);kaiWrite()end
   end
  end
 elseif not down and hold.down then
  hold.down=false
  if not hold.blocked and now-hold.at<M.TAP then
   if hold.start>0 then setKaioken(0)else setKaioken(1)end
  end
  kaiWrite()
 end
end

-- 200 ms tick from main.lua watchEquipment. Returns true when M.damage / M.playRate moved enough to re-apply the form.
function M.tick(actor,pc,n,hp,mx,ueFactor)
 local now=os.clock();if not valid(actor)or not valid(pc)then return false end
 local pawn=playerPawn(pc);local f=M.family(n);local pas=on('passives')
 S.form=n
 -- Goku / Black UI line: dodge successes
 if pas and M.UI_LINE[n]and now>=S.dodgeAt then S.dodgeAt=now+.5
  local s=tonumber(((line('Mods/GokuVisualPreview/instinct_stats.txt')or''):match('^(%d+)')))
  if s and S.dodges and s>S.dodges then S.uiUntil=now+5;toast(string.format('KACIS! +%d%% hasar 5 sn',math.floor(M.UI_LINE[n]*100+.5)),'.7,.9,1',1.5)end
  if s then S.dodges=s end
 end
 -- Trunks crit on the lock-on target
 if pas and f=='Trunks'and pawn then pcall(function()
  local t=prop(actor,'LockONActor');if not valid(t)then t=prop(pawn,'LockONActor')end
  if not valid(t)then S.crit=nil;return end
  local h,k=health(t);if not h then S.crit=nil;return end
  local key=name(t)
  if S.crit and S.crit.key==key and h<S.crit.h and h>0 and dist2(t:K2_GetActorLocation(),pawn:K2_GetActorLocation())<=600*600 and (math.random()<M.critChance(n)or(M.hero()and M.hero().forceCrit and M.hero().forceCrit(t,n)))then -- job 1398 KILIC KOMBOSU forced crit
  
   local d=S.crit.h-h;local x=d;local HC=M.hero();if HC then local okX,v=pcall(HC.critExtra,t,d,n);if okX and finite(v)and v>x then x=v end end;local nh=math.max(1,h-x);setHealth(t,k,nh);h=nh -- job 1397 KILIC USTASI
   if now>=(S.critToast or 0)then S.critToast=now+1;toast('KRITIK! x2','1,.85,.2',1)end
  end
  S.crit={key=key,h=h}
 end)end
 -- Kaioken drain (never below 25 %, Zenkai blocked while active)
 if M.kaioken>0 then
  if not optIn('kaioken')then setKaioken(0,'Kaioken kapandi (ayarlar)');kaiWrite()
  elseif not M.kaiokenAllowed(n)then setKaioken(0,'Kaioken bitti: bu formda kullanilamaz');kaiWrite() else
   local dt=math.min(1,now-(S.kaiAt or now));S.kaiAt=now
   if finite(hp)and finite(mx)and mx>0 then local nh=M.drained(hp,mx,M.kaioken,dt);if nh<hp then pcall(function()actor:SetPropertyValue('HealthPlayer',nh);actor:WidgetHealth()end)end end
   _G.GokuZenkaiBlockUntil=now+3
   if now>=(S.blockAt or 0)then S.blockAt=now+1;write('Mods/GokuMod/zenkai_block.txt','1 '..tostring(os.time()+3))end
  end
 end
 -- strong enemy transforms once below 40 % (SHELVED job 861: opt-in only, fun_enemyform.txt = on)
 if pawn and now>=S.enemyAt and optIn('enemyform')then S.enemyAt=now+.5;pcall(function()
  local t=prop(actor,'LockONActor');if not valid(t)then t=prop(pawn,'LockONActor')end;if not valid(t)then return end
  local key=name(t);if S.transformed[key]or tagged(t,'GokuEnemyTransformed')then return end
  local h=health(t);local m=maxHealth(t);if not h or not m or h<=0 or h>=m*.40 then return end
  local okb,boss=pcall(function()return require('goku_npc_power').isBoss(t)end)
  local okr,ratio=pcall(function()return(require('goku_broly_opponent').ratio(actor,pc))end)
  if not(okb and boss)and not(okr and tonumber(ratio)and ratio>=.30)then return end
  S.transformed[key]=true;local n2=0
  for _,k in ipairs(require('goku_npc_power').DAMAGE or{})do local v=prop(t,k);if finite(v)and v>0 then pcall(function()t:SetPropertyValue(k,v*3)end);n2=n2+1 end end
  pcall(function()local tags={};local raw=prop(t,'Tags');if raw then raw:ForEach(function(_,v)local ok,i=pcall(function()return v:get()end);tags[#tags+1]=ok and i or v end)end;tags[#tags+1]=FName('GokuEnemyTransformed');t:SetPropertyValue('Tags',tags)end)
  flash(pc,t:K2_GetActorLocation(),1.2);toast('RAKIP DONUSUYOR! guc x3','1,.3,.2',3);log('ENEMY_FORM '..key..' fields='..n2)
 end)end
 -- Zenkai -> shockwave (zenkai.txt grew)
 if now>=S.zenAt then S.zenAt=now+1
  local z=tonumber(line('Mods/GokuMod/zenkai.txt')or'');if z then if S.zenkai and z>S.zenkai*1.0001 then pcall(M.shockwave,pc,'zenkai')end;S.zenkai=z end
 end
 -- day / night
 if now>=S.skyAt and on('daynight')then S.skyAt=now+5;pcall(function()
  -- CLAUDE 1840 SKY_SCAN (user 20.11 'oyun su an cok takiliyor normal mi?'; UE4SS.log 20.11 22:14:38-22:17:17 JapaneseCity_01: FACE_GAP
  --  150-280 ms every ~5.1 s, 'game thread did not run the Lua timer', no timed Lua callback over 100 ms): this check runs inside
  --  main.lua's 200 ms equipment watch (a direct ExecuteInGameThread, NOT timed by goku_travel_guard / SLOW_LOOP) and, while the world
  --  has no Ultra Dynamic Sky, did a FindAllOf (walk over every UObject, bUseUObjectArrayCache=false) every 5 s + the 200 ms tick =
  --  the ~5.1 s period. Now a scan that finds no sky waits 10 -> 20 -> 40 -> 80 -> 120 s (SKY_BACKOFF_MAX) before the next one, reset
  --  on a map change; a found sky is used every 5 s as before (no scan). Each scan is timed: 'DAY_NIGHT sky scan N ms' (max 8 lines).
  if not valid(S.sky)then S.sky=nil
   if S.skyScanAt and now<S.skyScanAt and now>=S.skyScanAt-M.SKY_BACKOFF_MAX-5 then S.night=false;return end
   local t0=os.clock();local w=pawn and name(pawn:GetWorld());for _,o in ipairs(FindAllOf('Ultra_Dynamic_Sky_C')or{})do if valid(o)and not name(o):find('Default__',1,true)and(not w or name(o:GetWorld())==w)then S.sky=o;break end end
   local ms=(os.clock()-t0)*1000
   if S.sky then S.skyMiss=0;S.skyScanAt=nil else S.skyMiss=(S.skyMiss or 0)+1;S.skyScanAt=now+math.min(M.SKY_BACKOFF_MAX,5*2^S.skyMiss)end
   if(S.skyLogs or 0)<8 then S.skyLogs=(S.skyLogs or 0)+1;log(string.format('DAY_NIGHT sky scan %.0f ms: %s (job 1840 SKY_SCAN; was a scan every 5 s)',ms,S.sky and'sky found, used every 5 s without a scan'or string.format('no Ultra Dynamic Sky in this world -> next scan in %.0f s',S.skyScanAt-now)))end
  end
  if not S.sky then S.night=false;return end
  local night=M.isNight(prop(S.sky,'Time of Day'),prop(S.sky,'Dawn Time'),prop(S.sky,'Dusk Time'))
  if night and not S.night then S.nights=S.nights+1;S.moon=(S.nights%3==0);write('Mods/GokuMod/full_moon.txt',S.moon and'1'or'0')
   toast(S.moon and'DOLUNAY! gece +%10 guc'or'GECE: +%10 guc',S.moon and'1,1,.7'or'.6,.7,1',3);log('DAY_NIGHT night '..S.nights..(S.moon and' full moon'or'')..' phase='..tostring(prop(S.sky,'Moon Phase')))
  elseif not night and S.night then S.moon=false;write('Mods/GokuMod/full_moon.txt','0')end
  S.night=night
 end)elseif not on('daynight')then S.night=false end
 do local HC=M.hero();if HC then local okT,eT=pcall(HC.tick,actor,pc,pawn,n,f,hp,mx,now,pas);if not okT and(S.hcErr or 0)<10 then S.hcErr=(S.hcErr or 0)+1;log('HERO_PASSIVE tick '..tostring(eT))end end end -- job 1397 HERO_PASSIVES2
 -- combined factors
 local d=1;local rate=1
 if pas then
  if M.UI_LINE[n]and now<S.uiUntil then d=d*(1+M.UI_LINE[n])end
  if M.BEAST[n]then rate=M.beastRate(hp,mx)end
  if(f=='Gogeta'or f=='Vegito')then if not S.fuseStart then S.fuseStart=now end;d=d*M.fusionFactor((now-S.fuseStart)/60)end
  if not M.UI_LINE[n]and not M.BEAST[n]and f~='Trunks'and f~='Gogeta'and f~='Vegito'and f~='Broly'and f~='Kale'and f~='Caulifla'and f~='Kefla'and n~='VegetaUltraEgo2'and n~='VegetaMasteredUltraEgo'then d=d*(1+M.pride(n))end
 end
 if pas then local HC=M.hero();if HC and HC.rate then local okR,x=pcall(HC.rate);if okR and finite(x)and x>0 then rate=rate*x end end end -- job 1398 hero passive attack speed
 if M.kaioken>0 then d=d*M.kaioken end
 if S.night then d=d*1.10 end
 if pas then local HC=M.hero();if HC then local okD,x=pcall(HC.damage);if okD and finite(x)and x>0 then d=d*x end end end -- job 1397 HERO_PASSIVES2 damage
 -- stats tab bridge (1 s)
 if now>=S.liveAt then S.liveAt=now+1
  local t={'PASIF: '..(M.describe(n)or((f=='Broly'or f=='Kale'or f=='Kefla')and'hasar azaltma (form tablosu)'or(n:find('UltraEgo')and'Ultra Ego'or'-')))..(_G.GokuCostumePassiveText and(' | KOSTUM: '.._G.GokuCostumePassiveText)or''), -- job 1190
   string.format('ULTRA EGO: x%.2f',ueFactor or 1),string.format('EK GUC: x%.3g%s%s',d,M.kaioken>0 and(' | Kaioken x'..M.kaioken)or'',S.night and(S.moon and' | Dolunay'or' | Gece')or''),
   string.format('SALDIRI HIZI: x%.2f',rate)}
  local s=table.concat(t,'\n');if s~=S.liveLast then S.liveLast=s;write('Mods/GokuMod/passive_live.txt',s)end
 end
 local big=math.abs(d-M.damage)>=M.damage*.02 or math.abs(rate-M.playRate)>=M.playRate*.02
 local small=(math.abs(d-M.damage)>M.damage*1e-6 or math.abs(rate-M.playRate)>M.playRate*1e-6)and now>=(S.smallAt or 0)
 local moved=big or small;if moved then S.smallAt=now+2 end
 if moved then M.damage=d;M.playRate=rate end
 do local HC=M.hero();if HC then local okY,y=pcall(HC.takeDirty);if okY and y then moved=true end end end -- job 1397: a per-stat factor (Kale) moved
 return moved
end

function M.keys()
 -- job 1030 (user 19:18): Kaioken moved from Shift+F7 to G; job 1032 (user 19:55): G belongs to the game -> T. Photo mode's T
 -- (form preview) only acts while photo mode is open and Kaioken ignores the key then (cameraActive).
 local UEH=require('UEHelpers')
 kaiWrite()
 -- CLAUDE 2441 SHELF_CLEAN (user 23.11 02:09 'kaldirdigimiz seyleri de kodlardan kaldir ki yuk olmasin'): Kaioken is shelved for good - the 50 ms Kaioken key loop is gone (it polled the
 --  PlayerController 20x a second for a key that is never set); kaioken_state.txt is still written once (tier 0) above.
 log('POWER_EXTRAS: Kaioken rafta (fun_kaioken.txt = on + kaioken_key.txt ile acilir); T = form menusu')
end
require('goku_travel_guard').listen(function()S.sky=nil;S.skyMiss=0;S.skyScanAt=nil;S.crit=nil;S.transformed={};hold.down=false;kaiState.last=nil end) -- CLAUDE 1840: + sky scan back-off reset
pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then S.zenkai=nil end end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot
return M
