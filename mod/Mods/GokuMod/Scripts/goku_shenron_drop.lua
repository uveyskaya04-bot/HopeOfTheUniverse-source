-- Claude 2026-11-22 job 2370 SHENRON_DROP (user 20:31 'envantere eklemek yerine yenilen dusmandan dussun'): the reward of Shenron wish 5
--  (GUCLU RAKIP) and of the wish 8 tournament (armour reward) is no longer put straight into the inventory: it DROPS from the defeated rival.
--  * The game has no native pickup the mod can fill with an inventory item (re-checked 22.11: Mappings.usmap / UE4SS.log / spawn catalogue
--    have no Pickup / Loot / ItemDrop class; SavedGameVariables.Chests is only the opened-chest list), so the drop is the mod's own world
--    object, built like the senzu bean / dragon balls (goku_fun): a StaticMeshActor sphere, gold, ~45 cm, a gold point light, the
--    NS_Fx_Galaxy04 glow once it lies on the ground, a slow spin + bob and an 'ODUL' text above it (only when the engine font is resident).
--  * Where: the rival's location at the defeat; it falls (gravity) to the ground found by a line trace straight down (ground not loaded
--    yet / far below: the trace is retried every 1 s, the orb waits in the air meanwhile).
--  * What: decided and SNAPSHOT at the defeat (goku_armor_id.snapshot: slot, item, its effective factor, own stats, id base) ->
--    kind 'armor' (a x2 copy (job 2640, was x5) of that piece is created only when the orb is picked up: goku_armor_id.copyFrom), kind 'power' (nothing worn:
--    the permanent +25 % on pickup), kind 'crystals' (the snapshot failed: 500 crystals on pickup). A copy that fails at pickup -> 500 crystals.
--  * Pickup: the player within 2.5 m (horizontal) / 4 m (height) of the orb, once it has landed (or 3 s after the drop). Radar: gold dot 'R'
--    (goku_radar, nearest drop) + 'odul' in its info line; a distance / direction toast 'ODUL: <m> m <yon>' every 20 s while > 15 m away.
--  * Persistence: Mods/GokuMod/shenron_drops.txt (per save slot through goku_save_slot, job 2181), one line per drop with its world (map) and
--    position. Map change / game reload / save slot change before the pickup -> the orb comes back at the same place when that map is
--    loaded again. No expiry. Log tag SHENRON_DROP.
local M={FILE='Mods/GokuMod/shenron_drops.txt',PICK=250,PICK_Z=400,PICK_AFTER=3,G=1960,VMAX=4000,LIFT=55,BOB=12,SCALE=.45,SETTLE=4,
 MARK_EVERY=20,MARK_MIN=1500,TRACE_EVERY=1,TRACE_TRIES=60,SPAWN_EVERY=5,CRYSTALS=500,COPY_X=2,VERSION=2370, -- CLAUDE 2640: x2 copy (toast / log only; the factor is goku_armor_id.COPY_X)
 COLOR={R=1,G=.72,B=.08,A=1},LIGHT={R=1,G=.8,B=.25,A=1},
 FIELDS={'H','EnergyNumberStatF','MeleeNumberStatF','SpiritNumberStatF','FuryNumberStatF','SolarNumberStatF','BeamNumberStatF'},
 KINDS={armor=true,power=true,crystals=true}}
M.clock=os.clock
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(v)v=tonumber(v);return v~=nil and v==v and v>-math.huge and v<math.huge end
local ctx={}
local fx={}
local list={}
local S={loaded=false,world=nil,settleAt=0,pc=nil,pawn=nil,P=nil,seq=0,markAt=0,elseTold=false,lastFx=nil,t=0}
M.S=S
local function log(s)pcall(ctx.log or print,'SHENRON_DROP '..tostring(s))end
local function toast(s,r,g,b,sec)if ctx.toast then pcall(ctx.toast,s,r or 1,g or .85,b or .2,sec or 5)end end
-- ---------- pure: file lines ----------
M.KEYS={'id','kind','world','x','y','z','slot','item','f0','tr','idbase','n','stats','src','at','landed'}
function M.esc(v)if v==nil then return''end;return(tostring(v):gsub('[|\r\n]','_'))end
function M.encode(d)
 local t={'DROP'}
 for _,k in ipairs(M.KEYS)do local v=d[k]
  if k=='stats'and type(v)=='table'then local a={};for _,f in ipairs(M.FIELDS)do a[#a+1]=string.format('%.9g',tonumber(v[f])or 0)end;v=table.concat(a,',')
  elseif k=='landed'then v=v and'1'or'0'
  elseif type(v)=='number'then v=string.format('%.17g',v)end
  t[#t+1]=M.esc(v)end
 return table.concat(t,'|')
end
function M.decode(line)
 line=tostring(line or''):gsub('\r','')
 if line:sub(1,5)~='DROP|'then return nil end
 local parts={};for f in(line..'|'):gmatch('([^|]*)|')do parts[#parts+1]=f end
 local d={};for i,k in ipairs(M.KEYS)do local v=parts[i+1];if v~=nil and v~=''then d[k]=v end end
 for _,k in ipairs({'x','y','z','f0','n','at'})do if d[k]~=nil then d[k]=tonumber(d[k])end end
 d.landed=d.landed=='1'
 if d.stats then local v,i={},0;for x in tostring(d.stats):gmatch('[^,]+')do i=i+1;if M.FIELDS[i]then v[M.FIELDS[i]]=tonumber(x)or 0 end end;d.stats=(i>=#M.FIELDS)and v or nil end
 if not(d.id and M.KINDS[d.kind or'']and d.world and finite(d.x)and finite(d.y)and finite(d.z))then return nil end
 if d.kind=='armor'and not(d.slot and d.item)then return nil end
 if d.kind=='crystals'then d.n=math.max(1,math.floor(tonumber(d.n)or M.CRYSTALS))end
 return d
end
function M.parse(text)local out={};for l in tostring(text or''):gmatch('[^\r\n]+')do local d=M.decode(l);if d then out[#out+1]=d end end;return out end
function M.format(t)local out={'# job 2370 SHENRON_DROP: rewards not picked up yet (one per line; this save slot)'};for _,d in ipairs(t)do out[#out+1]=M.encode(d)end;return table.concat(out,'\n')..'\n'end
-- pure: one fall step -> z, vz, landed
function M.fallStep(z,vz,gz,dt,g,vmax)
 g,vmax=g or M.G,vmax or M.VMAX;local rest=gz+M.LIFT
 if z<=rest then return rest,0,true end
 vz=math.min(vmax,(vz or 0)+g*dt);z=z-vz*dt
 if z<=rest then return rest,0,true end
 return z,vz,false
end
-- pure: picked up? (horizontal radius, height band)
function M.inReach(P,d,r,rz)
 if not(P and d and finite(P.X)and finite(d.x))then return false end
 local dx,dy,dz=P.X-d.x,P.Y-d.y,P.Z-(d.cz or d.z);return dx*dx+dy*dy<=(r or M.PICK)^2 and math.abs(dz)<=(rz or M.PICK_Z)
end
-- pure: direction word (the dragon hunt one of goku_shenron_rival when given)
function M.dirWord(px,py,yaw,tx,ty)
 if ctx.dirWord then local ok,w=pcall(ctx.dirWord,px,py,yaw,tx,ty);if ok and w then return w end end
 local a=math.deg(math.atan(ty-py,tx-px))-(yaw or 0);a=(a+540)%360-180
 if math.abs(a)<=45 then return'onunde'elseif math.abs(a)>=135 then return'arkanda'elseif a>0 then return'saginda'else return'solunda'end
end
-- ---------- file ----------
function M.load()
 local t;pcall(function()local f=io.open(M.FILE,'r');if f then t=f:read('*a');f:close()end end)
 list=M.parse(t);S.loaded=true;S.elseTold=false
 for _,d in ipairs(list)do d.fromFile=true;d.cz=d.z end
 if #list>0 then log(#list..' pending drop(s) loaded')end
 return list
end
function M.save()
 local ok=false;pcall(function()local f=io.open(M.FILE,'w');if f then f:write(M.format(list));f:close();ok=true end end)
 if not ok then log('shenron_drops.txt not written')end;return ok
end
function M.list()if not S.loaded then M.load()end;return list end
-- ---------- engine helpers ----------
local function F()
 if not valid(fx.gs)then pcall(function()fx.gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')end)end
 if not valid(fx.sys)then pcall(function()fx.sys=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary')end)end
 if not valid(fx.mlib)then pcall(function()fx.mlib=StaticFindObject('/Script/Engine.Default__KismetMaterialLibrary')end)end
 if not valid(fx.niagara)then pcall(function()fx.niagara=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')end)end
 return fx
end
local function shapes()
 if fx.shapes then local ok,m,t=pcall(fx.shapes);if ok and valid(m)and valid(t)then return m,t end end
 local m,t;pcall(function()m=StaticFindObject('/Engine/BasicShapes/Sphere.Sphere');t=StaticFindObject('/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial')end)
 if valid(m)and valid(t)then return m,t end
end
local function worldName(pc)local n;pcall(function()local w=pc:GetWorld();if valid(w)then n=w:GetFullName()end end);return n end
local function groundAt(pc,x,y,z,ignore)
 local f=F();if not valid(f.sys)then return nil end
 local hit={};local ok,yes=pcall(function()return f.sys:LineTraceSingle(pc,{X=x,Y=y,Z=z+100},{X=x,Y=y,Z=z-200000},0,false,ignore or{},0,hit,true,{R=0,G=0,B=0,A=0},{R=0,G=0,B=0,A=0},0)end)
 if ok and yes and hit.ImpactPoint and finite(hit.ImpactPoint.Z)then return hit.ImpactPoint.Z end
end
local function killFx(d)
 if d.glow and valid(d.glow)then pcall(function()d.glow:DeactivateImmediate()end);pcall(function()d.glow:K2_DestroyComponent(d.glow)end)end
 d.glow=nil
 if d.actor and valid(d.actor)then pcall(function()d.actor:K2_DestroyActor()end)end
 d.actor=nil;d.text=nil;d.light=nil
end
local function spawnActor(d,pc)
 local f=F();local mesh,mat=shapes();if not(valid(f.gs)and mesh)then return false,'assets'end
 local z=d.cz or d.z
 local tr={Translation={X=d.x,Y=d.y,Z=z},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=M.SCALE,Y=M.SCALE,Z=M.SCALE}}
 local cls=StaticFindObject('/Script/Engine.StaticMeshActor')
 local a=f.gs:BeginDeferredActorSpawnFromClass(pc,cls,tr,1,nil);if not valid(a)then return false,'spawn'end
 f.gs:FinishSpawningActor(a,tr)
 local c=prop(a,'StaticMeshComponent')
 if valid(c)then
  pcall(function()c:SetMobility(2)end);pcall(function()c:SetStaticMesh(mesh)end);pcall(function()c:SetCollisionEnabled(0)end)
  pcall(function()local mid=f.mlib:CreateDynamicMaterialInstance(pc,mat,FName('None'),0);mid:SetVectorParameterValue(FName('Color'),M.COLOR);c:SetMaterial(0,mid)end)
 end
 pcall(function()a:K2_SetActorScale3D({X=M.SCALE,Y=M.SCALE,Z=M.SCALE})end)
 pcall(function()
  local lc=StaticFindObject('/Script/Engine.PointLightComponent')
  local l=a:AddComponentByClass(lc,false,{Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}},false)
  if valid(l)then l:SetLightColor(M.LIGHT,true);l:SetAttenuationRadius(700);l:SetIntensity(25000);l:SetVisibility(true,false);d.light=l end
 end)
 -- the 'ODUL' text: only with the engine's distance-field font resident (a shipping build may not have cooked it)
 pcall(function()
  local font=StaticFindObject('/Engine/EngineFonts/RobotoDistanceField.RobotoDistanceField');if not valid(font)then return end
  local tc=StaticFindObject('/Script/Engine.TextRenderComponent');if not valid(tc)then return end
  local t=a:AddComponentByClass(tc,false,{Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}},false)
  if not valid(t)then return end
  pcall(function()t:SetFont(font)end);pcall(function()t:SetHorizontalAlignment(1)end);pcall(function()t:SetVerticalAlignment(1)end)
  pcall(function()t:SetWorldSize(36)end);pcall(function()t:SetTextRenderColor({R=255,G=200,B=40,A=255})end)
  pcall(function()t:K2_SetText(FText('ODUL'))end);pcall(function()t:SetAbsolute(false,false,true)end);pcall(function()t:K2_SetRelativeLocation({X=0,Y=0,Z=110/M.SCALE},false,{},false)end)
  d.text=t
 end)
 d.actor=a;d.born=M.clock();d.vz=0;if d.landed then d.gz=(d.z or z)-M.LIFT end
 return true
end
local function glowTick(d,pc)
 local f=F();if not(d.landed and valid(f.niagara))then return end
 if d.glow and valid(d.glow)then local okA,act=pcall(function()return d.glow:IsActive()end);if not(okA and act==false)then return end;pcall(function()d.glow:K2_DestroyComponent(d.glow)end)end
 d.glow=nil
 if not valid(fx.flash)and fx.load then pcall(function()fx.flash=fx.load(fx.FLASH_FX,'NiagaraSystem')end)end
 if not valid(fx.flash)then pcall(function()fx.flash=StaticFindObject('/Game/SpatialCracks/Niagara/StarrySky/NS_Fx_Galaxy04.NS_Fx_Galaxy04')end)end
 if not valid(fx.flash)then return end
 pcall(function()local c=f.niagara:SpawnSystemAtLocation(pc,fx.flash,{X=d.x,Y=d.y,Z=(d.cz or d.z)+10},{Pitch=0,Yaw=0,Roll=0},{X=.05,Y=.05,Z=.05},true,true,0,false);if valid(c)then d.glow=c end end)
end
-- ---------- adding a drop (called by goku_shenron_rival at the defeat) ----------
-- d = {kind, slot, item, f0, tr, idbase, stats, n, src}; loc = {X, Y, Z, pc, actor}
function M.add(d,loc)
 if not S.loaded then M.load()end
 if not(type(d)=='table'and M.KINDS[d.kind or'']and loc and finite(loc.X)and finite(loc.Y)and finite(loc.Z))then return nil,'bad drop'end
 local pc=loc.pc or S.pc;local w=(pc and worldName(pc))or S.world;if not w then return nil,'world'end
 S.seq=S.seq+1;d.id=d.id or(tostring(os.time())..'-'..S.seq);d.world=w;d.x,d.y,d.z=loc.X,loc.Y,loc.Z+40;d.cz=d.z;d.at=os.time();d.landed=false
 if d.kind=='crystals'then d.n=math.max(1,math.floor(tonumber(d.n)or M.CRYSTALS))end
 d.rivalActor=loc.actor
 list[#list+1]=d;local okW=M.save()
 if pc and w==S.world then local ok,e=pcall(spawnActor,d,pc);if not ok then log('spawn '..tostring(e))end end
 d.traceAt=0;d.tries=0;S.markAt=M.clock()+6
 toast('ODUL yere dustu: altin isigi bul ve topla',1,.85,.2,6)
 log(string.format('drop %s %s %s at %.0f %.0f %.0f (%s)%s',d.id,d.kind,tostring(d.item or d.n or''),d.x,d.y,d.z,tostring(d.src),okW and''or' (file not written)'))
 return d
end
-- ---------- pickup ----------
local function buffer(owner)if ctx.buffer then local ok,b=pcall(ctx.buffer,owner);if ok and b then return b end end;local b=prop(owner,'SaveBuffer');if valid(b)then return b end end
local function crystals(n,why)
 local okC,Cr=pcall(require,'goku_crystals');local ok=okC and type(Cr)=='table'and Cr.add and Cr.add(n)
 log('crystals +'..n..' ('..why..')'..(ok and''or' (add failed)'));return ok
end
function M.grant(d,owner)
 if d.kind=='armor'then
  local okA,A=pcall(require,'goku_armor_id');local n,item,f0,fx2,key
  if okA and type(A)=='table'and A.copyFrom then local okC,a,b2,c,e,k=pcall(A.copyFrom,buffer(owner),d);if okC then n,item,f0,fx2,key=a,b2,c,e,k else item=a end else item='goku_armor_id '..tostring(A)end
  if n then toast('ODUL: '..tostring(d.tr or d.slot)..' kopyasi x'..M.COPY_X..' envantere eklendi',1,.85,.2,7)
   log(string.format('picked up %s: copy %s %s -> new idx %d %s, factor %.4g (snapshot x%.4g x%d)',d.id,tostring(d.slot),tostring(item),n,tostring(key),tonumber(fx2)or 0,tonumber(d.f0)or 1,M.COPY_X));return true end
  log('picked up '..d.id..': copy failed ('..tostring(item)..') -> '..M.CRYSTALS..' crystals')
  local ok=crystals(M.CRYSTALS,'copy failed');toast(ok and('ODUL: zirh kopyalanamadi, yerine '..M.CRYSTALS..' kristal')or'ODUL verilemedi (log)',1,.85,.2,7);return ok
 elseif d.kind=='power'then
  if ctx.grantPower then local ok,v=pcall(ctx.grantPower,'ZAFER');log('picked up '..d.id..': power bonus '..tostring(v));return ok end
  log('picked up '..d.id..': no grantPower');toast('ODUL verilemedi (log)',1,.85,.2,7);return false
 else
  local n=math.floor(tonumber(d.n)or M.CRYSTALS);local ok=crystals(n,'drop')
  toast(ok and('ODUL ALINDI: +'..n..' kristal')or'ODUL verilemedi (log)',1,.85,.2,7);return ok
 end
end
function M.collect(d,pc,owner)
 local ok,r=pcall(M.grant,d,owner);if not ok then log('grant '..tostring(r))end
 for i=#list,1,-1 do if list[i]==d then table.remove(list,i)end end
 M.save();killFx(d)
 if fx.playReward and pc then pcall(fx.playReward,pc)end
 return ok and r
end
-- ---------- ticks ----------
-- 250 ms (goku_shenron_rival M.tick, from goku_fun): world, spawn, ground trace, marks, pickup
function M.tick(pc,pawn,owner,now)
 if not S.loaded then M.load()end
 S.pc,S.pawn=pc,pawn
 local wn=worldName(pc)
 if wn~=S.world then S.world=wn;S.settleAt=now+M.SETTLE;S.told=false;for _,d in ipairs(list)do killFx(d);d.spawnAt=nil end end
 if #list==0 then return end
 if now<S.settleAt and now>=S.settleAt-30 then return end
 local P;pcall(function()P=pawn:K2_GetActorLocation()end);S.P=P
 local here,best,bd,restored=0,nil,math.huge,0
 for i=#list,1,-1 do local d=list[i]
  if d.world==wn then here=here+1
   if not valid(d.actor)then d.actor=nil
    if now>=(d.spawnAt or 0)then d.spawnAt=now+M.SPAWN_EVERY;local ok,e=pcall(spawnActor,d,pc);if ok and e then if d.fromFile then restored=restored+1 end else log('spawn '..d.id..': '..tostring(e))end end
   end
   if d.actor and not d.landed and not d.gz and now>=(d.traceAt or 0)and(d.tries or 0)<M.TRACE_TRIES then
    d.traceAt=now+M.TRACE_EVERY;d.tries=(d.tries or 0)+1
    local ig={};if valid(pawn)then ig[#ig+1]=pawn end;if valid(d.rivalActor)then ig[#ig+1]=d.rivalActor else d.rivalActor=nil end -- only live actors in the ignore list
    local g=groundAt(pc,d.x,d.y,d.cz or d.z,ig)
    if g and g<=(d.cz or d.z)+50 then d.gz=g;log(string.format('%s ground %.0f (%.1f m below)',d.id,g,((d.cz or d.z)-g)/100))end
    if(d.tries or 0)>=M.TRACE_TRIES and not d.gz then d.landed=true;d.z=d.cz or d.z;M.save();log(d.id..': no ground found, stays where it is')end
   end
   if d.landed and d.actor and now>=(d.glowAt or 0)then d.glowAt=now+1;pcall(glowTick,d,pc)end
   if P and d.actor and(d.landed or M.clock()-(d.born or 0)>=M.PICK_AFTER)and M.inReach(P,d)then M.collect(d,pc,owner)
   elseif P then local dd=(P.X-d.x)^2+(P.Y-d.y)^2;if dd<bd then best,bd=d,dd end end
  end
 end
 if restored>0 and not S.told and P then S.told=true;toast(string.format('Toplanmamis ODUL bu haritada bekliyor (%.0f m)',math.sqrt(bd)/100),1,.85,.2,6)end
 if here==0 and P and not S.elseTold and #list>0 then S.elseTold=true;toast('Toplanmamis ODUL baska bir haritada bekliyor ('..#list..')',.9,.9,.9,5);log(#list..' pending drop(s) on other maps')end
 if best and P and now>=S.markAt and bd>M.MARK_MIN^2 then S.markAt=now+M.MARK_EVERY
  local yaw=0;pcall(function()yaw=pc:GetControlRotation().Yaw end)
  toast(string.format('ODUL: %.0f m %s',math.sqrt(bd)/100,M.dirWord(P.X,P.Y,yaw,best.x,best.y)),1,.85,.2,4)
 end
end
-- 50 ms: fall, spin / bob, the text turned to the camera
function M.fxTick()
 local now=M.clock();local dt=S.lastFx and(now-S.lastFx)or .05;S.lastFx=now;if dt<0 or dt>.25 then dt=.05 end
 if #list==0 or not S.world then return end
 S.t=S.t+dt;local cam
 for _,d in ipairs(list)do if d.actor and d.world==S.world then
  if not valid(d.actor)then d.actor=nil
  else
   if not d.landed and d.gz then local z,vz,landed=M.fallStep(d.cz or d.z,d.vz,d.gz,dt);d.cz,d.vz=z,vz
    if landed then d.landed=true;d.z=z;M.save();log(string.format('%s landed at %.0f %.0f %.0f',d.id,d.x,d.y,z))end end
   local z=d.cz or d.z;if d.landed then z=d.z+M.BOB*math.sin(S.t*2.2+(d.x%7))end;d.cz=d.landed and z or d.cz
   pcall(function()d.actor:K2_SetActorLocation({X=d.x,Y=d.y,Z=z},false,{},true)end)
   pcall(function()d.actor:K2_SetActorRotation({Pitch=0,Yaw=(S.t*60)%360,Roll=0},false)end)
   if d.text and valid(d.text)then
    if cam==nil then cam=false;pcall(function()local cm=prop(S.pc,'PlayerCameraManager');if valid(cm)then cam=cm:GetCameraLocation()end end)end
    if cam then pcall(function()d.text:K2_SetWorldRotation({Pitch=0,Yaw=math.deg(math.atan(cam.Y-d.y,cam.X-d.x)),Roll=0},false,{},false)end)end
   end
  end
 end end
end
-- radar: 'R x y z' per drop on this map, the nearest first (goku_radar shows the first one)
function M.liveLines()
 local out,P={},S.P;if not S.world then return out end
 local t={};for _,d in ipairs(list)do if d.world==S.world then t[#t+1]=d end end
 if P then table.sort(t,function(a,b)return(P.X-a.x)^2+(P.Y-a.y)^2<(P.X-b.x)^2+(P.Y-b.y)^2 end)end
 for _,d in ipairs(t)do out[#out+1]=string.format('R %.0f %.0f %.0f',d.x,d.y,d.cz or d.z)end
 return out
end
function M.setFx(f)if type(f)=='table'then for k,v in pairs(f)do fx[k]=v end end end
local started=false
function M.start(c)
 ctx=c or{}
 if started then return M end;started=true
 pcall(function()require('goku_save_slot').onChange(function(ph)if ph=='after'then for _,d in ipairs(list)do killFx(d)end;list={};S.loaded=false;S.world=nil end end)end)
 pcall(function()local T=require('goku_travel_guard');T.listen(function()for _,d in ipairs(list)do d.actor=nil;d.glow=nil;d.text=nil;d.light=nil;d.spawnAt=nil end;S.world=nil end)
  T.loop(50,function()local ok,e=pcall(M.fxTick);if not ok and(S.fxErr or 0)<5 then S.fxErr=(S.fxErr or 0)+1;log('fx '..tostring(e))end end,'SHENRON_DROP')end)
 M.load();log('ready ('..#list..' pending)')
 return M
end
return M
