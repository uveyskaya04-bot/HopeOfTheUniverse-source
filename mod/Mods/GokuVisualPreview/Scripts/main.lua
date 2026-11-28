pcall(function()require('goku_save_slot').install({role='reader',log=function(s)print('[GokuVisualPreview] '..s..'\n')end})end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: per-save progress (must stay the first line)
pcall(function()require('goku_log_throttle').install()end) -- Claude 2026-11-05 job 761 LOG_THROTTLE
local TransformClock=require('goku_transform_clock')
local clothing
local wings
local Travel=require('goku_travel_guard')
local ExecuteInGameThread=Travel.queue
local LoopAsync=Travel.loop
local BlackAssets=require('goku_black_assets')
local Broly=require('goku_broly_assets')
-- Claude 2026-11-05 job 1040 FAST_START (user 19:48 'oyunun acilmasi uzun suruyor'): at startup only the hero you played last is preloaded
-- (Goku's own packs as always); Broly / Vegeta / Gohan / Trunks / Gogeta / Vegito load the first time you pick them (one wait then, as
-- before job 749). AYARLAR > OYNANIS > HAZIR > HIZLI ACILIS: KAPALI = old behaviour (every character at startup).
gokuFastStart={FILE='Mods/GokuVisualPreview/fast_start.txt',LAST='Mods/GokuVisualPreview/last_hero.txt'}
function gokuFastStart.on()local f=io.open(gokuFastStart.FILE,'r');local v=f and f:read('*l');if f then f:close()end;return not((v or''):lower():match('off'))end
function gokuFastStart.last()local f=io.open(gokuFastStart.LAST,'r');local v=f and f:read('*l');if f then f:close()end;if v and v:match('%S')then return(v:gsub('%s+$',''))end;return nil end
function gokuFastStart.remember(form,logger)
 if type(form)~='string'then return end;local fam=form:match('^Vegeta(Gohan)')or form:match('^Vegeta(Trunks)')or form:match('^Vegeta(Gogeta)')or form:match('^Vegeta(Vegito)')or form:match('^Vegeta(Kale)')or form:match('^Vegeta(Caulifla)')or form:match('^Vegeta(Kefla)')or Broly.family(form);if gokuFastStart.fam==fam and gokuFastStart.saved then return end
 local f=io.open(gokuFastStart.LAST,'w');if f then f:write(form);f:close();gokuFastStart.fam=fam;gokuFastStart.saved=true end
 if not gokuFastStart.firstAt then gokuFastStart.firstAt=os.clock();if logger then logger(string.format('STARTUP first appearance at %.1f s after launch',gokuFastStart.firstAt))end end
end
local Vegeta=require('goku_vegeta_assets')
local BrolyTravel=require('goku_broly_travel')
-- All-form appearance bridge; native AnimBP retained.
local UEHelpers = require('UEHelpers')
-- Claude 2026-10-22 (user 10:33): True Protector auras (Omen flame + rising True Protector aura) in form colours + form DBSZ material (goku_omen_aura.lua).
-- Shelved: goku_annihilation_aura (not visible) and goku_dbsz_aura (old custom auras); put either name on the next line to restore it.
-- SZ_ONLY_AURA (user 31.10 19:39): our auras off, Sparking Zero source auras on. Put SZ_ONLY_AURA=false and 'goku_omen_aura' back to undo.
SZ_ONLY_AURA=true
-- Claude 2026-11-03 17:31 (user 'ssj2-3-4 kivilcimlarimiz gitmis, butun ssj2-3-4 modellerine ekle'): our SSJ2/3/4 source-mesh VAT sparks
-- stay on together with the Sparking Zero auras, for every hero form whose aura donor is an SSJ2/3/4-type form.
SPARKS_WITH_SZ=true
local dbszAura do local ok,m=pcall(require,SZ_ONLY_AURA and'goku_dbsz_aura'or'goku_omen_aura');dbszAura=ok and m or {sync=function()return true end,stop=function()end};if not ok then print('[GokuVisualPreview] DBSZ aura module: '..tostring(m)..'\n') end end
-- Claude 2026-10-18: DBSZ Goku battle voice (attack/hurt/dodge/ki/power-up shouts).
local instinct
local gokuVoice do local ok,m=pcall(require,'goku_voice');gokuVoice=ok and m or {sync=function()end,stop=function()end};if not ok then print('[GokuVisualPreview] voice module: '..tostring(m)..'\n') end end
local materialNames={
    'MI_0000_00_00_HIR000',
    'MI_0000_40_00_SHT000',
    'MI_0000_00_00_BTS001',
    'MI_0000_00_00_BTS000',
    'MI_0000_00_00_BTS002',
    'MI_0000_00_00_BTS003',
    'MI_LNE000',
    'MI_0000_00_00_DGI000',
    'MI_0000_00_00_DGI001',
    'MI_0000_00_00_EYB000',
    'MI_0000_40_00_EYE001',
    'MI_0000_00_00_FCE000',
    'MI_0000_40_00_EYE000',
    'MI_MTH000',
    'MI_0000_00_00_SKN001',
    'MI_SWT000',
    'MI_0000_00_00_SKN000',
}
local state, pending = nil, false
local parked={}
local parkedOrder={}
local wanted,nextRetry=true,0
local runtimeReady=false
local pawnFast -- job 2193 PAWN_FAST (goku_pawn_fast.lua): new pawn -> native parts hidden + our mesh in the same frame
Travel.listen(function()state=nil;parked={};parkedOrder={};pending=false;nextRetry=os.time()+3 end)
local stopAura,updateAura,stopTransform
local wardrobeAPI,wardrobeBody,wardrobeAssets
local cinematicAvatar
local kiAudio
local runtimeLibrary
local blackFaceFixLibrary
local assetCache={}
local lastToggle=-math.huge
-- Claude 2026-10-31 LOG_FILTER (user 'logda olmamasi gereken'): verbose diagnostics off (LOG_VERBOSE=true brings them back),
-- periodic status lines are written only when their text changes.
LOG_VERBOSE=rawget(_G,'GOKU_LOG_VERBOSE')==true
local LOG_QUIET={'^ADIM: ','^ANIM DURUMU ','^KOL POZU ','^CIZICI TANISI','^Orijinal govde ','^Goku konum=','^Goku kemik0=','^Goku materyalleri uygulandi','^Gizlenen parca sayisi','^Oyuncu govdesi: ','^FACE diag ','^FACE mouth targets','^VOICE MONTAGE .*%-> nil$','^VOICE native player muted ','^VOICE watching ','^GIZLENEN: ','^ISKELET: ','^NATIVE ANIMASYON: ','^GERI ALMA: ','^FACE driving ','^VOICE guard flag '}
local LOG_CHANGED={'^Gecis bekleniyor'}
local logLast={}
local function log(message) message=tostring(message)
 if not LOG_VERBOSE then for _,p in ipairs(LOG_QUIET)do if message:find(p)then return end end end
 for _,p in ipairs(LOG_CHANGED)do if message:find(p)then local k=p..(message:match('^%S+ (%a+)')or'');if logLast[k]==message then return end;logLast[k]=message;break end end
 print('[GokuVisualPreview] '..message..'\n') end
local valid do local function isv(o)return o:IsValid()end -- Claude 2026-11-19 job 1548 VALID_PCALL (scan #7): a stale handle whose IsValid throws is just 'not valid' (loop errors switched the module off)
 valid=function(o)if not o then return false end;local ok,v=pcall(isv,o);return ok and v==true end end
local blackFaceBinding do
 local ok,m=pcall(function()return require('goku_black_face_binding').new(log)end)
 if ok then blackFaceBinding=m;Travel.listen(m.reset)else log('BLACK_FACE_BIND unavailable '..tostring(m))end
end
local TransformImmunity=require('goku_transform_immunity').new(log)
local function eachComponent(items,callback)
    if not items then return end
    local function visit(item)
        if not item then return end
        -- New UE4SS arrays may already contain UObjects; older ones contain remote parameters.
        local direct,alive=pcall(function()return item:IsValid()end)
        if direct then if alive then callback(item)end;return end
        local ok,obj=pcall(function()return item:get()end)
        if ok and obj then
            local usable,live=pcall(function()return obj:IsValid()end)
            if usable and live then callback(obj)end
        end
    end
    if type(items)=='table' and type(items.ForEach)~='function' then
        for _,item in pairs(items)do visit(item)end
    else items:ForEach(function(_,item)visit(item)end)end
end

local OwnParts do local ok,m=pcall(require,'goku_own_parts');if ok and type(m)=='table' then OwnParts=m;log('BACK_WEAPONS on (job 2250): weapon holsters / hand + copy weapons of our modules are skipped by the native-part hider') else log('BACK_WEAPONS unavailable '..tostring(m)) end end -- Claude 2026-11-22 job 2250
local function hidePlayerPart(active,item)
    local name=valid(item) and item:GetFullName() or nil
    local owner=name and item:GetOwner() or nil
    local part=name and (name:match('%.([^%.]+)$') or name):lower() or ''
    local equipment=part:find('wing',1,true) or part:find('bow',1,true) or part:find('arrow',1,true) or part:find('sword',1,true) or part:find('staff',1,true) or part:find('weapon',1,true) or part:find('energyball',1,true)
    if not name or equipment or name==active.componentName or not valid(owner) or owner:GetFullName()~=active.actorName then return end
    if OwnParts and OwnParts.is(name) then return end -- job 2250 BACK_WEAPONS (user 14:26): our back holsters (StaticMeshComponent_N) were hidden + locked here (2194 HIDE_LOCK)
    if not active.hiddenByName[name] then
        local saved={component=item,visible=item:IsVisible()}
        if pawnFast then local ov=pawnFast.original(active.actorName,name);if ov~=nil then saved.visible=ov end end -- job 2193: true original (pre-hidden by PAWN_FAST)
        do local h;pcall(function()h=item:GetPropertyValue('bHiddenInGame')end);if type(h)=='boolean' then saved.hiddenInGame=h end -- job 2194 HIDE_LOCK
         if pawnFast and pawnFast.originalHidden then local oh=pawnFast.originalHidden(active.actorName,name);if oh~=nil then saved.hiddenInGame=oh end end end
        active.hiddenByName[name]=saved
        table.insert(active.hidden,saved)
        log('GIZLENEN: '..name)
    end
    if item:IsVisible() then item:SetVisibility(false,false) end
    pcall(function()item:SetHiddenInGame(true,false)end);local e=active.hiddenByName[name];if e then e.higSet=true end -- job 2194 HIDE_LOCK: the game's SetVisibility(true) (dash / teleport / appearance) cannot show it again
end
local function maintainHidden(active)
    if OwnParts and OwnParts.count>0 then for k,v in pairs(active.hiddenByName or {}) do if OwnParts.is(k) then -- job 2250: one of ours got in the list (older snapshot) -> out + lock released
        active.hiddenByName[k]=nil;for i=#active.hidden,1,-1 do if active.hidden[i]==v then table.remove(active.hidden,i) end end
        if valid(v.component) then pcall(function()v.component:SetHiddenInGame(false,false)end) end;log('BACK_WEAPONS released '..tostring(k:match('[^.]+$') or k)) end end end
    do local keep={} -- Claude 2026-11-19 job 1548 STALE_HIDDEN (scan #4): a destroyed part leaves the list at once (no IsValid on freed memory after GC)
        for _,saved in ipairs(active.hidden) do if valid(saved.component) then keep[#keep+1]=saved else for k,v in pairs(active.hiddenByName or {}) do if v==saved then active.hiddenByName[k]=nil end end end end
        if #keep~=#active.hidden then active.hidden=keep end
    end
    for _,saved in ipairs(active.hidden) do
        local item=saved.component
        local higOff=false -- job 2194 HIDE_LOCK: entries without the lock get it (original kept once); a cleared lock counts as re-opened
        if valid(item) then local h;pcall(function()h=item:GetPropertyValue('bHiddenInGame')end)
            if not saved.higSet then if saved.hiddenInGame==nil and type(h)=='boolean' then saved.hiddenInGame=h end;saved.higSet=true;pcall(function()item:SetHiddenInGame(true,false)end)
            elseif h==false then higOff=true end end
        if valid(item) and (higOff or item:IsVisible()) then
            local owner=item:GetOwner()
            if valid(owner) and owner:GetFullName()==active.actorName then
                item:SetVisibility(false,false);pcall(function()item:SetHiddenInGame(true,false)end)
                if not saved.reopenedLogged then
                    saved.reopenedLogged=true
                    log('ANIMASYONUN ACTIGI PARCA GIZLENDI: '..item:GetFullName())
                end
            end
        end
    end
    -- Discover late-created player meshes without scanning the whole world.
    if os.time()<(active.nextVisibilityScan or math.huge) then return end
    active.nextVisibilityScan=os.time()+1
    local ok,why=pcall(function()
        for _,className in ipairs({'SkeletalMeshComponent','StaticMeshComponent'}) do
            local class=StaticFindObject('/Script/Engine.'..className)
            if valid(class) then
                local items=active.actor:K2_GetComponentsByClass(class) or {}
                eachComponent(items,function(item) hidePlayerPart(active,item) end)
            end
        end
    end)
    if not ok and not active.visibilityScanError then
        active.visibilityScanError=true
        log('Yeni parca kontrolu okunamadi: '..tostring(why))
    end
end
local function reportComponent(label,c)
    local p=c:K2_GetComponentLocation()
    local s=c:K2_GetComponentScale()
    log(string.format('%s konum=(%.2f,%.2f,%.2f) olcek=(%.4f,%.4f,%.4f) gorunur=%s',label,p.X,p.Y,p.Z,s.X,s.Y,s.Z,tostring(c:IsVisible())))
end
local function restore(reason)
    local old=state; state=nil
    if valid(runtimeLibrary) then runtimeLibrary:SetPropertyValue("bHasBlueprintClasses",false) end
    if not old then return end
    if reason then pcall(function()require('goku_music').vanillaStop(log)end) end -- job 1388: P / 9 Days character / F2 -> our music stops (game music back unless SADECE LISTE)
    if kiAudio then kiAudio.stop() end
    if wardrobeBody then wardrobeBody.stop() end
    if stopTransform then stopTransform(old) end
    if stopAura then stopAura(old,true) end
    log('GERI ALMA BASLIYOR: '..tostring(reason or 'hata'))
    -- A pawn may still pass IsValid while its components are being torn down.
    -- Do not rebuild its renderer/animation tree during that teardown.
    if not valid(old.actor) or old.actor:IsActorBeingDestroyed() then
        if clothing then clothing.clear() end
        log('Eski pawn siliniyor; bilesenlerine dokunulmadi.')
        return
    end
    Broly.restoreOffset(old)
    for _,saved in ipairs(old.hidden or {}) do
        if valid(saved.component) then saved.component:SetVisibility(saved.visible,false)
            if saved.hiddenInGame~=nil then pcall(function()saved.component:SetHiddenInGame(saved.hiddenInGame,false)end) end end -- job 2194 HIDE_LOCK
    end
    local current=valid(old.component) and old.component:GetPropertyValue('SkeletalMesh') or nil
    -- Native code may already have replaced our mesh. Do not rebuild that
    -- renderer from an old snapshot just to disable the appearance override.
    if valid(current) and not current:GetFullName():find('/Game/Goku',1,true) then
        if clothing then clothing.restore(old.component);clothing.clear() end
        log('Native govde zaten aktif; eski mesh yeniden takilmadi.')
        return
    end
    local originalMesh=old.originalMeshName and StaticFindObject(old.originalMeshName) or nil
    if valid(old.component) and valid(originalMesh) then
        log('GERI ALMA: original mesh')
        old.component:SetSkeletalMesh(originalMesh,true)
        if clothing then clothing.restore(old.component);clothing.clear() end
        for index=0,old.materialCount-1 do
            old.component:SetMaterial(index,old.originalMaterials[index])
        end
        if old.component:GetAnimationMode()~=old.originalMode then
            old.component:SetAnimationMode(old.originalMode)
        end
        local currentClass=old.component:GetAnimClass()
        -- Appearance changes preserve the native class. Reassigning the same
        -- class needlessly recreates its animation instance during rollback.
        if valid(old.originalClass) and (not valid(currentClass)
            or currentClass:GetFullName()~=old.originalClass:GetFullName()) then
            old.component:SetAnimClass(old.originalClass)
        end
    end
    log('Original gorunus geri getirildi. Neden: '..tostring(reason or 'hata'))
end
local function player()
    local controller=UEHelpers.GetPlayerController()
    assert(valid(controller),'Oyuncu controller yok.')
    local actor=controller.Pawn
    local cls=StaticFindObject('/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C')
    assert(valid(actor),'Oyuncu pawn yok.')
    assert(not actor:IsActorBeingDestroyed(),'Oyuncu pawn geciste siliniyor.')
    local flying=actor:GetFullName():find('Dajir_Character_C',1,true)~=nil
    local flightPlayer=actor:GetFullName():match('^BP_Player_C ')~=nil
    assert(flying or flightPlayer or (valid(cls) and actor:IsA(cls)),'Desteklenmeyen oyuncu pawn: '..actor:GetFullName())
    return actor,flying
end
-- Claude 2026-11-04 job 743 (crashes 18:07 / 21:10 / 21:37, all at a form change while flying: the renderer called
-- GetMaterialResource on a freed material). Assets loaded on demand here (GokuCloth costume materials / meshes, Niagara systems)
-- were cached only in this Lua table; once a form change replaced them, the garbage collector freed them and the cached handle went
-- stale, so a later form change could put a freed material back on the mesh. Every asset handed out is now also kept in one rooted
-- ObjectLibrary (RF_MarkAsRootSet), so it can never be collected while the session runs.
local retainLib,retainList,retainSeen=nil,{},{}
function retainAsset(object)
    local ok=pcall(function()
        local key=object:GetFullName();if retainSeen[key]then return end
        if not valid(retainLib)then
            local cls=StaticFindObject('/Script/Engine.ObjectLibrary')
            retainLib=StaticConstructObject(cls,cls:GetOuter(),FName('GokuVisualAssetRetained'),0x80,0,false,false,nil)
            retainList={}
        end
        retainList[#retainList+1]=object;retainSeen[key]=true
        retainLib:SetPropertyValue('Objects',retainList)
    end)
    if not ok then retainSeen={} end
end
local function asset(path)
    if clothing then local replacement=clothing.material(path);if valid(replacement) then return replacement end end
    local object=assetCache[path] or StaticFindObject(path)
    if path:find("/Game/GokuForms/",1,true) and not path:find("/Runtime/",1,true) then
        assert(runtimeReady and valid(object),"Preloaded form asset missing: "..path)
        return object
    end
    if not valid(object) then
        local helpers=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
        assert(valid(helpers),'AssetRegistryHelpers bulunamadi.')
        log('Dosyadan dogrudan yukleniyor: '..path)
        -- UE4SS's bundled BPModLoader uses this FAssetData path on UE <= 5.0.
        -- Global LoadAsset instead requires a pre-existing asset-registry entry.
        local packagePath,name=path:match("^(.*)%.([^%.]+)$")
        local folder=packagePath:match("^(.*)/[^/]+$")
        local class=path:find("/Runtime/",1,true) and "ObjectLibrary" or "NiagaraSystem"
        if path:find('/GokuCloth/Meshes/',1,true) then class='SkeletalMesh' elseif path:find('/GokuCloth/Actors/',1,true) then class='BlueprintGeneratedClass' elseif path:find('/GokuCloth/Materials/',1,true) then class='Material' end
        object=helpers:GetAsset({ObjectPath=FName(path),PackageName=FName(packagePath),PackagePath=FName(folder),AssetName=FName(name),AssetClass=FName(class)})
    end
    assert(valid(object),'Asset bulunamadi: '..path..'; GokuBasePreview_P.pak kontrol edilmeli.')
    assetCache[path]=object
    retainAsset(object)
    return object
end
do local ok,m=pcall(require,'goku_clothing');if ok then clothing=m.new(asset,valid,log) end end
do local ok,m=pcall(require,'goku_wings');if ok then wings=m else log('Wings module: '..tostring(m))end end
local formMaterialPaths={SSJ={"/Game/GokuForms/SSJ/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_DGI001.MI_0000_00_00_DGI001","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/SSJ/Materials/MI_0000_11_00_EYE001.MI_0000_11_00_EYE001","/Game/GokuForms/SSJ/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSJ/Materials/MI_0000_11_00_EYB000.MI_0000_11_00_EYB000","/Game/GokuForms/SSJ/Materials/MI_0000_11_00_EYE000.MI_0000_11_00_EYE000","/Game/GokuForms/SSJ/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSJ/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSJ/Materials/MI_0000_21_00_HIR000.MI_0000_21_00_HIR000"},SSJ2={"/Game/GokuForms/SSJ2/Materials/MI_0000_21_00_HIR000.MI_0000_21_00_HIR000","/Game/GokuForms/SSJ2/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ2/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_DGI001.MI_0000_00_00_DGI001","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/SSJ2/Materials/MI_0000_11_00_EYE001.MI_0000_11_00_EYE001","/Game/GokuForms/SSJ2/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSJ2/Materials/MI_0000_11_00_EYB000.MI_0000_11_00_EYB000","/Game/GokuForms/SSJ2/Materials/MI_0000_11_00_EYE000.MI_0000_11_00_EYE000","/Game/GokuForms/SSJ2/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSJ2/Materials/MI_SWT000.MI_SWT000"},SSG={"/Game/GokuForms/SSG/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSG/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSG/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSG/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSG/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSG/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSG/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSG/Materials/MI_0000_00_00_DGI001.MI_0000_00_00_DGI001","/Game/GokuForms/SSG/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSG/Materials/MI_0001_62_00_EYB000.MI_0001_62_00_EYB000","/Game/GokuForms/SSG/Materials/MI_0001_62_00_EYE001.MI_0001_62_00_EYE001","/Game/GokuForms/SSG/Materials/MI_0001_42_00_FCE000.MI_0001_42_00_FCE000","/Game/GokuForms/SSG/Materials/MI_0001_62_00_EYE000.MI_0001_62_00_EYE000","/Game/GokuForms/SSG/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSG/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/SSG/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSG/Materials/MI_0001_62_00_HIR000.MI_0001_62_00_HIR000"},SSB={"/Game/GokuForms/SSB/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSB/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_DGI001.MI_0000_00_00_DGI001","/Game/GokuForms/SSB/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE001.MI_0000_43_00_EYE001","/Game/GokuForms/SSB/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYB000.MI_0000_43_00_EYB000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE000.MI_0000_43_00_EYE000","/Game/GokuForms/SSB/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSB/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_HIR000.MI_0000_43_00_HIR000"},UI={"/Game/GokuForms/UI/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/UI/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/UI/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/UI/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/UI/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/UI/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/UI/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/UI/Materials/MI_0000_00_00_DGI001.MI_0000_00_00_DGI001","/Game/GokuForms/UI/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/UI/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/UI/Materials/MI_0000_50_00_EYE001.MI_0000_50_00_EYE001","/Game/GokuForms/UI/Materials/MI_0000_50_00_FCE000.MI_0000_50_00_FCE000","/Game/GokuForms/UI/Materials/MI_0000_50_00_EYB000.MI_0000_50_00_EYB000","/Game/GokuForms/UI/Materials/MI_0000_50_00_EYE000.MI_0000_50_00_EYE000","/Game/GokuForms/UI/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/UI/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/UI/Materials/MI_0000_50_00_HIR000.MI_0000_50_00_HIR000"},MUI={"/Game/GokuForms/MUI/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/MUI/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_DGI001.MI_0000_00_00_DGI001","/Game/GokuForms/MUI/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE001.MI_0000_50_00_EYE001","/Game/GokuForms/MUI/Materials/MI_0000_50_00_FCE000.MI_0000_50_00_FCE000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_EYB000.MI_0000_51_00_EYB000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE000.MI_0000_50_00_EYE000","/Game/GokuForms/MUI/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/MUI/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_HIR000.MI_0000_51_00_HIR000"},SSJ3={"/Game/GokuForms/SSJ3/Materials/MI_0000_23_00_EYE001.MI_0000_23_00_EYE001","/Game/GokuForms/SSJ3/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSJ3/Materials/MI_0000_23_00_FCE000.MI_0000_23_00_FCE000","/Game/GokuForms/SSJ3/Materials/MI_0000_23_00_EYE000.MI_0000_23_00_EYE000","/Game/GokuForms/SSJ3/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ3/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ3/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSJ3/Materials/MI_0000_23_00_HIR000.MI_0000_23_00_HIR000"},SSJ4={"/Game/GokuForms/SSJ4/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_OBI000.MI_0000_33_00_OBI000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTM001.MI_0000_33_00_BTM001","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTM000.MI_0000_33_00_BTM000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTS000.MI_0000_33_00_BTS000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTS001.MI_0000_33_00_BTS001","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTS002.MI_0000_33_00_BTS002","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_EYE000.MI_0000_33_00_EYE000","/Game/GokuForms/SSJ4/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_EYE001.MI_0000_33_00_EYE001","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_HIR000.MI_0000_33_00_HIR000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuForms/SSJ4/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_SKN000.MI_0000_33_00_SKN000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_SKN010.MI_0000_33_00_SKN010","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_SKN001.MI_0000_33_00_SKN001","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_OBI001.MI_0000_33_00_OBI001"}}

-- Observe the existing power mod; do not register another F8/F9 handler.
local powerForms={[1]='Base',[50]='SSJ',[100]='SSJ2',[400]='SSJ3',[12000]='SSJ4',[1200000]='SSJ5',[60000000]='SSJ6',[3000000000]='SSJ6Primal',[150000000000]='SSJ7Hell',[1000000]='SSG',[50000000]='SSB',[100000000]='SSB2',[400000000]='SSB3',[40000000000]='SSB4',[5000000000]='UI',[250000000000]='MUI',[500000000000]='MUI2',[2000000000000]='MUI3',[200000000000000]='UltraDivine',[2000000000000000000]='CCGoku'}
local damagedClothes=false
-- job 1402b NO_BATTLE_DAMAGE (user 23:09): the F11 DBSZ battle damaged form meshes are shelved (costume always clean). Hidden switch
--  Mods/GokuMod/battle_damage_enable.txt = on (default off).
local function battleDamageAllowed()local v;pcall(function()local f=io.open('Mods/GokuMod/battle_damage_enable.txt','r');if f then v=f:read('*l');f:close()end end)
 return((v or''):lower():match('^%s*on'))~=nil end
local damagedMaterialPaths={Base={"/Game/GokuMod/Materials/MI_0000_00_00_HIR000.MI_0000_00_00_HIR000","/Game/GokuMod/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuMod/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuMod/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuMod/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuMod/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuMod/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuMod/Materials/MI_LNE000.MI_LNE000","/Game/GokuMod/Materials/MI_0000_00_00_EYB000.MI_0000_00_00_EYB000","/Game/GokuMod/Materials/MI_0000_40_00_EYE001.MI_0000_40_00_EYE001","/Game/GokuMod/Materials/MI_0000_00_00_FCE000.MI_0000_00_00_FCE000","/Game/GokuMod/Materials/MI_0000_40_00_EYE000.MI_0000_40_00_EYE000","/Game/GokuMod/Materials/MI_MTH000.MI_MTH000","/Game/GokuMod/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuMod/Materials/MI_SWT000.MI_SWT000","/Game/GokuMod/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000"},SSJ={"/Game/GokuForms/SSJ/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSJ/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/SSJ/Materials/MI_0000_11_00_EYE001.MI_0000_11_00_EYE001","/Game/GokuForms/SSJ/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSJ/Materials/MI_0000_11_00_EYB000.MI_0000_11_00_EYB000","/Game/GokuForms/SSJ/Materials/MI_0000_11_00_EYE000.MI_0000_11_00_EYE000","/Game/GokuForms/SSJ/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSJ/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSJ/Materials/MI_0000_21_00_HIR000.MI_0000_21_00_HIR000"},SSJ2={"/Game/GokuForms/SSJ2/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSJ2/Materials/MI_0000_21_00_HIR000.MI_0000_21_00_HIR000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ2/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/SSJ2/Materials/MI_0000_11_00_EYE001.MI_0000_11_00_EYE001","/Game/GokuForms/SSJ2/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSJ2/Materials/MI_0000_11_00_EYB000.MI_0000_11_00_EYB000","/Game/GokuForms/SSJ2/Materials/MI_0000_11_00_EYE000.MI_0000_11_00_EYE000","/Game/GokuForms/SSJ2/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSJ2/Materials/MI_SWT000.MI_SWT000"},SSJ3={"/Game/GokuForms/SSJ3/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSJ3/Materials/MI_0000_23_00_EYE001.MI_0000_23_00_EYE001","/Game/GokuForms/SSJ3/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSJ3/Materials/MI_0000_23_00_FCE000.MI_0000_23_00_FCE000","/Game/GokuForms/SSJ3/Materials/MI_0000_23_00_EYE000.MI_0000_23_00_EYE000","/Game/GokuForms/SSJ3/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ3/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSJ3/Materials/MI_0000_23_00_HIR000.MI_0000_23_00_HIR000"},SSG={"/Game/GokuForms/SSG/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSG/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSG/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSG/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSG/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSG/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSG/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSG/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSG/Materials/MI_0001_62_00_EYB000.MI_0001_62_00_EYB000","/Game/GokuForms/SSG/Materials/MI_0001_62_00_EYE001.MI_0001_62_00_EYE001","/Game/GokuForms/SSG/Materials/MI_0001_42_00_FCE000.MI_0001_42_00_FCE000","/Game/GokuForms/SSG/Materials/MI_0001_62_00_EYE000.MI_0001_62_00_EYE000","/Game/GokuForms/SSG/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSG/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/SSG/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSG/Materials/MI_0001_62_00_HIR000.MI_0001_62_00_HIR000"},SSB={"/Game/GokuForms/SSB/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSB/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE001.MI_0000_43_00_EYE001","/Game/GokuForms/SSB/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYB000.MI_0000_43_00_EYB000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE000.MI_0000_43_00_EYE000","/Game/GokuForms/SSB/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSB/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_HIR000.MI_0000_43_00_HIR000"},UI={"/Game/GokuForms/UI/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/UI/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/UI/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/UI/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/UI/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/UI/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/UI/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/UI/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/UI/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/UI/Materials/MI_0000_50_00_EYE001.MI_0000_50_00_EYE001","/Game/GokuForms/UI/Materials/MI_0000_50_00_FCE000.MI_0000_50_00_FCE000","/Game/GokuForms/UI/Materials/MI_0000_50_00_EYB000.MI_0000_50_00_EYB000","/Game/GokuForms/UI/Materials/MI_0000_50_00_EYE000.MI_0000_50_00_EYE000","/Game/GokuForms/UI/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/UI/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/UI/Materials/MI_0000_50_00_HIR000.MI_0000_50_00_HIR000"},MUI={"/Game/GokuForms/MUI/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/MUI/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE001.MI_0000_50_00_EYE001","/Game/GokuForms/MUI/Materials/MI_0000_50_00_FCE000.MI_0000_50_00_FCE000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_EYB000.MI_0000_51_00_EYB000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE000.MI_0000_50_00_EYE000","/Game/GokuForms/MUI/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/MUI/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_HIR000.MI_0000_51_00_HIR000"}}

local powerMarkers={}
local nextMarkerDiscovery=0
local function preparePowerMarkers(class)
    BrolyTravel.prepare() -- engine-rooted bridge flag exists before the first world transition
    -- These are shared appearance signals, not captured stats. Missing object
    -- searches otherwise continue every second until the first F6/F8 capture.
    -- Construct the same rooted signals publishForm uses, with all NEW signals
    -- inactive so native multiplier fallback and existing selections survive.
    local created=0
    for _,name in ipairs({'Base','SSJ','SSJ2','SSJ3','SSJ4','SSJ5','SSJ6','SSJ6Primal','SSJ7Hell','GokuAFSSJ8','GokuAFSSJ9','GokuAFSSJ10','GokuAFSSJ12','GokuTBSSJ4','SSG','SSB','UI','MUI','SSB2','SSB3','SSB4','UltraDivine','MUI2','MUI3','CCGoku','BlackBase','BlackSSJ','BlackSSJ2','BlackSSJ3','BlackSSJ4','BlackSSJ4LB','BlackSSJ5','BlackGod','BlackRose','BlackRose2','BlackRose3','BlackUI','BlackMUI','BlackMUI2','BlackMUI3','BrolyBase','BrolyIkari','BrolySSJ','BrolySSJ2','BrolySSJ3','BrolyGod','BrolyFullPowerSSJ','BrolyFullPowerSSJ3','BrolySSJ4','BrolyBlue','BrolySSJ5','BrolyUI','BrolySSJ6','BrolySSJ7','BrolySSJ8','BrolySSJ9','BrolySSJ10','BrolyUltraLegendary','VegetaBase','VegetaSSJ','VegetaSuper','VegetaSSJ2','VegetaMajin','VegetaSSJ3','VegetaSSJ4','VegetaGod','VegetaBlue','VegetaBlue2','VegetaBlue3','VegetaScouter','VegetaZEnd','VegetaZEndSSJ','VegetaGT','VegetaGTSSJ','VegetaMini','VegetaMiniSSJ','VegetaMiniSSJ2','VegetaMiniSSJ3','VegetaUltraDivine','VegetaBeast','VegetaSSJ12','VegetaUltraEgo2','VegetaMasteredUltraEgo','VegetaSSBE','VegetaOmniGod','VegetaAFSSJ5','VegetaAFSSJ6','VegetaAFSSJ7P','VegetaAFSSJ7','VegetaAFSSJ8','VegetaAFSSJ9','VegetaAFSSJ9FP','VegetaAFSSJ10','VegetaAFSSJ12','VegetaTrunksBase','VegetaTrunksSSJ','VegetaTrunksSSJ2','VegetaTrunksAFSSJ3','VegetaTrunksGod','VegetaTrunksBlue','VegetaTrunksSSBE','VegetaTrunksBeast','VegetaTrunksLSS','VegetaTrunksAFSSJ4','VegetaTrunksAFSSJ5','VegetaTrunksAFSSJ6','VegetaGohanBase','VegetaGohanSSJ','VegetaGohanSSJ2','VegetaGohanUltimate','VegetaGohanSSJ3','VegetaGohanSSJ4','VegetaGohanGod','VegetaGohanBlue','VegetaGohanBeast','VegetaGohanAFSSJ5','VegetaGohanAFSSJ6','VegetaGohanAFSSJ7','VegetaGohanAFSSJ8','VegetaGohanAFSSJ9','VegetaGohanAFSSJ10','VegetaGogetaBase','VegetaGogetaSSJ','VegetaGogetaSSJ2','VegetaGogetaSSJ3','VegetaGogetaSSJ4','VegetaGogetaGod','VegetaGogetaBlue','VegetaGogetaSSBE','VegetaGogetaUI','VegetaGogetaMUI','VegetaGogetaAFSSJ5','VegetaGogetaAFSSJ6','VegetaGogetaAFSSJ7P','VegetaGogetaAFSSJ7','VegetaGogetaAFSSJ8','VegetaGogetaAFSSJ9','VegetaGogetaAFSSJ9FP','VegetaGogetaAFSSJ10','VegetaVegitoBase','VegetaVegitoSSJ','VegetaVegitoSSJ2','VegetaVegitoSSJ3','VegetaVegitoSSJ4B','VegetaVegitoGod','VegetaVegitoBlue','VegetaVegitoSSBE','VegetaVegitoBlue3','VegetaVegitoUltraEgo','VegetaVegitoUltra','VegetaVegitoAFSSJ5','VegetaVegitoAFSSJ6','VegetaVegitoAFSSJ7P','VegetaVegitoAFSSJ7','VegetaVegitoAFSSJ8','VegetaVegitoAFSSJ9','VegetaVegitoAFSSJ9FP','VegetaVegitoAFSSJ10','VegetaKaleBase','VegetaKaleSSJ','VegetaKaleBerserk','VegetaKaleBerserkSSJ3','VegetaKaleSSJ3','VegetaKaleGod','VegetaKaleBlue','VegetaKaleSSJBlue2','VegetaKaleSSJBlue3','VegetaKaleUI','VegetaKaleMUI','VegetaKaleMUI2','VegetaKaleMUI3','VegetaCauliflaBase','VegetaCauliflaSSJ','VegetaCauliflaSSJ2','VegetaCauliflaSSJ3','VegetaCauliflaGod','VegetaCauliflaBlue','VegetaCauliflaSSJBlue2','VegetaCauliflaSSJBlue3','VegetaCauliflaUI','VegetaCauliflaMUI','VegetaCauliflaMUI2','VegetaCauliflaMUI3','VegetaKeflaBase','VegetaKeflaSSJ','VegetaKeflaSSJ2','VegetaKeflaSSJ3','VegetaKeflaLSSJ3','VegetaKeflaSSJ4','VegetaKeflaGod','VegetaKeflaBlue','VegetaKeflaSSJBlue2','VegetaKeflaSSJBlue3','VegetaKeflaRose','VegetaKeflaRose2','VegetaKeflaRose3','VegetaKeflaMUI','VegetaKeflaMUI2','VegetaKeflaMUI3'}) do
        local marker=StaticFindObject('/Game/GokuForms/Runtime/GokuAssetLibrary.GokuPowerForm'..name)
        if not valid(marker) then
            marker=StaticConstructObject(class,runtimeLibrary:GetOuter(),FName('GokuPowerForm'..name),0x80,0,false,false,nil)
            assert(valid(marker),'Startup appearance signal unavailable: '..name)
            marker:SetPropertyValue('bIsFullyLoaded',false)
            created=created+1
        end
        powerMarkers[name]=marker
    end
    log('STARTUP_SIGNALS ready=19 created='..created..'; stat/form writes=0')
end
local appearanceCache={}
local travelForms={};for _,row in ipairs(Broly.forms)do travelForms[#travelForms+1]=row end;for _,row in ipairs(Vegeta.forms)do travelForms[#travelForms+1]=row end
local function selectedForm(actor,flying)
    local travelling=BrolyTravel.visible(travelForms);if travelling then return travelling end
    local owner=actor
    local cls=appearanceCache.class;if not valid(cls)then cls=StaticFindObject('/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C');appearanceCache.class=cls end
    if valid(cls) and not actor:IsA(cls) then
        owner=actor:GetPropertyValue('PlayerReference')
        if not valid(owner) or not valid(cls) or not owner:IsA(cls) then return nil end
    end
    local ownerName=owner:GetFullName();local now=os.clock()
    if appearanceCache.owner~=ownerName then appearanceCache.owner=ownerName;appearanceCache.marker=nil;appearanceCache.retryAt=0 end
    if valid(appearanceCache.marker)then
        if appearanceCache.marker:GetPropertyValue('bIsFullyLoaded')==true then return appearanceCache.name end
        appearanceCache.marker=nil;appearanceCache.retryAt=0
    elseif now<(appearanceCache.retryAt or 0)then
        local multiplier=owner:GetPropertyValue('TransformMultipler')
        if multiplier==appearanceCache.multiplier then return powerForms[multiplier]or'Base'end
    end
    -- Before the first power capture these objects do not exist. Cache successful
    -- handles and rate-limit missing lookups instead of nine misses every120ms.
    local discover=os.time()>=nextMarkerDiscovery
    if discover then nextMarkerDiscovery=os.time()+1 end
    for _,name in ipairs({'Base','SSJ','SSJ2','SSJ3','SSJ4','SSJ5','SSJ6','SSJ6Primal','SSJ7Hell','GokuAFSSJ8','GokuAFSSJ9','GokuAFSSJ10','GokuAFSSJ12','GokuTBSSJ4','SSG','SSB','UI','MUI','SSB2','SSB3','SSB4','UltraDivine','MUI2','MUI3','CCGoku','BlackBase','BlackSSJ','BlackSSJ2','BlackSSJ3','BlackSSJ4','BlackSSJ4LB','BlackSSJ5','BlackGod','BlackRose','BlackRose2','BlackRose3','BlackUI','BlackMUI','BlackMUI2','BlackMUI3','BrolyBase','BrolyIkari','BrolySSJ','BrolySSJ2','BrolySSJ3','BrolyGod','BrolyFullPowerSSJ','BrolyFullPowerSSJ3','BrolySSJ4','BrolyBlue','BrolySSJ5','BrolyUI','BrolySSJ6','BrolySSJ7','BrolySSJ8','BrolySSJ9','BrolySSJ10','BrolyUltraLegendary','VegetaBase','VegetaSSJ','VegetaSuper','VegetaSSJ2','VegetaMajin','VegetaSSJ3','VegetaSSJ4','VegetaGod','VegetaBlue','VegetaBlue2','VegetaBlue3','VegetaScouter','VegetaZEnd','VegetaZEndSSJ','VegetaGT','VegetaGTSSJ','VegetaMini','VegetaMiniSSJ','VegetaMiniSSJ2','VegetaMiniSSJ3','VegetaUltraDivine','VegetaBeast','VegetaSSJ12','VegetaUltraEgo2','VegetaMasteredUltraEgo','VegetaSSBE','VegetaOmniGod','VegetaAFSSJ5','VegetaAFSSJ6','VegetaAFSSJ7P','VegetaAFSSJ7','VegetaAFSSJ8','VegetaAFSSJ9','VegetaAFSSJ9FP','VegetaAFSSJ10','VegetaAFSSJ12','VegetaTrunksBase','VegetaTrunksSSJ','VegetaTrunksSSJ2','VegetaTrunksAFSSJ3','VegetaTrunksGod','VegetaTrunksBlue','VegetaTrunksSSBE','VegetaTrunksBeast','VegetaTrunksLSS','VegetaTrunksAFSSJ4','VegetaTrunksAFSSJ5','VegetaTrunksAFSSJ6','VegetaGohanBase','VegetaGohanSSJ','VegetaGohanSSJ2','VegetaGohanUltimate','VegetaGohanSSJ3','VegetaGohanSSJ4','VegetaGohanGod','VegetaGohanBlue','VegetaGohanBeast','VegetaGohanAFSSJ5','VegetaGohanAFSSJ6','VegetaGohanAFSSJ7','VegetaGohanAFSSJ8','VegetaGohanAFSSJ9','VegetaGohanAFSSJ10','VegetaGogetaBase','VegetaGogetaSSJ','VegetaGogetaSSJ2','VegetaGogetaSSJ3','VegetaGogetaSSJ4','VegetaGogetaGod','VegetaGogetaBlue','VegetaGogetaSSBE','VegetaGogetaUI','VegetaGogetaMUI','VegetaGogetaAFSSJ5','VegetaGogetaAFSSJ6','VegetaGogetaAFSSJ7P','VegetaGogetaAFSSJ7','VegetaGogetaAFSSJ8','VegetaGogetaAFSSJ9','VegetaGogetaAFSSJ9FP','VegetaGogetaAFSSJ10','VegetaVegitoBase','VegetaVegitoSSJ','VegetaVegitoSSJ2','VegetaVegitoSSJ3','VegetaVegitoSSJ4B','VegetaVegitoGod','VegetaVegitoBlue','VegetaVegitoSSBE','VegetaVegitoBlue3','VegetaVegitoUltraEgo','VegetaVegitoUltra','VegetaVegitoAFSSJ5','VegetaVegitoAFSSJ6','VegetaVegitoAFSSJ7P','VegetaVegitoAFSSJ7','VegetaVegitoAFSSJ8','VegetaVegitoAFSSJ9','VegetaVegitoAFSSJ9FP','VegetaVegitoAFSSJ10','VegetaKaleBase','VegetaKaleSSJ','VegetaKaleBerserk','VegetaKaleBerserkSSJ3','VegetaKaleSSJ3','VegetaKaleGod','VegetaKaleBlue','VegetaKaleSSJBlue2','VegetaKaleSSJBlue3','VegetaKaleUI','VegetaKaleMUI','VegetaKaleMUI2','VegetaKaleMUI3','VegetaCauliflaBase','VegetaCauliflaSSJ','VegetaCauliflaSSJ2','VegetaCauliflaSSJ3','VegetaCauliflaGod','VegetaCauliflaBlue','VegetaCauliflaSSJBlue2','VegetaCauliflaSSJBlue3','VegetaCauliflaUI','VegetaCauliflaMUI','VegetaCauliflaMUI2','VegetaCauliflaMUI3','VegetaKeflaBase','VegetaKeflaSSJ','VegetaKeflaSSJ2','VegetaKeflaSSJ3','VegetaKeflaLSSJ3','VegetaKeflaSSJ4','VegetaKeflaGod','VegetaKeflaBlue','VegetaKeflaSSJBlue2','VegetaKeflaSSJBlue3','VegetaKeflaRose','VegetaKeflaRose2','VegetaKeflaRose3','VegetaKeflaMUI','VegetaKeflaMUI2','VegetaKeflaMUI3'}) do
        local marker=powerMarkers[name]
        if not valid(marker) and discover then
            marker=StaticFindObject('/Game/GokuForms/Runtime/GokuAssetLibrary.GokuPowerForm'..name)
            powerMarkers[name]=marker
        end
        if valid(marker) and marker:GetPropertyValue('bIsFullyLoaded')==true then appearanceCache.marker=marker;appearanceCache.name=name;appearanceCache.retryAt=0;return name end
    end
    local multiplier=owner:GetPropertyValue('TransformMultipler')
    appearanceCache.multiplier=multiplier;appearanceCache.retryAt=now+.24
    -- Fresh native saves can start at 2; this is still the Base appearance.
    return powerForms[multiplier] or 'Base'
end
local extraFormAssets={["SSB2"]={["ALS"]={["mesh"]="/Game/GokuExtraForms/SSB2/Goku_SSB2_ALS.Goku_SSB2_ALS",["materials"]={"/Game/GokuForms/SSB/Materials/MI_0000_43_00_HIR000.MI_0000_43_00_HIR000","/Game/GokuForms/SSB/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSB/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_DGI001.MI_0000_00_00_DGI001","/Game/GokuForms/SSB/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE001.MI_0000_43_00_EYE001","/Game/GokuForms/SSB/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYB000.MI_0000_43_00_EYB000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE000.MI_0000_43_00_EYE000","/Game/GokuForms/SSB/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSB/Materials/MI_SWT000.MI_SWT000"}},["Flight"]={["mesh"]="/Game/GokuExtraForms/SSB2/Goku_SSB2_Flight.Goku_SSB2_Flight",["materials"]={"/Game/GokuForms/SSB/Materials/MI_0000_43_00_HIR000.MI_0000_43_00_HIR000","/Game/GokuForms/SSB/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSB/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_DGI001.MI_0000_00_00_DGI001","/Game/GokuForms/SSB/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE001.MI_0000_43_00_EYE001","/Game/GokuForms/SSB/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYB000.MI_0000_43_00_EYB000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE000.MI_0000_43_00_EYE000","/Game/GokuForms/SSB/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSB/Materials/MI_SWT000.MI_SWT000"}}},["SSB2_Damaged"]={["ALS"]={["mesh"]="/Game/GokuExtraForms/SSB2_Damaged/Goku_SSB2_Damaged_ALS.Goku_SSB2_Damaged_ALS",["materials"]={"/Game/GokuForms/SSJ2/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_HIR000.MI_0000_43_00_HIR000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ2/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE001.MI_0000_43_00_EYE001","/Game/GokuForms/SSB/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYB000.MI_0000_43_00_EYB000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE000.MI_0000_43_00_EYE000","/Game/GokuForms/SSJ2/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSJ2/Materials/MI_SWT000.MI_SWT000"}},["Flight"]={["mesh"]="/Game/GokuExtraForms/SSB2_Damaged/Goku_SSB2_Damaged_Flight.Goku_SSB2_Damaged_Flight",["materials"]={"/Game/GokuForms/SSJ2/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_HIR000.MI_0000_43_00_HIR000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ2/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE001.MI_0000_43_00_EYE001","/Game/GokuForms/SSB/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYB000.MI_0000_43_00_EYB000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE000.MI_0000_43_00_EYE000","/Game/GokuForms/SSJ2/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSJ2/Materials/MI_SWT000.MI_SWT000"}}},["SSB3"]={["ALS"]={["mesh"]="/Game/GokuExtraForms/SSB3/Goku_SSB3_ALS.Goku_SSB3_ALS",["materials"]={"/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE001.MI_0000_43_00_EYE001","/Game/GokuForms/SSB/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE000.MI_0000_43_00_EYE000","/Game/GokuForms/SSB/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSB/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSB/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_HIR000.MI_0000_43_00_HIR000"}},["Flight"]={["mesh"]="/Game/GokuExtraForms/SSB3/Goku_SSB3_Flight.Goku_SSB3_Flight",["materials"]={"/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE001.MI_0000_43_00_EYE001","/Game/GokuForms/SSB/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE000.MI_0000_43_00_EYE000","/Game/GokuForms/SSB/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSB/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSB/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSB/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSB/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_HIR000.MI_0000_43_00_HIR000"}}},["SSB3_Damaged"]={["ALS"]={["mesh"]="/Game/GokuExtraForms/SSB3_Damaged/Goku_SSB3_Damaged_ALS.Goku_SSB3_Damaged_ALS",["materials"]={"/Game/GokuForms/SSJ3/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE001.MI_0000_43_00_EYE001","/Game/GokuForms/SSJ3/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE000.MI_0000_43_00_EYE000","/Game/GokuForms/SSJ3/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ3/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_HIR000.MI_0000_43_00_HIR000"}},["Flight"]={["mesh"]="/Game/GokuExtraForms/SSB3_Damaged/Goku_SSB3_Damaged_Flight.Goku_SSB3_Damaged_Flight",["materials"]={"/Game/GokuForms/SSJ3/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE001.MI_0000_43_00_EYE001","/Game/GokuForms/SSJ3/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_FCE000.MI_0000_43_00_FCE000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_EYE000.MI_0000_43_00_EYE000","/Game/GokuForms/SSJ3/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ3/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSB/Materials/MI_0000_43_00_HIR000.MI_0000_43_00_HIR000"}}},["MUI2"]={["ALS"]={["mesh"]="/Game/GokuExtraForms/MUI2/Goku_MUI2_ALS.Goku_MUI2_ALS",["materials"]={"/Game/GokuForms/MUI/Materials/MI_0000_51_00_HIR000.MI_0000_51_00_HIR000","/Game/GokuForms/MUI/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/MUI/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_DGI001.MI_0000_00_00_DGI001","/Game/GokuForms/MUI/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE001.MI_0000_50_00_EYE001","/Game/GokuForms/MUI/Materials/MI_0000_50_00_FCE000.MI_0000_50_00_FCE000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_EYB000.MI_0000_51_00_EYB000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE000.MI_0000_50_00_EYE000","/Game/GokuForms/MUI/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/MUI/Materials/MI_SWT000.MI_SWT000"}},["Flight"]={["mesh"]="/Game/GokuExtraForms/MUI2/Goku_MUI2_Flight.Goku_MUI2_Flight",["materials"]={"/Game/GokuForms/MUI/Materials/MI_0000_51_00_HIR000.MI_0000_51_00_HIR000","/Game/GokuForms/MUI/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/MUI/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_DGI001.MI_0000_00_00_DGI001","/Game/GokuForms/MUI/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE001.MI_0000_50_00_EYE001","/Game/GokuForms/MUI/Materials/MI_0000_50_00_FCE000.MI_0000_50_00_FCE000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_EYB000.MI_0000_51_00_EYB000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE000.MI_0000_50_00_EYE000","/Game/GokuForms/MUI/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/MUI/Materials/MI_SWT000.MI_SWT000"}}},["MUI2_Damaged"]={["ALS"]={["mesh"]="/Game/GokuExtraForms/MUI2_Damaged/Goku_MUI2_Damaged_ALS.Goku_MUI2_Damaged_ALS",["materials"]={"/Game/GokuForms/SSJ2/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_HIR000.MI_0000_51_00_HIR000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ2/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE001.MI_0000_50_00_EYE001","/Game/GokuForms/MUI/Materials/MI_0000_50_00_FCE000.MI_0000_50_00_FCE000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_EYB000.MI_0000_51_00_EYB000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE000.MI_0000_50_00_EYE000","/Game/GokuForms/SSJ2/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSJ2/Materials/MI_SWT000.MI_SWT000"}},["Flight"]={["mesh"]="/Game/GokuExtraForms/MUI2_Damaged/Goku_MUI2_Damaged_Flight.Goku_MUI2_Damaged_Flight",["materials"]={"/Game/GokuForms/SSJ2/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_HIR000.MI_0000_51_00_HIR000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ2/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/SSJ2/Materials/MI_0000_00_00_SKN001.MI_0000_00_00_SKN001","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE001.MI_0000_50_00_EYE001","/Game/GokuForms/MUI/Materials/MI_0000_50_00_FCE000.MI_0000_50_00_FCE000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_EYB000.MI_0000_51_00_EYB000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE000.MI_0000_50_00_EYE000","/Game/GokuForms/SSJ2/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSJ2/Materials/MI_SWT000.MI_SWT000"}}},["MUI3"]={["ALS"]={["mesh"]="/Game/GokuExtraForms/MUI3/Goku_MUI3_ALS.Goku_MUI3_ALS",["materials"]={"/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE001.MI_0000_50_00_EYE001","/Game/GokuForms/MUI/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_FCE000.MI_0000_50_00_FCE000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE000.MI_0000_50_00_EYE000","/Game/GokuForms/MUI/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/MUI/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/MUI/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_HIR000.MI_0000_51_00_HIR000"}},["Flight"]={["mesh"]="/Game/GokuExtraForms/MUI3/Goku_MUI3_Flight.Goku_MUI3_Flight",["materials"]={"/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE001.MI_0000_50_00_EYE001","/Game/GokuForms/MUI/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_FCE000.MI_0000_50_00_FCE000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE000.MI_0000_50_00_EYE000","/Game/GokuForms/MUI/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/MUI/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/MUI/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/MUI/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/MUI/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_HIR000.MI_0000_51_00_HIR000"}}},["MUI3_Damaged"]={["ALS"]={["mesh"]="/Game/GokuExtraForms/MUI3_Damaged/Goku_MUI3_Damaged_ALS.Goku_MUI3_Damaged_ALS",["materials"]={"/Game/GokuForms/SSJ3/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE001.MI_0000_50_00_EYE001","/Game/GokuForms/SSJ3/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_FCE000.MI_0000_50_00_FCE000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE000.MI_0000_50_00_EYE000","/Game/GokuForms/SSJ3/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ3/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_HIR000.MI_0000_51_00_HIR000"}},["Flight"]={["mesh"]="/Game/GokuExtraForms/MUI3_Damaged/Goku_MUI3_Damaged_Flight.Goku_MUI3_Damaged_Flight",["materials"]={"/Game/GokuForms/SSJ3/Materials/MI_0000_40_00_SHT000.MI_0000_40_00_SHT000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE001.MI_0000_50_00_EYE001","/Game/GokuForms/SSJ3/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_FCE000.MI_0000_50_00_FCE000","/Game/GokuForms/MUI/Materials/MI_0000_50_00_EYE000.MI_0000_50_00_EYE000","/Game/GokuForms/SSJ3/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS001.MI_0000_00_00_BTS001","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS000.MI_0000_00_00_BTS000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS003.MI_0000_00_00_BTS003","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_BTS002.MI_0000_00_00_BTS002","/Game/GokuForms/SSJ3/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ3/Materials/MI_0000_00_00_DGI000.MI_0000_00_00_DGI000","/Game/GokuForms/MUI/Materials/MI_0000_51_00_HIR000.MI_0000_51_00_HIR000"}}}}
extraFormAssets.SSJ5={["ALS"]={["mesh"]="/Game/GokuSSJ5/SSJ5/Mesh/Goku_SSJ5_ALS.Goku_SSJ5_ALS",["materials"]={"/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Pants_00.Goku_AF_Base_Pants_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Skirt_1_00.Goku_AF_Base_Skirt_1_00","/Game/GokuSSJ5/SSJ5/Materials/MI_LNE000.MI_LNE000","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Skirt_2_00.Goku_AF_Base_Skirt_2_00","/Game/GokuSSJ5/SSJ5/Materials/MI_0032_10_00_ACC010.MI_0032_10_00_ACC010","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Decal_Front_2_00.Goku_AF_Base_Decal_Front_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Decal_Front_1_00.Goku_AF_Base_Decal_Front_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Decal_Wrap_2_00.Goku_AF_Base_Decal_Wrap_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Decal_Wrap_1_00.Goku_AF_Base_Decal_Wrap_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Skirt_Bot_2_00.Goku_AF_Base_Skirt_Bot_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Skirt_Bot_1_00.Goku_AF_Base_Skirt_Bot_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Wrist_1_00.Goku_AF_Base_Wrist_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Boots_3_00.Goku_AF_Base_Boots_3_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Boots_1_00.Goku_AF_Base_Boots_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Boots_2_00.Goku_AF_Base_Boots_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Boots_5_00.Goku_AF_Base_Boots_5_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Boots_4_00.Goku_AF_Base_Boots_4_00","/Game/GokuSSJ5/SSJ5/Materials/MI_0000_33_00_SKN000.MI_0000_33_00_SKN000","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Fur_00.Goku_AF_SS5_Fur_00","/Game/GokuSSJ5/SSJ5/Materials/MI_0000_33_00_SKN001.MI_0000_33_00_SKN001","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Buckle_2_00.Goku_AF_Base_Buckle_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Buckle_1_00.Goku_AF_Base_Buckle_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Belt_00.Goku_AF_Base_Belt_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Shirt_1_00.Goku_AF_Base_Shirt_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Wrist_2_00.Goku_AF_Base_Wrist_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_ArmBand_2_00.Goku_AF_Base_ArmBand_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_ArmBand_1_00.Goku_AF_Base_ArmBand_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Hair_0_00.Goku_AF_SS5_Hair_0_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Hair_1_00.Goku_AF_SS5_Hair_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Hair_2_00.Goku_AF_SS5_Hair_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Hair_4_00.Goku_AF_SS5_Hair_4_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Eye_R_00.Goku_AF_SS5_Eye_R_00","/Game/GokuSSJ5/SSJ5/Materials/MI_MTH000.MI_MTH000","/Game/GokuSSJ5/SSJ5/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Eye_L_00.Goku_AF_SS5_Eye_L_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_EyeBrow_00.Goku_AF_SS5_EyeBrow_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_EyeLine_00.Goku_AF_SS5_EyeLine_00","/Game/GokuSSJ5/SSJ5/Materials/MI_SWT000.MI_SWT000","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Tail_00.Goku_AF_SS5_Tail_00"}},["Flight"]={["mesh"]="/Game/GokuSSJ5/SSJ5/Mesh/Goku_SSJ5_Flight.Goku_SSJ5_Flight",["materials"]={"/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Pants_00.Goku_AF_Base_Pants_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Skirt_1_00.Goku_AF_Base_Skirt_1_00","/Game/GokuSSJ5/SSJ5/Materials/MI_LNE000.MI_LNE000","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Skirt_2_00.Goku_AF_Base_Skirt_2_00","/Game/GokuSSJ5/SSJ5/Materials/MI_0032_10_00_ACC010.MI_0032_10_00_ACC010","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Decal_Front_2_00.Goku_AF_Base_Decal_Front_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Decal_Front_1_00.Goku_AF_Base_Decal_Front_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Decal_Wrap_2_00.Goku_AF_Base_Decal_Wrap_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Decal_Wrap_1_00.Goku_AF_Base_Decal_Wrap_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Skirt_Bot_2_00.Goku_AF_Base_Skirt_Bot_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Skirt_Bot_1_00.Goku_AF_Base_Skirt_Bot_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Wrist_1_00.Goku_AF_Base_Wrist_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Boots_3_00.Goku_AF_Base_Boots_3_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Boots_1_00.Goku_AF_Base_Boots_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Boots_2_00.Goku_AF_Base_Boots_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Boots_5_00.Goku_AF_Base_Boots_5_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Boots_4_00.Goku_AF_Base_Boots_4_00","/Game/GokuSSJ5/SSJ5/Materials/MI_0000_33_00_SKN000.MI_0000_33_00_SKN000","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Fur_00.Goku_AF_SS5_Fur_00","/Game/GokuSSJ5/SSJ5/Materials/MI_0000_33_00_SKN001.MI_0000_33_00_SKN001","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Buckle_2_00.Goku_AF_Base_Buckle_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Buckle_1_00.Goku_AF_Base_Buckle_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Belt_00.Goku_AF_Base_Belt_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Shirt_1_00.Goku_AF_Base_Shirt_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_Wrist_2_00.Goku_AF_Base_Wrist_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_ArmBand_2_00.Goku_AF_Base_ArmBand_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_Base_ArmBand_1_00.Goku_AF_Base_ArmBand_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Hair_0_00.Goku_AF_SS5_Hair_0_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Hair_1_00.Goku_AF_SS5_Hair_1_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Hair_2_00.Goku_AF_SS5_Hair_2_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Hair_4_00.Goku_AF_SS5_Hair_4_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Eye_R_00.Goku_AF_SS5_Eye_R_00","/Game/GokuSSJ5/SSJ5/Materials/MI_MTH000.MI_MTH000","/Game/GokuSSJ5/SSJ5/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Eye_L_00.Goku_AF_SS5_Eye_L_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_EyeBrow_00.Goku_AF_SS5_EyeBrow_00","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_EyeLine_00.Goku_AF_SS5_EyeLine_00","/Game/GokuSSJ5/SSJ5/Materials/MI_SWT000.MI_SWT000","/Game/GokuSSJ5/SSJ5/Materials/Goku_AF_SS5_Tail_00.Goku_AF_SS5_Tail_00"}}}
extraFormAssets.SSJ5_Damaged=extraFormAssets.SSJ5
extraFormAssets.UltraDivine={["ALS"]={["mesh"]="/Game/GokuUltraDivine/UltraDivine/Mesh/Goku_UltraDivine_ALS.Goku_UltraDivine_ALS",["materials"]={"/Game/GokuUltraDivine/UltraDivine/Materials/MI_LNE000.MI_LNE000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_SKN000.MI_0000_33_00_SKN000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_SKN010_Inst1_Inst1_Inst.MI_0000_33_00_SKN010_Inst1_Inst1_Inst","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_SKN001.MI_0000_33_00_SKN001","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_OBI001.MI_0000_33_00_OBI001","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst10.MI_0000_20_00_DGI000_Inst10","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst6.MI_0000_20_00_DGI000_Inst6","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst4.MI_0000_20_00_DGI000_Inst4","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst.MI_0000_20_00_DGI000_Inst","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst2.MI_0000_20_00_DGI000_Inst2","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst1.MI_0000_20_00_DGI000_Inst1","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_EYE000.MI_0000_33_00_EYE000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_MTH000.MI_MTH000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_EYE001.MI_0000_33_00_EYE001","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_HIR000.MI_0000_33_00_HIR000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_SWT000.MI_SWT000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0100_00_00_ACC000.MI_0100_00_00_ACC000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst9.MI_0000_20_00_DGI000_Inst9","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0110_02_00_HIR000_Inst.MI_0110_02_00_HIR000_Inst"}},["Flight"]={["mesh"]="/Game/GokuUltraDivine/UltraDivine/Mesh/Goku_UltraDivine_Flight.Goku_UltraDivine_Flight",["materials"]={"/Game/GokuUltraDivine/UltraDivine/Materials/MI_LNE000.MI_LNE000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_SKN000.MI_0000_33_00_SKN000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_SKN010_Inst1_Inst1_Inst.MI_0000_33_00_SKN010_Inst1_Inst1_Inst","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_SKN001.MI_0000_33_00_SKN001","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_OBI001.MI_0000_33_00_OBI001","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst10.MI_0000_20_00_DGI000_Inst10","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst6.MI_0000_20_00_DGI000_Inst6","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst4.MI_0000_20_00_DGI000_Inst4","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst.MI_0000_20_00_DGI000_Inst","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst2.MI_0000_20_00_DGI000_Inst2","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst1.MI_0000_20_00_DGI000_Inst1","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_EYE000.MI_0000_33_00_EYE000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_MTH000.MI_MTH000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_EYE001.MI_0000_33_00_EYE001","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_33_00_HIR000.MI_0000_33_00_HIR000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_SWT000.MI_SWT000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0100_00_00_ACC000.MI_0100_00_00_ACC000","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0000_20_00_DGI000_Inst9.MI_0000_20_00_DGI000_Inst9","/Game/GokuUltraDivine/UltraDivine/Materials/MI_0110_02_00_HIR000_Inst.MI_0110_02_00_HIR000_Inst"}}}
extraFormAssets.UltraDivine_Damaged=extraFormAssets.UltraDivine
extraFormAssets.SSB4={["ALS"]={["mesh"]="/Game/GokuBlue4/Mesh/Goku_SSB4_ALS.Goku_SSB4_ALS",["materials"]={"/Game/GokuForms/SSJ4/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_OBI000.MI_0000_33_00_OBI000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTM001.MI_0000_33_00_BTM001","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTM000.MI_0000_33_00_BTM000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTS000.MI_0000_33_00_BTS000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTS001.MI_0000_33_00_BTS001","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTS002.MI_0000_33_00_BTS002","/Game/GokuBlue4/Materials/MI_0000_33_00_EYE000.MI_0000_33_00_EYE000","/Game/GokuForms/SSJ4/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuBlue4/Materials/MI_0000_33_00_EYE001.MI_0000_33_00_EYE001","/Game/GokuBlue4/Materials/MI_0000_33_00_HIR000.MI_0000_33_00_HIR000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuForms/SSJ4/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_SKN000.MI_0000_33_00_SKN000","/Game/GokuBlue4/Materials/MI_0000_33_00_SKN010.MI_0000_33_00_SKN010","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_SKN001.MI_0000_33_00_SKN001","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_OBI001.MI_0000_33_00_OBI001"}},["Flight"]={["mesh"]="/Game/GokuBlue4/Mesh/Goku_SSB4_Flight.Goku_SSB4_Flight",["materials"]={"/Game/GokuForms/SSJ4/Materials/MI_LNE000.MI_LNE000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_OBI000.MI_0000_33_00_OBI000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTM001.MI_0000_33_00_BTM001","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTM000.MI_0000_33_00_BTM000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTS000.MI_0000_33_00_BTS000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTS001.MI_0000_33_00_BTS001","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_BTS002.MI_0000_33_00_BTS002","/Game/GokuBlue4/Materials/MI_0000_33_00_EYE000.MI_0000_33_00_EYE000","/Game/GokuForms/SSJ4/Materials/MI_MTH000.MI_MTH000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuBlue4/Materials/MI_0000_33_00_EYE001.MI_0000_33_00_EYE001","/Game/GokuBlue4/Materials/MI_0000_33_00_HIR000.MI_0000_33_00_HIR000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuForms/SSJ4/Materials/MI_SWT000.MI_SWT000","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_SKN000.MI_0000_33_00_SKN000","/Game/GokuBlue4/Materials/MI_0000_33_00_SKN010.MI_0000_33_00_SKN010","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_SKN001.MI_0000_33_00_SKN001","/Game/GokuForms/SSJ4/Materials/MI_0000_33_00_OBI001.MI_0000_33_00_OBI001"}}}
extraFormAssets.SSB4_Damaged=extraFormAssets.SSB4
extraFormAssets.SSJ6={["ALS"]={["mesh"]="/Game/GokuAF6/SSJ6/Mesh/Goku_SSJ6_ALS.Goku_SSJ6_ALS",["materials"]={"/Game/GokuAF6/SSJ6/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_SKN000.MI_0000_33_00_SKN000","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_SKN010_GokuAF_SSJ6.MI_0000_33_00_SKN010_GokuAF_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_SKN001.MI_0000_33_00_SKN001","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_OBI001.MI_0000_33_00_OBI001","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_BTM000_GokuAF.MI_0000_33_00_BTM000_GokuAF","/Game/GokuAF6/SSJ6/Materials/MI_0000_40_00_SHT000_GokuAFCintura.MI_0000_40_00_SHT000_GokuAFCintura","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_BTM000_GokuAF_Fascia.MI_0000_33_00_BTM000_GokuAF_Fascia","/Game/GokuAF6/SSJ6/Materials/MI_0000_40_00_SHT000_GokuAFPolsino.MI_0000_40_00_SHT000_GokuAFPolsino","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6.MI_0000_33_00_EYE000_GokuAF_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_EYE001GokuAF_SSJ6.MI_0000_33_00_EYE001GokuAF_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_0000_23_00_HIR000_GokuAF_SSJ6.MI_0000_23_00_HIR000_GokuAF_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_FCE001_GokuAF_SSJ6.MI_0000_33_00_FCE001_GokuAF_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_SWT000.MI_SWT000","/Game/GokuAF6/SSJ6/Materials/MI_0000_00_00_BTS002_GokuAFSfera_SSJ6.MI_0000_00_00_BTS002_GokuAFSfera_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_0000_00_00_BTS002_GokuAFCorna_SSJ6.MI_0000_00_00_BTS002_GokuAFCorna_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_BTM000_GokuAFGonna.MI_0000_33_00_BTM000_GokuAFGonna","/Game/GokuAF6/SSJ6/Materials/MI_0000_40_00_SHT000_GokuAFBordo.MI_0000_40_00_SHT000_GokuAFBordo","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_BTM000_GokuAFGonnaDietro.MI_0000_33_00_BTM000_GokuAFGonnaDietro","/Game/GokuAF6/SSJ6/Materials/MI_0000_40_00_SHT000_GokuAFBordoScarpe.MI_0000_40_00_SHT000_GokuAFBordoScarpe","/Game/GokuAF6/SSJ6/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe.MI_0000_00_00_BTS002_GokuAFRigaScarpe","/Game/GokuAF6/SSJ6/Materials/MI_0000_40_00_SHT000_GokuAFSuola.MI_0000_40_00_SHT000_GokuAFSuola","/Game/GokuAF6/SSJ6/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe2.MI_0000_00_00_BTS002_GokuAFRigaScarpe2","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_BTM000_GokuAF_Pantaloni.MI_0000_33_00_BTM000_GokuAF_Pantaloni","/Game/GokuAF6/SSJ6/Materials/MI_0000_40_00_SHT000_GokuAFPolsinoWrap.MI_0000_40_00_SHT000_GokuAFPolsinoWrap","/Game/GokuAF6/SSJ6/Materials/MI_0000_00_00_BTS002_GokuAFLaccio_SSJ6.MI_0000_00_00_BTS002_GokuAFLaccio_SSJ6"}},["Flight"]={["mesh"]="/Game/GokuAF6/SSJ6/Mesh/Goku_SSJ6_Flight.Goku_SSJ6_Flight",["materials"]={"/Game/GokuAF6/SSJ6/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_SKN000.MI_0000_33_00_SKN000","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_SKN010_GokuAF_SSJ6.MI_0000_33_00_SKN010_GokuAF_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_SKN001.MI_0000_33_00_SKN001","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_OBI001.MI_0000_33_00_OBI001","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_BTM000_GokuAF.MI_0000_33_00_BTM000_GokuAF","/Game/GokuAF6/SSJ6/Materials/MI_0000_40_00_SHT000_GokuAFCintura.MI_0000_40_00_SHT000_GokuAFCintura","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_BTM000_GokuAF_Fascia.MI_0000_33_00_BTM000_GokuAF_Fascia","/Game/GokuAF6/SSJ6/Materials/MI_0000_40_00_SHT000_GokuAFPolsino.MI_0000_40_00_SHT000_GokuAFPolsino","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6.MI_0000_33_00_EYE000_GokuAF_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_EYE001GokuAF_SSJ6.MI_0000_33_00_EYE001GokuAF_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_0000_23_00_HIR000_GokuAF_SSJ6.MI_0000_23_00_HIR000_GokuAF_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_FCE001_GokuAF_SSJ6.MI_0000_33_00_FCE001_GokuAF_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_SWT000.MI_SWT000","/Game/GokuAF6/SSJ6/Materials/MI_0000_00_00_BTS002_GokuAFSfera_SSJ6.MI_0000_00_00_BTS002_GokuAFSfera_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_0000_00_00_BTS002_GokuAFCorna_SSJ6.MI_0000_00_00_BTS002_GokuAFCorna_SSJ6","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_BTM000_GokuAFGonna.MI_0000_33_00_BTM000_GokuAFGonna","/Game/GokuAF6/SSJ6/Materials/MI_0000_40_00_SHT000_GokuAFBordo.MI_0000_40_00_SHT000_GokuAFBordo","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_BTM000_GokuAFGonnaDietro.MI_0000_33_00_BTM000_GokuAFGonnaDietro","/Game/GokuAF6/SSJ6/Materials/MI_0000_40_00_SHT000_GokuAFBordoScarpe.MI_0000_40_00_SHT000_GokuAFBordoScarpe","/Game/GokuAF6/SSJ6/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe.MI_0000_00_00_BTS002_GokuAFRigaScarpe","/Game/GokuAF6/SSJ6/Materials/MI_0000_40_00_SHT000_GokuAFSuola.MI_0000_40_00_SHT000_GokuAFSuola","/Game/GokuAF6/SSJ6/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe2.MI_0000_00_00_BTS002_GokuAFRigaScarpe2","/Game/GokuAF6/SSJ6/Materials/MI_0000_33_00_BTM000_GokuAF_Pantaloni.MI_0000_33_00_BTM000_GokuAF_Pantaloni","/Game/GokuAF6/SSJ6/Materials/MI_0000_40_00_SHT000_GokuAFPolsinoWrap.MI_0000_40_00_SHT000_GokuAFPolsinoWrap","/Game/GokuAF6/SSJ6/Materials/MI_0000_00_00_BTS002_GokuAFLaccio_SSJ6.MI_0000_00_00_BTS002_GokuAFLaccio_SSJ6"}}}
extraFormAssets.SSJ6_Damaged=extraFormAssets.SSJ6
extraFormAssets.SSJ6Primal={["ALS"]={["mesh"]="/Game/GokuAF6/SSJ6Primal/Mesh/Goku_SSJ6Primal_ALS.Goku_SSJ6Primal_ALS",["materials"]={"/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_21_00_HIR000_GokuAFSSJ6Primal.MI_0000_21_00_HIR000_GokuAFSSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0002_50_00_ACC005_GokuAFSSJ6Primal.MI_0002_50_00_ACC005_GokuAFSSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF.MI_0000_33_00_BTM000_GokuAF","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFCintura.MI_0000_40_00_SHT000_GokuAFCintura","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Fascia.MI_0000_33_00_BTM000_GokuAF_Fascia","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsino.MI_0000_40_00_SHT000_GokuAFPolsino","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonna.MI_0000_33_00_BTM000_GokuAFGonna","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordo.MI_0000_40_00_SHT000_GokuAFBordo","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonnaDietro.MI_0000_33_00_BTM000_GokuAFGonnaDietro","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordoScarpe.MI_0000_40_00_SHT000_GokuAFBordoScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe.MI_0000_00_00_BTS002_GokuAFRigaScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFSuola.MI_0000_40_00_SHT000_GokuAFSuola","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe2.MI_0000_00_00_BTS002_GokuAFRigaScarpe2","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Pantaloni.MI_0000_33_00_BTM000_GokuAF_Pantaloni","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsinoWrap.MI_0000_40_00_SHT000_GokuAFPolsinoWrap"}},["Flight"]={["mesh"]="/Game/GokuAF6/SSJ6Primal/Mesh/Goku_SSJ6Primal_Flight.Goku_SSJ6Primal_Flight",["materials"]={"/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_21_00_HIR000_GokuAFSSJ6Primal.MI_0000_21_00_HIR000_GokuAFSSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0002_50_00_ACC005_GokuAFSSJ6Primal.MI_0002_50_00_ACC005_GokuAFSSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF.MI_0000_33_00_BTM000_GokuAF","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFCintura.MI_0000_40_00_SHT000_GokuAFCintura","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Fascia.MI_0000_33_00_BTM000_GokuAF_Fascia","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsino.MI_0000_40_00_SHT000_GokuAFPolsino","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonna.MI_0000_33_00_BTM000_GokuAFGonna","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordo.MI_0000_40_00_SHT000_GokuAFBordo","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonnaDietro.MI_0000_33_00_BTM000_GokuAFGonnaDietro","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordoScarpe.MI_0000_40_00_SHT000_GokuAFBordoScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe.MI_0000_00_00_BTS002_GokuAFRigaScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFSuola.MI_0000_40_00_SHT000_GokuAFSuola","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe2.MI_0000_00_00_BTS002_GokuAFRigaScarpe2","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Pantaloni.MI_0000_33_00_BTM000_GokuAF_Pantaloni","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsinoWrap.MI_0000_40_00_SHT000_GokuAFPolsinoWrap"}}}
extraFormAssets.SSJ6Primal_Damaged=extraFormAssets.SSJ6Primal
local af6RuntimeLibrary
local blue4RuntimeLibrary
local ultraDivineRuntimeLibrary
local extraRuntimeLibrary
extraFormAssets.SSJ7Hell={["ALS"]={["mesh"]="/Game/GokuWardrobe/SSJ7Hell/Mesh/SSJ7Hell_ALS.SSJ7Hell_ALS",["materials"]={"/Game/GokuWardrobe/SSJ7Hell/Materials/M_36008ed6caca_MI_0380_00_00_ACC003.M_36008ed6caca_MI_0380_00_00_ACC003","/Game/GokuWardrobe/SSJ7Hell/Materials/M_40538bda7b85_MI_0380_00_00_ACC002.M_40538bda7b85_MI_0380_00_00_ACC002","/Game/GokuWardrobe/SSJ7Hell/Materials/M_ff3ec1863b75_MI_LNE000.M_ff3ec1863b75_MI_LNE000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_f998b46fb952_MI_0380_00_00_ACC001.M_f998b46fb952_MI_0380_00_00_ACC001","/Game/GokuWardrobe/SSJ7Hell/Materials/M_6a5fcbbdff14_MI_0380_00_00_ACC000.M_6a5fcbbdff14_MI_0380_00_00_ACC000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_d8aef7531e28_MI_0310_00_01_LNS001.M_d8aef7531e28_MI_0310_00_01_LNS001","/Game/GokuWardrobe/SSJ7Hell/Materials/M_c59cb254e588_MI_0310_00_01_LNS000.M_c59cb254e588_MI_0310_00_01_LNS000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_2d649c2fbabc_MI_0000_20_00_DGI000.M_2d649c2fbabc_MI_0000_20_00_DGI000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_a05d33a98061_MI_0000_40_00_SHT000.M_a05d33a98061_MI_0000_40_00_SHT000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_40c679d78e5e_MI_0172_11_00_EYE001_Inst.M_40c679d78e5e_MI_0172_11_00_EYE001_Inst","/Game/GokuWardrobe/SSJ7Hell/Materials/M_39329332de9c_MI_MTH000.M_39329332de9c_MI_MTH000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_82315653dea3_MI_0000_23_00_FCE000.M_82315653dea3_MI_0000_23_00_FCE000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_e969c11c186e_MI_0172_11_00_EYE000_Inst.M_e969c11c186e_MI_0172_11_00_EYE000_Inst","/Game/GokuWardrobe/SSJ7Hell/Materials/M_8ab949a0327b_MI_SWT000.M_8ab949a0327b_MI_SWT000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_6b4ff8541923_MI_0000_23_00_HIR000_Inst.M_6b4ff8541923_MI_0000_23_00_HIR000_Inst","/Game/GokuWardrobe/SSJ7Hell/Materials/M_6674e9e2a345_MI_0000_00_00_SKN000.M_6674e9e2a345_MI_0000_00_00_SKN000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_41b822301f00_MI_0000_00_00_BTS001.M_41b822301f00_MI_0000_00_00_BTS001","/Game/GokuWardrobe/SSJ7Hell/Materials/M_356d3ad0484a_MI_0000_00_00_BTS003.M_356d3ad0484a_MI_0000_00_00_BTS003","/Game/GokuWardrobe/SSJ7Hell/Materials/M_f2ebfeacee59_MI_0000_00_00_BTS002.M_f2ebfeacee59_MI_0000_00_00_BTS002","/Game/GokuWardrobe/SSJ7Hell/Materials/M_fdc751587309_MI_0000_00_00_BTS003.M_fdc751587309_MI_0000_00_00_BTS003","/Game/GokuWardrobe/SSJ7Hell/Materials/M_398fd38d322f_MI_0000_23_00_HIR000_Inst_Inst.M_398fd38d322f_MI_0000_23_00_HIR000_Inst_Inst"}},["Flight"]={["mesh"]="/Game/GokuWardrobe/SSJ7Hell/Mesh/SSJ7Hell_Flight.SSJ7Hell_Flight",["materials"]={"/Game/GokuWardrobe/SSJ7Hell/Materials/M_36008ed6caca_MI_0380_00_00_ACC003.M_36008ed6caca_MI_0380_00_00_ACC003","/Game/GokuWardrobe/SSJ7Hell/Materials/M_40538bda7b85_MI_0380_00_00_ACC002.M_40538bda7b85_MI_0380_00_00_ACC002","/Game/GokuWardrobe/SSJ7Hell/Materials/M_ff3ec1863b75_MI_LNE000.M_ff3ec1863b75_MI_LNE000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_f998b46fb952_MI_0380_00_00_ACC001.M_f998b46fb952_MI_0380_00_00_ACC001","/Game/GokuWardrobe/SSJ7Hell/Materials/M_6a5fcbbdff14_MI_0380_00_00_ACC000.M_6a5fcbbdff14_MI_0380_00_00_ACC000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_d8aef7531e28_MI_0310_00_01_LNS001.M_d8aef7531e28_MI_0310_00_01_LNS001","/Game/GokuWardrobe/SSJ7Hell/Materials/M_c59cb254e588_MI_0310_00_01_LNS000.M_c59cb254e588_MI_0310_00_01_LNS000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_2d649c2fbabc_MI_0000_20_00_DGI000.M_2d649c2fbabc_MI_0000_20_00_DGI000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_a05d33a98061_MI_0000_40_00_SHT000.M_a05d33a98061_MI_0000_40_00_SHT000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_40c679d78e5e_MI_0172_11_00_EYE001_Inst.M_40c679d78e5e_MI_0172_11_00_EYE001_Inst","/Game/GokuWardrobe/SSJ7Hell/Materials/M_39329332de9c_MI_MTH000.M_39329332de9c_MI_MTH000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_82315653dea3_MI_0000_23_00_FCE000.M_82315653dea3_MI_0000_23_00_FCE000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_e969c11c186e_MI_0172_11_00_EYE000_Inst.M_e969c11c186e_MI_0172_11_00_EYE000_Inst","/Game/GokuWardrobe/SSJ7Hell/Materials/M_8ab949a0327b_MI_SWT000.M_8ab949a0327b_MI_SWT000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_6b4ff8541923_MI_0000_23_00_HIR000_Inst.M_6b4ff8541923_MI_0000_23_00_HIR000_Inst","/Game/GokuWardrobe/SSJ7Hell/Materials/M_6674e9e2a345_MI_0000_00_00_SKN000.M_6674e9e2a345_MI_0000_00_00_SKN000","/Game/GokuWardrobe/SSJ7Hell/Materials/M_41b822301f00_MI_0000_00_00_BTS001.M_41b822301f00_MI_0000_00_00_BTS001","/Game/GokuWardrobe/SSJ7Hell/Materials/M_356d3ad0484a_MI_0000_00_00_BTS003.M_356d3ad0484a_MI_0000_00_00_BTS003","/Game/GokuWardrobe/SSJ7Hell/Materials/M_f2ebfeacee59_MI_0000_00_00_BTS002.M_f2ebfeacee59_MI_0000_00_00_BTS002","/Game/GokuWardrobe/SSJ7Hell/Materials/M_fdc751587309_MI_0000_00_00_BTS003.M_fdc751587309_MI_0000_00_00_BTS003","/Game/GokuWardrobe/SSJ7Hell/Materials/M_398fd38d322f_MI_0000_23_00_HIR000_Inst_Inst.M_398fd38d322f_MI_0000_23_00_HIR000_Inst_Inst"}}}
extraFormAssets.SSJ7Hell_Damaged=extraFormAssets.SSJ7Hell
-- Claude 2026-10-29 20:46 (user: Goku SSJ7): AF6 Primal body + Vegeta AF SSJ7 hair, owned /Game/GokuSSJ7 (ZZ_GokuSSJ7_P).
extraFormAssets.SSJ7Hell={["ALS"]={["mesh"]="/Game/GokuSSJ7/Mesh/Goku_SSJ7_ALS.Goku_SSJ7_ALS",["materials"]={"/Game/GokuVegetaAF/Materials/M_222fc45983fcce6d557adfe9.M_222fc45983fcce6d557adfe9","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsinoWrap.MI_0000_40_00_SHT000_GokuAFPolsinoWrap","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Pantaloni.MI_0000_33_00_BTM000_GokuAF_Pantaloni","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe2.MI_0000_00_00_BTS002_GokuAFRigaScarpe2","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFSuola.MI_0000_40_00_SHT000_GokuAFSuola","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe.MI_0000_00_00_BTS002_GokuAFRigaScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordoScarpe.MI_0000_40_00_SHT000_GokuAFBordoScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonnaDietro.MI_0000_33_00_BTM000_GokuAFGonnaDietro","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordo.MI_0000_40_00_SHT000_GokuAFBordo","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonna.MI_0000_33_00_BTM000_GokuAFGonna","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsino.MI_0000_40_00_SHT000_GokuAFPolsino","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Fascia.MI_0000_33_00_BTM000_GokuAF_Fascia","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFCintura.MI_0000_40_00_SHT000_GokuAFCintura","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF.MI_0000_33_00_BTM000_GokuAF","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuVegetaAF/Materials/M_222fc45983fcce6d557adfe9.M_222fc45983fcce6d557adfe9","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000"}},["Flight"]={["mesh"]="/Game/GokuSSJ7/Mesh/Goku_SSJ7_Flight.Goku_SSJ7_Flight",["materials"]={"/Game/GokuVegetaAF/Materials/M_222fc45983fcce6d557adfe9.M_222fc45983fcce6d557adfe9","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsinoWrap.MI_0000_40_00_SHT000_GokuAFPolsinoWrap","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Pantaloni.MI_0000_33_00_BTM000_GokuAF_Pantaloni","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe2.MI_0000_00_00_BTS002_GokuAFRigaScarpe2","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFSuola.MI_0000_40_00_SHT000_GokuAFSuola","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe.MI_0000_00_00_BTS002_GokuAFRigaScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordoScarpe.MI_0000_40_00_SHT000_GokuAFBordoScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonnaDietro.MI_0000_33_00_BTM000_GokuAFGonnaDietro","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordo.MI_0000_40_00_SHT000_GokuAFBordo","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonna.MI_0000_33_00_BTM000_GokuAFGonna","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsino.MI_0000_40_00_SHT000_GokuAFPolsino","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Fascia.MI_0000_33_00_BTM000_GokuAF_Fascia","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFCintura.MI_0000_40_00_SHT000_GokuAFCintura","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF.MI_0000_33_00_BTM000_GokuAF","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuVegetaAF/Materials/M_222fc45983fcce6d557adfe9.M_222fc45983fcce6d557adfe9","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000"}}}
extraFormAssets.SSJ7Hell_Damaged=extraFormAssets.SSJ7Hell
extraFormAssets.CCGoku={["ALS"]={["mesh"]="/Game/GokuCC/CCGoku/Mesh/CCGoku_ALS.CCGoku_ALS",["materials"]={"/Game/GokuCC/CCGoku/Materials/M_01ecb634258d_MI_0000_40_00_SHT000.M_01ecb634258d_MI_0000_40_00_SHT000","/Game/GokuCC/CCGoku/Materials/M_ff3ec1863b75_MI_LNE000.M_ff3ec1863b75_MI_LNE000","/Game/GokuCC/CCGoku/Materials/M_eaeae08b0bd9_MI_0000_40_03_BTS020.M_eaeae08b0bd9_MI_0000_40_03_BTS020","/Game/GokuCC/CCGoku/Materials/M_d22f53fc4494_MI_0000_40_03_BTS010.M_d22f53fc4494_MI_0000_40_03_BTS010","/Game/GokuCC/CCGoku/Materials/M_4d8ab6846f3b_MI_0000_00_00_BTS001.M_4d8ab6846f3b_MI_0000_00_00_BTS001","/Game/GokuCC/CCGoku/Materials/M_6674e9e2a345_MI_0000_00_00_SKN000.M_6674e9e2a345_MI_0000_00_00_SKN000","/Game/GokuCC/CCGoku/Materials/M_ba960896aa82_BASE.M_ba960896aa82_BASE","/Game/GokuCC/CCGoku/Materials/M_27b627a67934_GLOWHAIR.M_27b627a67934_GLOWHAIR","/Game/GokuCC/CCGoku/Materials/M_657ea1537425_MI_0000_40_00_DGI000.M_657ea1537425_MI_0000_40_00_DGI000","/Game/GokuCC/CCGoku/Materials/M_d7b1260495d1_MI_0000_00_00_SKN001.M_d7b1260495d1_MI_0000_00_00_SKN001","/Game/GokuCC/CCGoku/Materials/M_3826ab989228_MI_0000_43_00_EYE001.M_3826ab989228_MI_0000_43_00_EYE001","/Game/GokuCC/CCGoku/Materials/M_a313d7a4437f_MI_0000_43_00_FCE000.M_a313d7a4437f_MI_0000_43_00_FCE000","/Game/GokuCC/CCGoku/Materials/M_550ed869c3b5_MI_0000_43_00_EYB000.M_550ed869c3b5_MI_0000_43_00_EYB000","/Game/GokuCC/CCGoku/Materials/M_17d17f7abe29_MI_0000_43_00_EYE000.M_17d17f7abe29_MI_0000_43_00_EYE000","/Game/GokuCC/CCGoku/Materials/M_8ab949a0327b_MI_SWT000.M_8ab949a0327b_MI_SWT000"}},["Flight"]={["mesh"]="/Game/GokuCC/CCGoku/Mesh/CCGoku_Flight.CCGoku_Flight",["materials"]={"/Game/GokuCC/CCGoku/Materials/M_01ecb634258d_MI_0000_40_00_SHT000.M_01ecb634258d_MI_0000_40_00_SHT000","/Game/GokuCC/CCGoku/Materials/M_ff3ec1863b75_MI_LNE000.M_ff3ec1863b75_MI_LNE000","/Game/GokuCC/CCGoku/Materials/M_eaeae08b0bd9_MI_0000_40_03_BTS020.M_eaeae08b0bd9_MI_0000_40_03_BTS020","/Game/GokuCC/CCGoku/Materials/M_d22f53fc4494_MI_0000_40_03_BTS010.M_d22f53fc4494_MI_0000_40_03_BTS010","/Game/GokuCC/CCGoku/Materials/M_4d8ab6846f3b_MI_0000_00_00_BTS001.M_4d8ab6846f3b_MI_0000_00_00_BTS001","/Game/GokuCC/CCGoku/Materials/M_6674e9e2a345_MI_0000_00_00_SKN000.M_6674e9e2a345_MI_0000_00_00_SKN000","/Game/GokuCC/CCGoku/Materials/M_ba960896aa82_BASE.M_ba960896aa82_BASE","/Game/GokuCC/CCGoku/Materials/M_27b627a67934_GLOWHAIR.M_27b627a67934_GLOWHAIR","/Game/GokuCC/CCGoku/Materials/M_657ea1537425_MI_0000_40_00_DGI000.M_657ea1537425_MI_0000_40_00_DGI000","/Game/GokuCC/CCGoku/Materials/M_d7b1260495d1_MI_0000_00_00_SKN001.M_d7b1260495d1_MI_0000_00_00_SKN001","/Game/GokuCC/CCGoku/Materials/M_3826ab989228_MI_0000_43_00_EYE001.M_3826ab989228_MI_0000_43_00_EYE001","/Game/GokuCC/CCGoku/Materials/M_a313d7a4437f_MI_0000_43_00_FCE000.M_a313d7a4437f_MI_0000_43_00_FCE000","/Game/GokuCC/CCGoku/Materials/M_550ed869c3b5_MI_0000_43_00_EYB000.M_550ed869c3b5_MI_0000_43_00_EYB000","/Game/GokuCC/CCGoku/Materials/M_17d17f7abe29_MI_0000_43_00_EYE000.M_17d17f7abe29_MI_0000_43_00_EYE000","/Game/GokuCC/CCGoku/Materials/M_8ab949a0327b_MI_SWT000.M_8ab949a0327b_MI_SWT000"}}}
extraFormAssets.CCGoku_Damaged=extraFormAssets.CCGoku
for _,row in ipairs(BlackAssets.forms) do
 local name=row.name;extraFormAssets[name]=BlackAssets.full[name];extraFormAssets[name..'_Damaged']=BlackAssets.full[name..'_Damaged'] or BlackAssets.full[name]
end
-- job 1920 BATTLE_DAMAGE_F7: the damaged look only where the form has damaged assets (was: damagedClothes plus an SSJ4 test; a form without
--  them made the damaged path index a nil material list).
-- Claude 2026-11-23 job 2472 ORIGINAL_TEAR (user 13:06 / 13:17): the ORIGINAL costume also tears by HP like the ALTERNATIF one: AYARLAR
--  'KOSTUM CANA GORE' ACIK + HP <= 75 % -> the F7 torn mesh (<form>_Damaged) through this same damagedFor; goku_battle_damage ratchet (only
--  up; HP back / senzu / respawn / load / form change keep it; only an F2 costume pick renews it; per save). F7 on an HP tear = clean until
--  the next HP drop (forceClean). Missing module = the old F7-only behaviour.
local BDo;local function bdOrig()if BDo==nil then local ok,m=pcall(require,'goku_battle_damage');BDo=ok and type(m)=='table'and type(m.originalTorn)=='function'and m or false end;return BDo or nil end
local function autoTorn()local B=bdOrig();if not B then return false end;local ok,v=pcall(B.originalTorn);return ok and v==true end
local function damagedFor(form)
    if not(damagedClothes or autoTorn()) or type(form)~='string' or form=='SSJ4' then return false end -- job 2472: + autoTorn
    if Broly.custom(form) then return false end
    return extraFormAssets[form..'_Damaged']~=nil or damagedMaterialPaths[form]~=nil
end
local ssj5RuntimeLibrary
local function formAssets(form,flightSkeleton)
    assert(form,'Power form unavailable; retain last valid appearance')
    if Broly.custom(form)then
     local row=Broly.profile(form,flightSkeleton and'Flight'or'ALS',asset);local materials={}
     for i,path in ipairs(row.materials)do materials[i]=asset(path)end
     return asset(row.mesh),materials
    end
    if wardrobeAPI and (function()local okA,AB=pcall(require,'goku_altbody');if okA and type(AB)=='table'and AB.costume then return AB.costume(wardrobeAPI,form,flightSkeleton)end;return wardrobeAPI.selected()end)()~='Original' then -- Claude 2026-11-20 job 1899 GOKU_ALTBODY_F2: ALTERNATIF + SSJ = Original slot
        local row=assert(wardrobeAssets.heads[form],'Form head missing')[flightSkeleton and 'Flight' or 'ALS']
        local materials={};for i,path in ipairs(row.materials) do materials[i]=asset(path) end
        return asset(row.mesh),materials
    end
    local extra=extraFormAssets[form..(damagedFor(form) and '_Damaged' or '')] -- job 1920
    if extra then
        local row=extra[flightSkeleton and 'Flight' or 'ALS'];local materials={}
        for i,path in ipairs(row.materials) do materials[i]=asset(path) end
        return asset(row.mesh),materials
    end
    if damagedFor(form) then -- job 1920
        local model='Goku_'..form..'_Damaged_'..(flightSkeleton and 'Flight' or 'ALS')
        local mesh=asset('/Game/GokuForms/'..form..'_Damaged/Mesh/'..model..'.'..model)
        local materials={}
        for i,path in ipairs(damagedMaterialPaths[form]) do materials[i]=asset(path) end
        return mesh,materials
    end
    local model=flightSkeleton and 'Goku_Flight' or 'Goku_ALS'
    local path='/Game/GokuMod/Mesh/'..model..'.'..model
    if form~='Base' then
        model='Goku_'..form..(flightSkeleton and '_Flight' or '_ALS')
        path='/Game/GokuForms/'..form..'/Mesh/'..model..'.'..model
    end
    local mesh=asset(path)
    local materials={}
    if form=='Base' then
        for index,name in ipairs(materialNames) do materials[index]=asset('/Game/GokuMod/Materials/'..name..'.'..name) end
    else
        -- Read imported slots; SSJ4 and the custom UI body have different counts.
        for index,path in ipairs(formMaterialPaths[form]) do
            materials[index]=asset(path)
        end
    end
    return mesh,materials
end
-- SSJ7 Hell Essence (source SSJ3 base) carries the Evil Goku scouter
-- (RastreadorBase frame: MI_0380_00_00_ACC000-003 + its MI_LNE000 outline,
-- RastreadorLenteBase lens: MI_0310_00_01_LNS000/001). Hide those material
-- sections at runtime; every other form gets all sections shown again.
-- Claude 2026-10-29 21:29 (user: Goku AF SSJ8/SSJ10 + SSJ7 heads), owned /Game/GokuSSJ7 (ZZ_GokuSSJ7_P)
extraFormAssets.SSJ7Hell={["ALS"]={["mesh"]="/Game/GokuSSJ7/Mesh/Goku_SSJ7_ALS.Goku_SSJ7_ALS",["materials"]={"/Game/GokuVegetaAF/Materials/M_222fc45983fcce6d557adfe9.M_222fc45983fcce6d557adfe9","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsinoWrap.MI_0000_40_00_SHT000_GokuAFPolsinoWrap","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Pantaloni.MI_0000_33_00_BTM000_GokuAF_Pantaloni","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe2.MI_0000_00_00_BTS002_GokuAFRigaScarpe2","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFSuola.MI_0000_40_00_SHT000_GokuAFSuola","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe.MI_0000_00_00_BTS002_GokuAFRigaScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordoScarpe.MI_0000_40_00_SHT000_GokuAFBordoScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonnaDietro.MI_0000_33_00_BTM000_GokuAFGonnaDietro","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordo.MI_0000_40_00_SHT000_GokuAFBordo","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonna.MI_0000_33_00_BTM000_GokuAFGonna","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsino.MI_0000_40_00_SHT000_GokuAFPolsino","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Fascia.MI_0000_33_00_BTM000_GokuAF_Fascia","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFCintura.MI_0000_40_00_SHT000_GokuAFCintura","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF.MI_0000_33_00_BTM000_GokuAF","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuVegetaAF/Materials/M_222fc45983fcce6d557adfe9.M_222fc45983fcce6d557adfe9","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000"}},["Flight"]={["mesh"]="/Game/GokuSSJ7/Mesh/Goku_SSJ7_Flight.Goku_SSJ7_Flight",["materials"]={"/Game/GokuVegetaAF/Materials/M_222fc45983fcce6d557adfe9.M_222fc45983fcce6d557adfe9","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsinoWrap.MI_0000_40_00_SHT000_GokuAFPolsinoWrap","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Pantaloni.MI_0000_33_00_BTM000_GokuAF_Pantaloni","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe2.MI_0000_00_00_BTS002_GokuAFRigaScarpe2","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFSuola.MI_0000_40_00_SHT000_GokuAFSuola","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe.MI_0000_00_00_BTS002_GokuAFRigaScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordoScarpe.MI_0000_40_00_SHT000_GokuAFBordoScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonnaDietro.MI_0000_33_00_BTM000_GokuAFGonnaDietro","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordo.MI_0000_40_00_SHT000_GokuAFBordo","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonna.MI_0000_33_00_BTM000_GokuAFGonna","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsino.MI_0000_40_00_SHT000_GokuAFPolsino","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Fascia.MI_0000_33_00_BTM000_GokuAF_Fascia","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFCintura.MI_0000_40_00_SHT000_GokuAFCintura","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF.MI_0000_33_00_BTM000_GokuAF","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuVegetaAF/Materials/M_222fc45983fcce6d557adfe9.M_222fc45983fcce6d557adfe9","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000"}}}
extraFormAssets.SSJ7Hell_Damaged=extraFormAssets.SSJ7Hell
extraFormAssets.GokuAFSSJ8={["ALS"]={["mesh"]="/Game/GokuSSJ7/GokuAFSSJ8/Mesh/Goku_GokuAFSSJ8_ALS.Goku_GokuAFSSJ8_ALS",["materials"]={"/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuVegetaAF/Materials/M_8434a11e027920e0bdcf6a0e.M_8434a11e027920e0bdcf6a0e","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuVegetaAF/Materials/M_cb261c4345c0a399986236fa.M_cb261c4345c0a399986236fa","/Game/GokuVegetaAF/Materials/M_8434a11e027920e0bdcf6a0e.M_8434a11e027920e0bdcf6a0e","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF.MI_0000_33_00_BTM000_GokuAF","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFCintura.MI_0000_40_00_SHT000_GokuAFCintura","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Fascia.MI_0000_33_00_BTM000_GokuAF_Fascia","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsino.MI_0000_40_00_SHT000_GokuAFPolsino","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonna.MI_0000_33_00_BTM000_GokuAFGonna","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordo.MI_0000_40_00_SHT000_GokuAFBordo","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonnaDietro.MI_0000_33_00_BTM000_GokuAFGonnaDietro","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordoScarpe.MI_0000_40_00_SHT000_GokuAFBordoScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe.MI_0000_00_00_BTS002_GokuAFRigaScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFSuola.MI_0000_40_00_SHT000_GokuAFSuola","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe2.MI_0000_00_00_BTS002_GokuAFRigaScarpe2","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Pantaloni.MI_0000_33_00_BTM000_GokuAF_Pantaloni","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsinoWrap.MI_0000_40_00_SHT000_GokuAFPolsinoWrap"}},["Flight"]={["mesh"]="/Game/GokuSSJ7/GokuAFSSJ8/Mesh/Goku_GokuAFSSJ8_Flight.Goku_GokuAFSSJ8_Flight",["materials"]={"/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuVegetaAF/Materials/M_8434a11e027920e0bdcf6a0e.M_8434a11e027920e0bdcf6a0e","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuVegetaAF/Materials/M_cb261c4345c0a399986236fa.M_cb261c4345c0a399986236fa","/Game/GokuVegetaAF/Materials/M_8434a11e027920e0bdcf6a0e.M_8434a11e027920e0bdcf6a0e","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF.MI_0000_33_00_BTM000_GokuAF","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFCintura.MI_0000_40_00_SHT000_GokuAFCintura","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Fascia.MI_0000_33_00_BTM000_GokuAF_Fascia","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsino.MI_0000_40_00_SHT000_GokuAFPolsino","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonna.MI_0000_33_00_BTM000_GokuAFGonna","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordo.MI_0000_40_00_SHT000_GokuAFBordo","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonnaDietro.MI_0000_33_00_BTM000_GokuAFGonnaDietro","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordoScarpe.MI_0000_40_00_SHT000_GokuAFBordoScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe.MI_0000_00_00_BTS002_GokuAFRigaScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFSuola.MI_0000_40_00_SHT000_GokuAFSuola","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe2.MI_0000_00_00_BTS002_GokuAFRigaScarpe2","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Pantaloni.MI_0000_33_00_BTM000_GokuAF_Pantaloni","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsinoWrap.MI_0000_40_00_SHT000_GokuAFPolsinoWrap"}}}
extraFormAssets.GokuAFSSJ8_Damaged=extraFormAssets.GokuAFSSJ8
extraFormAssets.GokuAFSSJ10={["ALS"]={["mesh"]="/Game/GokuSSJ7/GokuAFSSJ10/Mesh/Goku_GokuAFSSJ10_ALS.Goku_GokuAFSSJ10_ALS",["materials"]={"/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuVegetaAF/Materials/M_2e07bccbc912288e4107caf0.M_2e07bccbc912288e4107caf0","/Game/GokuVegetaAF/Materials/M_2e07bccbc912288e4107caf0.M_2e07bccbc912288e4107caf0","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF.MI_0000_33_00_BTM000_GokuAF","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFCintura.MI_0000_40_00_SHT000_GokuAFCintura","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Fascia.MI_0000_33_00_BTM000_GokuAF_Fascia","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsino.MI_0000_40_00_SHT000_GokuAFPolsino","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonna.MI_0000_33_00_BTM000_GokuAFGonna","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordo.MI_0000_40_00_SHT000_GokuAFBordo","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonnaDietro.MI_0000_33_00_BTM000_GokuAFGonnaDietro","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordoScarpe.MI_0000_40_00_SHT000_GokuAFBordoScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe.MI_0000_00_00_BTS002_GokuAFRigaScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFSuola.MI_0000_40_00_SHT000_GokuAFSuola","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe2.MI_0000_00_00_BTS002_GokuAFRigaScarpe2","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Pantaloni.MI_0000_33_00_BTM000_GokuAF_Pantaloni","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsinoWrap.MI_0000_40_00_SHT000_GokuAFPolsinoWrap"}},["Flight"]={["mesh"]="/Game/GokuSSJ7/GokuAFSSJ10/Mesh/Goku_GokuAFSSJ10_Flight.Goku_GokuAFSSJ10_Flight",["materials"]={"/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_SKN000.MI_0000_00_00_SKN000","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuVegetaAF/Materials/M_2e07bccbc912288e4107caf0.M_2e07bccbc912288e4107caf0","/Game/GokuVegetaAF/Materials/M_2e07bccbc912288e4107caf0.M_2e07bccbc912288e4107caf0","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF.MI_0000_33_00_BTM000_GokuAF","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFCintura.MI_0000_40_00_SHT000_GokuAFCintura","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Fascia.MI_0000_33_00_BTM000_GokuAF_Fascia","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsino.MI_0000_40_00_SHT000_GokuAFPolsino","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonna.MI_0000_33_00_BTM000_GokuAFGonna","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordo.MI_0000_40_00_SHT000_GokuAFBordo","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAFGonnaDietro.MI_0000_33_00_BTM000_GokuAFGonnaDietro","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFBordoScarpe.MI_0000_40_00_SHT000_GokuAFBordoScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe.MI_0000_00_00_BTS002_GokuAFRigaScarpe","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFSuola.MI_0000_40_00_SHT000_GokuAFSuola","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_00_00_BTS002_GokuAFRigaScarpe2.MI_0000_00_00_BTS002_GokuAFRigaScarpe2","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_BTM000_GokuAF_Pantaloni.MI_0000_33_00_BTM000_GokuAF_Pantaloni","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_40_00_SHT000_GokuAFPolsinoWrap.MI_0000_40_00_SHT000_GokuAFPolsinoWrap"}}}
extraFormAssets.GokuAFSSJ10_Damaged=extraFormAssets.GokuAFSSJ10
local gokuAFHeads={["SSJ7Hell"]={["ALS"]={["mesh"]="/Game/GokuSSJ7/SSJ7/Head/Head_SSJ7_ALS.Head_SSJ7_ALS",["materials"]={"/Game/GokuVegetaAF/Materials/M_222fc45983fcce6d557adfe9.M_222fc45983fcce6d557adfe9","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuVegetaAF/Materials/M_222fc45983fcce6d557adfe9.M_222fc45983fcce6d557adfe9","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000"}},["Flight"]={["mesh"]="/Game/GokuSSJ7/SSJ7/Head/Head_SSJ7_Flight.Head_SSJ7_Flight",["materials"]={"/Game/GokuVegetaAF/Materials/M_222fc45983fcce6d557adfe9.M_222fc45983fcce6d557adfe9","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuVegetaAF/Materials/M_222fc45983fcce6d557adfe9.M_222fc45983fcce6d557adfe9","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000"}}},["GokuAFSSJ8"]={["ALS"]={["mesh"]="/Game/GokuSSJ7/GokuAFSSJ8/Head/Head_GokuAFSSJ8_ALS.Head_GokuAFSSJ8_ALS",["materials"]={"/Game/GokuVegetaAF/Materials/M_8434a11e027920e0bdcf6a0e.M_8434a11e027920e0bdcf6a0e","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuVegetaAF/Materials/M_cb261c4345c0a399986236fa.M_cb261c4345c0a399986236fa","/Game/GokuVegetaAF/Materials/M_8434a11e027920e0bdcf6a0e.M_8434a11e027920e0bdcf6a0e","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000"}},["Flight"]={["mesh"]="/Game/GokuSSJ7/GokuAFSSJ8/Head/Head_GokuAFSSJ8_Flight.Head_GokuAFSSJ8_Flight",["materials"]={"/Game/GokuVegetaAF/Materials/M_8434a11e027920e0bdcf6a0e.M_8434a11e027920e0bdcf6a0e","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuVegetaAF/Materials/M_cb261c4345c0a399986236fa.M_cb261c4345c0a399986236fa","/Game/GokuVegetaAF/Materials/M_8434a11e027920e0bdcf6a0e.M_8434a11e027920e0bdcf6a0e","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000"}}},["GokuAFSSJ10"]={["ALS"]={["mesh"]="/Game/GokuSSJ7/GokuAFSSJ10/Head/Head_GokuAFSSJ10_ALS.Head_GokuAFSSJ10_ALS",["materials"]={"/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuVegetaAF/Materials/M_2e07bccbc912288e4107caf0.M_2e07bccbc912288e4107caf0","/Game/GokuVegetaAF/Materials/M_2e07bccbc912288e4107caf0.M_2e07bccbc912288e4107caf0","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000"}},["Flight"]={["mesh"]="/Game/GokuSSJ7/GokuAFSSJ10/Head/Head_GokuAFSSJ10_Flight.Head_GokuAFSSJ10_Flight",["materials"]={"/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuVegetaAF/Materials/M_2e07bccbc912288e4107caf0.M_2e07bccbc912288e4107caf0","/Game/GokuVegetaAF/Materials/M_2e07bccbc912288e4107caf0.M_2e07bccbc912288e4107caf0","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE000_GokuAF_SSJ6Primal.MI_0000_33_00_EYE000_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_MTH000.MI_MTH000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE000.MI_0000_33_00_FCE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_EYE001_GokuAF_SSJ6Primal.MI_0000_33_00_EYE001_GokuAF_SSJ6Primal","/Game/GokuAF6/SSJ6Primal/Materials/MI_LNE000.MI_LNE000","/Game/GokuAF6/SSJ6Primal/Materials/MI_0000_33_00_FCE001.MI_0000_33_00_FCE001","/Game/GokuAF6/SSJ6Primal/Materials/MI_SWT000.MI_SWT000"}}}}
-- Claude 2026-11-11 job 1413b GOKU_AF_REAL: SSJ7Hell / GokuAFSSJ8 / GokuAFSSJ10 = the real Goku AF pack models (were AF6 Primal body + Vegeta AF hair),
-- + GokuAFSSJ9; wardrobe heads of the same models (every costume wears them). Owned /Game/GokuAFReal (ZZ_GokuAFReal_P). Old assets kept.
extraFormAssets.SSJ7Hell={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ7/Mesh2/Goku_SSJ7_ALS.Goku_SSJ7_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_668e3aa83229b474fc9e195c.M_668e3aa83229b474fc9e195c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_819fce916d11b2883bc80aa0.M_819fce916d11b2883bc80aa0","/Game/GokuAFReal/Materials/M_45099e3c38de4e0fc0701d69.M_45099e3c38de4e0fc0701d69","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_8ee5b0b31d7c0dc40f6db9d5.M_8ee5b0b31d7c0dc40f6db9d5","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_52ad28ae2482a7906f85a3d5.M_52ad28ae2482a7906f85a3d5","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_290c4e4b943982d8e814bcc6.M_290c4e4b943982d8e814bcc6","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ7/Mesh2/Goku_SSJ7_Flight.Goku_SSJ7_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_668e3aa83229b474fc9e195c.M_668e3aa83229b474fc9e195c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_819fce916d11b2883bc80aa0.M_819fce916d11b2883bc80aa0","/Game/GokuAFReal/Materials/M_45099e3c38de4e0fc0701d69.M_45099e3c38de4e0fc0701d69","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_8ee5b0b31d7c0dc40f6db9d5.M_8ee5b0b31d7c0dc40f6db9d5","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_52ad28ae2482a7906f85a3d5.M_52ad28ae2482a7906f85a3d5","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_290c4e4b943982d8e814bcc6.M_290c4e4b943982d8e814bcc6","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157"}}}
extraFormAssets.SSJ7Hell_Damaged=extraFormAssets.SSJ7Hell
gokuAFHeads.SSJ7Hell={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ7/Head2/Head_SSJ7_ALS.Head_SSJ7_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_668e3aa83229b474fc9e195c.M_668e3aa83229b474fc9e195c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_819fce916d11b2883bc80aa0.M_819fce916d11b2883bc80aa0","/Game/GokuAFReal/Materials/M_45099e3c38de4e0fc0701d69.M_45099e3c38de4e0fc0701d69","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_8ee5b0b31d7c0dc40f6db9d5.M_8ee5b0b31d7c0dc40f6db9d5","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_52ad28ae2482a7906f85a3d5.M_52ad28ae2482a7906f85a3d5"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ7/Head2/Head_SSJ7_Flight.Head_SSJ7_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_668e3aa83229b474fc9e195c.M_668e3aa83229b474fc9e195c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_819fce916d11b2883bc80aa0.M_819fce916d11b2883bc80aa0","/Game/GokuAFReal/Materials/M_45099e3c38de4e0fc0701d69.M_45099e3c38de4e0fc0701d69","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_8ee5b0b31d7c0dc40f6db9d5.M_8ee5b0b31d7c0dc40f6db9d5","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_52ad28ae2482a7906f85a3d5.M_52ad28ae2482a7906f85a3d5"}}}
extraFormAssets.GokuAFSSJ8={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ8/Mesh2/Goku_SSJ8_ALS.Goku_SSJ8_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_782424ec3e048e7ef7bcb50c.M_782424ec3e048e7ef7bcb50c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_ec1e9ce3586ad6faccc2f0e1.M_ec1e9ce3586ad6faccc2f0e1","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_1e45c832caa277ebc577b50a.M_1e45c832caa277ebc577b50a","/Game/GokuAFReal/Materials/M_6649a94a932f6d7a064a5e64.M_6649a94a932f6d7a064a5e64","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_290c4e4b943982d8e814bcc6.M_290c4e4b943982d8e814bcc6","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157","/Game/GokuAFReal/Materials/M_7605dd73c0f6bd64d8cfcd6f.M_7605dd73c0f6bd64d8cfcd6f","/Game/GokuAFReal/Materials/M_f54d7258f0384e6aea4ed10f.M_f54d7258f0384e6aea4ed10f"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ8/Mesh2/Goku_SSJ8_Flight.Goku_SSJ8_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_782424ec3e048e7ef7bcb50c.M_782424ec3e048e7ef7bcb50c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_ec1e9ce3586ad6faccc2f0e1.M_ec1e9ce3586ad6faccc2f0e1","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_1e45c832caa277ebc577b50a.M_1e45c832caa277ebc577b50a","/Game/GokuAFReal/Materials/M_6649a94a932f6d7a064a5e64.M_6649a94a932f6d7a064a5e64","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_290c4e4b943982d8e814bcc6.M_290c4e4b943982d8e814bcc6","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157","/Game/GokuAFReal/Materials/M_7605dd73c0f6bd64d8cfcd6f.M_7605dd73c0f6bd64d8cfcd6f","/Game/GokuAFReal/Materials/M_f54d7258f0384e6aea4ed10f.M_f54d7258f0384e6aea4ed10f"}}}
extraFormAssets.GokuAFSSJ8_Damaged=extraFormAssets.GokuAFSSJ8
gokuAFHeads.GokuAFSSJ8={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ8/Head2/Head_SSJ8_ALS.Head_SSJ8_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_782424ec3e048e7ef7bcb50c.M_782424ec3e048e7ef7bcb50c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_ec1e9ce3586ad6faccc2f0e1.M_ec1e9ce3586ad6faccc2f0e1","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_1e45c832caa277ebc577b50a.M_1e45c832caa277ebc577b50a","/Game/GokuAFReal/Materials/M_6649a94a932f6d7a064a5e64.M_6649a94a932f6d7a064a5e64","/Game/GokuAFReal/Materials/M_7605dd73c0f6bd64d8cfcd6f.M_7605dd73c0f6bd64d8cfcd6f","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_f54d7258f0384e6aea4ed10f.M_f54d7258f0384e6aea4ed10f"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ8/Head2/Head_SSJ8_Flight.Head_SSJ8_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_782424ec3e048e7ef7bcb50c.M_782424ec3e048e7ef7bcb50c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_ec1e9ce3586ad6faccc2f0e1.M_ec1e9ce3586ad6faccc2f0e1","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_1e45c832caa277ebc577b50a.M_1e45c832caa277ebc577b50a","/Game/GokuAFReal/Materials/M_6649a94a932f6d7a064a5e64.M_6649a94a932f6d7a064a5e64","/Game/GokuAFReal/Materials/M_7605dd73c0f6bd64d8cfcd6f.M_7605dd73c0f6bd64d8cfcd6f","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_f54d7258f0384e6aea4ed10f.M_f54d7258f0384e6aea4ed10f"}}}
extraFormAssets.GokuAFSSJ9={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ9/Mesh2/Goku_SSJ9_ALS.Goku_SSJ9_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_f654a6985c73bf8a92c02dc6.M_f654a6985c73bf8a92c02dc6","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_79f837c6210ec950bbb8fb38.M_79f837c6210ec950bbb8fb38","/Game/GokuAFReal/Materials/M_4ed4275feb833406fba87724.M_4ed4275feb833406fba87724","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157","/Game/GokuAFReal/Materials/M_b54b378f8555eeea3bee6173.M_b54b378f8555eeea3bee6173","/Game/GokuAFReal/Materials/M_62b5d0b9dde2d490889928d3.M_62b5d0b9dde2d490889928d3"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ9/Mesh2/Goku_SSJ9_Flight.Goku_SSJ9_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_f654a6985c73bf8a92c02dc6.M_f654a6985c73bf8a92c02dc6","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_79f837c6210ec950bbb8fb38.M_79f837c6210ec950bbb8fb38","/Game/GokuAFReal/Materials/M_4ed4275feb833406fba87724.M_4ed4275feb833406fba87724","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157","/Game/GokuAFReal/Materials/M_b54b378f8555eeea3bee6173.M_b54b378f8555eeea3bee6173","/Game/GokuAFReal/Materials/M_62b5d0b9dde2d490889928d3.M_62b5d0b9dde2d490889928d3"}}}
extraFormAssets.GokuAFSSJ9_Damaged=extraFormAssets.GokuAFSSJ9
gokuAFHeads.GokuAFSSJ9={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ9/Head2/Head_SSJ9_ALS.Head_SSJ9_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_f654a6985c73bf8a92c02dc6.M_f654a6985c73bf8a92c02dc6","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_79f837c6210ec950bbb8fb38.M_79f837c6210ec950bbb8fb38","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_4ed4275feb833406fba87724.M_4ed4275feb833406fba87724","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_b54b378f8555eeea3bee6173.M_b54b378f8555eeea3bee6173","/Game/GokuAFReal/Materials/M_62b5d0b9dde2d490889928d3.M_62b5d0b9dde2d490889928d3"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ9/Head2/Head_SSJ9_Flight.Head_SSJ9_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_f654a6985c73bf8a92c02dc6.M_f654a6985c73bf8a92c02dc6","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_79f837c6210ec950bbb8fb38.M_79f837c6210ec950bbb8fb38","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_4ed4275feb833406fba87724.M_4ed4275feb833406fba87724","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_b54b378f8555eeea3bee6173.M_b54b378f8555eeea3bee6173","/Game/GokuAFReal/Materials/M_62b5d0b9dde2d490889928d3.M_62b5d0b9dde2d490889928d3"}}}
extraFormAssets.GokuAFSSJ10={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ10/Mesh2/Goku_SSJ10_ALS.Goku_SSJ10_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_c3635204f7815a4978dda7e1.M_c3635204f7815a4978dda7e1","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_83a782679ee90f5310cda4fb.M_83a782679ee90f5310cda4fb","/Game/GokuAFReal/Materials/M_ca7015d83dc0bf6d330b4225.M_ca7015d83dc0bf6d330b4225","/Game/GokuAFReal/Materials/M_eadbe90bb4286f5d1d5db546.M_eadbe90bb4286f5d1d5db546","/Game/GokuAFReal/Materials/M_65b019b3544bce627792416e.M_65b019b3544bce627792416e","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_290c4e4b943982d8e814bcc6.M_290c4e4b943982d8e814bcc6","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157","/Game/GokuAFReal/Materials/M_e58c3bf438265b9352ce4da5.M_e58c3bf438265b9352ce4da5"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ10/Mesh2/Goku_SSJ10_Flight.Goku_SSJ10_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_c3635204f7815a4978dda7e1.M_c3635204f7815a4978dda7e1","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_83a782679ee90f5310cda4fb.M_83a782679ee90f5310cda4fb","/Game/GokuAFReal/Materials/M_ca7015d83dc0bf6d330b4225.M_ca7015d83dc0bf6d330b4225","/Game/GokuAFReal/Materials/M_eadbe90bb4286f5d1d5db546.M_eadbe90bb4286f5d1d5db546","/Game/GokuAFReal/Materials/M_65b019b3544bce627792416e.M_65b019b3544bce627792416e","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_290c4e4b943982d8e814bcc6.M_290c4e4b943982d8e814bcc6","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157","/Game/GokuAFReal/Materials/M_e58c3bf438265b9352ce4da5.M_e58c3bf438265b9352ce4da5"}}}
extraFormAssets.GokuAFSSJ10_Damaged=extraFormAssets.GokuAFSSJ10
gokuAFHeads.GokuAFSSJ10={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ10/Head2/Head_SSJ10_ALS.Head_SSJ10_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_c3635204f7815a4978dda7e1.M_c3635204f7815a4978dda7e1","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_83a782679ee90f5310cda4fb.M_83a782679ee90f5310cda4fb","/Game/GokuAFReal/Materials/M_ca7015d83dc0bf6d330b4225.M_ca7015d83dc0bf6d330b4225","/Game/GokuAFReal/Materials/M_eadbe90bb4286f5d1d5db546.M_eadbe90bb4286f5d1d5db546","/Game/GokuAFReal/Materials/M_65b019b3544bce627792416e.M_65b019b3544bce627792416e","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_e58c3bf438265b9352ce4da5.M_e58c3bf438265b9352ce4da5"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ10/Head2/Head_SSJ10_Flight.Head_SSJ10_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_c3635204f7815a4978dda7e1.M_c3635204f7815a4978dda7e1","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_83a782679ee90f5310cda4fb.M_83a782679ee90f5310cda4fb","/Game/GokuAFReal/Materials/M_ca7015d83dc0bf6d330b4225.M_ca7015d83dc0bf6d330b4225","/Game/GokuAFReal/Materials/M_eadbe90bb4286f5d1d5db546.M_eadbe90bb4286f5d1d5db546","/Game/GokuAFReal/Materials/M_65b019b3544bce627792416e.M_65b019b3544bce627792416e","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_e58c3bf438265b9352ce4da5.M_e58c3bf438265b9352ce4da5"}}}
-- Claude 2026-11-11 job 1413c GOKU_SSJ12: GokuAFSSJ12 (real pack model + wardrobe head every costume wears); the 1413b forms re-stated from this import.
extraFormAssets.SSJ7Hell={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ7/Mesh2/Goku_SSJ7_ALS.Goku_SSJ7_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_668e3aa83229b474fc9e195c.M_668e3aa83229b474fc9e195c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_819fce916d11b2883bc80aa0.M_819fce916d11b2883bc80aa0","/Game/GokuAFReal/Materials/M_45099e3c38de4e0fc0701d69.M_45099e3c38de4e0fc0701d69","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_8ee5b0b31d7c0dc40f6db9d5.M_8ee5b0b31d7c0dc40f6db9d5","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_52ad28ae2482a7906f85a3d5.M_52ad28ae2482a7906f85a3d5","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_290c4e4b943982d8e814bcc6.M_290c4e4b943982d8e814bcc6","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ7/Mesh2/Goku_SSJ7_Flight.Goku_SSJ7_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_668e3aa83229b474fc9e195c.M_668e3aa83229b474fc9e195c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_819fce916d11b2883bc80aa0.M_819fce916d11b2883bc80aa0","/Game/GokuAFReal/Materials/M_45099e3c38de4e0fc0701d69.M_45099e3c38de4e0fc0701d69","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_8ee5b0b31d7c0dc40f6db9d5.M_8ee5b0b31d7c0dc40f6db9d5","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_52ad28ae2482a7906f85a3d5.M_52ad28ae2482a7906f85a3d5","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_290c4e4b943982d8e814bcc6.M_290c4e4b943982d8e814bcc6","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157"}}}
extraFormAssets.SSJ7Hell_Damaged=extraFormAssets.SSJ7Hell
gokuAFHeads.SSJ7Hell={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ7/Head2/Head_SSJ7_ALS.Head_SSJ7_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_668e3aa83229b474fc9e195c.M_668e3aa83229b474fc9e195c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_819fce916d11b2883bc80aa0.M_819fce916d11b2883bc80aa0","/Game/GokuAFReal/Materials/M_45099e3c38de4e0fc0701d69.M_45099e3c38de4e0fc0701d69","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_8ee5b0b31d7c0dc40f6db9d5.M_8ee5b0b31d7c0dc40f6db9d5","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_52ad28ae2482a7906f85a3d5.M_52ad28ae2482a7906f85a3d5"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ7/Head2/Head_SSJ7_Flight.Head_SSJ7_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_668e3aa83229b474fc9e195c.M_668e3aa83229b474fc9e195c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_819fce916d11b2883bc80aa0.M_819fce916d11b2883bc80aa0","/Game/GokuAFReal/Materials/M_45099e3c38de4e0fc0701d69.M_45099e3c38de4e0fc0701d69","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_8ee5b0b31d7c0dc40f6db9d5.M_8ee5b0b31d7c0dc40f6db9d5","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_52ad28ae2482a7906f85a3d5.M_52ad28ae2482a7906f85a3d5"}}}
extraFormAssets.GokuAFSSJ8={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ8/Mesh2/Goku_SSJ8_ALS.Goku_SSJ8_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_782424ec3e048e7ef7bcb50c.M_782424ec3e048e7ef7bcb50c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_ec1e9ce3586ad6faccc2f0e1.M_ec1e9ce3586ad6faccc2f0e1","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_1e45c832caa277ebc577b50a.M_1e45c832caa277ebc577b50a","/Game/GokuAFReal/Materials/M_6649a94a932f6d7a064a5e64.M_6649a94a932f6d7a064a5e64","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_290c4e4b943982d8e814bcc6.M_290c4e4b943982d8e814bcc6","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157","/Game/GokuAFReal/Materials/M_7605dd73c0f6bd64d8cfcd6f.M_7605dd73c0f6bd64d8cfcd6f","/Game/GokuAFReal/Materials/M_f54d7258f0384e6aea4ed10f.M_f54d7258f0384e6aea4ed10f"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ8/Mesh2/Goku_SSJ8_Flight.Goku_SSJ8_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_782424ec3e048e7ef7bcb50c.M_782424ec3e048e7ef7bcb50c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_ec1e9ce3586ad6faccc2f0e1.M_ec1e9ce3586ad6faccc2f0e1","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_1e45c832caa277ebc577b50a.M_1e45c832caa277ebc577b50a","/Game/GokuAFReal/Materials/M_6649a94a932f6d7a064a5e64.M_6649a94a932f6d7a064a5e64","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_290c4e4b943982d8e814bcc6.M_290c4e4b943982d8e814bcc6","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157","/Game/GokuAFReal/Materials/M_7605dd73c0f6bd64d8cfcd6f.M_7605dd73c0f6bd64d8cfcd6f","/Game/GokuAFReal/Materials/M_f54d7258f0384e6aea4ed10f.M_f54d7258f0384e6aea4ed10f"}}}
extraFormAssets.GokuAFSSJ8_Damaged=extraFormAssets.GokuAFSSJ8
gokuAFHeads.GokuAFSSJ8={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ8/Head2/Head_SSJ8_ALS.Head_SSJ8_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_782424ec3e048e7ef7bcb50c.M_782424ec3e048e7ef7bcb50c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_ec1e9ce3586ad6faccc2f0e1.M_ec1e9ce3586ad6faccc2f0e1","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_1e45c832caa277ebc577b50a.M_1e45c832caa277ebc577b50a","/Game/GokuAFReal/Materials/M_6649a94a932f6d7a064a5e64.M_6649a94a932f6d7a064a5e64","/Game/GokuAFReal/Materials/M_7605dd73c0f6bd64d8cfcd6f.M_7605dd73c0f6bd64d8cfcd6f","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_f54d7258f0384e6aea4ed10f.M_f54d7258f0384e6aea4ed10f"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ8/Head2/Head_SSJ8_Flight.Head_SSJ8_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_782424ec3e048e7ef7bcb50c.M_782424ec3e048e7ef7bcb50c","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_ec1e9ce3586ad6faccc2f0e1.M_ec1e9ce3586ad6faccc2f0e1","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_1e45c832caa277ebc577b50a.M_1e45c832caa277ebc577b50a","/Game/GokuAFReal/Materials/M_6649a94a932f6d7a064a5e64.M_6649a94a932f6d7a064a5e64","/Game/GokuAFReal/Materials/M_7605dd73c0f6bd64d8cfcd6f.M_7605dd73c0f6bd64d8cfcd6f","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_f54d7258f0384e6aea4ed10f.M_f54d7258f0384e6aea4ed10f"}}}
extraFormAssets.GokuAFSSJ9={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ9/Mesh2/Goku_SSJ9_ALS.Goku_SSJ9_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_f654a6985c73bf8a92c02dc6.M_f654a6985c73bf8a92c02dc6","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_79f837c6210ec950bbb8fb38.M_79f837c6210ec950bbb8fb38","/Game/GokuAFReal/Materials/M_4ed4275feb833406fba87724.M_4ed4275feb833406fba87724","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157","/Game/GokuAFReal/Materials/M_b54b378f8555eeea3bee6173.M_b54b378f8555eeea3bee6173","/Game/GokuAFReal/Materials/M_62b5d0b9dde2d490889928d3.M_62b5d0b9dde2d490889928d3"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ9/Mesh2/Goku_SSJ9_Flight.Goku_SSJ9_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_f654a6985c73bf8a92c02dc6.M_f654a6985c73bf8a92c02dc6","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_79f837c6210ec950bbb8fb38.M_79f837c6210ec950bbb8fb38","/Game/GokuAFReal/Materials/M_4ed4275feb833406fba87724.M_4ed4275feb833406fba87724","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157","/Game/GokuAFReal/Materials/M_b54b378f8555eeea3bee6173.M_b54b378f8555eeea3bee6173","/Game/GokuAFReal/Materials/M_62b5d0b9dde2d490889928d3.M_62b5d0b9dde2d490889928d3"}}}
extraFormAssets.GokuAFSSJ9_Damaged=extraFormAssets.GokuAFSSJ9
gokuAFHeads.GokuAFSSJ9={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ9/Head2/Head_SSJ9_ALS.Head_SSJ9_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_f654a6985c73bf8a92c02dc6.M_f654a6985c73bf8a92c02dc6","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_79f837c6210ec950bbb8fb38.M_79f837c6210ec950bbb8fb38","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_4ed4275feb833406fba87724.M_4ed4275feb833406fba87724","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_b54b378f8555eeea3bee6173.M_b54b378f8555eeea3bee6173","/Game/GokuAFReal/Materials/M_62b5d0b9dde2d490889928d3.M_62b5d0b9dde2d490889928d3"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ9/Head2/Head_SSJ9_Flight.Head_SSJ9_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_f654a6985c73bf8a92c02dc6.M_f654a6985c73bf8a92c02dc6","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_79f837c6210ec950bbb8fb38.M_79f837c6210ec950bbb8fb38","/Game/GokuAFReal/Materials/M_66161f43bb0abd8bf38edee2.M_66161f43bb0abd8bf38edee2","/Game/GokuAFReal/Materials/M_4ed4275feb833406fba87724.M_4ed4275feb833406fba87724","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_b54b378f8555eeea3bee6173.M_b54b378f8555eeea3bee6173","/Game/GokuAFReal/Materials/M_62b5d0b9dde2d490889928d3.M_62b5d0b9dde2d490889928d3"}}}
extraFormAssets.GokuAFSSJ10={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ10/Mesh2/Goku_SSJ10_ALS.Goku_SSJ10_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_c3635204f7815a4978dda7e1.M_c3635204f7815a4978dda7e1","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_83a782679ee90f5310cda4fb.M_83a782679ee90f5310cda4fb","/Game/GokuAFReal/Materials/M_ca7015d83dc0bf6d330b4225.M_ca7015d83dc0bf6d330b4225","/Game/GokuAFReal/Materials/M_eadbe90bb4286f5d1d5db546.M_eadbe90bb4286f5d1d5db546","/Game/GokuAFReal/Materials/M_65b019b3544bce627792416e.M_65b019b3544bce627792416e","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_290c4e4b943982d8e814bcc6.M_290c4e4b943982d8e814bcc6","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157","/Game/GokuAFReal/Materials/M_e58c3bf438265b9352ce4da5.M_e58c3bf438265b9352ce4da5"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ10/Mesh2/Goku_SSJ10_Flight.Goku_SSJ10_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_c3635204f7815a4978dda7e1.M_c3635204f7815a4978dda7e1","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_83a782679ee90f5310cda4fb.M_83a782679ee90f5310cda4fb","/Game/GokuAFReal/Materials/M_ca7015d83dc0bf6d330b4225.M_ca7015d83dc0bf6d330b4225","/Game/GokuAFReal/Materials/M_eadbe90bb4286f5d1d5db546.M_eadbe90bb4286f5d1d5db546","/Game/GokuAFReal/Materials/M_65b019b3544bce627792416e.M_65b019b3544bce627792416e","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_51da7bbea3211ca4d9565986.M_51da7bbea3211ca4d9565986","/Game/GokuAFReal/Materials/M_13b0fe7e5b7f355f3bac8258.M_13b0fe7e5b7f355f3bac8258","/Game/GokuAFReal/Materials/M_ddfbb4a8401596473a07193d.M_ddfbb4a8401596473a07193d","/Game/GokuAFReal/Materials/M_ba01bec3f0e515ca3af812aa.M_ba01bec3f0e515ca3af812aa","/Game/GokuAFReal/Materials/M_e77cf291ed12246ed8d37490.M_e77cf291ed12246ed8d37490","/Game/GokuAFReal/Materials/M_a5136d1e9da4317bf0b5a3c2.M_a5136d1e9da4317bf0b5a3c2","/Game/GokuAFReal/Materials/M_290c4e4b943982d8e814bcc6.M_290c4e4b943982d8e814bcc6","/Game/GokuAFReal/Materials/M_83dab6d46eb7ddd43649cbff.M_83dab6d46eb7ddd43649cbff","/Game/GokuAFReal/Materials/M_286fc8e697bd92e2b3007b34.M_286fc8e697bd92e2b3007b34","/Game/GokuAFReal/Materials/M_a904cdb321df3a8114679957.M_a904cdb321df3a8114679957","/Game/GokuAFReal/Materials/M_5a04ee6610a055d4705965ce.M_5a04ee6610a055d4705965ce","/Game/GokuAFReal/Materials/M_409637718ee34c6942a406a8.M_409637718ee34c6942a406a8","/Game/GokuAFReal/Materials/M_06277b900fcb5bb0f8f6d143.M_06277b900fcb5bb0f8f6d143","/Game/GokuAFReal/Materials/M_12b66ce22ac13d8332425157.M_12b66ce22ac13d8332425157","/Game/GokuAFReal/Materials/M_e58c3bf438265b9352ce4da5.M_e58c3bf438265b9352ce4da5"}}}
extraFormAssets.GokuAFSSJ10_Damaged=extraFormAssets.GokuAFSSJ10
gokuAFHeads.GokuAFSSJ10={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ10/Head2/Head_SSJ10_ALS.Head_SSJ10_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_c3635204f7815a4978dda7e1.M_c3635204f7815a4978dda7e1","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_83a782679ee90f5310cda4fb.M_83a782679ee90f5310cda4fb","/Game/GokuAFReal/Materials/M_ca7015d83dc0bf6d330b4225.M_ca7015d83dc0bf6d330b4225","/Game/GokuAFReal/Materials/M_eadbe90bb4286f5d1d5db546.M_eadbe90bb4286f5d1d5db546","/Game/GokuAFReal/Materials/M_65b019b3544bce627792416e.M_65b019b3544bce627792416e","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_e58c3bf438265b9352ce4da5.M_e58c3bf438265b9352ce4da5"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ10/Head2/Head_SSJ10_Flight.Head_SSJ10_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_c3635204f7815a4978dda7e1.M_c3635204f7815a4978dda7e1","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_83a782679ee90f5310cda4fb.M_83a782679ee90f5310cda4fb","/Game/GokuAFReal/Materials/M_ca7015d83dc0bf6d330b4225.M_ca7015d83dc0bf6d330b4225","/Game/GokuAFReal/Materials/M_eadbe90bb4286f5d1d5db546.M_eadbe90bb4286f5d1d5db546","/Game/GokuAFReal/Materials/M_65b019b3544bce627792416e.M_65b019b3544bce627792416e","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_e58c3bf438265b9352ce4da5.M_e58c3bf438265b9352ce4da5"}}}
extraFormAssets.GokuAFSSJ12={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ12/Mesh2/Goku_SSJ12_ALS.Goku_SSJ12_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_65b86bc0a6227a961fd7038a.M_65b86bc0a6227a961fd7038a","/Game/GokuAFReal/Materials/M_16e70e7b76035a0ef615b287.M_16e70e7b76035a0ef615b287","/Game/GokuAFReal/Materials/M_0be34822a1e3aef6ad87a933.M_0be34822a1e3aef6ad87a933","/Game/GokuAFReal/Materials/M_33c6abf32040c4b231fdd9f5.M_33c6abf32040c4b231fdd9f5","/Game/GokuAFReal/Materials/M_43b1bdaaccbf1f645fc81643.M_43b1bdaaccbf1f645fc81643","/Game/GokuAFReal/Materials/M_87cab26f2eaaa51110c32f80.M_87cab26f2eaaa51110c32f80","/Game/GokuAFReal/Materials/M_ab7a4cda88bc62cd0b95e760.M_ab7a4cda88bc62cd0b95e760","/Game/GokuAFReal/Materials/M_22f293cbf2b210938e1b920c.M_22f293cbf2b210938e1b920c","/Game/GokuAFReal/Materials/M_353ff8f1811f3ba6dbae2491.M_353ff8f1811f3ba6dbae2491","/Game/GokuAFReal/Materials/M_c5a355323b1c0f5df115fdf7.M_c5a355323b1c0f5df115fdf7","/Game/GokuAFReal/Materials/M_f6db2c0a63fb800250be5461.M_f6db2c0a63fb800250be5461","/Game/GokuAFReal/Materials/M_3f42dfefca4848aebdf22b8d.M_3f42dfefca4848aebdf22b8d","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_98692bbd5fa4860ffc180ba2.M_98692bbd5fa4860ffc180ba2","/Game/GokuAFReal/Materials/M_d4f4cd29033b9a131b541552.M_d4f4cd29033b9a131b541552","/Game/GokuAFReal/Materials/M_82c36881bbdbe5992dbce3f6.M_82c36881bbdbe5992dbce3f6","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_d44ca34db3fc02647a16de66.M_d44ca34db3fc02647a16de66","/Game/GokuAFReal/Materials/M_bcd40e309831d74c63332b1c.M_bcd40e309831d74c63332b1c","/Game/GokuAFReal/Materials/M_c918d6e91ccccc9656178fa8.M_c918d6e91ccccc9656178fa8","/Game/GokuAFReal/Materials/M_38a25804249d21307282da46.M_38a25804249d21307282da46","/Game/GokuAFReal/Materials/M_04c0c6f10fe48ff59bac5761.M_04c0c6f10fe48ff59bac5761"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ12/Mesh2/Goku_SSJ12_Flight.Goku_SSJ12_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_65b86bc0a6227a961fd7038a.M_65b86bc0a6227a961fd7038a","/Game/GokuAFReal/Materials/M_16e70e7b76035a0ef615b287.M_16e70e7b76035a0ef615b287","/Game/GokuAFReal/Materials/M_0be34822a1e3aef6ad87a933.M_0be34822a1e3aef6ad87a933","/Game/GokuAFReal/Materials/M_33c6abf32040c4b231fdd9f5.M_33c6abf32040c4b231fdd9f5","/Game/GokuAFReal/Materials/M_43b1bdaaccbf1f645fc81643.M_43b1bdaaccbf1f645fc81643","/Game/GokuAFReal/Materials/M_87cab26f2eaaa51110c32f80.M_87cab26f2eaaa51110c32f80","/Game/GokuAFReal/Materials/M_ab7a4cda88bc62cd0b95e760.M_ab7a4cda88bc62cd0b95e760","/Game/GokuAFReal/Materials/M_22f293cbf2b210938e1b920c.M_22f293cbf2b210938e1b920c","/Game/GokuAFReal/Materials/M_353ff8f1811f3ba6dbae2491.M_353ff8f1811f3ba6dbae2491","/Game/GokuAFReal/Materials/M_c5a355323b1c0f5df115fdf7.M_c5a355323b1c0f5df115fdf7","/Game/GokuAFReal/Materials/M_f6db2c0a63fb800250be5461.M_f6db2c0a63fb800250be5461","/Game/GokuAFReal/Materials/M_3f42dfefca4848aebdf22b8d.M_3f42dfefca4848aebdf22b8d","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_98692bbd5fa4860ffc180ba2.M_98692bbd5fa4860ffc180ba2","/Game/GokuAFReal/Materials/M_d4f4cd29033b9a131b541552.M_d4f4cd29033b9a131b541552","/Game/GokuAFReal/Materials/M_82c36881bbdbe5992dbce3f6.M_82c36881bbdbe5992dbce3f6","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_d44ca34db3fc02647a16de66.M_d44ca34db3fc02647a16de66","/Game/GokuAFReal/Materials/M_bcd40e309831d74c63332b1c.M_bcd40e309831d74c63332b1c","/Game/GokuAFReal/Materials/M_c918d6e91ccccc9656178fa8.M_c918d6e91ccccc9656178fa8","/Game/GokuAFReal/Materials/M_38a25804249d21307282da46.M_38a25804249d21307282da46","/Game/GokuAFReal/Materials/M_04c0c6f10fe48ff59bac5761.M_04c0c6f10fe48ff59bac5761"}}}
extraFormAssets.GokuAFSSJ12_Damaged=extraFormAssets.GokuAFSSJ12
gokuAFHeads.GokuAFSSJ12={["ALS"]={["mesh"]="/Game/GokuAFReal/SSJ12/Head2/Head_SSJ12_ALS.Head_SSJ12_ALS",["materials"]={"/Game/GokuAFReal/Materials/M_33c6abf32040c4b231fdd9f5.M_33c6abf32040c4b231fdd9f5","/Game/GokuAFReal/Materials/M_3f42dfefca4848aebdf22b8d.M_3f42dfefca4848aebdf22b8d","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_98692bbd5fa4860ffc180ba2.M_98692bbd5fa4860ffc180ba2","/Game/GokuAFReal/Materials/M_d4f4cd29033b9a131b541552.M_d4f4cd29033b9a131b541552","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_82c36881bbdbe5992dbce3f6.M_82c36881bbdbe5992dbce3f6","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_d44ca34db3fc02647a16de66.M_d44ca34db3fc02647a16de66","/Game/GokuAFReal/Materials/M_04c0c6f10fe48ff59bac5761.M_04c0c6f10fe48ff59bac5761","/Game/GokuAFReal/Materials/M_c918d6e91ccccc9656178fa8.M_c918d6e91ccccc9656178fa8"}},["Flight"]={["mesh"]="/Game/GokuAFReal/SSJ12/Head2/Head_SSJ12_Flight.Head_SSJ12_Flight",["materials"]={"/Game/GokuAFReal/Materials/M_33c6abf32040c4b231fdd9f5.M_33c6abf32040c4b231fdd9f5","/Game/GokuAFReal/Materials/M_3f42dfefca4848aebdf22b8d.M_3f42dfefca4848aebdf22b8d","/Game/GokuAFReal/Materials/M_aeed00320e6573fcafabfa21.M_aeed00320e6573fcafabfa21","/Game/GokuAFReal/Materials/M_98692bbd5fa4860ffc180ba2.M_98692bbd5fa4860ffc180ba2","/Game/GokuAFReal/Materials/M_d4f4cd29033b9a131b541552.M_d4f4cd29033b9a131b541552","/Game/GokuAFReal/Materials/M_c30d59d85dd7c30382be3818.M_c30d59d85dd7c30382be3818","/Game/GokuAFReal/Materials/M_82c36881bbdbe5992dbce3f6.M_82c36881bbdbe5992dbce3f6","/Game/GokuAFReal/Materials/M_b602e4602aee1272645ed788.M_b602e4602aee1272645ed788","/Game/GokuAFReal/Materials/M_d44ca34db3fc02647a16de66.M_d44ca34db3fc02647a16de66","/Game/GokuAFReal/Materials/M_04c0c6f10fe48ff59bac5761.M_04c0c6f10fe48ff59bac5761","/Game/GokuAFReal/Materials/M_c918d6e91ccccc9656178fa8.M_c918d6e91ccccc9656178fa8"}}}
-- Claude 2026-11-12 job 1429b GOKU_TB_SSJ4: GokuTBSSJ4 (Time Breaker SSJ4 full model + wardrobe head every Goku costume wears)
extraFormAssets.GokuTBSSJ4={["ALS"]={["mesh"]="/Game/GokuTBSSJ4/TBSSJ4/Mesh/Goku_TBSSJ4_ALS.Goku_TBSSJ4_ALS",["materials"]={"/Game/GokuTBSSJ4/Materials/M_80d290c6ff8f8a1855ea1389.M_80d290c6ff8f8a1855ea1389","/Game/GokuTBSSJ4/Materials/M_ad469a8713be58cc79ce1ccc.M_ad469a8713be58cc79ce1ccc","/Game/GokuTBSSJ4/Materials/M_33735f82e98c04bcf15df9e8.M_33735f82e98c04bcf15df9e8","/Game/GokuTBSSJ4/Materials/M_4d9e0bab115f2c4032d86f8e.M_4d9e0bab115f2c4032d86f8e","/Game/GokuTBSSJ4/Materials/M_070b86da9cd0d56196c775a6.M_070b86da9cd0d56196c775a6","/Game/GokuTBSSJ4/Materials/M_6160b91855c58811fc52b0dc.M_6160b91855c58811fc52b0dc","/Game/GokuTBSSJ4/Materials/M_f0a07a4e0e6698cf93fe561c.M_f0a07a4e0e6698cf93fe561c","/Game/GokuTBSSJ4/Materials/M_df77e0517957379aa43af997.M_df77e0517957379aa43af997","/Game/GokuTBSSJ4/Materials/M_9385972e5855735589f0a56b.M_9385972e5855735589f0a56b","/Game/GokuTBSSJ4/Materials/M_a6d8110794651d1c7f744e95.M_a6d8110794651d1c7f744e95","/Game/GokuTBSSJ4/Materials/M_9c776e72b75287544f105ba0.M_9c776e72b75287544f105ba0","/Game/GokuTBSSJ4/Materials/M_4f8f32da6049d967c03fae5a.M_4f8f32da6049d967c03fae5a","/Game/GokuTBSSJ4/Materials/M_d9efbb70951670b238002840.M_d9efbb70951670b238002840","/Game/GokuTBSSJ4/Materials/M_d380944a10f1b5eba49fe9a7.M_d380944a10f1b5eba49fe9a7","/Game/GokuTBSSJ4/Materials/M_b226d546ffea8efa5a2fd797.M_b226d546ffea8efa5a2fd797","/Game/GokuTBSSJ4/Materials/M_22c89c83b8d517b3a7106f20.M_22c89c83b8d517b3a7106f20","/Game/GokuTBSSJ4/Materials/M_9c553b3131435e03da6aea31.M_9c553b3131435e03da6aea31","/Game/GokuTBSSJ4/Materials/M_8d47a7453f3477a70c8151b4.M_8d47a7453f3477a70c8151b4","/Game/GokuTBSSJ4/Materials/M_9fb008b33c0de43cf7c0a27c.M_9fb008b33c0de43cf7c0a27c","/Game/GokuTBSSJ4/Materials/M_bf5d1eba7622f11bf62b8bfd.M_bf5d1eba7622f11bf62b8bfd","/Game/GokuTBSSJ4/Materials/M_94d065301c2488f79e7ec4a9.M_94d065301c2488f79e7ec4a9","/Game/GokuTBSSJ4/Materials/M_b08ecb540269d4457ea7b006.M_b08ecb540269d4457ea7b006","/Game/GokuTBSSJ4/Materials/M_3a3ea8e040fc02c6e89680d9.M_3a3ea8e040fc02c6e89680d9","/Game/GokuTBSSJ4/Materials/M_2518e3a3f9a8e77210116adf.M_2518e3a3f9a8e77210116adf","/Game/GokuTBSSJ4/Materials/M_47598b8c77d9ed1f6641ee6b.M_47598b8c77d9ed1f6641ee6b","/Game/GokuTBSSJ4/Materials/M_7daca08cda7d73b80dfc3d06.M_7daca08cda7d73b80dfc3d06","/Game/GokuTBSSJ4/Materials/M_3fdb71c1f7fee587e9f5e626.M_3fdb71c1f7fee587e9f5e626","/Game/GokuTBSSJ4/Materials/M_067e80916965b8e0914d854e.M_067e80916965b8e0914d854e","/Game/GokuTBSSJ4/Materials/M_d139904bc5c84d4d8f020673.M_d139904bc5c84d4d8f020673","/Game/GokuTBSSJ4/Materials/M_d8c5a6dc0bd0509e6b28cf05.M_d8c5a6dc0bd0509e6b28cf05"}},["Flight"]={["mesh"]="/Game/GokuTBSSJ4/TBSSJ4/Mesh/Goku_TBSSJ4_Flight.Goku_TBSSJ4_Flight",["materials"]={"/Game/GokuTBSSJ4/Materials/M_80d290c6ff8f8a1855ea1389.M_80d290c6ff8f8a1855ea1389","/Game/GokuTBSSJ4/Materials/M_ad469a8713be58cc79ce1ccc.M_ad469a8713be58cc79ce1ccc","/Game/GokuTBSSJ4/Materials/M_33735f82e98c04bcf15df9e8.M_33735f82e98c04bcf15df9e8","/Game/GokuTBSSJ4/Materials/M_4d9e0bab115f2c4032d86f8e.M_4d9e0bab115f2c4032d86f8e","/Game/GokuTBSSJ4/Materials/M_070b86da9cd0d56196c775a6.M_070b86da9cd0d56196c775a6","/Game/GokuTBSSJ4/Materials/M_6160b91855c58811fc52b0dc.M_6160b91855c58811fc52b0dc","/Game/GokuTBSSJ4/Materials/M_f0a07a4e0e6698cf93fe561c.M_f0a07a4e0e6698cf93fe561c","/Game/GokuTBSSJ4/Materials/M_df77e0517957379aa43af997.M_df77e0517957379aa43af997","/Game/GokuTBSSJ4/Materials/M_9385972e5855735589f0a56b.M_9385972e5855735589f0a56b","/Game/GokuTBSSJ4/Materials/M_a6d8110794651d1c7f744e95.M_a6d8110794651d1c7f744e95","/Game/GokuTBSSJ4/Materials/M_9c776e72b75287544f105ba0.M_9c776e72b75287544f105ba0","/Game/GokuTBSSJ4/Materials/M_4f8f32da6049d967c03fae5a.M_4f8f32da6049d967c03fae5a","/Game/GokuTBSSJ4/Materials/M_d9efbb70951670b238002840.M_d9efbb70951670b238002840","/Game/GokuTBSSJ4/Materials/M_d380944a10f1b5eba49fe9a7.M_d380944a10f1b5eba49fe9a7","/Game/GokuTBSSJ4/Materials/M_b226d546ffea8efa5a2fd797.M_b226d546ffea8efa5a2fd797","/Game/GokuTBSSJ4/Materials/M_22c89c83b8d517b3a7106f20.M_22c89c83b8d517b3a7106f20","/Game/GokuTBSSJ4/Materials/M_9c553b3131435e03da6aea31.M_9c553b3131435e03da6aea31","/Game/GokuTBSSJ4/Materials/M_8d47a7453f3477a70c8151b4.M_8d47a7453f3477a70c8151b4","/Game/GokuTBSSJ4/Materials/M_9fb008b33c0de43cf7c0a27c.M_9fb008b33c0de43cf7c0a27c","/Game/GokuTBSSJ4/Materials/M_bf5d1eba7622f11bf62b8bfd.M_bf5d1eba7622f11bf62b8bfd","/Game/GokuTBSSJ4/Materials/M_94d065301c2488f79e7ec4a9.M_94d065301c2488f79e7ec4a9","/Game/GokuTBSSJ4/Materials/M_b08ecb540269d4457ea7b006.M_b08ecb540269d4457ea7b006","/Game/GokuTBSSJ4/Materials/M_3a3ea8e040fc02c6e89680d9.M_3a3ea8e040fc02c6e89680d9","/Game/GokuTBSSJ4/Materials/M_2518e3a3f9a8e77210116adf.M_2518e3a3f9a8e77210116adf","/Game/GokuTBSSJ4/Materials/M_47598b8c77d9ed1f6641ee6b.M_47598b8c77d9ed1f6641ee6b","/Game/GokuTBSSJ4/Materials/M_7daca08cda7d73b80dfc3d06.M_7daca08cda7d73b80dfc3d06","/Game/GokuTBSSJ4/Materials/M_3fdb71c1f7fee587e9f5e626.M_3fdb71c1f7fee587e9f5e626","/Game/GokuTBSSJ4/Materials/M_067e80916965b8e0914d854e.M_067e80916965b8e0914d854e","/Game/GokuTBSSJ4/Materials/M_d139904bc5c84d4d8f020673.M_d139904bc5c84d4d8f020673","/Game/GokuTBSSJ4/Materials/M_d8c5a6dc0bd0509e6b28cf05.M_d8c5a6dc0bd0509e6b28cf05"}}}
extraFormAssets.GokuTBSSJ4_Damaged=extraFormAssets.GokuTBSSJ4
gokuAFHeads.GokuTBSSJ4={["ALS"]={["mesh"]="/Game/GokuTBSSJ4/TBSSJ4/Head/Head_TBSSJ4_ALS.Head_TBSSJ4_ALS",["materials"]={"/Game/GokuTBSSJ4/Materials/M_80d290c6ff8f8a1855ea1389.M_80d290c6ff8f8a1855ea1389","/Game/GokuTBSSJ4/Materials/M_ad469a8713be58cc79ce1ccc.M_ad469a8713be58cc79ce1ccc","/Game/GokuTBSSJ4/Materials/M_33735f82e98c04bcf15df9e8.M_33735f82e98c04bcf15df9e8","/Game/GokuTBSSJ4/Materials/M_4d9e0bab115f2c4032d86f8e.M_4d9e0bab115f2c4032d86f8e","/Game/GokuTBSSJ4/Materials/M_070b86da9cd0d56196c775a6.M_070b86da9cd0d56196c775a6","/Game/GokuTBSSJ4/Materials/M_6160b91855c58811fc52b0dc.M_6160b91855c58811fc52b0dc","/Game/GokuTBSSJ4/Materials/M_f0a07a4e0e6698cf93fe561c.M_f0a07a4e0e6698cf93fe561c","/Game/GokuTBSSJ4/Materials/M_df77e0517957379aa43af997.M_df77e0517957379aa43af997","/Game/GokuTBSSJ4/Materials/M_9385972e5855735589f0a56b.M_9385972e5855735589f0a56b","/Game/GokuTBSSJ4/Materials/M_a6d8110794651d1c7f744e95.M_a6d8110794651d1c7f744e95","/Game/GokuTBSSJ4/Materials/M_94d065301c2488f79e7ec4a9.M_94d065301c2488f79e7ec4a9","/Game/GokuTBSSJ4/Materials/M_b08ecb540269d4457ea7b006.M_b08ecb540269d4457ea7b006"}},["Flight"]={["mesh"]="/Game/GokuTBSSJ4/TBSSJ4/Head/Head_TBSSJ4_Flight.Head_TBSSJ4_Flight",["materials"]={"/Game/GokuTBSSJ4/Materials/M_80d290c6ff8f8a1855ea1389.M_80d290c6ff8f8a1855ea1389","/Game/GokuTBSSJ4/Materials/M_ad469a8713be58cc79ce1ccc.M_ad469a8713be58cc79ce1ccc","/Game/GokuTBSSJ4/Materials/M_33735f82e98c04bcf15df9e8.M_33735f82e98c04bcf15df9e8","/Game/GokuTBSSJ4/Materials/M_4d9e0bab115f2c4032d86f8e.M_4d9e0bab115f2c4032d86f8e","/Game/GokuTBSSJ4/Materials/M_070b86da9cd0d56196c775a6.M_070b86da9cd0d56196c775a6","/Game/GokuTBSSJ4/Materials/M_6160b91855c58811fc52b0dc.M_6160b91855c58811fc52b0dc","/Game/GokuTBSSJ4/Materials/M_f0a07a4e0e6698cf93fe561c.M_f0a07a4e0e6698cf93fe561c","/Game/GokuTBSSJ4/Materials/M_df77e0517957379aa43af997.M_df77e0517957379aa43af997","/Game/GokuTBSSJ4/Materials/M_9385972e5855735589f0a56b.M_9385972e5855735589f0a56b","/Game/GokuTBSSJ4/Materials/M_a6d8110794651d1c7f744e95.M_a6d8110794651d1c7f744e95","/Game/GokuTBSSJ4/Materials/M_94d065301c2488f79e7ec4a9.M_94d065301c2488f79e7ec4a9","/Game/GokuTBSSJ4/Materials/M_b08ecb540269d4457ea7b006.M_b08ecb540269d4457ea7b006"}}}
-- Claude 2026-11-12 job 1426c GOKU_AF_FIX (coordinator fix task; user screenshots 12:1x "SSJ10 bembeyaz, govde bozuk"): GokuAFSSJ10 / GokuAFSSJ12 re-stated with /Game/GokuAFFix (ZZ_GokuAFFix_P):
-- whole model scaled uniformly (no non-uniform pack part scales, no per-bone bulk), SSJ10 grey skin / hair + red iris from the pack icon, HDR colours fixed;
-- wardrobe heads on the Goku-sized rig (every costume body is posed by it). Old /Game/GokuAFReal SSJ10 / SSJ12 assets kept (unused).
extraFormAssets.GokuAFSSJ10={["ALS"]={["mesh"]="/Game/GokuAFFix/SSJ10/Mesh/Goku_SSJ10_ALS.Goku_SSJ10_ALS",["materials"]={"/Game/GokuAFFix/Materials/M_9ae879674113d0b6f35db15c.M_9ae879674113d0b6f35db15c","/Game/GokuAFFix/Materials/M_4db44ce5e02d933dc684aef7.M_4db44ce5e02d933dc684aef7","/Game/GokuAFFix/Materials/M_ef0c16fb0ba076b625c42ac9.M_ef0c16fb0ba076b625c42ac9","/Game/GokuAFFix/Materials/M_353a68eb8f010ed9b504c411.M_353a68eb8f010ed9b504c411","/Game/GokuAFFix/Materials/M_ef76450109db09059b3a7064.M_ef76450109db09059b3a7064","/Game/GokuAFFix/Materials/M_647c61ee5ce6d5ec0e381ec2.M_647c61ee5ce6d5ec0e381ec2","/Game/GokuAFFix/Materials/M_b6be957c0ec05081a8988267.M_b6be957c0ec05081a8988267","/Game/GokuAFFix/Materials/M_029b6d814b93a20767b0dbbb.M_029b6d814b93a20767b0dbbb","/Game/GokuAFFix/Materials/M_603b930e105ced6286780c89.M_603b930e105ced6286780c89","/Game/GokuAFFix/Materials/M_4d5ddbaa06c27f18f0ab3da8.M_4d5ddbaa06c27f18f0ab3da8","/Game/GokuAFFix/Materials/M_90c9e797ea53ab5aafef4bf1.M_90c9e797ea53ab5aafef4bf1","/Game/GokuAFFix/Materials/M_6d21f7f5745e6001368d3999.M_6d21f7f5745e6001368d3999","/Game/GokuAFFix/Materials/M_af7a4bf6a2223b9b3748746f.M_af7a4bf6a2223b9b3748746f","/Game/GokuAFFix/Materials/M_c5b5b5d9329a4a486e2d1193.M_c5b5b5d9329a4a486e2d1193","/Game/GokuAFFix/Materials/M_efc36ce0154697ce2f1dba89.M_efc36ce0154697ce2f1dba89","/Game/GokuAFFix/Materials/M_dd5d4be2a9701224f9be24eb.M_dd5d4be2a9701224f9be24eb","/Game/GokuAFFix/Materials/M_8489d828adef43a567e6be11.M_8489d828adef43a567e6be11","/Game/GokuAFFix/Materials/M_055bbd1c5274d5bc7c20f4a0.M_055bbd1c5274d5bc7c20f4a0","/Game/GokuAFFix/Materials/M_ed2845b09064a2cbbe8d0656.M_ed2845b09064a2cbbe8d0656","/Game/GokuAFFix/Materials/M_0193a029302cd745ff33f3a4.M_0193a029302cd745ff33f3a4","/Game/GokuAFFix/Materials/M_0beed7bd822d8f39ed1399dd.M_0beed7bd822d8f39ed1399dd","/Game/GokuAFFix/Materials/M_ec7d72a0bf00e01d0b01f680.M_ec7d72a0bf00e01d0b01f680","/Game/GokuAFFix/Materials/M_86cf6d7d3e8c19eb10d14662.M_86cf6d7d3e8c19eb10d14662"}},["Flight"]={["mesh"]="/Game/GokuAFFix/SSJ10/Mesh/Goku_SSJ10_Flight.Goku_SSJ10_Flight",["materials"]={"/Game/GokuAFFix/Materials/M_9ae879674113d0b6f35db15c.M_9ae879674113d0b6f35db15c","/Game/GokuAFFix/Materials/M_4db44ce5e02d933dc684aef7.M_4db44ce5e02d933dc684aef7","/Game/GokuAFFix/Materials/M_ef0c16fb0ba076b625c42ac9.M_ef0c16fb0ba076b625c42ac9","/Game/GokuAFFix/Materials/M_353a68eb8f010ed9b504c411.M_353a68eb8f010ed9b504c411","/Game/GokuAFFix/Materials/M_ef76450109db09059b3a7064.M_ef76450109db09059b3a7064","/Game/GokuAFFix/Materials/M_647c61ee5ce6d5ec0e381ec2.M_647c61ee5ce6d5ec0e381ec2","/Game/GokuAFFix/Materials/M_b6be957c0ec05081a8988267.M_b6be957c0ec05081a8988267","/Game/GokuAFFix/Materials/M_029b6d814b93a20767b0dbbb.M_029b6d814b93a20767b0dbbb","/Game/GokuAFFix/Materials/M_603b930e105ced6286780c89.M_603b930e105ced6286780c89","/Game/GokuAFFix/Materials/M_4d5ddbaa06c27f18f0ab3da8.M_4d5ddbaa06c27f18f0ab3da8","/Game/GokuAFFix/Materials/M_90c9e797ea53ab5aafef4bf1.M_90c9e797ea53ab5aafef4bf1","/Game/GokuAFFix/Materials/M_6d21f7f5745e6001368d3999.M_6d21f7f5745e6001368d3999","/Game/GokuAFFix/Materials/M_af7a4bf6a2223b9b3748746f.M_af7a4bf6a2223b9b3748746f","/Game/GokuAFFix/Materials/M_c5b5b5d9329a4a486e2d1193.M_c5b5b5d9329a4a486e2d1193","/Game/GokuAFFix/Materials/M_efc36ce0154697ce2f1dba89.M_efc36ce0154697ce2f1dba89","/Game/GokuAFFix/Materials/M_dd5d4be2a9701224f9be24eb.M_dd5d4be2a9701224f9be24eb","/Game/GokuAFFix/Materials/M_8489d828adef43a567e6be11.M_8489d828adef43a567e6be11","/Game/GokuAFFix/Materials/M_055bbd1c5274d5bc7c20f4a0.M_055bbd1c5274d5bc7c20f4a0","/Game/GokuAFFix/Materials/M_ed2845b09064a2cbbe8d0656.M_ed2845b09064a2cbbe8d0656","/Game/GokuAFFix/Materials/M_0193a029302cd745ff33f3a4.M_0193a029302cd745ff33f3a4","/Game/GokuAFFix/Materials/M_0beed7bd822d8f39ed1399dd.M_0beed7bd822d8f39ed1399dd","/Game/GokuAFFix/Materials/M_ec7d72a0bf00e01d0b01f680.M_ec7d72a0bf00e01d0b01f680","/Game/GokuAFFix/Materials/M_86cf6d7d3e8c19eb10d14662.M_86cf6d7d3e8c19eb10d14662"}}}
extraFormAssets.GokuAFSSJ10_Damaged=extraFormAssets.GokuAFSSJ10
gokuAFHeads.GokuAFSSJ10={["ALS"]={["mesh"]="/Game/GokuAFFix/SSJ10/Head/Head_SSJ10_ALS.Head_SSJ10_ALS",["materials"]={"/Game/GokuAFFix/Materials/M_9ae879674113d0b6f35db15c.M_9ae879674113d0b6f35db15c","/Game/GokuAFFix/Materials/M_4db44ce5e02d933dc684aef7.M_4db44ce5e02d933dc684aef7","/Game/GokuAFFix/Materials/M_ef0c16fb0ba076b625c42ac9.M_ef0c16fb0ba076b625c42ac9","/Game/GokuAFFix/Materials/M_353a68eb8f010ed9b504c411.M_353a68eb8f010ed9b504c411","/Game/GokuAFFix/Materials/M_ef76450109db09059b3a7064.M_ef76450109db09059b3a7064","/Game/GokuAFFix/Materials/M_647c61ee5ce6d5ec0e381ec2.M_647c61ee5ce6d5ec0e381ec2","/Game/GokuAFFix/Materials/M_b6be957c0ec05081a8988267.M_b6be957c0ec05081a8988267","/Game/GokuAFFix/Materials/M_029b6d814b93a20767b0dbbb.M_029b6d814b93a20767b0dbbb","/Game/GokuAFFix/Materials/M_86cf6d7d3e8c19eb10d14662.M_86cf6d7d3e8c19eb10d14662"}},["Flight"]={["mesh"]="/Game/GokuAFFix/SSJ10/Head/Head_SSJ10_Flight.Head_SSJ10_Flight",["materials"]={"/Game/GokuAFFix/Materials/M_9ae879674113d0b6f35db15c.M_9ae879674113d0b6f35db15c","/Game/GokuAFFix/Materials/M_4db44ce5e02d933dc684aef7.M_4db44ce5e02d933dc684aef7","/Game/GokuAFFix/Materials/M_ef0c16fb0ba076b625c42ac9.M_ef0c16fb0ba076b625c42ac9","/Game/GokuAFFix/Materials/M_353a68eb8f010ed9b504c411.M_353a68eb8f010ed9b504c411","/Game/GokuAFFix/Materials/M_ef76450109db09059b3a7064.M_ef76450109db09059b3a7064","/Game/GokuAFFix/Materials/M_647c61ee5ce6d5ec0e381ec2.M_647c61ee5ce6d5ec0e381ec2","/Game/GokuAFFix/Materials/M_b6be957c0ec05081a8988267.M_b6be957c0ec05081a8988267","/Game/GokuAFFix/Materials/M_029b6d814b93a20767b0dbbb.M_029b6d814b93a20767b0dbbb","/Game/GokuAFFix/Materials/M_86cf6d7d3e8c19eb10d14662.M_86cf6d7d3e8c19eb10d14662"}}}
extraFormAssets.GokuAFSSJ12={["ALS"]={["mesh"]="/Game/GokuAFFix/SSJ12/Mesh/Goku_SSJ12_ALS.Goku_SSJ12_ALS",["materials"]={"/Game/GokuAFFix/Materials/M_4db44ce5e02d933dc684aef7.M_4db44ce5e02d933dc684aef7","/Game/GokuAFFix/Materials/M_1b8ce40cb98e385c4382f34f.M_1b8ce40cb98e385c4382f34f","/Game/GokuAFFix/Materials/M_4029b1386408f30776edb64b.M_4029b1386408f30776edb64b","/Game/GokuAFFix/Materials/M_1b63b96084f32d50679442d9.M_1b63b96084f32d50679442d9","/Game/GokuAFFix/Materials/M_0b39891e29881565f7ee5582.M_0b39891e29881565f7ee5582","/Game/GokuAFFix/Materials/M_0aecfdc1d19f16cd1f335b1c.M_0aecfdc1d19f16cd1f335b1c","/Game/GokuAFFix/Materials/M_58fcc6fe670c708eabf8e7ae.M_58fcc6fe670c708eabf8e7ae","/Game/GokuAFFix/Materials/M_6bd14ab8c732817a19ca362d.M_6bd14ab8c732817a19ca362d","/Game/GokuAFFix/Materials/M_9df1be5a092666cc33c937f3.M_9df1be5a092666cc33c937f3","/Game/GokuAFFix/Materials/M_1a9d4244133bb46405482f3e.M_1a9d4244133bb46405482f3e","/Game/GokuAFFix/Materials/M_edd9b034376aadd3f100c4f0.M_edd9b034376aadd3f100c4f0","/Game/GokuAFFix/Materials/M_37535750202bdf405d5bb646.M_37535750202bdf405d5bb646","/Game/GokuAFFix/Materials/M_853f3fc199ea10f5c570103b.M_853f3fc199ea10f5c570103b","/Game/GokuAFFix/Materials/M_b6be957c0ec05081a8988267.M_b6be957c0ec05081a8988267","/Game/GokuAFFix/Materials/M_952f19c6fb1b9b2d16e3b611.M_952f19c6fb1b9b2d16e3b611","/Game/GokuAFFix/Materials/M_27918ff2a0bf0cea9e50b490.M_27918ff2a0bf0cea9e50b490","/Game/GokuAFFix/Materials/M_9d4c6aea3093629515fb3c75.M_9d4c6aea3093629515fb3c75","/Game/GokuAFFix/Materials/M_029b6d814b93a20767b0dbbb.M_029b6d814b93a20767b0dbbb","/Game/GokuAFFix/Materials/M_abe77a94a4718b05b05f8dcc.M_abe77a94a4718b05b05f8dcc","/Game/GokuAFFix/Materials/M_464dcdde7fdd977306381cb2.M_464dcdde7fdd977306381cb2","/Game/GokuAFFix/Materials/M_5d7f964c04bbf11f12d7a7a1.M_5d7f964c04bbf11f12d7a7a1","/Game/GokuAFFix/Materials/M_463b5d046772fcb729cd3970.M_463b5d046772fcb729cd3970","/Game/GokuAFFix/Materials/M_e5de07158887f18ed2d54e86.M_e5de07158887f18ed2d54e86"}},["Flight"]={["mesh"]="/Game/GokuAFFix/SSJ12/Mesh/Goku_SSJ12_Flight.Goku_SSJ12_Flight",["materials"]={"/Game/GokuAFFix/Materials/M_4db44ce5e02d933dc684aef7.M_4db44ce5e02d933dc684aef7","/Game/GokuAFFix/Materials/M_1b8ce40cb98e385c4382f34f.M_1b8ce40cb98e385c4382f34f","/Game/GokuAFFix/Materials/M_4029b1386408f30776edb64b.M_4029b1386408f30776edb64b","/Game/GokuAFFix/Materials/M_1b63b96084f32d50679442d9.M_1b63b96084f32d50679442d9","/Game/GokuAFFix/Materials/M_0b39891e29881565f7ee5582.M_0b39891e29881565f7ee5582","/Game/GokuAFFix/Materials/M_0aecfdc1d19f16cd1f335b1c.M_0aecfdc1d19f16cd1f335b1c","/Game/GokuAFFix/Materials/M_58fcc6fe670c708eabf8e7ae.M_58fcc6fe670c708eabf8e7ae","/Game/GokuAFFix/Materials/M_6bd14ab8c732817a19ca362d.M_6bd14ab8c732817a19ca362d","/Game/GokuAFFix/Materials/M_9df1be5a092666cc33c937f3.M_9df1be5a092666cc33c937f3","/Game/GokuAFFix/Materials/M_1a9d4244133bb46405482f3e.M_1a9d4244133bb46405482f3e","/Game/GokuAFFix/Materials/M_edd9b034376aadd3f100c4f0.M_edd9b034376aadd3f100c4f0","/Game/GokuAFFix/Materials/M_37535750202bdf405d5bb646.M_37535750202bdf405d5bb646","/Game/GokuAFFix/Materials/M_853f3fc199ea10f5c570103b.M_853f3fc199ea10f5c570103b","/Game/GokuAFFix/Materials/M_b6be957c0ec05081a8988267.M_b6be957c0ec05081a8988267","/Game/GokuAFFix/Materials/M_952f19c6fb1b9b2d16e3b611.M_952f19c6fb1b9b2d16e3b611","/Game/GokuAFFix/Materials/M_27918ff2a0bf0cea9e50b490.M_27918ff2a0bf0cea9e50b490","/Game/GokuAFFix/Materials/M_9d4c6aea3093629515fb3c75.M_9d4c6aea3093629515fb3c75","/Game/GokuAFFix/Materials/M_029b6d814b93a20767b0dbbb.M_029b6d814b93a20767b0dbbb","/Game/GokuAFFix/Materials/M_abe77a94a4718b05b05f8dcc.M_abe77a94a4718b05b05f8dcc","/Game/GokuAFFix/Materials/M_464dcdde7fdd977306381cb2.M_464dcdde7fdd977306381cb2","/Game/GokuAFFix/Materials/M_5d7f964c04bbf11f12d7a7a1.M_5d7f964c04bbf11f12d7a7a1","/Game/GokuAFFix/Materials/M_463b5d046772fcb729cd3970.M_463b5d046772fcb729cd3970","/Game/GokuAFFix/Materials/M_e5de07158887f18ed2d54e86.M_e5de07158887f18ed2d54e86"}}}
extraFormAssets.GokuAFSSJ12_Damaged=extraFormAssets.GokuAFSSJ12
gokuAFHeads.GokuAFSSJ12={["ALS"]={["mesh"]="/Game/GokuAFFix/SSJ12/Head/Head_SSJ12_ALS.Head_SSJ12_ALS",["materials"]={"/Game/GokuAFFix/Materials/M_0b39891e29881565f7ee5582.M_0b39891e29881565f7ee5582","/Game/GokuAFFix/Materials/M_853f3fc199ea10f5c570103b.M_853f3fc199ea10f5c570103b","/Game/GokuAFFix/Materials/M_b6be957c0ec05081a8988267.M_b6be957c0ec05081a8988267","/Game/GokuAFFix/Materials/M_952f19c6fb1b9b2d16e3b611.M_952f19c6fb1b9b2d16e3b611","/Game/GokuAFFix/Materials/M_27918ff2a0bf0cea9e50b490.M_27918ff2a0bf0cea9e50b490","/Game/GokuAFFix/Materials/M_4db44ce5e02d933dc684aef7.M_4db44ce5e02d933dc684aef7","/Game/GokuAFFix/Materials/M_9d4c6aea3093629515fb3c75.M_9d4c6aea3093629515fb3c75","/Game/GokuAFFix/Materials/M_029b6d814b93a20767b0dbbb.M_029b6d814b93a20767b0dbbb","/Game/GokuAFFix/Materials/M_abe77a94a4718b05b05f8dcc.M_abe77a94a4718b05b05f8dcc","/Game/GokuAFFix/Materials/M_e5de07158887f18ed2d54e86.M_e5de07158887f18ed2d54e86","/Game/GokuAFFix/Materials/M_5d7f964c04bbf11f12d7a7a1.M_5d7f964c04bbf11f12d7a7a1"}},["Flight"]={["mesh"]="/Game/GokuAFFix/SSJ12/Head/Head_SSJ12_Flight.Head_SSJ12_Flight",["materials"]={"/Game/GokuAFFix/Materials/M_0b39891e29881565f7ee5582.M_0b39891e29881565f7ee5582","/Game/GokuAFFix/Materials/M_853f3fc199ea10f5c570103b.M_853f3fc199ea10f5c570103b","/Game/GokuAFFix/Materials/M_b6be957c0ec05081a8988267.M_b6be957c0ec05081a8988267","/Game/GokuAFFix/Materials/M_952f19c6fb1b9b2d16e3b611.M_952f19c6fb1b9b2d16e3b611","/Game/GokuAFFix/Materials/M_27918ff2a0bf0cea9e50b490.M_27918ff2a0bf0cea9e50b490","/Game/GokuAFFix/Materials/M_4db44ce5e02d933dc684aef7.M_4db44ce5e02d933dc684aef7","/Game/GokuAFFix/Materials/M_9d4c6aea3093629515fb3c75.M_9d4c6aea3093629515fb3c75","/Game/GokuAFFix/Materials/M_029b6d814b93a20767b0dbbb.M_029b6d814b93a20767b0dbbb","/Game/GokuAFFix/Materials/M_abe77a94a4718b05b05f8dcc.M_abe77a94a4718b05b05f8dcc","/Game/GokuAFFix/Materials/M_e5de07158887f18ed2d54e86.M_e5de07158887f18ed2d54e86","/Game/GokuAFFix/Materials/M_5d7f964c04bbf11f12d7a7a1.M_5d7f964c04bbf11f12d7a7a1"}}}
local hiddenPartPatterns={} -- Claude 2026-10-29: old SSJ7 Hell mesh replaced by Goku SSJ7; its scythe/lens patterns no longer apply
-- Claude 2026-10-30 (user 08:19 'sirtinda hep kilic var'): TRUNKS_NO_BACK_SWORD hide the native sword/sheath (SWD) sections of every Trunks model.
for _,name in ipairs({'VegetaTrunksBase','VegetaTrunksSSJ','VegetaTrunksSSJ2','VegetaTrunksRage','VegetaTrunksGod','VegetaTrunksBlue','VegetaTrunksSSBE','VegetaTrunksBeast','VegetaTrunksLSS','VegetaTrunksAFSSJ3','VegetaTrunksAFSSJ4','VegetaTrunksAFSSJ5','VegetaTrunksAFSSJ6'})do hiddenPartPatterns[name]={'M_0c6208556bc484b26e51cfd1','M_247bb2253d69f1de110af8bf','M_4000dadc2fa0754635cf3b26','M_4ececf5021b3aeddb00beaac','M_640d92112aaa900a31548986','M_91b6f82a07898047361ca11c','M_f6aa060d1d6299b62676f704','M_f9035414d74a1f9ef48dc983'};hiddenPartPatterns[name..'_Damaged']=hiddenPartPatterns[name]end
local function applyHiddenParts(c,form,materials)
    local lods=4
    pcall(function()local n=c:GetNumLODs();if n and n>0 then lods=n end end)
    for lod=0,lods-1 do pcall(function()c:ShowAllMaterialSections(lod)end) end
    local patterns=hiddenPartPatterns[form];if not patterns then return end
    local hidden=0
    for index,material in ipairs(materials) do
        local name=valid(material) and material:GetFullName() or ''
        for _,pattern in ipairs(patterns) do
            if name:find(pattern,1,true) then
                for lod=0,lods-1 do c:ShowMaterialSection(index-1,index-1,false,lod) end
                hidden=hidden+1;break
            end
        end
    end
    log('HIDDEN_PARTS '..form..' sections='..hidden..' lods='..lods)
end
-- Claude 2026-10-23 (user 10:22 'sadece govdeyi degistir, kostumlere de uysun'): muscular GokuMid body. Every non-Base form uses the
-- /Game/GokuMidBody copy of its mesh (same skeleton/materials, body + clothes moved by the muscle field) when pack GokuMidBody_P is loaded.
local midBody={ready=false,map={},skip={Base=true,BlackBase=true,SSG=true,BlackGod=true,SSJ4=true,BlackSSJ4=true,BlackSSJ4LB=true}} -- v2 (user 13:43): SSG / Black God keep the Base body; v3 (user 18:25 'ssj4 govde modullerini elleme'): SSJ4 bodies untouched
-- v3 (user 18:25 faces stick in costumes / Black faces dead): GokuFace_P copies carry the DBSZ face morphs - face = face only (every form), muscle = muscular + face
midBody.face={};midBody.faceMuscle={};midBody.slots={}
do local baseFormAssets=formAssets
    formAssets=function(form,flightSkeleton)
        local mesh,materials=baseFormAssets(form,flightSkeleton)
        if valid(mesh) then
            local key=(mesh:GetFullName():match('^%S+%s+(.+)$')) or ''
            local alt=midBody.ready and not midBody.skip[form] and (midBody.faceMuscle[key] or midBody.map[key]) or nil
            if not valid(alt) then alt=midBody.face[key] end
            if valid(alt) then
                mesh=alt
                -- v5: a face copy whose material slots differ (Blender dropped an unused slot) re-indexes the form's material list
                local map=midBody.slots[alt:GetFullName()]
                if map and materials then local m={};for i,o in ipairs(map) do if type(o)=='string' then local okA,a=pcall(asset,o);m[i]=okA and a or nil else m[i]=materials[o] end end;materials=m end -- Claude 1663 SSJ3F: a slot-map entry may be an explicit material path
            end
        end
        do local okA,AB=pcall(require,'goku_altbody');if okA and type(AB)=='table'and AB.pick then local okP,am,sl=pcall(AB.pick,form,flightSkeleton,wardrobeAPI and wardrobeAPI.selected());if okP and am then mesh=am;if sl then local m={};for i,o in ipairs(sl) do if type(o)=='string' then local okM,a=pcall(asset,o);m[i]=okM and a or nil else m[i]=materials and materials[o] end end;materials=m end end end end -- Claude 2026-11-20 job 1822 GOKU_ALTBODY: ALTERNATIF body (SSJ + Original costume only, goku_altbody.lua)
        if clothing then mesh=clothing.mesh(mesh) end
        return mesh,materials
    end
end
local function applyForm(active,form)
    if clothing and active and valid(active.component) then pcall(clothing.update,active.component,active.actor) end
    if wardrobeBody then if Broly.custom(form)then wardrobeBody.stop(true)else wardrobeBody.update(active)end end
    local started=os.clock()
    log('FORM_APPLY begin '..tostring(active.form)..' -> '..form)
    local mesh,materials=formAssets(form,active.flightSkeleton)
    do local okT,TP=pcall(require,'goku_tail_phys');if okT and type(TP)=='table'and TP.bodyFor then local okB,alt=pcall(TP.bodyFor,form,active,mesh);if okB and alt then mesh=alt end end end -- Claude 2026-11-12 job 1440b TAIL_PHYS: Original SSJ4 body without the static tail while the physics tail is on
    local loaded=os.clock()
    assert(mesh:GetSkeleton():GetFullName()==active.animationSkeletonName,'Form skeleton mismatch')
    local c=active.component;local previous=c:GetPropertyValue('SkeletalMesh');local old={}
    local count=math.max(c:GetNumMaterials(),#materials,active.materialCount)
    for index=0,count-1 do old[index]=c:GetMaterial(index) end
    local oldClass=c:GetAnimClass()
    local meshChanged=not valid(previous) or previous:GetFullName()~=mesh:GetFullName()
    local meshDone,materialsDone
    local materialWrites=0
    local ok,why=pcall(function()
        log('FORM_APPLY mesh '..form)
        if meshChanged then if clothing then clothing.prepare(c,mesh) end;c:SetSkeletalMesh(mesh,true);if clothing then clothing.reset(c) end end
        meshDone=os.clock()
        log('FORM_APPLY materials '..form)
        for index=0,count-1 do
            local before,after=old[index],materials[index+1]
            local same=(not valid(before) and not valid(after)) or (valid(before) and valid(after) and before:GetFullName()==after:GetFullName())
            if not same then c:SetMaterial(index,after);materialWrites=materialWrites+1 end
        end
        materialsDone=os.clock()
        log('FORM_APPLY animation-check '..form)
        assert(c:GetAnimClass():GetFullName()==oldClass:GetFullName(),'Native animation class changed')
    end)
    if not ok then
        c:SetSkeletalMesh(previous,true)
        for index=0,count-1 do c:SetMaterial(index,old[index]) end
        c:SetAnimClass(oldClass);error(why)
    end
    local hiddenOK,hiddenWhy=pcall(applyHiddenParts,c,form,materials)
    if not hiddenOK then log('HIDDEN_PARTS '..form..': '..tostring(hiddenWhy)) end
    Broly.offset(active,form)
    active.form=form;active.damaged=damagedFor(form);active.missingForm=nil;active.materialCount=math.max(active.materialCount,count)
    do local okA,AB=pcall(require,'goku_altbody');active.altBody=(okA and type(AB)=='table'and AB.key and AB.key(form,active.flightSkeleton,wardrobeAPI and wardrobeAPI.selected()))or'normal';active.altBodyTry=nil end -- Claude 2026-11-20 job 1822 GOKU_ALTBODY: body the form was applied with
    if clothing and active and valid(active.component) then pcall(clothing.update,active.component,active.actor) end
    if wardrobeBody and midBody.ready and not Broly.custom(form)then pcall(wardrobeBody.update,active) end -- Claude 2026-10-23: costume body follows Base / muscular
    log(string.format('FORM_TIMING %s asset_cpu_ms=%.2f mesh_cpu_ms=%.2f material_cpu_ms=%.2f total_cpu_ms=%.2f mesh_changed=%s material_writes=%d',form,(loaded-started)*1000,(meshDone-loaded)*1000,(materialsDone-meshDone)*1000,(os.clock()-started)*1000,tostring(meshChanged),materialWrites))
    log('Appearance form: '..form)
    pcall(gokuFastStart.remember,form,log) -- job 1040: next start preloads this hero only
end

require('goku_photo_forms').visual(function()return state end,formAssets,applyHiddenParts,log)
local transformClips={["SSJ"]={["ALS"]={["intro"]="/Game/GokuForms/Animations/ALS/A_0000_41_A_STD_g001_FMC1_1IN.A_0000_41_A_STD_g001_FMC1_1IN",["introSeconds"]=3.5,["release"]="/Game/GokuForms/Animations/ALS/A_0000_41_A_STD_g001_FMC1_LPOT.A_0000_41_A_STD_g001_FMC1_LPOT",["releaseSeconds"]=1.0},["Flight"]={["intro"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_1IN.A_0001_42_A_STD_g001_FMC1_1IN",["introSeconds"]=2.0,["release"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_3OT.A_0001_42_A_STD_g001_FMC1_3OT",["releaseSeconds"]=2.4000000953674316}},["SSJ2"]={["ALS"]={["intro"]="/Game/GokuForms/Animations/ALS/A_0000_41_A_STD_g001_FMC1_1IN.A_0000_41_A_STD_g001_FMC1_1IN",["introSeconds"]=3.5,["release"]="/Game/GokuForms/Animations/ALS/A_0000_22_A_STD_g001_FMC1_3OT.A_0000_22_A_STD_g001_FMC1_3OT",["releaseSeconds"]=0.8333333134651184},["Flight"]={["intro"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_1IN.A_0001_42_A_STD_g001_FMC1_1IN",["introSeconds"]=2.0,["release"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_3OT.A_0001_42_A_STD_g001_FMC1_3OT",["releaseSeconds"]=2.4000000953674316}},["SSJ3"]={["ALS"]={["intro"]="/Game/GokuForms/Animations/ALS/A_0000_41_A_STD_g001_FMC1_1IN.A_0000_41_A_STD_g001_FMC1_1IN",["introSeconds"]=3.5,["release"]="/Game/GokuForms/Animations/ALS/A_0000_23_A_STD_g001_FMC1_3OT.A_0000_23_A_STD_g001_FMC1_3OT",["releaseSeconds"]=3.0833332538604736},["Flight"]={["intro"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_1IN.A_0001_42_A_STD_g001_FMC1_1IN",["introSeconds"]=2.0,["release"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_3OT.A_0001_42_A_STD_g001_FMC1_3OT",["releaseSeconds"]=2.4000000953674316}},["SSJ4"]={["ALS"]={["intro"]="/Game/GokuForms/Animations/ALS/A_0000_41_A_STD_g001_FMC1_1IN.A_0000_41_A_STD_g001_FMC1_1IN",["introSeconds"]=3.5,["release"]="/Game/GokuForms/Animations/ALS/A_0000_33_A_STD_g001_FMC1_3OT.A_0000_33_A_STD_g001_FMC1_3OT",["releaseSeconds"]=2.566666603088379},["Flight"]={["intro"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_1IN.A_0001_42_A_STD_g001_FMC1_1IN",["introSeconds"]=2.0,["release"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_3OT.A_0001_42_A_STD_g001_FMC1_3OT",["releaseSeconds"]=2.4000000953674316}},["SSG"]={["ALS"]={["intro"]="/Game/GokuForms/Animations/ALS/A_0001_42_A_STD_g001_FMC1_1IN.A_0001_42_A_STD_g001_FMC1_1IN",["introSeconds"]=2.0,["release"]="/Game/GokuForms/Animations/ALS/A_0001_42_A_STD_g001_FMC1_3OT.A_0001_42_A_STD_g001_FMC1_3OT",["releaseSeconds"]=2.4000000953674316},["Flight"]={["intro"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_1IN.A_0001_42_A_STD_g001_FMC1_1IN",["introSeconds"]=2.0,["release"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_3OT.A_0001_42_A_STD_g001_FMC1_3OT",["releaseSeconds"]=2.4000000953674316}},["SSB"]={["ALS"]={["intro"]="/Game/GokuForms/Animations/ALS/A_0000_41_A_STD_g001_FMC1_1IN.A_0000_41_A_STD_g001_FMC1_1IN",["introSeconds"]=3.5,["release"]="/Game/GokuForms/Animations/ALS/A_0000_43_A_STD_g001_FMC1_3OT.A_0000_43_A_STD_g001_FMC1_3OT",["releaseSeconds"]=3.6666667461395264},["Flight"]={["intro"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_1IN.A_0001_42_A_STD_g001_FMC1_1IN",["introSeconds"]=2.0,["release"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_3OT.A_0001_42_A_STD_g001_FMC1_3OT",["releaseSeconds"]=2.4000000953674316}},["UI"]={["ALS"]={["intro"]="/Game/GokuForms/Animations/ALS/A_0000_50_A_STD_g001_FMC1_1IN.A_0000_50_A_STD_g001_FMC1_1IN",["introSeconds"]=1.7333333492279053,["release"]="/Game/GokuForms/Animations/ALS/A_0000_50_A_STD_g001_FMC1_LPOT.A_0000_50_A_STD_g001_FMC1_LPOT",["releaseSeconds"]=0.3333333432674408},["Flight"]={["intro"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_1IN.A_0001_42_A_STD_g001_FMC1_1IN",["introSeconds"]=2.0,["release"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_3OT.A_0001_42_A_STD_g001_FMC1_3OT",["releaseSeconds"]=2.4000000953674316}},["MUI"]={["ALS"]={["intro"]="/Game/GokuForms/Animations/ALS/A_0000_41_A_STD_g001_FMC1_1IN.A_0000_41_A_STD_g001_FMC1_1IN",["introSeconds"]=3.5,["release"]="/Game/GokuForms/Animations/ALS/A_0000_51_A_STD_g001_FMC1_3OT.A_0000_51_A_STD_g001_FMC1_3OT",["releaseSeconds"]=3.066666603088379},["Flight"]={["intro"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_1IN.A_0001_42_A_STD_g001_FMC1_1IN",["introSeconds"]=2.0,["release"]="/Game/GokuForms/Animations/Flight/A_0001_42_A_STD_g001_FMC1_3OT.A_0001_42_A_STD_g001_FMC1_3OT",["releaseSeconds"]=2.4000000953674316}}}
local BrolyCinematics=require('goku_broly_cinematics')
local VegetaCinematics=require('goku_vegeta_cinematics')
for _,row in ipairs(Vegeta.forms)do transformClips[row.name]={ALS=VegetaCinematics.forForm(row.name,'ALS'),Flight=VegetaCinematics.forForm(row.name,'Flight')}end
for _,row in ipairs(Broly.forms)do transformClips[row.name]={ALS=BrolyCinematics.forForm(row.name,'ALS'),Flight=BrolyCinematics.forForm(row.name,'Flight')}end

-- Claude 2026-10-23 (user 09:26): gokuss3 mod SSJ3 transformation (Downloads/gokuss3-jp_bcaec, retargeted to ALS + Flight, pack GokuSSJ3Cine_P).
-- Every SSJ3 form (SSJ3, BlackSSJ3) now arrives with the mod's SS3/actFRMC3 (ground and flight alike) and its camera; straight from
-- Base / BlackBase the whole mod transformation (35 s, its cam-skiiL3 camera) plays as the intro. Missing pack -> old clips.
local ss3Cine={ready=false,A='/Game/GokuSSJ3Cine/Animations/',introSeconds=35.3,releaseSeconds=4.7166667,forms={SSJ3=true,BlackSSJ3=true}}
function ss3Cine.clips(desired,from,kind)
    if not ss3Cine.ready or not ss3Cine.forms[desired] then return nil end
    local A=ss3Cine.A..kind..'/'
    local old=transformClips[desired] and transformClips[desired][kind]
    local direct=(from=='Base' or from=='BlackBase')
    if not direct and not old then return nil end
    return {intro=direct and A..'SS3MOD_Base2SSJ3_Body.SS3MOD_Base2SSJ3_Body' or old.intro,
        introSeconds=direct and ss3Cine.introSeconds or old.introSeconds,
        release=A..'SS3MOD_SSJ3_Arrival.SS3MOD_SSJ3_Arrival',releaseSeconds=ss3Cine.releaseSeconds,
        camIntro=direct and 'SS3MOD_FRMC1' or nil,camRelease='SS3MOD_FRMC3',keep=direct}
end
-- v7 (user 19:57 'videodaki gibi, her sey yerinde'): the mod's own scene audio - Untitled-2 (46 s, started by the Base->SSJ3 clip's
-- notify at 0 s) and ss3-jp (5.6 s, started by the SSJ3 arrival montage); our voice module stays quiet meanwhile.
ss3Cine.audio={}
function ss3Cine.play(active,key,quiet)
    local snd=ss3Cine.audio[key];if not valid(snd) then return nil end
    local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
    local c;pcall(function()c=gs:SpawnSound2D(active.actor,snd,1.0,1.0,0.0,nil,false,true)end)
    pcall(function()local v=require('goku_voice');v.quietUntil=math.max(v.quietUntil or 0,os.clock()+quiet)end)
    log('SS3CINE audio '..key..' '..tostring(valid(c)));return c
end
-- v8 (user 20:26 video): what the mod's scene shows - Goku is already SSJ from 0.3 s, the SSJ3 hair is there from 23.35 s (the scene's
-- wewww/WQEFE visibility switch), and the background turns flat yellow 11.3-26.3 s, black 26.3-30.8 s, yellow 31.3-34.9 s
-- (BP_SSMapBackGroundActor); the backdrop is a big unlit sphere (GokuSSJ3Audio_P) around Goku with the camera inside it.
ss3Cine.BACK={{11.3,26.3,{R=1.6,G=1.5,B=.85,A=1}},{26.3,30.8,{R=0,G=0,B=0,A=1}},{31.3,34.9,{R=1.6,G=1.5,B=.85,A=1}}}
function ss3Cine.backdrop(active,t,pos)
    local want;for _,b in ipairs(ss3Cine.BACK) do if pos>=b[1] and pos<b[2] then want=b[3] end end
    local b=t.ss3Back
    if not want then if b and valid(b.actor) and not b.hidden then pcall(function()b.actor:SetActorHiddenInGame(true)end);b.hidden=true end;return end
    if not b then
        if not valid(ss3Cine.backMesh) then return end
        b={};t.ss3Back=b
        pcall(function()
            local loc=active.component:K2_GetComponentLocation()
            local a=active.actor:GetWorld():SpawnActor(StaticFindObject('/Script/Engine.StaticMeshActor'),loc,{Pitch=0,Yaw=0,Roll=0})
            a:SetActorEnableCollision(false);a:SetActorScale3D({X=60,Y=60,Z=60})
            local c=a:GetPropertyValue('StaticMeshComponent');c:SetMobility(2);c:SetStaticMesh(ss3Cine.backMesh);c:SetCollisionEnabled(0);c:SetCastShadow(false)
            b.actor=a;b.mid=c:CreateDynamicMaterialInstance(0,ss3Cine.backMat,FName('None'))
        end)
        log('SS3CINE backdrop '..tostring(valid(b.actor)))
    end
    if not valid(b.actor) then return end
    if b.color~=want then b.color=want;pcall(function()b.mid:SetVectorParameterValue(FName('Color'),want)end) end
    if b.hidden~=false then pcall(function()b.actor:SetActorHiddenInGame(false)end);b.hidden=false end
    pcall(function()b.actor:K2_SetActorLocation(active.component:K2_GetComponentLocation(),false,{},true)end)
end
-- v9 (user 20:41): the face reacts like the mod's scene (goku_face script: grit 0-7.5 s, angry close-up stare 7.5-10.5 s, the scream from
-- 10.5 s on) and the game's own lightning effects stand in for the mod's: ground strike 0.5 s (NS_Thunder), body lightning 13-35 s
-- (LightningAura on the aura proxy body), the big lightning of the black part 26.3-30.8 s (NS_Lightning_Aura), thunderclaps at the
-- 31.3 s burst (THUNDERCLAP) and at the SSJ3 arrival (KODTHUNDER).
ss3Cine.FACE={{0,7.5,'Anger1Clench1',1},{7.5,10.5,'Anger2Clench3',.9},{10.5,12,'Anger2Shout3',1,false,.7},{12,31.3,'Anger3Shout3',1,false,1},{31.3,36,'Anger3Clench3',1}}
ss3Cine.FACE_REL={{0,1.2,'Anger3Shout3',1,false,.8},{1.2,6,'Anger1Normal1',.8}}
ss3Cine.NS={thunder='/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Thunder.NS_Thunder',body='/Game/AuraVFX/Niagara/SkeletalMesh/LightningAura-02',
    big='/Game/Lightning_Atack_VFX/Niagara/NS_Lightning_Aura.NS_Lightning_Aura',spark='/Game/ImpactParticlesVol1/VFX/NS_ElectricitySpark.NS_ElectricitySpark',clap='/Game/ExplosionEffect/Niagara/THUNDERCLAP.THUNDERCLAP',kod='/Game/ExplosionEffect/Niagara/KODTHUNDER.KODTHUNDER'}
function ss3Cine.fx(active,key,z,scale)
    local sys;pcall(function()sys=asset(ss3Cine.NS[key])end);if not valid(sys) then return nil end
    local nl=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary');local c
    pcall(function()c=nl:SpawnSystemAttached(sys,active.component,FName('None'),{X=0,Y=0,Z=z},{Pitch=0,Yaw=0,Roll=0},0,true,true,0,false)end)
    if valid(c) then
        pcall(function()c:SetRelativeScale3D({X=scale,Y=scale,Z=scale})end)
        local gold={R=4,G=3.2,B=.8,A=1}
        for _,n in ipairs({'User.Color','Color','User.ColorEnergy','ColorEnergy'}) do pcall(function()c:SetVariableLinearColor(FName(n),gold)end) end
        for _,n in ipairs({'User.EffectSize','EffectSize','User.Scale','Scale'}) do pcall(function()c:SetVariableFloat(FName(n),scale)end) end
    end
    log('SS3CINE fx '..key..' '..tostring(valid(c)));return c
end
-- v10 (user 20:59 'elektrikli aura cok yogun, etrafa daha fazla yildirim carpmasi gerek'): no body LightningAura any more - small
-- electric spark bursts on the body instead, and lightning strikes all around Goku (NS_Thunder, 2.5-7 m away, faster in the black part).
function ss3Cine.fxAt(active,key,loc,scale)
    local sys;pcall(function()sys=asset(ss3Cine.NS[key])end);if not valid(sys) then return nil end
    local nl=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary');local c
    pcall(function()c=nl:SpawnSystemAtLocation(active.actor,sys,loc,{Pitch=0,Yaw=math.random()*360,Roll=0},{X=scale,Y=scale,Z=scale},true,true,0,false)end)
    if valid(c) then
        local gold={R=4,G=3.2,B=.8,A=1}
        for _,n in ipairs({'User.ColorEnergy','ColorEnergy','User.Color','Color'}) do pcall(function()c:SetVariableLinearColor(FName(n),gold)end) end
        for _,n in ipairs({'User.Scale','Scale','User.EffectSize'}) do pcall(function()c:SetVariableFloat(FName(n),scale)end) end
    end
    return c
end
function ss3Cine.strikes(active,t,pos)
    if pos<.5 or pos>35.3 or pos<(t.nextStrike or 0) then return end
    local black=pos>=26.3 and pos<30.8
    t.nextStrike=pos+(black and .25 or (.55+math.random()*.6))
    local l;pcall(function()local v=active.component:K2_GetComponentLocation();l={X=v.X,Y=v.Y,Z=v.Z}end);if not l then return end
    local a=math.random()*math.pi*2;local r=250+math.random()*450
    ss3Cine.fxAt(active,'thunder',{X=l.X+math.cos(a)*r,Y=l.Y+math.sin(a)*r,Z=l.Z},1.2+math.random()*.8)
    if pos>=13 and pos<35 and pos>=(t.nextSpark or 0) then
        t.nextSpark=pos+.8+math.random()*.6
        ss3Cine.fxAt(active,'spark',{X=l.X+(math.random()-.5)*60,Y=l.Y+(math.random()-.5)*60,Z=l.Z+60+math.random()*110},.5)
    end
end
function ss3Cine.owns(t)
    return t and ss3Cine.forms[t.form]==true and t.camIntro=='SS3MOD_FRMC1'and t.camRelease=='SS3MOD_FRMC3'
end
function ss3Cine.step(active,t)
    if not ss3Cine.owns(t)then return end
    local pos=TransformClock(active.actor)-t.start
    if not t.fxThunder and pos>=.5 then t.fxThunder=true;ss3Cine.fx(active,'thunder',0,1.5) end
    pcall(ss3Cine.strikes,active,t,pos)
    if pos>=26.3 and pos<30.8 and not t.fxBig then t.fxBig=ss3Cine.fx(active,'big',100,1.4) or false end
    if pos>=30.8 and t.fxBig then pcall(function()t.fxBig:Deactivate()end);t.fxBig=nil;t.fxBigDone=true end
    if not t.fxClap and pos>=31.3 then t.fxClap=true;ss3Cine.fx(active,'clap',90,1.2) end
    if not t.ssjDone and pos>=.3 then t.ssjDone=true;pcall(applyForm,active,t.form:find('^Black') and 'BlackSSJ' or 'SSJ') end
    if not t.ss3Done and pos>=23.35 then t.ss3Done=true;pcall(applyForm,active,t.form) end
    pcall(ss3Cine.backdrop,active,t,pos)
end
function ss3Cine.stop(t)
    pcall(function()require('goku_face').stopScript()end)
    if t and valid(t.fxBig) then pcall(function()t.fxBig:Deactivate()end) end
    if t and t.ss3Back and valid(t.ss3Back.actor) then pcall(function()t.ss3Back.actor:K2_DestroyActor()end) end
    for _,k in ipairs({'ss3Audio','ss3Voice'}) do local c=t and t[k];if valid(c) then pcall(function()c:Stop()end) end end
    pcall(function()require('goku_voice').quietUntil=0 end)
end
-- v11 (user 21:51 'DBSZ Goku (Mid) super saiyan donusumu + kamerasi bizim SSJ ile yer degistirsin, goku black'i elleme, bu videodaki
-- sesi kullan'): every Goku -> SSJ change plays the Goku (Mid) DBSZ transformation (GokuMidSSJ_P): GMSSJ_Intro = FMC1_1IN + 12x FMC1_2LP +
-- FMC1_LPOT (8.48 s, camera GMSSJ_FRMC1), mesh change, GMSSJ_Arrival = A_0000_11 FMC1_3OT (camera 0000_11_actFRMC3), with the anime's
-- transformation scream (user's video 1:59.8-2:11.2) and a face script; input locked like the SSJ3 scene. Goku Black untouched.
local gmSSJ={ready=false,A='/Game/GokuMidSSJ/Animations/',introSeconds=8.0833,releaseSeconds=2.3333,audioStart=.4} -- v12: the built clip is 8.08 s; the audio starts .4 s in so the gold-hair moment still meets the mesh change
function gmSSJ.clips(desired,from,kind)
    if not gmSSJ.ready or desired~='SSJ' then return nil end
    local A=gmSSJ.A..kind..'/'
    return {intro=A..'GMSSJ_Intro.GMSSJ_Intro',introSeconds=gmSSJ.introSeconds,release=A..'GMSSJ_Arrival.GMSSJ_Arrival',releaseSeconds=gmSSJ.releaseSeconds,
        camIntro='GMSSJ_FRMC1',camRelease='0000_11_actFRMC3',keep=true,gm=true}
end
-- v13 (user 22:16 'ssj ye donustugunde animasyon bitene kadar dislerini siktigi agiz animasyonuna gecsin'): clenched teeth the whole scene
gmSSJ.FACE={{0,3.2,'Anger2Clench3',1},{3.2,9,'Anger3Clench3',1}}
gmSSJ.FACE_REL={{0,3,'Anger3Clench3',1}}
-- Engine 5.0 reflected APIs verified against installed engine headers.
-- Poll game time; no blocking wait, input interception or delayed pawn callback.
local function setTransformLock(value)
    if valid(runtimeLibrary) then runtimeLibrary:SetPropertyValue('bIsFullyLoaded',value) end
end
stopTransform=function(active)
    pcall(function()require('goku_face').finishTransform()end)
    TransformImmunity.release(active)
    local t=active.transition
    active.transition=nil
    setTransformLock(false)
    if t then ss3Cine.stop(t) end
    if t and t.ssj4cine then pcall(function()require('goku_ssj4_cine').abort(active,t,'stopTransform',false)end) end -- CLAUDE 2750 SSJ4_CINE: teardown, no form applied
    if t and valid(t.instance) and valid(t.montage) then
        pcall(function() t.instance:Montage_Stop(0.12,t.montage) end)
    end
end
local function playTransform(active,path)
    local animation=asset(path)
    local instance=active.component:GetAnimInstance()
    assert(valid(instance),'Native AnimInstance not ready')
    local slot=(active.flying or active.flightSkeleton) and 'Interaction' or 'FullBody'
    local montage=instance:PlaySlotAnimationAsDynamicMontage(animation,FName(slot),0.12,0.18,1.0,1,-1.0,0.0)
    assert(valid(montage),'Native animation slot did not accept transformation')
    return instance,montage
end
local function changeForm(active)
    if Broly.custom(active.form)and active.brolyCostume~=((Vegeta.is(active.form)and Vegeta.costumeKey)and Vegeta.costumeKey(active.form,Broly.effectiveCostume(active.form))or Broly.effectiveCostume(active.form))then applyForm(active,active.form)end -- job 1332: Caulifla body setting live
    if wardrobeBody and not Broly.custom(active.form)then
        wardrobeBody.update(active)
        local selected=(function()local okA,AB=pcall(require,'goku_altbody');if okA and type(AB)=='table'and AB.costume then return AB.costume(wardrobeAPI,active.form,active.flightSkeleton)end;return wardrobeAPI.selected()end)() -- job 1899 GOKU_ALTBODY_F2
        if active.costume~=selected then applyForm(active,active.form);active.costume=selected end
    end
    do local okA,AB=pcall(require,'goku_altbody');if okA and type(AB)=='table'and AB.key and not Broly.custom(active.form)then local k=AB.key(active.form,active.flightSkeleton,wardrobeAPI and wardrobeAPI.selected(),(not active.transition)and active.actor or nil);if k~=(active.altBody or'normal')and active.altBodyTry~=k then active.altBodyTry=k;applyForm(active,active.form)end end end -- Claude 2026-11-20 job 1822 GOKU_ALTBODY: Goku vucut setting applies live (like the Caulifla body), one try per value; job 2120 ALTBODY_HP: + the player actor (HP costume level, not during a transformation)
    do local B=bdOrig();if B and B.tick and not active.transition and not Broly.custom(active.form)then pcall(B.tick,active.actor)end end -- job 2472: HP -> original costume tear
    local desired=selectedForm(active.actor,active.flying)
    if not desired then return end
    local t=active.transition
    if t then
        if t.ssj4cine then local okC,C=pcall(require,'goku_ssj4_cine');if not(okC and type(C)=='table'and C.active and C.active())then active.transition=nil;setTransformLock(false);TransformImmunity.release(active) end;return end -- CLAUDE 2750 SSJ4_CINE: the scene module runs it on its own 16 ms loop
        TransformImmunity.ensure(active)
        if TransformClock(active.actor)<t.finish then
            -- Claude 2026-10-29 (user 11:06): Full Power SSJ Broly keeps the clenched-fists / chest-out part of its release
            -- (BrolyFullPowerIntro 3.0-5.5 s, slow ping-pong) for as long as the Full Power scream still plays, then finishes.
            if t.phase=='release' and t.fpHold then pcall(function()
                local h=t.fpHold;local inst,mon=t.instance,t.montage
                if not(valid(inst)and valid(mon)and inst:Montage_IsPlaying(mon))then t.fpHold=nil;t.finish=TransformClock(active.actor)+.2;return end
                local pos=inst:Montage_GetPosition(mon)
                if os.clock()>=h.untilT then
                    -- v2 (user 11:32 'cigliktan sonra 1-2 sn daha pozu devam ettiriyor'): at the scream's end jump straight to the
                    -- end of the clenched part (h.hi) instead of replaying the rest of it from wherever the ping-pong was.
                    if pos<h.hi then pcall(function()inst:Montage_SetPosition(mon,h.hi)end);pos=h.hi end
                    inst:Montage_SetPlayRate(mon,1);t.fpHold=nil;t.finish=TransformClock(active.actor)+math.max(.2,t.releaseSeconds-pos)+.18
                    log('BROLY_FP hold released, resumed at '..string.format('%.2f',pos)..' s');return
                end
                if pos>=h.hi and h.rate>0 then h.rate=-.55;inst:Montage_SetPlayRate(mon,h.rate)
                elseif pos<=h.lo and h.rate<0 then h.rate=.55;inst:Montage_SetPlayRate(mon,h.rate)end
            end)end
            -- Claude 2026-10-23 v2 (user 13:43 'sekans bozuk'): the 35 s gokuss3 intro was cut by attack/block/flight montages;
            -- while it runs it is re-asserted at its own position whenever another montage replaced it.
            if t.keep and t.phase~='release' and not t.gm and ss3Cine.owns(t)then pcall(ss3Cine.step,active,t) end
            if t.keep and t.phase~='release' and os.clock()>=(t.keepAt or 0) then
                t.keepAt=os.clock()+.25
                pcall(function()
                    if valid(t.instance) and valid(t.montage) and t.instance:Montage_IsPlaying(t.montage) then return end
                    local pos=TransformClock(active.actor)-t.start
                    local inst,mon=playTransform(active,t.introPath);t.instance=inst;t.montage=mon
                    pcall(function()inst:Montage_SetPosition(mon,pos)end)
                    t.reasserted=(t.reasserted or 0)+1;if t.reasserted<=10 then log('SS3CINE intro re-asserted at '..string.format('%.1f',pos)..' s')end
                end)
            end
            return
        end
        if t.phase=='release' then active.transition=nil;TransformImmunity.release(active);pcall(function()require('goku_face').finishTransform()end);setTransformLock(false);return end
        applyForm(active,t.form)
        local ok,why=pcall(function()
            local instance,montage=playTransform(active,t.release)
            t.phase='release';t.instance=instance;t.montage=montage
            if t.gm then pcall(function()require('goku_face').playScript(gmSSJ.FACE_REL,gmSSJ.releaseSeconds+.5)end) end
            if t.camRelease=='SS3MOD_FRMC3' then t.ss3Voice=ss3Cine.play(active,'arrival',6)
                pcall(function()require('goku_face').playScript(ss3Cine.FACE_REL,ss3Cine.releaseSeconds+.5)end)
                if t.keep then ss3Cine.fx(active,'kod',90,1.4);pcall(function()require('goku_omen_aura').dropExtra(active,'ss3Lightning')end) end
            end
            if t.ss3Back and valid(t.ss3Back.actor) then pcall(function()t.ss3Back.actor:K2_DestroyActor()end);t.ss3Back=nil end
            t.finish=TransformClock(active.actor)+t.releaseSeconds+0.18
            if t.camRelease=='0555_00_actAPL00' then
                local d;pcall(function()local snd=StaticFindObject(require('goku_broly_user_media').path('BSC_FullPowerScream'));d=snd and snd:IsValid()and snd:GetPropertyValue('Duration')end)
                if type(d)=='number'and d>3.2 then t.fpHold={untilT=os.clock()+math.max(3.2,d-.35),lo=3.0,hi=5.5,rate=1};t.finish=TransformClock(active.actor)+d+t.releaseSeconds;log('BROLY_FP hold for scream '..string.format('%.2f',d)..' s')end
                pcall(function()require('goku_face').playScript({{0,(type(d)=='number'and d or 8.5),'Anger3Shout3',1,true,1}},(type(d)=='number'and d or 8.5)+.2)end)
            end
        end)
        if not ok then active.transition=nil;TransformImmunity.release(active);pcall(function()require('goku_face').finishTransform()end);setTransformLock(false);log('Release animation unavailable; form applied: '..tostring(why)) end
        return
    end
    if desired==active.form then
        TransformImmunity.release(active)
        if active.damaged~=damagedFor(desired) then applyForm(active,desired) end -- job 1920
        local current=active.component:GetPropertyValue('SkeletalMesh')
        -- The native game swaps its own mesh during its transformation/flight
        -- sequences, sometimes several times in a row. Re-applying Goku in the
        -- middle of that sequence crashed natively (2026-10-17 16:31, write
        -- 0x88 inside SetSkeletalMesh -> anim init). Wait until the native mesh
        -- has been stable for a moment and no montage is running.
        local native=valid(current) and not current:GetFullName():find('/Game/Goku',1,true)
        if native then
            local name=current:GetFullName();local now=os.clock()
            if active.nativeMeshName~=name then active.nativeMeshName=name;active.nativeMeshSince=now end
            local instance=active.component:GetAnimInstance()
            local busy=valid(instance) and instance:IsAnyMontagePlaying() and now-active.nativeMeshSince<4
            if now-active.nativeMeshSince>=1.0 and not busy and os.time()>=(active.nextMeshRepair or 0) then
                active.nextMeshRepair=os.time()+1;active.nativeMeshName=nil
                applyForm(active,desired)
                log('Native mesh degisimi sonrasi Goku gorunusu yenilendi.')
            end
        else active.nativeMeshName=nil end
        -- Startup marker preparation already prevents repeated absent-marker scans.
        -- Do not force SSJ -> Base mesh swaps to warm caches on a new pawn.
        -- A native pawn/animation change can still be settling after enable.
        active.startupPrimeAt=nil
        setTransformLock(false);return
    end
    -- Optional direct changes keep the existing form-change voice in goku_voice.sync.
    if require('goku_quick_transform').enabled()then applyForm(active,desired);setTransformLock(false);return end
    -- Do not interrupt native grab/interaction montages to start a transformation.
    local instance=active.component:GetAnimInstance()
    if valid(instance) and instance:IsAnyMontagePlaying() then return end
    active.startupPrimeAt=nil
    if (Broly.custom(active.form)or Broly.custom(desired))and Broly.family(active.form)~=Broly.family(desired)then applyForm(active,desired);setTransformLock(false);return end
    -- Both character families have a base appearance without a transform clip.
    if desired=='Base' or desired=='BlackBase' then applyForm(active,desired);setTransformLock(false);return end
    do local okC,C=pcall(require,'goku_ssj4_cine');if okC and type(C)=='table'and C.maybeStart then local okS,started=pcall(C.maybeStart,active,desired,{applyForm=applyForm,playTransform=playTransform,asset=asset,setLock=setTransformLock,immunity=TransformImmunity,materials=formMaterialPaths,log=log});if okS and started then return end;if not okS then log('SSJ4CINE start: '..tostring(started));pcall(C.abort,active,nil,'start error',false);if active.transition and active.transition.ssj4cine then active.transition=nil end;setTransformLock(false) end end end -- CLAUDE 2750 SSJ4_CINE: Base -> SSJ4 cinematic scene (goku_ssj4_cine); false = the transformation below as before
    local byForm=transformClips[desired]
    local clips=byForm and byForm[active.flightSkeleton and 'Flight' or 'ALS']
    clips=ss3Cine.clips(desired,active.form,active.flightSkeleton and 'Flight' or 'ALS') or gmSSJ.clips(desired,active.form,active.flightSkeleton and 'Flight' or 'ALS') or clips -- Claude 2026-10-23 gokuss3 SSJ3 / Goku (Mid) SSJ
    if Vegeta.is(desired)then clips=VegetaCinematics.forForm(desired,active.flightSkeleton and'Flight'or'ALS')
    elseif Broly.is(desired)then clips=BrolyCinematics.forForm(desired,active.flightSkeleton and 'Flight'or'ALS',Broly.effectiveCostume(desired),active.form)end
    if not clips then
        log('Transformation clip unavailable; applying form directly: '..tostring(desired))
        applyForm(active,desired);setTransformLock(false);return
    end
    do local function nm(p)return p and(tostring(p):match('([^/.]+)%.[^/]*$')or tostring(p))or'-'end -- TRANSFORM_AUDIT (user 31.10 20:04)
        log(string.format('TRANSFORM_AUDIT %s -> %s %s intro=%s %.2fs release=%s %.2fs cam=%s/%s',tostring(active.form),tostring(desired),active.flightSkeleton and'Flight'or'ALS',nm(clips.intro),tonumber(clips.introSeconds)or 0,nm(clips.release),tonumber(clips.releaseSeconds)or 0,tostring(clips.camIntro or'-'),tostring(clips.camRelease or'-')))end
    local ok,why=pcall(function()
        local now=TransformClock(active.actor)
        TransformImmunity.begin(active)
        local anim,montage=playTransform(active,clips.intro)
        setTransformLock(true)
        active.transition={form=desired,finish=now+clips.introSeconds,release=clips.release,releaseSeconds=clips.releaseSeconds,instance=anim,montage=montage,camIntro=clips.camIntro,camRelease=clips.camRelease,keep=clips.keep,introPath=clips.intro,start=now}
        if clips.keep and clips.camRelease=='SS3MOD_FRMC3' then pcall(function()require('goku_face').playScript(ss3Cine.FACE,clips.introSeconds+.3)end) end
        if clips.gm then active.transition.gm=true
            local snd=gmSSJ.audio;local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics')
            if valid(snd) then pcall(function()active.transition.ss3Audio=gs:SpawnSound2D(active.actor,snd,1.0,1.0,gmSSJ.audioStart,nil,false,true)end) end
            pcall(function()local v=require('goku_voice');v.quietUntil=os.clock()+clips.introSeconds+clips.releaseSeconds+.5 end)
            pcall(function()require('goku_face').playScript(gmSSJ.FACE,clips.introSeconds+.2)end)
            log('GMSSJ scene start audio='..tostring(valid(snd)))
        end
        if clips.keep and clips.camRelease=='SS3MOD_FRMC3' then active.transition.ss3Audio=ss3Cine.play(active,'scene',clips.introSeconds+ss3Cine.releaseSeconds) end
    end)
    if not ok then
        TransformImmunity.release(active);active.transition=nil
        log('Intro unavailable; applying form directly: '..tostring(why))
        applyForm(active,desired)
        setTransformLock(false)
    end
end

-- User-labelled clips. Components are owned and stopped on aura/pawn changes.
local formAudio={form=nil,parent=nil,loop=nil,burst=nil,library=nil,retryAt=0}
transformClips.SSB2=transformClips.SSB;transformClips.SSB3=transformClips.SSB
transformClips.MUI2=transformClips.MUI;transformClips.MUI3=transformClips.MUI
transformClips.SSJ5=transformClips.SSJ4
transformClips.SSJ6=transformClips.SSJ4
transformClips.SSJ6Primal=transformClips.SSJ4
transformClips.SSJ7Hell=transformClips.SSJ3
transformClips.GokuAFSSJ8=transformClips.SSJ3;transformClips.GokuAFSSJ9=transformClips.SSJ3;transformClips.GokuAFSSJ10=transformClips.SSJ3;transformClips.GokuAFSSJ12=transformClips.SSJ3;transformClips.GokuTBSSJ4=transformClips.SSJ4 -- Claude 2026-10-29; job 1413b GOKU_AF_REAL SSJ9; job 1413c GOKU_SSJ12
transformClips.UltraDivine=transformClips.SSB
transformClips.CCGoku=transformClips.SSB
transformClips.SSB4=transformClips.SSB
local audioAliases={SSJ7Hell="SSJ3",GokuAFSSJ8="SSJ3",GokuAFSSJ9="SSJ3",GokuAFSSJ10="SSJ3",GokuAFSSJ12="SSJ3",GokuTBSSJ4="SSJ4",SSJ6="SSJ4",SSJ6Primal="SSJ4",SSB4='SSB',UltraDivine='SSB',CCGoku='SSB',SSJ5='SSJ4',SSB2='SSB',SSB3='SSB',MUI2='MUI',MUI3='MUI'}
for name,donor in pairs(BlackAssets.donors) do transformClips[name]=transformClips[donor];audioAliases[name]=audioAliases[donor] or donor end
local audioForms={SSJ=true,SSJ2=true,SSJ3=true,SSJ4=true,SSG=true,SSB=true,UI=true,MUI=true,SSB2=true,SSB3=true,MUI2=true,MUI3=true}
-- Claude 2026-10-18: Goku Black forms play the aura sound of the matching Goku form (BlackSSJ4LB -> SSJ4).
for name,donor in pairs(BlackAssets.donors) do if audioForms[donor] or audioForms[audioAliases[donor] or ''] then audioForms[name]=true end end
local sharedAura=require('goku_shared_aura')
for _,name in ipairs({'SSJ5','SSJ6','SSJ6Primal','SSB4','UltraDivine','CCGoku','BrolyFullPowerSSJ','BrolyFullPowerSSJ3'})do local donor=sharedAura.sound(name);if donor then audioAliases[name]=donor;audioForms[name]=true end end
for name in pairs(sharedAura.donors)do local donor=sharedAura.sound(name);if donor then audioAliases[name]=donor;audioForms[name]=true end end
-- Claude 2026-10-29: user aura clips matched by file name (/Game/GokuSkills/UserAudio/<alias>_Loop/_Burst, ZZ_GokuMusic_P).
for name,alias in pairs({VegetaUltraEgo2='UltraEgo',VegetaMasteredUltraEgo='UltraEgo',VegetaSSBE='RoyalBlue',BrolyFullPowerSSJ='BrolyFullPower',BrolyFullPowerSSJ3='BrolyFullPower'})do audioAliases[name]=alias;audioForms[name]=true end
-- Claude 2026-11-19 job 1588 AURA_VOLUME: AYARLAR > AURA SESI (x0 - x10, goku_aura_volume) multiplies the form aura loop (.3) / burst (.7).
local function auraVol(base)local ok,v=pcall(function()return require('goku_aura_volume').vol(base)end);if ok and type(v)=='number'then return v end;return base end
local function stopFormAudio()
    for _,key in ipairs({'loop','burst'}) do
        local c=formAudio[key];formAudio[key]=nil
        if valid(c) then pcall(function() c:Stop() end) end
    end
    formAudio.parent=nil
end
-- Explicit preparation only, outside transformation callbacks. Not installed.
local function prepareFormAudio()
    if valid(formAudio.library) then return true end
    log('AUDIO_PREPARE begin')
    local path='/Game/GokuSkills/UserAudio/GokuUserAudioLibrary'
    local source=StaticFindObject(path..'.GokuUserAudioLibrary')
    if not valid(source) then
        local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
        assert(valid(registry),'Audio registry unavailable')
        source=registry:GetAsset({ObjectPath=FName(path..'.GokuUserAudioLibrary'),PackageName=FName(path),PackagePath=FName('/Game/GokuSkills/UserAudio'),AssetName=FName('GokuUserAudioLibrary'),AssetClass=FName('ObjectLibrary')})
    end
    assert(valid(source),'Audio library load failed')
    log('AUDIO_PREPARE loaded')
    formAudio.library=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuUserAudioRetained'),0x80,0,false,false,source)
    assert(valid(formAudio.library),'Audio retention failed')
    log('AUDIO_PREPARE ready')
    return true
end
local function syncFormAudio(active,enabled)
    if kiAudio and kiAudio.update(active) then enabled=false end
    if not enabled or not audioForms[active.form] then stopFormAudio();formAudio.form=active.form;formAudio.muted=true;return end
    local parent=active.component
    if not valid(parent) then stopFormAudio();return end
    local parentName=parent:GetFullName()
    if formAudio.form==active.form and formAudio.parent==parentName then -- job 1588: AURA SESI changed -> the playing sounds follow
        local m=auraVol(1);if formAudio.vol and formAudio.vol~=m then formAudio.vol=m
            for key,base in pairs({loop=.3,burst=.7})do local c=formAudio[key];if valid(c)then pcall(function()c:SetVolumeMultiplier(auraVol(base))end)end end end
        return
    end
    if os.time()<formAudio.retryAt then return end
    local ok,why=pcall(function()
        if not valid(formAudio.library) then return end
        local changed=formAudio.form~=active.form
        stopFormAudio()
        local helper=StaticFindObject('/Script/Engine.Default__GameplayStatics');assert(valid(helper))
        local function play(kind,volume,startTime)
            local name=(audioAliases[active.form] or active.form)..'_'..kind
            local sound=StaticFindObject('/Game/GokuSkills/UserAudio/'..name..'.'..name)
            if not valid(sound) then return end
            log('AUDIO_PLAY begin '..name)
            local result=helper:SpawnSoundAttached(sound,parent,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,auraVol(volume),1,startTime or 0,nil,nil,true) -- job 1588 AURA SESI
            log('AUDIO_PLAY returned '..name)
            return result
        end
        local now=helper:GetTimeSeconds(active.actor or parent)
        if changed then formAudio.burstStarted=now end
        local elapsed=math.max(0,now-(formAudio.burstStarted or now))
        local duration=(audioAliases[active.form]or active.form)=='SSG' and 4.127333 or 2.5
        if elapsed<duration and (changed or not formAudio.muted) then formAudio.burst=play('Burst',.7,elapsed) end
        formAudio.muted=false
        formAudio.loop=play('Loop',.3);assert(valid(formAudio.loop),'Aura loop unavailable')
        formAudio.vol=auraVol(1) -- job 1588
        formAudio.form=active.form;formAudio.parent=parentName
    end)
    if not ok then stopFormAudio();formAudio.retryAt=os.time()+5;log('Form audio: '..tostring(why)) end
end

-- Owned instances only; native effect assets and power/save state stay intact.
local adaptedAuraLibrary
local adaptedColors={SSJ={3,1.2,.04},SSJ2={3,1.2,.04},SSJ3={3,1.2,.04},SSJ4={3,1,.02},SSG={3,.04,.02},SSB={.02,1.5,3},UI={.4,.7,2},MUI={1.8,2,2.5}}
adaptedColors.SSB2=adaptedColors.SSB;adaptedColors.SSB3=adaptedColors.SSB
adaptedColors.MUI2=adaptedColors.MUI;adaptedColors.MUI3=adaptedColors.MUI
adaptedColors.SSJ5=adaptedColors.SSJ4
-- No custom standing aura is assigned to UltraDivine; its clock is mesh geometry.
-- Keep the form's native mesh/materials and disable only that shell for this form.
adaptedColors.UltraDivine=nil
local function prepareAdaptedAura()
    local path='/Game/GokuAura/Runtime/GokuAuraLibrary'
    local source=StaticFindObject(path..'.GokuAuraLibrary')
    if not valid(source) then
        local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
        assert(valid(registry),'Aura registry unavailable')
        source=registry:GetAsset({ObjectPath=FName(path..'.GokuAuraLibrary'),PackageName=FName(path),PackagePath=FName('/Game/GokuAura/Runtime'),AssetName=FName('GokuAuraLibrary'),AssetClass=FName('ObjectLibrary')})
    end
    assert(valid(source),'Adapted aura library missing')
    adaptedAuraLibrary=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuAdaptedAuraRetained'),0x80,0,false,false,source)
    assert(valid(adaptedAuraLibrary),'Aura retention failed')
end
local function maintainAdaptedAura(active)
    -- Remove a previously spawned shell before checking validity when the new form has no shell.
    if not adaptedColors[active.form] then
        if valid(active.ownedAuraActor) then pcall(function() active.ownedAuraActor:K2_DestroyActor() end) end
        active.ownedAuraActor=nil
        return
    end
    if valid(active.ownedAuraActor) then active.ownedAuraActor:SetLifeSpan(5);return end
    if not valid(adaptedAuraLibrary) or os.time()<(active.auraRetryAt or 0) then return end
    active.auraRetryAt=os.time()+5
    local actor
    local ok,why=pcall(function()
        local model=StaticFindObject('/Game/GokuAura/Meshes/SM_DBSZAuraShell.SM_DBSZAuraShell')
        local mat=StaticFindObject('/Game/GokuAura/Materials/M_DBSZAuraAdapted.M_DBSZAuraAdapted')
        assert(valid(model) and valid(mat),'Aura assets unavailable')
        actor=active.actor:GetWorld():SpawnActor(StaticFindObject('/Script/Engine.StaticMeshActor'),active.component:GetSocketLocation(FName('spine_01')),{Pitch=90,Yaw=0,Roll=0})
        assert(valid(actor),'Aura spawn failed');actor:SetLifeSpan(5)
        local c=actor:GetPropertyValue('StaticMeshComponent');assert(valid(c))
        c:SetMobility(2);c:SetCollisionEnabled(0);c:SetCastShadow(false);c:SetStaticMesh(model)
        local color=adaptedColors[active.form]
        for i=0,c:GetNumMaterials()-1 do
            local dynamic=c:CreateDynamicMaterialInstance(i,mat,FName('None'));assert(valid(dynamic))
            dynamic:SetVectorParameterValue(FName('AuraColor'),{R=color[1],G=color[2],B=color[3],A=1})
        end
        actor:K2_AttachToComponent(active.component,FName('spine_01'),1,1,1,false)
        c:SetAbsolute(false,true,true)
        actor:SetActorScale3D({X=1,Y=1,Z=1})
        active.ownedAuraActor=actor
        log('DBSZ adapted aura candidate: '..active.form)
    end)
    if not ok then if valid(actor) then pcall(function()actor:K2_DestroyActor()end) end;log('Adapted aura: '..tostring(why)) end
end
-- Original SSJ2 spark geometry and vertex animation. Two pooled actors bound
-- to bones; no new actor/material allocation on every frame or every pulse.
local sparkBones={'pelvis','spine_01','spine_02','neck_01','head','upperarm_l','upperarm_r','spine_03'}
local sparkForms={SSJ6=true,SSJ6Primal=true,SSB4=true,SSJ2=true,SSJ3=true,SSJ4=true,SSJ5=true,SSB2=true,SSB3=true,MUI2=true,MUI3=true}
local function clearSSJ2Sparks(active)
    for _,p in ipairs(active.sparkPool or {}) do
        if valid(p.actor) then pcall(function()p.actor:K2_DestroyActor()end) end
    end
    active.sparkPool=nil;active.sparkNext=nil;active.sparkPulse=nil;active.sparkNextLV3=nil;active.sparkPulseLV3=nil
end
local function maintainSSJ2Sparks(active)
    local sparkForm=sharedAura.donors[active.form]or active.form
    if not sparkForms[sparkForm] then
        if active.sparkPool then clearSSJ2Sparks(active) end
        return
    end
    if not valid(adaptedAuraLibrary) or os.time()<(active.sparkRetryAt or 0) then return end
    local helper=StaticFindObject('/Script/Engine.Default__GameplayStatics')
    assert(valid(helper),'Spark clock unavailable')
    local now=helper:GetTimeSeconds(active.actor)
    -- job 1050: a pool built for a 2-spark form (SSJ2/SSB2/MUI2) must not be reused by an 8-spark LV3 form (and back):
    -- the stale pool made pulse(3..8) index nil (main.lua:982 'local p' nil) during fast form cycling.
    local sparkKind=(sparkForm=='SSJ2' or sparkForm=='SSB2' or sparkForm=='MUI2') and 2 or 8
    if active.sparkPool and active.sparkKind~=sparkKind then clearSSJ2Sparks(active) end
    if not active.sparkPool then
        active.sparkKind=sparkKind
        active.sparkPool={};active.sparkRetryAt=os.time()+5
        local ok,why=pcall(function()
            local model=StaticFindObject('/Game/GokuAura/Meshes/SM_SSJ2Sparks.SM_SSJ2Sparks')
            local mat=StaticFindObject('/Game/GokuAura/Materials/M_SSJ2Sparks.M_SSJ2Sparks')
            assert(valid(model) and valid(mat),'SSJ2 spark assets missing')
            local modelLV3,matLV3
            if (sparkForm~='SSJ2' and sparkForm~='SSB2' and sparkForm~='MUI2') then
                modelLV3=StaticFindObject('/Game/GokuAura/Meshes/SM_SparksLV3.SM_SparksLV3')
                matLV3=StaticFindObject('/Game/GokuAura/Materials/M_SparksLV3.M_SparksLV3')
                assert(valid(modelLV3) and valid(matLV3),'LV3 spark assets missing')
            end
            for i=1,((sparkForm=='SSJ2' or sparkForm=='SSB2' or sparkForm=='MUI2') and 2 or 8) do
                local actor=active.actor:GetWorld():SpawnActor(StaticFindObject('/Script/Engine.StaticMeshActor'),active.component:GetSocketLocation(FName('spine_01')),{Pitch=0,Yaw=0,Roll=0})
                assert(valid(actor),'Spark spawn failed')
                local p={actor=actor,materials={}};table.insert(active.sparkPool,p)
                actor:SetLifeSpan(5)
                local c=actor:GetPropertyValue('StaticMeshComponent');assert(valid(c))
                c:SetMobility(2);c:SetCollisionEnabled(0);c:SetCastShadow(false);c:SetStaticMesh(i<=2 and model or modelLV3)
                for slot=0,c:GetNumMaterials()-1 do
                    local mid=c:CreateDynamicMaterialInstance(slot,i<=2 and mat or matLV3,FName('None'));assert(valid(mid))
                    mid:SetScalarParameterValue(FName('SpawnTime'),now-1)
                    table.insert(p.materials,mid)
                end
            end
        end)
        if not ok then clearSSJ2Sparks(active);log('SSJ2 sparks: '..tostring(why));return end
        active.sparkRetryAt=0;active.sparkNext=now;active.sparkPulse=0;active.sparkNextLV3=now;active.sparkPulseLV3=0
        log(active.form..' source mesh + VAT sparks ready')
    end
    for _,p in ipairs(active.sparkPool) do
        if not valid(p.actor) then clearSSJ2Sparks(active);return end
        p.actor:SetLifeSpan(5)
    end
    local function pulse(index,number)
        local p=active.sparkPool and active.sparkPool[index]
        if not p or not valid(p.actor) then return end -- job 1050 guard
        local bone=sparkBones[1+(number-1)%#sparkBones]
        p.actor:K2_AttachToComponent(active.component,FName(bone),2,2,2,false)
        local scale=.7*sharedAura.scale(active);p.actor:SetActorScale3D({X=scale,Y=scale,Z=scale})
        for _,mid in ipairs(p.materials) do mid:SetScalarParameterValue(FName('SpawnTime'),now) end
    end
    if now>=(active.sparkNext or 0) then
        active.sparkNext=now+.1;active.sparkPulse=active.sparkPulse+1
        pulse(1+(active.sparkPulse-1)%2,active.sparkPulse)
    end
    if (sparkForm~='SSJ2' and sparkForm~='SSB2' and sparkForm~='MUI2') and now>=(active.sparkNextLV3 or 0) then
        active.sparkNextLV3=math.max(active.sparkNextLV3+.025,now-.1);active.sparkPulseLV3=active.sparkPulseLV3+1
        pulse(3+(active.sparkPulseLV3-1)%6,active.sparkPulseLV3)
    end
end
-- Aur00_00_02 visible sprite layers. Shader time animates pooled, bone-bound
-- planes every render frame; no repeated spawns or Lua position interpolation.
local idleBones={'head','neck_01','hand_r','lowerarm_r','upperarm_r','hand_l','lowerarm_l','upperarm_l'}
local function clearIdleAura(active)
    for _,p in ipairs(active.idleAuraPool or {}) do
        if valid(p) then pcall(function()p:K2_DestroyActor()end) end
    end
    active.idleAuraPool=nil
end
local function maintainIdleAura(active)
    if active.form~='UI' and active.form~='MUI' and active.form~='MUI2' and active.form~='MUI3' then
        if active.idleAuraPool then clearIdleAura(active) end
        return
    end
    if not valid(adaptedAuraLibrary) or os.time()<(active.idleAuraRetryAt or 0) then return end
    if active.idleAuraPool then
        for _,p in ipairs(active.idleAuraPool) do
            if not valid(p) then clearIdleAura(active);return end
            p:SetLifeSpan(5)
        end
        return
    end
    active.idleAuraRetryAt=os.time()+5;active.idleAuraPool={}
    local ok,why=pcall(function()
        local model=StaticFindObject('/Game/GokuAura/Meshes/SM_UIIdleSprite.SM_UIIdleSprite')
        local mat=StaticFindObject('/Game/GokuAura/Materials/M_UIIdleSprite.M_UIIdleSprite')
        assert(valid(model) and valid(mat),'UI idle assets missing')
        for layer=1,2 do
            for index=1,25 do
                local bone=idleBones[1+(index-1)%#idleBones]
                local p=active.actor:GetWorld():SpawnActor(StaticFindObject('/Script/Engine.StaticMeshActor'),active.component:GetSocketLocation(FName(bone)),{Pitch=0,Yaw=0,Roll=0})
                assert(valid(p),'UI idle spawn failed');table.insert(active.idleAuraPool,p);p:SetLifeSpan(5)
                local c=p:GetPropertyValue('StaticMeshComponent');assert(valid(c))
                c:SetMobility(2);c:SetCollisionEnabled(0);c:SetCastShadow(false);c:SetStaticMesh(model)
                local mid=c:CreateDynamicMaterialInstance(0,mat,FName('None'));assert(valid(mid))
                mid:SetScalarParameterValue(FName('Phase'),(index-1)/25+(layer-1)*.02)
                mid:SetScalarParameterValue(FName('SpriteSize'),layer==1 and 35 or 52.5)
                p:K2_AttachToComponent(active.component,FName(bone),2,2,2,false)
                c:SetAbsolute(false,true,true)
                p:SetActorScale3D({X=1,Y=1,Z=1})
            end
        end
    end)
    if not ok then clearIdleAura(active);log('UI idle aura: '..tostring(why));return end
    active.idleAuraRetryAt=0;log(active.form..' two-layer idle aura ready (reconstructed shader)')
end
local auraEnabled=true
pcall(function()ModRef:SetSharedVariable('GokuAuraF4','on')end) -- CLAUDE 2221 F4_BODYFIRE: GokuMod's borrowed SSJ body fire follows F4
local auraNames={SSJ='Omen_Aura',SSJ2='Omen_Aura',SSJ3='Omen_Aura',SSJ4='Omen_Aura',SSG='SpiritAura-02',SSB='SpiritAura',UI='Omen_Aura',MUI='Sincerus_Aura'}
local function auraOwner(active)
    local owner=active.actor
    local cls=StaticFindObject('/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C')
    if valid(cls) and not owner:IsA(cls) then owner=owner:GetPropertyValue('PlayerReference') end
    return valid(owner) and owner or nil
end
stopAura=function(active,restoreNative)
    if restoreNative then pcall(dbszAura.stop,active,true) end
    if restoreNative then pcall(gokuVoice.stop) end
    stopFormAudio()
    clearSSJ2Sparks(active)
    clearIdleAura(active)
    if valid(active.ownedAuraActor) then pcall(function()active.ownedAuraActor:K2_DestroyActor()end) end
    active.ownedAuraActor=nil
    local c=active.ownedAura;active.ownedAura=nil;active.ownedAuraName=nil;active.auraForm=nil
    -- Persistent Niagara instances use ManualRelease (2). Let Niagara finish
    -- particle/render teardown instead of destroying a live component directly.
    if valid(c) then pcall(function() c:Deactivate();c:ReleaseToPool() end) end
    local saved=active.suppressedFire
    if restoreNative then active.suppressedFire=nil end
    if restoreNative and saved and saved.wasActive and valid(saved.component) and valid(saved.owner) and not saved.owner:IsActorBeingDestroyed() then
        pcall(function()
            local current=saved.component:GetAsset()
            if saved.owner:GetPropertyValue('TransformMultipler')==50 and valid(current) and current:GetFullName()==saved.assetName then saved.component:Activate(false) end
        end)
    end
end
updateAura=function(active)
    -- Suppress only the fire borrowed by the existing SSJ power script.
    local owner=auraOwner(active)
    -- Native transformations can reactivate their own Niagara components.
    -- CLAUDE 1527 OFFBODY_FIRE (user video 16.11 14:29 'bir tane aura govdeden basliyor, baslangic konumu yanlis ve o aura kucuk'): on the
    -- flight pawn (BP_Player) Goku is drawn on BP_Player, but GokuMod's borrowed SSJ fire (NS_Body_Fire, AuraBody) lives on the
    -- PlayerReference ALS mannequin, which is a different, smaller actor offset from the body. Its aura components are hidden
    -- while that is the case; on the walking pawn (owner == active.actor) nothing changes. OFFBODY_FIRE_SHOW=true restores the old look.
    local offBody=false
    if not OFFBODY_FIRE_SHOW and valid(owner) and valid(active.actor) then pcall(function()offBody=owner:GetFullName()~=active.actor:GetFullName()end) end
    for _,actor in ipairs({active.actor,owner}) do
        if valid(actor) then
            local show=not(offBody and actor==owner) and not(dbszAura.nativeHidden and dbszAura.nativeHidden(active)) -- CLAUDE 1528 NATIVE_AURA
            for _,key in ipairs({'AuraHead','Auralegs','AuraStats','AuraBodyMain','AuraTrail','AuraBody','AuraMain','Aura','AuraSystem'}) do
                local ok,c=pcall(function()return actor:GetPropertyValue(key)end)
                if ok and valid(c) then local vis=show and not(key=='AuraBody' and not auraEnabled) -- CLAUDE 2221 F4_BODYFIRE: F4 off = the game's body fire (NS_Body_Fire) hidden too
                    pcall(function()c:SetVisibility(vis,true) end) end
            end
        end
    end
    -- Native transformation/charge code owns activation; no blanket suppression.
    if active.nativeAuraColorForm~=active.form then
        local profile=require('goku_aura_profiles');local donor=sharedAura.donors[active.form]or active.form;local cfg=profile.profiles[profile.forms[donor]or'']
        local rgb=sharedAura.uniqueNative[active.form]or(cfg and cfg.colors.LightSmokeColor)
        if rgb then
            local peak=math.max(rgb[1],rgb[2],rgb[3],.001);local color={R=rgb[1]/peak*3,G=rgb[2]/peak*3,B=rgb[3]/peak*3,A=1}
            for _,actor in ipairs({active.actor,owner})do if valid(actor)then for _,key in ipairs({'AuraHead','Auralegs','AuraStats','AuraBodyMain','AuraTrail','AuraBody','AuraMain','Aura','AuraSystem'})do
                local ok,c=pcall(function()return actor:GetPropertyValue(key)end)
                if ok and valid(c)then pcall(function()c:SetVariableLinearColor(FName('User.Color'),color);c:SetVariableLinearColor(FName('User.ColorEnergy'),color)end)end
            end end end
        end
        active.nativeAuraColorForm=active.form
    end
    local sourceAuraHandled=false
    do local ok,result=pcall(dbszAura.sync,active,auraEnabled,log);if ok then sourceAuraHandled=result else log('DBSZ aura sync: '..tostring(result)) end end
    -- CLAUDE 2442 SHELF_CLEAN (user 23.11 02:09 'kaldirdigimiz seyleri de kodlardan kaldir ki yuk olmasin'): Kaioken shelved for good -> the red
    --  Kaioken flame module (goku_kaioken_aura: own 100 ms loop, kaioken_state.txt read 10 x / s, WRATH probe) is no longer loaded.
    -- Body origin routing must keep working even when dialogue/voices are disabled.
    local skillBody=wardrobeBody and wardrobeBody.currentComponent and wardrobeBody.currentComponent(active)or nil
    do local ok,why=pcall(require('goku_skill_origins').bind,skillBody or active.component,owner,active.actor,active.component);if not ok then log('SKILL_ORIGIN '..tostring(why))end end
    do local ok,why=pcall(gokuVoice.sync,active,owner,log);if not ok then log('Voice sync: '..tostring(why)) end end
    if instinct then local ok,why=pcall(instinct.sync,active,owner,log);if not ok then log('Instinct sync: '..tostring(why))end end
    if sourceAuraHandled then
        if active.idleAuraPool then clearIdleAura(active) end
        if not auraEnabled or(SZ_ONLY_AURA and not SPARKS_WITH_SZ)then clearSSJ2Sparks(active) end
        syncFormAudio(active,auraEnabled);return
    end
    local desired=(not SZ_ONLY_AURA and adaptedColors[active.form]) and active.form or 'Off'
    local audible=auraEnabled and (desired~='Off' or BlackAssets.donors[active.form]~=nil)
    if active.auraForm==desired then syncFormAudio(active,audible);maintainIdleAura(active);return end
    stopAura(active,false)
    active.auraForm=desired
    syncFormAudio(active,audible)
    if desired=='Off' then return end
    -- Source-linked UI/MUI body layers; other form mappings still pending.
    maintainIdleAura(active)

end

local function parkCurrent()
    local old=state;state=nil
    TransformImmunity.release(old)
    if kiAudio then kiAudio.stop() end
    if wardrobeBody then wardrobeBody.stop() end
    if not old then return end
    -- IsValid/IsActorBeingDestroyed are insufficient during native handoff.
    -- Retain only the snapshot. Never invoke the old renderer, montage or FX.
    old.transition=nil
    -- Parked components are unsafe to invoke. Shader fades at .12s and the
    -- existing actor lease expires; discard handles instead of reviving them.
    old.sparkPool=nil;old.sparkNext=nil;old.sparkPulse=nil
    old.idleAuraPool=nil
    old.dbszAura=nil;old.annAura=nil;old.omenAura=nil;old.kaiAura=nil
    setTransformLock(false)
    parked[old.actorName]=old
    for i=#parkedOrder,1,-1 do
        if parkedOrder[i]==old.actorName then table.remove(parkedOrder,i) end
    end
    table.insert(parkedOrder,old.actorName)
    while #parkedOrder>4 do parked[table.remove(parkedOrder,1)]=nil end
    log('PAWN SNAPSHOT PARKED: '..old.actorName)
end
local function resumeSnapshot(actor,component)
    local name=actor:GetFullName()
    local saved=parked[name]
    parked[name]=nil
    if not saved or saved.componentName~=component:GetFullName() then return end
    -- Use freshly obtained controlled-pawn handles, not the cached wrappers.
    saved.actor=actor;saved.component=component;saved.original=component
    -- Reacquire current components. Cached UObject wrappers can outlive the
    -- underlying objects even when the pawn itself remains alive in space.
    local visibility={}
    local higs={};for name,item in pairs(saved.hiddenByName) do visibility[name]=item.visible;higs[name]=item.hiddenInGame end -- job 2194: + hidden-in-game originals
    saved.hidden={};saved.hiddenByName={}
    for _,className in ipairs({'SkeletalMeshComponent','StaticMeshComponent'}) do
        local class=StaticFindObject('/Script/Engine.'..className)
        if valid(class) then
            eachComponent(actor:K2_GetComponentsByClass(class),function(item)
                if valid(item) then
                    local key=item:GetFullName()
                    if visibility[key]~=nil then
                        local entry={component=item,visible=visibility[key],hiddenInGame=higs[key]}
                        saved.hiddenByName[key]=entry;table.insert(saved.hidden,entry)
                    end
                end
            end)
        end
    end
    saved.ownedAura=nil
    local niagara=StaticFindObject('/Script/Niagara.NiagaraComponent')
    if saved.ownedAuraName and valid(niagara) then
        eachComponent(actor:K2_GetComponentsByClass(niagara),function(item)
            if valid(item) and item:GetFullName()==saved.ownedAuraName then saved.ownedAura=item end
        end)
    end
    if not saved.ownedAura then saved.auraForm=nil end
    saved.suppressedFire=nil
    saved.nextVisibilityScan=0
    state=saved
    if not wanted then restore('F2 kapali pawn geri dondu');return end
    local desired=selectedForm(actor,saved.flying)
    if desired and desired~=saved.form then applyForm(saved,desired) end
    runtimeLibrary:SetPropertyValue('bHasBlueprintClasses',true)
    log('GOKU SNAPSHOT RESUMED: '..name)
    return true
end

local function enable()
    assert(runtimeReady,"Goku package is still loading")
    local actor,flying=player();Travel.arm()
    -- A queued poll can follow the possession hook in the same frame.
    -- Never snapshot an already-applied Goku mesh as the original appearance.
    if state and state.actorName==actor:GetFullName() then return end
    local original=actor:GetPropertyValue(flying and 'VisualMesh' or 'Mesh')
    assert(valid(original),'Oyuncunun ACharacter.Mesh bileseni yok.')
    if resumeSnapshot(actor,original) then return end
    log('Oyuncu govdesi: '..original:GetFullName())
    local component=original
    for _,property in ipairs({'bForceRefpose','bPauseAnims','bNoSkeletonUpdate','bUseRefPoseOnInitAnim'}) do
        local ok,value=pcall(function() return component:GetPropertyValue(property) end)
        if ok and type(value)=='boolean' then log('ANIM DURUMU '..property..'='..tostring(value)) end
    end
    local oldMesh=original:GetPropertyValue('SkeletalMesh')
    assert(valid(oldMesh),'Orijinal mesh yedeklenemedi.')
    local originalMeshName=oldMesh:GetFullName():match('^[^ ]+ (.+)$')
    local oldClass=original:GetAnimClass()
    assert(valid(oldClass) and original:GetAnimationMode()==0,'Oyuncunun native animasyon sinifi hazir degil.')
    local animationSkeleton=oldClass:GetPropertyValue('TargetSkeleton')
    assert(valid(animationSkeleton),'Animasyon sinifinin TargetSkeleton bilgisi okunamadi.')
    local flightSkeleton=animationSkeleton:GetFullName():find('/Game/SuperheroFlight/',1,true)~=nil
    local form=selectedForm(actor,flying)
    local mesh,materials=formAssets(form,flightSkeleton)
    log('ISKELET: Goku='..mesh:GetSkeleton():GetFullName()..' animasyon='..animationSkeleton:GetFullName()..' eski govde='..oldMesh:GetSkeleton():GetFullName())
    assert(mesh:GetSkeleton():GetFullName()==animationSkeleton:GetFullName(),'Goku iskeleti native animasyon sinifiyla uyumlu degil.')
    local originalMaterials={}
    local materialCount=math.max(original:GetNumMaterials(),#materials)
    for index=0,materialCount-1 do
        local saved=original:GetMaterial(index)
        if valid(saved) then originalMaterials[index]=saved end
    end
    state={damaged=damagedFor(form),form=form,flying=flying,flightSkeleton=flightSkeleton,animationSkeletonName=animationSkeleton:GetFullName(),actor=actor,actorName=actor:GetFullName(),original=original,originalMesh=oldMesh,originalMaterials=originalMaterials,materialCount=materialCount,originalMode=original:GetAnimationMode(),originalClass=oldClass,component=component,componentName=component:GetFullName(),hidden={},hiddenByName={},nextVisibilityScan=os.time()+1}
    state.originalMeshName=originalMeshName
    state.startupPrimeAt=nil -- no automatic temporary transformation
    local phase='attach'
    local function step(label) phase=label;log('ADIM: '..label) end
    local ok,err=xpcall(function()
        step('mesh')
        -- Rebuild pose/bone caches for the new mesh rather than retaining the
        -- original armor pose. Keep the existing animation blueprint class.
        if clothing then clothing.prepare(component,mesh) end
        component:SetSkeletalMesh(mesh,true)
        Broly.offset(state,form)
        if clothing then clothing.reset(component) end
        step('materials')
        for index=0,materialCount-1 do component:SetMaterial(index,materials[index+1]) end
        log('Goku materyalleri uygulandi: '..#materials)
        step('animation')
        assert(component:GetAnimClass():GetFullName()==oldClass:GetFullName(),'Native animasyon sinifi degisti.')
        log('NATIVE ANIMASYON: '..oldClass:GetFullName()..' ucus='..tostring(flying))
        step('visibility')
        reportComponent('Orijinal govde',original)
        reportComponent('Goku',component)
        log('Goku kemik0='..component:GetBoneName(0):ToString())
        -- The walking pawn uses separate body, hair, clothing and weapon meshes.
        -- Capture each component's visibility so rollback never reveals hidden helpers.
        for _,className in ipairs({'SkeletalMeshComponent','StaticMeshComponent'}) do
            step('collect '..className)
            -- Initial discovery previously worked in the live engine. Keep this
            -- one-shot world list; steady-state discovery remains actor scoped.
            local cls=StaticFindObject('/Script/Engine.'..className);local components=valid(cls) and actor:K2_GetComponentsByClass(cls) or {} -- KEEP_BODY actor scoped
            eachComponent(components,function(item) hidePlayerPart(state,item) end)
        end
        log('Gizlenen parca sayisi: '..#state.hidden)
        runtimeLibrary:SetPropertyValue('bHasBlueprintClasses',true)
        if pawnFast then pawnFast.consume(state.actorName,component) end -- job 2193: our mesh is on, show the main component again
        step('complete')
    end,function(why) return phase..': '..debug.traceback(tostring(why),2) end)
    if not ok then restore();error(err) end
    log('Goku acik. Oyun animasyonlari korunuyor; ucus/gecis otomatik. F2 eski gorunus.')
end
local function schedule(callback)
    if pending then return end
    pending=true
    local queued,err=pcall(function()
        ExecuteInGameThread(function()
            local ok,why=pcall(callback)
            pending=false
            if not ok then log('HATA: '..tostring(why)) end
        end)
    end)
    if not queued then pending=false;log('Kuyruk hatasi: '..tostring(err)) end
end
assert(type(ExecuteInGameThread)=='function','ExecuteInGameThread gerekli.')
local handoffBusy=false
local function handoff()
    local controller=UEHelpers.GetPlayerController()
    local pawn=valid(controller) and controller.Pawn or nil
    if not valid(pawn) or pawn:IsActorBeingDestroyed() then return end
    if state and pawn:GetFullName()==state.actorName then return end
    if state then parkCurrent() end
    nextRetry=0
    local ok,why=pcall(enable)
    if not ok then
        nextRetry=os.time()+2
        log('Gecis bekleniyor: '..tostring(why))
    end
end
-- The latest crash log invokes this native hook with an orphaned Lua state.
-- Use the existing owned120ms poll for handoff instead of retaining a callback
-- inside Controller:Possess through pawn teardown/script-state destruction.
log('Oyuncu gecisi120ms kontrol dongusunde; native Possess callback kapali.')
require('goku_quick_transform').start(log)
-- F1/F2/F3 are character, form and costume menus in the power VM.
-- F3 hides current gameplay overlays, preserving every widget's prior visibility.
-- Also hides screen-space WidgetComponents (quest markers MarkerQuest_C, "E"
-- interaction icons, names over targets ...). Damage numbers stay visible.
-- Performance: ONE full object scan when F3 hides the HUD. Afterwards only the
-- cached entries are re-enforced and newly created widgets arrive through
-- NotifyOnNewObject. (The previous version rescanned every 500 ms, and kept
-- doing so forever once a hidden widget was destroyed: a 2 s periodic hitch.)
local hudHidden=false
-- Claude 2026-11-19 job 1640 F5_SAFE (crash 19.11 13:38:05: F5 on, then F1 settings opened -> EXCEPTION_ACCESS_VIOLATION reading 0x9 inside
--  UE4SS, called from a ProcessEvent-mode ExecuteInGameThread action = this file's schedule(); the only one running every 0.5 s was
--  enforceHud). Job 1602 kept UObject HANDLES of every native child of Player_HUD_C (and walked the HUD tree every 0.5 s adding new ones);
--  a child the game / the mod removed was later freed by GC and the next 0.5 s pass called IsValid / GetVisibility on freed memory
--  (the known stale-handle pattern: pcall / IsValid do not catch it). Now:
--  * NO UObject handle is ever kept. hudSaved / compSaved / hudPending / hudSpawned hold only object PATHS (strings) and numbers;
--    every pass looks the object up again by path (StaticFindObject on the game thread) and uses that fresh handle at once.
--  * Player_HUD_C's tree is walked only ONCE when F5 hides the HUD (and once after a map change), never on the 0.5 s pass; mod widgets
--    (name 'Goku...' or a class from /Game/Goku...) are never entered, collapsed or stored.
--  * Every F5 action runs on the game thread at the engine-tick boundary (EGameThreadMethod.EngineTick when this UE4SS has it), not in
--    the middle of a Blueprint call (ProcessEvent mode), so it never runs while a widget is being built or removed.
--  * F5 off restores only what F5 collapsed itself and only while it is still collapsed; an object that cannot be found is skipped
--    (a fresh walk of the HUD tries once more), never touched through an old handle.
local hudSaved={}   -- path -> {visibility=}            (native widgets F5 collapsed; no handles)
local compSaved={}  -- path -> {visible=,hidden=}       (WidgetComponents F5 hid; no handles)
local hudPending={} -- {path=,at=}                      (widgets added to the viewport while hidden; no handles)
local hudSpawned={} -- {path=,at=}                      (actors spawned while hidden; no handles)
local hudNotify=false
-- job 2270 HUD_F5_BUDGET: entries whose object could not be found HUD_MISS_LIMIT passes in a row leave the 0.5 s pass (kept for F5 off)
local hudGone={}   -- path -> {visibility=}
local compGone={}  -- path -> {visible=,hidden=}
local hudRRw,hudRRc -- round-robin state of the widget / component pass
local function hudResetRR()hudGone={};compGone={};hudRRw={keys={},i=1,hot={},miss={},cycles=0,gone=0,shown=0};hudRRc={keys={},i=1,hot={},miss={},cycles=0,gone=0,shown=0}end
hudResetRR()
local HUD_HOSTS={Player_HUD_C=true} -- native HUDs the mod adds its widgets to: only their native children are collapsed
local MOD_HOST_MARKERS={SizeBox_Health=true} -- a native panel with such a child also takes mod widgets later (Ki charge gauge): never collapsed
local function hudPath(fullName)if type(fullName)~='string'then return nil end;return fullName:match('^%S+%s+(.+)$')or fullName end
local function pathOfObj(o)local ok,n=pcall(function()return o:GetFullName()end);if ok then return hudPath(n)end end
local function refindHud(path) -- a fresh handle by path, or nil; the old object is never touched
    if type(path)~='string' or path=='' then return nil end
    local ok,o=pcall(StaticFindObject,path);if not ok or o==nil then return nil end
    if valid(o) then return o end
end
local function keepComponent(comp)
    local ok,keep=pcall(function()
        local owner=comp:GetOwner()
        local name=valid(owner) and owner:GetFullName() or ''
        return name:find('DamagePopUpActor',1,true)~=nil
    end)
    return ok and keep
end
local function hideComponent(comp) -- comp: a handle found in this same pass
    if not valid(comp) or keepComponent(comp) then return end
    local path=pathOfObj(comp);if not path then return end
    if compGone[path] and not compSaved[path] then compSaved[path]=compGone[path];compGone[path]=nil end -- job 2270: keeps the first original
    if not compSaved[path] then compSaved[path]={visible=comp:GetPropertyValue('bVisible'),hidden=comp:GetPropertyValue('bHiddenInGame')} end
    if comp:GetPropertyValue('bHiddenInGame')~=true then comp:SetHiddenInGame(true,false) end
    if comp:GetPropertyValue('bVisible')==true then comp:SetVisibility(false,false) end
end
local function modWidget(o)
    local okN,n=pcall(function()return o:GetFName():ToString()end)
    if okN and type(n)=='string' and n:sub(1,4)=='Goku' then return true end
    local okC,c=pcall(function()return o:GetClass():GetFullName()end)
    return okC and type(c)=='string' and c:find(' /Game/Goku',1,true)~=nil
end
local function shortName(o)local ok,n=pcall(function()return o:GetFName():ToString()end);return ok and type(n)=='string' and n or ''end
local function kidsOf(w) -- the children of a native panel, used at once and never stored; nil for a leaf
    local okN,n=pcall(function()return w:GetChildrenCount()end)
    if not okN or type(n)~='number' or n<=0 then return nil end
    if n>256 then n=256 end
    local out={};for i=0,n-1 do local okC,c=pcall(function()return w:GetChildAt(i)end);if okC and valid(c) then out[#out+1]=c end end
    return out
end
local function modHost(w,depth) -- a native panel that holds a mod widget (or the Ki gauge slot); mod widgets themselves are never entered
    for _,c in ipairs(kidsOf(w) or {}) do
        if modWidget(c) or MOD_HOST_MARKERS[shortName(c)] then return true end
        if depth>0 and modHost(c,depth-1) then return true end
    end
    return false
end
local function collapseNative(widget)
    local path=pathOfObj(widget);if not path then return end
    if hudGone[path] and not hudSaved[path] then hudSaved[path]=hudGone[path];hudGone[path]=nil end -- job 2270: keeps the first original
    if not hudSaved[path] then hudSaved[path]={visibility=widget:GetVisibility()} end
    if widget:GetVisibility()~=1 then widget:SetVisibility(1) end -- ESlateVisibility::Collapsed
end
-- once per F5 on / map change: collapse the native children of a host panel; a native panel holding a mod widget stays open and its own
--  native children are handled the same way (max 3 levels). Mod widgets are skipped without looking inside.
local function hideHostKids(panel,depth)
    for _,c in ipairs(kidsOf(panel) or {}) do
        if not modWidget(c) then
            if depth>0 and kidsOf(c) and modHost(c,2) then hideHostKids(c,depth-1)
            else pcall(collapseNative,c) end
        end
    end
end
local function hideWidget(widget,controller) -- widget: a handle found in this same pass
    if not valid(widget) or not widget:IsInViewport() then return false end
    local key=widget:GetFullName()
    local label=key:lower()
    if label:find('menu',1,true) or label:find('inventory',1,true) or label:find('settings',1,true) or label:find('dialog',1,true) or label:find('loading',1,true) then return true end
    if modWidget(widget) then return true end -- the mod's own widgets (wheels, F1 / F2 / F3 menus, photo / kame menus ...) are never hidden
    local owner=widget:GetOwningPlayer()
    -- Viewport widgets created without an owning player (some quest/marker overlays) are hidden too.
    if valid(owner) and owner:GetFullName()~=controller:GetFullName() then return true end
    local root;pcall(function()local t=widget:GetPropertyValue('WidgetTree');if valid(t) then root=t:GetPropertyValue('RootWidget') end end)
    local cls='';pcall(function()cls=widget:GetClass():GetFName():ToString()end)
    if valid(root) and (HUD_HOSTS[cls] or modHost(root,3)) then
        if modWidget(root) then return true end
        if kidsOf(root) then hideHostKids(root,3) else collapseNative(root) end
        return true
    end
    collapseNative(widget)
    return true
end
-- Claude 2026-11-19 job 1548 HUD_TRAVEL: the saved entries belong to one world; a map change forgets them and, while the HUD stays hidden,
--  the new world is scanned once on the next pass. (job 1640: only strings are forgotten - there are no handles any more.)
Travel.listen(function()hudSaved={};compSaved={};hudPending={};hudSpawned={};hudResetRR();Travel.hudRescan=hudHidden==true end)
-- job 1640: F5 work runs at the engine-tick boundary (not inside a Blueprint's ProcessEvent); own busy flag for the 0.5 s pass
local hudBusy=false
local function hudGameThread(fn,isPass,name) -- job 2270: name for the PERF / SLOW_LOOP report (was the method number '1')
    if isPass then if hudBusy then return end;hudBusy=true end
    local method=EngineTickAvailable and EGameThreadMethod and EGameThreadMethod.EngineTick or nil
    local ok,err=pcall(ExecuteInGameThread,function()
        local okF,why=pcall(fn)
        if isPass then hudBusy=false end
        if not okF then log('HATA F5: '..tostring(why)) end
    end,name or 'hud_f5') -- job 2270: ExecuteInGameThread is Travel.queue(callback,name) here; it picks the engine-tick method itself
    if not ok then if isPass then hudBusy=false end;log('Kuyruk hatasi F5: '..tostring(err)) end
end
local function ensureHudNotify()
    if hudNotify or type(RegisterHook)~='function' then return end
    hudNotify=true
    -- job 1534 NOTIFY_THREAD: game-thread hooks (no NotifyOnNewObject). job 1640: only the object's PATH is kept (looked up again later).
    local ok1,why1=pcall(RegisterHook,'/Script/UMG.UserWidget:AddToViewport',function(self)
        if not hudHidden or #hudPending>=256 then return end
        local ok,p=pcall(function()return hudPath(self:get():GetFullName())end);if ok and p then hudPending[#hudPending+1]={path=p,at=os.clock()} end
    end)
    local ok2,why2=pcall(RegisterHook,'/Script/Engine.GameplayStatics:FinishSpawningActor',function()end,function(_,result)
        if not hudHidden or #hudSpawned>=128 then return end
        local ok,p=pcall(function()return hudPath(result:get():GetFullName())end);if ok and p then hudSpawned[#hudSpawned+1]={path=p,at=os.clock()} end
    end)
    if not ok1 then log('HUD hook AddToViewport: '..(tostring(why1):match('^[^\n]*') or '?')) end
    if not ok2 then log('HUD hook FinishSpawningActor: '..(tostring(why2):match('^[^\n]*') or '?')) end
end
local function hudPlayer()
    local controller=UEHelpers.GetPlayerController()
    if not valid(controller) then return end
    local pawn=controller.Pawn
    local name=valid(pawn) and pawn:GetFullName() or ''
    if not (name:find('MannequinCharacter',1,true) or name:find('BP_Player_C',1,true) or name:find('Dajir_Character_C',1,true)) then return end
    return controller
end
-- F5 off fallback for entries StaticFindObject could not find: one fresh walk of the viewport widgets (mod widgets not entered)
local function freshWalk(fn)
    local function walk(w,depth)
        if modWidget(w) then return end
        fn(w)
        if depth>0 then for _,c in ipairs(kidsOf(w) or {}) do walk(c,depth-1) end end
    end
    for _,uw in pairs(FindAllOf('UserWidget') or {}) do pcall(function()
        if not valid(uw) or not uw:IsInViewport() or modWidget(uw) then return end
        fn(uw)
        local t=uw:GetPropertyValue('WidgetTree');local root=valid(t) and t:GetPropertyValue('RootWidget') or nil
        if valid(root) then walk(root,4) end
    end) end
end
local function restoreHud()
    local saved=hudSaved;hudSaved={}
    for p,s in pairs(hudGone) do if saved[p]==nil then saved[p]=s end end -- job 2270: entries out of the pass are restored too
    local missing=0
    local function put(w,s)pcall(function() if w:GetVisibility()==1 then w:SetVisibility(s.visibility) end end)end
    for path,s in pairs(saved) do
        local w=refindHud(path)
        if w then put(w,s);saved[path]=nil else missing=missing+1 end
    end
    if missing>0 then pcall(freshWalk,function(w)local p=pathOfObj(w);local s=p and saved[p];if s then saved[p]=nil;put(w,s) end end) end
    local comps=compSaved;compSaved={}
    for p,s in pairs(compGone) do if comps[p]==nil then comps[p]=s end end -- job 2270
    for path,s in pairs(comps) do
        local c=refindHud(path)
        if c then pcall(function()
            if s.hidden==false then c:SetHiddenInGame(false,false) end
            if s.visible==true then c:SetVisibility(true,false) end
        end) end
    end
    hudPending={};hudSpawned={}
    hudResetRR() -- job 2270
end
local function fullHudScan()
    local controller=hudPlayer();if not controller then return end
    for _,widget in pairs(FindAllOf('UserWidget') or {}) do pcall(hideWidget,widget,controller) end
    for _,comp in pairs(FindAllOf('WidgetComponent') or {}) do pcall(hideComponent,comp) end
end
-- Claude 2026-11-22 job 2270 HUD_F5_BUDGET (user 15:03 'f5'e bastiktan sonra takilmalar oldu, tekrar basinca gitti'; log: while F5 hid
--  the HUD every 0.5 s pass took ~280 ms on the game thread = 'SLOW_LOOP 1 (key/queue) 278 ms' + FACE_GAP / FACE_CADENCE gaps). The old
--  pass looked up EVERY saved widget / WidgetComponent again (StaticFindObject + IsValid + GetVisibility / GetPropertyValue each) and every
--  object spawned / added meanwhile, all in one round; entries of destroyed objects stayed in the lists and were looked up (in vain)
--  forever. Now one pass:
--  * runs every 0.2 s (was 0.5 s) and checks at most HUD_PASS_MAX widgets + HUD_PASS_MAX components (round robin over the saved lists) and stops after HUD_PASS_BUDGET
--    seconds; the next pass continues where it stopped (a widget the game shows again is collapsed again within a few passes);
--  * checks the 'hot' entries (that the game made visible again at least once) first, every pass;
--  * moves an entry that cannot be found 3 times in a row out of the pass (to hudGone / compGone: F5 off still restores them);
--  * handles at most HUD_NEW_MAX spawned actors + HUD_NEW_MAX new viewport widgets; the rest waits for the next pass.
--  Still no UObject handle is kept (job 1640 F5_SAFE): only paths (strings) and numbers.
local enforceHud,hudPerfReport -- job 2270: helpers below stay inside the do block (main chunk local limit)
do
local HUD_PASS_MAX=32      -- saved lookups per list per 0.2 s pass
local HUD_PASS_BUDGET=0.0025 -- seconds of game-thread time per list per pass (checked after every entry, at least 4 entries)
local HUD_HOT_MAX=24       -- hot entries checked first, every pass
local HUD_NEW_MAX=12       -- spawned actors / new viewport widgets per pass
local HUD_MISS_LIMIT=3     -- not found this many passes in a row -> out of the pass (kept for F5 off)
local function hudKeys(t)local out={};for k in pairs(t) do out[#out+1]=k end;return out end
-- one budgeted round-robin step over a saved list; check(path,s) -> 'found' / 'shown' (was visible again, fixed) / nil (not found)
local function hudStep(rr,saved,gone,check,t0)
    local done=0
    -- hot entries first (the game made them visible again before); the ones over HUD_HOT_MAX wait for their round-robin turn
    local hn,seen=0,{}
    for path in pairs(rr.hot) do
        if hn>=HUD_HOT_MAX then break end
        hn=hn+1
        local s=saved[path]
        if not s then rr.hot[path]=nil
        else
            local r=check(path,s);done=done+1;seen[path]=true
            if r==nil then rr.hot[path]=nil end
        end
    end
    -- round robin over the saved list (the key list is rebuilt when one cycle is through, so new entries join the next cycle)
    if rr.i>#rr.keys then rr.keys=hudKeys(saved);rr.i=1;rr.cycles=rr.cycles+1 end
    local n=0
    while rr.i<=#rr.keys and n<HUD_PASS_MAX do
        local path=rr.keys[rr.i];rr.i=rr.i+1
        local s=saved[path]
        if s and not seen[path] then
            n=n+1;done=done+1
            local r=check(path,s)
            if r==nil then
                local m=(rr.miss[path] or 0)+1
                if m>=HUD_MISS_LIMIT then rr.miss[path]=nil;saved[path]=nil;gone[path]=s;rr.gone=rr.gone+1 else rr.miss[path]=m end
            else
                rr.miss[path]=nil
                if r=='shown' then rr.hot[path]=true;rr.shown=rr.shown+1 end
            end
            if n>=4 and os.clock()-t0>=HUD_PASS_BUDGET then break end
        end
    end
    return done
end
local hudPerf={passes=0,sum=0,max=0,maxLookups=0,at=os.clock()}
function hudPerfReport(force)
    local now=os.clock()
    if not force and now-hudPerf.at<10 then return end
    if hudPerf.passes>0 then
        local nW,nC=0,0;for _ in pairs(hudSaved) do nW=nW+1 end;for _ in pairs(compSaved) do nC=nC+1 end
        local gW,gC=0,0;for _ in pairs(hudGone) do gW=gW+1 end;for _ in pairs(compGone) do gC=gC+1 end
        log(string.format('HUD_F5 PERF %d passes avg %.1f ms max %.1f ms (max %d lookups) | widgets %d (+%d gone) comps %d (+%d gone) pending %d spawned %d | re-shown %d/%d (job 2270)',
            hudPerf.passes,hudPerf.sum*1000/hudPerf.passes,hudPerf.max*1000,hudPerf.maxLookups,nW,gW,nC,gC,#hudPending,#hudSpawned,hudRRw.shown,hudRRc.shown))
    end
    hudPerf.passes=0;hudPerf.sum=0;hudPerf.max=0;hudPerf.maxLookups=0;hudPerf.at=now
end
local function checkWidget(path,s)
    local w=refindHud(path);if not w then return nil end
    local shown=false
    pcall(function() if w:GetVisibility()~=1 then w:SetVisibility(1);shown=true end end)
    return shown and 'shown' or 'found'
end
local function checkComp(path,s)
    local c=refindHud(path);if not c then return nil end
    local shown=false
    pcall(function()
        if c:GetPropertyValue('bHiddenInGame')~=true then c:SetHiddenInGame(true,false);shown=true end
        if c:GetPropertyValue('bVisible')==true then c:SetVisibility(false,false);shown=true end
    end)
    return shown and 'shown' or 'found'
end
-- Cheap periodic pass while hidden (game thread): a budgeted part of the saved entries + a few objects created meanwhile. No tree walk.
function enforceHud()
    if not hudHidden or Travel.blocked() then return end
    local controller=hudPlayer();if not controller then return end
    local t0=os.clock()
    if Travel.hudRescan then Travel.hudRescan=false;pcall(fullHudScan) end -- job 1548 HUD_TRAVEL
    local looked=hudStep(hudRRw,hudSaved,hudGone,checkWidget,t0)
    looked=looked+hudStep(hudRRc,compSaved,compGone,checkComp,os.clock()) -- own budget: components never starve behind widgets
    local now=os.clock()
    if #hudSpawned>0 then -- job 1534: WidgetComponents of the actors spawned while hidden (job 2270: max HUD_NEW_MAX per pass)
        local wc=StaticFindObject('/Script/UMG.WidgetComponent');local list=hudSpawned;hudSpawned={}
        local n=0
        for _,s in ipairs(list) do
            if now-s.at<=2 then
                if n>=HUD_NEW_MAX then hudSpawned[#hudSpawned+1]=s
                elseif valid(wc) then
                    n=n+1;looked=looked+1
                    local a=refindHud(s.path);if a then pcall(function()
                        local items=a:K2_GetComponentsByClass(wc)
                        local function addC(c)local ok,x=pcall(function()return c:get()end);if ok and x then c=x end;if valid(c) then pcall(hideComponent,c) end end
                        if type(items)=='table' and type(items.ForEach)~='function' then for _,c in pairs(items) do addC(c) end elseif items then items:ForEach(function(_,c)addC(c)end) end
                    end) end
                end
            end
        end
    end
    local keep={}
    local n=0
    for _,item in ipairs(hudPending) do
        if n>=HUD_NEW_MAX then if now-item.at<5 then keep[#keep+1]=item end
        else
            n=n+1;looked=looked+1
            local done=true
            local w=refindHud(item.path)
            if w then local ok,r=pcall(hideWidget,w,controller);if ok and r==false and now-item.at<5 then done=false end
            elseif now-item.at<5 then done=false end
            if not done then keep[#keep+1]=item end
        end
    end
    hudPending=keep
    local d=os.clock()-t0
    hudPerf.passes=hudPerf.passes+1;hudPerf.sum=hudPerf.sum+d
    if d>hudPerf.max then hudPerf.max=d;hudPerf.maxLookups=looked end
    hudPerfReport(false)
end
end
local function syncHud()
    if hudHidden then ensureHudNotify();fullHudScan() else restoreHud() end
end
do local okC,C=pcall(require,'goku_ssj4_cine');if okC and type(C)=='table'then C.hudApi={hidden=function()return hudHidden end,set=function(v)hudGameThread(function()if hudHidden~=(v==true)then hudHidden=(v==true);syncHud();log('HUD '..(hudHidden and 'gizli' or 'gorunur')..' (SSJ4 sahnesi)')end end,false,'hud_ssj4cine')end}end end -- CLAUDE 2750 SSJ4_CINE: the scene hides the HUD with the F5 mechanism and restores the previous state
if type(LoopAsync)=='function' then
    LoopAsync(200,function() -- job 2270: small budgeted passes, more often (was one full pass every 500 ms)
        if hudHidden then hudGameThread(enforceHud,true,'hud_f5_pass') end
        return false
    end)
end

-- HUD shortcut freed when aura moved to F4; use game-thread visibility handling.
-- Claude 2026-10-29 (user 17:29): HUD toggle moved from F10 to F5.
;(function(f)local okKB,KB=pcall(require,'goku_keybinds');if okKB then return KB.reg('hud',f)end;return RegisterKeyBind(Key.F5,f)end)(function() -- CLAUDE 2650 KEYBINDS (no file = F5)
    if Travel.cameraActive() or Travel.blocked() then return end
    hudGameThread(function()
        if Travel.cameraActive() or Travel.blocked() then return end
        local t0=os.clock()
        pcall(hudPerfReport,true) -- job 2270: the pass numbers of this F5 period
        hudHidden=not hudHidden
        syncHud()
        log('HUD '..(hudHidden and 'gizli' or 'gorunur')..' (F5) '..string.format('%.0f ms',(os.clock()-t0)*1000))
    end,false,'hud_f5_toggle')
end)
-- Claude 2026-11-20 job 1920 BATTLE_DAMAGE_F7 (user: 'ayni ayari f7 tusuna ata'): the old F11 toggle 'Savas hasarli kiyafet (DBSZ)' (v30,
--  shelved by job 1402b) is back, now on F7 and on by default (no Mods/GokuMod/battle_damage_enable.txt needed; F11 is not bound any more,
--  battleDamageAllowed() above is unused). F7 switches the CURRENT form's Original costume to its DBSZ battle damaged version and back
--  (same meshes as F11: extraFormAssets <form>_Damaged / /Game/GokuForms/<form>_Damaged). Ignored while photo mode / the debug camera is open
--  (photo mode uses F7 for its scene editor), while a transformation runs and while the ALTERNATIF Goku body is worn (it has its own torn
--  costumes in F2). Forms without damaged assets (SSJ4, Broly / Vegeta characters, ...) keep the clean mesh (damagedFor). The long-fight
--  automatic tear of goku_world_fun (job 900 battledamage) stays shelved. Toasts through Mods/GokuKameMenu/toast.txt (TR / EN in goku_lang).
local function bdToast(text)pcall(function()local f=io.open('Mods/GokuKameMenu/toast.txt','a');if f then f:write(text..'|.95,.75,.45|3\n');f:close()end end)end
local function bdAltBody(form,flight)
    local okA,AB=pcall(require,'goku_altbody');if not(okA and type(AB)=='table'and AB.pick)then return false end
    local okP,am=pcall(AB.pick,form,flight);return okP and am~=nil
end
local function battleDamageKey()
    if Travel.cameraRefresh()then return end -- game thread: photo mode / camera opened since the key press
    if valid(runtimeLibrary) and runtimeLibrary:GetPropertyValue('bIsFullyLoaded') then
        bdToast('Donusum suruyor: bitince F7 tekrar bas');log('Kiyafet: donusum bitince F7 tekrar bas.');return
    end
    if state and bdAltBody(state.form,state.flightSkeleton)then
        bdToast('Alternatif vucut acik: F7 savas hasari bu vucutta yok (yirtik kostumler F2 menusunde)');log('Kiyafet: F7 yok sayildi (alternatif vucut acik)');return
    end
    do local auto=autoTorn() -- job 2472: F7 on a costume torn by HP = clean until the next HP drop; on a clean one = torn (old toggle)
        if damagedClothes or auto then damagedClothes=false;if auto then local B=bdOrig();if B and B.forceClean then pcall(B.forceClean)end end else damagedClothes=true end
    end
    if state and state.damaged~=damagedFor(state.form) then applyForm(state,state.form) end
    pcall(function()require('goku_cloth_cue').cue('f7')end) -- Claude 2026-11-21 job 2131 DB_CLOTH: F7 torn costume on / off = one clothing sound (SESLER DRAGON BALL only)
    local text='Savas hasarli kiyafet: '..(damagedClothes and 'ACIK' or 'KAPALI')
    if damagedClothes and state then
        if not damagedFor(state.form)then text=text..' (bu formda yok)'
        elseif wardrobeAPI and wardrobeAPI.selected and wardrobeAPI.selected()~='Original'then text=text..' (Orijinal kostumde gorunur)' end
    end
    bdToast(text);log('Kiyafet '..(damagedClothes and 'DBSZ battle damage' or 'normal')..' (F7; form '..tostring(state and state.form)..')')
end
;(function(f)local okKB,KB=pcall(require,'goku_keybinds');if okKB then return KB.reg('battleDamage',f)end;return RegisterKeyBind(Key.F7,f)end)(function() -- CLAUDE 2650 KEYBINDS (no file = F7)
    if Travel.cameraActive()then return end -- input thread: cached flag only (job 1534)
    schedule(battleDamageKey)
end)
;(function(f)local okKB,KB=pcall(require,'goku_keybinds');if okKB then return KB.reg('aura',f)end;return RegisterKeyBind(Key.F4,f)end)(function() -- CLAUDE 2650 KEYBINDS (no file = F4)
    if Travel.cameraActive()then return end
    schedule(function()
        auraEnabled=not auraEnabled
        pcall(function()ModRef:SetSharedVariable('GokuAuraF4',auraEnabled and 'on' or 'off')end) -- CLAUDE 2221 F4_BODYFIRE
        -- Claude 2026-10-18: F10 also silences the charge (recharge) aura sound
        pcall(function()require('ki_charge_audio').muted=not auraEnabled end)
        if kiAudio and not auraEnabled then kiAudio.stop() end
        if state then updateAura(state) end
        log('Aura sesi '..(auraEnabled and 'acik' or 'kapali'))
    end)
end)
-- Claude 2026-11-20 job 1750 COMPANION_AURA (user 20.11 'numpad 3 teki herolarinda auralari olucak ... f4 ... parlaklik ayarlari da bizim
--  ayarladigimiz kisimla ayni olucak'): every Numpad 3 hero gets this aura (goku_companion_aura.lua, same dbszAura module and AURA settings);
--  F4 (auraEnabled) and the menu / cinematic quiet of the player switch theirs too. Delete this block to undo.
do local ok,m=pcall(require,'goku_companion_aura')
    if ok then local okS,why=pcall(m.start,{aura=SZ_ONLY_AURA and dbszAura or nil,enabled=function()return auraEnabled==true end,
        paused=function()return state~=nil and(state.menuQuiet==true or state.cinematicQuiet==true)end,log=log,travel=Travel})
        if not okS then log('COMPANION_AURA start: '..tostring(why))end
    else log('COMPANION_AURA module: '..tostring(m))end
end
-- Claude 2026-11-22 job 2230 AURA_LIGHT (user-approved 22.11 01:15, diagrams aura_isik_mesafe.png / aura_isik_akici.png): the player's aura lights the
--  surroundings with ONE movable point light in the aura colour (goku_aura_light.lua: flame flicker, breathing, body slide, spring follow,
--  transformation flash; legacy falloff exponent 2, no shadows; 33 ms game-thread loop). It reads this file's state (dbszAura phase / form),
--  auraEnabled (F4), the menu / cinematic quiet and AYARLAR > AURA > AURA ISIGI. No new top-level local. Delete this block to undo.
do local ok,m=pcall(require,'goku_aura_light')
    if ok and type(m)=='table' then local okS,why=pcall(m.start,{state=function()return state end,enabled=function()return auraEnabled==true end,
        paused=function()return state~=nil and(state.menuQuiet==true or state.cinematicQuiet==true)end,wanted=function()return wanted==true end,
        ready=function()return runtimeReady==true end,controller=function()return UEHelpers.GetPlayerController()end,aura=dbszAura,valid=valid,log=log,travel=Travel})
        if not okS then log('AURA_LIGHT start: '..tostring(why))end
    else log('AURA_LIGHT module: '..tostring(m))end
end
-- Claude 2026-10-18 (crash 20:28 during fast travel from the in-game menu, null read inside the game's own
-- ProcessEvent): while the native in-game menu is open (map / fast travel / skills) nothing of ours stays
-- attached to the player - costume body actor, aura/spark components, charge and voice sounds are released.
local gameMenuPath='/Game/AdvancedLocomotionV3/Blueprints/InGameMenuWidget.InGameMenuWidget_C'
local gameMenu,gameMenuNotify,gameMenuRetry,gameMenuScan=nil,false,0,0
local function gameMenuOpen()
    -- Claude 2026-11-19 job 1548 MENU_HOOK (scan #6): no NotifyOnNewObject (it can fire on the async loading thread = Lua off the game
    --  thread); the game-thread UserWidget:AddToViewport hook picks the menu up every time it opens. FindFirstOf below stays the fallback.
    if not gameMenuNotify and os.time()>=gameMenuRetry and type(RegisterHook)=='function' then
        gameMenuRetry=os.time()+5;gameMenuNotify=true
        local ok,why=pcall(RegisterHook,'/Script/UMG.UserWidget:AddToViewport',function(self)
            pcall(function()local w=self:get();if w and w:GetClass():GetFName():ToString()=='InGameMenuWidget_C' then gameMenu=w end end)
        end)
        if not ok then log('MENU hook AddToViewport: '..(tostring(why):match('^[^\n]*') or '?')) end
    end
    if not valid(gameMenu) and os.clock()>=gameMenuScan then
        gameMenuScan=os.clock()+20 -- Claude: FindFirstOf walks every object; rare fallback only
        pcall(function()local m=FindFirstOf('InGameMenuWidget_C');if valid(m) then gameMenu=m end end)
    end
    if not valid(gameMenu) then return false end
    local ok,open=pcall(function()return gameMenu:IsInViewport()end)
    return ok and open==true
end
local function quietForMenu(active)
    if active.menuQuiet then return end
    active.menuQuiet=true
    if wardrobeBody then pcall(wardrobeBody.stop,true) end
    pcall(stopAura,active,false)
    if kiAudio then pcall(kiAudio.stop) end
    pcall(gokuVoice.stop)
    log('Oyun menusu acik: kostum/aura/ses birakildi (harita gecisi korumasi)')
end
local sparkQueued=false
Travel.listen(function()sparkQueued=false;gameMenu=nil end)
if type(LoopAsync)=='function' then
    LoopAsync(16,function()
        if(SZ_ONLY_AURA and not SPARKS_WITH_SZ)or sparkQueued or not runtimeReady or not wanted or not state or not auraEnabled or cinematicAvatar and cinematicAvatar.active()then return false end
        if not sparkForms[sharedAura.donors[state.form]or state.form] and not state.sparkPool then return false end
        sparkQueued=true
        local queued=pcall(function()ExecuteInGameThread(function()
            local ok,why=pcall(function()
                local active=state
                if not wanted or not active or not valid(active.actor) or active.actor:IsActorBeingDestroyed() or not valid(active.component) then return end
                local controller=UEHelpers.GetPlayerController()
                if not valid(controller) or not valid(controller.Pawn) or controller.Pawn:GetFullName()~=active.actorName then return end
                maintainSSJ2Sparks(active)
            end)
            sparkQueued=false
            if not ok then
                if state then state.sparkRetryAt=os.time()+5 end
                log('SSJ2 spark update: '..tostring(why))
            end
        end)end)
        if not queued then sparkQueued=false end
        return false
    end)
    -- job 1241 (user 09:53): F1 in GokuMod toggles the 9 DAYS original character. vanilla.txt "1" = restore the native mesh,
    -- materials and anim class (restore path, which also stops our auras / voice); "0" = our hero comes back on the next tick.
    local vanillaOn=false
    LoopAsync(500,function()
        local f=io.open('Mods/GokuVisualPreview/vanilla.txt','r');local v=f and f:read('*l');if f then f:close()end
        local on=(v~=nil and v:match('^1')~=nil)
        if on==vanillaOn then return false end
        vanillaOn=on
        if on then
            wanted=false
            schedule(function()if state then restore('F1: 9 Days karakteri')end;parked={};parkedOrder={}end)
            log('VANILLA: 9 Days karakteri (Goku gorunumu kapali)')
        else
            wanted=true;nextRetry=0
            log('VANILLA kapandi: mod karakteri geri geliyor')
        end
        return false
    end)
    do local okF,whyF=pcall(function() -- job 2193 PAWN_FAST: 16 ms game-thread pawn watch (see goku_pawn_fast.lua)
        pawnFast=require('goku_pawn_fast').new{log=log,travel=Travel,valid=valid,controller=function()return UEHelpers.GetPlayerController()end,
            wanted=function()return wanted end,ready=function()return runtimeReady end,menuOpen=gameMenuOpen,state=function()return state end,
            parked=function()return parked end,eligible=function()return(pcall(player))end,handoff=handoff}
        pawnFast.start()
    end);if not okF then pawnFast=nil;log('PAWN_FAST unavailable: '..tostring(whyF))end end
    LoopAsync(120,function()
        if runtimeReady and wings then local ok,e=pcall(wings.tick,log,state);if not ok then log('Wings sync: '..tostring(e))end end -- job 2390 WING_FORM: + state (form colour of FORMA GORE wings)
        if not runtimeReady or pending or (not wanted and not next(parked)) then return false end
        if not state and os.time()<nextRetry then return false end
        schedule(function()
            if gameMenuOpen() then
                if state then quietForMenu(state) end -- KEEP_BODY: menu keeps Goku body; LoadMap guard handles travel
                return
            end
            if not wanted then
                local controller=UEHelpers.GetPlayerController()
                local pawn=valid(controller) and controller.Pawn or nil
                if valid(pawn) and not pawn:IsActorBeingDestroyed() and parked[pawn:GetFullName()] then
                    local flying=pawn:GetFullName():find('Dajir_Character_C',1,true)~=nil
                    local component=pawn:GetPropertyValue(flying and 'VisualMesh' or 'Mesh')
                    if valid(component) then resumeSnapshot(pawn,component) end
                end
                return
            end
            if not state then
                nextRetry=os.time()+2
                local ok,why=pcall(enable)
                if not ok then log('Gecis bekleniyor: '..tostring(why)) end
                return
            end
            local controller=UEHelpers.GetPlayerController()
            if not valid(state.actor) or state.actor:IsActorBeingDestroyed() or not valid(state.component) or not valid(controller) then
                parkCurrent();return
            end
            local pawn=controller.Pawn
            if not valid(pawn) or pawn:GetFullName()~=state.actorName then
                log('PAWN GECISI: '..state.actorName..' -> '..(valid(pawn) and pawn:GetFullName() or 'yok'))
                if valid(pawn) then handoff() else parkCurrent() end
                return
            end
            if gameMenuOpen() then quietForMenu(state);return end
            if state.menuQuiet then state.menuQuiet=nil;log('Oyun menusu kapandi: gorunum geri yukleniyor') end
            if cinematicAvatar then
                cinematicAvatar.sync(state)
                if cinematicAvatar.active()then
                    if not state.cinematicQuiet then
                        state.cinematicQuiet=true
                        if wardrobeBody then pcall(wardrobeBody.stop,true)end
                        pcall(stopAura,state,false);if kiAudio then pcall(kiAudio.stop)end;pcall(gokuVoice.stop)
                    end
                    return
                end
                state.cinematicQuiet=nil
            end
            changeForm(state)
            if blackFaceBinding then
                local ok,why=pcall(blackFaceBinding.update,state)
                if not ok and not state.blackFaceBindError then state.blackFaceBindError=true;log('BLACK_FACE_BIND check '..tostring(why))end
            end
            maintainHidden(state)
            updateAura(state)
            do local okT,TP=pcall(require,'goku_tail_phys');if okT and type(TP)=='table'and TP.sync then TP.sync(state,applyForm,log)end end -- job 1440b TAIL_PHYS
            do local okW,WD=pcall(require,'goku_wounds');if okW and type(WD)=='table'and WD.sync then local okS,e=pcall(WD.sync,state,log);if not okS then log('WOUNDS '..tostring(e))end end end -- job 2003 GOKU_WOUNDS
            if not state.poseReported and LOG_VERBOSE then -- LOG_FILTER: socket probe only for verbose logs
                state.poseReported=true
                local ok,why=pcall(function()
                    local t=state.component:GetSocketTransform(FName('neck_01'),2)
                    local p=t.Translation
                    log(string.format('CIZICI TANISI: NECK yerel=(%.3f,%.3f,%.3f) materyal=%d',p.X,p.Y,p.Z,state.component:GetNumMaterials()))
                    for _,name in ipairs({'clavicle_l','upperarm_l','lowerarm_l','hand_l','index_01_l','index_03_l'}) do
                        local transform=state.component:GetSocketTransform(FName(name),2)
                        local v=transform.Translation;local q=transform.Rotation
                        log(string.format('KOL POZU %s p=(%.3f,%.3f,%.3f) q=(%.6f,%.6f,%.6f,%.6f)',name,v.X,v.Y,v.Z,q.X,q.Y,q.Z,q.W))
                    end
                end)
                if not ok then log('Tani okunamadi: '..tostring(why)) end
            end
        end)
        return false
    end)
end
schedule(function()
    local library=asset('/Game/GokuForms/Runtime/GokuAssetLibrary.GokuAssetLibrary')
    local class=StaticFindObject('/Script/Engine.ObjectLibrary')
    assert(valid(class) and type(StaticConstructObject)=='function','Object library API unavailable')
    -- RF_MarkAsRootSet from Engine 5.0 ObjectMacros.h. One bounded library
    -- owns all meshes/animations across pawn destruction and garbage collection.
    runtimeLibrary=StaticConstructObject(class,library:GetOuter(),FName('GokuRuntimeLibraryV22'),0x80,0,false,false,library)
    assert(valid(runtimeLibrary),'Could not retain Goku asset dependencies')
    local ccSource=asset('/Game/GokuCC/Runtime/GokuCCLibrary.GokuCCLibrary')
    local ccRetained=StaticConstructObject(class,ccSource:GetOuter(),FName('GokuCCRetained'),0x80,0,false,false,ccSource)
    assert(valid(ccRetained),'CC Goku retention failed')
    local blackSource=asset('/Game/GokuBlack/Runtime/GokuBlackLibrary.GokuBlackLibrary')
    local blackLibrary=StaticConstructObject(class,blackSource:GetOuter(),FName('GokuBlackRetained'),0x80,0,false,false,blackSource)
    assert(valid(blackLibrary),'Goku Black retention failed')
    -- Black face/eye shadow visibility: unique assets, explicit startup cache route.
    local faceFixOK,faceFixWhy=pcall(function()
        local src=asset('/Game/GokuBlackFaceCompat/Runtime/GokuBlackFaceCompatLibrary.GokuBlackFaceCompatLibrary')
        blackFaceFixLibrary=StaticConstructObject(class,src:GetOuter(),FName('GokuBlackFaceFixRetained'),0x80,0,false,false,src)
        assert(valid(blackFaceFixLibrary),'Black face fix retention failed')
        local count=0
        for original,replacement in pairs(require('goku_black_face_fix'))do
            local mat=StaticFindObject(replacement);assert(valid(mat),'missing face material '..replacement)
            assetCache[original]=mat;assetCache[replacement]=mat;count=count+1
        end
        return count
    end)
    log('BLACK_FACE_FIX '..(faceFixOK and ('ready: '..tostring(faceFixWhy)..' explicitly bound face/eye materials')or ('off: '..tostring(faceFixWhy))))
    preparePowerMarkers(class)
    local af6Source=asset('/Game/GokuAF6/Runtime/GokuAF6Library.GokuAF6Library')
    af6RuntimeLibrary=StaticConstructObject(class,af6Source:GetOuter(),FName('GokuAF6Retained'),0x80,0,false,false,af6Source)
    assert(valid(af6RuntimeLibrary),'AF6 retention failed')
    local blue4Source=asset('/Game/GokuBlue4/Runtime/GokuBlue4Library.GokuBlue4Library')
    blue4RuntimeLibrary=StaticConstructObject(class,blue4Source:GetOuter(),FName('GokuBlue4Retained'),0x80,0,false,false,blue4Source)
    assert(valid(blue4RuntimeLibrary),'Blue4 retention failed')
    local udSource=asset('/Game/GokuUltraDivine/Runtime/GokuUltraDivineLibrary.GokuUltraDivineLibrary')
    ultraDivineRuntimeLibrary=StaticConstructObject(class,udSource:GetOuter(),FName('GokuUltraDivineRetained'),0x80,0,false,false,udSource)
    assert(valid(ultraDivineRuntimeLibrary),'Ultra Divine retention failed')
    local ssj5Source=asset('/Game/GokuSSJ5/Runtime/GokuSSJ5Library.GokuSSJ5Library')
    ssj5RuntimeLibrary=StaticConstructObject(class,ssj5Source:GetOuter(),FName('GokuSSJ5Retained'),0x80,0,false,false,ssj5Source)
    assert(valid(ssj5RuntimeLibrary),'SSJ5 retention failed')
    pcall(function()local s=asset('/Game/GokuSSJ7/Runtime/GokuSSJ7Library.GokuSSJ7Library');gokuSSJ7Retained=StaticConstructObject(class,s:GetOuter(),FName('GokuSSJ7Retained'),0x80,0,false,false,s)end) -- Claude 2026-10-29 Goku SSJ7
    pcall(function()local s=asset('/Game/GokuAFReal/Runtime/GokuAFRealLibrary.GokuAFRealLibrary');rawset(_G,'GokuAFRealRetained',StaticConstructObject(class,s:GetOuter(),FName('GokuAFRealRetained'),0x80,0,false,false,s))end) -- job 1413b GOKU_AF_REAL
    pcall(function()local s=asset('/Game/GokuAFFix/Runtime/GokuAFFixLibrary.GokuAFFixLibrary');rawset(_G,'GokuAFFixRetained',StaticConstructObject(class,s:GetOuter(),FName('GokuAFFixRetained'),0x80,0,false,false,s))end) -- job 1426c GOKU_AF_FIX
    local extraSource=asset('/Game/GokuExtraForms/Runtime/GokuExtraLibrary.GokuExtraLibrary')
    extraRuntimeLibrary=StaticConstructObject(class,extraSource:GetOuter(),FName('GokuExtraRetained'),0x80,0,false,false,extraSource)
    assert(valid(extraRuntimeLibrary),'Extended form retention failed')
    -- Claude 2026-10-23: gokuss3 SSJ3 transformation clips, retained at startup like every other form asset (optional pack).
    local ss3Ok,ss3Why=pcall(function()
        local s=asset('/Game/GokuSSJ3Cine/Runtime/GokuSSJ3CineLibrary.GokuSSJ3CineLibrary')
        ss3Cine.library=StaticConstructObject(class,s:GetOuter(),FName('GokuSSJ3CineRetained'),0x80,0,false,false,s)
        assert(valid(ss3Cine.library),'retention failed')
        for _,k in ipairs({'ALS','Flight'}) do for _,n in ipairs({'SS3MOD_Base2SSJ3_Body','SS3MOD_SSJ3_Arrival'}) do
            local p=ss3Cine.A..k..'/'..n..'.'..n;local o=StaticFindObject(p);assert(valid(o),'missing '..p);assetCache[p]=o
        end end
        ss3Cine.ready=true
        -- v7: optional scene audio pack GokuSSJ3Audio_P
        pcall(function()
            local a=asset('/Game/GokuSSJ3Cine/Audio/GokuSSJ3AudioLibrary.GokuSSJ3AudioLibrary')
            ss3Cine.audioLibrary=StaticConstructObject(class,a:GetOuter(),FName('GokuSSJ3AudioRetained'),0x80,0,false,false,a)
            for k,n in pairs({scene='SS3MOD_SceneAudio',arrival='SS3MOD_ArrivalVoice'}) do local p='/Game/GokuSSJ3Cine/Audio/'..n..'.'..n;local o=StaticFindObject(p);if valid(o) then ss3Cine.audio[k]=o;assetCache[p]=o end end
            ss3Cine.backMesh=StaticFindObject('/Game/GokuSSJ3Cine/FX/SM_SS3Backdrop.SM_SS3Backdrop');ss3Cine.backMat=StaticFindObject('/Game/GokuSSJ3Cine/FX/M_SS3Backdrop.M_SS3Backdrop')
        end)
        log('SS3CINE audio '..(valid(ss3Cine.audio.scene) and 'ready' or 'missing'))
    end)
    log('SS3CINE '..(ss3Ok and 'ready: gokuss3 SSJ3 transformation clips' or ('off: '..tostring(ss3Why))))
    -- v11: optional Goku (Mid) SSJ pack GokuMidSSJ_P
    local gmOk,gmWhy=pcall(function()
        local s=asset('/Game/GokuMidSSJ/Runtime/GokuMidSSJLibrary.GokuMidSSJLibrary')
        gmSSJ.library=StaticConstructObject(class,s:GetOuter(),FName('GokuMidSSJRetained'),0x80,0,false,false,s)
        assert(valid(gmSSJ.library),'retention failed')
        for _,k in ipairs({'ALS','Flight'}) do for _,n in ipairs({'GMSSJ_Intro','GMSSJ_Arrival'}) do
            local p=gmSSJ.A..k..'/'..n..'.'..n;local o=StaticFindObject(p);assert(valid(o),'missing '..p);assetCache[p]=o
        end end
        gmSSJ.audio=StaticFindObject('/Game/GokuMidSSJ/Audio/GMSSJ_SceneAudio.GMSSJ_SceneAudio')
        gmSSJ.ready=true
    end)
    log('GMSSJ '..(gmOk and 'ready: Goku (Mid) SSJ transformation' or ('off: '..tostring(gmWhy))))
    -- Claude 2026-10-23: muscular body meshes (optional packs GokuMidBody_P + GokuMidBodyBlack_P), retained at startup.
    local midOk,midWhy=pcall(function()
        local n=0;midBody.libraries={}
        for _,set in ipairs({{'GokuMidBodyLibrary','goku_midbody_map'},{'GokuMidBodyBlackLibrary','goku_midbody_map_black'}}) do
            local ok,why=pcall(function()
                local s=asset('/Game/GokuMidBody/Runtime/'..set[1]..'.'..set[1])
                local keep=StaticConstructObject(class,s:GetOuter(),FName(set[1]..'Retained'),0x80,0,false,false,s)
                assert(valid(keep),'retention failed');midBody.libraries[#midBody.libraries+1]=keep
                for orig,new in pairs(require(set[2])) do local o=StaticFindObject(new);if valid(o) then midBody.map[orig]=o;assetCache[new]=o;n=n+1 end end
            end)
            if not ok then log('MIDBODY '..set[1]..' off: '..tostring(why)) end
        end
        assert(n>0,'no muscular meshes loaded');midBody.ready=true;midBody.count=n
    end)
    -- v6 (user 19:29): second set GokuFace2_P / goku_face_map2 (Black God / UI / MUI faces by proximity), each set optional
    for _,set in ipairs({{'GokuFaceLibrary','goku_face_map'},{'GokuFaceLibrary2','goku_face_map2'},{'GokuFaceLibrary3','goku_face_map3'}}) do local faceOk,faceWhy=pcall(function() -- CLAUDE FACE_FIX b8 (fixed job 2903): third set (Goku SSJ6 / Primal / SSJ7 / AF / Ultra Divine / TB SSJ4 + heads)
        local s=asset('/Game/GokuFace/Runtime/'..set[1]..'.'..set[1])
        local keep=StaticConstructObject(class,s:GetOuter(),FName(set[1]..'Retained'),0x80,0,false,false,s)
        assert(valid(keep),'retention failed');midBody[set[1]]=keep;local fm=require(set[2]);local n=0
        for _,k in ipairs({'face','faceMuscle'}) do for orig,new in pairs(fm[k] or {}) do local p,sl=new,nil;if type(new)=='table' then p,sl=new[1],new[2] end;local o=StaticFindObject(p);if valid(o) then midBody[k][orig]=o;assetCache[p]=o;n=n+1;if sl then midBody.slots[o:GetFullName()]=sl end end end end
        return n
    end)
    log('FACEMESH '..set[1]..' '..(faceOk and ('ready: '..tostring(faceWhy)..' meshes with DBSZ face morphs') or ('off: '..tostring(faceWhy)))) end
    do local okT,TP=pcall(require,'goku_tail_phys');if okT and type(TP)=='table'then pcall(TP.preload,asset,class,log)else log('TAIL_PHYS module: '..tostring(TP))end end -- job 1440b TAIL_PHYS (ZZ_GokuTailPhys_P)
    do local okA,AB=pcall(require,'goku_altbody');if okA and type(AB)=='table'then pcall(AB.preload,asset,class,log)else log('ALTBODY module: '..tostring(AB))end end -- Claude 2026-11-20 job 1822 GOKU_ALTBODY (ZZ_GokuAltBody_P)
    do local okW,WD=pcall(require,'goku_wounds');if okW and type(WD)=='table'then pcall(WD.preload,asset,class,log)else log('WOUNDS module: '..tostring(WD))end end -- Claude 2026-11-21 job 2003 GOKU_WOUNDS (YARALAR, ZZ_GokuWounds_P)
    log('MIDBODY '..(midOk and ('ready: '..tostring(midBody.count)..' muscular meshes') or ('off: '..tostring(midWhy))))
    runtimeLibrary:SetPropertyValue('bIsFullyLoaded',false)
    runtimeLibrary:SetPropertyValue('bHasBlueprintClasses',false)
    local audioOk,audioWhy=pcall(prepareFormAudio)
    if not audioOk then log('AUDIO_PREPARE disabled: '..tostring(audioWhy)) end
    -- Claude 2026-10-18 crash fix: voice clips load here at startup, never during gameplay (see goku_voice.lua).
    if gokuVoice.preload then local voiceOk,voiceWhy=pcall(gokuVoice.preload,log);if not voiceOk then log('VOICE preload: '..tostring(voiceWhy)) end end
    local auraOk,auraWhy=pcall(prepareAdaptedAura)
    if not auraOk then log('Adapted aura preparation: '..tostring(auraWhy)) end
    local wardrobeOK,wardrobeWhy=pcall(function()
        local Wardrobe=require('wardrobe');wardrobeAssets=require('wardrobe_assets');wardrobeAssets.heads.CCGoku={["ALS"]={["mesh"]="/Game/GokuCC/Head_CCGoku/Mesh/Head_CCGoku_ALS.Head_CCGoku_ALS",["materials"]={"/Game/GokuCC/Head_CCGoku/Materials/M_ba960896aa82_BASE.M_ba960896aa82_BASE","/Game/GokuCC/Head_CCGoku/Materials/M_27b627a67934_GLOWHAIR.M_27b627a67934_GLOWHAIR","/Game/GokuCC/Head_CCGoku/Materials/M_d7b1260495d1_MI_0000_00_00_SKN001.M_d7b1260495d1_MI_0000_00_00_SKN001","/Game/GokuCC/Head_CCGoku/Materials/M_3826ab989228_MI_0000_43_00_EYE001.M_3826ab989228_MI_0000_43_00_EYE001","/Game/GokuCC/Head_CCGoku/Materials/M_a313d7a4437f_MI_0000_43_00_FCE000.M_a313d7a4437f_MI_0000_43_00_FCE000","/Game/GokuCC/Head_CCGoku/Materials/M_ff3ec1863b75_MI_LNE000.M_ff3ec1863b75_MI_LNE000","/Game/GokuCC/Head_CCGoku/Materials/M_550ed869c3b5_MI_0000_43_00_EYB000.M_550ed869c3b5_MI_0000_43_00_EYB000","/Game/GokuCC/Head_CCGoku/Materials/M_17d17f7abe29_MI_0000_43_00_EYE000.M_17d17f7abe29_MI_0000_43_00_EYE000","/Game/GokuCC/Head_CCGoku/Materials/M_8ab949a0327b_MI_SWT000.M_8ab949a0327b_MI_SWT000"}},["Flight"]={["mesh"]="/Game/GokuCC/Head_CCGoku/Mesh/Head_CCGoku_Flight.Head_CCGoku_Flight",["materials"]={"/Game/GokuCC/Head_CCGoku/Materials/M_ba960896aa82_BASE.M_ba960896aa82_BASE","/Game/GokuCC/Head_CCGoku/Materials/M_27b627a67934_GLOWHAIR.M_27b627a67934_GLOWHAIR","/Game/GokuCC/Head_CCGoku/Materials/M_d7b1260495d1_MI_0000_00_00_SKN001.M_d7b1260495d1_MI_0000_00_00_SKN001","/Game/GokuCC/Head_CCGoku/Materials/M_3826ab989228_MI_0000_43_00_EYE001.M_3826ab989228_MI_0000_43_00_EYE001","/Game/GokuCC/Head_CCGoku/Materials/M_a313d7a4437f_MI_0000_43_00_FCE000.M_a313d7a4437f_MI_0000_43_00_FCE000","/Game/GokuCC/Head_CCGoku/Materials/M_ff3ec1863b75_MI_LNE000.M_ff3ec1863b75_MI_LNE000","/Game/GokuCC/Head_CCGoku/Materials/M_550ed869c3b5_MI_0000_43_00_EYB000.M_550ed869c3b5_MI_0000_43_00_EYB000","/Game/GokuCC/Head_CCGoku/Materials/M_17d17f7abe29_MI_0000_43_00_EYE000.M_17d17f7abe29_MI_0000_43_00_EYE000","/Game/GokuCC/Head_CCGoku/Materials/M_8ab949a0327b_MI_SWT000.M_8ab949a0327b_MI_SWT000"}}}
        for name,value in pairs(BlackAssets.heads) do wardrobeAssets.heads[name]=value end
        for name,value in pairs(gokuAFHeads) do wardrobeAssets.heads[name]=value end -- Claude 2026-10-29: Goku SSJ7/AF heads for costumes
        if not gokuFastStart.on() or (gokuFastStart.last() or ''):find('^Broly') then Broly.preload(asset,'Visual') else log('FAST_START Broly preload deferred (loads on the first Broly form)') end -- Claude 2026-11-05 job 1040
        wardrobeAPI=Wardrobe.new(asset,'Visual',log)
        wardrobeBody=Wardrobe.body(wardrobeAPI,wardrobeAssets,asset,log,clothing)
    end)
    if not wardrobeOK then wardrobeAPI=nil;wardrobeBody=nil;log('Kostum hazirligi bekliyor: '..tostring(wardrobeWhy)) end
    do local t0=os.clock();local lh=gokuFastStart.last();local fast=gokuFastStart.on()and lh~=nil;local ok,why -- Claude 2026-11-05 job 1040 FAST_START
     if fast then ok,why=pcall(function()require('goku_vegeta_assets').preloadFor(lh,asset,'Visual',log)end)
     else ok,why=pcall(function()require('goku_vegeta_assets').preloadAll(asset,'Visual',log)end)end
     log(string.format('PRELOAD_ALL %s (%.2f s) mode=%s last=%s',ok and'done'or('failed: '..tostring(why)),os.clock()-t0,fast and'fast'or'all',tostring(lh)))end -- Claude 2026-11-04 job 749
    local cinemaOK,cinemaWhy=pcall(function()
        cinematicAvatar=require('goku_cinematic_avatar').new{
            helpers=UEHelpers,log=log,asset=asset,
            enabled=function()return wanted and runtimeReady end,
            assets=function(form,flight)return formAssets(form,flight)end,
            customCamera=function()return valid(runtimeLibrary)and runtimeLibrary:GetPropertyValue('bIsFullyLoaded')==true end,
            body=function()
                if wardrobeAPI and wardrobeAssets then return require('wardrobe').body(wardrobeAPI,wardrobeAssets,asset,log,clothing)end
                return {update=function()end,stop=function()end}
            end}
        cinematicAvatar.start()
    end)
    if not cinemaOK then cinematicAvatar=nil;log('Cinematic avatar unavailable: '..tostring(cinemaWhy))end
    pcall(function()require('goku_fade_guard').start(UEHelpers,log)end) -- Claude 2026-11-15 job 1505 FADE_GUARD: a stuck black fade (player alive) is cleared

    local kiOK,kiWhy=pcall(function()kiAudio=require('ki_charge_audio').new(asset,log)end)
    if not kiOK then log('Ki charge audio preparation: '..tostring(kiWhy)) end
    local sourceAuraOK,sourceAuraWhy=pcall(function()
        local source=asset('/Game/GokuSourceAura/Runtime/GokuSourceAuraLibrary.GokuSourceAuraLibrary')
        local retained=StaticConstructObject(source:GetClass(),source:GetOuter(),FName('GokuSourceAuraRetained'),0x80,0,false,false,source)
        assert(valid(retained),'Source aura retention failed')
        dbszAura.preload(retained,log,asset)
    end)
    if not sourceAuraOK then log('SOURCE_AURA preload: '..tostring(sourceAuraWhy)) end
    log('SOURCE_AURA startup load returned; preparing extra voices')
    local extraOK,extraWhy=pcall(gokuVoice.finishPreload,log)
    if not extraOK then log('VOICE extra preload deferred/disabled: '..tostring(extraWhy))end
    local instinctOK,instinctWhy=pcall(function()
        local module=require('goku_instinct')
        module.preload(log)
        instinct=module
    end)
    if not instinctOK then log('INSTINCT preload: '..tostring(instinctWhy))end
    runtimeReady=true
    log(string.format('STARTUP visual ready at %.1f s after launch (fast start %s)',os.clock(),gokuFastStart.on()and'on'or'off')) -- job 1040
    local ok,why=pcall(enable)
    if not ok then log('Otomatik Goku oyuncuyu bekliyor: '..tostring(why)) end
end)
log('v22 Otomatik Goku. F2 gorunus; F4 aura; F5 HUD; F6 donusum modu; F8/F9 form.')
-- Claude 2026-11-12 job 1416v VEGETA_AF2: power-form markers for VegetaAFSSJ9 / VegetaAFSSJ9FP / VegetaAFSSJ12
-- Claude 2026-11-12 job 1418g GOHAN_AF2: Gohan AF SSJ6 (1.92e18 = Goku SSJ6), F1 Gohan ring = /Game/GokuGohanAF2/UI/WBP_GohanForms2
-- Claude 2026-11-12 job 1418b BROLY_UL: power-form markers for BrolyUltraLegendary
-- Claude 2026-11-12 job 1418j GOGETA_AF2: Gogeta AF SSJ5..SSJ10 (+SSJ7 PRE, SSJ9 FP) = Goku x5e7, SSJ9 = SSJ8 x50, SSJ9 FP = SSJ9 x20; F1 ring = /Game/GokuGogetaAF2/UI/WBP_GogetaForms2
-- Claude 2026-11-12 job 1418k VEGITO_AF2: Vegito AF SSJ5..SSJ10 (+SSJ7 PRE, SSJ9 FP) = Goku x5e7, SSJ9 = SSJ8 x50, SSJ9 FP = SSJ9 x20; F1 ring = /Game/GokuVegitoAF2/UI/WBP_VegitoForms2
-- Claude 2026-11-12 job 1429b GOKU_TB_SSJ4: GokuTBSSJ4 / TB staff added (comment after the final statement)
