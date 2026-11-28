-- Cosmetic selection shared between the independent power/appearance Lua VMs.
-- job 1190 (user 22:24 'bu kostumu sil'): Miggate is disabled = hidden in the F2 menu and the costume lock / Shenron pool; the row
-- stays so every index (costume memory, icons) is unchanged.
local M={}
M.rows={{name='Original'},{name='OmniMan'},{name='Suit'},{name='Viltrumite'},{name='GrandPriest'},{name='ViltrumiteUI'},{name='ViltrumiteUISign'},{name='Casual'},{name='JJK'},{name='GPOutfit'},{name='GalacticPatrol'},{name='GokuBlackGi'},{name='BattleArmor'},{name='Miggate',disabled=true},{name='Akatsuki'},{name='BlackSuit'},{name='PM'},{name='BardockArmor'},{name='BlackOutfit'},{name='Daima'},{name='FnF'},{name='RaditzGi'},{name='RippedShirt'},{name='Whis'},{name='WrathDragon'},{name='Yardrat'},{name='BlackRippedGi'},{name='EOZ'},{name='Early2'},{name='Early4'},{name='Early5'},{name='End'},{name='End1'},{name='GT'},{name='GTNew'},{name='Jog'},{name='Mid'},{name='BlackGiGV'},{name='GPOutfitDamaged'},{name='GPOutfitDamaged2'},{name='BlackSuitDamaged'},{name='YardratGlasses'},{name='BlackGiRingless'},{name='BlackGiRing'},{name='CrimsonMasked'},{name='CrimsonFullPower'},{name='CrimsonFullPowerAlt'},{name='CrimsonLegendary'},{name='CrimsonMasked2'},{name='CrimsonMaskedRose'},{name='SupermanBlue'},{name='SupermanBlack'},{name='SupermanBlueNoCape'},{name='SupermanBlackNoCape'}}
for _,name in ipairs({"STPGoku","DripGoku","WorldCupGoku","DivineBlack"})do M.rows[#M.rows+1]={name=name}end
-- Claude 2026-10-28 (user 23:14): Goku costumes from the new downloads (gokuvegetacostumesneo).
for _,name in ipairs({"NeoEarly1","NeoEarly3","NeoPowerPole","NeoEndSS3","NeoEndSS3Dmg","NeoBelt","NeoBeltDmg","NeoBeltDmg2","NeoNoBelt","NeoNoBeltDmg","NeoNoBeltDmg2"})do M.rows[#M.rows+1]={name=name}end
-- Claude 2026-11-11 job 1413b GOKU_AF_REAL: new Goku / Black wardrobe bodies (SDBH, Xeno, Goku2, Time Breaker, Legend, Black Kai...), /Game/GokuCostumesAddon2;
-- wearable in every Goku / Black form (costume body + the form head), locked / shop / Shenron / MAXLEVEL like every other row.
for _,name in ipairs({"SDBHGoku","SDBHGokuUT","SDBHGokuAlt","SDBHGokuDmg","SDBHGokuDmg2","XenoGoku","XenoGokuAlt","XenoGokuDmg","XenoGokuGT","XenoGokuDaima","XenoGokuSSJ4","GokuSquared","GokuSquaredShirtless","TimeBreakerGoku","LegendGoku","TimeBreakerBlack","BlackKai"})do M.rows[#M.rows+1]={name=name}end
local function valid(o)return o and o:IsValid()end
function M.new(asset,tag,log)
    local source=asset('/Game/GokuWardrobe/Runtime/GokuWardrobeLibrary.GokuWardrobeLibrary')
    local class=StaticFindObject('/Script/Engine.ObjectLibrary')
    local retained=StaticConstructObject(class,source:GetOuter(),FName('GokuWardrobeRetained'..tag),0x80,0,false,false,source)
    assert(valid(retained),'Wardrobe retention failed')
    local markers={}
    for i,row in ipairs(M.rows) do
        local name='GokuCostume'..row.name
        local marker=StaticFindObject('/Game/GokuWardrobe/Runtime/GokuWardrobeLibrary.'..name)
        if not valid(marker) then
            marker=StaticConstructObject(class,source:GetOuter(),FName(name),0x80,0,false,false,nil)
            assert(valid(marker),'Costume marker missing: '..name)
            marker:SetPropertyValue('bIsFullyLoaded',false)
        end
        markers[i]=marker
    end
    local supermanSource=asset('/Game/GokuSuperman/Runtime/GokuSupermanLibrary.GokuSupermanLibrary')
    local retainedSuperman=StaticConstructObject(class,supermanSource:GetOuter(),FName('GokuSupermanRetained'..tag),0x80,0,false,false,supermanSource)
    assert(valid(retainedSuperman),'Superman wardrobe retention failed')
    local nightSource=asset('/Game/GokuNightCostumes/Runtime/GokuNightCostumesLibrary.GokuNightCostumesLibrary')
    assert(valid(nightSource),'New wardrobe library missing')
    local retainedNight=StaticConstructObject(class,nightSource:GetOuter(),FName('GokuNightCostumesRetained'..tag),0x80,0,false,false,nightSource)
    assert(valid(retainedNight),'New wardrobe retention failed')
    local addonSource=asset('/Game/GokuCostumesAddon/Runtime/GokuCostumesAddonLibrary.GokuCostumesAddonLibrary');assert(valid(addonSource),'New costume library missing')
    local retainedAddon=StaticConstructObject(class,addonSource:GetOuter(),FName('GokuCostumesAddonRetained'..tag),0x80,0,false,false,addonSource)
    assert(valid(retainedAddon),'New costume retention failed')
    local retainedAddon2 -- job 1413b GOKU_AF_REAL: soft (a missing pak must not break the wardrobe)
    pcall(function()local s=asset('/Game/GokuCostumesAddon2/Runtime/GokuCostumesAddon2Library.GokuCostumesAddon2Library');if valid(s)then retainedAddon2=StaticConstructObject(class,s:GetOuter(),FName('GokuCostumesAddon2Retained'..tag),0x80,0,false,false,s)end end)
    local api={retained=retained,retainedSuperman=retainedSuperman,retainedNight=retainedNight,retainedAddon=retainedAddon,retainedAddon2=retainedAddon2}
    function api.selected()
        for i=2,#markers do if markers[i]:GetPropertyValue('bIsFullyLoaded') then return M.rows[i].name end end
        return 'Original'
    end
    function api.select(index)
        assert(M.rows[index],'Invalid costume')
        for i,marker in ipairs(markers) do marker:SetPropertyValue('bIsFullyLoaded',i==index) end
        log('Kostum: '..M.rows[index].name)
    end
    return api
end
function M.body(api,assets,asset,log)
    local current
    -- Claude 2026-10-17: during a pawn handoff/teardown the costume actor is attached to (and
    -- master-posed on) a pawn mid-destruction; calling into it there crashed the game
    -- (EXCEPTION_ACCESS_VIOLATION after 'PAWN GECISI'). Teardown paths only drop the handle;
    -- the actor's 5 s lifespan removes it natively. Live destroy only for same-pawn changes.
    local function stop(destroy)
        local old=current;current=nil
        if destroy and old and valid(old.actor) then pcall(function()old.actor:K2_DestroyActor()end) end
    end
    local function update(active)
        if active and require('goku_broly_assets').is(active.form)then stop(current and current.pawn==active.actorName);return end
        local selected=api.selected()
        if selected=='Original' then stop(current and current.pawn==active.actorName);return end
        local rig=active.flightSkeleton and 'Flight' or 'ALS';local key=active.actorName..':'..selected..':'..rig
        if current and (current.key~=key or not valid(current.actor) or not valid(current.component)) then stop(current.pawn==active.actorName) end
        if current then current.actor:SetLifeSpan(5);return end
        local row=assert(assets.costumes[selected] and assets.costumes[selected][rig],'Costume assets missing')
        local actor
        local ok,why=pcall(function()
            local mesh=asset(row.mesh);assert(mesh:GetSkeleton():GetFullName()==active.animationSkeletonName,'Costume skeleton mismatch')
            actor=active.actor:GetWorld():SpawnActor(StaticFindObject('/Script/Engine.SkeletalMeshActor'),active.component:K2_GetComponentLocation(),{Pitch=0,Yaw=0,Roll=0})
            assert(valid(actor),'Costume body spawn failed');actor:SetLifeSpan(5);actor:SetActorEnableCollision(false)
            local component=actor:GetPropertyValue('SkeletalMeshComponent');assert(valid(component),'Costume component missing')
            component:SetCollisionEnabled(0);component:SetSkeletalMesh(mesh,true)
            for i,path in ipairs(row.materials) do component:SetMaterial(i-1,asset(path)) end
            actor:K2_AttachToComponent(active.component,FName('None'),2,2,2,false)
            component:SetMasterPoseComponent(active.component,true)
            component:SetVisibility(true,false)
            current={actor=actor,component=component,key=key,pawn=active.actorName}
            log('Kostum govdesi: '..selected..' / '..rig)
        end)
        if not ok then if valid(actor) then pcall(function()actor:K2_DestroyActor()end) end;error(why) end
    end
    return {update=update,stop=stop}
end
return M
