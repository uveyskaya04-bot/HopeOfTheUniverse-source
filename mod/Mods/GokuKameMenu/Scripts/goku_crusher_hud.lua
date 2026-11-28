-- Claude 2026-11-01 (user 17:19 'colossal blast broly seciliyken iconu bizim sectigimiz gibi ama menuden cikinca oyunda vanilla icona
-- donuyor'): CRUSHER_HUD. With the Broly family the in-game active Ki slot (Player_HUD KiSelect) shows the PLANET CRUSHER hexagon
-- whenever the native slot image is the Colossal Blast one (the native SetSlotImages writes the vanilla picture back on every change).
-- CLAUDE 2411 HUD_PERF (coordinator 23.11, UE4SS.log 23:59:39 'SLOW_LOOP goku_crusher_hud 1599 ms', CRUSHER_HUD_PERF '1606 ms, of which 0 HUD
--  scans'): that session started 23:58 in the MAIN MENU, before job 2410 (Spirit Bomb) was installed (00:22), so it was the 2409 file; 0 HUD
--  scans = the time was in the form check (special_beams.form(): its FIRST call of the session resolves every form marker with
--  StaticFindObject, and a miss costs 15-40 ms in this UE4SS build - see goku_skill_preload job 1950). Now:
--  * the CRUSHER_HUD_PERF line splits the time: form check / textures / HUD scans; the first form check of a session that takes > 50 ms
--    writes one CRUSHER_HUD_SLOW line (so the next log names the cause);
--  * the Planet Crusher texture look-up that misses (pak missing) is retried at most every 10 s (was: every tick with Broly);
--  * the Spirit Bomb PNG: only the cached texture is used per tick; goku_spirit_bomb imports it once, failed imports back off 5 -> 120 s.
local M={formMs=0,texMs=0,formN=0} -- CLAUDE 2413 HUD_DEFER below
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local hud,image,scanAt,seen,owned=nil,nil,0,{},false
local function isColossal(name)
 if type(name)~='string'then return false end
 if M.menuTexture and name==M.menuTexture then return true end
 return name:lower():find('colossal',1,true)~=nil
end
-- job 1022 PERF: special.form() walks every form marker in Base (about 10 ms); the Broly check is cached for 1 s and the
-- Planet Crusher texture is looked up once.
local brolyAt,brolyV,texC=0,false,nil
local gokuV=false -- CLAUDE 2410 SPIRIT_BOMB: Goku -> the SPIRIT BOMB hexagon (goku_spirit_bomb PNG)
local function tick(log)
 local special=require('special_beams')
 local now=os.clock()
-- CLAUDE 2413 HUD_DEFER: the HUD scan comes FIRST; the form check (special_beams.form) runs only once a Player_HUD is in the viewport
-- (UE4SS.log 01:22:55: the first check in the MAIN MENU took 1506 ms, right before UE4SS built its hash tables; later checks ~0.2 ms)
 if not valid(image)or not valid(hud)or not hud:IsInViewport()then
  image=nil;hud=nil
  if os.clock()<scanAt then return end
  -- job 1534 PERF (UE4SS.log 18.11: CRUSHER_HUD 1.5-3.1 s per 60 s): FindAllOf walks every UObject; a scan that finds no HUD in the
  --  viewport waits longer each time (2 -> 4 -> 8 -> 10 s), a found HUD resets it to 2 s
  local t0=os.clock()
  for _,w in ipairs(FindAllOf('Player_HUD_C')or{})do if valid(w)and w:IsInViewport()then hud=w;image=prop(w,'KiSelect');break end end
  M.scanN=(M.scanN or 0)+1;M.scanMs=(M.scanMs or 0)+(os.clock()-t0)*1000
  if valid(image)then M.back=2 else M.back=math.min(10,(M.back or 1)*2)end;scanAt=os.clock()+M.back
  if not valid(image)then return end
 end
 if now>=brolyAt then
  brolyAt=now+1;local f0=os.clock()
  brolyV=special.family(special.form())=='Broly';gokuV=false;if not brolyV then pcall(function()gokuV=require('goku_spirit_bomb').active()end)end
  local dt=(os.clock()-f0)*1000;M.formMs=M.formMs+dt;M.formN=M.formN+1 -- CLAUDE 2411 HUD_PERF
  if dt>50 and(M.slowN or 0)<5 then M.slowN=(M.slowN or 0)+1;log(string.format('CRUSHER_HUD_SLOW form check %.0f ms (special_beams.form / goku_spirit_bomb.active; first of the session = form-marker look-ups)',dt))end
 end
 local broly=brolyV
 if not broly and not gokuV then owned=false;return end -- CLAUDE 2410 SPIRIT_BOMB
 local brush=prop(image,'Brush');local res=brush and brush.ResourceObject
 local name;pcall(function()name=res:GetFName():ToString()end)
 if name and not seen[name]and(#seen<12)then seen[name]=true;seen[#seen+1]=name;log('CRUSHER_HUD Broly slot image '..name)end
 if gokuV and not broly then -- CLAUDE 2410 SPIRIT_BOMB
  local SB=require('goku_spirit_bomb');if SB.isOwnTexture(res)then return end
  local t=SB.cachedTexture and SB.cachedTexture()
  if not valid(t)then local t0=os.clock();t=SB.texture(log);M.texMs=M.texMs+(os.clock()-t0)*1000 end -- CLAUDE 2411: import once, backed off in goku_spirit_bomb
  if not valid(t)then return end
  if isColossal(name)or name=='T_Hex_PlanetCrusher'then image:SetBrushFromTexture(t,false);if not owned then owned=true;log('CRUSHER_HUD SPIRIT BOMB icon set (was '..tostring(name)..')')end end
  return
 end
 if not valid(texC)then if now<(M.texRetry or 0)then return end;local t0=os.clock();texC=special.texture('T_Hex_PlanetCrusher');M.texMs=M.texMs+(os.clock()-t0)*1000;if not valid(texC)then M.texRetry=now+10 end end -- CLAUDE 2411
 local tex=texC;if not valid(tex)then return end
 if name=='T_Hex_PlanetCrusher'then return end
 if isColossal(name)or(name and name:find('^Texture2D_')and require('goku_spirit_bomb').isOwnTexture(res))then image:SetBrushFromTexture(tex,false);if not owned then owned=true;log('CRUSHER_HUD PLANET CRUSHER icon set (was '..name..')')end end
end
function M.start(log)
 local Travel=require('goku_travel_guard')
 Travel.listen(function()hud=nil;image=nil;owned=false;scanAt=0;brolyAt=0;texC=nil;M.texRetry=nil end)
 Travel.loop(300,function()
  local t0=os.clock();local ok,why=pcall(tick,log);M.tickMs=(M.tickMs or 0)+(os.clock()-t0)*1000
  if not ok and M.lastError~=tostring(why)then M.lastError=tostring(why);log('CRUSHER_HUD '..M.lastError)end
  local now=os.clock();if not M.perfAt then M.perfAt=now end -- job 1534: one line per 60 s while it costs > 0.5 s (where the time goes)
  if now-M.perfAt>=60 or now<M.perfAt then if(M.tickMs or 0)>500 and(M.perfN or 0)<20 then M.perfN=(M.perfN or 0)+1;log(string.format('CRUSHER_HUD_PERF 60 s: %.0f ms, of which %d HUD scans %.0f ms, %d form checks %.0f ms, textures %.0f ms (job 2411)',M.tickMs,M.scanN or 0,M.scanMs or 0,M.formN,M.formMs,M.texMs))end;M.perfAt=now;M.tickMs=0;M.scanN=0;M.scanMs=0;M.formN=0;M.formMs=0;M.texMs=0 end
  return false end)
end
return M
