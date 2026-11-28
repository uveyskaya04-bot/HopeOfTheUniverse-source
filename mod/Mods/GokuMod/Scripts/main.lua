pcall(function()require('goku_save_slot').install({role='writer',log=function(s)print('[GokuMod] '..s..'\n')end})end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: per-save progress (must stay the first line)
pcall(function()require('goku_save_slot_hooks').start()end) -- job 2181: the game's save / load calls bind the slot
pcall(require,'goku_lang') -- Claude 2026-11-07 job 1366 MOD_ENGLISH: TR/EN mod UI texts (goku_lang wraps FText; Mods/GokuMod/language.txt, AYARLAR > OYNANIS > HAZIR > DIL)
pcall(function()require('goku_log_throttle').install()end) -- Claude 2026-11-05 job 763 LOG_THROTTLE
local Travel=require('goku_travel_guard')
local ExecuteInGameThread=Travel.queue
local LoopAsync=Travel.loop
local UEHelpers = require("UEHelpers")
local NativeStack = require("native_power_stack")
local BrolyGrowth=require("goku_broly_growth")
local BrolyOpponent=require("goku_broly_opponent")
local PowerFraction=require("goku_power_fraction")

-- Bytecode: OriginalValueTransform -> 347889; UpdateBarrierPower -> 347613;
-- TransformMultipliers -> 347894; OriginalValues -> 371968.
-- All accesses below use reflected properties and direct Blueprint calls.
local Forms = {
    {name="Base", multiplier=1},
    {name="SSJ", multiplier=50},
    {name="SSJ2", multiplier=100},
    {name="SSJ3", multiplier=400},
    {name="SSJ4", multiplier=12000}, -- Claude 2026-10-24 14:17/14:20 user table
    {name="SSJ5", multiplier=1.92e14}, -- Claude 2026-10-24 14:21 user: x10
    {name="SSJ6", multiplier=1.92e18}, -- Claude 2026-10-24 14:21 user: x10
    {name="SSJ6Primal", multiplier=1.92e21}, -- Claude 2026-10-24 14:21 user: x10
    {name="SSJ7Hell", multiplier=1.92e23, title="SSJ7"}, -- Claude 2026-10-29 20:46 user: Goku SSJ7 = AF6 Primal body + Vegeta AF SSJ7 hair (internal name kept) -- Claude 2026-10-24 14:21 user: x10
    {name="SSG", multiplier=1000000},
    {name="SSB", multiplier=50000000}, -- Claude 2026-10-24 14:17/14:20 user table
    {name="SSB2", multiplier=100000000}, -- Claude 2026-10-24 14:17/14:20 user table
    {name="SSB3", multiplier=400000000}, -- Claude 2026-10-24 14:17/14:20 user table
    {name="SSB4", multiplier=12000000000, disabled=true, tierOnly=true}, -- Claude 2026-11-18 job 1534b (user 21:07 'ssjblue 4u cikar'): removed - not selectable (F1/T wheel card hidden + ring re-spaced, F8/F9, quick switch, Shenron order, companions); the row stays so indices and unlock tiers do not move -- Claude 2026-10-24 14:17/14:20 user table
    {name="UI", multiplier=5000000000},
    {name="MUI", multiplier=250000000000},
    {name="MUI2", multiplier=500000000000},
    {name="MUI3", multiplier=2000000000000},
    {name="UltraDivine", multiplier=5e23}, -- Claude 2026-10-24 14:17/14:20 user table
    {name="CCGoku", multiplier=3e38, tierMultiplier=1.92e32}, -- Claude 2026-11-12 job 1443 POWER_RESCALE (user 12.11): 1e137 -> 3e38 (game cap, margin to 3.4e38); tier unchanged -- -- Claude 2026-11-07 job 1395 POWER_REBALANCE (user 21:31): largest double-safe value (sqrt(DBL_MAX) / (base 3.85e12 x extras 3.0e4) ~ 1.15e137 -> 1e137); unlock tier stays at 1.92e32 -- was 1.92e32 (Claude 2026-10-24 14:17/14:20 user table)
    {name="GokuAFSSJ8", multiplier=1.92e25, title="SSJ8"}, -- Claude 2026-10-29 21:29 user: Goku AF SSJ8 (Vegeta AF SSJ8 hair) = SSJ7 x100
    {name="GokuAFSSJ10", multiplier=1.92e30, title="SSJ10"}, -- Claude 2026-10-29 21:29 user: Goku AF SSJ10; job 1413b: model = real Goku AF pack SSJ10 (was Vegeta AF SSJ10 hair)
    {name="GokuAFSSJ9", multiplier=9.6e26, title="SSJ9"}, -- Claude 2026-11-11 job 1413b GOKU_AF_REAL (coordinator task; user 21:04 "ssj9 ssj8'den 50 kat guclu olsun"): Goku AF SSJ9 = AF SSJ8 x50, real Goku AF pack model; unlock tier = the GokuAF rule (highest existing tier at or below)
    {name="GokuAFSSJ12", multiplier=4.8e33, title="SSJ12"}, -- Claude 2026-11-12 job 1443 POWER_RESCALE: 1e135 -> 4.8e33 (= AF SSJ10 1.92e30 x 2500) -- -- Claude 2026-11-11 job 1413c GOKU_SSJ12 (coordinator task; user 23:16 "SSJ12 multiplier = CC Goku / 100 = 1e135"): Goku SSJ12 (Goku & Vegeta Super Saiyan 12 Dragon Ball AF pack); unlock tier = the GokuAF rule (highest existing tier at or below)
    {name="GokuTBSSJ4", multiplier=5e+21, tierMultiplier=1.92e21, title="SSJ4 (TIME BREAKER)"} -- Claude 2026-11-12 job 1429b GOKU_TB_SSJ4 (coordinator task; user 11:45 "Ultra Divine'den 100 kat gucsuz"): Lenon Time Breaker Goku SSJ4 (staff and floating dragon balls removed, staff = melee TBStaff); multiplier = Ultra Divine 5e23 / 100; unlock tier = the GokuAF rule (tier power 1.92e21 = SSJ6Primal, highest existing tier at or below)
}
local BlackAssets=require('goku_black_assets')
local NormalForms={};for i,row in ipairs(Forms) do NormalForms[i]=row end
local normalFormCount=#NormalForms
local BlackForms=BlackAssets.forms
for _,row in ipairs(BlackForms) do Forms[#Forms+1]=row end
local FormUnlocks=require('goku_form_unlocks').new(Forms,UEHelpers,function(s)print('[GokuMod] '..s..'\n')end)
-- Claude 2026-11-03 17:34 (user): FUSION_LIMIT - until the CC Goku level is unlocked a fusion (Gogeta / Vegito) lasts 5 min, then
-- the player goes back to the character used before the fusion and fusions are on a 30 min cooldown (wall clock, survives restarts:
-- Mods/GokuMod/fusion_cooldown.txt). With CC Goku unlocked there is no limit and no cooldown.
local FusionLimit={file='Mods/GokuMod/fusion_cooldown.txt',LIMIT=300,COOLDOWN=1800,cooldownUntil=0}
do local fh=io.open(FusionLimit.file,'r');if fh then FusionLimit.cooldownUntil=tonumber(fh:read('*l'))or 0;fh:close()end end
local Potara={file='Mods/GokuMod/potara.txt'};do local fh=io.open(Potara.file,'r');Potara.on=fh~=nil and fh:read('*l')=='on';if fh then fh:close()end end -- job 920 POTARA: instant Vegito, no 5 min limit
local Broly=require('goku_broly_assets')
local Vegeta=require('goku_vegeta_assets')
local CostumeLock=require('goku_costume_lock') -- job 1170 costume locks (Shenron wish 4 unlocks)
local brolyFormStart=#Forms
for _,row in ipairs(Broly.forms)do Forms[#Forms+1]=row;FormUnlocks.required[row.name]=assert(Broly.unlocks[row.name]) end -- Broly-only tiers; existing Goku/Black tiers unchanged.
local vegetaFormStart=#Forms
-- Vegeta shares the nearest enabled Goku power tier; existing Goku thresholds unchanged.
local function vegetaLevel(row)
 if row.name:find('^VegetaMini')then return 0 end
 local best,distance=nil,math.huge
 for _,g in ipairs(NormalForms)do if not g.disabled or g.tierOnly then -- job 1534b: a removed Goku form still counts as a tier here (Vegeta unlock levels unchanged)
  local diff=math.abs(math.log((row.tierMultiplier or row.multiplier)/(g.tierMultiplier or g.multiplier))) -- job 1395: tiers from the pre-1395 power
  if diff<distance then best=g.name;distance=diff end
 end end
 return assert(FormUnlocks.required[best])
end
for _,row in ipairs(Vegeta.forms)do Forms[#Forms+1]=row;FormUnlocks.required[row.name]=vegetaLevel(row)end
-- Claude 2026-10-28 22:49 (user): Super Vegeta, GT, GT SSJ and Scouter removed; the four Mini forms are their own
-- F1 character "Mini Vegeta" (own F2 form wheel, shared Vegeta F3 costumes). Data files are untouched.
local vegetaRemoved={VegetaSuper=true,VegetaGT=true,VegetaGTSSJ=true,VegetaScouter=true,VegetaZEnd=true,VegetaZEndSSJ=true,VegetaMajin=true,VegetaBeast=true} -- Claude 2026-11-14 job 1482 BEAST_SHELF (user 'vegeta beast'i rafa kaldir'): SHELVED like Broly ULTRA LEGENDARY (1430b) - row disabled (card / T wheel / F menu / locks), data + assets kept; remove VegetaBeast here (and SHELVED_IDS in goku_photo_own_catalog) to bring it back -- 23:00 user: End of Z (Z END, Z END SSJ) and Majin removed too
local vegetaMini={VegetaMini=true,VegetaMiniSSJ=true,VegetaMiniSSJ2=true,VegetaMiniSSJ3=true}
for _,row in ipairs(Vegeta.forms)do if vegetaRemoved[row.name]then row.disabled=true end end
local FormPassives=(function()local ok,m=pcall(require,'goku_form_passives');if ok then pcall(m.init,Forms);return m end;print('[GokuMod] FORM_PASSIVES modul: '..tostring(m)..'\n')end)() -- job 850 Broly damage reduction / Ultra Ego power
local function familyOf(name)if vegetaMini[name]then return'MiniVegeta'end;if type(name)=='string'and name:find('^VegetaTrunks')then return'Trunks'end;if type(name)=='string'and name:find('^VegetaGohan')then return'Gohan'end;if type(name)=='string'and name:find('^VegetaGogeta')then return'Gogeta'end;if type(name)=='string'and name:find('^VegetaVegito')then return'Vegito'end;if type(name)=='string'and name:find('^VegetaKale')then return'Kale'end;if type(name)=='string'and name:find('^VegetaCaulifla')then return'Caulifla'end;if type(name)=='string'and name:find('^VegetaKefla')then return'Kefla'end;return Broly.family(name)end -- Claude 2026-10-29: Trunks family (VegetaTrunks* rows in the Vegeta data)
local CostumePassives=(function()local ok,m=pcall(require,'goku_costume_passives');if ok then return m end;print('[GokuMod] COSTUME_PASSIVES modul: '..tostring(m)..'\n')end)() -- job 1190 Goku costume passives
local PowerExtras=(function()local ok,m=pcall(require,'goku_power_extras');if ok then pcall(m.init,Forms,familyOf);pcall(m.keys);return m end;print('[GokuMod] POWER_EXTRAS modul: '..tostring(m)..'\n')end)() -- job 860 passives / Kaioken / Majin / enemy form / shockwave / day-night
-- Claude 2026-11-18 job 1539 FORM_MASTERY (goku_form_mastery, AYARLAR > OYNANIS > DOVUS 'FORM USTALIGI', test phase): Goku / Vegeta / Gohan
--  forms open by mastery (time in the previous form) instead of the orb capacity, with per-level multipliers and ki drain; rows are
--  switched in place (same single place as job 1538 FUSION_BASE). KAPALI = the old behaviour. No new main-chunk local (200 limit).
do local okM,FM=pcall(require,'goku_form_mastery')
 if okM then local okI,eI=pcall(FM.init,{forms=Forms,familyOf=familyOf,unlocks=FormUnlocks,vegeta=Vegeta,log=function(s)print('[GokuMod] '..s..'\n')end})
  if okI then FormUnlocks.mastery=FM;FM.onChange=function()local cr=rawget(_G,'GokuChargeRegen');if type(cr)=='table'then cr.formName=nil end end -- charge regen rank recomputed
  else print('[GokuMod] FORM_MASTERY init '..tostring(eI)..'\n')end
 else print('[GokuMod] FORM_MASTERY modul '..tostring(FM)..'\n')end end
local function vegetaRows(mini)
 local rows={}
 for i,row in ipairs(Vegeta.forms)do
  local keep=not vegetaRemoved[row.name]and not row.name:find('^VegetaTrunks')and not row.name:find('^VegetaGohan')and not row.name:find('^VegetaGogeta')and not row.name:find('^VegetaVegito')and not row.name:find('^VegetaKale')and not row.name:find('^VegetaCaulifla')and not row.name:find('^VegetaKefla')and((vegetaMini[row.name]==true)==mini)
  rows[i]={name=row.name,title=row.title,multiplier=row.multiplier,disabled=(not keep)or nil}
 end
 return rows
end
local Stats = {
    {"MeleeDamage", "Original Melee Damage"},
    {"BigProjectileDamage", "OriginalBig Projectile Damage"},
    {"MultiProjectileDamage", "OriginalMulti Projectile Damage"},
    {"ArrowProjectileDamage", "OriginalArrow Projectile Damage"},
    {"BeamDamage", "OriginalBeamDamage"}
}
local Conflicts = {"ChargedDef?", "Transformed?", "OmenTransformed?",
    "SpiritTransformed?", "Trueprotector?", "ChargedPunches?", "FlashMode", "AbsorbedColossal"}
local HealthReserve
local reserveHud
local session = nil
local pending = false
local BrolyTravel=require("goku_broly_travel").new(Forms)
local travelRestoring
Travel.listen(function()if Travel.loading then BrolyTravel:suspend(session,Travel.epoch)end;pending=false;session=nil;if HealthReserve then HealthReserve.clear(true)end;if reserveHud then reserveHud.clear(true)end end)
local ownedWrites = 0
local nativeHooksReady = {}
-- Native patch 1.45 stores actual HP in doubles; no artificial 1.9-billion cap.
local HealthLimits=require('goku_health_limits')
local HEALTH_LIMIT = HealthLimits.maximum
local Resources = {"HealthPlayer", "HealthMaximumPlayer", "KiMeter", "KiMeterMaximum"}
local number
local SourceFields = {"HealthNumberStat", "EnergyNumberStatF", "MeleeNumberStatF",
    "SpiritNumberStatF", "FuryNumberStatF", "SolarNumberStatF", "BeamNumberStatF"}
local SourceRules = {
    {"MeleeDamage", "MeleeNumberStatF", 50}, {"BigProjectileDamage", "SpiritNumberStatF", 40},
    {"MultiProjectileDamage", "FuryNumberStatF", 60}, {"ArrowProjectileDamage", "SolarNumberStatF", 40},
    {"BeamDamage", "BeamNumberStatF", 1500}, {"KiMeterMaximum", "EnergyNumberStatF", 8}
}
-- Claude 2026-11-05 job 792 ARMOR_BOOST (Shenron wish 3): Mods/GokuMod/armor_boost.txt keeps a factor per worn piece ("Head <index> <f>",
-- "UpperBody ...", "LowerBody ..."). The equipment contribution is multiplied by the mean factor of the three worn slots, so a boosted piece
-- keeps its bonus only while it is worn. A request file (written by goku_fun) multiplies the pieces worn right now.
local ARMOR_FILE,ARMOR_REQ='Mods/GokuMod/armor_boost.txt','Mods/GokuMod/armor_boost_request.txt'
local ARMOR_SLOTS={'Head','UpperBody','LowerBody'}
local armorBoost=nil
local function armorLoad()
    do local A=package.loaded['goku_armor_id'];if type(A)=='table'and A.legacyTable then armorBoost=A.legacyTable();return armorBoost end end -- CLAUDE 2340 ARMOR_ID: one shared table (ID lines kept)
    if armorBoost then return armorBoost end
    armorBoost={}
    local f=io.open(ARMOR_FILE,'r');if f then for line in f:lines()do local s,i,v=line:match('^(%a+)%s+(%-?[%d%.]+)%s+([%d%.eE%+%-]+)');if s and tonumber(v)then armorBoost[s..' '..tostring(math.floor(tonumber(i)))]=tonumber(v)end end;f:close()end
    return armorBoost
end
local function armorSave()do local A=package.loaded['goku_armor_id'];if type(A)=='table'and A.saveLegacy then return A.saveLegacy(armorBoost)end end;local f=io.open(ARMOR_FILE,'w');if not f then return end;for k,v in pairs(armorBoost or{})do f:write(k..' '..string.format('%.6f',v)..'\n')end;f:close()end
pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then armorBoost=nil end end)end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: reload for the new save slot
local function armorFactor(source)
    local b=armorLoad();local sum,n=0,0
    for _,s in ipairs(ARMOR_SLOTS)do local idx=source['EquipedIndex'..s];if source['ArmorWorn'..s]==false then idx=nil end -- Claude 2026-11-15 job 1520 (audit #4): an empty slot counts x1
     sum=sum+((idx and b[s..' '..tostring(math.floor(idx))])or 1);n=n+1 end
    return n>0 and sum/n or 1
end
local function armorRequest(source)
    do local cf=io.open('Mods/GokuMod/armor_copy_request.txt','r') -- Claude 2026-11-15 job 1511 SHENRON_RIVAL reward: factor of a copied armour piece
     if cf then local data=cf:read('*a')or'';cf:close();os.remove('Mods/GokuMod/armor_copy_request.txt');local b=armorLoad();local n=0
      for line in data:gmatch('[^\r\n]+')do local s,i,v=line:match('^(%a+)%s+(%-?%d+)%s+([%d%.eE%+%-]+)');if s and tonumber(v)then b[s..' '..tostring(math.floor(tonumber(i)))]=tonumber(v);n=n+1 end end
      if n>0 then armorSave();print('[GokuMod] SHENRON_RIVAL armour copy factor(s) set: '..n..'\n')end end end
    local f=io.open(ARMOR_REQ,'r');if not f then return end;local v=tonumber((f:read('*l')or''):match('[%d%.]+'));f:close()
    if not v then os.remove(ARMOR_REQ);return end
    local worn=false;for _,s in ipairs(ARMOR_SLOTS)do if source['EquipedIndex'..s]~=nil then worn=true end end
    if not worn then return end -- keep the request until the worn slots are readable
    os.remove(ARMOR_REQ);local b=armorLoad();local boosted=0
    local A2340=package.loaded['goku_armor_id'] -- CLAUDE 2340 ARMOR_ID: the worn pieces by inventory position / id (EquipedIndex is not the position)
    if type(A2340)=='table'and A2340.boostWorn and A2340.buffer then local okB,nB=pcall(A2340.boostWorn,A2340.buffer,v);boosted=okB and tonumber(nB)or 0;if not okB then print('[GokuMod] ARMOR_ID wish boost: '..tostring(nB)..'\n')end else
    for _,s in ipairs(ARMOR_SLOTS)do local idx=source['EquipedIndex'..s];if idx~=nil and source['ArmorWorn'..s]==true then local k=s..' '..tostring(math.floor(idx));b[k]=(b[k]or 1)*(1+v/100);boosted=boosted+1 end end -- Claude 2026-11-15 job 1520 (audit #4): empty slots are not boosted
    end
    if boosted==0 then -- no real piece worn (goku_fun checks the same rule first, so this is rare): the wish's no-armour reward instead
     local SR=package.loaded['goku_shenron_rival'];local okG=type(SR)=='table'and type(SR.grantPower)=='function'and pcall(SR.grantPower,'DILEK')
     print('[GokuMod] ARMOR_BOOST request: no worn piece -> '..(okG and'permanent power +25 %'or'nothing (rival module missing)')..'\n');return
    end
    armorSave()
    pcall(function()local t=io.open('Mods/GokuKameMenu/toast.txt','a');if t then t:write(string.format('ZIRH GUCU: takili parcalar x%.4f|1,.85,.2|5\n',1+v/100));t:close()end end)
end
local function readEquipment(actor)
    local buffer = actor:GetPropertyValue("SaveBuffer")
    if not buffer or not buffer:IsValid() then error("SaveBuffer bulunamadi; otomatik ekipman takibi bekliyor.") end
    local source = {}
    -- Numeric source values are never inferred from already multiplied damage.
    for _, name in ipairs(SourceFields) do source[name] = number(buffer, name) end
    do local ok,v=pcall(number,buffer,'HealthNumberStatF');if ok and v>0 then source.HealthNumberStatF=v end end -- job 1376 ZENKAI_STATS: the health stat is a double since patch 1.45 (HealthNumberStat int32 reads 0)
    if source.HealthNumberStat % 1 ~= 0 then error("HealthNumberStat tamsayi degil.") end
    for _, name in ipairs({"EquipedIndexHead", "EquipedIndexUpperBody", "EquipedIndexLowerBody"}) do
        local ok, value = pcall(function() return number(buffer, name) end)
        if ok then source[name] = value end
    end
    -- Claude 2026-11-15 job 1520 (audit #4): ArmorWorn<slot> = a real piece in the slot (same rule as goku_shenron_rival.wornFrom): index >= 0 (integer)
    --  and Equiped<slot> not ''/None; an unreadable name leaves the index alone to decide. Only the armour wish / boost factor read it.
    for _, s in ipairs(ARMOR_SLOTS) do
        local idx = source['EquipedIndex'..s]
        if idx ~= nil then
            local worn = idx >= 0 and idx == math.floor(idx)
            if worn then
                local okN, nm = pcall(function()
                    local v = buffer:GetPropertyValue('Equiped'..s)
                    if v ~= nil and type(v) ~= 'string' then local ok2, x = pcall(function() return v:get() end); if ok2 and x ~= nil then v = x end end
                    if v ~= nil and type(v) ~= 'string' then local ok3, t = pcall(function() return v:ToString() end); v = ok3 and t or nil end
                    return v
                end)
                if okN and type(nm) == 'string' then local l = nm:lower(); if l == '' or l == 'none' or l == 'nil' then worn = false end end
            end
            source['ArmorWorn'..s] = worn
        end
    end
    local okAI,AID=pcall(require,'goku_armor_id') -- CLAUDE 2340 ARMOR_ID: worn pieces by inventory position / Inventory_IDs, own stats x factor
    if okAI and type(AID)=='table'then AID.buffer=buffer elseif not okAI then print('[GokuMod] ARMOR_ID module: '..tostring(AID)..'\n')end
    pcall(armorRequest,source)
    source.ArmorFactor=armorFactor(source) -- job 792: a change of the factor counts as an equipment change
    if okAI and type(AID)=='table'and AID.apply then local okP,eP=pcall(AID.apply,source,buffer);if not okP then source.ArmorShare=nil;print('[GokuMod] ARMOR_ID apply: '..tostring(eP)..'\n')end end
    return source
end
local function sameEquipment(a, b)
    if not a or not b then return false end
    for name, value in pairs(a) do if b[name] ~= value then return false end end
    for name, value in pairs(b) do if a[name] ~= value then return false end end
    return true
end
local function contributions(source,nativeOnly) -- CLAUDE 2342 EQUIP_GUARD: nativeOnly = the game's own equipment line (anchors)
    local result = {HealthMaximumPlayer=math.max(6, source.HealthNumberStatF or source.HealthNumberStat)} -- job 1376
    for _, rule in ipairs(SourceRules) do result[rule[1]] = source[rule[2]] / rule[3] end
    if nativeOnly then return result end -- CLAUDE 2342: the anchors never contain our armour extra (it made them negative: x5 share 4/3 at capture, a later
    --  drop of a raw stat -> anchor + new line < 0 -> main.lua:820 'Ekipmanli temel damage negatif: BeamDamage', 23.11 02:32:13)
    local f=source.ArmorFactor or 1 -- job 792 ARMOR_BOOST
    if source.ArmorShare~=nil then -- CLAUDE 2340 ARMOR_ID: unknown boosted pieces (f-1)/3 of the line (old rule), known pieces (f-1) x their own stats
        local sh=math.max(0,tonumber(source.ArmorShare)or 0);if sh~=sh then sh=0 end;if sh~=0 then for k,v in pairs(result)do result[k]=v*(1+sh)end end
        do local xh=tonumber(source.ArmorX_H)or 0;if xh>0 and xh<math.huge then result.HealthMaximumPlayer=result.HealthMaximumPlayer+xh end end
        for _,rule in ipairs(SourceRules)do local x=tonumber(source['ArmorX_'..rule[2]]);if x and x>0 and x<math.huge then result[rule[1]]=result[rule[1]]+x/rule[3]end end
    elseif f~=1 and f>0 and f<math.huge then for k,v in pairs(result)do result[k]=v*f end end
    return result
end

-- Claude 2026-10-31 LOG_FILTER (user 'logda olmamasi gereken'): verbose diagnostics off (LOG_VERBOSE=true brings them back),
-- periodic status lines are written only when their text changes.
LOG_VERBOSE=rawget(_G,'GOKU_LOG_VERBOSE')==true
local LOG_QUIET={}
local LOG_CHANGED={}
local logLast={}
local function log(message) message=tostring(message)
 if not LOG_VERBOSE then for _,p in ipairs(LOG_QUIET)do if message:find(p)then return end end end
 for _,p in ipairs(LOG_CHANGED)do if message:find(p)then local k=p..(message:match('^%S+ (%a+)')or'');if logLast[k]==message then return end;logLast[k]=message;break end end
 print('[GokuMod] '..message..'\n') end
HealthReserve=require('goku_health_reserve').new(log)
do local ok,m=pcall(require,'goku_reserve_hud');if ok then reserveHud=m.new(log)else log('KALKAN_HUD modul '..tostring(m))end end
-- job 1362 KI_CHARGE_REGEN (user: 'sarj edilen her saniye %3 can yenilensin'): own 100 ms loop, 3 % of the max health per second of
-- ki charging (native pulse counted in, vanilla mode off). While it is active the reserve's tickCharge below is skipped (no double heal).
do local ok,m=pcall(require,'goku_charge_regen');if ok then GokuChargeRegen=m.new(log,HealthReserve,function()return UEHelpers.GetPlayerController()end,{form=function()return session and Forms[session.index]and Forms[session.index].name end,forms=function()return Forms end,family=familyOf}); -- Claude 2026-11-14 job 1485 CHARGE_REGEN_RANK: 5 %/s + 1 point per power rank of the form in its hero ladder
  local sok,swhy=pcall(GokuChargeRegen.start);if not sok then log('KI_CHARGE_REGEN baslatilamadi: '..tostring(swhy));GokuChargeRegen=nil end else log('KI_CHARGE_REGEN modul '..tostring(m))end end
-- job 1427b HP_BAR_FORMS: native Player_HUD_C bar max (StartingHealth) follows HealthMaximumPlayer in every form (global: 200-locals limit)
do local ok,m=pcall(require,'goku_hp_bar');if ok then GokuHpBar=m.new(log,function()return UEHelpers.GetPlayerController()end);local sok,swhy=pcall(GokuHpBar.start);if not sok then log('HP_BAR baslatilamadi: '..tostring(swhy))end else log('HP_BAR modul '..tostring(m))end end
do local ok,m=pcall(require,'goku_game_guard');if ok then local sok,swhy=pcall(m.follow,log);if not sok then log('GAME_GUARD follow baslatilamadi: '..tostring(swhy))end else log('GAME_GUARD modul '..tostring(m))end end -- job 1437b COMBO_GUARD (no new top-level local: 200-locals limit)
-- SSJ visual slice: borrow only an inactive existing AuraBody, without changing
-- its Niagara asset or parameters (ALS 36745 uses Activate(false) on this component).
local auraOwner = nil
-- Claude 2026-11-07 job 1382 STALE_ACTOR (crash 14:13:04 = UObject::GetPathName <- GetFullName on a freed actor after travel): the
--  SSJ fire owner (auraOwner) is dropped on travel; actor handles are compared through Stale.same (IsValid in pcall, then address,
--  then name - GetFullName only on valid objects); no comparison while Travel.blocked() (LoadMap .. +3 s).
Travel.Stale=Travel.Stale or{} -- not a new local: main.lua is at the 200-locals limit
function Travel.Stale.ok(o)if o==nil then return false end;local t=type(o);if t~='userdata'and t~='table'then return false end
 local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
function Travel.Stale.addr(o)local ok,a=pcall(function()return o:GetAddress()end);if ok and type(a)=='number'and a~=0 then return a end end
function Travel.Stale.name(o)if not Travel.Stale.ok(o)then return nil end;local ok,n=pcall(function()return o:GetFullName()end);if ok and type(n)=='string'then return n end end
function Travel.Stale.same(a,b)local S=Travel.Stale;if not(S.ok(a)and S.ok(b))then return false end;local x,y=S.addr(a),S.addr(b)
 if x and y and x==y then return true end;local n=S.name(a);return n~=nil and n==S.name(b)end
Travel.listen(function()auraOwner=nil end) -- job 1382: the old world's aura component / actor are gone
local function releaseAura(reason)
    if not auraOwner then return end
    local owner = auraOwner
    if not owner.component:IsValid() then auraOwner=nil; return end
    local asset = owner.component:GetAsset()
    if not asset or not asset:IsValid() or asset:GetFullName() ~= owner.assetName then
        auraOwner=nil
        log("SSJ aura baska sistem tarafindan degistirildi; sahiplik birakildi.")
        return
    end
    if not owner.stopping then
        owner.component:Deactivate()
        owner.stopping=true
        log("SSJ aura kapanis istendi: " .. reason)
    end
    -- Niagara may still be active while particles finish; check again on later ticks.
    local active=owner.component:IsActive()
    if type(active) ~= "boolean" then error("AuraBody IsActive bool degil.") end
    if not active then
        auraOwner=nil
        log("SSJ aura kapandi: " .. reason)
    end
end
local function safeAura(action)
    local ok, message=pcall(action)
    if not ok then log("Aura HATA (statlar korunuyor): " .. tostring(message)) end
end
-- Claude 2026-10-18: user turned the original borrowed SSJ fire (NS_Body_Fire) off; the Sparking Zero /
-- anime aura in GokuVisualPreview replaces it. Set to true to bring the old fire back.
local legacySSJFire = true
local function updateAura(actor, index)
    if index ~= 2 or not legacySSJFire then releaseAura(index ~= 2 and "formdan cikis" or "eski SSJ alevi kapali"); return end
    if Travel.auraF4On and not Travel.auraF4On() then -- CLAUDE 2221 F4_BODYFIRE: F4 aura off -> the game's body fire is not turned on
        if auraOwner then releaseAura("F4 aura kapali") else log("SSJ aura acilmadi: F4 aura kapali (oyunun govde atesi NS_Body_Fire)") end
        return
    end
    if auraOwner then
        if not Travel.Stale.same(auraOwner.actor, actor) then releaseAura("oyuncu degisti") -- job 1382 STALE_ACTOR
        else
            if auraOwner.stopping then
                auraOwner.component:Activate(true)
                if auraOwner.component:IsActive() ~= true then error("SSJ aura yeniden aktiflesmedi.") end
                auraOwner.stopping=false
                log("SSJ aura yeniden acildi.")
            end
            return -- No restart on same-form reapply or equipment refresh.
        end
        if auraOwner then error("Onceki oyuncunun aurasi henuz kapanmadi.") end
    end
    local component=actor:GetPropertyValue("AuraBody")
    if not component or not component:IsValid() then error("AuraBody bulunamadi.") end
    local active=component:IsActive()
    if type(active) ~= "boolean" then error("AuraBody IsActive bool degil.") end
    if active then log("AuraBody zaten aktif; mevcut efekt devralinmadi."); return end
    local asset=component:GetAsset()
    if not asset or not asset:IsValid() then error("AuraBody Niagara asset bulunamadi.") end
    auraOwner={actor=actor, component=component, assetName=asset:GetFullName()}
    local ok, message=pcall(function()
        component:Activate(false)
        if component:IsActive() ~= true then error("SSJ aura aktiflesmedi.") end
    end)
    if not ok then
        safeAura(function() releaseAura("aktivasyon hatasi") end)
        error(message)
    end
    log("SSJ aura acildi (oyunun mevcut efekti): " .. auraOwner.assetName)
end
-- CLAUDE 2221 F4_BODYFIRE (user 22.11 01:01 'evet kapali olsun', screenshot 00:59: SSJ Goku glowing white after F4 aura off): the borrowed
--  native fire NS_Body_Fire (AuraBody) follows GokuVisualPreview's F4 aura switch (main.lua auraEnabled, shared to this mod as the UE4SS
--  shared variable GokuAuraF4 = 'on' / 'off'; not set / unreadable = on = old behaviour). F4 off: not activated on transform / respawn /
--  travel, a running one is released (Deactivate, as on form exit). F4 on again: brought back in SSJ (same updateAura path as before).
--  Checked in the 200 ms watch loop; no new top-level local (200-locals limit). Undo: Travel.auraF4On=nil below.
function Travel.auraF4On()
    local ok,v=pcall(function() return ModRef:GetSharedVariable('GokuAuraF4') end)
    return not(ok and v=='off')
end
function Travel.auraF4Tick(s,getP,native)
    if not Travel.auraF4On then return end
    local on=Travel.auraF4On();local was=Travel.auraF4Was;Travel.auraF4Was=on
    if was~=nil and was~=on then log('SSJ_AURA_F4 '..(on and 'acik' or 'kapali')..' (GokuVisualPreview F4): oyunun govde atesi NS_Body_Fire '..(on and 'SSJ formunda geri gelir' or 'kapatilir')) end
    if not on then if auraOwner and not auraOwner.stopping then releaseAura("F4 aura kapali") end;return end
    if was==false and s and legacySSJFire and s.index==2 and (not auraOwner or auraOwner.stopping) then
        if Travel.blocked() then Travel.auraF4Was=false;return end -- travel / LoadMap: tried again on the next 200 ms round
        local actor=getP(true)
        if native(actor) then return end
        updateAura(actor,s.index)
    end
end
number = function(actor, name)
    local value = actor:GetPropertyValue(name)
    if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then
        error(name .. " sayisal/finite degil (" .. type(value) .. "). Reflection DoubleProperty destegi gerekli; islem durduruldu.")
    end
    return value
end
local function close(a, b)
    return math.abs(a-b) <= math.max(1, math.abs(a), math.abs(b)) * 1e-10
end
local function getPlayer(quiet)
    local controller = UEHelpers.GetPlayerController()
    if not controller or not controller:IsValid() then error("Oyuncu controller bulunamadi.") end
    local actor = controller.Pawn
    if not actor or not actor:IsValid() then error("Oyuncu Pawn bulunamadi.") end
    local baseClass = Travel.alsClass2561 -- CLAUDE 2561 LOAD_LIGHT: the class object is kept while it is valid (the same object StaticFindObject gives; looked up again when invalid)
    if not baseClass or not baseClass:IsValid() then baseClass = StaticFindObject("/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C"); Travel.alsClass2561 = baseClass end
    if not baseClass or not baseClass:IsValid() then
        error("ALS sinifi bulunamadi. Pawn=" .. actor:GetFullName() .. "; Class=" .. actor:GetClass():GetFullName())
    end
    if not actor:IsA(baseClass) then
        local flightClass = Travel.flightClass2561 -- CLAUDE 2561: kept while valid, as the ALS class above
        if not flightClass or not flightClass:IsValid() then flightClass = StaticFindObject("/Game/SuperheroFlight/Blueprints/Characters/BP_Player.BP_Player_C"); Travel.flightClass2561 = flightClass end
        if flightClass and flightClass:IsValid() and actor:IsA(flightClass) then
            -- ALS bytecode 121832 assigns self to the flight pawn's PlayerReference.
            local original = actor:GetPropertyValue("PlayerReference")
            if original and original:IsValid() and original:IsA(baseClass) then
                if not quiet then log("Ucus Pawn -> PlayerReference: " .. original:GetFullName()) end
                actor = original
            else
                error("Ucus Pawn PlayerReference gecerli ALS degil; normal yuruyus moduna don.")
            end
        else
            -- CLAUDE 2554 SOUL_PAWN (user 23.11 19:00 'o hata degil, bedenle bilincin ayrildigi bir gorev'): the FinalBoss_Part02 first-person
            --  pawn (BP_FirstPersonCharacter_C), the cutscene pawn (CutscenePwn_C) and the main-menu DefaultPawn are expected non-hero pawns: same refusal, but worded with the
            --  'Desteklenmeyen oyuncu pawn' marker that ERROR_WATCH skips, so no MOD HATASI toast / error note. Everything else unchanged.
            local cname = actor:GetClass():GetFullName()
            if cname:find("BP_FirstPersonCharacter", 1, true) or cname:find("CutscenePwn", 1, true) or cname:find("/Script/Engine.DefaultPawn", 1, true) then
                error("Desteklenmeyen oyuncu pawn (beden disi gorev / menu, normal): Pawn=" .. actor:GetFullName() .. "; Class=" .. cname)
            end
            error("Oyuncu ALS_BaseCharacter hiyerarsisinde degil. Pawn=" .. actor:GetFullName() .. "; Class=" .. cname)
        end
    end
    if session and not Travel.blocked() and not Travel.Stale.same(session.actor, actor) then -- job 1382 STALE_ACTOR
        safeAura(function() releaseAura("respawn") end)
        session = nil
        log("Oyuncu degisti; temel degerler sonraki secimde otomatik hazirlanacak.")
    end
    return actor
end
local function nativeActive(actor)
    -- ChargedDef/ChargedPunches are temporary buffs, not form ownership flags.
    for _,name in ipairs({'Transformed?','OmenTransformed?','SpiritTransformed?',
        'Trueprotector?','FlashMode','AbsorbedColossal'}) do
        if actor:GetPropertyValue(name)==true then return true end
    end
    return actor:GetPropertyValue('SincerusTransform?')==true
end
local function publishForm(index)
    local lib=StaticFindObject('/Game/GokuForms/Runtime/GokuAssetLibrary.GokuRuntimeLibraryV22')
    if not lib or not lib:IsValid() then return end
    local cls=StaticFindObject('/Script/Engine.ObjectLibrary')
    if not cls or not cls:IsValid() or type(StaticConstructObject)~='function' then return end
    for i,form in ipairs(Forms) do
        local path='/Game/GokuForms/Runtime/GokuAssetLibrary.GokuPowerForm'..form.name
        local marker=StaticFindObject(path)
        if not marker or not marker:IsValid() then
            marker=StaticConstructObject(cls,lib:GetOuter(),FName('GokuPowerForm'..form.name),0x80,0,false,false,nil)
        end
        assert(marker and marker:IsValid(),'Appearance marker construction failed')
        marker:SetPropertyValue('bIsFullyLoaded',i==index)
    end
end
-- Blueprint hooks are POST callbacks, per UE4SS API. Audit records fixed-value
-- assignments in these entries; TransformMultiplierPowerUp adds exactly 1.5.
local function ensureNativeHooks()
    if type(RegisterHook)~='function' then return end
    local misses={} -- LOG_FILTER: one line instead of a traceback per hook
    local base='/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C:'
    for _,name in ipairs({'TrueProtectorMultipler','SpiritTransformMultipler','SetTransformMultipler',
        'TrueProtectorEnergy','Transform','TrueFormTransform','SpiritTransformation',
        'SincerusTransform','TransformMultiplierPowerUp','OriginalValueTransform','OriginalValues'}) do
        local path=base..name
        local fn=not nativeHooksReady[name] and StaticFindObject(path) -- CLAUDE 2561 LOAD_LIGHT: a hooked / unavailable BP function is not looked up again (was 11 StaticFindObject per 200 ms run)
        if not nativeHooksReady[name] and fn and fn:IsValid() then
            local registered,registrationError=pcall(function()
            RegisterHook(path,function(context)
                if ownedWrites>0 or not session then return end
                local ok,message=pcall(function()
                    local actor=context:get()
                    if Travel.blocked() or not Travel.Stale.same(actor, session.actor) then return end -- job 1382 STALE_ACTOR
                    if name=='OriginalValueTransform' or name=='OriginalValues' then
                        for _,pair in ipairs(Stats) do actor:SetPropertyValue(pair[2],session.base[pair[1]]*PowerFraction.fraction()) end
                        if type(actor:GetPropertyValue('OriginalPlayRate'))=='number' then
                            actor:SetPropertyValue('OriginalPlayRate',session.base.PlayRate*(_G.GokuVanilla and 1 or (PowerExtras and PowerExtras.playRate or 1)*(CostumePassives and CostumePassives.playRate()or 1)))
                        end
                        session.nativeDirty=true;session.stable=0;return
                    end
                    local value=number(actor,'TransformMultipler')
                    if name=='TransformMultiplierPowerUp' then
                        -- Bytecode 335863..335936 adds 1.5 to the shared field.
                        session.nativeCandidate=(session.nativeCandidate or session.stack.nativeFactor)+1.5
                    elseif close(value,session.expected.TransformMultipler) then return
                    else session.nativeCandidate=value end
                    session.nativeDirty=true;session.stable=0
                end)
                if not ok then log('Native multiplier observation: '..tostring(message)) end
            end)
            end)
            nativeHooksReady[name]=registered and true or "unavailable"
            if not registered then misses[#misses+1]=name end
        end
    end
    if #misses>0 then log("Native BP hooks baglanamadi ("..#misses.."; UE4SS bu BP fonksiyonlarina baglanamiyor, zararsiz): "..table.concat(misses,",").." | temel stat/ekipman takibi devam ediyor") end
end
local function checkConflicts(actor)
    for _, name in ipairs(Conflicts) do
        local value = actor:GetPropertyValue(name)
        if type(value) ~= "boolean" then error(name .. " bool olarak okunamadi.") end
        if value then error(name .. " aktif. Once oyunun donusum/absorb sisteminden cik.") end
    end
end
local function readState(actor)
    local values = {}
    for _, pair in ipairs(Stats) do
        values[pair[1]] = number(actor, pair[1])
        values[pair[2]] = number(actor, pair[2])
    end
    values.TransformMultipler = number(actor, "TransformMultipler")
    values.PlayRate = number(actor, "PlayRate")
    for _, name in ipairs(Resources) do values[name] = number(actor, name) end
    if values.HealthMaximumPlayer<1 or values.KiMeterMaximum<=0 then
        error("Gecersiz can/Ki maksimumu; islem durduruldu.")
    end
    return values
end
local function verify(actor, expected)
    for name, value in pairs(expected) do
        local actual=number(actor,name)
        if not close(actual, value) then error(string.format('%s read-back uyusmazligi: beklenen=%.17g mevcut=%.17g',name,value,actual)) end
    end
end
local function verifySnapshot(actor)
    -- Combat/animation code legitimately rewrites current damage and PlayRate.
    -- Only baseline changes invalidate the captured basis for a new form.
    for _, pair in ipairs(Stats) do
        local actual = number(actor, pair[2])
        local expected = session.expected[pair[2]]
        if not close(actual, expected) then
            error(string.format("Temel snapshot degisti: %s beklenen=%.17g mevcut=%.17g. Guclenmis statlari Base diye kaydetme.", pair[2], expected, actual))
        end
    end
end
local function transaction(actor, action)
    local before = readState(actor) -- Validate every property before any write.
    ownedWrites=ownedWrites+1
    local ok, result = pcall(action)
    ownedWrites=ownedWrites-1
    if ok then return result end
    local errors = {}
    for name, value in pairs(before) do
        local restored, message = pcall(function()
            actor:SetPropertyValue(name, value)
            if not close(number(actor, name), value) then error("read-back uyusmazligi") end
        end)
        if not restored then errors[#errors+1] = name .. ": " .. tostring(message) end
    end
    if #errors > 0 then
        session = nil
        error(tostring(result) .. " | Restore tamamlanamadi; kaydi yukle: " .. table.concat(errors, "; "))
    end
    error(tostring(result) .. " | Onceki reflected degerler geri yuklendi.")
end
local function capture(actor)
    checkConflicts(actor)
    if session then
        if session.index ~= 1 then error("Once F4 ile Base'e don; guclenmis stat snapshot alinmaz.") end
        log("Base'de ekipman/stat degisikligi icin temel snapshot yenileniyor.")
    end
    local before = readState(actor)
    for _, pair in ipairs(Stats) do
        if before[pair[1]] < 0 then error("Base damage negatif: " .. pair[1]) end
    end
    transaction(actor, function()
        actor:OriginalValueTransform()
        for _, pair in ipairs(Stats) do
            if not close(number(actor, pair[2]), before[pair[1]]) then error("Snapshot uyusmazligi: " .. pair[2]) end
        end
        for _, pair in ipairs(Stats) do
            if not close(number(actor, pair[1]), before[pair[1]]) then error("Snapshot damage'i degistirdi.") end
        end
    end)
    session = {actor=actor, base=before, index=1, expected=readState(actor)}
    session.stack=NativeStack.new(Forms,HEALTH_LIMIT)
    ensureNativeHooks()
    if not travelRestoring then publishForm(1)end
    session.liveVitals = session.expected
    local ok, source = pcall(function() return readEquipment(actor) end)
    if ok then
        session.source = source
        session.anchors = {}
        for name, value in pairs(contributions(source,true)) do session.anchors[name] = before[name] - value end -- CLAUDE 2342: native line only
        log("Zirh/orb otomatik takibi hazir.")
    else
        log("Otomatik takip baslatilamadi: " .. tostring(source) .. " | Base'de form secimini tekrar dene.")
    end
    log("Base snapshot alindi. F8 ileri, F9 geri.")
end
-- LOAD_VITALS (user 04.11 18:08 'canim 15ten basliyor', log 18:05:17 'Can=15/15 Ki=1/1'): on a fresh load the pawn still carries its
-- native defaults (HealthMaximumPlayer 15, KiMeterMaximum 1) for a moment before the save's stats are loaded into it. Capturing the base
-- then froze the base at 15 HP for the whole session (the equipment anchor absorbed the real value later). The first capture now waits
-- (up to 45 s per pawn) until max HP / Ki are at least half of what the SaveBuffer says and are no longer the native defaults.
local loadVitals={}
local function statsLoaded(actor)
 local key=actor:GetFullName();local st=loadVitals[key];if not st then st={at=os.clock()};loadVitals={[key]=st}end
 local hp=number(actor,'HealthMaximumPlayer');local ki=number(actor,'KiMeterMaximum')
 local waiting=(hp<=15 and ki<=1)
 local okS,src=pcall(readEquipment,actor);if not okS then src=nil end
 if src then
  local wantHP=math.max(6,math.min(HEALTH_LIMIT,src.HealthNumberStat));local wantKi=src.EnergyNumberStatF/8
  if hp<wantHP*.5 or ki<wantKi*.5 then waiting=true end
 end
 local why=string.format('Can=%s Ki=%s kayit=%s/%s',tostring(hp),tostring(ki),src and tostring(src.HealthNumberStat)or'?',src and tostring(src.EnergyNumberStatF)or'?')
 if waiting and os.clock()-st.at<45 then
  if st.logged~=why then st.logged=why;log('LOAD_VITALS waiting for loaded stats: '..why)end
  return false
 end
 if not st.done then st.done=true;log('LOAD_VITALS '..(waiting and'timeout, capturing as is: 'or'stats loaded: ')..why)end
 return true
end
local FusionDance=(function()local ok,m=pcall(require,'goku_fusion_dance');if ok then pcall(m.init,log);return m end;log('FUSION_DANCE modul: '..tostring(m))end)() -- job 745
-- Claude 2026-11-18 job 1538 FUSION_BASE: Vegito / Gogeta / Kefla base x400 / x300 / x200 until Goku's SSJ God is unlocked
--  (FormUnlocks.allowed('SSG'), Shenron-granted forms included), then x7.5e7 / x5e7 / x4e7 (goku_vegeta_assets.fusionApply). Checked on a
--  fusion form change, on a companion spawn and every 3 s; a change while fused re-applies the current form (refresh path, no animation).
--  (no new main-chunk locals: the 200 limit is reached; state lives in FusionLimit.gate / gateAt / gateErr)
local function apply(actor, index, refresh)
    if Forms[index]and Forms[index].fusionFam and FusionLimit.gate then pcall(FusionLimit.gate) end -- job 1538 (job 1539: the GAME_GUARD line below was joined into this comment by 1538; split again)
    if GokuGuardOff and GokuGuardOff('forms') then log('GAME_GUARD: form degisimi kapali - oyun guncellemesi sonrasi gerekli bir oyun ozelligi bulunamadi (log: GAME_GUARD MISSING; AYARLAR > OYNANIS > HAZIR)');return end -- job 1437b COMBO_GUARD
    if Forms[index]and Forms[index].disabled then log('Bu form kaldirildi.');return end
    if not refresh and Forms[index]and not FusionLimit.expired and not Potara.on then local fam=familyOf(Forms[index].name);if(fam=='Gogeta'or fam=='Vegito')and os.time()<FusionLimit.cooldownUntil and not FormUnlocks.allowed('CCGoku')then
        local left=FusionLimit.cooldownUntil-os.time();log(string.format('FUSION_LIMIT fuzyon bekleme suresi: %d dk %02d sn',left//60,left%60));return end end
    if not refresh then local row=assert(Forms[index],'Gecersiz form');local allowed,needed=FormUnlocks.allowed(row.name);if not allowed then log('Kilitli form: '..row.name..' / '..needed..' lvl (maks orb kapasitesi)');return end;if FormUnlocks.kiBlock and not travelRestoring then local kb=FormUnlocks.kiBlock(row.name,actor);if kb then log(kb);return end end end -- job 1539 FORM_MASTERY: after a ki-0 revert a draining form waits for 25 % ki
    local bridge=StaticFindObject('/Game/GokuForms/Runtime/GokuAssetLibrary.GokuRuntimeLibraryV22')
    local bridgeValid=bridge and bridge:IsValid() and bridge:GetPropertyValue('bHasBlueprintClasses')
    if not refresh and bridgeValid and bridge:GetPropertyValue('bIsFullyLoaded') then
        log('Donusum animasyonu tamamlanmadan baska forma gecilemez.');return
    end
    -- Claude 2026-11-04 job 745: FUSION_DANCE - entering Gogeta / Vegito from outside the family plays the SZ fusion dance / Potara
    -- scene first (goku_fusion_dance.lua); the real form change runs when the scene reaches the fusion. Missing assets = direct fusion.
    if not refresh and not travelRestoring and FusionDance and Forms[index]then
        local row=Forms[index];local toFam=familyOf(row.name);local fromName=session and Forms[session.index]and Forms[session.index].name
        if(toFam=='Gogeta'or toFam=='Vegito')and familyOf(fromName or '')~=toFam then
            if FusionDance.busy()then log('FUSION_DANCE devam ediyor');return end
            if not FusionDance.consume(index)then
                local ok,started,why=pcall(FusionDance.start,actor,fromName,row.name,function()
                    FusionDance.grant(index)
                    local ok2,e=pcall(function()apply(getPlayer(true),index)end);if not ok2 then FusionDance.consume(index);log('FUSION_DANCE fuzyon: '..tostring(e))end
                end)
                if ok and started then return end
                log('FUSION_DANCE atlandi: '..tostring(ok and why or started))
            end
        end
    end
    if not session then
        -- First user form selection replaces the manual F6 prerequisite. Use
        -- the existing validated capture only on a native Base pawn; never
        -- capture a known multiplied/native transformed character on demand.
        local multiplier=number(actor,'TransformMultipler')
        if multiplier<0 or multiplier>2 or nativeActive(actor) then
            error('Otomatik temel kayit icin once Base forma don.')
        end
        if not statsLoaded(actor) then return end -- LOAD_VITALS
        capture(actor)
        log('Ilk form seciminde temel degerler otomatik hazirlandi; F6 gerekmiyor.')
    end
    if session.nativeDirty then
        -- Native OriginalValueTransform may capture Goku-enhanced current damage.
        -- Restore only the trusted captured basis, never promote boosted originals.
        for _,pair in ipairs(Stats) do actor:SetPropertyValue(pair[2],session.base[pair[1]]) end
    else verifySnapshot(actor) end
    if session.nativeDirty and not refresh and Travel.watchErr and not nativeActive(actor) then -- CLAUDE 2342: the equipment watch is failing, it cannot settle the
        log('Ozgun donusum yerlesmesi beklenmeden uygulandi: ekipman takibi hata veriyor ('..tostring(Travel.watchErr)..') (job 2342)');session.nativeDirty=nil end --  native flag -> do not block form picks / hero switch
    if session.nativeDirty and not refresh then log('Ozgun donusum yerlesmesi bekleniyor.');return end
    local form = assert(Forms[index], "Gecersiz form")
    session.growth=session.growth or BrolyGrowth.new()
    local multiplierBefore=number(actor,'TransformMultipler')
    session.growth:select(form.name)
    -- IKARI_MATCH (user 01.11 16:45): entering Ikari next to a stronger opponent sets Broly 25% above it (cap x50,000,000)
    if session.growth.fresh and form.name=='BrolyIkari'and not refresh and not travelRestoring then
     local ok,ratio,who=pcall(BrolyOpponent.ratio,actor,UEHelpers.GetPlayerController())
     local m=ok and session.growth:challenge(ratio,math.max(1,tonumber(multiplierBefore)or 1))
     if m then log(string.format('IKARI_MATCH %s %.3gx -> hedef x%.4g, Ikari x10 dan baslar (cana gore yaklasir)',tostring(who and who:GetFName():ToString()),ratio,m))
     else log('IKARI_MATCH kilitli rakip yok ('..(ok and string.format('%.3g',tonumber(ratio)or 0)or tostring(ratio))..') -> Ikari x10, kilitlenince hedef alinir')end
    end
    session.growth.fresh=nil
    if travelRestoring and travelRestoring.name==form.name then session.growth.elapsed=travelRestoring.elapsed;session.growth.strong=travelRestoring.strong;session.growth.last=nil end
    session.stack.growthFactor=session.growth:factor()*(_G.GokuFunPower or 1)*(_G.GokuExtraPower or 1) -- job 763 FUN_POWER (rage / Shenron boosts)
    local previousIndex=session.stack.index
    session.stack:setForm(index)
    local factor=session.stack:effective()
    session.stack.index=previousIndex
    local old = refresh and refresh.vitals or readState(actor)
    local base = refresh and refresh.base or session.base
    if not refresh and FormPassives then -- job 850 / 851
        local prev=session.index and Forms[session.index]and Forms[session.index].name
        if FormPassives.ULTRA_EGO[form.name]and prev and FormPassives.ULTRA_EGO[prev]then
            -- job 851 (user 12:36): Ultra Ego -> Ultra Ego keeps the running factor; the pre-switch missing % is held until the new max settles
            session.ueCarry=true;session.ueHold={untilAt=os.clock()+1.5}
        else
            session.stack.damageFactor=FormPassives.ultraEgoFactor(form.name,tonumber(old.HealthPlayer),tonumber(old.HealthMaximumPlayer));session.ueShown=nil;session.ueCarry=nil;session.ueHold=nil
        end
    end
    local healthMax,fullHealth,healthUnit=HealthLimits.split(base.HealthMaximumPlayer,factor)
    local kiMax = base.KiMeterMaximum * factor
    if kiMax ~= kiMax or math.abs(kiMax) == math.huge then error("Ki maksimumu finite degil.") end
    local expanded=HealthLimits.expanded
    local health=expanded(old.HealthPlayer,old.HealthMaximumPlayer,healthMax)
    local reservePlan
    local planned,plan=HealthReserve.plan(actor,fullHealth,healthMax,old.HealthPlayer,old.HealthMaximumPlayer,healthUnit)
    if plan then health=planned;reservePlan=plan
    elseif healthUnit~=1 then error('Can tasma kalkani hazir degil; onceki degerler korundu.')end
    local ki = expanded(old.KiMeter, old.KiMeterMaximum, kiMax)
    transaction(actor, function()
        -- Evaluate native form helpers from the trusted full basis, then publish
        -- reduced originals too so native attack resets retain the chosen power.
        for _, pair in ipairs(Stats) do actor:SetPropertyValue(pair[2], base[pair[1]]) end
        -- Prevent huge Arrow-derived PlayRate even transiently inside the helper.
        actor:SetPropertyValue("ArrowProjectileDamage", base.ArrowProjectileDamage)
        actor:SetPropertyValue("TransformMultipler", factor)
        if (form.multiplier==1) and not session.stack.nativeActive then
            actor:OriginalValues()
        else
            actor:UpdateBarrierPower()
            actor:TransformMultipliers()
        end
        actor:SetPropertyValue("PlayRate", base.PlayRate*(_G.GokuVanilla and 1 or (PowerExtras and PowerExtras.playRate or 1)*(CostumePassives and CostumePassives.playRate()or 1))) -- job 860 Gohan Beast attack speed
        actor:SetPropertyValue("HealthMaximumPlayer", healthMax)
        actor:SetPropertyValue("KiMeterMaximum", kiMax)
        actor:SetPropertyValue("HealthPlayer", health)
        actor:SetPropertyValue("KiMeter", ki)
        local expected = {TransformMultipler=factor, PlayRate=base.PlayRate*(_G.GokuVanilla and 1 or (PowerExtras and PowerExtras.playRate or 1)*(CostumePassives and CostumePassives.playRate()or 1)),
            HealthMaximumPlayer=healthMax, HealthPlayer=health, KiMeterMaximum=kiMax, KiMeter=ki}
        for _, pair in ipairs(Stats) do
            local factor = _G.GokuVanilla and session.stack.nativeFactor or (session.stack.nativeFactor * (form.multiplier+0.0) * (session.stack.growthFactor or 1) * (session.stack.damageFactor or 1) * (PowerExtras and PowerExtras.damage or 1) * (CostumePassives and CostumePassives.stat(pair[1]) or 1)) -- job 1190 costume passive; job 850 ULTRA_EGO (damage only), job 860 POWER_EXTRAS
            if pair[1] == "ArrowProjectileDamage" and ((form.multiplier~=1) or session.stack.nativeActive) then factor = factor / 2 end
            expected[pair[1]] = base[pair[1]] * factor * PowerFraction.fraction()
            actor:SetPropertyValue(pair[1],expected[pair[1]])
            expected[pair[2]] = base[pair[1]] * PowerFraction.fraction()
            actor:SetPropertyValue(pair[2],expected[pair[2]])
        end
        verify(actor, expected)
    end)
    if reservePlan then HealthReserve.commit(reservePlan)else HealthReserve.clear(false)end
    if bridgeValid and not refresh and session.index~=index then bridge:SetPropertyValue('bIsFullyLoaded',true) end
    session.base = base
    session.index = index
    session.stack:setForm(index)
    publishForm(index)
    if not refresh and FormPassives then pcall(function() -- job 850 passive toast
        local r=FormPassives.brolyReduction(form.name);if r>0 then FormPassives.toast(string.format('Pasif: -%d%% hasar',math.floor(r*100+.5)),'.4,1,.4',3)end
        if FormPassives.ULTRA_EGO[form.name]and not session.ueCarry then local f=session.stack.damageFactor or 1;session.ueShown=f;FormPassives.toast(string.format('Ultra Ego: +%d%% guc',math.floor((f-1)*100+.5)),'.75,.35,1',3)end
        session.drLast=nil;session.ueCarry=nil
    end)end
    if not refresh and PowerExtras then pcall(function() -- job 860 shockwave on form end, fusion timer, passive toast
        local pf=Forms[previousIndex];PowerExtras.formChanged(UEHelpers.GetPlayerController(),pf and pf.name,form.name,pf and pf.multiplier,form.multiplier)
        if pf and pf.name~=form.name then local d=PowerExtras.describe(form.name);if d then PowerExtras.toast('Pasif: '..d,'.4,1,.6',3)end end
    end)end
    if BrolyTravel.pending then BrolyTravel:clear()end
    session.nativeDirty=nil
    session.expected = readState(actor)
    session.powerFraction=PowerFraction.fraction()
    session.liveVitals = session.expected
    if refresh then session.source = refresh.source; session.candidate=nil; session.stable=0 end
    if not(refresh and refresh.growth)then
    log(string.format("Form=%s M=%.0f | Arrow oyun formulu M/2; bazi ozel saldirilarda ek M var.", form.name, form.multiplier))
    log(string.format("Can=%.0f/%.0f Ki=%.17g/%.17g%s", health, healthMax, ki, kiMax,
        healthUnit~=1 and " | Double kapasitesi, fazlasi kalkanda" or ""))
    if HealthReserve.remaining()>0 then log(string.format('Yedek can: %.9g',HealthReserve.remaining()))end
    end
    local shown, message = pcall(function() actor:WidgetHealth() end)
    if not shown then log("Statlar uygulandi; widget guncellemesi basarisiz: " .. tostring(message)) end
    if GokuHpBar then local hok,hwhy=pcall(GokuHpBar.sync,actor);if not hok then log('HP_BAR sync '..tostring(hwhy))end end -- job 1427b bar max = form max
    if nativeActive(actor) then auraOwner=nil -- Native system now owns its existing component.
    else safeAura(function() updateAura(actor,index) end) end
end
local function watchEquipment()
    ensureNativeHooks()
    if not session then return end
    local actor = getPlayer(true)
    if not session then return end -- Respawn discarded the old basis.
    if session.nativeCandidate and nativeActive(actor) then
        session.stack:nativeResult(session.nativeCandidate,true)
        session.nativeCandidate=nil;session.nativeDirty=true;session.stable=0
    elseif session.stack.nativeActive and not nativeActive(actor) then
        session.stack:nativeResult(1,false);session.nativeDirty=true;session.stable=0
    end
    if nativeActive(actor) then auraOwner=nil end -- Never deactivate a native form's effect.
    local current = readState(actor)
    if current.HealthPlayer <= 0 then
        safeAura(function() releaseAura("olum") end)
        return -- Never revive a dead player by reapplying a form.
    end
    -- job 850 BROLY_PASSIVE: refund the passive share of a health loss seen since the last 200 ms sample (same form, same max).
    local ueChanged=false
    if FormPassives then local pok,pwhy=pcall(function()
        local name=Forms[session.index].name
        local hp,mx=tonumber(current.HealthPlayer),tonumber(current.HealthMaximumPlayer)
        local r=FormPassives.brolyReduction(name);if CostumePassives and not _G.GokuVanilla then r=CostumePassives.combine(r)end;if _G.GokuVanilla then r=0 end;do local HC=package.loaded['goku_hero_core'];if type(HC)=='table'and HC.liveDR and not _G.GokuVanilla then local okD,v=pcall(HC.liveDR,name,r);if okD and type(v)=='number'and v==v then r=v end end end;local last=session.drLast -- job 1397 Kale BERSERK: DR -10 points -- job 1190 BattleArmor
        local lastHp=last and last.hp
        if last and lastHp and not close(last.max,mx)then lastHp=mx>last.max and lastHp+(mx-last.max)or math.min(mx,lastHp)end -- a refresh keeps the missing amount
        if r>0 and last and last.index==session.index and lastHp and hp<lastHp and hp>0 then
            local d=lastHp-hp;local nh=math.min(mx,hp+d*r)
            actor:SetPropertyValue('HealthPlayer',nh);current.HealthPlayer=nh;hp=nh
            pcall(function()actor:WidgetHealth()end)
            if(session.drLogs or 0)<10 then session.drLogs=(session.drLogs or 0)+1;log(string.format('BROLY_PASSIVE %s -%d%% hasar: %.6g -> %.6g',name,math.floor(r*100+.5),d,d*(1-r)))end
        end
        session.drLast={index=session.index,max=mx,hp=hp}
        -- job 850 ULTRA_EGO: damage factor from missing health, re-applied at most every 0.5 s when it moved >= 2 %
        local hold=session.ueHold
        if hold and FormPassives.ULTRA_EGO[name]then -- job 851: keep the carried factor until 1.5 s passed and the max is the same on two samples
            if os.clock()>=hold.untilAt then if hold.max and close(hold.max,mx)then session.ueHold=nil else hold.max=mx end end
        elseif FormPassives.ULTRA_EGO[name]and os.clock()>=(session.ueAt or 0)then
            local f=FormPassives.ultraEgoFactor(name,hp,mx);local now=session.stack.damageFactor or 1
            if math.abs(f-now)>=now*.02 then session.ueAt=os.clock()+.5;session.stack.damageFactor=f;ueChanged=true
                if math.abs(f-(session.ueShown or 1))>=.10 then session.ueShown=f;FormPassives.toast(string.format('Ultra Ego: +%d%% guc',math.floor((f-1)*100+.5)),'.75,.35,1',2)end
            end
        elseif not FormPassives.ULTRA_EGO[name]and(session.stack.damageFactor or 1)~=1 then session.stack.damageFactor=1;ueChanged=true end
    end);if not pok then log('FORM_PASSIVES '..tostring(pwhy));if Travel.report and Travel.report('goku_form_passives',pwhy)then FormPassives=nil end end end -- job 1001 error watch
    if CostumePassives then local cok,cwhy=pcall(function() -- job 1190 COSTUME_PASSIVES
        if _G.GokuVanilla and CostumePassives and CostumePassives.resetSpeed then pcall(CostumePassives.resetSpeed,actor,UEHelpers.GetPlayerController())end -- job 1332
        if not _G.GokuVanilla and CostumePassives.tick(actor,UEHelpers.GetPlayerController(),familyOf(Forms[session.index].name),nil,Forms[session.index].name)then ueChanged=true end -- job 1192: form for form-limited passives
    end);if not cok and Travel.report and Travel.report('goku_costume_passives',cwhy)then CostumePassives=nil end end
    if PowerExtras then local xok,xwhy=pcall(function() -- job 860 POWER_EXTRAS
        if PowerExtras.tick(actor,UEHelpers.GetPlayerController(),Forms[session.index].name,tonumber(current.HealthPlayer),tonumber(current.HealthMaximumPlayer),session.stack.damageFactor)then ueChanged=true end
    end);if not xok and(session.pxLogs or 0)<5 then session.pxLogs=(session.pxLogs or 0)+1;log('POWER_EXTRAS '..tostring(xwhy))end
    if not xok and Travel.report and Travel.report('goku_power_extras',xwhy)then PowerExtras=nil end end -- job 1001 error watch
    if not session.source then return end
    local source = readEquipment(actor)
    local changed = not sameEquipment(source, session.source)
    local growthChanged=ueChanged
    if session.growth then
        local pc=UEHelpers.GetPlayerController()
        local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
        local active=pc and pc:IsValid()and gs and gs:IsValid()and not gs:IsGamePaused(pc)
        local bridge=StaticFindObject('/Game/GokuForms/Runtime/GokuAssetLibrary.GokuRuntimeLibraryV22')
        if bridge and bridge:IsValid()and bridge:GetPropertyValue('bIsFullyLoaded')then active=false end
        -- IKARI_RAGE (user 01.11 17:07): lock-on opponent read once a second, health decides how fast Ikari closes the gap
        local info=nil
        if active and Forms[session.index].name=='BrolyIkari'then
         if os.clock()>=(session.ikariAt or 0)then session.ikariAt=os.clock()+1;local ok,r=pcall(BrolyOpponent.ratio,actor,pc);session.ikariRatio=ok and tonumber(r)or 0 end
         local hmax=tonumber(current.HealthMaximumPlayer)or 0;local hp=hmax>0 and(tonumber(current.HealthPlayer)or hmax)/hmax or 1
         info={ratio=session.ikariRatio,applied=(session.stack.growthFactor or 1)*10,hp=hp}
         if(session.ikariLogAt or 0)<=os.clock()and(session.growth.target or 0)>session.growth:value()then session.ikariLogAt=os.clock()+5
          log(string.format('IKARI_RAGE x%.4g -> hedef x%.4g, can %%%.0f, kapanma %gs',session.growth:value(),session.growth.target,hp*100,BrolyGrowth.closeTime(hp)))end
        end
        local growth=session.growth:tick(os.clock(),active,info)*(_G.GokuFunPower or 1)*(_G.GokuExtraPower or 1) -- job 763 FUN_POWER
        if os.clock()>=(session.growthApplyAt or 0)and not close(growth,session.stack.growthFactor or 1)then
            session.growthApplyAt=os.clock()+1;session.stack.growthFactor=growth;growthChanged=true
        end
    end
    local overwritten = growthChanged or session.nativeDirty or session.powerFraction~=PowerFraction.fraction()
    for _, pair in ipairs(Stats) do
        if not close(current[pair[1]], session.expected[pair[1]]) then overwritten=true end
        -- Flight/native code can overwrite ONLY the Original* fields, leaving
        -- current damage unchanged. Detect that too; repair from our trusted
        -- captured basis after the same three-sample equipment settling gate.
        if not close(current[pair[2]],session.expected[pair[2]]) then
            overwritten=true;session.nativeDirty=true
        end
    end
    if not close(current.HealthMaximumPlayer, session.expected.HealthMaximumPlayer)
        or not close(current.KiMeterMaximum, session.expected.KiMeterMaximum) then overwritten=true end
    if not close(current.TransformMultipler,session.expected.TransformMultipler) then overwritten=true end
    if not changed and not overwritten then
        session.candidate=nil; session.stable=0; session.liveVitals=current
        return
    end
    -- Wait for three matching samples: intermediate unload/load totals aren't a new base.
    if sameEquipment(source, session.candidate) then session.stable=session.stable+1
    else session.candidate=source; session.stable=1 end
    if session.stable < 3 and(changed or not growthChanged)then return end
    local base = {}
    for name, value in pairs(session.base) do base[name]=value end
    for name, value in pairs(contributions(source)) do base[name]=session.anchors[name]+value end
    do -- CLAUDE 2342 EQUIP_GUARD (user 23.11 02:34 'SSJ2 ustalik ilerlemesi durdu, Base'e bile donemiyorum'): an invalid base never stops the
        --  loop any more (the error kept session.nativeDirty set -> every form pick 'Ozgun donusum yerlesmesi bekleniyor', mastery not ticking).
        --  Invalid -> the base without our armour extra (anchors + the game's own line); a damage still < 0 / NaN -> 0; one log line per kind.
        local bad=nil
        for _, pair in ipairs(Stats) do local v=base[pair[1]];if type(v)~='number'or v~=v or v<0 or v==math.huge then bad=pair[1] end end
        if bad or not(base.HealthMaximumPlayer>=1) or not(base.KiMeterMaximum>0) then
            local b2={};for name,value in pairs(session.base)do b2[name]=value end
            for name,value in pairs(contributions(source,true))do b2[name]=session.anchors[name]+value end
            local zeroed={}
            for _, pair in ipairs(Stats) do local v=b2[pair[1]];if type(v)~='number'or v~=v or v<0 or v==math.huge then b2[pair[1]]=0;zeroed[#zeroed+1]=pair[1]end end
            local msg='EQUIP_GUARD gecersiz temel ('..tostring(bad or'can/Ki')..'): zirh carpani bu yenilemede atlandi'..(#zeroed>0 and(', 0 yapildi: '..table.concat(zeroed,','))or'')
            if Travel.equipGuardMsg~=msg then Travel.equipGuardMsg=msg;log(msg..' (job 2342)')end
            base=b2
        end
    end
    if base.HealthMaximumPlayer < 1 or base.KiMeterMaximum <= 0 then
        error("Ekipmanli temel can/Ki maksimumu gecersiz.")
    end
    local vitals = {}
    for name, value in pairs(current) do vitals[name]=value end
    -- LoadStatsToPlayer can clamp transformed currents to untransformed maxima.
    -- Retain the last sampled transformed resource pair only when that maximum was reset.
    for _, pair in ipairs({{"HealthPlayer", "HealthMaximumPlayer"}, {"KiMeter", "KiMeterMaximum"}}) do
        if not close(current[pair[2]], session.expected[pair[2]]) and session.liveVitals then
            vitals[pair[1]]=session.liveVitals[pair[1]]; vitals[pair[2]]=session.liveVitals[pair[2]]
        end
    end
    apply(actor, session.index, {base=base, vitals=vitals, source=source,growth=growthChanged})
    if not growthChanged then log("Ekipman/stat otomatik yenilendi; secili form korundu.")end
end
FusionLimit.gate=function(actor)
    if type(Vegeta.fusionApply)~='function' then return end
    if FormUnlocks.capacity()==nil then return end -- no player / save yet: keep the current values
    local ok,god=pcall(FormUnlocks.allowed,'SSG');if not ok then return end
    local lines=Vegeta.fusionApply(god==true);if #lines==0 then return end
    if FormUnlocks.mastery then pcall(FormUnlocks.mastery.applyMultipliers)end -- job 1539: fusion forms use Goku's mastery level x this base
    for _,l in ipairs(lines)do log(l)end
    local row=session and session.index and Forms[session.index]
    if actor and row and row.fusionFam and session.base then
        local okR,why=pcall(function()apply(actor,session.index,{base=session.base,vitals=readState(actor),source=session.source})end)
        log('FUSION_BASE '..row.name..' re-applied'..(okR and''or(': '..tostring(why))))
        if FormUnlocks.mastery then FormUnlocks.mastery.changed(session.index,row.multiplier)end -- job 1539: no second re-apply
    end
end
-- Claude 2026-11-18 job 1539 FORM_MASTERY tick (200 ms loop): mode file / snapshot, game time in the current form, a changed row of the
--  current form (level up, mode switch, Shenron) re-applied like FUSION_BASE, ki drain of the level (not while charging, not in a native
--  9 Days form, not in vanilla mode); ki 0 -> the hero's Base (apply, at most once per second).
FormUnlocks.masteryTick=function(actor)
    local FM=FormUnlocks.mastery;if not FM then return end
    local okC,cap=pcall(FormUnlocks.capacity);FM.poll(okC and cap~=nil)
    local row=session and session.index and Forms[session.index]
    if not(actor and row and session.base)then
        if not session and FM.baseGated and FM.baseGated('Base')then -- Claude 2026-11-21 job 2122 SSJ_BASE_GATE: Goku's Base counts before the first form pick (no session yet)
            local okP,p=pcall(getPlayer,true);local now
            local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
            if okP and p and gs and gs:IsValid()and not Travel.blocked()then pcall(function()if p:IsValid()and not nativeActive(p)and not gs:IsGamePaused(p)then now=gs:GetTimeSeconds(p)end end)end
            if now then FM.step('Base',now)else FM.idle()end
            return
        end
        FM.idle();return
    end
    if row.disabled then -- NON CANON FORMS switched off while in a non-canon form -> the hero's Base
        local bi=FM.baseIndex(row.name)or 1
        if bi~=session.index and FM.revertDue()then log('FORM_MASTERY '..row.name..' non canon kapali -> '..Forms[bi].name);local okB,whyB=pcall(function()apply(actor,bi)end);if not okB then log('FORM_MASTERY Base: '..tostring(whyB))end end
        return
    end
    local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics');local now
    if gs and gs:IsValid()then pcall(function()if not gs:IsGamePaused(actor)then now=gs:GetTimeSeconds(actor)end end)end
    local dt=FM.step(row.name,now)
    if FM.changed(session.index,row.multiplier)then
        local okR,why=pcall(function()apply(actor,session.index,{base=session.base,vitals=readState(actor),source=session.source})end)
        log('FORM_MASTERY '..row.name..' re-applied x'..string.format('%.4g',row.multiplier)..(okR and''or(': '..tostring(why))))
    end
    local d=FM.drainOf(row.name)
    if d>0 and dt>0 and not rawget(_G,'GokuVanilla')and not nativeActive(actor)then
        local ch;pcall(function()local p=UEHelpers.GetPlayerController():K2_GetPawn();if p and p:IsValid()then ch=p:GetPropertyValue('PowerUp?')end end)
        if type(ch)~='boolean'then pcall(function()ch=actor:GetPropertyValue('PowerUp?')end)end
        if ch~=true then
            local ki,km,hp=number(actor,'KiMeter'),number(actor,'KiMeterMaximum'),number(actor,'HealthPlayer')
            local kf=1;if CostumePassives and CostumePassives.kiCostFactor then local okK,v=pcall(CostumePassives.kiCostFactor);if okK and type(v)=='number'and v>=0 and v<=1 then kf=v end end -- CLAUDE 2400 KI_SAVE_REGEN: Yardrat Ki -50 % at the source
            if km>0 and hp>0 then local nk=ki-d*km*dt*kf
                if CostumePassives and CostumePassives.noteKiSpent then pcall(CostumePassives.noteKiSpent,ki-math.max(0,nk))end -- CLAUDE 2400: not refunded a second time
                if nk>0 then actor:SetPropertyValue('KiMeter',nk)
                else actor:SetPropertyValue('KiMeter',0)
                    local bi=FM.baseIndex(row.name)
                    if bi and FM.kiOut(row.name)then local okB,whyB=pcall(function()apply(actor,bi)end);if not okB then log('FORM_MASTERY Base: '..tostring(whyB))end end
                end
            end
        end
    end
end
local function dump(actor)
    local state = readState(actor)
    log("Form=" .. (session and Forms[session.index].name or "snapshot yok"))
    log("Otomatik ekipman takibi=" .. (session and session.source and "acik" or "kapali"))
    log("SSJ aura sahipligi=" .. (auraOwner and (auraOwner.stopping and "kapanis bekliyor" or "acik") or "kapali"))
    for _, pair in ipairs(Stats) do
        log(string.format("%s=%.17g | %s=%.17g", pair[1], state[pair[1]], pair[2], state[pair[2]]))
    end
    log(string.format("TransformMultipler=%.17g PlayRate=%.17g", state.TransformMultipler, state.PlayRate))
    log(string.format("Can=%.0f/%.0f Ki=%.17g/%.17g", state.HealthPlayer, state.HealthMaximumPlayer,
        state.KiMeter, state.KiMeterMaximum))
end
local function bind(key, action, act)
    local okKB,KB=pcall(require,'goku_keybinds') -- CLAUDE 2650 KEYBINDS: F8 / F9 from keybinds.txt (no file = F8 / F9)
    ;(okKB and act and function(f)return KB.reg(act,f)end or function(f)return RegisterKeyBind(key,f)end)(function()
        if Travel.cameraActive() then return end
        if pending then log("Onceki islem bekleniyor."); return end
        if type(ExecuteInGameThread) ~= "function" then log("ExecuteInGameThread yok; islem yapilmadi."); return end
        pending = true
        local queued, failure = pcall(function()
            ExecuteInGameThread(function()
                local ok, message = pcall(function() action(getPlayer()) end)
                pending = false
                if not ok then log("HATA: " .. tostring(message)) end
            end)
        end)
        if not queued then pending = false; log("HATA: " .. tostring(failure)) end
    end)
end
-- F6 now belongs to the independent costume wheel.
local function cycleForm(actor,delta)
 local current=session and session.index or 1;local family=familyOf(Forms[current].name);local ordered={}
 for i,row in ipairs(Forms)do if not row.disabled and familyOf(row.name)==family then local yes=FormUnlocks.allowed(row.name);if yes then ordered[#ordered+1]={index=i,power=row.multiplier}end end end
 table.sort(ordered,function(a,b)if a.power==b.power then return a.index<b.index end;return a.power<b.power end)
 local at=delta>0 and 0 or 1;for i,row in ipairs(ordered)do if row.index==current then at=i;break end end
 if #ordered>0 then apply(actor,ordered[1+((at-1+delta)%#ordered)].index)end
end
bind(Key.F8,function(actor)cycleForm(actor,1)end,'formNext') -- CLAUDE 2650 KEYBINDS
bind(Key.F9,function(actor)cycleForm(actor,-1)end,'formPrev') -- CLAUDE 2650 KEYBINDS
-- Claude 2026-10-29 (user 17:29): F5 (re-apply form) and F7 (stat dump) removed; F5 is the HUD toggle now, F6 the cinematic toggle.
-- F4 belongs to aura settings; Base remains in each form menu.
local function selectedFamily()return familyOf(session and Forms[session.index].name or'Base')end
-- RING_POLISH helpers are defined further down (after fileTexture); declared here so every form wheel's prepare sees them
local hideHeading,cardImage,bindFamilyIcons,addFormFrames,applyFileIcons,cutCorners
local radialOK,formRadial=pcall(function()
    return require('form_radial').new(UEHelpers,NormalForms,function(index)
        if pending then log('Onceki donusum islemi bekleniyor.');return end
        pending=true
        local ok,why=pcall(function()apply(getPlayer(),index)end)
        pending=false
        if not ok then log('Form secimi: '..tostring(why)) end
    end,log,{key=Key.F1,enabled=function()return selectedFamily()=='Goku'end,library='/Game/GokuTBSSJ4/Runtime/GokuTBSSJ4UILibrary',widget='/Game/GokuTBSSJ4/UI/WBP_GokuForms6',respaceRemoved=true,retained='GokuForms6Retained',portraitFolder='/Game/GokuAFReal/UI/',portraits={SSJ7Hell='T_GokuAFR_SSJ7',GokuAFSSJ8='T_GokuAFR_SSJ8',GokuAFSSJ9='T_GokuAFR_SSJ9',GokuAFSSJ10='T_GokuAFR_SSJ10',GokuAFSSJ12='T_GokuAFR_SSJ12',GokuTBSSJ4='T_GokuAFR_TBSSJ4'},prepare=function(w)pcall(addFormFrames,w,'Goku')end,unlocks=FormUnlocks})
end)
if not radialOK then log('Form menusu baslatilamadi: '..tostring(formRadial)) end

local blackRadialOK,blackRadial=pcall(function()
    return require('form_radial').new(UEHelpers,BlackForms,function(index)
        if pending then log('Onceki donusum islemi bekleniyor.');return end
        pending=true
        local ok,why=pcall(function()apply(getPlayer(),normalFormCount+index)end)
        pending=false
        if not ok then log('Goku Black secimi: '..tostring(why)) end
    end,log,{key=Key.F1,enabled=function()return selectedFamily()=='Black'end,library='/Game/GokuBlack/Runtime/GokuBlackLibrary',widget='/Game/GokuBlack/UI/WBP_GokuBlackForms',retained='GokuBlackMenuRetained',portraits=false,unlocks=FormUnlocks,prepare=function(w)local okI,whyI=pcall(bindFamilyIcons,w,'Black',(function()local t={};for _,f in ipairs({'Base','SSJ','SSJ2','SSJ3','SSJ4','SSJ4LB','SSJ5','God','Rose','UI','MUI'})do t['Black'..f]='Mods/GokuMod/Icons/black_'..f:lower()..'.png'end;t.BlackRose2=t.BlackRose;t.BlackRose3=t.BlackRose;t.BlackMUI2=t.BlackMUI;t.BlackMUI3=t.BlackMUI;return t end)(),'Black');if not okI then log('RING_ICONS Black '..tostring(whyI))end end --[[CLAUDE 3016 ICON_PNG: Black wheel cards = black_<form>.png (the user's portraits read out of GokuBlack_P)]],hint='F1: form | F2: kostum | F3: karakter | F4: aura | ESC: iptal'})
end)
if not blackRadialOK then log('Goku Black menusu: '..tostring(blackRadial)) end


local brolyRadialOK,brolyRadial=pcall(function()
 return require('form_radial').new(UEHelpers,Broly.forms,function(index)
  if pending then return end;pending=true
  local ok,why=pcall(function()apply(getPlayer(),brolyFormStart+index)end);pending=false
  if not ok then log('Broly secimi: '..tostring(why))end
 end,log,{key=Key.F1,enabled=function()return selectedFamily()=='Broly'end,library='/Game/GokuBrolyAF2/Runtime/GokuBrolyAF2UILibrary',widget='/Game/GokuBrolyAF2/UI/WBP_BrolyFormsAF2',retained='BrolyFormMenuAF2Retained',sortByPower=true,portraitFolder='/Game/GokuBrolyAF/UI/',portraits={BrolySSJ6='T_BrolySSJ6',BrolySSJ7='T_BrolySSJ7',BrolySSJ8='T_BrolySSJ8',BrolySSJ9='T_BrolySSJ9',BrolySSJ10='T_BrolySSJ10'},unlocks=FormUnlocks,prepare=function(w)pcall(hideHeading,w,'Broly');pcall(bindFamilyIcons,w,'Broly',{BrolyBase='Mods/GokuMod/Icons/broly_base.png',BrolyIkari='Mods/GokuMod/Icons/broly_ikari.png'},'Broly') --[[CLAUDE 3025 BROLY_IKARI_ICON (user 27.11 18:16 picture): IKARI card = broly_ikari.png; other Broly cards have no file and keep their picture]];pcall(addFormFrames,w,'Broly')end --[[CLAUDE 3022 BROLY_BASE_ICON (user 27.11 18:05): the Broly BASE card = his F3 hero picture (T_Char_BrolyBase as png)]],hint='F1: form | F2: kostum | F3: karakter | ESC: iptal'})
end)
if not brolyRadialOK then log('Broly menu: '..tostring(brolyRadial))end
-- Claude 2026-10-29 (user 17:29 'broly ve vegetanin ikonlari gozukmuyor'): portrait textures live in other mod paks and
-- are not resident when a menu opens; StaticFindObject alone returned nil, so the cards stayed empty. Load on demand.
local function loadTexture(path)
 if not path then return end
 if not path:find('/',1,true)then path='/Game/GokuVegetaUI/Portraits/'..path end -- Claude job 855: bare names (T_UI_FaceP1_*) were never found
 local obj=path:find('%.')and path or(path..'.'..path:match('[^/]+$'))
 local t=StaticFindObject(obj);if t and t:IsValid()then return t end
 local pkg,name=obj:match('^(.*)%.([^%.]+)$')
 pcall(function()t=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(obj),PackageName=FName(pkg),PackagePath=FName(pkg:match('(.+)/[^/]+$')),AssetName=FName(name),AssetClass=FName('Texture2D')})end)
 if t and t:IsValid()then return t end
end
-- Claude 2026-10-29 (user 17:29): WBP_BrolyCostumes2 has text-only buttons. prepareBrolyCostumes turns each Form_<name>
-- button into a picture card at runtime (VerticalBox: Image + its existing caption), laid out as a 6-column grid. Portraits:
-- /Game/GokuBrolyRefinements/UI/Portraits/T_BrolyIkari[_<name>] (Original = T_BrolyIkari). Costumes without a portrait
-- (Thragg / ThraggCape / Viltrumite) keep a caption-only card.
local brolyIconLog
local function prepareBrolyCostumes(w)
 local canvas=w:GetPropertyValue('KameButton'):GetContent();local cards={}
 for i=0,canvas:GetChildrenCount()-1 do
  local child=canvas:GetChildAt(i)
  if child and child:IsValid()then local name=child:GetFName():ToString():match('^Form_(%w+)$');if name then cards[#cards+1]={button=child,name=name}end end
 end
 table.sort(cards,function(a,b)return a.name<b.name end)
 local order={};for i,row in ipairs(Broly.costumes or{})do order[row.name]=i end
 table.sort(cards,function(a,b)return(order[a.name]or 99)<(order[b.name]or 99)end)
 local COLS,W,H,GAP=6,230,262,18;if #cards>18 then COLS,W,H,GAP=8,200,228,12 end;local x0=(1920-(COLS*W+(COLS-1)*GAP))/2;local y0=150
 local bound,missing=0,0
 for i,card in ipairs(cards)do
  local b=card.button
  pcall(function()local slot=b.Slot;local col,row=(i-1)%COLS,(i-1)//COLS;slot:SetPosition({X=x0+col*(W+GAP),Y=y0+row*(H+GAP)});slot:SetSize({X=W,Y=H})end)
  local content=b:GetContent()
  local vb=content
  if not(vb and vb:IsValid()and vb:GetClass():GetFName():ToString()=='VerticalBox')then
   local caption=content
   vb=StaticConstructObject(StaticFindObject('/Script/UMG.VerticalBox'),b,FName('BrolyCard_'..card.name),0,0,false,false,nil)
   local img=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),vb,FName('BrolyIcon_'..card.name),0,0,false,false,nil)
   vb:AddChildToVerticalBox(img)
   if caption and caption:IsValid()then caption:RemoveFromParent();vb:AddChildToVerticalBox(caption)end
   b:SetContent(vb)
  end
  local img=vb:GetChildAt(0)
  local path='/Game/GokuBrolyRefinements/UI/Portraits/T_BrolyIkari'..(card.name=='Original'and''or('_'..card.name))
  local tex=loadTexture('/Game/GokuBrolyIconsAlpha/T_BrolyIkariA'..(card.name=='Original'and''or('_'..card.name)))or loadTexture(path) -- BROLY_ICON_FIT: transparent copy first
  if tex and img and img:IsValid()then
   pcall(function()img:SetBrushFromTexture(tex,false)end)
   local bw,bh=W-10,H-50 -- BROLY_ICON_ASPECT: fit the texture's own aspect inside the card
   pcall(function()local sx,sy=tex:Blueprint_GetSizeX(),tex:Blueprint_GetSizeY();if sx>0 and sy>0 then local k=math.min(bw/sx,bh/sy);bw,bh=math.floor(sx*k),math.floor(sy*k)end end)
   pcall(function()img:SetDesiredSizeOverride({X=bw,Y=bh})end);pcall(function()img:SetBrushSize({X=bw,Y=bh})end)
   pcall(function()local br=img:GetPropertyValue('Brush');br.ImageSize={X=bw,Y=bh};img:SetBrush(br)end);pcall(function()b:SetBackgroundColor({R=0,G=0,B=0,A=0})end) -- BROLY_ICON_FIT size + no grey card
   pcall(function()local s=img.Slot;s:SetHorizontalAlignment(2);s:SetVerticalAlignment(2)end)
   img:SetVisibility(4);bound=bound+1
  else if img and img:IsValid()then img:SetVisibility(1)end;missing=missing+1 end
 end
 if not brolyIconLog then brolyIconLog=true;log('BROLY_COSTUME_ICONS bound='..bound..' missing='..missing)end
end
local brolyCostumeOK,brolyCostumeMenu=pcall(function()
 return require('form_radial').new(UEHelpers,Broly.costumes,function(index)
  local crow=(Broly.costumes or{})[index];if crow and not CostumeLock.unlocked(CostumeLock.id('Broly',nil,crow.name))and not CostumeLock.denied(CostumeLock.id('Broly',nil,crow.name))then return end -- job 1170 / 1400 buy
  log('Broly kostum: '..Broly.selectCostume(index))
  pcall(function()require('goku_cloth_cue').cue('f2','Broly:'..tostring(index))end) -- Claude 2026-11-21 job 2131 DB_CLOTH
 end,log,{keys={Key.F2},enabled=function()return session and Broly.is(Forms[session.index].name)end,library='/Game/GokuBrolyHeads2/Runtime/BrolyHeads2UILibrary',widget='/Game/GokuBrolyHeads2/UI/WBP_BrolyCostumes3',retained='BrolyCostume3MenuRetained',portraits=false,prepare=(function()local ok,m=pcall(require,'goku_costume_scroll');return ok and type(m)=='table'and m or{wrap=function(_,fn)return fn end}end)().wrap('BrolyCostumes',function(w)local ok,e=pcall(prepareBrolyCostumes,w);if not ok then log('BROLY_COSTUME_ICONS '..tostring(e))end;pcall(CostumeLock.decorate,w,function(n)return CostumeLock.id('Broly',nil,n)end) end,{order=function()return Broly.costumes end,label=function(n)for _,r in ipairs(Broly.costumes or{})do if r.name==n then return r.title end end end,current=function()return Broly.selectedCostume()end,family=function()return'Broly'end}),hint='F2: kostum | F1: form | ESC: iptal',hoverInfo=function(n)return CostumeLock.hoverFor(n)end}) -- job 2200 COSTUME_PRICES: hover panel (name, passive, price)
end)
if not brolyCostumeOK then log('Broly kostum menusu: '..tostring(brolyCostumeMenu))end


-- Claude 2026-11-04 job 647 (user 00:07 '13: olsun'): on-screen time left while a limited fusion lasts.
local FusionTimer=(function()local ok,m=pcall(require,'goku_fusion_timer');return ok and m or nil end)()
local function fusionTimer(left)if FusionTimer then pcall(FusionTimer.update,UEHelpers.GetPlayerController(),left)end end
function FusionLimit.tick()
 if not session or not Forms[session.index]then return end
 local fam=selectedFamily();local now=os.time()
 if fam~='Vegito'and Potara.on then Potara.on=false;local fh=io.open(Potara.file,'w');if fh then fh:write('off');fh:close()end;log('POTARA bitti (Vegito disina cikildi)')end -- job 920
 if fam~='Gogeta'and fam~='Vegito'then if FusionDance then pcall(FusionDance.restoreCompanions)end;FusionLimit.start=nil;FusionLimit.expired=nil;FusionLimit.back=session.index;fusionTimer(nil);return end
 if fam=='Vegito'and(Potara.on or rawget(_G,'GokuVegitoPermanent'))then FusionLimit.start=nil;FusionLimit.expired=nil;fusionTimer(nil);return end -- job 920 Potara is permanent
 if not FusionLimit.expired and FormUnlocks.allowed('CCGoku')then FusionLimit.start=nil;fusionTimer(nil);return end
 if not FusionLimit.start then FusionLimit.start=now;log('FUSION_LIMIT fuzyon basladi: 5 dk (CC Goku acilana kadar)')end
 if not FusionLimit.expired then fusionTimer(FusionLimit.LIMIT-(now-FusionLimit.start))else fusionTimer(nil)end
 if not FusionLimit.expired and now-FusionLimit.start>=FusionLimit.LIMIT then
  FusionLimit.expired=true;FusionLimit.cooldownUntil=now+FusionLimit.COOLDOWN
  local fh=io.open(FusionLimit.file,'w');if fh then fh:write(tostring(FusionLimit.cooldownUntil));fh:close()end
  log('FUSION_LIMIT 5 dk doldu: eski karaktere donuluyor, fuzyon 30 dk bekleme')
 end
 if FusionLimit.expired and now>=(FusionLimit.retryAt or 0)then
  FusionLimit.retryAt=now+2
  local back=FusionLimit.back;if not back or not Forms[back]or Forms[back].disabled then back=1 end
  local bf=familyOf(Forms[back].name);if bf=='Gogeta'or bf=='Vegito'then back=1 end
  apply(getPlayer(),back)
 end
end
local function selectAbsolute(index)
 if pending then return end;pending=true
 local ok,why=pcall(function()apply(getPlayer(),index)end);pending=false
 if not ok then log('Karakter/form secimi: '..tostring(why))end
end
_G.GokuHeroSelectForm=function(name)for i,r in ipairs(Forms)do if r.name==name and not r.disabled then selectAbsolute(i);return true end end;return false end -- job 1398 hero passives (Broly KONTROLSUZ GUC), no main-chunk local
-- Claude 2026-11-05 job 920 POTARA (user 14:11): Ctrl+Shift+1 = instant Vegito fusion without the dance (no 5 min limit,
-- no cooldown); the same key unfuses back to the form you came from. Off: Mods/GokuMod/fun_potara.txt = off.
do
 local function toast(t)pcall(function()local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write(t..'|.95,.8,.2|4\n');f:close()end end)end
 local function save()local fh=io.open(Potara.file,'w');if fh then fh:write(Potara.on and'on'or'off');fh:close()end end
 local function disabled()local fh=io.open('Mods/GokuMod/fun_potara.txt','r');local v=fh and fh:read('*l');if fh then fh:close()end;return v=='off'end
 local function toggle()
  if disabled()then log('POTARA kapali (fun_potara.txt)');return end
  if FusionDance and FusionDance.busy()then log('POTARA: fuzyon dansi suruyor');return end
  if selectedFamily()=='Vegito'then
   local back=Potara.back or FusionLimit.back
   if not back or not Forms[back]or Forms[back].disabled then back=1 end
   local bf=familyOf(Forms[back].name);if bf=='Vegito'or bf=='Gogeta'then back=1 end
   Potara.on=false;save();log('POTARA ayrilma -> '..tostring(Forms[back].name));toast('POTARA: AYRILDINIZ')
   selectAbsolute(back);return
  end
  local idx;for i,r in ipairs(Forms)do if not r.disabled and r.name=='VegetaVegitoBase'then idx=i;break end end
  if not idx then for i,r in ipairs(Forms)do if not r.disabled and familyOf(r.name)=='Vegito'then idx=i;break end end end
  if not idx then log('POTARA: Vegito formu bulunamadi');return end
  Potara.back=session and session.index;Potara.on=true;save()
  if FusionDance then pcall(FusionDance.grant,idx)end -- skip the dance scene
  log('POTARA anlik fuzyon -> '..Forms[idx].name);selectAbsolute(idx)
  if selectedFamily()~='Vegito'then
   Potara.on=false;save();if FusionDance then pcall(FusionDance.consume,idx)end;log('POTARA fuzyon olmadi (kilitli / bekleniyor)')
  else toast('POTARA: VEGITO!')end
 end
 local ok,e=pcall(function()require('goku_keybinds').reg('potara',function() -- CLAUDE 2650 KEYBINDS (no file = Ctrl+Shift+1)
  if Travel.cameraActive()then return end
  ExecuteInGameThread(function()local ok2,e2=pcall(toggle);if not ok2 then log('POTARA HATA: '..tostring(e2))end end)
 end)end)
 log(ok and'Potara: CTRL+SHIFT+1 (anlik Vegito / ayril)'or('POTARA tus: '..tostring(e)))
end
-- Claude 2026-11-05 job 1135 QUICK_FORM (user 22:05 "16-yapalim"): one key (default Z, file Mods/GokuMod/quick_form_key.txt =
-- UE key name) switches to the previous form of the current hero family, like alt-tab. Uses selectAbsolute -> apply, the same path
-- as the F1 wheels (auras, costumes, hair rule, passives, fusion rules, locks). Ignored while Ctrl / Shift / Alt are held, while the
-- photo / debug camera is open and while a form change is pending. Off: Mods/GokuMod/fun_quickform.txt = off.
local QuickForm={keyFile='Mods/GokuMod/quick_form_key.txt',swFile='Mods/GokuMod/fun_quickform.txt',hist={},last=nil,was=false,cfgAt=-99}
do
 local function rl(path)local f=io.open(path,'r');if not f then return nil end;local l=f:read('*l');f:close();return l end
 local function cfg()
  local t=os.clock();if t-QuickForm.cfgAt<2 then return end;QuickForm.cfgAt=t
  local k=rl(QuickForm.keyFile);k=k and k:match('^%s*([%w_]+)');QuickForm.key=(k and #k>0)and k or'Z'
  pcall(function()local KB=require('goku_keybinds');QuickForm.key=KB.ue('quickForm',QuickForm.key);QuickForm.kbm=KB.hasMods('quickForm')end) -- CLAUDE 2650 KEYBINDS: a changed key wins over quick_form_key.txt (live)
  local v=rl(QuickForm.swFile);QuickForm.off=v and v:lower():match('^%s*off')~=nil
 end
 local function toast(t)pcall(function()local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write('@form@'..t..'|.6,.9,1|2\n');f:close()end end)end
 function QuickForm.track()
  local idx=session and session.index;if not idx or idx==QuickForm.last or not Forms[idx]then return end
  local fam=familyOf(Forms[idx].name);local h=QuickForm.hist[fam]or{};QuickForm.hist[fam]=h
  if h.cur~=idx then h.prev=h.cur;h.cur=idx end
  QuickForm.last=idx
 end
 function QuickForm.target()
  local idx=session and session.index;if not idx or not Forms[idx]then return nil,'no form'end
  local fam=familyOf(Forms[idx].name);local h=QuickForm.hist[fam];local t=h and h.prev
  if not t or t==idx or not Forms[t]or Forms[t].disabled then return nil,'no previous form'end
  if familyOf(Forms[t].name)~=fam then return nil,'other family'end
  local ok,yes=pcall(FormUnlocks.allowed,Forms[t].name);if ok and not yes then return nil,'locked'end
  return t
 end
 local function mods(pc)
  local held=false
  for _,n in ipairs({'LeftControl','RightControl','LeftShift','RightShift','LeftAlt','RightAlt'})do
   pcall(function()if pc:IsInputKeyDown({KeyName=FName(n)})then held=true end end)
  end
  return held
 end
 function QuickForm.press()
  if QuickForm.off then return end
  if pending or Travel.cameraActive()then return end
  if FusionDance and FusionDance.busy and FusionDance.busy()then return end
  local t,why=QuickForm.target()
  if not t then toast('FORM: onceki form yok');log('QUICK_FORM '..tostring(why));return end
  log('QUICK_FORM -> '..tostring(Forms[t].name))
  toast('FORM: '..tostring(Forms[t].title or Forms[t].name))
  ExecuteInGameThread(function()selectAbsolute(t)end)
 end
 if type(LoopAsync)=='function'then
  LoopAsync(100,function()
   cfg();QuickForm.track()
   if QuickForm.off then QuickForm.was=false;return false end
   local pc=UEHelpers.GetPlayerController();if not(pc and pc:IsValid())then return false end
   local down=false;pcall(function()down=pc:IsInputKeyDown({KeyName=FName(QuickForm.key or'Z')})==true end)
   if down and(QuickForm.kbm and not require('goku_keybinds').modsHeld(pc,'quickForm')or not QuickForm.kbm and mods(pc))then down=false end -- CLAUDE 2650 KEYBINDS
   if down and not QuickForm.was then local ok,e=pcall(QuickForm.press);if not ok then log('QUICK_FORM HATA: '..tostring(e))end end
   QuickForm.was=down;return false
  end,'quick_form')
  log('QUICK_FORM: Z (son iki form arasinda gecis)')
 end
end
-- Claude 2026-11-01 (user 00:29): COSTUME_MEMORY last F3 costume per character family, restored on the F1 pick.
local CostumeMemory={file='Mods/GokuMod/costume_memory.txt',data={}}
do local fh=io.open(CostumeMemory.file,'r');if fh then for line in fh:lines()do local k,v=line:match('^(%w+)=(%d+)');if k then CostumeMemory.data[k]=tonumber(v)end end;fh:close()end end
function CostumeMemory.remember(family,index)
 if not family or not index then return end;CostumeMemory.data[family]=index
 local fh=io.open(CostumeMemory.file,'w');if fh then for k,v in pairs(CostumeMemory.data)do fh:write(k..'='..tostring(v)..'\n')end;fh:close()end
end
function CostumeMemory.restore(family,form)
 local idx=CostumeMemory.data[family]or 1
 pcall(function() -- job 1170: a remembered costume that is locked now -> Original (index 1)
  local nm;if family=='Goku'or family=='Black'then local r=require('wardrobe').rows[idx];if r and r.disabled then idx=1;r=require('wardrobe').rows[1]end;nm=r and CostumeLock.id('Goku',nil,r.name) -- job 1190: removed costume (Miggate) -> Original
  elseif Vegeta.costumes[idx]then nm=CostumeLock.id(family,form,Vegeta.costumes[idx].name)end
  if nm and not CostumeLock.unlocked(nm)then idx=1;CostumeLock.revertToast()end
 end)
 local ok,why=pcall(function()
  if family=='Vegeta'or family=='MiniVegeta'or family=='Trunks'or family=='Gohan'or family=='Gogeta'or family=='Vegito'or family=='Kale'or family=='Caulifla'or family=='Kefla'then
   if not Vegeta.selectCostume(idx,form)then Vegeta.selectCostume(1,form)end
  elseif(family=='Goku'or family=='Black')and CostumeMemory.wardrobe then CostumeMemory.wardrobe(idx)end
 end)
 log('COSTUME_MEMORY '..tostring(family)..' -> '..tostring(idx)..(ok and''or(' '..tostring(why))))
end
local characterRows={{name='Goku'},{name='Black'},{name='Broly'},{name='Vegeta'},{name='MiniVegeta'},{name='Trunks'},{name='Gohan'},{name='Gogeta'},{name='Vegito'},{name='Kale'},{name='Caulifla'},{name='Kefla'}}
local baseNames={'Base','BlackBase','BrolyBase','VegetaBase','VegetaMini','VegetaTrunksBase','VegetaGohanBase','VegetaGogetaBase','VegetaVegitoBase','VegetaKaleBase','VegetaCauliflaBase','VegetaKeflaBase'}
-- Claude 2026-11-01 (user 12:21 'mini vegeta ve goku blacki rafa kaldir onlari sonra kullanicagiz'): SHELVED - Goku Black and Mini
-- Vegeta are put away for now: their F1 cards are hidden and none of their forms can be chosen (F1/F2/F8/F9, travel restore); data,
-- assets and save files untouched. Remove a name from SHELVED to bring that character back.
-- Claude 2026-11-01 (user 12:25): KEYS_SWAP - F1 form menu, F2 costume menu, F3 character select, F4 aura (was F1 character /
-- F2 form / F3 costume); every wheel's own key and hint text follow.
local SHELVED={MiniVegeta=true} -- CLAUDE 3008 BLACK_BACK (user 27.11 13:59 'goku black de oynanabilir karakterlere eklensin'): Goku Black playable again (F3 card, F1 forms, F2 costumes)
for _,r in ipairs(characterRows)do if SHELVED[r.name]then r.disabled=true end end
for _,row in ipairs(Forms)do if SHELVED[familyOf(row.name)]then row.disabled=true end end
-- Claude 2026-10-28: the cooked WBP_DBCharacters has four cards; a fifth owned card (Form_MiniVegeta, transparent
-- button + caption, same size as the Vegeta card) is added at runtime one step to the right and the row is re-centred.
-- Text only through FText(...) (UE4SS crashes on plain strings / returned FText).
local function prepareCharacters(w)
 local tree=w:GetPropertyValue('WidgetTree');local canvas=w:GetPropertyValue('KameButton'):GetContent()
 local cards,font={},nil
 for i=0,canvas:GetChildrenCount()-1 do
  local child=canvas:GetChildAt(i)
  if child and child:IsValid()then
   local short=child:GetFName():ToString()
   local fam=short:match('_(Goku)$')or short:match('_(Black)$')or short:match('_(Broly)$')or short:match('_(Vegeta)$')
   if fam then cards[#cards+1]={widget=child,family=fam,short=short}end
   if short=='Caption_Vegeta'and child:GetClass():GetFName():ToString()=='TextBlock'then font=child:GetPropertyValue('Font')end
  end
 end
 local function slotOf(name)for _,c in ipairs(cards)do if c.short==name then return c.widget:GetPropertyValue('Slot')end end end
 local vs,bs=slotOf('Form_Vegeta'),slotOf('Form_Broly');assert(vs and bs,'Vegeta/Broly character cards missing')
 local vp,bp,size=vs:GetPosition(),bs:GetPosition(),vs:GetSize()
 local dx,dy=vp.X-bp.X,vp.Y-bp.Y
 for _,c in ipairs(cards)do local s=c.widget:GetPropertyValue('Slot');local p=s:GetPosition();s:SetPosition({X=p.X-dx/2,Y=p.Y-dy/2})end
 local button=StaticConstructObject(StaticFindObject('/Script/UMG.Button'),tree,FName('Form_MiniVegeta'),0,0,false,false,nil);assert(button and button:IsValid())
 button:SetPropertyValue('IsFocusable',false);button:SetBackgroundColor({R=0,G=0,B=0,A=0})
 local label=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),tree,FName('MiniVegetaLabel'),0,0,false,false,nil);assert(label and label:IsValid())
 local f=label:GetPropertyValue('Font');if font then f.FontObject=font.FontObject;f.TypefaceFontName=font.TypefaceFontName;f.Size=font.Size else f.Size=18 end
 label:SetFont(f);label:SetText(FText('MINI VEGETA'));label:SetJustification(1);label:SetColorAndOpacity({SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0})
 button:SetContent(label)
 local slot=canvas:AddChildToCanvas(button);slot:SetSize(size);slot:SetPosition({X=vp.X+dx/2,Y=vp.Y+dy/2});slot:SetZOrder(5)
end
-- Claude 2026-10-29 (user 10:09 'karakter secim ekranindaki iconlara o karakterlerin base formundaki iconlari yerlestir'):
-- each F1 card shows that character's BASE form portrait (the same textures as the F2 base cards; Broly = the user's
-- base Broly photo, owned /Game/GokuSkills30/UI/T_Char_BrolyBase). Brushes only; missing textures keep the cooked picture.
local CHARACTER_BASE={Goku='/Game/GokuUIFix/UI/T_BaseGoku',Vegeta='/Game/GokuVegetaRevisionUI/Icons/T_Icon_VegetaBase',
 MiniVegeta='/Game/GokuVegetaRevisionUI/Icons/T_Icon_VegetaMini',Trunks='/Game/GokuTrunks/Icons/T_TRIcon_T_TrunksUser_Base',Gohan='/Game/GokuGohan/Portraits/T_GHP_face_836e042bb767',Gogeta='/Game/GokuGogeta/Portraits/T_GGP_face_da969dd2a9ba',Vegito='/Game/GokuVegito/Portraits/T_VTP_face_3d76747fcc62',Kale='/Game/GokuKale/Portraits/T_KLP_face_bf49952a2eb7',Caulifla='/Game/GokuCaulifla/Portraits/T_CFP_face_28da4f58b3a6',Kefla='/Game/GokuKefla/Portraits/T_KFP_face_8b1a22198185',Black='/Game/GokuBlack/UI/Portraits/T_BlackBase',Broly='/Game/GokuSkills30/UI/T_Char_BrolyBase'}
local characterPortraitLog={}
-- Claude 2026-11-01 (user 12:31 'indirilenlerdeki son gorseli gohan base ikonu yap'): GOHAN_ICON_FILE - the user's Downloads picture
-- gohan.jpg, square-cropped to Mods/GokuMod/Icons/gohan_base.png, is loaded at runtime (KismetRenderingLibrary.ImportFileAsTexture2D)
-- for the F1 Gohan card and the F2 Gohan BASE card; the cooked picture stays when the file cannot be read.
local GOHAN_BASE_FILE='Mods/GokuMod/Icons/gohan_base.png'
-- Claude 2026-11-01 (user 12:40 'base vegeta 1 ile degistir'): VEGETA_ICON_FILE same way for the F3 Vegeta card and the F1 Vegeta BASE card
local VEGETA_BASE_FILE='Mods/GokuMod/Icons/vegeta_base.png'
local fileTextures,fileRetention,fileLogged={},nil,{}
local function fileTexture(rel)
 local t=fileTextures[rel];if t and t:IsValid()then return t end
 local lib=StaticFindObject('/Script/Engine.Default__KismetRenderingLibrary');local pc=UEHelpers.GetPlayerController()
 if not(lib and lib:IsValid()and pc and pc:IsValid())then return end
 local paths={rel}
 pcall(function()local sys=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary');local d=sys:GetProjectDirectory();d=type(d)=='string'and d or d:ToString();paths[2]=d..'Binaries/Win64/'..rel end)
 for _,p in ipairs(paths)do
  local ok,tex=pcall(function()return lib:ImportFileAsTexture2D(pc,p)end)
  if ok and tex and tex:IsValid()then
   fileTextures[rel]=tex
   pcall(function()
    if not(fileRetention and fileRetention:IsValid())then local cls=StaticFindObject('/Script/Engine.ObjectLibrary');fileRetention=StaticConstructObject(cls,cls:GetOuter(),FName('GokuFileIconRetention'),0x80,0,false,false,nil)end
    local list={};for _,x in pairs(fileTextures)do if x and x:IsValid()then list[#list+1]=x end end;fileRetention:SetPropertyValue('Objects',list)
   end)
   if not fileLogged[rel]then fileLogged[rel]=true;log('ICON_FILE '..rel..' loaded from '..p)end
   return tex
  end
 end
 if not fileLogged[rel]then fileLogged[rel]=true;log('ICON_FILE '..rel..' could not be read; cooked picture kept')end
end
local function baseTexture(path)
 local name=path:match('[^/]+$');local t=StaticFindObject(path..'.'..name)
 if not(t and t:IsValid())then
  local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
  if registry and registry:IsValid()then pcall(function()t=registry:GetAsset({ObjectPath=FName(path..'.'..name),PackageName=FName(path),PackagePath=FName(path:match('(.+)/[^/]+$')),AssetName=FName(name),AssetClass=FName('Texture2D')})end)end
 end
 return t and t:IsValid()and t or nil
end
-- Claude 2026-10-29 (user 22:24 Trunks): a sixth owned F1 card (Form_Trunks = button + image, caption TrunksLabel) is added at
-- runtime one step right of Mini Vegeta and the row is re-centred; text only through FText(...).
local function addTrunksCard(w)
 local tree=w:GetPropertyValue('WidgetTree');local canvas=w:GetPropertyValue('KameButton'):GetContent();local slots,font={},nil
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()then local s=c:GetFName():ToString();slots[s]=c;if c:GetClass():GetFName():ToString()=='TextBlock'and not font then font=c:GetPropertyValue('Font')end end
 end
 if slots.Form_Trunks then return end
 local a,b=slots.Form_MiniVegeta,slots.Form_Vegeta;if not(a and b)then log('F1 Trunks card: Vegeta/Mini cards missing');return end
 local as,bs=a:GetPropertyValue('Slot'),b:GetPropertyValue('Slot');local ap,bp,size=as:GetPosition(),bs:GetPosition(),as:GetSize()
 local dx,dy=ap.X-bp.X,ap.Y-bp.Y
 for _,c in pairs(slots)do local s=c:GetPropertyValue('Slot');if s and s:IsValid()then local p=s:GetPosition();if math.abs(p.Y-ap.Y)<size.Y*1.6 then s:SetPosition({X=p.X-dx/2,Y=p.Y-dy/2})end end end
 local button=StaticConstructObject(StaticFindObject('/Script/UMG.Button'),tree,FName('Form_Trunks'),0,0,false,false,nil);assert(button and button:IsValid())
 button:SetPropertyValue('IsFocusable',false);button:SetBackgroundColor({R=0,G=0,B=0,A=0})
 local image=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),tree,FName('TrunksPortrait'),0,0,false,false,nil);button:SetContent(image)
 local slot=canvas:AddChildToCanvas(button);slot:SetSize(size);slot:SetPosition({X=ap.X+dx/2,Y=ap.Y+dy/2});slot:SetZOrder(5)
 local label=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),tree,FName('TrunksLabel'),0,0,false,false,nil)
 if font then local fo=label:GetPropertyValue('Font');fo.FontObject=font.FontObject;fo.TypefaceFontName=font.TypefaceFontName;fo.Size=font.Size;label:SetFont(fo)end
 label:SetText(FText('TRUNKS'));label:SetJustification(1);label:SetColorAndOpacity({SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0})
 local ls=canvas:AddChildToCanvas(label);ls:SetSize({X=size.X+60,Y=34});ls:SetPosition({X=ap.X+dx/2-30,Y=ap.Y+dy/2+size.Y+2});ls:SetZOrder(6)
end
-- Claude 2026-10-31 (user 22:22 Gohan): a seventh owned F1 card (Form_Gohan = button + image, caption GohanLabel) one step right of
-- Trunks; the row is re-centred again. Text only through FText(...).
local function addGohanCard(w)
 local tree=w:GetPropertyValue('WidgetTree');local canvas=w:GetPropertyValue('KameButton'):GetContent();local slots,font={},nil
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()then local s=c:GetFName():ToString();slots[s]=c;if c:GetClass():GetFName():ToString()=='TextBlock'and not font then font=c:GetPropertyValue('Font')end end
 end
 if slots.Form_Gohan then return end
 local a,b=slots.Form_Trunks,slots.Form_MiniVegeta;if not(a and b)then log('F1 Gohan card: Trunks/Mini cards missing');return end
 local as,bs=a:GetPropertyValue('Slot'),b:GetPropertyValue('Slot');local ap,bp,size=as:GetPosition(),bs:GetPosition(),as:GetSize()
 local dx,dy=ap.X-bp.X,ap.Y-bp.Y
 for _,c in pairs(slots)do local s=c:GetPropertyValue('Slot');if s and s:IsValid()then local p=s:GetPosition();if math.abs(p.Y-ap.Y)<size.Y*1.6 then s:SetPosition({X=p.X-dx/2,Y=p.Y-dy/2})end end end
 local button=StaticConstructObject(StaticFindObject('/Script/UMG.Button'),tree,FName('Form_Gohan'),0,0,false,false,nil);assert(button and button:IsValid())
 button:SetPropertyValue('IsFocusable',false);button:SetBackgroundColor({R=0,G=0,B=0,A=0})
 local image=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),tree,FName('GohanPortrait'),0,0,false,false,nil);button:SetContent(image)
 local slot=canvas:AddChildToCanvas(button);slot:SetSize(size);slot:SetPosition({X=ap.X+dx/2,Y=ap.Y+dy/2});slot:SetZOrder(5)
 local label=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),tree,FName('GohanLabel'),0,0,false,false,nil)
 if font then local fo=label:GetPropertyValue('Font');fo.FontObject=font.FontObject;fo.TypefaceFontName=font.TypefaceFontName;fo.Size=font.Size;label:SetFont(fo)end
 label:SetText(FText('GOHAN'));label:SetJustification(1);label:SetColorAndOpacity({SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0})
 local ls=canvas:AddChildToCanvas(label);ls:SetSize({X=size.X+60,Y=34});ls:SetPosition({X=ap.X+dx/2-30,Y=ap.Y+dy/2+size.Y+2});ls:SetZOrder(6)
end
-- Claude 2026-11-01 (user 12:31 'aradaki bosluklari gider'): F1_RELAYOUT - the shown character cards (shelved ones left out) are put in one
-- evenly spaced, centred row; each card's caption / frame moves with it.
-- Claude 2026-11-01 (user 12:43): order Goku, Vegeta, Broly, Gohan, Trunks (shelved ones skipped) and an octagon frame around every card
-- (Mods/GokuMod/Icons/card_frame.png, drawn after the user's sketch; on top of the card, not hit-testable).
local CHARACTER_ORDER={'Goku','Vegeta','Broly','Gohan','Trunks','Gogeta','Vegito','Kale','Caulifla','Kefla','Black','MiniVegeta'}
local CARD_FRAME_FILE='Mods/GokuMod/Icons/card_frame.png'
local function relayoutCharacters(w)
 local canvas=w:GetPropertyValue('KameButton'):GetContent();local groups,cards={},{}
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()then
   local n=c:GetFName():ToString();local fam=n:match('_(%w+)$')or n:match('^(%w+)Label$')
   if fam then groups[fam]=groups[fam]or{};local g=groups[fam];g[#g+1]=c;if n=='Form_'..fam then cards[fam]=c end end
  end
 end
 local shown={};for _,f in ipairs(CHARACTER_ORDER)do if cards[f]and not SHELVED[f]then shown[#shown+1]=f end end
 if #shown<2 then return end
 local size=cards[shown[1]]:GetPropertyValue('Slot'):GetSize()
 -- CLAUDE 3009 F3_TWO_ROWS (user 27.11 14:09 'ikinci gorsel iyi'): more than 8 cards (Black back = 11) -> two rows (6 + 5) at full card size,
 --  60 px apart, row tops at Y 235 / 650 (below the KARAKTER SECIMI title, which stays where it is).
 --  Up to 8 cards: the old single row. A hero group (card, caption) moves together.
 local rows={shown};if #shown>8 then local h=math.ceil(#shown/2);local r1,r2={},{};for i,f in ipairs(shown)do if i<=h then r1[#r1+1]=f else r2[#r2+1]=f end end;rows={r1,r2}end
 local rowY={235,480} -- CLAUDE 3012 F3_HOVER_PASSIVES: rows closer (no passive text under the cards any more), the hover panel goes below
 for r,row in ipairs(rows)do
  local step=#rows==1 and math.min(size.X+80,math.max(size.X+8,(1840-size.X)/math.max(1,#row-1)))or size.X+60 -- job 1332: 10 cards fit the screen
  local start=960-((#row-1)*step+size.X)/2
  for i,f in ipairs(row)do
   local p=cards[f]:GetPropertyValue('Slot'):GetPosition();local dx=start+(i-1)*step-p.X;local dy=#rows>1 and(rowY[r]-p.Y)or 0
   for _,c in ipairs(groups[f])do local s=c:GetPropertyValue('Slot');if s and s:IsValid()then local q=s:GetPosition();s:SetPosition({X=q.X+dx,Y=q.Y+dy})end end
  end
 end
 local tree=w:GetPropertyValue('WidgetTree');local pad=0
 for _,f in ipairs(shown)do
  -- Claude 2026-11-01 (user 12:46): own frame colour per character (Goku blue, Vegeta purple, Broly dark green, Gohan purple+white, Trunks light pink)
  local frame=fileTexture('Mods/GokuMod/Icons/card_frame_'..f:lower()..'.png')or fileTexture(CARD_FRAME_FILE)
  if frame and frame:IsValid()then
  local cs=cards[f]:GetPropertyValue('Slot');local p,z=cs:GetPosition(),cs:GetSize()
  local img=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),tree,FName('CardFrame'..f),0,0,false,false,nil)
  if img and img:IsValid()then
   img:SetBrushFromTexture(frame,false);img:SetVisibility(3)
   local s=canvas:AddChildToCanvas(img);s:SetPosition({X=p.X-pad,Y=p.Y-pad});s:SetSize({X=z.X+pad*2,Y=z.Y+pad*2});s:SetZOrder(7)
  end
  end
 end
end
-- Claude 2026-11-02 (user 22:53 fuzyon): owned F1 card Form_Gogeta (button + image, caption GogetaLabel) right of Trunks; the F1
-- relayout places it. Text only through FText(...).
local function addGogetaCard(w)
 local tree=w:GetPropertyValue('WidgetTree');local canvas=w:GetPropertyValue('KameButton'):GetContent();local slots,font={},nil
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()then local s=c:GetFName():ToString();slots[s]=c;if c:GetClass():GetFName():ToString()=='TextBlock'and not font then font=c:GetPropertyValue('Font')end end
 end
 if slots.Form_Gogeta then return end
 local a=slots.Form_Trunks;if not a then log('F1 Gogeta card: Trunks card missing');return end
 local as=a:GetPropertyValue('Slot');local ap,size=as:GetPosition(),as:GetSize()
 local button=StaticConstructObject(StaticFindObject('/Script/UMG.Button'),tree,FName('Form_Gogeta'),0,0,false,false,nil);assert(button and button:IsValid())
 button:SetPropertyValue('IsFocusable',false);button:SetBackgroundColor({R=0,G=0,B=0,A=0})
 local image=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),tree,FName('GogetaPortrait'),0,0,false,false,nil);button:SetContent(image)
 local slot=canvas:AddChildToCanvas(button);slot:SetSize(size);slot:SetPosition({X=ap.X+size.X+80,Y=ap.Y});slot:SetZOrder(5)
 local label=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),tree,FName('GogetaLabel'),0,0,false,false,nil)
 if font then local fo=label:GetPropertyValue('Font');fo.FontObject=font.FontObject;fo.TypefaceFontName=font.TypefaceFontName;fo.Size=font.Size;label:SetFont(fo)end
 label:SetText(FText('GOGETA'));label:SetJustification(1);label:SetColorAndOpacity({SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0})
 local ls=canvas:AddChildToCanvas(label);ls:SetSize({X=size.X+60,Y=34});ls:SetPosition({X=ap.X+size.X+80-30,Y=ap.Y+size.Y+2});ls:SetZOrder(6)
end
-- Claude 2026-11-02 (user 22:53 fuzyon): owned F1 card Form_Vegito (button + image, caption VegitoLabel) right of Gogeta; the F1
-- relayout places it. Text only through FText(...).
local function addVegitoCard(w)
 local tree=w:GetPropertyValue('WidgetTree');local canvas=w:GetPropertyValue('KameButton'):GetContent();local slots,font={},nil
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()then local s=c:GetFName():ToString();slots[s]=c;if c:GetClass():GetFName():ToString()=='TextBlock'and not font then font=c:GetPropertyValue('Font')end end
 end
 if slots.Form_Vegito then return end
 local a=slots.Form_Gogeta;if not a then log('F1 Vegito card: Gogeta card missing');return end
 local as=a:GetPropertyValue('Slot');local ap,size=as:GetPosition(),as:GetSize()
 local button=StaticConstructObject(StaticFindObject('/Script/UMG.Button'),tree,FName('Form_Vegito'),0,0,false,false,nil);assert(button and button:IsValid())
 button:SetPropertyValue('IsFocusable',false);button:SetBackgroundColor({R=0,G=0,B=0,A=0})
 local image=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),tree,FName('VegitoPortrait'),0,0,false,false,nil);button:SetContent(image)
 local slot=canvas:AddChildToCanvas(button);slot:SetSize(size);slot:SetPosition({X=ap.X+size.X+80,Y=ap.Y});slot:SetZOrder(5)
 local label=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),tree,FName('VegitoLabel'),0,0,false,false,nil)
 if font then local fo=label:GetPropertyValue('Font');fo.FontObject=font.FontObject;fo.TypefaceFontName=font.TypefaceFontName;fo.Size=font.Size;label:SetFont(fo)end
 label:SetText(FText('VEGITO'));label:SetJustification(1);label:SetColorAndOpacity({SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0})
 local ls=canvas:AddChildToCanvas(label);ls:SetSize({X=size.X+60,Y=34});ls:SetPosition({X=ap.X+size.X+80-30,Y=ap.Y+size.Y+2});ls:SetZOrder(6)
end
-- Claude 2026-11-06 job 1332 (Kale / Caulifla / Kefla, stage 3): one table (main chunk local limit) for the three new heroes:
-- F3 cards (same build as the Gogeta / Vegito cards, placed by the F1 relayout) and their T form rings (own WBP_<Hero>Forms widgets,
-- rows = the Vegeta data rows with only Vegeta<Hero>* enabled, so selection indices stay vegetaFormStart+i). Text only via FText(...).
local KKK={heroes={{'Kale','KALE','Vegito'},{'Caulifla','CAULIFLA','Kale'},{'Kefla','KEFLA','Caulifla'}},menus={}}
function KKK.addCard(w,F,U,P)
 local tree=w:GetPropertyValue('WidgetTree');local canvas=w:GetPropertyValue('KameButton'):GetContent();local slots,font={},nil
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()then local s=c:GetFName():ToString();slots[s]=c;if c:GetClass():GetFName():ToString()=='TextBlock'and not font then font=c:GetPropertyValue('Font')end end
 end
 if slots['Form_'..F]then return end
 local a=slots['Form_'..P];if not a then log('F1 '..F..' card: '..P..' card missing');return end
 local as=a:GetPropertyValue('Slot');local ap,size=as:GetPosition(),as:GetSize()
 local button=StaticConstructObject(StaticFindObject('/Script/UMG.Button'),tree,FName('Form_'..F),0,0,false,false,nil);assert(button and button:IsValid())
 button:SetPropertyValue('IsFocusable',false);button:SetBackgroundColor({R=0,G=0,B=0,A=0})
 local image=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),tree,FName(F..'Portrait'),0,0,false,false,nil);button:SetContent(image)
 local slot=canvas:AddChildToCanvas(button);slot:SetSize(size);slot:SetPosition({X=ap.X+size.X+80,Y=ap.Y});slot:SetZOrder(5)
 local label=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),tree,FName(F..'Label'),0,0,false,false,nil)
 if font then local fo=label:GetPropertyValue('Font');fo.FontObject=font.FontObject;fo.TypefaceFontName=font.TypefaceFontName;fo.Size=font.Size;label:SetFont(fo)end
 label:SetText(FText(U));label:SetJustification(1);label:SetColorAndOpacity({SpecifiedColor={R=1,G=1,B=1,A=1},ColorUseRule=0})
 local ls=canvas:AddChildToCanvas(label);ls:SetSize({X=size.X+60,Y=34});ls:SetPosition({X=ap.X+size.X+80-30,Y=ap.Y+size.Y+2});ls:SetZOrder(6)
end
local function prepareCharacterPortraits(w)
 do local ok,why=pcall(addTrunksCard,w);if not ok then log('F1 Trunks card: '..tostring(why))end end
 do local ok,why=pcall(addGohanCard,w);if not ok then log('F1 Gohan card: '..tostring(why))end end
 do local ok,why=pcall(addGogetaCard,w);if not ok then log('F1 Gogeta card: '..tostring(why))end end
 do local ok,why=pcall(addVegitoCard,w);if not ok then log('F1 Vegito card: '..tostring(why))end end
 for _,h in ipairs(KKK.heroes)do local ok,why=pcall(KKK.addCard,w,h[1],h[2],h[3]);if not ok then log('F1 '..h[1]..' card: '..tostring(why))end end
 local canvas=w:GetPropertyValue('KameButton'):GetContent()
 -- SHELVED: the runtime Mini Vegeta card and caption are hidden too (the cooked Black card is hidden by the wheel itself)
 do local ok,why=pcall(relayoutCharacters,w);if not ok then log('F1 relayout: '..tostring(why))end end
 if SHELVED.MiniVegeta then for i=0,canvas:GetChildrenCount()-1 do local c=canvas:GetChildAt(i);if c and c:IsValid()then local n=c:GetFName():ToString();if n=='Form_MiniVegeta'or n=='MiniVegetaLabel'then c:SetVisibility(1)end end end end
 for i=0,canvas:GetChildrenCount()-1 do
  local child=canvas:GetChildAt(i)
  if child and child:IsValid()then
   local who=child:GetFName():ToString():match('^Form_(%w+)$');local path=who and CHARACTER_BASE[who]
   if path then
    local ok,why=pcall(function()
     local tex=(who=='Gohan'and fileTexture(GOHAN_BASE_FILE))or(who=='Vegeta'and fileTexture(VEGETA_BASE_FILE))or(who=='Gogeta'and fileTexture('Mods/GokuMod/Icons/gogeta_base.png'))or(who=='Vegito'and fileTexture('Mods/GokuMod/Icons/vegito_base.png'))or(who=='Black'and fileTexture('Mods/GokuMod/Icons/black_base.png'))or(KKK.files and KKK.files[who]and fileTexture(KKK.files[who]['Vegeta'..who..'Base']))or baseTexture(path);if not tex then error('texture missing '..path)end -- CLAUDE 3015 KKK_F3_BASE (user 27.11 17:09): Kale / Caulifla / Kefla F3 card = their BASE form icon (user png, as on the T wheel)
     local inner=child:GetContent();local image=inner
     if inner and inner:IsValid()and inner:GetClass():GetFName():ToString()~='Image'then image=inner:GetContent()end
     assert(image and image:IsValid(),'portrait image missing');image:SetBrushFromTexture(tex,true)
    end)
    if not characterPortraitLog[who]then characterPortraitLog[who]=true;log('F1 portrait '..who..': '..(ok and path or tostring(why)))end
   end
  end
 end
 -- CARD_CORNERS on the shown character cards
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()then local who=c:GetFName():ToString():match('^Form_(%w+)$')
   if who and CHARACTER_BASE[who]and not SHELVED[who]then pcall(function()cutCorners(c,c:GetPropertyValue('Slot'):GetSize())end)end
  end
 end
end
local characterOK,characterMenu=pcall(function()
 return require('form_radial').new(UEHelpers,characterRows,function(i)
  for index,row in ipairs(Forms)do if row.name==baseNames[i]then selectAbsolute(index);CostumeMemory.restore(familyOf(baseNames[i]),baseNames[i]);return end end
 end,log,{key=Key.F3,library='/Game/GokuVegetaRevisionUI/Runtime/GokuVegetaRevisionUILibrary',widget='/Game/GokuVegetaRevisionUI/UI/WBP_DBCharacters2',retained='DBCharacterMenu2Retained',portraits=false,prepare=function(w)prepareCharacterPortraits(w);local okH,HP=pcall(require,'goku_hero_passive_text');if okH and type(HP)=='table'then local ok2,e=pcall(HP.decorate,w,Forms,familyOf,log);if not ok2 then log('HERO_PASSIVE_TEXT: '..tostring(e))end else log('HERO_PASSIVE_TEXT modul: '..tostring(HP))end end,hint='T: form | P: 9 Days | F2: kostum | F3: karakter | F4: aura',hoverInfo=function(n)local HP=package.loaded['goku_hero_passive_text'];if type(HP)=='table'and HP.hover then return HP.hover(n)end end,infoW=560,infoAt={x=680,y=715}}) -- job 1396 HERO_PASSIVE_TEXT: passive line under every F3 hero card
end)
if not characterOK then log('Karakter menusu: '..tostring(characterMenu))end
-- CLAUDE 2441 SHELF_CLEAN (user 23.11 02:09 'kaldirdigimiz seyleri de kodlardan kaldir ki yuk olmasin'): start-up HERO_SELECT (shelved since job 1240, opt-in fun_heroselect.txt) removed.
-- job 1241 (user 09:53 6 Nov, corrects 1240): F1 = toggle to the 9 DAYS game's own main character and back.
-- Vanilla on: the form goes to Base (x1), _G.GokuVanilla turns off every mod multiplier / passive / play-rate extra (only the
-- game's own native factor stays), and Mods/GokuVisualPreview/vanilla.txt = "1" makes VisualPreview restore the native mesh,
-- materials and anim class and stop our auras (its restore path). F1 again: back to the last mod form used.
-- Picking any form (T wheel, Z, F3) while vanilla also leaves vanilla. Ignored with Ctrl / Shift / Alt (Ctrl+F1 = key guide),
-- in photo / debug camera and right after travel. The save is never touched.
_G.GokuVanilla=false
local Vanilla={file='Mods/GokuVisualPreview/vanilla.txt',back=nil,baseIndex=nil}
local function vanillaWrite(on,backName)pcall(function()local f=io.open(Vanilla.file,'w');if f then f:write((on and'1'or'0')..' '..tostring(backName or''));f:close()end end)end
local function vanillaToast(t)pcall(function()local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write('@hero@'..t..'|.95,.8,.2|3\n');f:close()end end)end
local function vanillaBase()for i,row in ipairs(Forms)do if row.name=='Base'then return i end end;return 1 end
local HERO_TITLE={Goku='GOKU',Black='GOKU BLACK',Broly='BROLY',Vegeta='VEGETA',MiniVegeta='MINI VEGETA',Trunks='TRUNKS',Gohan='GOHAN',Gogeta='GOGETA',Vegito='VEGITO',Kale='KALE',Caulifla='CAULIFLA',Kefla='KEFLA'}
do -- boot: a vanilla state saved by the last session is restored
 local f=io.open(Vanilla.file,'r');local v=f and f:read('*l');if f then f:close()end
 if v and v:match('^1')then _G.GokuVanilla=true;Vanilla.back=v:match('^1%s+(%S+)')end
end
function Vanilla.enter()
 local cur=session and Forms[session.index]and Forms[session.index].name
 Vanilla.back=cur or Vanilla.back;Vanilla.baseIndex=vanillaBase()
 _G.GokuVanilla=true;vanillaWrite(true,Vanilla.back)
 selectAbsolute(Vanilla.baseIndex)
 vanillaToast('KARAKTER: 9 DAYS');log('VANILLA on (back='..tostring(Vanilla.back)..')')
end
function Vanilla.leave(viaPick)
 _G.GokuVanilla=false;vanillaWrite(false)
 if not viaPick then
  local idx;for i,row in ipairs(Forms)do if row.name==Vanilla.back and not row.disabled then idx=i;break end end
  idx=idx or vanillaBase();selectAbsolute(idx)
 end
 local n=session and Forms[session.index]and Forms[session.index].name or Vanilla.back or'Base'
 vanillaToast('KARAKTER: '..(HERO_TITLE[familyOf(n)]or'GOKU'));log('VANILLA off -> '..tostring(n))
end
function Vanilla.press()
 if Travel.cameraActive()or Travel.blocked()then return end
 do local cur=false;pcall(function()local pc=UEHelpers.GetPlayerController();cur=pc and pc:IsValid()and pc:GetPropertyValue('bShowMouseCursor')==true end);if cur then return end end -- job 1354: P is a letter key (menus / text boxes)
 local mod=false;pcall(function()local pc=UEHelpers.GetPlayerController();if pc and pc:IsValid()then for _,m in ipairs({'LeftControl','RightControl','LeftShift','RightShift','LeftAlt','RightAlt'})do if pc:IsInputKeyDown({KeyName=FName(m)})then mod=true;break end end end end)
 if mod and not(package.loaded.goku_keybinds and package.loaded.goku_keybinds.hasMods('vanilla'))then return end -- CLAUDE 2650 KEYBINDS -- CLAUDE 2652 KEYBINDS_LIVE: a key with Ctrl / Shift / Alt is not ignored
 if _G.GokuVanilla then Vanilla.leave(false)else Vanilla.enter()end
end
if type(LoopAsync)=='function'then LoopAsync(500,function()
 -- a form picked some other way while vanilla (T wheel, Z, F3) leaves vanilla
 if _G.GokuVanilla and session and Vanilla.baseIndex and session.index~=Vanilla.baseIndex then pcall(Vanilla.leave,true)end
 if _G.GokuVanilla and session and not Vanilla.baseIndex then Vanilla.baseIndex=session.index end
 return false
end)end
-- job 1354 (user 21:38): the 9 Days character toggle is on plain P now (was F1; F1 has no binding of its own any more). Photo mode keeps
-- P for its screenshot: Vanilla.press ignores P while the photo / debug camera is active, with Ctrl / Shift / Alt and with the cursor shown.
;(function(f)local okKB,KB=pcall(require,'goku_keybinds');if okKB then return KB.reg('vanilla',f)end;return RegisterKeyBind(Key.P,f)end)(function()ExecuteInGameThread(function()local ok,e=pcall(Vanilla.press);if not ok then log('VANILLA: '..tostring(e))end end)end)
do local ok,m=pcall(require,'goku_tail_key');if ok then local ok2,e=pcall(m.init,{travel=Travel,log=log,helpers=UEHelpers});if not ok2 then log('KUYRUK init: '..tostring(e))end else log('KUYRUK modul: '..tostring(m))end end -- Claude 2026-11-15 job 1516 OOZARU_REMOVE (user-approved): Great Ape code removed (goku_oozaru.lua moved out); only the Ctrl+Shift+2 tail key (goku_tail_key.lua)
do local ok,m=pcall(require,'goku_altbody_menu');if ok and type(m)=='table'and m.initKey then local ok2,e=pcall(m.initKey,{travel=Travel,log=log,helpers=UEHelpers,family=function()return selectedFamily()end,form=function()return session and Forms[session.index]and Forms[session.index].name end,transforming=function()local b=StaticFindObject('/Game/GokuForms/Runtime/GokuAssetLibrary.GokuRuntimeLibraryV22');return b~=nil and b:IsValid()and b:GetPropertyValue('bHasBlueprintClasses')==true and b:GetPropertyValue('bIsFullyLoaded')==true end,busy=function()return FusionDance~=nil and FusionDance.busy~=nil and FusionDance.busy()==true end});if not ok2 then log('ALTBODY_KEY init: '..tostring(e))end else log('ALTBODY_KEY modul: '..tostring(m))end end -- Claude 2026-11-21 job 2050 ALTBODY_KEY (user: 'vucut modlari arasinda gecis yapmak icin onu B tusuna tasi'): B = Goku vucut NORMAL / ALTERNATIF (goku_altbody_menu.lua; the settings row stays)
-- Claude 2026-10-28 23:00 (user): the cooked card caption reads "SSJ3 (DAIMA)"; shown as "SSJ3" like the other cards.
-- Owned caption found by object name only (never GetText); text written through FText(...).
local ssj3Logged
local function renameVegetaSSJ3(w)
 local canvas=w:GetPropertyValue('KameButton'):GetContent();local done,seen=false,{}
 for i=0,canvas:GetChildrenCount()-1 do
  local child=canvas:GetChildAt(i)
  if child and child:IsValid()then
   local short=child:GetFName():ToString();local cls=child:GetClass():GetFName():ToString()
   if short:find('VegetaSSJ3',1,true)and cls=='TextBlock'then child:SetText(FText('SSJ3'));done=true end
   if short:find('SSJ3',1,true)then seen[#seen+1]=short..':'..cls end
  end
 end
 if not done and not ssj3Logged then ssj3Logged=true;log('VEGETA_SSJ3 caption not found; candidates '..table.concat(seen,', '))end
end
-- Claude 2026-11-01 (user 11:51 'vegetaya da ssjblue 2-3 ekleyebilir misin'): VEGETA_BLUE23 - two runtime F2 cards Form_VegetaBlue2 /
-- Form_VegetaBlue3 (button + image with the BLUE card picture, caption Below_Forms_<name>), put on the first free spots around the BLUE
-- card; the wheel picks them by name like the cooked cards and the level locks decorate them too. Text only through FText(...).
local blueCardsLogged
local function addBlueCards(w)
 local tree=w:GetPropertyValue('WidgetTree');local canvas=w:GetPropertyValue('KameButton'):GetContent();local slots,font,rects={},nil,{}
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()then
   local n=c:GetFName():ToString();slots[n]=c
   if c:GetClass():GetFName():ToString()=='TextBlock'and not font then font=c:GetPropertyValue('Font')end
   pcall(function()local s=c:GetPropertyValue('Slot');local p,z=s:GetPosition(),s:GetSize();if z.X<700 and z.Y<700 and z.X>0 and z.Y>0 then rects[#rects+1]={p.X,p.Y,p.X+z.X,p.Y+z.Y}end end)
  end
 end
 if slots.Form_VegetaBlue2 then return end
 local blue=assert(slots.Form_VegetaBlue,'BLUE card missing');local bs=blue:GetPropertyValue('Slot');local bp,size=bs:GetPosition(),bs:GetSize()
 local tex
 pcall(function()local x=blue;for _=1,3 do x=x:GetContent();if not(x and x:IsValid())then break end;if x:GetClass():GetFName():ToString()=='Image'then tex=x:GetPropertyValue('Brush').ResourceObject;break end end end)
 local function free(x,y)
  local r={x-4,y-4,x+size.X+4,y+size.Y+40}
  if r[1]<0 or r[2]<0 or r[3]>1920 or r[4]>1080 then return false end
  for _,o in ipairs(rects)do if r[1]<o[3]and r[3]>o[1]and r[2]<o[4]and r[4]>o[2]then return false end end
  return true
 end
 local placed={}
 local steps={{1,0},{-1,0},{0,1},{0,-1},{1,1},{-1,1},{1,-1},{-1,-1},{2,0},{-2,0},{0,2},{2,1},{-2,1},{1,2},{-1,2},{2,-1},{-2,-1}}
 local function spot()
  for _,st in ipairs(steps)do local x,y=bp.X+st[1]*(size.X+12),bp.Y+st[2]*(size.Y+44);if free(x,y)then rects[#rects+1]={x,y,x+size.X,y+size.Y+40};return x,y end end
  local x,y=40+#placed*(size.X+20),1080-size.Y-60;rects[#rects+1]={x,y,x+size.X,y+size.Y+40};return x,y
 end
 for _,row in ipairs({{'VegetaBlue2','BLUE 2'},{'VegetaBlue3','BLUE 3'}})do
  local name,caption=row[1],row[2];local x,y=spot();placed[#placed+1]=name
  local b=StaticConstructObject(StaticFindObject('/Script/UMG.Button'),tree,FName('Form_'..name),0,0,false,false,nil);assert(b and b:IsValid())
  b:SetPropertyValue('IsFocusable',false);b:SetBackgroundColor({R=0,G=0,B=0,A=0})
  local img=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),tree,FName(name..'Portrait'),0,0,false,false,nil);b:SetContent(img)
  if tex and tex:IsValid()then pcall(function()img:SetBrushFromTexture(tex,true)end)end
  local s=canvas:AddChildToCanvas(b);s:SetSize(size);s:SetPosition({X=x,Y=y});s:SetZOrder(5)
  local l=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),tree,FName('Below_Forms_'..name),0,0,false,false,nil)
  if font then local fo=l:GetPropertyValue('Font');fo.FontObject=font.FontObject;fo.TypefaceFontName=font.TypefaceFontName;fo.Size=font.Size;l:SetFont(fo)end
  l:SetText(FText(caption));l:SetJustification(1);l:SetColorAndOpacity({SpecifiedColor={R=.55,G=.85,B=1,A=1},ColorUseRule=0})
  local ls=canvas:AddChildToCanvas(l);ls:SetSize({X=size.X+60,Y=34});ls:SetPosition({X=x-30,Y=y+size.Y+2});ls:SetZOrder(6)
  if not blueCardsLogged then log(string.format('VEGETA_BLUE23 card %s at %.0f,%.0f (BLUE at %.0f,%.0f size %.0fx%.0f) picture=%s',name,x,y,bp.X,bp.Y,size.X,size.Y,tostring(tex and tex:IsValid())))end
 end
 blueCardsLogged=true
end
local vegetaOK,vegetaMenu=pcall(function()
 return require('form_radial').new(UEHelpers,vegetaRows(false),function(i)selectAbsolute(vegetaFormStart+i)end,log,{key=Key.F1,enabled=function()return selectedFamily()=='Vegeta'end,library='/Game/GokuVegetaAF2/Runtime/GokuVegetaAF2UILibrary',widget='/Game/GokuVegetaAF2/UI/WBP_VegetaForms4',retained='VegetaForms4Retained',portraits=false,unlocks=FormUnlocks,prepare=function(w)pcall(hideHeading,w,'Vegeta');local okI,whyI=pcall(bindFamilyIcons,w,'Vegeta',(function()local t={VegetaBase=VEGETA_BASE_FILE,VegetaBlue2='Mods/GokuMod/Icons/vegeta_blue.png',VegetaBlue3='Mods/GokuMod/Icons/vegeta_blue.png'};for _,f in ipairs({'SSJ','SSJ2','SSJ3','SSJ4','God','Blue','SSBE','UltraEgo2','UltraDivine','OmniGod','MasteredUltraEgo'})do t['Vegeta'..f]='Mods/GokuMod/Icons/vegeta_'..f:lower()..'.png'end;return t end)(),'Vegeta') --[[CLAUDE 3016 ICON_PNG (user 27.11 17:17 'vegetanin iconlarini daha once vermemis miydim'): the user's Vegeta pictures as png files (the cooked T_Icon_* draw empty); a missing file keeps the cooked one]];if not okI then log('RING_ICONS Vegeta '..tostring(whyI))end;local ok,why=pcall(addBlueCards,w);if not ok then log('VEGETA_BLUE23 cards: '..tostring(why))end;pcall(applyFileIcons,w,'Vegeta');pcall(addFormFrames,w,'Vegeta')end})
end)
if not vegetaOK then log('Vegeta form menusu: '..tostring(vegetaMenu))end
local miniVegetaOK,miniVegetaMenu=pcall(function()
 return require('form_radial').new(UEHelpers,vegetaRows(true),function(i)selectAbsolute(vegetaFormStart+i)end,log,{key=Key.F1,enabled=function()return selectedFamily()=='MiniVegeta'end,library='/Game/GokuVegetaRevisionUI/Runtime/GokuVegetaRevisionUILibrary',widget='/Game/GokuVegetaRevisionUI/UI/WBP_MiniVegetaForms',retained='MiniVegetaForms2Retained',portraits=false,unlocks=FormUnlocks})
end)
if not miniVegetaOK then log('Mini Vegeta form menusu: '..tostring(miniVegetaMenu))end
-- Claude 2026-10-29 (user 22:24): Trunks F2 ring (own widget /Game/GokuTrunks/UI/WBP_TrunksForms); rows are the Vegeta data rows,
-- only VegetaTrunks* enabled, so selection indices stay vegetaFormStart+i.
-- Claude 2026-10-30 (user 08:19 'menude vegeta yaziyor'): TRUNKS_HEADING owned TextBlock VegetaHeading, found by object name, written with FText only.
-- Claude 2026-10-30 (user 08:44 'indirilenlerde iconlar mevcut'): TRUNKS_ICON_BIND runtime brush for every Trunks F2 card
-- (Form_<name> -> ScaleBox -> Image) from goku_vegeta_data portraits (user Download icons, /Game/GokuTrunks/Icons).
-- Claude 2026-11-01 (user 12:36 'gohanin formlari icin ikonlari vermistim hicbiri yok' / 'GOHAN - FORMLAR yazisi olmasin'): RING_POLISH -
-- (1) no "<NAME> - FORMLAR" heading TextBlock on the Vegeta / Broly / Trunks / Gohan form wheels; (2) card pictures go into the first
-- Image inside each card whatever its nesting (the old Button>ScaleBox>Image guess left the Gohan cards empty); the user's Downloads
-- pictures (square crops in Mods/GokuMod/Icons) come first for Gohan, then the cooked portraits. One log line per wheel.
local headingLog,iconLog={},{}
hideHeading=function(w,tag)
 local canvas=w:GetPropertyValue('KameButton'):GetContent();local hid={}
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()and c:GetClass():GetFName():ToString()=='TextBlock'then
   local n=c:GetFName():ToString();local l=n:lower()
   if l:find('heading',1,true)or l:find('title',1,true)then c:SetVisibility(1);hid[#hid+1]=n end
  end
 end
 if not headingLog[tag]then headingLog[tag]=true;log('RING_HEADING '..tag..' hidden: '..(#hid>0 and table.concat(hid,',')or'none'))end
end
-- Claude 2026-11-01 (user 12:59 'ikonlari cercevede kucultme, cerceveyi orijinal boyutlarinin uzerine yerlestir, o koseleri kes'): CARD_CORNERS -
-- frames now sit exactly on the card (no outer padding) and the card picture's corners are cut away (UE5 RoundedBox brush, radius sized so
-- the picture stays inside the octagon frame). Costume menus are not touched.
cutCorners=function(card,size)
 local img=cardImage(card);if not img then return false end
 local r=math.floor(math.min(size.X,size.Y)*.33+.5)
 return pcall(function()
  local b=img:GetPropertyValue('Brush');b.DrawAs=4
  local o=b.OutlineSettings;o.CornerRadii={X=r,Y=r,Z=r,W=r};o.RoundingType=0;o.Width=0;b.OutlineSettings=o
  img:SetBrush(b)
 end)
end
cardImage=function(c)
 local x=c
 for _=1,5 do
  if not(x and x:IsValid())then return end
  if x:GetClass():GetFName():ToString()=='Image'then return x end
  local nx;pcall(function()nx=x:GetContent()end)
  if not(nx and nx:IsValid())then pcall(function()if x:GetChildrenCount()>0 then nx=x:GetChildAt(0)end end)end
  x=nx
 end
end
-- Claude 2026-11-01 (user 12:48 'aynisini formlara da yap, cerceve renkleri form renkleriyle ayni'): FORM_FRAMES - the same octagon frame
-- around every form card of the Goku / Vegeta / Broly / Trunks / Gohan wheels, coloured like the form (gold SSJ, red SSJ4 / God, blue
-- Blue forms and SSJ7, silver UI / SSJ5 / AF SSJ10, purple SSJ6 / Ultra Ego / Beast, green LSS / Ikari, white Ultimate); BASE cards use the
-- character's own F3 frame. Frames sit on top, not hit-testable.
local FRAME_GOKU={SSJ='gold',SSJ2='gold',SSJ3='gold',SSJ4='red',SSJ5='silver',SSJ6='purple',SSJ6Primal='purple',SSJ7Hell='blue',GokuAFSSJ8='gold',GokuAFSSJ9='silver',GokuAFSSJ10='silver',GokuAFSSJ12='gold',GokuTBSSJ4='blue',
 SSG='red',SSB='blue',SSB2='blue',SSB3='blue',SSB4='blue',UI='silver',MUI='silver',MUI2='silver',MUI3='silver',UltraDivine='gold',CCGoku='purple'}
local FRAME_OWN={VegetaUltraEgo2='purple',VegetaMasteredUltraEgo='purple',VegetaOmniGod='purple',VegetaUltraDivine='gold',VegetaSSBE='blue',
 VegetaAFSSJ7P='purple',VegetaAFSSJ8='gold',VegetaAFSSJ9='silver',VegetaAFSSJ9FP='gold',VegetaAFSSJ10='silver',VegetaAFSSJ12='gold',VegetaGohanUltimate='white',VegetaGohanBeast='silver',VegetaTrunksBeast='silver',VegetaTrunksLSS='green',
 BrolyBase='broly',BrolyIkari='green',BrolySSJ='gold',BrolySSJ2='gold',BrolySSJ3='gold',BrolyGod='red',BrolyFullPowerSSJ='green',BrolyFullPowerSSJ3='green',
 BrolySSJ4='red',BrolyBlue='blue',BrolySSJ5='silver',BrolyUI='silver',BrolySSJ6='silver',BrolySSJ7='blue',BrolySSJ8='gold',BrolySSJ9='blue',BrolySSJ10='silver'}
local FRAME_BASE={Goku='goku',Vegeta='vegeta',MiniVegeta='vegeta',Broly='broly',Gohan='gohan',Trunks='trunks',Gogeta='vegeta',Vegito='goku',Kale='broly',Caulifla='vegeta',Kefla='broly',Black='white'}
local function frameColour(name)
 if FRAME_OWN[name]then return FRAME_OWN[name]end
 local fam=familyOf(name);local key=name
 if fam=='Vegeta'or fam=='Trunks'or fam=='Gohan'or fam=='Gogeta'or fam=='Vegito'or fam=='Kale'or fam=='Caulifla'or fam=='Kefla'or fam=='MiniVegeta'then key=(Vegeta.donors or{})[name]or'Base'end
 if FRAME_GOKU[key]then return FRAME_GOKU[key]end
 if key=='Base'or name=='Base'then return FRAME_BASE[fam]or'white'end
 return'white'
end
-- Claude 2026-11-01 (user 12:52 'arka plani komple beyaz olan iconlara ayni islemi uygula'): WHITE_BG_ICONS - the user pictures whose background
-- was plain white now come as transparent pngs (Mods/GokuMod/Icons) and replace the cooked card picture: Vegeta Beast, Trunks Blue / God /
-- SSJ6 (AF), and the Goku costumes Drip, FnF and the 2nd damaged Galactic Patrol gi (Gohan SSJ8 is the same file name as before).
local ICON_FILES={VegetaTrunksBlue='Mods/GokuMod/Icons/trunks_blue.png',VegetaTrunksGod='Mods/GokuMod/Icons/trunks_god.png',
 VegetaTrunksAFSSJ6='Mods/GokuMod/Icons/trunks_af6.png',DripGoku='Mods/GokuMod/Icons/costume_dripgoku.png',FnF='Mods/GokuMod/Icons/costume_fnf.png',
 GPOutfitDamaged2='Mods/GokuMod/Icons/costume_gpoutfitdamaged2.png'}
local fileIconLog={}
applyFileIcons=function(w,tag)
 local canvas=w:GetPropertyValue('KameButton'):GetContent();local n=0
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()then
   local name=c:GetFName():ToString():match('^Form_(%w+)$')
   if name and ICON_FILES[name]then
    local tex=fileTexture(ICON_FILES[name]);local img=cardImage(c)
    if tex and tex:IsValid()and img then if pcall(function()img:SetBrushFromTexture(tex,true);img:SetVisibility(4)end)then n=n+1 end end
   end
  end
 end
 if not fileIconLog[tag]then fileIconLog[tag]=true;log('WHITE_BG_ICONS '..tag..' replaced='..n)end
end
local frameLog={}
addFormFrames=function(w,tag)
 local canvas=w:GetPropertyValue('KameButton'):GetContent();local tree=w:GetPropertyValue('WidgetTree');local known={}
 for _,row in ipairs(Forms)do if not row.disabled then known[row.name]=true end end
 local list={}
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()then
   local name=c:GetFName():ToString():match('^Form_(%w+)$')
   if name and known[name]then local vis=1;pcall(function()vis=c:GetVisibility()end);if vis~=1 and vis~=2 then list[#list+1]={card=c,name=name}end end
  end
 end
 local n=0
 for _,e in ipairs(list)do
  local col=frameColour(e.name);local frame=fileTexture('Mods/GokuMod/Icons/card_frame_'..col..'.png')or fileTexture(CARD_FRAME_FILE)
  if frame and frame:IsValid()then
   local cs=e.card:GetPropertyValue('Slot');local p,z=cs:GetPosition(),cs:GetSize();local pad=0;pcall(cutCorners,e.card,z)
   local img=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),tree,FName('FormFrame'..e.name),0,0,false,false,nil)
   if img and img:IsValid()then
    img:SetBrushFromTexture(frame,false);img:SetVisibility(3)
    local s=canvas:AddChildToCanvas(img);s:SetPosition({X=p.X-pad,Y=p.Y-pad});s:SetSize({X=z.X+pad*2,Y=z.Y+pad*2});s:SetZOrder(7);n=n+1
   end
  end
 end
 do local okN,whyN=pcall(function()return require('goku_name_colour').tint(canvas,list,tag,frameColour,log)end);if not okN and not frameLog['!name'..tag]then frameLog['!name'..tag]=true;log('NAME_COLOUR '..tag..' hata: '..tostring(whyN))end end -- CLAUDE 2610 NAME_COLOUR: name labels in the frame colour (goku_name_colour.lua)
 if not frameLog[tag]then frameLog[tag]=true;log('FORM_FRAMES '..tag..' '..n..'/'..#list)end
end
-- Claude 2026-11-03 job 614 (user 08:33/09:00 'ikisinde de icon yok'): Gogeta / Vegito ring + F1 pictures from the user's
-- Downloads pictures (face-cropped PNG in Mods/GokuMod/Icons), loaded at runtime like the Gohan ones.
local GOGETA_FILES={VegetaGogetaGod='Mods/GokuMod/Icons/gogeta_ssj.png',VegetaGogetaSSBE='Mods/GokuMod/Icons/gogeta_blue.png',VegetaGogetaBase='Mods/GokuMod/Icons/gogeta_base.png',VegetaGogetaSSJ='Mods/GokuMod/Icons/gogeta_ssj.png',VegetaGogetaSSJ2='Mods/GokuMod/Icons/gogeta_ssj2.png',VegetaGogetaSSJ3='Mods/GokuMod/Icons/gogeta_ssj3.png',VegetaGogetaSSJ4='Mods/GokuMod/Icons/gogeta_ssj4.png',VegetaGogetaBlue='Mods/GokuMod/Icons/gogeta_blue.png',VegetaGogetaUI='Mods/GokuMod/Icons/gogeta_ui.png',VegetaGogetaMUI='Mods/GokuMod/Icons/gogeta_mui.png'}
local VEGITO_FILES={VegetaVegitoBlue3='Mods/GokuMod/Icons/vegito_blue.png',VegetaVegitoBase='Mods/GokuMod/Icons/vegito_base.png',VegetaVegitoSSJ='Mods/GokuMod/Icons/vegito_ssj.png',VegetaVegitoSSJ2='Mods/GokuMod/Icons/vegito_ssj2.png',VegetaVegitoSSJ3='Mods/GokuMod/Icons/vegito_ssj3.png',VegetaVegitoSSJ4B='Mods/GokuMod/Icons/vegito_ssj4b.png',VegetaVegitoGod='Mods/GokuMod/Icons/vegito_god.png',VegetaVegitoBlue='Mods/GokuMod/Icons/vegito_blue.png',VegetaVegitoSSBE='Mods/GokuMod/Icons/vegito_ssbe.png',VegetaVegitoUltraEgo='Mods/GokuMod/Icons/vegito_ultraego.png',VegetaVegitoUltra='Mods/GokuMod/Icons/vegito_ultra.png'}
local GOHAN_FILES={VegetaGohanSSJ='Mods/GokuMod/Icons/gohan_ssj.png',VegetaGohanSSJ2='Mods/GokuMod/Icons/gohan_ssj2.png',VegetaGohanUltimate='Mods/GokuMod/Icons/gohan_ultimate.png',VegetaGohanBeast='Mods/GokuMod/Icons/gohan_beast.png', -- CLAUDE 2996 CANON_ICONS (user 26.11 14:35 pictures)
 VegetaGohanBase='Mods/GokuMod/Icons/gohan_base.png',VegetaGohanSSJ3='Mods/GokuMod/Icons/gohan_ssj3.png',VegetaGohanAFSSJ7='Mods/GokuMod/Icons/gohan_af7.png',
 VegetaGohanAFSSJ8='Mods/GokuMod/Icons/gohan_af8.png',VegetaGohanAFSSJ9='Mods/GokuMod/Icons/gohan_af9.png',VegetaGohanAFSSJ10='Mods/GokuMod/Icons/gohan_af10.png'}
-- Claude 2026-11-05 job 855 (user 12:19/12:21 'vegetanin form ve kostum ikonlari gozukmuyor'): VEGETA_RING_ICONS - only the BASE card of the
-- Vegeta F1 ring was bound at runtime; the other cards kept the brushes cooked into WBP_VegetaForms3, which render empty in game (same as
-- WBP_GokuCostumesClean). Every Vegeta ring card now gets its picture at runtime: the ring icons of /Game/GokuVegetaRevisionUI/Icons, the
-- user's AF icons from the data portraits, BLUE 2 / BLUE 3 the BLUE icon. The user's own png files (Base, Beast) still win.
bindFamilyIcons=function(w,prefix,files,tag)
 local canvas=w:GetPropertyValue('KameButton'):GetContent();local pics=Vegeta.portraits or{};local bound,missing=0,{}
 local ring={}
 if tag=='Vegeta'then
  local R='/Game/GokuVegetaRevisionUI/Icons/T_Icon_'
  for _,n in ipairs({'VegetaBase','VegetaSSJ','VegetaSSJ2','VegetaSSJ3','VegetaSSJ4','VegetaGod','VegetaBlue','VegetaUltraDivine','VegetaUltraEgo2','VegetaSSBE','VegetaOmniGod','VegetaMasteredUltraEgo'})do ring[n]=R..n end
  ring.VegetaBlue2=R..'VegetaBlue';ring.VegetaBlue3=R..'VegetaBlue'
 end
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()then
   local n=c:GetFName():ToString():match('^Form_('..prefix..'%w*)$')
   if n then
    local tex=(files and files[n]and fileTexture(files[n]))or(ring[n]and loadTexture(ring[n]))or(pics[n]and loadTexture(pics[n]))
    local img=cardImage(c)
    if tex and tex:IsValid()and img then local ok=pcall(function()img:SetBrushFromTexture(tex,true);img:SetVisibility(4)end);if ok then bound=bound+1 else missing[#missing+1]=n end
    else missing[#missing+1]=n..(img and''or'(image?)')..((tex and tex:IsValid())and''or'(texture?)')end
   end
  end
 end
 if not iconLog[tag]then iconLog[tag]=true;log('RING_ICONS '..tag..' bound='..bound..' missing='..(#missing>0 and table.concat(missing,',')or'0'))end
end
local function bindTrunksIcons(w)
 local canvas=w:GetPropertyValue('KameButton'):GetContent();local pics=Vegeta.portraits or{}
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()then
   local n=c:GetFName():ToString():match('^Form_(VegetaTrunks%w+)$')
   if n and pics[n]then local tex=loadTexture(pics[n]);if tex and tex:IsValid()then pcall(function()c:GetContent():GetContent():SetBrushFromTexture(tex,true)end)end end
  end
 end
end
local function setHeading(w,text)
 local shell=w:GetPropertyValue('KameButton');local canvas=shell and shell:IsValid()and shell:GetContent()
 if not(canvas and canvas:IsValid())then return end
 for i=0,canvas:GetChildrenCount()-1 do local c=canvas:GetChildAt(i);if c and c:IsValid()and c:GetFName():ToString()=='VegetaHeading'then c:SetText(FText(text))end end
end
local function trunksRows()local rows={};for i,row in ipairs(Vegeta.forms)do rows[i]={name=row.name,title=row.title,multiplier=row.multiplier,disabled=(not row.name:find('^VegetaTrunks'))or nil}end;return rows end
local trunksOK,trunksMenu=pcall(function()
 return require('form_radial').new(UEHelpers,trunksRows(),function(i)selectAbsolute(vegetaFormStart+i)end,log,{key=Key.F1,enabled=function()return selectedFamily()=='Trunks'end,library='/Game/GokuTrunks/Runtime/GokuTrunksUILibrary',widget='/Game/GokuTrunks/UI/WBP_TrunksForms',retained='TrunksFormsRetained',portraits=false,unlocks=FormUnlocks,prepare=function(w)pcall(hideHeading,w,'Trunks');local ok,why=pcall(bindFamilyIcons,w,'VegetaTrunks',{VegetaTrunksBase='Mods/GokuMod/Icons/trunks_base.png',VegetaTrunksSSJ='Mods/GokuMod/Icons/trunks_ssj.png',VegetaTrunksSSJ2='Mods/GokuMod/Icons/trunks_ssj2.png'} --[[CLAUDE 3048 TRUNKS_SSJ_ICONS (user 27.11 20:02 pictures)]],'Trunks') --[[CLAUDE 3023 TRUNKS_BASE_ICON (user 27.11 18:06): the Trunks BASE card = his F3 hero picture (T_TRIcon_T_TrunksUser_Base as png)]];if not ok then log('RING_ICONS Trunks '..tostring(why))end;pcall(applyFileIcons,w,'Trunks');pcall(addFormFrames,w,'Trunks')end})
end)
if not trunksOK then log('Trunks form menusu: '..tostring(trunksMenu))end
-- Claude 2026-10-31 (user 22:22): Gohan F2 ring (own widget /Game/GokuGohan/UI/WBP_GohanForms); rows are the Vegeta data rows,
-- only VegetaGohan* enabled, so selection indices stay vegetaFormStart+i. GOHAN_ICON_BIND binds goku_vegeta_data portraits.
local function bindGohanIcons(w)
 local canvas=w:GetPropertyValue('KameButton'):GetContent();local pics=Vegeta.portraits or{}
 for i=0,canvas:GetChildrenCount()-1 do
  local c=canvas:GetChildAt(i)
  if c and c:IsValid()then
   local n=c:GetFName():ToString():match('^Form_(VegetaGohan%w+)$')
   if n and pics[n]then local tex=(n=='VegetaGohanBase'and fileTexture(GOHAN_BASE_FILE))or loadTexture(pics[n]);if tex and tex:IsValid()then pcall(function()c:GetContent():GetContent():SetBrushFromTexture(tex,true)end)end end
  end
 end
end
local function gohanRows()local rows={};for i,row in ipairs(Vegeta.forms)do rows[i]={name=row.name,title=row.title,multiplier=row.multiplier,disabled=(not row.name:find('^VegetaGohan'))or nil}end;return rows end
local gohanOK,gohanMenu=pcall(function()
 return require('form_radial').new(UEHelpers,gohanRows(),function(i)selectAbsolute(vegetaFormStart+i)end,log,{key=Key.F1,enabled=function()return selectedFamily()=='Gohan'end,library='/Game/GokuGohanAF2/Runtime/GokuGohanAF2UILibrary',widget='/Game/GokuGohanAF2/UI/WBP_GohanForms2',retained='GohanForms2Retained',portraits=false,unlocks=FormUnlocks,prepare=function(w)pcall(hideHeading,w,'Gohan');local ok,why=pcall(bindFamilyIcons,w,'VegetaGohan',GOHAN_FILES,'Gohan');if not ok then log('RING_ICONS Gohan '..tostring(why))end;pcall(addFormFrames,w,'Gohan')end})
end)
if not gohanOK then log('Gohan form menusu: '..tostring(gohanMenu))end
-- job 1240 (user 08:57 6 Nov): an older Gogeta / Vegito wheel pair WITHOUT the user's icon files (GOGETA_FILES / VEGITO_FILES) was
-- registered first and won the shared key route, so the newer pair below (with the icons) never opened. The old pair was removed.
-- Claude 2026-11-02 (user 22:53 fuzyon): Gogeta F1 form ring (own widget /Game/GokuGogeta/UI/WBP_GogetaForms); rows are the Vegeta data
-- rows, only VegetaGogeta* enabled, so selection indices stay vegetaFormStart+i.
local function gogetaRows()local rows={};for i,row in ipairs(Vegeta.forms)do rows[i]={name=row.name,title=row.title,multiplier=row.multiplier,disabled=(not row.name:find('^VegetaGogeta'))or nil}end;return rows end
local gogetaOK,gogetaMenu=pcall(function()
 return require('form_radial').new(UEHelpers,gogetaRows(),function(i)selectAbsolute(vegetaFormStart+i)end,log,{key=Key.F1,enabled=function()return selectedFamily()=='Gogeta'end,library='/Game/GokuGogetaAF2/Runtime/GokuGogetaAF2UILibrary',widget='/Game/GokuGogetaAF2/UI/WBP_GogetaForms2',retained='GogetaForms2Retained',portraits=false,unlocks=FormUnlocks,prepare=function(w)pcall(hideHeading,w,'Gogeta');local ok,why=pcall(bindFamilyIcons,w,'VegetaGogeta',GOGETA_FILES,'Gogeta');if not ok then log('RING_ICONS Gogeta '..tostring(why))end;pcall(addFormFrames,w,'Gogeta')end})
end)
if not gogetaOK then log('Gogeta form menusu: '..tostring(gogetaMenu))end
-- Claude 2026-11-02 (user 22:53 fuzyon): Vegito F1 form ring (own widget /Game/GokuVegito/UI/WBP_VegitoForms); rows are the Vegeta data
-- rows, only VegetaVegito* enabled, so selection indices stay vegetaFormStart+i.
local function vegitoRows()local rows={};for i,row in ipairs(Vegeta.forms)do rows[i]={name=row.name,title=row.title,multiplier=row.multiplier,disabled=(not row.name:find('^VegetaVegito'))or nil}end;return rows end
local vegitoOK,vegitoMenu=pcall(function()
 return require('form_radial').new(UEHelpers,vegitoRows(),function(i)selectAbsolute(vegetaFormStart+i)end,log,{key=Key.F1,enabled=function()return selectedFamily()=='Vegito'end,library='/Game/GokuVegitoAF2/Runtime/GokuVegitoAF2UILibrary',widget='/Game/GokuVegitoAF2/UI/WBP_VegitoForms2',retained='VegitoForms2Retained',portraits=false,unlocks=FormUnlocks,prepare=function(w)pcall(hideHeading,w,'Vegito');local ok,why=pcall(bindFamilyIcons,w,'VegetaVegito',VEGITO_FILES,'Vegito');if not ok then log('RING_ICONS Vegito '..tostring(why))end;pcall(addFormFrames,w,'Vegito')end})
end)
if not vegitoOK then log('Vegito form menusu: '..tostring(vegitoMenu))end
-- CLAUDE 2996 CANON_ICONS (user 26.11 14:16 'iconu olmayan canon formlari goster' + 14:35 pictures): the user's pictures (256 px face crops in
--  Mods/GokuMod/Icons) on the canon form cards (KKK.files: main.lua is at Lua's 200-local limit) that had only a model render crop; a missing file falls back to the old picture.
KKK.files={Kale={VegetaKaleBase='Mods/GokuMod/Icons/kale_base.png',VegetaKaleSSJ='Mods/GokuMod/Icons/kale_ssj.png',VegetaKaleBerserk='Mods/GokuMod/Icons/kale_berserk.png'},
 Caulifla={VegetaCauliflaBase='Mods/GokuMod/Icons/caulifla_base.png',VegetaCauliflaSSJ='Mods/GokuMod/Icons/caulifla_ssj.png',VegetaCauliflaSSJ2='Mods/GokuMod/Icons/caulifla_ssj2.png'},
 Kefla={VegetaKeflaBase='Mods/GokuMod/Icons/kefla_base.png',VegetaKeflaSSJ='Mods/GokuMod/Icons/kefla_ssj.png',VegetaKeflaSSJ2='Mods/GokuMod/Icons/kefla_ssj2.png'}}
-- job 1332: Kale / Caulifla / Kefla T form rings (KKK table above)
for _,h in ipairs(KKK.heroes)do local F=h[1]
 local ok,menu=pcall(function()
  local rows={};for i,row in ipairs(Vegeta.forms)do rows[i]={name=row.name,title=row.title,multiplier=row.multiplier,disabled=(not row.name:find('^Vegeta'..F))or nil}end
  return require('form_radial').new(UEHelpers,rows,function(i)selectAbsolute(vegetaFormStart+i)end,log,{key=Key.F1,enabled=function()return selectedFamily()==F end,library='/Game/Goku'..F..'/Runtime/Goku'..F..'UILibrary',widget='/Game/Goku'..F..'/UI/WBP_'..F..'Forms',retained=F..'FormsRetained',portraits=false,unlocks=FormUnlocks,prepare=function(w)pcall(hideHeading,w,F);local okI,why=pcall(bindFamilyIcons,w,'Vegeta'..F,KKK.files and KKK.files[F],F);if not okI then log('RING_ICONS '..F..' '..tostring(why))end;pcall(addFormFrames,w,F)end})
 end)
 if ok then KKK.menus[F]=menu else log(F..' form menusu: '..tostring(menu))end
end
-- Claude 2026-10-28: 13-slot costume grid (WBP_VegetaCostumes2). Per-form captions/portraits from goku_vegeta_data
-- (costume_labels / costume_portraits for the new source costumes); captions written only through FText(...).
-- Claude 2026-11-04 16:20 (in-game test): `sp and sp:match(...)` kept only the first capture (sub=nil -> concat error at the first F2);
-- page keys moved from PgDn/PgUp to . and , because PAGE UP already opens the 'Orijinal gorunus' menu (GokuVisualPreview).
-- Claude 2026-11-04 (user 10:44 'kostumleri her formda secebilelim', 11:11 option 1): with the DBSZ skeleton on, F2 shows the whole
-- outfit catalogue of the family (dbsz_parts.lua, job 713: clothes-only meshes the DBSZ avatar puts on the form's body), 28 per page,
-- Page Down / Page Up turn the page. The choice goes to Mods/GokuKameMenu/dbsz_outfit.txt (<Family>=<outfit id>); the game body keeps
-- its own costume unless the outfit is native to the form.
local DBSZParts=(function()local ok,t=pcall(require,'dbsz_parts');return ok and type(t)=='table'and t.families or{}end)()
local OUTFIT_FILE='Mods/GokuKameMenu/dbsz_outfit.txt'
local outfitPage,outfitCatalog=0,nil
local function dbszOn()local f=io.open('Mods/GokuKameMenu/dbsz_skeleton.txt','r');if not f then return true end;local a=f:read('*l');f:close();return a=='on'end
local function outfitFamily()local fam=selectedFamily();if fam=='MiniVegeta'then return nil end;return fam end
local function outfitList()
 local fam=outfitFamily();local P=fam and DBSZParts[fam];if not P or not P.outfits or #P.outfits==0 then return nil end
 return P.outfits,fam
end
local function outfitWrite(fam,id)
 local lines={};local f=io.open(OUTFIT_FILE,'r')
 if f then for l in f:lines()do local k=l:match('^(%w+)=');if k and k~=fam then lines[#lines+1]=l end end;f:close()end
 lines[#lines+1]=fam..'='..id
 f=io.open(OUTFIT_FILE,'w');if f then f:write(table.concat(lines,'\n')..'\n');f:close()end
end
local function outfitCurrent(fam)
 local f=io.open(OUTFIT_FILE,'r');if not f then return end
 for l in f:lines()do local k,v=l:match('^(%w+)=(%S+)');if k==fam then f:close();return v end end;f:close()
end
-- Claude 2026-11-12 job 1424c XF_COSTUMES: F2 page 2 = cross-form outfits (goku_xf_menu.lua; '.' / ',' toggle); a table field, no new main-chunk local
Vegeta.__xf=(function()local ok,m=pcall(require,'goku_xf_menu');if ok and type(m)=='table'then m.bind(Vegeta);return m end;pcall(log,'XF menu: '..tostring(m));return{view=function(_,c,r)return r,c end,pick=function()return nil end,locate=function()return nil end,turn=function()return false end,slot=function()return nil end,heading=function()end}end)()
local function prepareVegetaCostumes(w)
 pcall(setHeading,w,selectedFamily()=='Trunks'and'TRUNKS - KOSTUMLER'or selectedFamily()=='Gohan'and'GOHAN - KOSTUMLER'or selectedFamily()=='Gogeta'and'GOGETA - KOSTUMLER'or selectedFamily()=='Vegito'and'VEGITO - KOSTUMLER'or selectedFamily()=='Kale'and'KALE - KOSTUMLER'or selectedFamily()=='Caulifla'and'CAULIFLA - KOSTUMLER'or selectedFamily()=='Kefla'and'KEFLA - KOSTUMLER'or'VEGETA - KOSTUMLER')
 pcall(function()Vegeta.preload(nil,'Power')end)
 local form=session and Forms[session.index].name or'VegetaBase';local supported=Vegeta.source_profiles[form]or{}
 local labels=(Vegeta.costume_labels or{})[form]or{};local pics=(Vegeta.costume_portraits or{})[form]or{}
 local canvas=w:GetPropertyValue('KameButton'):GetContent()
 outfitCatalog=nil
 pcall(Vegeta.__xf.heading,w,form,setHeading,selectedFamily()) -- job 1424c XF_COSTUMES
 local list,fam=outfitList()
 if list and dbszOn()then
  outfitCatalog={list=list,fam=fam,form=form}
  local per=math.min(#Vegeta.costumes,28);local pages=math.max(1,math.ceil(#list/per));if outfitPage>=pages then outfitPage=0 end
  pcall(setHeading,w,string.upper(fam)..' - DBSZ KOSTUMLER '..(outfitPage+1)..'/'..pages..' (sonraki: .  onceki: ,)')
  local cur=outfitCurrent(fam)
  for i=0,canvas:GetChildrenCount()-1 do
   local child=canvas:GetChildAt(i)
   if child and child:IsValid()then
    local short=child:GetFName():ToString()
    for ci,row in ipairs(Vegeta.costumes)do
     local isCard,isCaption=short=='Form_'..row.name,short=='Caption_'..row.name
     if isCard or isCaption then
      local o=list[outfitPage*per+ci]
      child:SetVisibility(o and 0 or 1)
      if o and isCaption then child:SetText(FText((o.id==cur and '> 'or'')..o.label))end
      if o and isCard then
       local tex;local uf,us=o.forms and o.forms[1],nil
       local uses=o.uses or{}
       for _,u in ipairs(uses)do if u[1]==form then uf,us=u[1],u[2];break end end
       if not us and uses[1]then uf,us=uses[1][1],uses[1][2]end
       if uf and us then
        local pp=((Vegeta.costume_portraits or{})[uf]or{})[us]
        if pp then tex=loadTexture(pp)
        else local sp=(Vegeta.source_profiles[uf]or{})[us];local code,sub;if type(sp)=='string'then code,sub=sp:match('^BPCHR_(%d+)_(%d+)_');if not code then code,sub=sp:match('^CLB%d_BPCHR_(%d+)_(%d+)_')end end
         if code then local ci2;for k,r2 in ipairs(Vegeta.costumes)do if r2.name==us then ci2=k end end;local name='T_UI_Costume_'..code..'_'..sub..'_'..string.format('%03d',(ci2 or 1)-1);tex=loadTexture('/Game/GokuVegetaUI/Portraits/'..name..'.'..name)end
        end
       end
       if not(tex and tex:IsValid())then tex=loadTexture((Vegeta.portraits or{})[uf or form])end -- job 855
       if tex and tex:IsValid()then child:GetContent():GetContent():SetBrushFromTexture(tex,true)end
      end
     end
    end
   end
  end
  return
 end
 for i=0,canvas:GetChildrenCount()-1 do
  local child=canvas:GetChildAt(i)
  if child and child:IsValid()then
   local short=child:GetFName():ToString()
   for ci,row in ipairs(Vegeta.costumes)do
    local isCard,isCaption=short=='Form_'..row.name,short=='Caption_'..row.name
    if isCard or isCaption then
     local row,ci=Vegeta.__xf.view(form,ci,row) -- job 1424c XF_COSTUMES / job 1424d COSTUME_SCROLL (ci = the shown costume's own index)
     child:SetVisibility(supported[row.name]and 0 or 1)
     if supported[row.name]and isCaption then child:SetText(FText(labels[row.name]or row.title))end
     if supported[row.name]and isCard then
      local tex,path=nil,pics[row.name]
      if path then tex=loadTexture(path)
      else
       local code,sub=supported[row.name]:match('^BPCHR_(%d+)_(%d+)_')
       if not code then code,sub=supported[row.name]:match('^CLB%d_BPCHR_(%d+)_(%d+)_')end -- job 855: BLUE 2 / BLUE 3 cards were empty
       if code then local name='T_UI_Costume_'..code..'_'..sub..'_'..string.format('%03d',ci-1);tex=loadTexture('/Game/GokuVegetaUI/Portraits/'..name..'.'..name)end
      end
      if not(tex and tex:IsValid())then tex=loadTexture((Vegeta.portraits or{})[form])end -- job 855: e.g. MASTERED ULTRA EGO original
      if tex and tex:IsValid()then child:GetContent():GetContent():SetBrushFromTexture(tex,true)end
     end
    end
   end
  end
 end
end
local vegetaCostumeOK,vegetaCostumeMenu=pcall(function()
 return require('form_radial').new(UEHelpers,Vegeta.costumes,function(i)
  local c=outfitCatalog
  if c then
   local o=c.list[outfitPage*math.min(#Vegeta.costumes,28)+i];if not o then return end
   if not CostumeLock.unlocked(CostumeLock.outfitId(c.fam,o))and not CostumeLock.denied(CostumeLock.outfitId(c.fam,o))then return end -- job 1170 / 1400 buy
   outfitWrite(c.fam,o.id);log('DBSZ OUTFIT '..c.fam..' '..o.id..' '..tostring(o.label))
   pcall(function()require('goku_cloth_cue').cue('f2','outfit:'..tostring(c.fam)..':'..tostring(o.id))end) -- Claude 2026-11-21 job 2131 DB_CLOTH
   for _,u in ipairs(o.uses or{})do if u[1]==c.form then local idx;for k,r2 in ipairs(Vegeta.costumes)do if r2.name==u[2]then idx=k end end;if idx and Vegeta.selectCostume(idx,c.form)then CostumeMemory.remember(selectedFamily(),idx)end;break end end
   return
  end
  do local m=Vegeta.__xf.pick(session and Forms[session.index].name,i);if m==false then return end;if m then i=m end end -- job 1424c XF_COSTUMES
  do local fm=session and Forms[session.index].name;local r=Vegeta.costumes[i];if r and not CostumeLock.unlocked(CostumeLock.id(selectedFamily(),fm,r.name))and not CostumeLock.denied(CostumeLock.id(selectedFamily(),fm,r.name))then return end end -- job 1170 / 1400 buy
  if Vegeta.selectCostume(i,session and Forms[session.index].name)then CostumeMemory.remember(selectedFamily(),i);pcall(function()require('goku_cloth_cue').cue('f2',tostring(selectedFamily())..':'..tostring(session and Forms[session.index].name)..':'..tostring(i))end)end end,log,{key=Key.F2,enabled=function()return selectedFamily()=='Vegeta'or selectedFamily()=='MiniVegeta'or selectedFamily()=='Trunks'or selectedFamily()=='Gohan'or selectedFamily()=='Gogeta'or selectedFamily()=='Vegito'or selectedFamily()=='Kale'or selectedFamily()=='Caulifla'or selectedFamily()=='Kefla'end,library='/Game/GokuVegetaRevisionUI/Runtime/GokuVegetaRevisionUILibrary',widget='/Game/GokuVegetaRevisionUI/UI/WBP_VegetaCostumes2',retained='VegetaCostumes2Retained',portraits=false,prepare=(function()local ok,m=pcall(require,'goku_costume_scroll');return ok and type(m)=='table'and m or{wrap=function(_,fn)return fn end}end)().wrap('VegetaCostumes',function(w)prepareVegetaCostumes(w);pcall(CostumeLock.decorate,w,function(slot)local ci;for k,r in ipairs(Vegeta.costumes)do if r.name==slot then ci=k end end;if not ci then return end;if outfitCatalog then local o=outfitCatalog.list[outfitPage*math.min(#Vegeta.costumes,28)+ci];return o and CostumeLock.outfitId(outfitCatalog.fam,o)end;return CostumeLock.id(selectedFamily(),session and Forms[session.index].name,Vegeta.__xf.slot(session and Forms[session.index].name,ci)or slot)end)end,{rebind=true,order=function()return Vegeta.costumes end,skip=function()return outfitCatalog~=nil end,current=function()return Vegeta.effectiveCostume(session and Forms[session.index].name or'VegetaBase')end,locate=function(n)return Vegeta.__xf.locate(session and Forms[session.index].name,n)end,family=function()return selectedFamily()end}),hoverInfo=function(n)return CostumeLock.hoverFor(n)end}) -- job 1170 / job 1424d COSTUME_SCROLL / job 2200 hover panel
end)
if not vegetaCostumeOK then log('Vegeta kostum menusu: '..tostring(vegetaCostumeMenu))end
if vegetaCostumeOK and vegetaCostumeMenu.isOpen then
 local function turn(d)
  if not vegetaCostumeMenu.isOpen()then return end
  if not outfitCatalog then return end -- job 1424d COSTUME_SCROLL: '.' / ',' scroll the 15-card window (goku_costume_scroll)
  local pages=math.max(1,math.ceil(#outfitCatalog.list/math.min(#Vegeta.costumes,28)));outfitPage=(outfitPage+d)%pages
  vegetaCostumeMenu.close();vegetaCostumeMenu.open()
 end
 RegisterKeyBind(Key.OEM_PERIOD,function()Travel.queue(function()turn(1)end)end);RegisterKeyBind(Key.OEM_COMMA,function()Travel.queue(function()turn(-1)end)end) -- job 1534 KEY_THREAD: close / open of the menu on the game thread
end

-- Claude 2026-11-05 job 1170 COSTUME_LOCK universe (Shenron wish 4 picks from it; menus use the same ids). Uniform, no rarity.
local GOKU_TITLES={SDBHGoku="SDBH",SDBHGokuUT="SDBH UT",SDBHGokuAlt="SDBH ALT",SDBHGokuDmg="SDBH HASARLI",SDBHGokuDmg2="SDBH HASARLI 2",XenoGoku="XENO",XenoGokuAlt="XENO CEKET",XenoGokuDmg="XENO HASARLI",XenoGokuGT="XENO GT",XenoGokuDaima="XENO DAIMA",XenoGokuSSJ4="XENO SSJ4",GokuSquared="GOKU2 (SDBH)",GokuSquaredShirtless="GOKU2 USTSUZ",TimeBreakerGoku="TIME BREAKER",LegendGoku="LEGEND (DBT)",TimeBreakerBlack="TIME BREAKER BLACK",BlackKai="BLACK KAI",Original="ORIJINAL",OmniMan="OMNI MAN",Suit="TAKIM ELBISE",Viltrumite="VILTRUMITE",GrandPriest="GRAND PRIEST",ViltrumiteUI="VILTRUMITE UI",ViltrumiteUISign="VILTRUMITE UI 2",Casual="CASUAL",FROSTY="JJK",GPOutfit="GP OUTFIT",GalacticPatrol="GALACTIC PATROL",GokuBlackGi="GOKU BLACK GI",BattleArmor="BATTLE ARMOR",Miggate="MIGGATE NO SEIYA",Akatsuki="AKATSUKI",BlackSuit="BLACK SUIT",PM="PM GOKU",BardockArmor="BARDOCK ARMOR",BlackOutfit="BLACK OUTFIT",Daima="DAIMA",FnF="FNF",RaditzGi="RADITZ GI",RippedShirt="YIRTIK GI",Whis="WHIS GI",WrathDragon="WRATH OF DRAGON",Yardrat="YARDRAT",BlackRippedGi="BLACK YIRTIK GI",EOZ="END OF Z",Early2="EARLY 2",Early4="EARLY 4",Early5="EARLY 5",End="Z END",End1="Z END 1",GT="GT GI",GTNew="GT NEW",Jog="JOG",Mid="Z MID",BlackGiGV="BLACK GI 2",GPOutfitDamaged="GP OUTFIT HASARLI",GPOutfitDamaged2="GP OUTFIT HASARLI 2",BlackSuitDamaged="BLACK SUIT HASARLI",YardratGlasses="YARDRAT GOZLUK",BlackGiRingless="BLACK GI YUZUKSUZ",BlackGiRing="BLACK GI YUZUKLU",CrimsonMasked="CRIMSON MASKED",CrimsonFullPower="CRIMSON FULL POWER",CrimsonFullPowerAlt="CRIMSON FULL POWER ALT",CrimsonLegendary="CRIMSON LEGENDARY",CrimsonMasked2="CRIMSON MASKED2",CrimsonMaskedRose="CRIMSON MASKED ROSE",SupermanBlue="SUPERMAN BLUE",SupermanBlack="SUPERMAN BLACK",SupermanBlueNoCape="SUPERMAN BLUE PELERINSIZ",SupermanBlackNoCape="SUPERMAN BLACK PELERINSIZ",STPGoku="STP GOKU",DripGoku="DRIP GOKU",WorldCupGoku="WORLD CUP GOKU",DivineBlack="DIVINE BLACK",NeoEarly1="EARLY 1",NeoEarly3="EARLY 3",NeoPowerPole="POWER POLE",NeoEndSS3="Z END SSJ3",NeoEndSS3Dmg="Z END SSJ3 HASAR",NeoBelt="KEMERLI GI",NeoBeltDmg="KEMERLI GI HASAR",NeoBeltDmg2="KEMERLI GI HASAR 2",NeoNoBelt="KEMERSIZ GI",NeoNoBeltDmg="KEMERSIZ GI HASAR",NeoNoBeltDmg2="KEMERSIZ GI HASAR 2"}
CostumeLock.setUniverse(function()
 local out={}
 for _,r in ipairs(require('wardrobe').rows)do if not r.disabled then out[#out+1]={id=CostumeLock.id('Goku',nil,r.name),hero='Goku',title=GOKU_TITLES[r.name]or r.name,original=r.name=='Original'}end end
 for _,r in ipairs(Broly.costumes or{})do out[#out+1]={id=CostumeLock.id('Broly',nil,r.name),hero='Broly',title=r.title or r.name,original=r.name=='Original'}end
 local catalog=dbszOn()
 for _,row in ipairs(Forms)do local fam=familyOf(row.name)
  if fam=='Vegeta'or fam=='MiniVegeta'or fam=='Trunks'or fam=='Gohan'or fam=='Gogeta'or fam=='Vegito'or fam=='Kale'or fam=='Caulifla'or fam=='Kefla'then
   local P=DBSZParts[fam];local usesCatalog=catalog and fam~='MiniVegeta'and P and P.outfits and #P.outfits>0
   local sup=Vegeta.source_profiles[row.name]
   if sup and not usesCatalog then local labels=(Vegeta.costume_labels or{})[row.name]or{}
    for _,c in ipairs(Vegeta.costumes)do if sup[c.name]then out[#out+1]={id=CostumeLock.id(fam,row.name,c.name),hero=fam..' '..tostring(row.title or row.name),title=labels[c.name]or c.title or c.name,original=c.name=='Original'}end end
   end
  end
 end
 if catalog then for fam,P in pairs(DBSZParts)do if fam~='MiniVegeta'and P.outfits then for _,o in ipairs(P.outfits)do out[#out+1]={id=CostumeLock.outfitId(fam,o),hero=fam,title=o.label or o.id,original=CostumeLock.outfitOriginal(o)}end end end end
 return out
end)
pcall(function() -- worn locked costume on load -> Original (Broly preference file, DBSZ outfit choices)
 if not CostumeLock.enabled()then return end
 local f=io.open('Mods/GokuMod/broly_costume.txt','r');local b=f and f:read('*l');if f then f:close()end
 if b and b~=''and not CostumeLock.unlocked(CostumeLock.id('Broly',nil,b))then local w=io.open('Mods/GokuMod/broly_costume.txt','w');if w then w:write('Original');w:close()end;CostumeLock.revertToast();log('COSTUME_LOCK Broly '..b..' -> Original')end
 if dbszOn()then local fh=io.open(OUTFIT_FILE,'r');if fh then local lines,changed={},false
  for ln in fh:lines()do local l=ln;local fam,id=l:match('^(%w+)=(%S+)');local P=fam and DBSZParts[fam]
   if P and P.outfits then local o0,orig;for _,o in ipairs(P.outfits)do if o.id==id then o0=o end;if not orig and CostumeLock.outfitOriginal(o)then orig=o end end
    if o0 and not CostumeLock.unlocked(CostumeLock.outfitId(fam,o0))then changed=true;CostumeLock.revertToast();log('COSTUME_LOCK outfit '..fam..' '..id..' -> '..tostring(orig and orig.id));if orig then l=fam..'='..orig.id else l=nil end end
   end
   if l then lines[#lines+1]=l end
  end;fh:close()
  if changed then local w=io.open(OUTFIT_FILE,'w');if w then w:write(table.concat(lines,'\n')..(#lines>0 and'\n'or''));w:close()end end
 end end
end)
do local n,l=0,0;for _,e in ipairs(CostumeLock.all())do n=n+1;if not e.original and not CostumeLock.unlocked(e.id)then l=l+1 end end;log('COSTUME_LOCK ready: '..n..' costumes, '..l..' locked, switch '..(CostumeLock.enabled()and'on'or'off'))end
-- job 1400 (user 10:28): costume shop (500 crystals, goku_crystals) + MAXLEVEL: at the CC Goku level (the highest form tier, max orb
-- capacity) every costume of every hero opens once and for all. Checked every 5 s; stops after unlocking. One crystal probe line at start.
pcall(CostumeLock.initShop,UEHelpers,log)
if type(LoopAsync)=='function'then local probed=false
 LoopAsync(5000,function()
  if not CostumeLock.enabled()then return end
  if not probed then local okP,pawn=pcall(getPlayer,true);if okP and pawn then probed=true;pcall(function()local c=require('goku_crystals');local n,why=c.read();log('CRYSTALS probe: '..tostring(n)..(n==nil and(' ('..tostring(why)..')')or''))end)end end
  local need=FormUnlocks.required and FormUnlocks.required.CCGoku;local ok,cap=pcall(FormUnlocks.capacity) -- real capacity (Shenron form bypass must not count)
  if need and ok and tonumber(cap)and tonumber(cap)>=need then if CostumeLock.maxLevelUnlock()then log('COSTUME_LOCK MAXLEVEL: all costumes unlocked (capacity '..tostring(FormUnlocks.capacity())..')')end;return true end
 end)
end
local CostumeSave=require('goku_costume_save');CostumeSave.start(log)
-- Claude 2026-10-29 (user 11:06 'gokunun kostumlerindeki ikonlar yok'): picture cards. Each Form_<name> button holds
-- ScaleBox Fit_<name> -> Image Icon_<name>; the owned /Game/GokuCostumeIcons30/Icons/T_GC_<name> brush is bound here
-- (design-time brushes render empty in game). Missing icons keep an empty card with its caption.
local costumeIconLog
local function prepareGokuCostumeIcons(w)
 local canvas=w:GetPropertyValue('KameButton'):GetContent();local bound,missing=0,0
 for i=0,canvas:GetChildrenCount()-1 do
  local child=canvas:GetChildAt(i)
  if child and child:IsValid()then
   local name=child:GetFName():ToString():match('^Form_(%w+)$')
   if name then
    local ok=pcall(function()
     local path='/Game/GokuCostumeIcons31/Icons/T_GC_'..name;local tex=StaticFindObject(path..'.T_GC_'..name) -- job 1413b GOKU_AF_REAL: every icon (old + new) lives in GokuCostumeIcons31
     if not(tex and tex:IsValid())then error('missing')end
     local box=child:GetContent();local img=box:GetContent();img:SetBrushFromTexture(tex,true)
    end)
    if ok then bound=bound+1 else missing=missing+1 end
   end
  end
 end
 if not costumeIconLog then costumeIconLog=true;log('GOKU_COSTUME_ICONS bound='..bound..' missing='..missing)end
end
local wardrobeAPI
local costumeOK,costumeMenu=pcall(function()
    local Wardrobe=require('wardrobe')
    local AltMenu=(function()local okM,m=pcall(require,'goku_altbody_menu');return okM and type(m)=='table'and m or nil end)() -- Claude 2026-11-20 job 1899 GOKU_ALTBODY_F2
    local wheelRows=AltMenu and AltMenu.rows(Wardrobe.rows)or Wardrobe.rows -- job 1899: + the 3 ALTERNATIF body costumes (cards only exist while ALTERNATIF + SSJ)
    local function clothKey()local s='';pcall(function()local f=io.open('Mods/GokuMod/goku_body.txt','r');if f then s=f:read('*l')or'';f:close()end end);pcall(function()if wardrobeAPI and wardrobeAPI.selected then s=s..'|'..tostring(wardrobeAPI.selected())end end);return s end -- Claude 2026-11-21 job 2131 DB_CLOTH: the costume worn (body file + wardrobe)
    return require('form_radial').new(UEHelpers,wheelRows,function(index)
        local clothBefore=wardrobeAPI and clothKey()or nil -- job 2131
        do local ar=wheelRows[index];if AltMenu and ar and AltMenu.isAlt(ar.name)then AltMenu.choose(ar.name);log('ALTBODY_F2 secim: '..ar.name);index=1 end end -- job 1899: alt body costume = goku_body.txt + Original slot
        do local wr=Wardrobe.rows[index];if wr and not CostumeLock.unlocked(CostumeLock.id('Goku',nil,wr.name))and not CostumeLock.denied(CostumeLock.id('Goku',nil,wr.name))then return end end -- job 1170 / 1400 buy
        if not wardrobeAPI then
            wardrobeAPI=Wardrobe.new(function(path)
                local o=StaticFindObject(path)
                if o and o:IsValid() then return o end
                local package,name=path:match('^(.*)%.([^%.]+)$')
                local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
                return registry:GetAsset({ObjectPath=FName(path),PackageName=FName(package),PackagePath=FName(package:match('(.+)/[^/]+$')),AssetName=FName(name),AssetClass=FName('ObjectLibrary')})
            end,'Power',log)
        end
        wardrobeAPI.select(index);CostumeMemory.remember(selectedFamily(),index)
        pcall(function()require('goku_cloth_cue').cue('f2',tostring(selectedFamily())..':'..clothKey(),clothBefore and(tostring(selectedFamily())..':'..clothBefore)or nil)end) -- Claude 2026-11-21 job 2131 DB_CLOTH: a real F2 costume change = one clothing sound
    end,log,{key=Key.F2,enabled=function()return selectedFamily()=='Goku'or selectedFamily()=='Black'end,library='/Game/GokuCostumeIcons31/Runtime/GokuCostumeIcons31Library',widget='/Game/GokuCostumeIcons31/UI/WBP_GokuCostumes4',portraits=false,retained='GokuCostume4RadialRetained',prepare=(function()local ok,m=pcall(require,'goku_costume_scroll');return ok and type(m)=='table'and m or{wrap=function(_,fn)return fn end}end)().wrap('GokuCostumes',function(w)prepareGokuCostumeIcons(w);pcall(applyFileIcons,w,'GokuCostumes');if AltMenu then local okA,whyA=pcall(AltMenu.prepare,w,{family=selectedFamily(),form=session and Forms[session.index]and Forms[session.index].name,fileTexture=fileTexture,log=log});if not okA then log('ALTBODY_F2 '..tostring(whyA))end end;pcall(CostumeLock.decorate,w,function(n)if AltMenu and AltMenu.isAlt(n)then return nil end;return CostumeLock.id('Goku',nil,n)end)end,{order=Wardrobe.rows,label=function(n)local ar=AltMenu and AltMenu.BY[n];if ar then return ar.title end;return GOKU_TITLES[n]or n end,current=function()if AltMenu and AltMenu.active(selectedFamily(),session and Forms[session.index]and Forms[session.index].name)then return AltMenu.current()end;local i=CostumeMemory.data[selectedFamily()];local r=i and Wardrobe.rows[i];return r and r.name end,family=function()return selectedFamily()end}),hint='Kostum menusu: secime tikla; F3 secim, Escape iptal.',hoverInfo=function(n)return CostumeLock.hoverFor(n)end}) -- job 2200 COSTUME_PRICES: hover panel (name, passive, price)
end)
if not costumeOK then log('Kostum menusu baslatilamadi: '..tostring(costumeMenu)) end
CostumeMemory.wardrobe=function(index) -- COSTUME_MEMORY restore for Goku / Black
 if not wardrobeAPI then
  wardrobeAPI=require('wardrobe').new(function(path)
   local o=StaticFindObject(path)
   if o and o:IsValid() then return o end
   local package,name=path:match('^(.*)%.([^%.]+)$')
   local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
   return registry:GetAsset({ObjectPath=FName(path),PackageName=FName(package),PackagePath=FName(package:match('(.+)/[^/]+$')),AssetName=FName(name),AssetClass=FName('ObjectLibrary')})
  end,'Power',log)
 end
 wardrobeAPI.select(index)
end

-- Voice-language wheel shortcut removed at user request; saved voice preference retained.
local facePrefs=require('goku_face_preferences')
local idleFaceOK,idleFaceMenu=pcall(function()
 return require('goku_idle_face_menu').new(UEHelpers,facePrefs,log) -- IDLE_FACE_MENU (user 01.11 10:09): list with every expression (old radial had fixed buttons)
end)
if not idleFaceOK then log('Yuz menusu: '..tostring(idleFaceMenu))end

-- Claude 2026-10-22 (user 17:28): enemy skill wheel removed (Page Up / Mouse 5 free again). Old block in backups/before-claude-remove-enemy-skills-*.
local enemySkillOK,enemySkillMenu=false,nil

-- Native debug encounters: separate menu, independent of cosmetic/photo props.
local debugOK,debugError=pcall(function()
 local core=require('goku_debug_spawn_native').new(UEHelpers,log,{ -- COMPANIONS hooks: form power and the player's base power / skeleton
  multiplier=function(name) -- job 1538: fusion base checked before a companion's power
   -- Claude 2026-11-19 job 1548 COMPANION_PERF A: the gate here at most every 3 s (the 200 ms loop runs it every 3 s too) and a name -> row
   --  table (rows are switched in place, so the value read is always the live one; first row of a name wins as before)
   local now=os.clock();if FusionLimit.gate and(not FusionLimit.hookGateAt or now>=FusionLimit.hookGateAt or now<FusionLimit.hookGateAt-10)then FusionLimit.hookGateAt=now+3;pcall(FusionLimit.gate)end
   local map=FusionLimit.rowByName;if not map or FusionLimit.rowN~=#Forms then map={};for _,r in ipairs(Forms)do if map[r.name]==nil then map[r.name]=r end end;FusionLimit.rowByName=map;FusionLimit.rowN=#Forms end
   local r=map[name];if r then return r.multiplier end end,
  base=function() -- COMPANIONS2: the live base snapshot (contributions() gave HP 6)
   if session and session.base and tonumber(session.base.HealthMaximumPlayer)then -- job 1376 ZENKAI_STATS: companions keep the Zenkai-free base
    local z=1;pcall(function()z=tonumber(_G.GokuZenkaiStats.carried())or 1 end);if not(z>0)or z==1 then return session.base end
    local b={};for k,v in pairs(session.base)do b[k]=type(v)=='number'and v/z or v end;return b
   end
   local s=readState(getPlayer(true));local m=tonumber(s.TransformMultipler)or 1;if m<=0 then m=1 end
   local b={};for k,v in pairs(s)do if type(v)=='number'then b[k]=v/m end end;return b
  end,
  family=function()return selectedFamily()end, -- COMPANION_SKILLS player skill set at spawn
  allowed=function(name)return FormUnlocks.allowed(name)end, -- COMPANION_MENU level locks
  currentForm=function()return session and Forms[session.index]and Forms[session.index].name end, -- job 1425b RIVAL_FOLLOW: the player's current form
  playerSkeleton=function()local m=getPlayer(true):GetPropertyValue('Mesh');local s=m and m:IsValid()and m:GetPropertyValue('SkeletalMesh');s=s and s:IsValid()and s:GetPropertyValue('Skeleton');return s and s:IsValid()and s:GetFullName()or nil end})
 _G.GokuDebugCore=core -- job 763: training dummy uses the native spawner
 local menu=require('goku_debug_spawn_menu').new(UEHelpers,core,log)
 menu.start()
 do local ok,e=pcall(function()require('goku_companion_menu').new(UEHelpers,core,log).start()end);if not ok then log('COMPANION_MENU baslatilamadi '..tostring(e))end end -- COMPANION_MENU NUMPAD 3
end)
if not debugOK then log('DEBUG_MENU baslatilamadi '..tostring(debugError))end
-- Claude 2026-11-05 job 763 (user 00:03): FUN features (companion commands, rage, transform cover, hidden forms, dummy, dragon balls).
do local ok,e=pcall(function()
 local api={log=log,getPlayer=getPlayer,readState=readState,session=function()return session end,forms=Forms,familyOf=familyOf,
  currentForm=function()return session and Forms[session.index]and Forms[session.index].name end,
  transforming=function()local b=StaticFindObject('/Game/GokuForms/Runtime/GokuAssetLibrary.GokuRuntimeLibraryV22');return b and b:IsValid()and b:GetPropertyValue('bHasBlueprintClasses')==true and b:GetPropertyValue('bIsFullyLoaded')==true end,
  formUnlocks=FormUnlocks}
 function api.force(name)
  local idx;for i,r in ipairs(Forms)do if r.name==name and not r.disabled then idx=i;break end end
  if not idx or not session then return false,'form yok' end
  api.forceOnce=true;local ok2,why=pcall(apply,getPlayer(true),idx);api.forceOnce=false;return ok2,why
 end
 pcall(function()require('goku_extras_u').start(api)end) -- job 940 EXTRAS_U (fork U): loyalty, costume sets, weighted, time chamber, replay; _G.GokuExtraPower
 require('goku_fun').start(api)
end);if not ok then log('FUN baslatilamadi '..tostring(e))end end
pcall(function()require('goku_save_backup').run(log)end) -- Claude 2026-11-05 job 810 SAVE_BACKUP: once per game start, never blocks/throws


-- Run only after the existing LoadMap/settling guard, from the game-thread timer.
local function resumeBrolyTravel()
 if not BrolyTravel.pending then return end
 local actor=getPlayer(true);local buffer=actor:GetPropertyValue('SaveBuffer')
 if not buffer or not buffer:IsValid()then return end
 local current=readState(actor)
 if current.HealthPlayer<=0 or nativeActive(actor)or current.TransformMultipler<0 or current.TransformMultipler>2 then return end
 -- TRAVEL_VITALS (user 01.11 16:12, log 16:11:03 'Can=15/15 Ki=1/1' + SSJ restored as Base): the restore ran on the new world's native
 -- defaults before the save's stats and level were loaded, so the base snapshot became 15 HP and the level lock refused the form. It now
 -- waits (up to 45 s) until max HP / Ki are back to at least half of the pre-travel base and the form is unlocked again.
 do
  local p=BrolyTravel.pending;p.seenAt=p.seenAt or os.clock();local waited=os.clock()-p.seenAt
  if waited<45 then
   local why=(p.baseHP and current.HealthMaximumPlayer<p.baseHP*.5 and'hp')or(p.baseKi and current.KiMeterMaximum<p.baseKi*.5 and'ki')or(waited<20 and not FormUnlocks.allowed(p.name)and'lock')
   if why then if p.waitLogged~=why then p.waitLogged=why;log('TRAVEL_VITALS waiting for loaded stats ('..why..'): Can='..tostring(current.HealthMaximumPlayer)..' Ki='..tostring(current.KiMeterMaximum))end;return end
  end
 end
 local signature=table.concat({current.TransformMultipler,current.HealthMaximumPlayer,current.KiMeterMaximum,current.MeleeDamage,current.BigProjectileDamage,current.BeamDamage,tostring(buffer:GetPropertyValue('EnergyCapacity'))},'|')
 local remembered=BrolyTravel:settle(actor:GetFullName(),signature);if not remembered then return end
 local index=remembered.index;local allowed=FormUnlocks.allowed(remembered.name)
 -- FORM_TRAVEL: a locked / removed form falls back to that character's own base form
 local n=remembered.name;local baseName=n:find('^VegetaTrunks')and'VegetaTrunksBase'or n:find('^VegetaGohan')and'VegetaGohanBase'or n:find('^VegetaGogeta')and'VegetaGogetaBase'or n:find('^VegetaVegito')and'VegetaVegitoBase'or n:find('^VegetaKale')and'VegetaKaleBase'or n:find('^VegetaCaulifla')and'VegetaCauliflaBase'or n:find('^VegetaKefla')and'VegetaKeflaBase'or n:find('^VegetaMini')and'VegetaMini'or n:find('^Vegeta')and'VegetaBase'or n:find('^Broly')and'BrolyBase'or n:find('^Black')and'BlackBase'or'Base'
 if n=='VegetaBeast'then local i=require('goku_broly_travel').nearestVegeta(Forms,n);if i then baseName=Forms[i].name end end -- job 1482 BEAST_SHELF: nearest-power Vegeta form
 for _,row in ipairs(Forms)do if row.name==baseName and row.disabled then baseName='Base'end end -- SHELVED character -> Goku Base
 if not allowed or(Forms[index]and Forms[index].disabled)then for i,row in ipairs(Forms)do if row.name==baseName then index=i;break end end end
 local source=readEquipment(actor)
 travelRestoring=remembered
 local ok,why=pcall(apply,actor,index,{travel=true,vitals=current,source=source})
 travelRestoring=nil
 if not ok then error(why)end
 if session and session.index==index then log('FORM_TRAVEL restored '..Forms[index].name..' with fresh world stats')end
end

-- Claude 2026-11-07 job 1382 AUTO_BASE (user: 'canim 2.000.000... diye basliyor, SSJ'ye donup Base'e gecince 3.732.654... oluyor'): after a
--  load / travel nobody applied the current form's stack (Zenkai, treasure, passives) until the first form change, so Base showed the
--  raw stats. Once per world (after the LoadMap +3 s guard, LOAD_VITALS stats loaded, no FORM_TRAVEL pending, not vanilla) Base is
--  applied through the same apply() path; apply keeps the health / ki ratio. A lost session (respawn) is re-applied at most 3 times.
Travel.AutoBase={epoch=nil,tries=0,nextAt=0,since=0,runs=0}
function Travel.AutoBase.want()
 local A=Travel.AutoBase
 if session or Travel.blocked() or rawget(_G,'GokuVanilla') then return false end
 if rawget(_G,'GokuSaveSlotWait') and _G.GokuSaveSlotWait() then return false end -- job 2181 SAVE_SLOT: Base stack only once the save slot is known
 if A.epoch~=Travel.epoch then A.epoch=Travel.epoch;A.tries=0;A.nextAt=0;A.since=os.clock();A.runs=0;A.made=nil end
 if A.made then A.made=nil;A.tries=0;A.since=os.clock() end -- the session it made is gone (respawn): one more try
 return A.runs<3 and A.tries<10 and os.clock()>=A.nextAt and os.clock()-A.since<120
end
function Travel.AutoBase.run()
 local A=Travel.AutoBase
 local ok,why=pcall(function()apply(getPlayer(true),1)end)
 if session then A.made=true;A.runs=A.runs+1;log('AUTO_BASE: yuklemede Base form carpanlari uygulandi (Zenkai / hazine / pasifler)');return end
 if not ok then A.tries=A.tries+1;A.nextAt=os.clock()+5;if A.tries==1 or A.tries==10 then log('AUTO_BASE bekliyor: '..tostring(why))end end
end
-- F10 belongs exclusively to the appearance mod's aura toggle.
if type(LoopAsync)=="function" and type(ExecuteInGameThread)=="function" then
    local lastWatchError = nil
    LoopAsync(200, function()
        local fraction=PowerFraction.fraction()
        if pending or (not session and not auraOwner and fraction==1 and not BrolyTravel.pending and not Travel.AutoBase.want()) then return false end -- job 1382 AUTO_BASE
        Travel.arm()
        pending=true
        local queued, failure=pcall(function()
            ExecuteInGameThread(function()
                local watchT0=os.clock() -- CLAUDE 1840 EQUIP_TIMED: this game-thread body was not timed (no SLOW_LOOP / PERF entry)
                if auraOwner and auraOwner.stopping then
                    safeAura(function() releaseAura("gecikmeli tamamlanma") end)
                end
                if Travel.auraF4Tick then safeAura(function() Travel.auraF4Tick(session,getPlayer,nativeActive) end) end -- CLAUDE 2221 F4_BODYFIRE
                local ok, message=pcall(function()
                    local ph=Travel.equipPh or{};Travel.equipPh=ph;ph[1]=os.clock();ph[2]=nil;ph[3]=nil;ph[4]=nil;ph[5]=nil -- CLAUDE 2434 EQUIP_PHASES (UE4SS.log 23.11 01:40:01 'SLOW_LOOP main_equip 3677 ms' after a save load): phase clocks
                    resumeBrolyTravel()
                    ph[2]=os.clock()
                    if not session and fraction~=1 and not BrolyTravel.pending then apply(getPlayer(true),1)
                    elseif not session and not BrolyTravel.pending and Travel.AutoBase.want() then Travel.AutoBase.run() end -- job 1382 AUTO_BASE
                    ph[3]=os.clock() -- CLAUDE 2434
                    do local okW,eW=pcall(watchEquipment) -- CLAUDE 2342: a failing equipment watch no longer skips FORM_MASTERY / fusion / costume / reserve below
                        if okW then Travel.watchErr=nil elseif tostring(eW)~=Travel.watchErr then Travel.watchErr=tostring(eW);log('Otomatik takip bekliyor: '..Travel.watchErr..' (form / ustalik devam ediyor; job 2342)')end end
                    ph[4]=os.clock()
                    if os.clock()>=(FusionLimit.gateAt or 0)then FusionLimit.gateAt=os.clock()+3;local okF,whyF=pcall(function()FusionLimit.gate(session and getPlayer(true)or nil)end);if not okF and FusionLimit.gateErr~=tostring(whyF)then FusionLimit.gateErr=tostring(whyF);log('FUSION_BASE '..FusionLimit.gateErr)end end -- job 1538
                    do local okM,whyM=pcall(function()FormUnlocks.masteryTick(session and getPlayer(true)or nil)end);if not okM and FormUnlocks.masteryErr~=tostring(whyM)then FormUnlocks.masteryErr=tostring(whyM);log('FORM_MASTERY '..FormUnlocks.masteryErr)end end -- job 1539
                    CostumeSave.tick(UEHelpers.GetPlayerController())
                    ph[5]=os.clock() -- CLAUDE 2434
                    do local fok,fwhy=pcall(FusionLimit.tick);if not fok then log('FUSION_LIMIT '..tostring(fwhy))end end
                    if HealthReserve and not(GokuChargeRegen and GokuChargeRegen.active())then HealthReserve.tickCharge(UEHelpers.GetPlayerController())end -- job 1362
                    if reserveHud then local ok,e=pcall(reserveHud.update,UEHelpers.GetPlayerController(),HealthReserve.snapshot());if not ok then log('KALKAN_HUD '..tostring(e))end end
                end)
                pending=false
                do local d=os.clock()-watchT0 -- CLAUDE 1840 EQUIP_TIMED: in the PERF line as main_equip, and a SLOW_LOOP line at >= 100 ms
                    pcall(function()local s=Travel.sched.stats;local e=s.main_equip;if not e then e={t=0,n=0};s.main_equip=e end;e.t=e.t+d;e.n=e.n+1 end)
                    pcall(function() -- CLAUDE 2561 EQUIP_PHASES_60S (user 24.11 'yuku hafiflet'; PERF 'main_equip 595-660 ms / 300' = ~2 ms per run): the 2434 phase clocks
                        --  summed per minute -> one MAIN_EQUIP_PHASES line naming the part that costs (measurement only, nothing else changes)
                        local p=Travel.equipPh or{};local A=Travel.equipAcc2561;local now=os.clock()
                        if not A or now<A.at then A={n=0,t=0,ph={0,0,0,0,0,0},at=now};Travel.equipAcc2561=A end
                        A.n=A.n+1;A.t=A.t+d;local e=watchT0+d
                        local marks={watchT0,p[1],p[2],p[3],p[4],p[5]}
                        for i=1,5 do local a,b=marks[i],marks[i+1];if a and b and b>=a then A.ph[i]=A.ph[i]+(b-a)end end
                        local last=p[5]or p[4]or p[3];if last and e>=last then A.ph[6]=A.ph[6]+(e-last)end
                        if now-A.at>=60 then
                            log(string.format('MAIN_EQUIP_PHASES 60 s: %d runs %.0f ms | aura %.0f, travel restore %.0f, form apply / auto base %.0f, equipment watch %.0f, fusion / mastery / costume %.0f, reserve / rest %.0f ms (job 2561)',
                                A.n,A.t*1000,A.ph[1]*1000,A.ph[2]*1000,A.ph[3]*1000,A.ph[4]*1000,A.ph[5]*1000,A.ph[6]*1000))
                            Travel.equipAcc2561={n=0,t=0,ph={0,0,0,0,0,0},at=now}
                        end
                    end)
                    if d>=(Travel.SLOW_LOOP or .1)and Travel.slow then pcall(Travel.slow,'main_equip (200 ms equipment watch)',d)
                        pcall(function()local p=Travel.equipPh or{};local e=watchT0+d;local function span(a,b)return(a and b and b>=a)and(b-a)*1000 or -1 end
                            log(string.format('MAIN_EQUIP_SLOW %.0f ms: aura %.0f, travel restore %.0f, form apply / auto base %.0f, equipment %.0f, fusion / mastery / costume %.0f, reserve / rest %.0f (job 2434; -1 = not reached)',
                                d*1000,span(watchT0,p[1]),span(p[1],p[2]),span(p[2],p[3]),span(p[3],p[4]),span(p[4],p[5]),span(p[5]or p[4]or p[3],e)))end)
                    end
                end
                if ok then lastWatchError=nil
                elseif tostring(message)~=lastWatchError then
                    lastWatchError=tostring(message); log("Otomatik takip bekliyor: " .. lastWatchError)
                end
            end)
        end)
        if not queued then pending=false; log("Takip kuyrugu hatasi: " .. tostring(failure)) end
        return false
    end)
else log("LoopAsync/ExecuteInGameThread yok; otomatik ekipman takibi kullanilamaz.") end
-- Claude 2026-10-18 crash fix: menu libraries are loaded while the game boots, not on the first F1/F6/HOME
-- press in gameplay (a load from a UE4SS game-thread callback can land on an animation worker thread and crash).
if type(ExecuteWithDelay)=="function" and type(ExecuteInGameThread)=="function" then
    ExecuteWithDelay(5000,function() pcall(function() ExecuteInGameThread(function()
        if reserveHud then local ok,e=pcall(reserveHud.preload);if not ok then log('KALKAN_HUD onyukleme '..tostring(e))end end
        local cOK,cErr=pcall(CostumeSave.preload);if not cOK then log('COSTUME_SAVE preload '..tostring(cErr))end
        local n=0
        for _,m in ipairs({radialOK and formRadial or false,blackRadialOK and blackRadial or false,brolyRadialOK and brolyRadial or false,brolyCostumeOK and brolyCostumeMenu or false,costumeOK and costumeMenu or false,settingsOK and settingsMenu or false,idleFaceOK and idleFaceMenu or false,enemySkillOK and enemySkillMenu or false}) do
            if m and m.preload then local ok,why=pcall(m.preload);if ok then n=n+1 else log("Menu onyukleme: "..tostring(why)) end end
        end
        log("Menu kutuphaneleri acilista yuklendi: "..n)
    end) end) end)
end
log("GokuMod yuklendi. F1 karakter / F2 form / F3 kostum / F4 aura; ilk secimde otomatik hazirlik; zirh/orb degisimi secili forma otomatik uygulanir. Mod reload ONCESI F4 ile Base'e don.")

-- Owned freeze-frame photography (INSERT); keeps native power/time values intact.
do local ok,p=pcall(function()require("goku_photo_mode").new(UEHelpers,log).start()end);if not ok then log("PHOTO unavailable: "..tostring(p))end end

-- NPC-only world difficulty; independent of player form selection.
do local ok,e=pcall(function()require("goku_npc_power").start(UEHelpers,log)end);if not ok then log("NPC_POWER startup: "..tostring(e))end end
-- Claude 2026-11-12 job 1416v VEGETA_AF2: F1 Vegeta ring = /Game/GokuVegetaAF2/UI/WBP_VegetaForms4 (+ AF SSJ9 / SSJ9 FP / SSJ12 cards)
-- Claude 2026-11-12 job 1418g GOHAN_AF2: Gohan AF SSJ6 (1.92e18 = Goku SSJ6), F1 Gohan ring = /Game/GokuGohanAF2/UI/WBP_GohanForms2
-- Claude 2026-11-12 job 1418b BROLY_UL: F1 Broly ring = /Game/GokuBrolyAF2/UI/WBP_BrolyFormsAF2 (+ ULTRA LEGENDARY card)
-- Claude 2026-11-12 job 1418j GOGETA_AF2: Gogeta AF SSJ5..SSJ10 (+SSJ7 PRE, SSJ9 FP) = Goku x5e7, SSJ9 = SSJ8 x50, SSJ9 FP = SSJ9 x20; F1 ring = /Game/GokuGogetaAF2/UI/WBP_GogetaForms2
-- Claude 2026-11-12 job 1418k VEGITO_AF2: Vegito AF SSJ5..SSJ10 (+SSJ7 PRE, SSJ9 FP) = Goku x5e7, SSJ9 = SSJ8 x50, SSJ9 FP = SSJ9 x20; F1 ring = /Game/GokuVegitoAF2/UI/WBP_VegitoForms2
-- Claude 2026-11-12 job 1419v VEGETA_COSTUMES3: 34 new Vegeta per-form costumes in goku_vegeta_data.lua (/Game/GokuVegetaCos3, ZZ_GokuVegetaCos3_P)
-- Claude 2026-11-12 job 1419w HERO_COSTUMES4: 49 new Gohan/Trunks/Kale/Kefla/Vegito per-form costumes in goku_vegeta_data.lua (/Game/GokuHeroCos4, ZZ_GokuHeroCos4_P)
-- Claude 2026-11-12 job 1420b BROLY_HEADS2: F2 Broly costume grid = /Game/GokuBrolyHeads2/UI/WBP_BrolyCostumes3 (+SDBH / DARK BROLY / CRIMSON MASKED / CRIMSON FP), 8 columns
-- Claude 2026-11-12 job 1429b GOKU_TB_SSJ4: GokuTBSSJ4 / TB staff added (comment after the final statement)
-- Claude 2026-11-12 job 1424c XF_COSTUMES: cross-form outfits (goku_vegeta_data XF<key> rows) on F2 page 2
-- Claude 2026-11-12 job 1424c XF_VEGETA: Vegeta new outfits on every form (TAKIM ELBISE 29/31, TAKIM HASARLI 29/31, CC VEGETA 29/31, CC VEGETA DBS 29/31, XENO 29/31, XENO DAIMA 29/31, XENO GT 29/31, CRIMSON MASKED 29/31)
-- Claude 2026-11-12 job 1424c XF_GOHAN: Gohan new outfits on every form (XENO 15/15, XENO CEKETSIZ 15/15, XENO SAIYAMAN 15/15, XENO MOR GI 15/15, GOHAN BLACK 15/15, BLACK WARRIOR 14/15)
-- Claude 2026-11-12 job 1424c XF_TRUNKS: Trunks new outfits on every form (XENO 12/12, XENO CEKETSIZ 12/12, XENO UGM 12/12, CRIMSON MASKED 12/12, SDBH 12/12, SDBH MAHKUM 12/12)
-- Claude 2026-11-12 job 1424c XF_KALE: Kale new outfits on every form (KALE BLACK 3 13/13, KALE BLACK 4 13/13)
-- Claude 2026-11-12 job 1424c XF_KEFLA: Kefla new outfits on every form (CRIMSON MASKED 16/16, CRIMSON MASKED FP 16/16)
-- Claude 2026-11-12 job 1430b NO_UL: (user 12:45 'Broly ultra legendary formunu cikar') Broly ULTRA LEGENDARY removed: goku_broly_data row disabled (F1 card hidden by form_radial, apply / unlocks refuse it), portrait entry removed
-- Claude 2026-11-12 job 1424d COSTUME_SCROLL: F2 costume menus (Goku / Black, Broly, Vegeta-data heroes) show 15 cards (5 x 3), mouse wheel = one row, . / , = one page (goku_costume_scroll.lua); the Vegeta grid is one list per form (goku_xf_menu.lua)
-- Claude 2026-11-12 job 1424e COSTUME_SCROLL2: F2 costume lists grouped by series (XENO / SDBH / CRIMSON ...), locked cards tagged with the shop price, F2 opens on the worn costume row (costume_scroll.txt)
