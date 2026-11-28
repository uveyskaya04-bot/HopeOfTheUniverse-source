-- Claude 2026-11-23 job 2410 SPIRIT_BOMB (user 00:10, GIF of the Spirit Bomb: 'bunu Goku seciliyken Broly'de yaptigimiz gibi Colossal Blast'a
--  yerlestir'). With Goku selected (Goku family, NOT the Vegeta*-based Gohan / Gogeta / Vegito / Trunks forms) the native Colossal Blast
--  becomes SPIRIT BOMB, the same way Broly's Colossal Blast is PLANET CRUSHER (goku_colossal tint + special_beam_menu card + goku_crusher_hud):
--   * charge ball (EnergyChargeColo, NS_Energy_Charge): HDR cyan-white User.ColorEnergy -> a white core; a SECOND instance of the same
--     system is attached to it as a soft cyan HALO (x HALO_K size, dim colour) that grows with the charge (job 189 growth unchanged);
--   * thrown ball (ColossalBangProjectile Niagara) the same core colour + its own halo; Niagara2 (NS_Fx_Explosion04, trail / blast)
--     User.Color cyan-white;
--   * BLAST SELECT: SPIRIT BOMB hexagon (Mods/GokuKameMenu/Icons/spirit_bomb_hex.png, our own render, runtime ImportFileAsTexture2D,
--     rooted) over the native Colossal hexagon + TITLE 'SPIRIT BOMB' while hovered; in-game Ki slot shows the same hexagon.
--  Damage, size, growth, sounds, animation: unchanged. Broly keeps PLANET CRUSHER, everyone else the native Colossal Blast.
--  Off: Mods/GokuKameMenu/spirit_bomb.txt = off (everything back to the native Colossal Blast for Goku).
-- CLAUDE 2411 SB_PERF (coordinator 23.11: UE4SS.log PERF 'goku_crusher_hud 1599.0ms/10' - that log was written BEFORE 2410 was installed,
--  so not this file; hardened anyway): the PNG is imported ONCE (cached + rooted), a failed import waits 5 -> 10 -> 20 -> 40 -> 80 -> 120 s
--  (never per tick); the halo's user params are written only when its size changed > 1 % (colour / lifetime once per component);
--  M.ms / M.calls count the time spent here (shown in CRUSHER_HUD_PERF).
-- CLAUDE 2413 SB_RELEASE (user 01:24 video 'attiktan sonra bile elimde kaliyor'; UE4SS.log 01:23:52 'shot: halo=false ... component x1.00'):
--  the charge halo (2nd NS_Energy_Charge copy on EnergyChargeColo) was never removed after the throw - the native charge ball is hidden by
--  the game, our copy stayed (60 s lifetime) = the big white ball left above Goku. Now the charge halo is removed: on the throw (projectile
--  spawn), when the native ball component is no longer active, when the charge has not grown for HOLD_MAX s, when Goku is no longer the
--  selected hero, on charge end / travel (as before). The projectile halo is attached AFTER the spawn (in the pre-spawn hook the projectile's
--  Niagara has no asset yet = halo=false, scale x1.00): M.shotTick retries up to 30 x 0.1 s, reads the component scale then, and removes it
--  when the projectile's Niagara stops / the actor is destroyed or hidden.
local M={HOLD_MAX=8,SHOT_TRIES=30,ms=0,calls=0,FILE='Mods/GokuKameMenu/spirit_bomb.txt',HEX_FILE='Mods/GokuKameMenu/Icons/spirit_bomb_hex.png',TITLE='SPIRIT BOMB',
 CORE={R=60,G=100,B=115,A=1},   -- native (1,1,100) deep blue -> cyan-white, bright enough to burn out to a white core
 HALO={R=2.5,G=14,B=26,A=1},    -- soft light-blue glow layer
 HALO_K=1.75,                   -- halo size = ball size x 1.75
 BLAST={R=.55,G=.92,B=1,A=1}}   -- trail / explosion User.Color (Broly: dark green .03,.32,.06)
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local onCache,onAt=nil,-1e9
function M.on()
 local now=os.clock();if onCache~=nil and now-onAt<1 and now>=onAt then return onCache end;onAt=now
 local v;pcall(function()local fh=io.open(M.FILE,'r');if fh then v=fh:read('*l');fh:close()end end)
 onCache=not(type(v)=='string'and v:lower():match('^%s*off')~=nil);return onCache
end
-- Goku himself: special_beams family 'Goku' whose form marker is not a Vegeta*-pack form (VegetaGohan / VegetaGogeta / VegetaVegito also
-- map to the Goku beam family but are other heroes)
function M.isGokuForm(form,family)
 if type(form)~='string'then return false end
 return family=='Goku'and not form:find('^Vegeta')and not form:find('^Broly')
end
function M.active()
 if not M.on()then return false end
 local ok,v=pcall(function()local sp=require('special_beams');local f=sp.form();return M.isGokuForm(f,sp.family(f))end)
 return ok and v==true
end
-- palette per look ('Broly' keeps the job 1029 dark green; 'Goku' = Spirit Bomb)
M.PALETTE={Broly={energy={R=.6,G=14,B=1.6,A=1},blast={R=.03,G=.32,B=.06,A=1}},Goku={energy=M.CORE,blast=M.BLAST}}
function M.look()
 local ok,v=pcall(function()local sp=require('special_beams');local f=sp.form();local fam=sp.family(f);if fam=='Broly'then return'Broly'end
  if M.on()and M.isGokuForm(f,fam)then return'Goku'end end)
 return ok and v or nil
end
function M.tint(c,energy,look)
 local p=M.PALETTE[look or''];if not(p and valid(c))then return false end
 for _,n in ipairs(energy and{'User.ColorEnergy','user.ColorEnergy'}or{'User.Color','user.Color'})do pcall(function()c:SetVariableLinearColor(FName(n),energy and p.energy or p.blast)end)end
 return true
end
-- HALO: a second instance of the ball's own Niagara system, attached to it (snap), larger and dim
local function niagaraLib()return StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')end
local haloLast=setmetatable({},{__mode='k'}) -- job 2411: last size written per halo component
function M.haloSet(h,scale)
 if not valid(h)then return false end
 local k=(scale or 9)*M.HALO_K;local last=haloLast[h]
 if last and math.abs(k-last)<=math.abs(last)*.01 then return true end
 pcall(function()h:SetVariableFloat(FName('user.Scale'),k)end);pcall(function()h:SetVariableFloat(FName('User.Scale'),k)end)
 if not last then
  for _,n in ipairs({'User.ColorEnergy','user.ColorEnergy'})do pcall(function()h:SetVariableLinearColor(FName(n),M.HALO)end)end
  pcall(function()h:SetVariableFloat(FName('User.LifeTimeEnergy'),60)end)
 end
 haloLast[h]=k;return true
end
function M.haloSpawn(parent,scale)
 if not valid(parent)then return nil end
 local asset;pcall(function()asset=parent:GetAsset()end);local lib=niagaraLib()
 if not(valid(asset)and valid(lib))then return nil end
 local h;pcall(function()h=lib:SpawnSystemAttached(asset,parent,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},2,true,true,0,true)end)
 if not valid(h)then return nil end
 M.haloSet(h,scale);return h
end
function M.haloKill(h)
 if not valid(h)then return end
 pcall(function()h:DeactivateImmediate()end);pcall(function()h:K2_DestroyComponent(h)end)
end
-- charge: keep exactly one halo on the current EnergyChargeColo (respawned when the ball component changes)
function M.charge(s,colo,scale)
 if not(s and s.look=='Goku')then return end
 if s.fired then M.release(s);return end -- job 2413: thrown -> no charge halo
 local now=os.clock()
 if now>=(s.lookAt or 0)then s.lookAt=now+1;if not M.active()then M.release(s);s.look=nil;return end end -- hero switched / feature off
 local act;pcall(function()act=colo:IsActive()end);if act==false then M.release(s);return end -- the game put its ball away
 if s.charge~=s.chargeSeen then s.chargeSeen=s.charge;s.chargeAt=now;s.haloDone=nil
 elseif now-(s.chargeAt or now)>M.HOLD_MAX then if not s.haloDone then M.release(s);s.haloDone=true end;return end -- held too long: safety
 local key;pcall(function()key=colo:GetFullName()end)
 if s.haloKey~=key or not valid(s.halo)then
  M.haloKill(s.halo);s.halo=nil;s.haloKey=key
  local now=os.clock();if now<(s.haloRetry or 0)then return end;s.haloRetry=now+1
  M.tint(colo,true,'Goku') -- job 2411: a new ball component gets the colour at once (goku_colossal re-tints only every 0.25 s)
  s.halo=M.haloSpawn(colo,scale);s.haloSpawned=(s.haloSpawned or 0)+(s.halo and 1 or 0)
  return
 end
 M.haloSet(s.halo,scale)
end
function M.release(s)if s then M.haloKill(s.halo);s.halo=nil;s.haloKey=nil end end
-- job 2413: projectile halo, called every 0.1 s by goku_colossal refreshShots; returns a log text when something changed
function M.shotTick(row,actor)
 local nia=prop(actor,'Niagara')
 if valid(row.halo)then
  local act,hid;pcall(function()act=nia:IsActive()end);pcall(function()hid=actor.bHidden end)
  if act==false or hid==true or not valid(nia)then M.haloKill(row.halo);row.halo=nil;row.haloEnded=true;return'shot halo removed (projectile effect ended)'end
  M.haloSet(row.halo,row.haloScale);return
 end
 if row.haloEnded or(row.tries or 0)>=M.SHOT_TRIES or not valid(nia)then return end
 row.tries=(row.tries or 0)+1
 local ws=1;pcall(function()local v=nia:K2_GetComponentScale();ws=math.max(v.X,v.Y,v.Z)end)
 local hs=(ws>1.5)and 1 or(row.shotScale or 9) -- the component already scaled by the blueprint -> the attached halo inherits it
 local h=M.haloSpawn(nia,hs)
 if h then row.halo=h;row.haloScale=hs;return string.format('shot halo attached (try %d, component x%.2f, halo scale %.1f)',row.tries,ws,hs)end
 if row.tries>=M.SHOT_TRIES then return'shot halo not attached after '..row.tries..' tries (projectile Niagara has no asset)'end
end
-- hexagon card / Ki slot picture (own PNG, loaded once, rooted against GC)
local tex,keep,texAt,texLogged=nil,nil,-1e9,false
local texFails=0
function M.cachedTexture()if valid(tex)then return tex end end
function M.texture(log)
 if valid(tex)then return tex end
 local now=os.clock();local wait=texFails==0 and 0 or math.min(120,5*2^(texFails-1));if now-texAt<wait and now>=texAt then return nil end;texAt=now
 local t0=os.clock();M.calls=M.calls+1
 local r=M.importTexture(log);M.ms=M.ms+(os.clock()-t0)*1000
 if r then texFails=0 else texFails=texFails+1 end -- job 2411: 5 -> 10 -> 20 ... -> 120 s between failed imports
 return r
end
function M.importTexture(log)
 local lib=StaticFindObject('/Script/Engine.Default__KismetRenderingLibrary');local pc
 pcall(function()pc=require('UEHelpers').GetPlayerController()end)
 if not(valid(lib)and valid(pc))then return nil end
 local paths={M.HEX_FILE}
 pcall(function()local sys=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary');local d=sys:GetProjectDirectory();d=type(d)=='string'and d or d:ToString();paths[2]=d..'Binaries/Win64/'..M.HEX_FILE end)
 for _,p in ipairs(paths)do
  local exists=false;pcall(function()local fh=io.open(p,'rb');if fh then exists=true;fh:close()end end) -- job 2411: no engine import for a missing file
  local ok,t=false,nil;if exists then ok,t=pcall(function()return lib:ImportFileAsTexture2D(pc,p)end)end
  if ok and valid(t)then
   tex=t
   pcall(function()local cls=StaticFindObject('/Script/Engine.ObjectLibrary');keep=StaticConstructObject(cls,cls:GetOuter(),FName('GokuSpiritBombHexRetention'),0x80,0,false,false,nil);keep:SetPropertyValue('Objects',{t})end)
   if log then log('SPIRIT_BOMB hex card '..M.HEX_FILE..' loaded (job 2410)')end
   return t
  end
 end
 if log and not texLogged then texLogged=true;log('SPIRIT_BOMB hex card '..M.HEX_FILE..' could not be read; native Colossal picture kept (job 2410)')end
end
function M.isOwnTexture(res)
 if not(valid(res)and valid(tex))then return false end
 local a,b;pcall(function()a=res:GetFullName();b=tex:GetFullName()end);return a~=nil and a==b
end
function M.reset()tex=nil;keep=nil;texAt=-1e9;texFails=0 end
return M
