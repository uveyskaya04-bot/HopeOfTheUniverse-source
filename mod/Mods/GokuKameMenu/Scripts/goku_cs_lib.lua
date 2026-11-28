-- Claude 2026-11-05 jobs 880-889 (user 14:11 'not et dedigim butun fikirleri kur'): COMBAT_SKILLS shared helpers (GokuKameMenu state).
-- Used by goku_combat_skills (hub) and the goku_cs_* feature modules. Damage goes through kamehameha_mana.damage like the beams / rush.
local L={}
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(x)return type(x)=='number'and x==x and math.abs(x)<math.huge end
local function vec(x,y,z)return{X=x,Y=y,Z=z}end
L.valid,L.prop,L.finite,L.vec=valid,prop,finite,vec
-- UE arrays: a Lua table (FindAllOf) or a TArray (ForEach with RemoteUnrealParam values), like kamehameha_mana's each()
function L.each(a,fn)
 if type(a)=='table'and getmetatable(a)==nil then for _,v in ipairs(a)do fn(v)end
 elseif a then pcall(function()a:ForEach(function(_,v)local x=v;pcall(function()x=v:get()end);fn(x)end)end)end
end
L.log=function(s)print('[GokuKameMenu] '..s..'\n')end
function L.toast(t,c,s)local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write(t..'|'..(c or'1,.8,.2')..'|'..(s or 2.5)..'\n');f:close()end end
-- per feature off switch: Mods/GokuKameMenu/combat_<name>.txt = off (checked every 2 s)
local offCache={}
-- job 1150 (user 22:13): Genkidama (Alt+1), Solar Flare (Alt+2), finisher (Alt+3) and counter (Alt+4) are shelved (rafa kaldirildi):
-- they stay off unless their combat_<name>.txt starts with "on". The other features keep the old 'off' switch.
L.SHELVED={genkidama=true,solarflare=true,finisher=true,counter=true}
function L.off(name)
 local c=offCache[name];local now=os.clock()
 if c and now<c.at then return c.v end
 local v=false;local f=io.open('Mods/GokuKameMenu/combat_'..name..'.txt','r');local line=f and(f:read('*l')or''):lower()or'';if f then f:close()end
 if L.SHELVED[name]then v=line:match('^%s*on')==nil else v=line:find('off',1,true)~=nil end
 offCache[name]={at=now+2,v=v};return v
end
-- assets (loaded / registry fallback, cached)
local cache={}
function L.find(path,class)
 local o=cache[path];if valid(o)then return o end
 do local okP,SP=pcall(require,'goku_skill_preload') -- Claude 2026-11-14 job 1492 SKILL_PRELOAD: the combat skills never load in their key / hit path
  if okP and type(SP)=='table'then o=SP.get(path,class);if valid(o)then cache[path]=o;return o end;return nil end end
 o=StaticFindObject(path)
 if not valid(o)and class then local p,n=path:match('^(.*)%.([^%.]+)$')
  if p then pcall(function()o=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(path),PackageName=FName(p),PackagePath=FName(p:match('(.+)/[^/]+$')),AssetName=FName(n),AssetClass=FName(class)})end)end
 end
 if valid(o)then cache[path]=o;return o end
end
function L.sys(p)return L.find(p..'.'..p:match('[^/]+$'),'NiagaraSystem')end
local gs,niagara,mathlib
function L.gs()if not valid(gs)then gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')end;return gs end
function L.niagara()if not valid(niagara)then niagara=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')end;return niagara end
function L.mathlib()if not valid(mathlib)then mathlib=StaticFindObject('/Script/Engine.Default__KismetMathLibrary')end;return mathlib end
function L.spawnFx(ctx,path,at,scale)
 local s=L.sys(path);if not s then return nil end;local c
 pcall(function()c=L.niagara():SpawnSystemAtLocation(ctx,s,at,{Pitch=0,Yaw=0,Roll=0},vec(scale or 1,scale or 1,scale or 1),true,true,0,true)end)
 return c
end
function L.killFx(c)if valid(c)then pcall(function()c:DeactivateImmediate()end);pcall(function()c:K2_DestroyComponent(c:GetOwner())end)end end
-- body kind / clips
function L.kindOf(mesh)
 local sk;pcall(function()sk=mesh:GetPropertyValue('SkeletalMesh'):GetPropertyValue('Skeleton'):GetFullName()end)
 if sk and(sk:find('UE4_Mannequin',1,true)or sk:find('SuperheroFlight',1,true))then return'Flight'end
 return'ALS'
end
function L.playClip(mesh,anim,kind,rate,loops)
 if not valid(mesh)or not valid(anim)then return false end
 return pcall(function()mesh:GetAnimInstance():PlaySlotAnimationAsDynamicMontage(anim,FName(kind=='Flight'and'Interaction'or'FullBody'),.08,.15,rate or 1,loops or 1,-1,0)end)
end
function L.stopClips(mesh)pcall(function()mesh:GetAnimInstance():Montage_Stop(.15,nil)end)end
-- hero of the current form (same split as goku_rush)
function L.form()local f='Base';pcall(function()f=require('special_beams').form()end);return f or'Base'end
function L.hero(form)local ok,h=pcall(function()return require('goku_rush').hero(form)end);if ok then return h end end
-- enemies
-- CLAUDE 2561 LOAD_LIGHT (user 23.11 17:25 'yuku hafiflet'; COMBAT_PERF 'punch 478-971 ms' per 60 s): friendly = tag GokuCompanion AND RealmAlly;
--  RealmAlly (one property) is now read first, the Tags array is walked only for an ally (every hostile scan walked the tags of every NPC).
--  L.enemy: friendly(a) was redundant next to its own RealmAlly~=true test (friendly needs RealmAlly==true) and is not called any more;
--  each actor's GetFullName is read once (was twice) and L.hostiles reads the pawn's name once per scan (was once per actor). Same answers.
local function friendly(a)if prop(a,'RealmAlly')~=true then return false end;local yes=false;L.each(prop(a,'Tags'),function(t)local ok,s=pcall(function()return t:ToString()end);if ok and s=='GokuCompanion'then yes=true end end);return yes end -- job 1359: enemy companions are targets
L.friendly=friendly
function L.enemy(a,pawn,me,pn) -- CLAUDE 2561: pn = the pawn's GetFullName when the caller has it (nil = read here, as before)
 if not valid(a)then return false end
 local an=a:GetFullName();if an==(pn or pawn:GetFullName())or an==me then return false end
 return prop(a,'dead?')~=true and prop(a,'RealmAlly')~=true
  and prop(a,'DisableLockOn?')~=true and not valid(prop(a,'PlayerReference'))
end
function L.hostiles(pawn,radius)
 local out={};local okP,P=pcall(function()return pawn:K2_GetActorLocation()end);if not okP then return out end
 local me='';pcall(function()me=prop(pawn,'PlayerReference'):GetFullName()end);local r2=radius*radius
 local pn;do local okN,v=pcall(function()return pawn:GetFullName()end);if okN then pn=v end end -- CLAUDE 2561: once per scan
 for _,cls in ipairs({'Dajir_Character_C','ALS_BaseCharacter_C','Insect_Character_C'})do
  local ok,all=pcall(FindAllOf,cls)
  for _,a in ipairs(ok and all or{})do
   if L.enemy(a,pawn,me,pn)then local okq,q=pcall(function()return a:K2_GetActorLocation()end)
    if okq then local d=(q.X-P.X)^2+(q.Y-P.Y)^2+(q.Z-P.Z)^2;if d<=r2 then out[#out+1]={a=a,d=math.sqrt(d),at=q}end end
   end
  end
 end
 table.sort(out,function(x,y)return x.d<y.d end);return out
end
function L.locked(pawn,owner)
 local t=prop(owner or pawn,'LockONActor');if not valid(t)then t=prop(pawn,'LockONActor')end
 if valid(t)and not friendly(t)and prop(t,'dead?')~=true then return t end
end
function L.hp(t)
 local h=tonumber(prop(t,'HealthAI'));if finite(h)and h>0 then return h,tonumber(prop(t,'HealthMaximumAI'))end
 h=tonumber(prop(t,'Health'));if finite(h)then return h,tonumber(prop(t,'HealthMax'))or tonumber(prop(t,'HealthMaximum'))or tonumber(prop(t,'MaxHealth'))end
end
-- damage: one unit = the rush's x1 blow (spirit stat x form multiplier x power fraction)
function L.unit(pawn)
 local src=prop(pawn,'PlayerReference');if not valid(src)then src=pawn end
 local buf=prop(src,'SaveBuffer');local stat=valid(buf)and tonumber(prop(buf,'SpiritNumberStatF'))or 0
 local fm=tonumber(prop(src,'TransformMultipler'))or tonumber(prop(pawn,'TransformMultipler'))or 1;if not finite(fm)or fm<1 then fm=1 end
 local frac=1;pcall(function()frac=require('goku_power_fraction').fraction()end)
 local u=(stat or 0)*fm*1500*frac/100/4
 do local okS,S=pcall(require,'goku_skill_damage');if okS and type(S)=='table'and S.scale then local okX,x=pcall(S.scale,u);if okX and type(x)=='number'and x==x then u=x end end end -- CLAUDE 2420 SKILL_DMG x0.1
 return finite(u)and u or 0
end
local mana
function L.damage(tgt,amount,opt)
 if not valid(tgt)or not finite(amount)or amount<=0 then return 0 end
 mana=mana or require('kamehameha_mana').new(function(x)L.log(x)end)
 local ok,applied=pcall(mana.damage,{},tgt,amount,opt);return ok and applied or 0
end
function L.push(pawn,tgt,force,up)
 pcall(function()local P=pawn:K2_GetActorLocation();local q=tgt:K2_GetActorLocation();local dx,dy=q.X-P.X,q.Y-P.Y;local l=math.sqrt(dx*dx+dy*dy)
  if l>1 and tgt.LaunchCharacter then tgt:LaunchCharacter({X=dx/l*force,Y=dy/l*force,Z=force*(up or .17)},true,true)end end)
end
function L.face(pawn,q)pcall(function()local P=pawn:K2_GetActorLocation();pawn:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(q.Y-P.Y,q.X-P.X)),Roll=0},true)end)end
-- slow motion owned by these skills (always restored by the hub)
L.slow={untilAt=0,on=false}
function L.slowmo(pc,dil,realSeconds)
 pcall(function()L.gs():SetGlobalTimeDilation(pc,dil)end);L.slow.on=true;L.slow.untilAt=os.clock()+realSeconds;L.slow.pc=pc
end
function L.slowTick(force)
 if L.slow.on and(force or os.clock()>=L.slow.untilAt)then L.slow.on=false;pcall(function()L.gs():SetGlobalTimeDilation(L.slow.pc,1)end)end
end
function L.flash(pc,r,g,b,sec)
 pcall(function()local cm=prop(pc,'PlayerCameraManager');cm:StartCameraFade(1,0,sec or .6,{R=r or 1,G=g or 1,B=b or 1,A=1},false,false)end)
end
return L
