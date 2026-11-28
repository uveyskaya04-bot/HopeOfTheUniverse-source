-- Claude 2026-11-05 jobs 880-889 (user 14:11 'not et dedigim butun fikirleri teker teker kur'): COMBAT_SKILLS hub (GokuKameMenu state).
-- One 50 ms game-thread loop for the new combat skills; every feature lives in its own goku_cs_<name>.lua and is skipped when missing.
--  Alt+1 GENKIDAMA (hold, release = throw)   Alt+2 SOLAR FLARE   Alt+3 FORM FINISHER (enemy < 10 %)   Alt+4 COUNTER (after a dodge)
--  automatic: AFTERIMAGE on a dodge, KI CHARGE BOOST (native ki charge to full -> next attack x2), beam steering (kamehameha_engine)
-- Off per feature: Mods/GokuKameMenu/combat_<name>.txt = off (genkidama, solarflare, finisher, counter, afterimage, kicharge, steer).
local Travel=require('goku_travel_guard')
local L=require('goku_cs_lib')
local M={FEATURES={'goku_cs_dodge','goku_cs_kicharge','goku_cs_afterimage','goku_cs_counter','goku_cs_punch', -- CLAUDE 2440 SHELF_CLEAN: Genkidama (Alt+1), Solar Flare (Alt+2), finisher (Alt+3) removed (shelved since job 1150); counter kept (Gogeta passive)
 'goku_cs_hero2','goku_cs_hero3','goku_cs_hero4','goku_cs_hero5','goku_cs_mercy'}} -- job 2213 MERHAMET: + goku_cs_mercy -- job 1397 HERO_PASSIVES2: + goku_cs_hero2..5 (missing ones skipped) -- job 1377 PUNCH_TIERS: + goku_cs_punch
local mods={};local errs={}
M.events={}
function M.emit(name,data)for _,m in ipairs(mods)do local f=m.on and m.on[name];if f then local ok,e=pcall(f,data);if not ok and errs[m.name..name]~=tostring(e)then errs[m.name..name]=tostring(e);L.log('COMBAT '..m.name..' '..name..' '..tostring(e))end end end end
local keyCache={}
local function down(pc,n)local k=keyCache[n];if not k then k={KeyName=FName(n)};keyCache[n]=k end;local ok,d=pcall(function()return pc:IsInputKeyDown(k)end);return ok and d==true end
local DIGITS={'One','Two','Three','Four','Five','Six','Seven','Eight','Nine'}
local was={}
function M.start(helpers,logger)
 L.log=logger or L.log
 for _,n in ipairs(M.FEATURES)do
  local ok,m=pcall(require,n)
  if ok and type(m)=='table'then m.name=n;mods[#mods+1]=m;if m.init then pcall(m.init,M,L)end
  elseif not tostring(m):find('not found',1,true)then L.log('COMBAT module '..n..': '..tostring(m))end
 end
 Travel.listen(function()L.slowTick(true);for _,m in ipairs(mods)do if m.reset then pcall(m.reset)end end end)
 Travel.loop(50,function()
  L.slowTick(false)
  do local now=os.clock();if not M.profAt then M.profAt=now end -- Claude 2026-11-14 job 1490 COMBAT_PERF: one line per 60 s, the 4 most expensive skills
   if now-M.profAt>=60 or now<M.profAt then M.profAt=now;local r={};for n,v in pairs(M.prof or{})do r[#r+1]={n,v}end;table.sort(r,function(a,b)return a[2]>b[2]end)
    local s={};for i=1,math.min(4,#r)do s[#s+1]=string.format('%s %.0f ms',(tostring(r[i][1]):gsub('^goku_cs_','')),r[i][2]*1000)end;if #s>0 and(M.profN or 0)<60 then M.profN=(M.profN or 0)+1;L.log('COMBAT_PERF 60 s: '..table.concat(s,', '))end;M.prof={} end end
  local pc=helpers.GetPlayerController();if not L.valid(pc)then return end
  local pawn;pcall(function()pawn=pc:K2_GetPawn()end);if not L.valid(pawn)then return end
  local owner=L.prop(pawn,'PlayerReference');if not L.valid(owner)then owner=pawn end
  local ctx={pc=pc,pawn=pawn,owner=owner,now=os.clock(),menu=L.prop(pc,'bShowMouseCursor')==true or Travel.cameraActive()}
  ctx.form=L.form();ctx.hero=L.hero(ctx.form);ctx.locked=L.locked(pawn,owner)
  -- Alt + digit edges (held state too, for Genkidama)
  local alt=not ctx.menu and(down(pc,'LeftAlt')or down(pc,'RightAlt'))
  ctx.alt={};ctx.altEdge={}
  for i=1,4 do local d=alt and down(pc,DIGITS[i]);ctx.alt[i]=d;ctx.altEdge[i]=d and not was[i];was[i]=d end
  do local okKB,KB=pcall(require,'goku_keybinds');if okKB and KB.overridden('counter')then local d=not ctx.menu and down(pc,KB.ue('counter'))and KB.modsHeld(pc,'counter',down);ctx.altEdge[4]=d and not was.kb4;was.kb4=d end end -- CLAUDE 2650 KEYBINDS: changed counter key (live; no file = Alt+4)
  M.ctx=ctx
  for _,m in ipairs(mods)do
   if m.tick then local t0=os.clock();local ok,e=pcall(m.tick,ctx);M.prof=M.prof or{};M.prof[m.name]=(M.prof[m.name]or 0)+(os.clock()-t0) -- job 1490 COMBAT_PERF
    if not ok then
     if errs[m.name]~=tostring(e)then errs[m.name]=tostring(e);L.log('COMBAT '..m.name..' '..tostring(e))end
     if Travel.report and Travel.report(m.name,e)then m.tick=nil end -- job 1001: 20 errors / 60 s -> this skill stops for the session
    end
   end
  end
 end)
 local names={};for _,m in ipairs(mods)do names[#names+1]=m.name:gsub('^goku_cs_','')end
 L.log('COMBAT_SKILLS ready: '..table.concat(names,', '))
end
return M
