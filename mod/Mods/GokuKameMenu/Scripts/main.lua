pcall(function()require('goku_save_slot').install({role='reader',log=function(s)print('[GokuKameMenu] '..s..'\n')end})end) -- Claude 2026-11-21 job 2181 SAVE_SLOT: per-save progress (must stay the first line)
pcall(require,'goku_lang') -- Claude 2026-11-07 job 1366 MOD_ENGLISH: TR/EN mod UI texts (goku_lang wraps FText; Mods/GokuMod/language.txt, AYARLAR > OYNANIS > HAZIR > DIL)
pcall(function()require('goku_log_throttle').install()end) -- Claude 2026-11-05 job 760 LOG_THROTTLE
local Travel=require('goku_travel_guard')
local specialMenu=require('special_beam_menu')
local ExecuteInGameThread=Travel.queue
local LoopAsync=Travel.loop
-- Owned menu entry with verified native selection and held-charge adapter.
local helpers = require('UEHelpers')
local library, widgetClass, menu, widget, selected, widgetController
local queued, nextDiscovery, lastError = false, 0, nil
local lastTempoError
local lastPowerInputError,lastPlayerDelayError,lastPlayerTimerError,lastOwnedSkillError -- job 1534 scan: these were global writes in the GokuKameMenu state
local diagnostics={}
local attack
local powerInput=require('goku_power_input')
-- Claude 2026-10-22: typed camera distance % under the power field.
local cameraInput do local ok,m=pcall(require,'goku_camera_distance');cameraInput=ok and m or nil;if not ok then print('[GokuKameMenu] camera distance module: '..tostring(m)..'\n')end end
local lastCameraInputError
-- Claude 2026-10-23 (user 22:05): Kamehameha charge-speed multiplier field under the camera distance.
local speedInput do local ok,mm=pcall(require,'goku_kame_speed');speedInput=ok and mm or nil;if not ok then print('[GokuKameMenu] kame speed module: '..tostring(mm)..'\n')end end
do local okG,gg=pcall(require,'goku_grab_guard');if not okG then print('[GokuKameMenu] grab guard module: '..tostring(gg)..'\n')end end -- CLAUDE 2984 GRAB_GUARD: native F grab -> under the ground
Travel.listen(function()menu=nil;widget=nil;widgetController=nil;queued=false;specialMenu.reset()end)
local valid do local function isv(o)return o:IsValid()end -- Claude 2026-11-19 job 1550 VALID_PCALL (night scan): a stale handle whose IsValid throws is 'not valid'
 valid=function(o)if not o then return false end;local ok,v=pcall(isv,o);return ok and v==true end end
-- Claude 2026-10-31 LOG_FILTER (user 'logda olmamasi gereken'): verbose diagnostics off (LOG_VERBOSE=true brings them back),
-- periodic status lines are written only when their text changes.
LOG_VERBOSE=rawget(_G,'GOKU_LOG_VERBOSE')==true
local LOG_QUIET={'^Kamehameha option attached: ','^Layout: ','ENERGY menusune eklendi$','^Selection readback: '}
local LOG_CHANGED={'^TEMPO ','^NATIVE_SKILL ','^COLOSSAL [%d.]+s charged','^KAME_SLOT_ICON '}
local logLast={}
local function log(message) message=tostring(message)
 if not LOG_VERBOSE then for _,p in ipairs(LOG_QUIET)do if message:find(p)then return end end end
 for _,p in ipairs(LOG_CHANGED)do if message:find(p)then local k=p..(message:match('^%S+ (%a+)')or'');if logLast[k]==message then return end;logLast[k]=message;break end end
 print('[GokuKameMenu] '..message..'\n') end
local function same(a,b) return valid(a) and valid(b) and a:GetFullName()==b:GetFullName() end
local function localMenu(candidate,pc)
    -- job 1359 (log 22:49:14 'main.lua:33: attempt to call a TrivialObject value (method IsInViewport)'): a stale candidate is no
    -- UserWidget any more -> IsInViewport / GetOwningPlayer in pcall; a failure means 'not our menu'
    if not valid(candidate) then return false end
    local okV,inV=pcall(function()return candidate:IsInViewport()end)
    if not okV or inV~=true then return false end
    local okO,owner=pcall(function()return candidate:GetOwningPlayer()end)
    if not okO then return false end
    if valid(owner) then return same(owner,pc) end
    -- Native CreateWidget may omit OwningPlayer. Only accept a live viewport
    -- instance in the local controller's world, never templates/other worlds.
    return same(candidate:GetWorld(),pc:GetWorld())
end
local function loadClass()
    if valid(widgetClass)then return widgetClass end
    require("special_beams").preload()
    require("beam_visual_choice").preload()
    local path='/Game/GokuSkills/Runtime/GokuSkillLibrary.GokuSkillLibrary'
    local source=StaticFindObject(path)
    if not valid(source) then
        local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
        assert(valid(registry),'Asset registry unavailable')
        source=registry:GetAsset({ObjectPath=FName(path),
            PackageName=FName('/Game/GokuSkills/Runtime/GokuSkillLibrary'),
            PackagePath=FName('/Game/GokuSkills/Runtime'),
            AssetName=FName('GokuSkillLibrary'),AssetClass=FName('ObjectLibrary')})
    end
    assert(valid(source),'Skill library unavailable')
    if not valid(library) then
        library=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),
            source:GetOuter(),FName('GokuSkillMenuRuntime'),0x80,0,false,false,source)
    end
    assert(valid(library),'Skill library retention failed')
    widgetClass=StaticFindObject('/Game/GokuBeamSpecials/UI/WBP_Primary.WBP_Primary_C')
    assert(valid(widgetClass),'Skill widget class unavailable')
    return widgetClass
end
-- Menu discovery without periodic full object scans. FindAllOf('UserWidget')
-- every 2 s during normal play caused a regular hitch (user report 16:42:
-- "every 2 seconds it stutters"). The native menu instance is now captured
-- when it is constructed (NotifyOnNewObject); a full scan is only a rare
-- fallback (at most every 30 s) when that notification is unavailable.
local menuClassPath='/Game/AdvancedLocomotionV3/Blueprints/InGameMenuWidget.InGameMenuWidget_C'
local newestMenu,notifyReady,notifyRetryAt,lastScan=nil,false,0,-math.huge
Travel.listen(function()newestMenu=nil end) -- Claude 2026-11-19 job 1550 MENU_TRAVEL: the old world's menu widget is forgotten on a map change (Lua only)
local function ensureNotify()
    -- Claude 2026-11-19 job 1550 MENU_HOOK (night scan, like VP job 1548): NotifyOnNewObject can fire on the async loading thread (Lua off
    --  the game thread); the game-thread UserWidget:AddToViewport hook picks the menu up every time it opens. The scans below stay the fallback.
    if notifyReady or os.time()<notifyRetryAt or type(RegisterHook)~='function' then return end
    notifyRetryAt=os.time()+5;notifyReady=true
    local ok,why=pcall(RegisterHook,'/Script/UMG.UserWidget:AddToViewport',function(self)
        pcall(function()local w=self:get();if w and w:GetClass():GetFName():ToString()=='InGameMenuWidget_C' and not w:GetFullName():find('Default__',1,true) then newestMenu=w end end)
    end)
    log(ok and 'Menu discovery: AddToViewport hook (no periodic scans)' or ('Menu discovery hook failed: '..tostring(why)))
end
local function cheapCandidate(pc)
    for _,candidate in pairs({a=newestMenu,b=menu}) do
        if valid(candidate) and localMenu(candidate,pc) then
            local canvas=candidate:GetPropertyValue('SKILLS_ki')
            if valid(canvas) then return candidate,canvas end
        end
    end
end
local gameplayStatics
local function paused(pc)
    if not valid(gameplayStatics) then gameplayStatics=StaticFindObject('/Script/Engine.Default__GameplayStatics') end
    local ok,yes=pcall(function()return gameplayStatics:IsGamePaused(pc)end)
    return ok and yes==true
end
local function discover(pc)
    ensureNotify()
    local found,canvas=cheapCandidate(pc)
    if found then return found,canvas end
    -- The native menu pauses the game. Full scans only happen while paused
    -- (menu open: no gameplay hitch), at most every 1.5 s; during play only a
    -- rare 30 s fallback.
    local menuOpen=paused(pc)
    if not menuOpen and (valid(newestMenu) or valid(menu)) then return end
    local interval=menuOpen and 1.5 or 30
    if os.clock()-lastScan<interval then return end
    lastScan=os.clock()
    for _,candidate in pairs(FindAllOf('UserWidget') or {}) do
        if valid(candidate) and candidate:GetFullName():match('^InGameMenuWidget_C ') then
            -- Remember the instance even while it is closed (it is created once
            -- and reused), so later opens are detected without scanning.
            if not candidate:GetFullName():find('Default__',1,true) then newestMenu=candidate end
            local name=candidate:GetFullName()
            if not diagnostics[name] then
                diagnostics[name]=true
                log('Menu found: '..name..'; local viewport='..tostring(localMenu(candidate,pc)))
            end
        end
        if valid(candidate) and candidate:GetFullName():match('^InGameMenuWidget_C ') and localMenu(candidate,pc) then
            local canvas=candidate:GetPropertyValue('SKILLS_ki')
            if valid(canvas) then return candidate,canvas end
        end
    end
end
-- Beam options under the Kamehameha card, built at runtime from plain UMG
-- widgets (no cooked asset):
--   RENK : default blue, or the active form's colour
--   GORUS: NORMAL, or TEMIZ (beam root pushed forward and dimmed so the
--          screen is not whited out while firing)
local razulOption=require('kamehameha_razul')
local tempoOption=require('goku_tempo')
local destructionOption=require('kamehameha_terrain')
-- Claude 2026-10-29: first / every / off, shared with GokuVisualPreview through a small text file.
local FORM_MUSIC_FILE='Mods/GokuVisualPreview/form_music.txt'
local formMusicCached,formMusicAt -- job 1388: re-read every 2 s (MODU SIFIRLA / other writers)
local function formMusicMode()
    if formMusicCached and os.clock()<(formMusicAt or 0) then return formMusicCached end
    local ok,f=pcall(io.open,FORM_MUSIC_FILE,'r');local v
    if ok and f then v=f:read('*l');f:close() end
    formMusicAt=os.clock()+2;formMusicCached=(v=='every' or v=='off') and v or 'first';return formMusicCached
end
local function setFormMusicMode(v)
    formMusicCached=v;local ok,f=pcall(io.open,FORM_MUSIC_FILE,'w');if ok and f then f:write(v);f:close() end
end
local SUPERMAN_MUSIC_FILE='Mods/GokuVisualPreview/superman_music.txt'
local function superMusicOn()
 local f=io.open(SUPERMAN_MUSIC_FILE,'r');if not f then return true end;local v=f:read('*l');f:close();return v~='off'
end
local function toggleSuperMusic()
 local on=superMusicOn();local f=io.open(SUPERMAN_MUSIC_FILE,'w');if f then f:write(on and'off'or'on');f:close()end
end
local beamVisualOption=require('beam_visual_choice')
local function beamOptionKind()return require('special_beams').kind()end
local SUPERMAN_VOLUME_FILE='Mods/GokuVisualPreview/superman_volume.txt'
local function superMusicPercent()
 local f=io.open(SUPERMAN_VOLUME_FILE,'r');local v;if f then v=tonumber(f:read('*l'));f:close()end
 return math.floor(math.max(100,math.min(500,v or 100)))
end
local function cycleSuperMusicPercent()
 local value=superMusicPercent()+25;if value>500 then value=100 end
 local f=io.open(SUPERMAN_VOLUME_FILE,'w');if f then f:write(tostring(value));f:close()end
end
local lockCamera=require('goku_lock_camera');pcall(lockCamera.install,log)
local COMBAT_MUSIC_FILE='Mods/GokuVisualPreview/combat_music.txt'
local function combatMusicMode()local f=io.open(COMBAT_MUSIC_FILE,'r');local v;if f then v=(f:read('*l')or''):match('%a+');f:close()end;return v=='native'and'native'or v=='lock'and'lock'or'strict'end -- job 1484: + lock (KILITLI HEDEF)
local function setCombatMusicMode(v)local f=io.open(COMBAT_MUSIC_FILE,'w');if f then f:write(v);f:close()end end
-- CRUSHER_HUD (user 17:19)
pcall(function()require('goku_crusher_hud').start(log)end)
pcall(function()require('goku_kame_preload').start(helpers,log)end) -- Claude 2026-11-14 job 1490 KAME_PRELOAD: Kamehameha FX loaded while idle, kept
-- Claude 2026-11-05 job 760: HUD toasts, error watch, fight tracker (rival label / taunts / summary / fight_state), beam clash
pcall(function()require('goku_toast').start(log)end)
pcall(function()require('goku_error_watch').start(log)end)
pcall(function()require('goku_key_guide').start(log)end) -- job 1002 Ctrl+F1 key guide
pcall(function()require('goku_settings_f1').start(helpers,log)end) -- job 1457 SETTINGS_F1: F1 = AYARLAR panel without the Ki menu
pcall(function()require('goku_fight').start(log)end)
pcall(function()require('goku_radar').start(log)end) -- job 810 dragon ball radar
pcall(function()require('goku_target_hud').start(log)end) -- job 870 lock-on card + power bar (display only)
pcall(function()require('goku_combo').start(log)end) -- job 1437b COMBO_GUARD: DBSZ combo counter (right, mid-screen)
pcall(function()require('goku_game_guard').start(log)end) -- job 1437b COMBO_GUARD: game update check (once per game start)
pcall(function()require('goku_quest_board').start(log)end) -- job 1150 N: rival quest board
pcall(function()require('goku_beam_clash').start(log)end)
-- CLAUDE 2440 SHELF_CLEAN (user 23.11 02:09 'kaldirdigimiz seyleri de kodlardan kaldir ki yuk olmasin'): RUSH ATTACK input loop (H / rush_key.txt, shelved) no longer started; goku_rush stays for the Gogeta passive strike clip
pcall(function()require('goku_combat_skills').start(helpers,log)end) -- Claude 2026-11-05 jobs 880-889 COMBAT_SKILLS (Alt+1..4)
-- SHELVED (user 04.11 18:20 'rafa kaldir, sonra isimize yarayabilir'): the DBSZ skeleton / Sparking Zero combat layer (dbsz_avatar.lua) is no
-- longer started; the files stay in place. Re-enable by restoring the line below.
-- pcall(function()require('dbsz_avatar').start(helpers,log)end) -- Claude 2026-11-03 job 615: optional DBSZ skeleton (AYARLAR > OYNANIS)
local toggles={
    -- Claude 2026-11-01 (user 17:17): LOCK_CAMERA option - lock-on without the camera turning to the target
    -- Claude 2026-11-01 (user 18:38): COMBAT_MODE - VS MUZIK: OYUN GIBI (only the game's battle cue) / OYUN + DOVUS (also real fights)
    {key='combatMusic',name='GokuCombatMusic',y=518,text=function()local m=combatMusicMode();return m=='native'and'VS MUZIK: OYUN GIBI'or m=='lock'and'VS MUZIK: KILITLI HEDEF'or'VS MUZIK: OYUN + DOVUS'end,on=function()return combatMusicMode()~='native'end,flip=function()local m=combatMusicMode();setCombatMusicMode(m=='native'and'strict'or m=='strict'and'lock'or'native')end, -- job 1484: OYUN GIBI -> OYUN + DOVUS -> KILITLI HEDEF
   colors={{R=1,G=.45,B=.2,A=1},{R=.45,G=.45,B=.5,A=1}}},
    {key='lockCamera',name='GokuLockCamera',y=468,text=function()return lockCamera.label()end,on=function()return lockCamera.free end,flip=function()lockCamera.toggle()end,colors={{R=.2,G=.85,B=.6,A=1},{R=.45,G=.45,B=.5,A=1}}},
    {key='superVolume',name='GokuSuperVolume',y=318,text=function()return'SUPERMAN SES: %'..superMusicPercent()end,on=function()return true end,flip=cycleSuperMusicPercent,colors={{R=.25,G=.7,B=1,A=1},{R=.25,G=.7,B=1,A=1}}},
    {key='beamVisual',name='GokuBeamVisual',y=268,available=function()return beamVisualOption.supported(beamOptionKind())end,
        text=function()return 'ISIN: '..(beamVisualOption.get(beamOptionKind())=='mana'and'MANA WAVE'or'RAZUL')end,
        on=function()return beamVisualOption.get(beamOptionKind())=='mana'end,
        flip=function()beamVisualOption.toggle(beamOptionKind())end,
        colors={{R=.25,G=.8,B=1,A=1},{R=.9,G=.65,B=.2,A=1}}},
    -- Claude 2026-10-30 (user 08:31): GALICK_TOGGLE own beam look for Galick Gun (shown for the Vegeta/Trunks family).
    {key='galickVisual',name='GokuGalickVisual',y=368,available=function()return require('special_beams').kind('GalickGun')=='GalickGun'end,
        text=function()return 'GALICK ISIN: '..(beamVisualOption.get('GalickGun')=='mana'and'MANA WAVE'or'RAZUL')end,
        on=function()return beamVisualOption.get('GalickGun')=='mana'end,
        flip=function()beamVisualOption.toggle('GalickGun')end,
        colors={{R=.6,G=.25,B=1,A=1},{R=.9,G=.65,B=.2,A=1}}},
    -- Claude 2026-11-07 job 1401b SBC: Gohan's SPECIAL BEAM CANNON card on / off (shown for the Gohan family, same place as the Galick row)
    {key='sbcOn',name='GokuSbcOn',y=368,available=function()return require('special_beams').isGohan()end,
        text=function()return require('special_beams').sbcOn()and'SPECIAL BEAM: ACIK'or'SPECIAL BEAM: KAPALI'end,
        on=function()return require('special_beams').sbcOn()end,
        flip=function()local sp=require('special_beams');sp.setSbc(not sp.sbcOn())end,
        colors={{R=1,G=.78,B=.15,A=1},{R=.45,G=.45,B=.5,A=1}}},
    -- Claude 2026-10-30 (user 19:44): BLAST_FX_TOGGLE extra native explosion effect with the white sphere (next / previous)
    {key='blastFx',name='GokuBlastFx',y=418,text=function()return require('blast_fx_choice').label()end,on=function()return require('blast_fx_choice').count()>0 end,flip=function()require('blast_fx_picker').toggle()end,colors={{R=.55,G=.45,B=1,A=1},{R=.45,G=.45,B=.5,A=1}}},
    {key='superMusic',name='GokuSuperMusic',y=218,text=function()return superMusicOn()and'SUPERMAN MUZIK: ACIK'or'SUPERMAN MUZIK: KAPALI'end,on=superMusicOn,flip=toggleSuperMusic,colors={{R=.25,G=.7,B=1,A=1},{R=.6,G=.6,B=.65,A=1}}},
    {key='destruction',name='GokuDestruction',y=118,
        text=function()return destructionOption.enabled and 'YIKIM: %75-99 YERLESKE\n%100 GEZEGEN'or'YIKIM: KAPALI'end,
        on=function()return destructionOption.enabled end,
        flip=function()destructionOption.toggle()end,
        colors={{R=1,G=.3,B=.1,A=1},{R=.45,G=.45,B=.5,A=1}}},
    {key='color',name='GokuKameColor',y=-32,
        text=function()return razulOption.formColor and 'RENK: FORMA GORE' or 'RENK: MAVI' end,
        on=function()return razulOption.formColor end,
        flip=function()razulOption.setFormColor(not razulOption.formColor)end,
        colors={{R=1,G=.72,B=.1,A=1},{R=.15,G=.45,B=1,A=1}}},
    {key='view',name='GokuKameView',y=18,
        text=function()return razulOption.clearView and 'GORUS: TEMIZ' or 'GORUS: NORMAL' end,
        on=function()return razulOption.clearView end,
        flip=function()razulOption.setClearView(not razulOption.clearView)end,
        colors={{R=.2,G=.85,B=.35,A=1},{R=.45,G=.45,B=.5,A=1}}},
    {key='tempo',name='GokuTempo',y=68,
        text=function()return tempoOption.LABEL[tempoOption.mode] end,
        on=function()return tempoOption.mode~='off' end,
        flip=function()tempoOption.cycle()end,
        colors={{R=.75,G=.3,B=1,A=1},{R=.45,G=.45,B=.5,A=1}}},
    -- Claude 2026-10-29: form opening music mode (read by GokuVisualPreview goku_music every 2 s).
    {key='formMusic',name='GokuFormMusic',y=168,
        text=function()local m=formMusicMode();return m=='every'and'FORM SESI: HER SEFER'or m=='off'and'FORM SESI: KAPALI'or'FORM SESI: ILK SEFER' end,
        on=function()return formMusicMode()~='off' end,
        flip=function()local m=formMusicMode();setFormMusicMode(m=='first'and'every'or m=='every'and'off'or'first')end,
        colors={{R=.95,G=.55,B=.1,A=1},{R=.45,G=.45,B=.5,A=1}}},
    -- Claude 2026-11-02 (user 20:44): SETTINGS_PANEL - AYARLAR opens every option in one tabbed panel (goku_settings_panel.lua)
    -- CLAUDE 2440 SHELF_CLEAN (user 23.11 02:09 'kaldirdigimiz seyleri de kodlardan kaldir ki yuk olmasin'): RUSH ATTACK panel row removed (picker moved out)
    {key='settings',name='GokuSettings',y=-32,text=function()return'AYARLAR'end,on=function()return true end,flip=function()require('goku_settings_panel').toggle()end,colors={{R=.2,G=.5,B=.95,A=1},{R=.2,G=.5,B=.95,A=1}}},
}
pcall(function()require('goku_settings_panel').setToggles(toggles)end) -- job 1457: rows for the F1 panel before the Ki menu was ever opened
local function refreshToggle(t)
    if not valid(t.label)then return end
    if t.available and valid(t.button)then local show=t.available();t.button:SetVisibility(show and 0 or 1);t.button:SetIsEnabled(show);if not show then return end end
    pcall(function()t.label:SetText(FText(t.text()))end)
    if valid(t.button) then pcall(function()if valid(t.frame)then t.frame:SetColorAndOpacity(t.on()and t.colors[1]or t.colors[2]);t.button:SetBackgroundColor({R=0,G=0,B=0,A=0})else t.button:SetBackgroundColor(t.on()and t.colors[1]or t.colors[2])end end) end
end
local function createToggle(t,outer,canvas)
    if valid(t.button) then pcall(function()t.button:RemoveFromParent()end) end
    t.button,t.label=nil,nil
    local button=StaticConstructObject(StaticFindObject('/Script/UMG.Button'),outer,FName(t.name..'Toggle'),0,0,false,false,nil)
    local label=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),outer,FName(t.name..'Label'),0,0,false,false,nil)
    assert(valid(button) and valid(label),'Toggle widgets unavailable: '..t.key)
    button:SetContent(label)
    if t.key=='destruction'then pcall(function()local font=label:GetPropertyValue('Font');font.Size=14;label:SetFont(font);label:SetToolTipText(FText('%1-74: toprak delme. %75-100: yuzeyde durur. Yikim aciksa %75-99 yerleske, %100 gezegen animasyonu.'))end)end
    pcall(function()label:SetJustification(1)end)
    local slot=canvas:AddChildToCanvas(button)
    assert(valid(slot),'Toggle slot unavailable: '..t.key)
    slot:SetMinimum({X=.5,Y=.5});slot:SetMaximum({X=.5,Y=.5})
    slot:SetPosition({X=450,Y=t.y});slot:SetSize({X=230,Y=46});slot:SetZOrder(2)
    button:SetVisibility(0);button:SetIsEnabled(true)
    t.button,t.label=button,label
    local ok,frame=pcall(require('option_frame').attach,button,label,outer,t.name);if ok then t.frame=frame else log('OPTION_FRAME '..tostring(frame))end
    refreshToggle(t)
end
local function createColorToggle(menuWidget,canvas)
    local tree=menuWidget:GetPropertyValue('WidgetTree')
    local outer=valid(tree) and tree or menuWidget
    -- Claude 2026-11-02 (user 20:55 'ayar menunde varsa onlari yok et'): every option lives in the AYARLAR panel now, so the
    -- Ki menu only gets the AYARLAR button; the other rows stay as definitions the panel reads (text / on / flip).
    -- CLAUDE 2313 (user 01:11 'buradaki RUSH ATTACK ve AYARLAR yazisini kaldir'): no AYARLAR / RUSH ATTACK buttons on the BLAST SELECT page;
    --  the AYARLAR panel opens with F1 (goku_settings_f1, menu closed); the panel / pickers below stay attached. true = buttons back.
    local KI_MENU_BUTTONS=false
    for _,t in ipairs(toggles) do if KI_MENU_BUTTONS and (t.key=='settings' or t.key=='rushMenu') then
        local ok,why=pcall(createToggle,t,outer,canvas)
        log(ok and ('Kamehameha option attached: '..t.text()) or ('Kamehameha option failed: '..tostring(why)))
    end end
    local pok,pwhy=pcall(function()require('blast_fx_picker').attach(outer,canvas)end) -- Claude 2026-10-30: BLAST_PICKER grid
    pcall(function()require('goku_music_picker').attach(outer,canvas)end) -- Claude 2026-11-04 job 742: VS music list grid
    if not pok then log('BLAST_FX picker failed: '..tostring(pwhy))end
    -- SETTINGS_PANEL (Claude 2026-11-02)
    local sok,swhy=pcall(function()require('goku_settings_panel').attach(outer,canvas,toggles,log)end)
    if not sok then log('SETTINGS_PANEL failed: '..tostring(swhy))end
end
-- Do NOT RegisterKeyBind(0x01) here: GokuMod's radial menus already own the
-- left-mouse keybind, and a second Lua state binding the same key crashed
-- UE4SS.dll on click (crash dumps 2026-10-17 09:23 / 09:36). Poll each
-- button's own pressed state instead and toggle on the press edge.
local toggleQueued=false
-- Set on the game thread by tick(); lets the async loop skip scheduling any
-- game-thread work while the skill menu is not on screen (fewer async Lua
-- entries = fewer chances for the UE4SS async/game-thread Lua race).
local menuHint=false
LoopAsync(50,function()
    if toggleQueued or not menuHint then return false end
    toggleQueued=true
    ExecuteInGameThread(function()
        -- Only touch the option buttons while their skill menu is actually on
        -- screen. Polling them while the native menu closes/destroys its widget
        -- tree is the most likely cause of the 2026-10-17 10:08 native crash
        -- (EXCEPTION_ACCESS_VIOLATION writing 0x88 right after menu close).
        local open=false
        pcall(function()open=valid(menu) and menu:IsInViewport() and menu:IsVisible() and valid(widget) and valid(widget:GetParent())end)
        if not open then
            powerInput.closed();if cameraInput then cameraInput.closed()end;if speedInput then speedInput.closed()end
            for _,t in ipairs(toggles) do t.wasPressed=false end
            pcall(function()require('blast_fx_picker').closed()end) -- BLAST_PICKER closed
            pcall(function()require('goku_music_picker').closed()end)
            pcall(function()require('goku_settings_panel').closed()end)
            toggleQueued=false
            return
        end
        local good,err=pcall(powerInput.tick,menu,log)
        if speedInput then local sok,serr=pcall(speedInput.tick,menu,log);if not sok and tostring(serr)~=lastCameraInputError then lastCameraInputError=tostring(serr);log('Kame speed input: '..lastCameraInputError)end end
        if cameraInput then local cok,cerr=pcall(cameraInput.tick,menu,log);if not cok and tostring(cerr)~=lastCameraInputError then lastCameraInputError=tostring(cerr);log('Camera input: '..lastCameraInputError)end end
        if not good and tostring(err)~=lastPowerInputError then lastPowerInputError=tostring(err);log('Power input: '..lastPowerInputError)end
        for _,t in ipairs(toggles) do
            pcall(function()
                if t.key=='beamVisual'then refreshToggle(t)end
                local pressed=valid(t.button) and t.button:IsVisible() and t.button:IsPressed()==true
                if pressed and not t.wasPressed then
                    t.flip();refreshToggle(t)
                    log('Kamehameha option: '..t.text())
                end
                t.wasPressed=pressed
            end)
        end
        pcall(function()if require('blast_fx_picker').tick(log)then for _,t in ipairs(toggles)do if t.key=='blastFx'then refreshToggle(t)end end end end) -- BLAST_PICKER tick
        pcall(function()require('goku_music_picker').tick(log)end) -- job 742 VS music list
        pcall(function()require('goku_settings_panel').ensureKi(log)end) -- job 1457: F1 panel closed, panel back on the Ki menu
        pcall(function()require('goku_native_pick').tick(menu,log)end) -- CLAUDE 2313 NATIVE_PICK: a native skill picked for a slot replaces our beam there
        -- SETTINGS_PANEL tick: a change there refreshes the matching Ki-menu buttons
        pcall(function()if require('goku_settings_panel').tick(log)then for _,t in ipairs(toggles)do pcall(refreshToggle,t)end end end)
        toggleQueued=false
    end)
    return false
end)
-- Card picture (user image) cooked into the wardrobe pak as T_Kame_Icon. The
-- card's own label is kept on top of the picture, at the bottom edge.
local iconPath='/Game/GokuWardrobe/UI/Portraits/T_Kame_Icon.T_Kame_Icon'
local iconReported
local function attachIcon(w,button)
    local texture=StaticFindObject(iconPath)
    if not valid(texture) and type(LoadAsset)=='function' then pcall(function()texture=LoadAsset(iconPath)end) end
    if not valid(texture) then
        if not iconReported then iconReported=true;log('Kamehameha icon not found (wardrobe pak not updated yet)') end
        return
    end
    local tree=w:GetPropertyValue('WidgetTree');local outer=valid(tree) and tree or w
    local overlay=StaticConstructObject(StaticFindObject('/Script/UMG.Overlay'),outer,FName('GokuKameIconOverlay'),0,0,false,false,nil)
    local image=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),outer,FName('GokuKameIcon'),0,0,false,false,nil)
    assert(valid(overlay) and valid(image),'Icon widgets unavailable')
    image:SetBrushFromTexture(texture,true)
    pcall(function()image:SetBrushSize({X=206,Y=178})end)
    pcall(function()image:SetVisibility(3)end) -- HitTestInvisible: clicks reach the button
    local label=button:GetContent()
    if valid(label) then label:RemoveFromParent() end
    button:SetContent(overlay)
    local slot=overlay:AddChildToOverlay(image)
    if valid(slot) then slot:SetHorizontalAlignment(0);slot:SetVerticalAlignment(0) end
    if valid(label) then
        local top=overlay:AddChildToOverlay(label)
        if valid(top) then top:SetHorizontalAlignment(2);top:SetVerticalAlignment(3) end
        pcall(function()label:SetShadowOffset({X=2,Y=2})end)
        pcall(function()label:SetShadowColorAndOpacity({R=0,G=0,B=0,A=1})end)
    end
    if not iconReported then iconReported=true;log('Kamehameha icon attached: '..texture:GetFullName()) end
end
local function tick()
    local pc=helpers.GetPlayerController()
    if not valid(pc) then return end
    require('goku_melee_menu').tick(pc,menu or newestMenu)
    if valid(menu)then require('goku_multi_prime').observe(menu)end
    menuHint=valid(menu) and valid(widget) and menu:IsInViewport()
    do local v=false;if menuHint then pcall(function()v=menu:IsVisible()==true end)end;_G.GokuKiMenuShown=v;_G.GokuKiMenuShownAt=os.clock()end -- CLAUDE 2431 PRELOAD_PACE: Ki menu on screen -> skill preload at menu speed
    if not menuHint then powerInput.closed();if cameraInput then cameraInput.closed()end;if speedInput then speedInput.closed()end end
    if valid(menu) and valid(widget) and same(widgetController,pc) and localMenu(menu,pc) and valid(widget:GetParent())
        and widget:IsVisible() and same(widget:GetParent(),(function()local b=menu:GetPropertyValue('Beam_Ki');return valid(b) and b:GetParent() or menu:GetPropertyValue('SKILLS_ki')end)()) then
        specialMenu.refresh(menu,function(candidate,mode)local ok,result=attack:choose(candidate,mode);if ok then selected=true;library:SetPropertyValue('bIsFullyLoaded',true);log(mode..' assigned to slot '..result.slot)else log(mode..' selection: '..tostring(result))end end)
        if widget:GetPropertyValue('KameSelected')==true then
            widget:SetPropertyValue('KameSelected',false)
            local ok,result=attack:choose(menu)
            if ok then
                selected=true
                library:SetPropertyValue('bIsFullyLoaded',true)
                log('Kamehameha assigned to native slot '..result.slot)
            else log('Kamehameha selection not applied: '..tostring(result)) end
        end
        return
    end
    if os.clock()<nextDiscovery then return end
    nextDiscovery=os.clock()+.5
    local kt0=os.clock() -- CLAUDE 2431 KI_MENU_ATTACH_PERF (UE4SS.log 01:38:03 'SLOW_LOOP main (key/queue) 455 ms' = this attach): phase times
    local found,canvas=discover(pc)
    if not found then return end
    local kt={d=os.clock()-kt0}
    require('goku_multi_prime').observe(found)
    if valid(widget) then widget:RemoveFromParent() end
    local cls=loadClass()
    local ui=StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary')
    assert(valid(ui),'Widget factory unavailable')
    local created=ui:Create(pc,cls,pc)
    kt.c=os.clock()-kt0 -- CLAUDE 2431
    assert(valid(created),'Skill widget creation failed')
    local beam=found:GetPropertyValue('Beam_Ki')
    if valid(beam) and valid(beam:GetParent()) then canvas=beam:GetParent() end
    local slot=canvas:AddChildToCanvas(created)
    assert(valid(slot),'Skill canvas slot unavailable')
    -- Use flat FVector2D reflected setters; nested FAnchors marshals to zero.
    slot:SetMinimum({X=.5,Y=.5})
    slot:SetMaximum({X=.5,Y=.5})
    slot:SetPosition({X=450,Y=-238})
    slot:SetSize({X=230,Y=199})
    slot:SetZOrder(1)
    created:SetVisibility(0)
    created:SetRenderOpacity(1)
    created:SetIsEnabled(true)
    created:SetPropertyValue('KameSelected',false)
    local button=created:GetPropertyValue('KameButton')
    assert(valid(button),'Created widget has no KameButton')
    button:SetVisibility(0)
    button:SetRenderOpacity(1)
    button:SetIsEnabled(true)
    do local ok,why=pcall(attachIcon,created,button);if not ok then log('Kamehameha icon failed: '..tostring(why)) end end
    kt.i=os.clock()-kt0 -- CLAUDE 2431
    specialMenu.attach(pc,canvas,created,found) -- Claude 2026-10-29: menu passed for the Broly Planet Crusher card
    canvas:InvalidateLayoutAndVolatility()
    canvas:ForceLayoutPrepass()
    kt.l=os.clock()-kt0 -- CLAUDE 2431
    local position,size=slot:GetPosition(),slot:GetSize()
    local anchors=slot:GetAnchors()
    log(string.format('Anchors: min=(%.2f,%.2f) max=(%.2f,%.2f)',anchors.Minimum.X,anchors.Minimum.Y,anchors.Maximum.X,anchors.Maximum.Y))
    log(string.format('Layout: x=%.1f y=%.1f w=%.1f h=%.1f; canvas=%s',position.X,position.Y,size.X,size.Y,canvas:GetFullName()))
    log('Button: '..button:GetFullName()..'; visible='..tostring(button:IsVisible())..'; canvas visible='..tostring(canvas:IsVisible()))
    pcall(createColorToggle,found,canvas)
    kt.t=os.clock()-kt0 -- CLAUDE 2431
    pcall(function()require('goku_blast_hex').apply(canvas,created,specialMenu.widgets(),toggles,log)end) -- CLAUDE 2310 BLAST_HEX: cards into the native honeycomb (cell 1 / cell 2), AYARLAR + RUSH next to them
    menu,widget,widgetController=found,created,pc
    library:SetPropertyValue('bIsFullyLoaded',selected==true)
    log('KAMEHAMEHA entry attached to native Ki skill menu')
    do local tot=os.clock()-kt0;if tot>=.1 then log(string.format('KI_MENU_ATTACH_PERF %.0f ms: find %.0f, widget %.0f, icon %.0f, cards+layout %.0f, toggles+AYARLAR %.0f, honeycomb %.0f (job 2431)',tot*1000,kt.d*1000,(kt.c-kt.d)*1000,(kt.i-kt.c)*1000,(kt.l-kt.i)*1000,(kt.t-kt.l)*1000,(tot-kt.t)*1000))end end
end
assert(type(LoopAsync)=='function' and type(ExecuteInGameThread)=='function','Scheduler unavailable')
attack=require('special_beam_runtime').new(helpers,log,function(candidate)
    local pc=helpers.GetPlayerController()
    if candidate then return valid(pc) and localMenu(candidate,pc) end
    -- Claude 2026-11-02 (optimisation audit): pcall - a stale menu during map exit threw on every attack tick
    local shown=false;pcall(function()shown=valid(menu) and menu:IsInViewport() and menu:IsVisible()end)
    return shown
end,_G.GOKU_KAME_ENGINE_PROBE==true)
-- Power-relative time (ZAMAN option), 10 Hz on the game thread.
local playerDelayClock=require('goku_player_delays').new(helpers,log)
Travel.loop(16,function()
    local ok,why=pcall(playerDelayClock.tick)
    if not ok and tostring(why)~=lastPlayerDelayError then lastPlayerDelayError=tostring(why);log('Player delay: '..lastPlayerDelayError)end
end)
local ownedSkillClock=require('goku_owned_skill_time').new(helpers,log)
local playerTimerClock=require('goku_player_timers').new(helpers,log)
local lastNativeSkillDiagnostic=-math.huge
Travel.loop(16,function()
    local ok,why=pcall(playerTimerClock.tick)
    if not ok and tostring(why)~=lastPlayerTimerError then lastPlayerTimerError=tostring(why);log('Player timer: '..lastPlayerTimerError)end
    if os.time()-lastNativeSkillDiagnostic>=5 then
        lastNativeSkillDiagnostic=os.time()
        local d=require('goku_player_delays');local t=require('goku_player_timers');local o=require('goku_owned_skill_time')
        if d.started>0 or t.started>0 or next(o.hits) or tempoOption.mode~='off'then
            log(string.format('NATIVE_SKILL delays=%d/%d pending=%d timers=%d/%d active=%d projectiles=%d fx=%d | tracked now: actors %d, fx %d (job 1490: the first numbers are lifetime counters)',d.resumed,d.started,d.count,t.fired,t.started,t.count,o.hits.spawn or 0,o.hits.fx or 0,o.actorCount or 0,o.effectCount or 0))
        end
    end
end)
Travel.loop(100,function()
    local ok,why=pcall(ownedSkillClock.tick)
    if not ok and tostring(why)~=lastOwnedSkillError then lastOwnedSkillError=tostring(why);log('Owned skill clock: '..lastOwnedSkillError)end
end)
local tempo=tempoOption.new(helpers,log)
local tempoQueued=false
local tempoNeedsReset=false
Travel.listen(function()tempoQueued=false;tempoNeedsReset=true;_G.GokuKiMenuShown=false end) -- CLAUDE 2431
LoopAsync(100,function()
    if tempoQueued then return false end
    -- Option off and nothing left to restore: no game-thread work at all.
    if tempoOption.mode=='off' and not tempoOption.dirty then return false end
    tempoQueued=true
    ExecuteInGameThread(function()
        if tempoNeedsReset then tempo=tempoOption.new(helpers,log);tempoNeedsReset=false end
        local ok,why=pcall(tempo.tick)
        tempoQueued=false
        if not ok and tostring(why)~=lastTempoError then lastTempoError=tostring(why);log('TEMPO error: '..lastTempoError) end
    end)
    return false
end)
LoopAsync(500,function()
    if queued then return false end
    queued=true
    ExecuteInGameThread(function()
        local ok,why=pcall(tick)
        queued=false
        if not ok and tostring(why)~=lastError then lastError=tostring(why);log(lastError) end
    end)
    return false
end)
log('Kamehameha test adapter loaded; original DBSZ beam FX pending')
-- Claude 2026-10-22: enemy-only attacks castable by Goku (Numpad 1-0 / PgUp-PgDn + End), Spirit x100 per hit.
do local ok,m=pcall(require,'goku_enemy_skills');if ok then local s,why=pcall(m.start,helpers,log);if not s then log('Enemy skills: '..tostring(why))end else log('Enemy skills module: '..tostring(m))end end
