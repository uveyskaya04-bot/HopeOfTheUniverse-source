-- Claude 2026-11-21 job 1933 KAME_POSTURE (user 20.11 'bu bozuk postur ayari artik can sikmaya basladi sunu bi kokunden coz'; 23:49 screenshot:
--  SSJ alt body charging in flight, upper body + head twisted sideways and leaning against the legs; same as the 19:13 video and the SSJ3 shot).
--  ROOT CAUSE (read from the game's own cooked assets, job 1930 CUE4Parse export of ABP_Player / BP_Player, not guessed):
--   * ABP_Player AnimGraph (flight): ... -> Slot 'Interaction' (OUR Kamehameha montage) -> LayeredBoneBlend_2 -> BlendListByBool_2/_1
--     -> LocalToComponent -> AnimGraphNode_LookAt_2 -> ComponentToLocal -> BlendListByBool (Dodge) -> Inertialization -> Slot 'death' -> Root.
--     LookAt_2: BoneToModify spine_01, LookAt_Axis local Y (= the chest's forward on this skeleton), LookAtClamp 0 (= no limit),
--     Alpha <- ABP variable BodyLookAlpha, LookAtLocation <- ABP LookAtPos = BP_Player component LookAtPOS (child of the camera, 566 cm ahead).
--     It sits AFTER the montage slot, so whenever BodyLookAlpha > 0 it turns spine_01 - and with it chest, arms, neck, head - so that the
--     chest faces the camera point, while pelvis and legs keep the montage pose. The DBSZ charge stance (Goku_Kame_ChargeHold) turns the body
--     ~90 deg sideways ON PURPOSE (pelvis -86 deg, chest -118 deg from the root): LookAt_2 rotates spine_01 back by 90-95 deg -> the upper
--     body is twisted ~75-100 deg against the legs and pitched toward the camera point (= the 'lean'). Fire loop 4LP1: 33-54 deg, head up 42-59.
--   * Who sets BodyLookAlpha: only BP_Player. Right mouse button -> SelectEnergyAttack -> (0.1 s) switch on ALS_BaseCharacter
--     Current_Ki_Selection: 'blackhole' -> StartBlackHole() + LookAimingAlpha(1.0) (= BodyLookAlpha 1); 'laser' the same; 'rapid' 1.0;
--     'machi' 0.5. Release -> ReleaseEnergyAttack -> the same switch -> LookAimingAlpha(0.0).
--   * Why the native black hole branch runs under OUR Kamehameha: kamehameha_runtime writes KiSelection_S<slot> = the custom id
--     (Mods/GokuKameMenu/kame_slot.txt '1<TAB>blackhole': slot 1, native skill under it = blackhole) but the game copies KiSelection_S<n>
--     into Current_Ki_Selection ONLY when a slot key is pressed (ALS_BaseCharacter ubergraph 47856 / 48284 / 48532). So Current_Ki_Selection
--     stays 'blackhole' and every Kamehameha charge (= right mouse button) also runs the native black hole branch: BodyLookAlpha 1 the whole
--     time the button is held (plus its CameraZoom and, with KiMeter >= 0.8, its BlackHoleMontageFly that displaced our montage:
--     'animation interrupted (stun/hit), resumed' lines).
--   * Why 1770/1790 (actor yaw / pawn flags) and 1861 (IsAiming / AimPitch) could not help: IsAiming / AimPitch only feed the KiBlast
--     state machine and the FlyingStateMachine cache that sit BEFORE the Interaction slot (overwritten by the montage); the actor yaw does
--     not move a world-space look-at target relative to the chest. Neither touches LookAt_2 / BodyLookAlpha.
--  FIX (one mechanism, two halves):
--   1. kamehameha_engine guardNative (already the place that overrides the native dispatch flags of the prior skill while a custom skill
--      owns the active slot): Current_Ki_Selection is set to the slot's custom id too = exactly what the game itself does when the slot key
--      is pressed; the native value is put back when the guard is released and Current_Ki_Selection still holds our id. The native
--      SelectEnergyAttack / ReleaseEnergyAttack then take their default branch (nothing): no LookAimingAlpha, no black hole, no CameraZoom.
--   2. this module: while OUR charge / beam runs, the ABP float BodyLookAlpha is held at 0 (only written when it is > 0, so nothing is
--      written in the normal case) - covers a value left at 1 by a native skill whose release went to another selection.
--     Begin / end lines log Current_Ki_Selection, the slot value, BodyLookAlpha before any write and how often it had to be written.
--  kame_ab.txt posture=on|off switches both halves (off = the old native behaviour). Stale-handle rule (job 1534): no UObject is kept between
--  ticks; the pawn / anim instance are read fresh every tick and compared by name. No hook, no async load, nothing on the input thread.
local M={LOG_EVERY=4,EPS=.001}
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function setp(o,k,v)return(pcall(function()o:SetPropertyValue(k,v)end))end
local function name(o)local ok,v=pcall(function()return o:GetFullName()end);return ok and v or nil end
local function text(v)if type(v)=='string'then return v end;if v~=nil then local ok,s=pcall(function()return v:ToString()end);if ok and type(s)=='string'then return s end end;return nil end
local helpers,log=nil,function(s)print('[GokuKameMenu] '..s..'\n')end
local S
function M.setup(h,l)helpers=h or helpers;if l then log=l end end
do local ok,T=pcall(require,'goku_travel_guard');if ok and type(T)=='table'and T.listen then T.listen(function()
 if S then S=nil;pcall(log,'KAME_POSTURE dropped on map change (nothing touched)')end end)end end
local function freshPawn()
 if not helpers then return nil end
 local pc;pcall(function()pc=helpers.GetPlayerController()end);if not valid(pc)then return nil end
 local pawn;pcall(function()pawn=pc:K2_GetPawn()end);if not valid(pawn)then return nil end
 return pawn
end
local function animOf(pawn)local a;pcall(function()local m=prop(pawn,'Mesh');if valid(m)then a=m:GetAnimInstance()end end);if valid(a)then return a end end
local function f2(v)if type(v)=='number'then return string.format('%.2f',v)end;return tostring(v)end
-- the native skill dispatch state (ALS_BaseCharacter = the pawn's PlayerReference, else the pawn itself): plain strings / numbers only
function M.selectionText(pawn)
 local ref=prop(pawn,'PlayerReference');if not valid(ref)then ref=pawn end
 local slot=prop(ref,'ActiveSlot');local sv=(slot==1 or slot==2 or slot==3)and text(prop(ref,'KiSelection_S'..slot))or nil
 return string.format('Current_Ki_Selection=%s ActiveSlot=%s KiSelection_S%s=%s',tostring(text(prop(ref,'Current_Ki_Selection'))),tostring(slot),tostring(slot),tostring(sv))
end
function M.active()return S~=nil end
function M.state()return S end
function M.begin(holder)
 if S and S.holder==holder then return true end
 if S then M.finish(S.holder,'other beam started')end
 local pawn=freshPawn();if not pawn then return false end
 local key=name(pawn);if not key then return false end
 local a=animOf(pawn)
 S={holder=holder,key=key,writes=0,maxSeen=0,logAt=-1,first=nil}
 log(string.format('KAME_POSTURE begin pawn=%s %s | abp BodyLookAlpha=%s HeadlookAlpha=%s (ABP LookAt_2 spine_01 after the Interaction slot; held at 0 while the beam runs)',
  key:match('([^%.:]+)$')or key,M.selectionText(pawn),f2(a and prop(a,'BodyLookAlpha')),f2(a and prop(a,'HeadlookAlpha'))))
 M.tick(holder,0)
 return true
end
function M.tick(holder,dt)
 local s=S;if not s or s.holder~=holder then return end
 local pawn=freshPawn();if not pawn or name(pawn)~=s.key then return end
 local a=animOf(pawn);if not a then return end
 local v=prop(a,'BodyLookAlpha')
 if type(v)=='number'and v>M.EPS then
  if v>s.maxSeen then s.maxSeen=v end
  if s.first==nil then s.first=v end
  if setp(a,'BodyLookAlpha',0.0)then s.writes=s.writes+1 end
  local now=os.clock()
  if s.logAt<0 or now-s.logAt>=M.LOG_EVERY then s.logAt=now
   log(string.format('KAME_POSTURE hold: BodyLookAlpha was %.2f (set by the game) -> 0 | writes=%d %s',v,s.writes,M.selectionText(pawn)))end
 end
end
function M.finish(holder,why)
 local s=S;if not s or(holder~=nil and s.holder~=holder)then return false end
 S=nil
 pcall(log,string.format('KAME_POSTURE end (%s): BodyLookAlpha writes=%d max seen=%.2f%s',tostring(why or'cleanup'),s.writes,s.maxSeen,s.writes==0 and' (the game never set it: chest not turned by LookAt_2)'or''))
 return true
end
return M
