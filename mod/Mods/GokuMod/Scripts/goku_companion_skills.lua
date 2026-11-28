-- Claude 2026-11-01 (user 03:08 '3unu de yap'): COMPANION_SKILLS - companions use the player's beam skill set (taken at spawn from the
-- player's character family, same mapping as GokuKameMenu special_beams): Goku / Black / Gohan -> Kamehameha, Vegeta / Trunks ->
-- Final Flash + Galick Gun, Broly -> Gigantic Cannon + Mouth Beam. Our owned DBSZ beam clips on the companion body, Razul's native
-- NS_Energy orb + NS_Beam (as the player's Razul-style beam), damage through the same native Dajir route as the player's beam
-- (Health write + HealthSet + CheckDead). One beam every 8-15 s while fighting, 1.3 s charge, 1.6 s beam.
-- COMPANION_ALSANIM: on the ground (not fighting, not in a skill) the body runs the player's own ALS anim blueprint, fed from Lua
-- with the companion's velocity / gait, so walking / running / idling look like ours; fights switch back to the native body anim.
-- job 1350 COMPANION_TEMPO: held beam 2-4 s (was 5-10), 3-6 s between beams (x difficulty beamScale), some beams are 0.6 s short bursts
-- job 1352 (user 21:04): beam usage (long beam or 0.6 s burst) at most once every 15 s on every difficulty; gap 15-25 s x beamScale, min 15 s
local M={CHARGE=1.3,FIRE=1.6,PULSE=.25,BEAM_X=6,HOLD_MIN=2,HOLD_MAX=4,GAP_MIN=15,GAP_MAX=25,MIN_GAP=15,BURST=.6,POOL=.3}
-- Claude 2026-11-11 job 1414b BEAM_DMG (user 23:03 'onlarin isin hasarlarini %90 azalt'): every companion beam pulse (friends and enemies,
--  all kinds incl. SBC / Big Bang / Final Kamehameha) deals x0.10 of the old amount; melee unchanged.
M.BEAM_DMG=.1
local function lvl()local ok,D=pcall(require,'goku_companion_difficulty');if ok and type(D)=='table'then local g,L=pcall(D.get);if g and type(L)=='table'then return L end end;return{beamScale=1,burst=.35}end
local function valid(o)if not o or(type(o)~='userdata'and type(o)~='table')then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function set(o,k,v)pcall(function()o:SetPropertyValue(k,v)end)end
local function finite(v)return type(v)=='number'and v==v and math.abs(v)<math.huge end
local KAME='/Game/GokuForms/Animations/Kamehameha/ALS/'
local SETS={
 Kamehameha={charge=KAME..'A_0000_40_S_BST_a001_ry1_2CG1',hold=KAME..'Goku_Kame_ChargeHold',fire=KAME..'A_0000_40_S_BST_a001_ry1_3HT1',loop=KAME..'A_0000_40_S_BST_a001_ry1_4LP1',ending=KAME..'A_0000_40_S_BST_a001_ry1_6OT2',color={R=.05,G=.35,B=1}},
 FinalFlash={charge='/Game/GokuBeamSpecials/Animations/ALS/A_0020_31_S_BST_a001_ry1_2CG1',hold='/Game/GokuBeamHoldFix/Animations/ALS/A_0020_31_S_BST_a001_ry1_ChargeHold',fire='/Game/GokuBeamSpecials/Animations/ALS/A_0020_31_S_BST_a001_ry1_3HT1',loop='/Game/GokuBeamSpecials/Animations/ALS/A_0020_31_S_BST_a001_ry1_4LP1',ending='/Game/GokuBeamSpecials/Animations/ALS/A_0020_31_S_BST_a001_ry1_6OT2',color={R=1,G=.78,B=.025},scale=1.3},
 GalickGun={charge='/Game/GokuBeamSpecials/Animations/ALS/A_0020_60_S_BST_a001_ry1_2CG1',hold='/Game/GokuBeamHoldFix/Animations/ALS/A_0020_60_S_BST_a001_ry1_ChargeHold',fire='/Game/GokuBeamSpecials/Animations/ALS/A_0020_60_S_BST_a001_ry1_3HT1',loop='/Game/GokuBeamSpecials/Animations/ALS/A_0020_60_S_BST_a001_ry1_4LP1',ending='/Game/GokuBeamSpecials/Animations/ALS/A_0020_60_S_BST_a001_ry1_6OT2',color={R=.6,G=.025,B=1},scale=.7},
 GiganticCannon={charge='/Game/GokuSkills30/Animations/ALS/A_0554_S_BST_a001_ry1_2CG1',hold='/Game/GokuSkills30/Animations/ALS/A_0554_S_BST_a001_ry1_ChargeHold',fire='/Game/GokuSkills30/Animations/ALS/A_0554_S_BST_a001_ry1_3HT1',loop='/Game/GokuSkills30/Animations/ALS/A_0554_S_BST_a001_ry1_4LP1',ending='/Game/GokuSkills30/Animations/ALS/A_0554_S_BST_a001_ry1_6OT2',color={R=.22,G=1,B=.08},scale=1.3},
 MouthBeam={charge='/Game/GokuBeamSpecials/Animations/ALS/A_0555_S_BST_a002_ry2_2CG1',hold='/Game/GokuBeamHoldFix/Animations/ALS/A_0555_S_BST_a002_ry2_ChargeHold',fire='/Game/GokuBeamSpecials/Animations/ALS/A_0555_S_BST_a002_ry2_3HT1',loop='/Game/GokuBeamSpecials/Animations/ALS/A_0555_S_BST_a002_ry2_4LP1',ending='/Game/GokuBeamSpecials/Animations/ALS/A_0555_S_BST_a002_ry2_6OT2',color={R=.18,G=1,B=.025},mouth=true},
}
-- Claude 2026-11-07 job 1374 GOGETA: like the player's Gogeta (GokuKameMenu special_beams.fusionSlot) - KAMEHAMEHA (A_0110_S_BST) and
--  BIG BANG KAMEHAMEHA (A_0110_00_T_UDM, x2 damage like Final Flash) from /Game/GokuFusionSkills; without those clips a plain Kamehameha.
local FUS='/Game/GokuFusionSkills/Animations/ALS/'
SETS.GogetaKamehameha={charge=FUS..'A_0110_S_BST_a001_ry1_2CG1',hold=FUS..'A_0110_S_BST_a001_ry1_ChargeHold',fire=FUS..'A_0110_S_BST_a001_ry1_3HT1',loop=FUS..'A_0110_S_BST_a001_ry1_4LP1',ending=FUS..'A_0110_S_BST_a001_ry1_6OT2',color={R=.05,G=.35,B=1}}
SETS.BigBang={charge=FUS..'A_0110_00_T_UDM_a001_ry1_ChargeHold',hold=FUS..'A_0110_00_T_UDM_a001_ry1_ChargeHold',fire=FUS..'A_0110_00_T_UDM_a001_ry1_3HT1',loop=FUS..'A_0110_00_T_UDM_a001_ry1_4LP1',ending=FUS..'A_0110_00_T_UDM_a001_ry1_6OT2',color={R=.1,G=.45,B=1},scale=1.4}
-- Claude 2026-11-07 job 1394 COMPANION_VEGITO: like the player's Vegito (GokuKameMenu special_beams.fusionSlot) - FINAL KAMEHAMEHA
--  (DBSZ Vegito ult A_0100_00_T_UDM; Blue / SSBE forms A_0100_02_T_UDM) from /Game/GokuFusionSkills, x2 damage like Final Flash / Big
--  Bang; the clip variant follows the companion's current form (M.setFor); without the clips a plain Kamehameha.
SETS.FinalKamehameha={charge=FUS..'A_0100_00_T_UDM_a001_ry1_ChargeHold',hold=FUS..'A_0100_00_T_UDM_a001_ry1_ChargeHold',fire=FUS..'A_0100_00_T_UDM_a001_ry1_3HT1',loop=FUS..'A_0100_00_T_UDM_a001_ry1_4LP1',ending=FUS..'A_0100_00_T_UDM_a001_ry1_6OT2',color={R=.1,G=.45,B=1},scale=1.25}
SETS.FinalKamehamehaBlue={charge=FUS..'A_0100_02_T_UDM_a001_ry1_ChargeHold',hold=FUS..'A_0100_02_T_UDM_a001_ry1_ChargeHold',fire=FUS..'A_0100_02_T_UDM_a001_ry1_3HT1',loop=FUS..'A_0100_02_T_UDM_a001_ry1_4LP1',ending=FUS..'A_0100_02_T_UDM_a001_ry1_6OT2',color={R=.1,G=.45,B=1},scale=1.25}
M.noFinalKame=false
-- Claude 2026-11-07 job 1401b SBC: Gohan companions also fire SPECIAL BEAM CANNON now and then (like the player's Gohan, GokuKameMenu
--  special_beams): DBSZ 0032_31 clips (/Game/GokuEnergySupers, ZZ_GokuEnergySupers_P), thin yellow beam from the fingertips, Galick Gun damage
--  (not STRONG), ignores every damage reduction (companion DR pool incl. Broly / Kale / Kefla ladder) and a blocking player's guard. ~30 % of
--  Gohan's beams; Mods/GokuKameMenu/sbc.txt = off -> none; clips missing -> Kamehameha only. RAKIP ISIN: KAPALI stops it like every beam.
local SBC_A='/Game/GokuEnergySupers/Animations/ALS/A_0032_31_S_BST_a002_ry2_'
SETS.SpecialBeamCannon={charge=SBC_A..'2CG1',hold=SBC_A..'2CG1',fire=SBC_A..'3HT1',loop=SBC_A..'4LP1',ending=SBC_A..'6OT2',color={R=1,G=.82,B=.15},scale=.35,mouth='finger',noTip=true}
-- Claude 2026-11-08 job 1406b SBC_NO_BLAST: the companion SBC beam (no explosion / crater anyway) also drops NS_Beam's 'Tip_Burst' at the target
M.SBC_TIP_OFF={'Tip_Burst'}
M.noSBC=false;M.SBC_SHARE=.3
function M.sbcOn()local fh=io.open('Mods/GokuKameMenu/sbc.txt','r');if not fh then return true end;local v=fh:read('*l')or'';fh:close();return v:match('^%s*off')==nil end
function M.pick(kinds)
 local other={};local has=false
 for _,k in ipairs(kinds)do if k=='SpecialBeamCannon'then has=true else other[#other+1]=k end end
 if has and(#other==0 or(M.sbcOn()and math.random()<M.SBC_SHARE))then return'SpecialBeamCannon'end
 if #other==0 then return kinds[math.random(#kinds)]end
 return other[math.random(#other)]
end
M.FINGERS={'index_03_r','middle_03_r','index_02_r','hand_r'}
function M.sock(body,mouth)
 if mouth=='finger'then for _,n in ipairs(M.FINGERS)do local ok,y=pcall(function()return body:DoesSocketExist(FName(n))end);if ok and y==true then return n end end;return'head'end
 return mouth and'head'or'hand_r'
end
-- DR scale s of a companion (native pool = real x s), read from GokuMod goku_companion_dr's live file (0.5 s cache)
M.DR_LIVE='Mods/GokuMod/companion_dr_live.txt';local drAt,drRows=-1e9,{}
function M.drScale(t)
 local now=os.clock()
 if now-drAt>=.5 or now<drAt then drAt=now;local rows={};pcall(function()local fh=io.open(M.DR_LIVE,'r');if not fh then return end;for line in fh:lines()do local n,p,s=line:match('^(.-)\t([^\t]+)\t([^\t]+)')if n then rows[n]=tonumber(s)end end;fh:close()end);drRows=rows end
 local ok,n=pcall(function()return t:GetFullName()end);return ok and drRows[n]or nil
end
function M.setFor(kind,e)
 if kind=='FinalKamehameha'then local id=tostring(e and e.hero and e.hero.id or'');if id:find('Blue')or id:find('SSBE')then return SETS.FinalKamehamehaBlue end end
 return SETS[kind]
end
M.noFusion=false
M.STRONG={FinalFlash=true,BigBang=true,FinalKamehameha=true} -- job 1394
function M.kinds(family)
 if family=='Vegeta'or family=='Trunks'or family=='Mini'then return{'FinalFlash','GalickGun'}end
 if family=='Gogeta'then if M.noFusion then return{'Kamehameha'}end;return{'GogetaKamehameha','BigBang'}end -- job 1374
 if family=='Vegito'then if M.noFinalKame then return{'Kamehameha'}end;return{'FinalKamehameha'}end -- job 1394 COMPANION_VEGITO
 if family=='Broly'then return{'GiganticCannon','MouthBeam'}end
 if family=='Gohan'and not M.noSBC and M.sbcOn()then return{'Kamehameha','SpecialBeamCannon'}end -- job 1401b SBC
 return{'Kamehameha'}
end
-- COMPANION_SKILLSET (user 01.11 10:52 'artik benim skill setimi kullansinlar'): the beams come from the player's own equipped skill
-- slots (KiSelection_S1..S3 of the walking body, as GokuKameMenu fills them): goku_kamehameha = the family beam (Kamehameha / Final Flash /
-- Gigantic Cannon), vegeta_galick_gun = Galick Gun, broly_mouth_beam = Mouth Beam. Re-read every 5 s, so a change in the skill menu
-- reaches the companions. Native (non-mod) skills have no companion version yet: they are logged; with none of ours equipped the family set is used.
-- COMPANION_SKILLSET2 (user 11:38): 'family' is the companion's own character. Any of our beams in the player's slots becomes that
-- character's version: Vegeta / Trunks / Mini = Final Flash + Galick Gun (2nd slot), Broly = Gigantic Cannon + Mouth Beam (2nd slot),
-- Goku / Black / Gohan = Kamehameha.
local OURS={goku_kamehameha=true,vegeta_galick_gun=true,broly_mouth_beam=true,gohan_special_beam_cannon=true} -- job 1401b: + SBC
local seenNative={}
function M.playerKinds(family,log)
 local okH,H=pcall(require,'UEHelpers');if not okH then return nil end
 local pc=H.GetPlayerController();if not valid(pc)then return nil end
 local pawn=prop(pc,'Pawn');if not valid(pawn)then return nil end
 local actor=pawn;local ref=prop(pawn,'PlayerReference');if valid(ref)and prop(ref,'KiSelection_S1')~=nil then actor=ref end
 local out,have={},{}
 for i=1,3 do
  local v=prop(actor,'KiSelection_S'..i);local ok,txt=pcall(function()return type(v)=='string'and v or v:ToString()end);txt=ok and txt or''
  if OURS[txt]then for _,kind in ipairs(M.kinds(family))do if not have[kind]then have[kind]=true;out[#out+1]=kind end end
  elseif txt~=''and txt~='None'and not seenNative[txt]then seenNative[txt]=true;if log then log('COMPANION_SKILLSET slot '..i..' native skill '..txt..' (no companion version yet)')end end
 end
 if #out>0 then return out end
end
local function vec(x,y,z)return{X=x,Y=y,Z=z}end
function M.new(log,asset)
 local api={};local niagara=StaticFindObject('/Script/Niagara.Default__NiagaraFunctionLibrary')
 local function sys(p)local o=StaticFindObject(p..'.'..p:match('[^/]+$'));if not valid(o)then pcall(function()o=require('goku_skill_preload').get(p,'NiagaraSystem')end)end;return valid(o)and o or nil end -- job 1492 SKILL_PRELOAD: a missing beam FX is queued (idle load), never loaded here
 local function anim(p,hot)if not p then return nil end;local o=StaticFindObject(p..'.'..p:match('[^/]+$'));if valid(o)then return o end
  if hot then pcall(function()o=require('goku_skill_preload').get(p,'AnimSequence')end);return valid(o)and o or nil end -- job 1492: in the beam itself (kinds changed after spawn) no blocking load
  local ok,a=pcall(asset,p..'.'..p:match('[^/]+$'),'AnimSequence');return ok and a or nil end
 local slotName
 function api.learnSlot(montage)
  if slotName or not valid(montage)then return end
  pcall(function()local tracks=montage:GetPropertyValue('SlotAnimTracks');local t=tracks[1];if t and t.get then t=t:get()end;local n=t and t.SlotName;if n then slotName=type(n)=='string'and n or n:ToString()end end)
  if slotName then log('COMPANION_SKILLS native montage slot '..slotName)end
 end
 -- prepares the kinds and preloads their clips at spawn (game thread)
 function api.prepare(e,family)
  if family=='Gogeta'and not M.noFusion and not anim(SETS.BigBang.hold)and not anim(SETS.GogetaKamehameha.charge)then M.noFusion=true;log('COMPANION_SKILLS Gogeta fusion clips missing -> Kamehameha')end -- job 1374
  if family=='Vegito'and not M.noFinalKame and not anim(SETS.FinalKamehameha.hold)then M.noFinalKame=true;log('COMPANION_SKILLS Vegito Final Kamehameha clips missing -> Kamehameha')end -- job 1394
  if family=='Gohan'and not M.noSBC and not anim(SETS.SpecialBeamCannon.hold)then M.noSBC=true;log('COMPANION_SKILLS Gohan Special Beam Cannon clips missing -> Kamehameha')end -- job 1401b
  e.skills={kinds=M.playerKinds(family,log)or M.kinds(family or'Goku'),family=family,state='idle',next=0,kindsAt=0}
  local ok=0;for _,k in ipairs(e.skills.kinds)do for _,ph in ipairs({'charge','hold','fire','loop','ending'})do if anim(SETS[k][ph])then ok=ok+1 end end end
  log('COMPANION_SKILLS '..table.concat(e.skills.kinds,'+')..' clips='..ok)
 end
 local function play(e,path,loop)
  local body=prop(e.actor,'Mesh');local a=anim(path,true);if not valid(body)or not valid(a)then return end
  pcall(function()local inst=body:GetAnimInstance();inst:PlaySlotAnimationAsDynamicMontage(a,FName(slotName or'DefaultSlot'),.12,.15,1,loop and 999 or 1,-1,0)end)
 end
 local function stopClips(e)local body=prop(e.actor,'Mesh');pcall(function()body:GetAnimInstance():Montage_Stop(.15,nil)end)end
 local function handPoint(e,mouth)
  local body=prop(e.actor,'Mesh');local p
  pcall(function()p=body:GetSocketLocation(FName(M.sock(body,mouth)))end) -- job 1401b: 'finger' = fingertips (SBC)
  if not p then local a=e.actor:K2_GetActorLocation();p=vec(a.X,a.Y,a.Z+40)end;return p
 end
 local function face(e,t)
  local a=e.actor:K2_GetActorLocation();local p=t:K2_GetActorLocation()
  pcall(function()e.actor:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(p.Y-a.Y,p.X-a.X)),Roll=0},false)end)
 end
 -- job 1350 / 1352: the player (walking body, or the flight pawn -> PlayerReference) takes companion beam / rush damage; an Invincible /
 -- bCanBeDamaged=false player (UI / MUI dodge window) takes none
 local function playerOf(t)
  local okH,H=pcall(require,'UEHelpers');if not okH then return nil end
  local pc=H.GetPlayerController();if not valid(pc)then return nil end
  local pawn=pc:K2_GetPawn();if not valid(pawn)then return nil end
  local owner=prop(pawn,'PlayerReference');if not valid(owner)then owner=pawn end
  local n=t:GetFullName();if n==pawn:GetFullName()or n==owner:GetFullName()then return owner end
 end
 api.playerOf=playerOf
 -- job 1352 (user 21:03 'canim 1e iniyor ama olmuyorum, can bari mavi kaliyor'): the player takes companion damage through the game's
 -- own damage event: ALS HealthMinus on the walking body, BP_Player HealthMinusFlying while flying - health bar, hurt reaction, damage
 -- guards and the normal death run as for a native hit; no 1-HP floor. HitAmount type from the UFunction: double -> the whole amount;
 -- int32 / unknown -> health pre-set so one native 1-point hit lands the exact result; call failed -> direct write + WidgetHealth.
 local FN={walk='/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C:HealthMinus',
  fly='/Game/SuperheroFlight/Blueprints/Characters/BP_Player.BP_Player_C:HealthMinusFlying'}
 local hitKinds={};local pool={amount=0,at=-1e9};local dmgLogs=0;local INT_MAX=2147483647
 local function hitKind(which)
  if hitKinds[which]~=nil then return hitKinds[which]end;hitKinds[which]=false
  pcall(function()local fn=StaticFindObject(FN[which]);if not valid(fn)then return end
   fn:ForEachProperty(function(p)if p:GetFName():ToString()=='HitAmount'then local k=p:GetClass():GetFName():ToString()
    hitKinds[which]=(k=='DoubleProperty'or k=='FloatProperty')and'double'or(k=='IntProperty'and'int')or false end end)end)
  log('COMPANION_DAMAGE '..which..' HitAmount='..tostring(hitKinds[which]));return hitKinds[which]
 end
 local function rekInv()local G=rawget(_G,'GokuRekInvOn');if type(G)~='function'then return false end;local ok,v=pcall(G);return ok and v==true end -- job 1486
 local function hitPlayer(t,pl,amount,attacker)
  local hp=prop(pl,'HealthPlayer');if not finite(hp)or hp<=0 or not finite(amount)or amount<=0 then return end
  do local G=rawget(_G,'GokuBalanceHit');if type(G)=='function'then local ok,v=pcall(G,attacker,amount);v=ok and tonumber(v);if v then amount=v end end;if not(amount>0)then return end end -- job 1455 GUC DENGESI
  local fly=t:GetFullName()~=pl:GetFullName();local which=fly and'fly'or'walk';local kind=hitKind(which)
  if fly and not kind and hitKind('walk')then which='walk';kind=hitKind('walk')end
  local obj=which=='fly'and t or pl
  local function call(x)local G=rawget(_G,'GokuRekOwn');if type(G)=='function'then G(true)end;local r=pcall(function()if which=='fly'then obj:HealthMinusFlying(x,attacker)else obj:HealthMinus(x,false,0,0,attacker,false)end end);if type(G)=='function'then G(false)end;return r end -- job 1493: own call, not a native hit
  local route,ok
  local rg=rekInv() -- job 1486: under the REKABET native guard (player Invincible) the hit lands through the pre-set route
  if kind=='double'and not rg then route='native';ok=call(amount)
  elseif kind=='int'and amount<=INT_MAX and not rg then route='native-int';ok=call(math.max(1,math.floor(amount+.5)))
  else route='native-preset'
   -- CLAUDE 3005 COMPANION_DODGE: this route lowers HealthPlayer itself (goku_instinct only sees 1 HP), so the player's dodge is rolled here
   do local D=rawget(_G,'GokuDodgeHit');if type(D)=='function'then local okD,d,tk,w=pcall(D,attacker)
    if okD and d then call(1);if dmgLogs<12 then dmgLogs=dmgLogs+1;log(string.format('COMPANION_DAMAGE player DODGED (%s) %s dmg=%.4g',tostring(w),which,amount))end;return end
    if okD and tonumber(tk)and tk<1 then amount=amount*tk end end end
   local left=hp-amount;pl:SetPropertyValue('HealthPlayer',left>0 and left+1 or 1);ok=call(1)
   if not ok then pl:SetPropertyValue('HealthPlayer',hp)end
  end
  if not ok then route='direct';pl:SetPropertyValue('HealthPlayer',math.max(0,hp-amount))end
  pcall(function()pl:WidgetHealth()end)
  pcall(function()local G=rawget(_G,'GokuPursuitForeign');local a2=tonumber(prop(pl,'HealthPlayer'));if type(G)=='function'and finite(a2)and a2<hp then G(attacker,hp-a2)end end) -- job 1434b PURSUIT_GUARD_OWN: pursuit guard booking
  if dmgLogs<12 then dmgLogs=dmgLogs+1;log(string.format('COMPANION_DAMAGE player route=%s %s dmg=%.4g hp %.4g -> %.4g',route,which,amount,hp,tonumber(prop(pl,'HealthPlayer'))or -1))end
 end
 -- job 1365 ENEMY_BLOCK (user: 'isin saldirisi benim block'u bozuyor'): the native-preset route lowered HealthPlayer BEFORE the native
 --  HealthMinus, so a blocking player still lost the whole beam / rush hit (and HealthMinusFlying always plays the hit animation).
 --  Now a blocking player (walking body BLOCKING / flight pawn Blockin) takes nothing from companion beams / rush - like a native
 --  blocked melee hit (HealthMinus(0): no damage) but without the low-ki guard break; walking: native BlockSuccessful(0) (block VFX,
 --  small shake, KiMeter unchanged) at most every 0.5 s.
 local blockAt,blockLogs=-1e9,0
 function api.playerBlocking(t,pl)
  local fly=t:GetFullName()~=pl:GetFullName()
  if fly and prop(t,'Blockin')==true then return'fly'end
  if prop(pl,'BLOCKING')==true then return fly and'fly-ref'or'walk'end
  return nil
 end
 local function blockedHit(t,pl,amount,vt)
  local ok,how=pcall(api.playerBlocking,t,pl);if not ok or not how then return false end
  pool.amount=0;pool.blocked=(pool.blocked or 0)+amount
  local now=vt or 0
  if now-blockAt>=.5 or now<blockAt then blockAt=now
   if how=='walk'then pcall(function()pl:BlockSuccessful(0)end)end
   if blockLogs<12 then blockLogs=blockLogs+1;log(string.format('COMPANION_BLOCK %s blocked companion hit %.4g (no damage, no guard break)',how,pool.blocked))end
   pool.blocked=0
  end
  return true
 end
 api.blockedHit=blockedHit
 local function damage(t,amount,attacker,vt,pierce) -- job 1401b: pierce = SBC (no block, no DR)
  if not valid(t)or not finite(amount)or amount<=0 then return end
  pcall(function()
   if prop(t,'Invincible')==true and not(playerOf(t)and rekInv())then return end -- job 1493: the REKABET guard flags are ours
   local pl=playerOf(t)
   if pl then
    if not rekInv()and(prop(t,'bCanBeDamaged')==false or prop(pl,'Invincible')==true or prop(pl,'bCanBeDamaged')==false)then return end -- job 1486 / 1493
    if not pierce and blockedHit(t,pl,amount,vt)then return end -- job 1365 ENEMY_BLOCK (job 1401b: SBC pierces the guard)
    -- job 1352: pooled, then the game's own damage event (see hitPlayer)
    pool.amount=pool.amount+amount;pool.attacker=attacker or pool.attacker
    local hp=prop(pl,'HealthPlayer')
    if vt==nil or vt-pool.at>=M.POOL or vt<pool.at or(finite(hp)and pool.amount>=hp)then
     local x=pool.amount;pool.amount=0;pool.at=vt or 0;hitPlayer(t,pl,x,pool.attacker)
    end
    return
   end
   local hb=prop(t,'Health');if finite(hb)and hb>0 then
    do local G=rawget(_G,'GokuCompanionVirtualIn');if type(G)=='function'then local okV,x=pcall(G,t,amount);if okV and finite(x)then amount=x end end end -- Claude 2026-11-14 job 1491 VIRTUAL_STATS: / the target's k
    local mark;if pierce then local sc=M.drScale(t);if finite(sc)and sc>1 then amount=math.min(3e38,amount*sc)end elseif api.drOf then local ok,k,m=pcall(api.drOf,t);if ok and finite(k)then amount=amount*math.max(0,math.min(1,k));mark=m end end -- job 1401b: SBC = true damage -- job 1355 COMPANION_DR
    do local G=rawget(_G,'GokuRekCap');if type(G)=='function'then local okC,c=pcall(G,t);c=okC and tonumber(c);if c and c>0 and amount>c then amount=c end end end -- job 1486 REKABET_CAP (companion hit on a rival)
    local after=math.max(0,hb-amount);t:SetPropertyValue('Health',after);do local G=rawget(_G,'GokuCompanionVExpect');if type(G)=='function'then pcall(G,t,after)end end; -- job 1500: already scaled
    if mark then pcall(mark,hb-after)end;pcall(function()t:HealthSet(after<=0)end)
    if after<=0 then pcall(function()t:CheckDead()end)end;return
   end
   local ha=prop(t,'HealthAI');if finite(ha)and ha>0 then t:SetPropertyValue('HealthAI',math.max(0,ha-amount));pcall(function()t:HealthAIDecrease(0)end)end
  end)
 end
 local function stopFx(s)for _,k in ipairs({'orb','beam'})do local c=s[k];if valid(c)then pcall(function()c:DeactivateImmediate()end);pcall(function()c:K2_DestroyComponent(c:GetOwner())end)end;s[k]=nil end end
 local function beamParams(s,set,start,stop)
  local c=s.beam;if not valid(c)then return end
  local dx,dy,dz=stop.X-start.X,stop.Y-start.Y,stop.Z-start.Z;local l=math.max(1,math.sqrt(dx*dx+dy*dy+dz*dz))
  local k=(set.scale or 1)*6;local col=set.color
  if set.noTip and s.tipOff~=c then s.tipOff=c;for _,n in ipairs(M.SBC_TIP_OFF)do pcall(function()c:SetEmitterEnable(FName(n),false)end)end end -- job 1406b
  pcall(function()
   c:K2_SetWorldLocation(stop,false,{},true)
   c:SetVariableVec3(FName('User.Beam Start'),start);c:SetVariableVec3(FName('User.Beam End'),stop);c:SetVariableVec3(FName('User.Axis'),vec(dx/l,dy/l,dz/l))
   c:SetVariableLinearColor(FName('User.ColorEnergy'),{R=col.R*7,G=col.G*7,B=col.B*7,A=1});c:SetVariableFloat(FName('User.Scale_E'),k);c:SetVariableVec3(FName('User.Scale_E_Mesh'),vec(k,k,k))
  end)
 end
 -- returns true while a skill owns the body (movement / facing skipped by the caller)
 function api.tick(e,vt,target,busy,voice)
  local s=e.skills;if not s then return false end
  if s.state=='idle'then
   -- COMPANION_FASTBEAM (user 01.11 14:12): first beam after 1-2 s, 4-7 s between beams, 2-4 s after a target falls
   if s.next==0 then s.next=vt+1+math.random() end
   if not busy or not valid(target)or vt<s.next then return false end
   if s.lastUse and vt-s.lastUse<M.MIN_GAP and vt>=s.lastUse and not s.forced then return false end -- job 1352: 15 s floor
   local a=e.actor:K2_GetActorLocation();local p=target:K2_GetActorLocation()
   local dist=math.sqrt((p.X-a.X)^2+(p.Y-a.Y)^2+(p.Z-a.Z)^2);if dist>5000 then return false end
   if vt>=(s.kindsAt or 0)then s.kindsAt=vt+5
    local fam=s.family;if api.familyFn then local ok,f=pcall(api.familyFn);if ok and f then fam=f end end
    local k=M.playerKinds(fam,log);if k and table.concat(k,'+')~=table.concat(s.kinds,'+')then s.kinds=k;log('COMPANION_SKILLSET '..table.concat(k,'+'))end
   end
   s.kind=(s.wantKind and SETS[s.wantKind]and s.wantKind)or M.pick(s.kinds);s.wantKind=nil;s.set=M.setFor(s.kind,e)or SETS[s.kind]; -- job 1480 ALTAI kind request
  s.target=target;s.state='charge';s.t=vt;s.hitAt=nil
   pcall(function()local acm=prop(e.actor,'CharacterMovement');acm:StopMovementImmediately()end)
   if s.wantBurst~=nil then s.burst=s.wantBurst==true;s.wantBurst=nil else s.burst=math.random()<(lvl().burst or .35)end -- job 1350 COMPANION_TEMPO: 0.6 s short beam, no charge (job 1480 ALTAI: one-shot burst / full beam request)
   s.lastUse=vt;s.forced=nil -- job 1352: a burst counts as a beam use too
   if s.burst then face(e,target);s.state='fire';s.t=vt;s.lastPulse=vt;s.looped=false;play(e,s.set.fire,false)
    pcall(function()local stop=target:K2_GetActorLocation()
     s.beam=niagara:SpawnSystemAtLocation(e.actor,sys('/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Beam'),stop,{Pitch=0,Yaw=0,Roll=0},vec(1,1,1),true,false,0,true)
     beamParams(s,s.set,handPoint(e,s.set.mouth),stop);s.beam:Activate(true)end)
    if voice then voice.event(e,'beamFire',vt)end
    log('COMPANION_SKILLS '..s.kind..' burst');return true
   end
   face(e,target);play(e,s.set.charge,false);s.held=false
   pcall(function()local o=sys('/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Energy');local body=prop(e.actor,'Mesh')
    s.orb=niagara:SpawnSystemAttached(o,body,FName(M.sock(body,s.set.mouth)),vec(0,s.set.mouth=='finger'and 0 or 10,0),{Pitch=0,Yaw=0,Roll=0},0,true,true,0,true)
    s.orb:SetVariableFloat(FName('User.LifeTimeEnergy'),30);local c=s.set.color
    s.orb:SetVariableLinearColor(FName('User.ColorEnergy'),{R=c.R*100,G=c.G*100,B=c.B*100,A=1});s.orb:SetVariableFloat(FName('User.Scale'),.6)end)
   if voice then voice.event(e,'beamCharge',vt)end
   log('COMPANION_SKILLS '..s.kind)
   return true
  end
  local t=s.target
  if not valid(t)or prop(t,'dead?')==true then stopFx(s);stopClips(e);s.state='idle';s.next=vt+2+math.random()*2;return false end
  face(e,t)
  if s.state=='charge'then
   if not s.held and vt-s.t>.9 then s.held=true;play(e,s.set.hold,true)end
   if vt-s.t>=M.CHARGE then
    s.state='fire';s.t=vt;s.lastPulse=vt;play(e,s.set.fire,false);s.looped=false
    if valid(s.orb)then pcall(function()s.orb:DeactivateImmediate()end)end
    pcall(function()local start=handPoint(e,s.set.mouth);local stop=t:K2_GetActorLocation()
     s.beam=niagara:SpawnSystemAtLocation(e.actor,sys('/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Beam'),stop,{Pitch=0,Yaw=0,Roll=0},vec(1,1,1),true,false,0,true)
     beamParams(s,s.set,start,stop);s.beam:Activate(true)end)
    if voice then voice.event(e,'beamFire',vt)end
   end
   return true
  end
  if s.state=='fire'then
   if not s.burst and not s.looped and vt-s.t>.4 then s.looped=true;play(e,s.set.loop,true)end
   -- COMPANION_BEAMHOLD: the Niagara beam ends on its own after a few seconds; a held beam is spawned again when it stops
   if not s.beamCheck or vt>=s.beamCheck then s.beamCheck=vt+.25
    local alive=valid(s.beam);if alive then local ok,on=pcall(function()return s.beam:IsActive()end);alive=not ok or on~=false end
    if not alive then pcall(function()local stop=t:K2_GetActorLocation()
     s.beam=niagara:SpawnSystemAtLocation(e.actor,sys('/Game/SpecialMoves_Energy/Demo/VFX/Niagara/NS_Beam'),stop,{Pitch=0,Yaw=0,Roll=0},vec(1,1,1),true,false,0,true)
     beamParams(s,s.set,handPoint(e,s.set.mouth),stop);s.beam:Activate(true)end)end
   end
   beamParams(s,s.set,handPoint(e,s.set.mouth),t:K2_GetActorLocation())
   while vt-s.lastPulse>=M.PULSE do s.lastPulse=s.lastPulse+M.PULSE;damage(t,(e.hero.stats.damage or 1)*(tonumber(e.hero.stats.vdk)or 1)*M.BEAM_X*M.BEAM_DMG*(M.STRONG[s.kind]and 2 or 1)*((e.duoUntil and vt<e.duoUntil)and 2 or 1),e.actor,vt,s.kind=='SpecialBeamCannon') -- job 801 COMPANION_DUO x2 (job 1401b: SBC pierces)
    -- COMPANION_BEAMHOLD (user 01.11 15:54 'hasar attiktan 5-10 saniye arasi random bi sureden sonra ceksinler'): the beam is held for a
    -- random 5-10 s counted from its first hit instead of 1.6 s
    if not s.hitAt then s.hitAt=vt;s.holdFor=M.HOLD_MIN+math.random()*(M.HOLD_MAX-M.HOLD_MIN)end
   end
   if(s.burst and vt-s.t>=M.BURST)or(s.hitAt and vt-s.hitAt>=s.holdFor)or(not s.hitAt and vt-s.t>=M.FIRE)then stopFx(s);play(e,s.set.ending,false);s.state='end';s.t=vt;s.hitAt=nil end
   return true
  end
  if s.state=='end'then if vt-s.t>=.6 then s.state='idle';local k=tonumber(lvl().beamScale)or 1;s.next=vt+math.max(M.MIN_GAP,(M.GAP_MIN+math.random()*(M.GAP_MAX-M.GAP_MIN))*k);s.burst=nil end;return true end -- job 1350 / 1352 (min 15 s)
  return false
 end
 function api.cancel(e)local s=e.skills;if s then stopFx(s);s.state='idle';s.next=0 end end
 -- job 801 (COMPANION_RUSH / COMPANION_DUO): the native damage route, the learned montage slot, and an immediate beam start
 api.damage=damage
 function api.slot()return slotName end
 function api.force(e,vt)local s=e.skills;if s and s.state=='idle'then s.next=vt;s.forced=true;s.kindsAt=s.kindsAt or 0 end end -- job 1352: the J joint attack skips the 15 s floor
 -- job 1374 SKY_FIX (log 12:15:35 'GOKU - SSJ 156 m above the player [mode=3 ... rush=false skill=fire]'): while a beam owns the body it
 --  never rises above max(start Z, target Z) + 1 m; when the beam ends (or is cancelled) GravityScale / Walking come back.
 local function zStart(e,s)s.z0=nil;s.zFix=nil;pcall(function()local A=e.actor:K2_GetActorLocation();s.z0=A.Z end)
  pcall(function()local cm=prop(e.actor,'CharacterMovement');s.grav=tonumber(prop(cm,'GravityScale'))end)end
 local function zHold(e,s)
  if not s.z0 then return end;local a=e.actor;local P=a:K2_GetActorLocation();local top=s.z0
  if valid(s.target)then local ok,q=pcall(function()return s.target:K2_GetActorLocation()end);if ok and q and tonumber(q.Z)then top=math.max(top,q.Z)end end
  top=top+100;if not(tonumber(P.Z)and P.Z>top)then return end
  pcall(function()a:K2_SetActorLocation({X=P.X,Y=P.Y,Z=top},false,{},true)end)
  pcall(function()local cm=prop(a,'CharacterMovement');local v=prop(cm,'Velocity');cm:SetPropertyValue('Velocity',{X=v.X,Y=v.Y,Z=math.min(0,v.Z)})end)
  s.zFix=(s.zFix or 0)+1
 end
 local function zEnd(e,s)
  local a=e.actor;local cm=valid(a)and prop(a,'CharacterMovement');if not valid(cm)then return end
  local g=tonumber(prop(cm,'GravityScale'));if g and g<=0 then local back=(tonumber(s.grav)and s.grav>0)and s.grav or 1;set(cm,'GravityScale',back)end
  local mode=prop(cm,'MovementMode');if not e.fbOn and mode==3 then pcall(function()cm:SetMovementMode(1,0)end)end
  pcall(function()local v=prop(cm,'Velocity');if tonumber(v.Z)and v.Z>0 then cm:SetPropertyValue('Velocity',{X=v.X,Y=v.Y,Z=0})end end)
  if s.zFix and(api.zLogs or 0)<12 then api.zLogs=(api.zLogs or 0)+1;log('COMPANION_SKILLS z-lock '..tostring(s.kind)..' '..s.zFix..' x')end
  s.z0=nil;s.zFix=nil
 end
 api.zHold=zHold
 local tick0,cancel0=api.tick,api.cancel
 function api.tick(e,vt,target,busy,voice)
  local s=e.skills;local before=s and s.state
  local r=tick0(e,vt,target,busy,voice);s=e.skills
  if s then
   if before=='idle'and s.state~='idle'then zStart(e,s)end
   if s.state~='idle'then pcall(zHold,e,s)elseif before and before~='idle'then pcall(zEnd,e,s)end
  end
  return r
 end
 function api.cancel(e)local s=e.skills;local was=s and s.state;cancel0(e);if s and was and was~='idle'then pcall(zEnd,e,s)end end
 return api
end
-- ALS ground animation feed --------------------------------------------------------------------------------------------------------
local alsClass
function M.alsClass()
 if valid(alsClass)then return alsClass end
 for _,p in ipairs({'/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.Default__ALS_BaseCharacter_C','/Game/AdvancedLocomotionV3/Blueprints/MannequinCharacter.Default__MannequinCharacter_C'})do
  local cdo=StaticFindObject(p);local m=valid(cdo)and prop(cdo,'Mesh');local c=valid(m)and prop(m,'AnimClass');if valid(c)then alsClass=c;return c end
 end
end
function M.groundAnim(e,on,log)
 local body=prop(e.actor,'Mesh');if not valid(body)then return end
 if not e.nativeAnim then local inst=body:GetAnimInstance();if valid(inst)then e.nativeAnim=inst:GetClass()end end
 if on and not e.alsOn then
  local c=M.alsClass();if not valid(c)or e.alsFailed then return end
  local ok,why=pcall(function()body:SetAnimClass(c)end);if ok then e.alsOn=true else e.alsFailed=true;log('COMPANION_ALSANIM failed '..tostring(why))end
 elseif not on and e.alsOn then
  e.alsOn=false;if valid(e.nativeAnim)then pcall(function()body:SetAnimClass(e.nativeAnim)end)end
 end
 if e.alsOn then
  local inst=body:GetAnimInstance();if not valid(inst)then return end
  local v=e.actor:GetVelocity();local sp=math.sqrt(v.X*v.X+v.Y*v.Y);local r=e.actor:K2_GetActorRotation()
  local gait=sp>700 and 2 or sp>300 and 1 or 0
  set(inst,'Velocity',v);set(inst,'Speed',sp);set(inst,'IsMoving',sp>5);set(inst,'HasMovementInput',sp>5)
  set(inst,'ALS_MovementMode',1);set(inst,'ALS_Gait',gait);set(inst,'ALS_Stance',0);set(inst,'ALS_RotationMode',0)
  set(inst,'GaitValue',sp<=5 and 0 or sp<=165 and sp/165 or sp<=375 and 1+(sp-165)/210 or math.min(3,2+(sp-375)/225))
  set(inst,'N_PlayRate',math.max(.2,sp/165));set(inst,'C_PlayRate',math.max(.2,sp/150))
  local rot={Pitch=0,Yaw=r.Yaw,Roll=0};set(inst,'CharacterRotation',rot);set(inst,'LookingRotation',rot)
  if sp>5 then local vr={Pitch=0,Yaw=math.deg(math.atan(v.Y,v.X)),Roll=0};set(inst,'LastVelocityRotation',vr);set(inst,'LastMovementInputRotation',vr)end
  set(inst,'IsAir',false);set(inst,'Direction',0)
 end
end
return M
