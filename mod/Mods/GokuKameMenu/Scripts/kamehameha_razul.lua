-- Razul's native charged beam FX (9 Days SpecialMoves_Energy) driven by the
-- Kamehameha lifecycle. Only visuals live here; input, timing, sounds and
-- damage stay in the Kamehameha engine/controller.
--   charge orb : /Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Energy
--                (User.ColorEnergy, User.LifeTimeEnergy, User.Scale)
--   beam       : /Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Beam
--                (User.Beam Start, User.Beam End, User.Axis, User.ColorEnergy,
--                 User.Scale_E, User.Scale_E_Mesh)
-- Razul's own full-size values (RAZUL_CHARGED_BEAM notifies): orb Scale 20,
-- beam Scale 10. 100% charge (15 s) reaches the full beam size; the orb is
-- rescaled to the player (see ORB_*).
local M={}
-- Claude 2026-11-01: GALICK_HIT impact brightness (= kamehameha_manawave HIT_HDR)
M.HIT_HDR=4
local function valid(o) return o and o:IsValid() end
local function vec(x,y,z) return {X=x,Y=y,Z=z} end
local function clamp(v) return math.max(0,math.min(1,v or 0)) end

-- Razul's own orb uses Scale 20, which in this game is far larger than Goku.
-- User request: palm-sized at the start, torso-sized at full (15 s) charge.
M.ORB_MIN_SCALE=0.25
M.ORB_FULL_SCALE=2.0
M.BEAM_FULL_SCALE=10
M.MIN_FRACTION=0.12 -- a tap still shows a small orb/beam instead of nothing

-- Base colours (max component 1). Charge orb uses x100, beam x7 like Razul.
M.BLUE={R=0.05,G=0.35,B=1.0}
M.FORM_COLORS={
    Base=M.BLUE,
    SSJ={R=1.0,G=0.72,B=0.06},SSJ2={R=1.0,G=0.72,B=0.06},SSJ3={R=1.0,G=0.68,B=0.04},
    SSJ4={R=1.0,G=0.08,B=0.05},SSJ5={R=0.82,G=0.86,B=1.0},
    SSJ6={R=1.0,G=0.42,B=0.05},SSJ6Primal={R=1.0,G=0.22,B=0.02},SSJ7Hell={R=0.9,G=0.0,B=0.05},
    SSG={R=1.0,G=0.1,B=0.22},
    SSB={R=0.0,G=0.55,B=1.0},SSB2={R=0.0,G=0.55,B=1.0},SSB3={R=0.0,G=0.5,B=1.0},SSB4={R=0.12,G=0.2,B=1.0},
    UI={R=0.62,G=0.76,B=1.0},MUI={R=0.9,G=0.95,B=1.0},MUI2={R=0.9,G=0.95,B=1.0},MUI3={R=0.92,G=0.96,B=1.0},
    UltraDivine={R=1.0,G=0.52,B=0.1},
}
local FORMS={'Base','SSJ','SSJ2','SSJ3','SSJ4','SSJ5','SSJ6','SSJ6Primal','SSJ7Hell','SSG','SSB','UI','MUI','SSB2','SSB3','SSB4','UltraDivine','MUI2','MUI3'}
-- Include the exact shared Black appearance markers, never multiplier guesses.
FORMS[#FORMS+1]='BlackBase';M.FORM_COLORS.BlackBase=M.FORM_COLORS.Base
FORMS[#FORMS+1]='BlackSSJ';M.FORM_COLORS.BlackSSJ=M.FORM_COLORS.SSJ
FORMS[#FORMS+1]='BlackSSJ2';M.FORM_COLORS.BlackSSJ2=M.FORM_COLORS.SSJ2
FORMS[#FORMS+1]='BlackSSJ3';M.FORM_COLORS.BlackSSJ3=M.FORM_COLORS.SSJ3
FORMS[#FORMS+1]='BlackSSJ4';M.FORM_COLORS.BlackSSJ4=M.FORM_COLORS.SSJ4
FORMS[#FORMS+1]='BlackSSJ4LB';M.FORM_COLORS.BlackSSJ4LB=M.FORM_COLORS.SSJ4
FORMS[#FORMS+1]='BlackSSJ5';M.FORM_COLORS.BlackSSJ5=M.FORM_COLORS.SSJ5
FORMS[#FORMS+1]='BlackGod';M.FORM_COLORS.BlackGod=M.FORM_COLORS.SSG
FORMS[#FORMS+1]='BlackUI';M.FORM_COLORS.BlackUI=M.FORM_COLORS.UI
FORMS[#FORMS+1]='BlackMUI';M.FORM_COLORS.BlackMUI=M.FORM_COLORS.MUI
FORMS[#FORMS+1]='BlackMUI2';M.FORM_COLORS.BlackMUI2=M.FORM_COLORS.MUI2
FORMS[#FORMS+1]='BlackMUI3';M.FORM_COLORS.BlackMUI3=M.FORM_COLORS.MUI3
FORMS[#FORMS+1]='BlackRose';M.FORM_COLORS.BlackRose={R=1,G=.08,B=.55}
FORMS[#FORMS+1]='BlackRose2';M.FORM_COLORS.BlackRose2={R=1,G=.08,B=.55}
FORMS[#FORMS+1]='BlackRose3';M.FORM_COLORS.BlackRose3={R=1,G=.08,B=.55}
M.FORM_COLORS.BlackSSJ4LB={R=1,G=.08,B=.5}
M.FORM_COLORS.CCGoku=M.FORM_COLORS.SSB;FORMS[#FORMS+1]='CCGoku'


-- New Super Broly family uses the same shared form markers as appearance/power.
for _,row in ipairs(require('goku_broly_data').forms)do
 FORMS[#FORMS+1]=row.name
 M.FORM_COLORS[row.name]=({BrolyUI=M.FORM_COLORS.MUI,BrolyGod=M.FORM_COLORS.SSG,BrolyBlue=M.FORM_COLORS.SSB,BrolySSJ=M.FORM_COLORS.SSJ,BrolySSJ2=M.FORM_COLORS.SSJ2,BrolySSJ3=M.FORM_COLORS.SSJ3,BrolySSJ4=M.FORM_COLORS.SSJ4,BrolySSJ5=M.FORM_COLORS.SSJ5,BrolySSJ6=M.FORM_COLORS.SSJ6,BrolySSJ7=M.FORM_COLORS.SSJ7Hell,BrolySSJ8=M.FORM_COLORS.GokuAFSSJ8,BrolySSJ9=M.FORM_COLORS.SSJ7Hell,BrolySSJ10=M.FORM_COLORS.GokuAFSSJ10})[row.name]or{R=.589621,G=1,B=.238941}
end

for name,donor in pairs(require('goku_vegeta_data').donors)do FORMS[#FORMS+1]=name;M.FORM_COLORS[name]=M.FORM_COLORS[donor]or M.BLUE end

local POWER={[1]='Base',[50]='SSJ',[100]='SSJ2',[400]='SSJ3',[12000]='SSJ4',[1200000]='SSJ5',[60000000]='SSJ6',[3000000000]='SSJ6Primal',[150000000000]='SSJ7Hell',[1000000]='SSG',[50000000]='SSB',[100000000]='SSB2',[400000000]='SSB3',[40000000000]='SSB4',[5000000000]='UI',[250000000000]='MUI',[500000000000]='MUI2',[2000000000000]='MUI3',[200000000000000]='UltraDivine'}

-- Shared option (same Lua VM as the skill menu). Persisted next to the mod.
local settingsFile='Mods/GokuKameMenu/kame_color.txt'
M.formColor=false
do
    local ok,f=pcall(io.open,settingsFile,'r')
    if ok and f then local s=f:read('*l');f:close();M.formColor=(s=='form') end
end
-- "Clear view": disables NS_Beam's root (the blue wall around the shooter)
-- and the big tip sphere at the aim point; see build/setParams below.
-- Claude 2026-11-21 job 2134 RAZUL_FRAME (user video 13:23 'elimizin etrafinda ... 2 kure var biri parlak olan digeri ise cerceve gibi olan daha soluk
--  olan. cerceve hareket edince once biraz bekliyor sonra takip ediyor ... temiz seceneginde kaldirilmis halini kullanicagiz' + decision: GORUS): GORUS: TEMIZ
--  now hides ONLY the root's swirl frame = NS_Beam Root_Outside (M_Energy_Noise shell at User.Beam Start; its particles stay where they were born
--  while the shooter moves, so it lags, and the aim respawns re-create it). The bright core (Root_Inside) and Root_Shadow / Root_Burst are back,
--  at the GORUS: NORMAL sizes (below 75 % the capped root-only component, as NORMAL); the big white tip balls at the beam end (Tip_Aura /
--  Tip_Outside mesh shells, User.Scale_E_Mesh) are visible again too (user: 'isin ucundaki beyaz top gizlenmesin'). GORUS: TEMIZ = GORUS: NORMAL
--  except Root_Outside. GORUS: NORMAL and the PATLAMA modes unchanged. Log: RAZUL_FX clear view frame (Root_Outside) off.
local viewFile='Mods/GokuKameMenu/kame_view.txt'
M.clearView=false
do
    local ok,f=pcall(io.open,viewFile,'r')
    if ok and f then local s=f:read('*l');f:close();M.clearView=(s=='clear') end
end
function M.setClearView(on)
    M.clearView=on==true
    pcall(function()local f=io.open(viewFile,'w');if f then f:write(M.clearView and 'clear' or 'normal');f:close() end end)
end
function M.setFormColor(on)
    M.formColor=on==true
    pcall(function()local f=io.open(settingsFile,'w');if f then f:write(M.formColor and 'form' or 'blue');f:close() end end)
end

function M.new(log,options)
    options=options or{}
    local r={}
    local niagara=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')
    local gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics')
    local timing={}
    local timingError
    local function syncTime(c,context)
        if not valid(c)then return end
        local ok,why=pcall(function()
            if not timing[c]then c:SetForceSolo(true);timing[c]={}end
            local world=gameplay:GetGlobalTimeDilation(context)
            assert(type(world)=='number' and world>0,'Invalid skill world clock')
            local owner=c:GetOwner();local ownerScale=1
            if valid(owner)then
                local v=owner:GetPropertyValue('CustomTimeDilation')
                if type(v)=='number' and v>0 then ownerScale=v end
            end
            -- Solo component ticks already include its owning actor dilation.
            -- Attached hand FX belong to the compensated player; location FX
            -- belong to WorldSettings and need their own inverse-world rate.
            local rate=1/(world*ownerScale);local t=timing[c]
            if t.rate~=rate then c:SetCustomTimeDilation(rate);t.rate=rate end
        end)
        if not ok and timingError~=tostring(why)then timingError=tostring(why);log('RAZUL_FX clock error '..tostring(why))end
    end
    local markers,nextDiscovery={},0
    local function asset(path) return StaticFindObject(path..'.'..path:match('[^/]+$')) end
    local function orbSystem() return asset('/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Energy') end
    local function beamSystem() return asset('/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Beam') end
    -- Claude 2026-11-01 (user 20:45 'kamehameha ve onu kullanan skillerin eski secenegi gallick gun'in patlama efektiyle ayni olsun'):
    -- GALICK_HIT - the RAZUL beam shows Galick Gun's (native Mana Wave) impact NS_Infinite_Impact_1 where it hits, same colour
    -- factor and size rule as kamehameha_manawave (beam colour x4, beam scale x1.5). Visual only; set M.GALICK_HIT=false to drop it.
    local HIT_PATH='/Game/Beam_VFX_Pack/VFX/Infinite_Beam_Group/Infinite_Beam_1/NS_Infinite_Impact_1'
    local function hitSystem()
        local o=asset(HIT_PATH)
        if not valid(o)then pcall(function()require('goku_kame_preload').want(HIT_PATH..'.NS_Infinite_Impact_1')end) end -- job 1490 KAME_PRELOAD: no blocking load in the beam
        return o
    end
    local reported=false
    function r.available()
        local ok=valid(niagara) and valid(orbSystem()) and valid(beamSystem())
        if not ok and not reported then reported=true;log('RAZUL_FX unavailable; using previous Kamehameha mesh FX') end
        if ok and not reported then reported=true;log('RAZUL_FX ready (NS_Energy + NS_Beam)') end
        return ok
    end
    function r.form(actor)
        local discover=os.time()>=nextDiscovery
        if discover then nextDiscovery=os.time()+1 end
        for _,name in ipairs(FORMS) do
            local marker=markers[name]
            if not valid(marker) and discover then
                marker=StaticFindObject('/Game/GokuForms/Runtime/GokuAssetLibrary.GokuPowerForm'..name);markers[name]=marker
            end
            if valid(marker) and marker:GetPropertyValue('bIsFullyLoaded')==true then return name end
        end
        local ok,m=pcall(function()return actor:GetPropertyValue('TransformMultipler')end)
        return ok and POWER[m] or 'Base'
    end
    function r.color(actor)
        if options.color then local color=options.color(actor);if color then return color end end
        if not M.formColor then return M.BLUE end
        return M.FORM_COLORS[r.form(actor)] or M.BLUE
    end
    local function lc(c,k) return {R=c.R*k,G=c.G*k,B=c.B*k,A=1} end
    local function fraction(ratio) return M.MIN_FRACTION+(1-M.MIN_FRACTION)*clamp(ratio) end
    -- Claude 2026-10-29: per-beam visual-only factor (Galick Gun 50%); hit/trace radius never reads these.
    local function vscale() local k=options.visualScale and options.visualScale();return type(k)=='number'and k>0 and k or 1 end
    function r.orbScale(ratio) return (M.ORB_MIN_SCALE+(M.ORB_FULL_SCALE-M.ORB_MIN_SCALE)*clamp(ratio))*vscale() end
    -- job 2170 BEAM_SIZE: options.beamSize (engine, AYARLAR ISIN BOYUTU) rescales the charge -> size fraction; none / error = fraction(ratio) as before
    local function sized(ratio)local f=options.beamSize;if type(f)=='function'then local ok,v=pcall(f,ratio,fraction);if ok and type(v)=='number'and v==v and v>0 and v<math.huge then return v end end;return fraction(ratio)end
    function r.beamScale(ratio) return M.BEAM_FULL_SCALE*sized(ratio)*vscale() end -- job 2170 BEAM_SIZE (was fraction(ratio))

    -- Claude 2026-10-29 (user 10:09 Gigantic Cannon 'iki eliyle 2 enerji topu'): one orb in EACH hand when options.twoHands().
    local function dualStart(mesh,actor)
        local d={dual=true,orbs={}}
        for i,socket in ipairs({'hand_l','hand_r'})do
            local c=niagara:SpawnSystemAttached(orbSystem(),mesh,FName(socket),vec(0,socket=='hand_l'and -10 or 10,0),{Pitch=0,Yaw=0,Roll=0},0,true,true,0,true)
            assert(valid(c),'NS_Energy spawn failed');c:SetVariableFloat(FName('User.LifeTimeEnergy'),30);d.orbs[i]=c
        end
        r.updateCharge(d,actor,0);return d
    end
    function r.startCharge(mesh,actor)
        if options.twoHands and options.twoHands()then return dualStart(mesh,actor)end
        local socket,offset='hand_r',vec(0,10,0);if options.chargeAnchor then local s,p=options.chargeAnchor(mesh);if s then socket,offset=s,p end end
        local t0=os.clock() -- CLAUDE 1950 CHARGE_PERF: spawn / first update timed (kamehameha_engine logs them), nothing else changes
        local c=niagara:SpawnSystemAttached(orbSystem(),mesh,FName(socket),offset,{Pitch=0,Yaw=0,Roll=0},0,true,true,0,true)
        M.perfSpawn=(os.clock()-t0)*1000
        assert(valid(c),'NS_Energy spawn failed')
        c:SetVariableFloat(FName('User.LifeTimeEnergy'),30)
        local t1=os.clock()
        r.updateCharge(c,actor,0)
        M.perfFirst=(os.clock()-t1)*1000
        return c
    end
    function r.updateCharge(c,actor,ratio)
        if type(c)=='table'and rawget(c,'dual')then local any=false;for _,o in ipairs(c.orbs)do if r.updateCharge(o,actor,ratio*.8)then any=true end end;return any end
        if not valid(c) then return false end
        syncTime(c,actor)
        c:SetVariableLinearColor(FName('User.ColorEnergy'),lc(r.color(actor),100))
        c:SetVariableFloat(FName('User.Scale'),r.orbScale(ratio))
        return true
    end
    -- NS_Beam was authored for Razul's straight projectile: its body ribbons are
    -- world-space and keep their spawn-time positions, so turning the beam left
    -- a ghost trail. The visible system therefore sits at the beam FRONT (its
    -- local-space tip faces +X along the beam, like Razul's projectile) and is
    -- respawned whenever the aim turns past RESPAWN_DEGREES.
    local RESPAWN_COS=math.cos(math.rad(1.5))
    -- NS_Beam's root (the blue "wall" sphere around the shooter) is drawn by
    -- the Root_* emitters at Beam Start; all emitters share User.Scale_E.
    -- User request: below 75% charge the root keeps the size it has at ~27%
    -- charge (ROOT_CAP_RATIO) while the beam body/tip still grow with charge.
    -- So below 75% the beam runs as TWO NS_Beam components: the body/tip one
    -- with its root emitters disabled, and a root-only one at the capped scale.
    -- At >=75% one component draws everything at full size.
    M.ROOT_CAP_RATIO=0.27
    M.ROOT_FULL_CHARGE=0.75
    local ROOT_EMITTERS={'Root_Inside','Root_Outside','Root_Shadow','Root_Burst'}
    local BODY_EMITTERS={'Beam_Insaide','Beam_Outside','Tip_Burst','Tip_Outside','Tip_Inside','Tip_Aura'}
    local FRAME_EMITTERS={'Root_Outside'} -- job 2134 RAZUL_FRAME: the frame GORUS: TEMIZ hides
    local disableReported={}
    local function disable(c,names,label)
        local done,why=0,nil
        for _,name in ipairs(names) do
            local ok,err=pcall(function()c:SetEmitterEnable(FName(name),false)end)
            if ok then done=done+1 else why=err end
        end
        if not disableReported[label] then
            disableReported[label]=true
            log('RAZUL_FX '..label..': emitters disabled='..done..'/'..#names..(why and (' error='..tostring(why)) or ''))
        end
        return done==#names
    end
    function r.rootScale(ratio)
        if clamp(ratio)>=M.ROOT_FULL_CHARGE then return r.beamScale(ratio) end
        return math.min(r.beamScale(ratio),r.beamScale(M.ROOT_CAP_RATIO))
    end
    local function spawnBeam(world,front,rotation)
        -- Configure before activation: auto-activation can spawn the root burst
        -- before emitter suppression, leaving its existing particles on screen.
        local c=niagara:SpawnSystemAtLocation(world,beamSystem(),front,rotation,vec(1,1,1),true,false,0,true)
        assert(valid(c),'NS_Beam spawn failed')
        return c
    end
    local function setParams(c,actor,start,direction,front,s)
        syncTime(c,actor)
        -- v5 (user 16:40 'dikey ilerleyip yere baglaniyor'): Beam Start also drives the body ribbons (system script), so it
        -- is never moved; TEMIZ hides the root (Root_Outside M_Energy_Noise swirl + Root_Inside/Shadow/Burst) by emitter
        -- toggle instead, re-applied on every update for the whole shot (see apply).
        c:SetVariableVec3(FName('User.Beam Start'),start)
        c:SetVariableVec3(FName('User.Beam End'),front)
        c:SetVariableVec3(FName('User.Axis'),direction)
        c:SetVariableLinearColor(FName('User.ColorEnergy'),lc(r.color(actor),7))
        c:SetVariableFloat(FName('User.Scale_E'),s)
        -- v4 (user 16:33 video: giant white ball in TEMIZ): the Tip_Aura/Tip_Outside mesh shells are hidden again in TEMIZ
        -- (User.Scale_E_Mesh, reliable); with the root moved away (above) TEMIZ shows only the body ribbons + tip sparks.
        local m=s -- job 2134: the tip balls stay visible in GORUS: TEMIZ too (was M.clearView and 0.0001 or s)
        c:SetVariableVec3(FName('User.Scale_E_Mesh'),vec(m,m,m))
    end
    -- Creates the component(s) for one beam "generation" (start or respawn).
    local function build(fx,front,rotation)
        fx.comp=spawnBeam(fx.world,front,rotation)
        fx.activated=false;fx.clearView=M.clearView;fx.cleanSince=nil
        fx.root=nil
        -- Claude 2026-10-29 (user 15:46/16:25): TEMIZ = NORMAL beam with only the root swirl moved away (see setParams).
        local split=fx.capRoot -- job 2134: GORUS: TEMIZ keeps the root (only its frame is hidden, see apply); was fx.capRoot or M.clearView
        if not split then return end
        if not disable(fx.comp,ROOT_EMITTERS,'body without root') then
            -- No runtime emitter toggle in this build: one component, whole
            -- beam capped below 75% (root cannot be sized separately).
            fx.noSplit=true;return
        end
        -- job 2134: (was 'if M.clearView then return end': no root component in GORUS: TEMIZ)
        local ok,c=pcall(spawnBeam,fx.world,front,rotation)
        if ok and valid(c) then
            if disable(c,BODY_EMITTERS,'root only') then fx.root=c
            else r.stopNow(c);fx.noSplit=true end
        end
    end
    local function apply(fx,actor,start,direction,front,ratio)
        local s=r.beamScale(ratio)
        if fx.noSplit and fx.capRoot then s=r.rootScale(ratio) end
        setParams(fx.comp,actor,start,direction,front,s)
        if valid(fx.root) then setParams(fx.root,actor,start,direction,front,r.rootScale(ratio)) end
        if not fx.activated then
            -- Initialize the instance with final user parameters, then repeat
            -- suppression before its first game tick (uninitialized instances
            -- may not yet accept per-emitter enable changes).
            fx.comp:Activate(true)
            if fx.capRoot and not fx.noSplit then disable(fx.comp,ROOT_EMITTERS,'initialized body without root')end -- job 2134: was (fx.capRoot or fx.clearView)
            if valid(fx.root)then fx.root:Activate(true);disable(fx.root,BODY_EMITTERS,'initialized root only')end
            fx.activated=true
        end
        if fx.clearView then -- job 2134 RAZUL_FRAME: GORUS: TEMIZ = only the frame off, on the component that draws the root (every update, as before)
            local rc=valid(fx.root)and fx.root or((not fx.capRoot or fx.noSplit)and fx.comp or nil)
            if rc then disable(rc,FRAME_EMITTERS,'clear view frame (Root_Outside) off')end
        end
    end
    local hitReported=false
    local function placeHit(fx,actor,front,rotation,ratio)
        if not valid(fx.hit)then return end
        local w=r.beamScale(ratio)*1.5
        pcall(function()fx.hit:K2_SetWorldLocationAndRotation(front,rotation,false,{},true)end)
        pcall(function()fx.hit:SetWorldScale3D(vec(w,w,w))end)
        local col=lc(r.color(actor),M.HIT_HDR)
        for _,n in ipairs({'User.Color','Color'})do pcall(function()fx.hit:SetVariableLinearColor(FName(n),col)end)end
    end
    local function startHit(fx,actor,front,rotation,ratio)
        if M.GALICK_HIT==false then return end
        local ok,why=pcall(function()
            local sys=hitSystem();assert(valid(sys),'NS_Infinite_Impact_1 not resident')
            fx.hit=niagara:SpawnSystemAtLocation(fx.world,sys,front,rotation,vec(1,1,1),false,false,0,true)
            assert(valid(fx.hit),'impact spawn failed')
            placeHit(fx,actor,front,rotation,ratio);fx.hit:Activate(true)
        end)
        if not hitReported then hitReported=true;log('RAZUL_FX GALICK_HIT '..(ok and'impact on'or('unavailable: '..tostring(why))))end
    end
    function r.startBeam(world,actor,start,direction,rotation,ratio)
        local front=vec(start.X+direction.X,start.Y+direction.Y,start.Z+direction.Z)
        local fx={world=world,dir=direction,respawns=0,
            capRoot=clamp(ratio)<M.ROOT_FULL_CHARGE and r.beamScale(ratio)>r.rootScale(ratio)}
        build(fx,front,rotation)
        apply(fx,actor,start,direction,front,ratio)
        startHit(fx,actor,front,rotation,ratio)
        return fx
    end
    function r.updateBeam(fx,actor,start,direction,rotation,length,ratio)
        if not fx or not valid(fx.comp) then return false end
        local front=vec(start.X+direction.X*length,start.Y+direction.Y*length,start.Z+direction.Z*length)
        local d=fx.dir;local dot=d.X*direction.X+d.Y*direction.Y+d.Z*direction.Z
        -- Respawning destroys/creates a Niagara component; cap it at 4 per
        -- second (it ran >100 times per shot and coincided with a UE4SS crash).
        local now=os.clock()
        if fx.clearView~=M.clearView or dot<RESPAWN_COS and now-(fx.lastRespawn or 0)>=0.25 then
            fx.lastRespawn=now
            -- Kill the old system(s) outright (no lingering particles), then respawn.
            local old,oldRoot=fx.comp,fx.root
            build(fx,front,rotation);fx.dir=direction;fx.respawns=fx.respawns+1
            r.stopNow(old);r.stopNow(oldRoot)
        else
            fx.comp:K2_SetWorldLocationAndRotation(front,rotation,false,{},true)
            if valid(fx.root) then fx.root:K2_SetWorldLocationAndRotation(front,rotation,false,{},true) end
        end
        apply(fx,actor,start,direction,front,ratio)
        placeHit(fx,actor,front,rotation,ratio)
        return true
    end
    function r.stopNow(c)
        if not valid(c) then return end
        pcall(function()c:DeactivateImmediate()end)
        pcall(function()c:K2_DestroyComponent(c:GetOwner())end)
        timing[c]=nil
    end
    function r.stop(c)
        if type(c)=='table'and rawget(c,'dual')then for _,o in ipairs(c.orbs)do r.stopNow(o)end;return end
        if type(c)=='table' and not c.IsValid then
            if c.respawns and c.respawns>0 then log('RAZUL_FX beam respawns='..c.respawns) end
            r.stopNow(c.root);r.stopNow(c.hit)
            return r.stopNow(c.comp)
        end
        r.stopNow(c)
    end
    return r
end
return M
