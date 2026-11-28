-- Claude 2026-11-25 job 2980 FLASH_TUNE (user: 'bizim ayarlara birkac secenek getir, bu ayarlar o flash acikken gecerli olacak'): the native
--  9 Days LIGHTNING skill = Flash Mode (ALS_BaseCharacter FlashMode=true, SprintingSpeed = M x 2000; scan 2960 / doc 20261125-lightning-
--  flash-mode). Three AYARLAR > OYNANIS > FLASH rows, active ONLY while FlashMode is true (all off / empty = vanilla):
--   * SINIRSIZ IVME (Mods/GokuMod/flash_turn.txt on|off): ALS CustomAcceleration cuts the acceleration to x0.2 and the ground friction to
--     x0.4 while input and velocity differ by 45-130 deg; with the row on both stay at their straight-line values in every direction.
--   * SINIRSIZ ORAN (flash_rate.txt on|off): (2982) no speed ceiling at the game's own acceleration - see the job 2982 note below.
--   * SINIR ORANI (flash_cap.txt, number): the sprint speed while Flash is on (SprintingSpeed + the current MaxWalkSpeed while sprinting, set
--     last = it is the final speed, our costume / Nimbus multipliers do not apply on top); in flight SprintFlySpeed. 0 / empty = the game's
--     value. Clamped to M.MIN .. M.MAX.
--  (2980 used a post-hook on ALS_BaseCharacter_C:CustomAcceleration; removed in 2981, see below.) The loop reads FlashMode, the files (1 s),
--  writes the ground / flight values and does the restore. When Flash ends the game resets SprintingSpeed itself; when a row is switched off during Flash the stored game values come
--  back (SprintingSpeed / MaxWalkSpeed / SprintFlySpeed / flight MaxAcceleration; ALS recomputes acceleration and friction next frame).
--  Log: FLASH_SET mode=on|off accel=.. cap=.. turn=.. (one line per state change).
-- job 2981 (user test of 2980: 'son errorlara bak', 'sinir orani acik/kapali secenegi olsun'): a UE4SS hook on the ALS Blueprint function
--  fails in this UE4SS build (it was retried every 75 ms with a traceback -> log flood + hitches): NO hook any more. The loop runs every
--  M.FAST ms only while Flash is on AND a row is on (idle: M.LOOP ms, one clock check per call). The ALS variables it reads are set
--  instead of fighting its per-frame result where possible: RunningAcceleration (ALS ChooseMaxAcceleration / CustomAcceleration read
--  it) = M.HUGE for SINIRSIZ ORAN, SprintingSpeed for the cap; MaxAcceleration / GroundFriction / MaxWalkSpeed are rewritten each fast
--  round on top. SINIR ORANI has its own on/off (flash_cap_on.txt, default off = the typed number is kept but not used).
-- job 2982 (user: 'sinirsizda da mevcut hizlanma sinirini koruyup hiz sinirini kaldiracak'; and for the cap 'sinira ulasma suresi
--  oyunun oranina gore uzar'): NO row changes the acceleration rate any more. SINIRSIZ ORAN = no speed ceiling (SprintingSpeed /
--  MaxWalkSpeed while sprinting / SprintFlySpeed = M.UNCAP) at the game's own acceleration (1000 cm/s2 on the ground, the game's flight
--  acceleration in the air): you keep speeding up while you run. It wins over SINIR ORANI (shown PASIF). SINIR ORANI = only the ceiling:
--  time to reach it = cap / the game's rate. The velocity itself is never written. SINIRSIZ IVME unchanged (no turn slowdown).
local M={MIN=100,MAX=1e6,HUGE=1e7,UNCAP=1e7,SLOW=.5,FRICTION=6,LOOP=75,FAST=16,FILES={turn='Mods/GokuMod/flash_turn.txt',rate='Mods/GokuMod/flash_rate.txt',cap='Mods/GokuMod/flash_cap.txt',capOn='Mods/GokuMod/flash_cap_on.txt'}}
M.HOOK='/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C:CustomAcceleration'
M.ALS_CLASS='/Game/AdvancedLocomotionV3/Blueprints/ALS_BaseCharacter.ALS_BaseCharacter_C'
local S={turn=false,rate=false,cap=0,capVal=0,capOn=false,readAt=-1,active=false,addr=nil,logged=nil,idleAt=-1}
M.S=S
local function valid(o)if not o then return false end;local ok,v=pcall(function()return o:IsValid()end);return ok and v==true end
local function rd(p)local f=io.open(p,'r');if not f then return nil end;local s=f:read('*l');f:close();return s end
local function wr(p,s)local f=io.open(p,'w');if not f then return false end;f:write(s);f:close();return true end
local function log(s)print('[GokuKameMenu] '..s..'\n')end
M.log=log
-- pure ---------------------------------------------------------------------------------------------------------------------------------
function M.parseOn(s)return type(s)=='string'and s:lower():match('^%s*on')~=nil end
function M.parseCap(s) -- '' / nil / 0 / junk -> 0 (game value); else clamped number
 if type(s)~='string'then return 0 end
 local t=s:match('^%s*(.-)%s*$'):gsub(',','.');local n=tonumber(t)
 if not n or n~=n or n<=0 then return 0 end
 if n==math.huge then return M.MAX end
 return math.max(M.MIN,math.min(M.MAX,n))
end
function M.any(st)return st.turn or(st.cap or 0)>0 end -- job 2982: rate = cap M.UNCAP
-- after ALS CustomAcceleration: the values to write. cur = {acc, fric, run (RunningAcceleration), sprinting}
function M.ground(st,cur)
 local out={}
 local base=(cur.run and cur.run>0 and cur.run<M.HUGE*.99)and cur.run or(st.run0 or 1000) -- RunningAcceleration (2981 may have left 1e7: ignored)
 local turning=cur.acc and cur.acc<base*M.SLOW
 if st.turn and turning then out.acc=base end -- job 2982: SINIRSIZ ORAN no longer touches the acceleration
 if st.turn and cur.fric and cur.fric<(st.fric0 or M.FRICTION)-1e-3 then out.fric=st.fric0 or M.FRICTION end
 if(st.cap or 0)>0 and cur.sprinting then out.walk=st.cap end
 return out
end
-- files --------------------------------------------------------------------------------------------------------------------------------
function M.read(force,now)
 now=now or os.clock()
 if not force and now-S.readAt<1 and now>=S.readAt then return end;S.readAt=now
 S.turn=M.parseOn(rd(M.FILES.turn));S.rate=M.parseOn(rd(M.FILES.rate));S.capVal=M.parseCap(rd(M.FILES.cap));S.capOn=M.parseOn(rd(M.FILES.capOn))
 S.cap=S.rate and M.UNCAP or(S.capOn and S.capVal or 0) -- job 2981: SINIR ORANI KAPALI = the game's value; job 2982: SINIRSIZ ORAN = no ceiling, wins
end
function M.setTurn(on)wr(M.FILES.turn,on and'on'or'off');M.read(true)end
function M.setRate(on)wr(M.FILES.rate,on and'on'or'off');M.read(true)end
function M.setCapOn(on)wr(M.FILES.capOn,on and'on'or'off');M.read(true)end
function M.setCap(v)v=tonumber(v)or 0;if v~=v or v<=0 then wr(M.FILES.cap,'0')else wr(M.FILES.cap,tostring(math.floor(math.max(M.MIN,math.min(M.MAX,v))+.5)))end;M.read(true)end
M.read(true,0)
-- engine -------------------------------------------------------------------------------------------------------------------------------
local function prop(o,k)local v;pcall(function()v=o:GetPropertyValue(k)end);return v end
local function set(o,k,v)return pcall(function()o:SetPropertyValue(k,v)end)end
local function addr(o)local a;pcall(function()a=o:GetAddress()end);return a end
local function sprinting(ch)local g=prop(ch,'Gait');if type(g)=='number'then return g==2 end;local s=prop(ch,'Sprint?');return s==true end
function M.applyGround(ch) -- the per-frame part (hook) / loop fallback
 local mv=prop(ch,'CharacterMovement');if not valid(mv)then return end
 local out=M.ground(S,{acc=prop(mv,'MaxAcceleration'),fric=prop(mv,'GroundFriction'),run=prop(ch,'RunningAcceleration'),sprinting=sprinting(ch)})
 if out.acc then set(mv,'MaxAcceleration',out.acc)end
 if out.fric then set(mv,'GroundFriction',out.fric)end
 if out.walk then set(mv,'MaxWalkSpeed',out.walk)end
 return out
end
local function stateLine(mode,flying)
 return string.format('FLASH_SET mode=%s accel=game cap=%s turn=%s%s',mode,S.rate and'none'or((S.cap>0)and string.format('%.0f',S.cap)or'game'),S.turn and'full'or'game',flying and' (flight)'or'')
end
local function restore(st)
 local ch,fly=st.ch,st.fly
 if valid(ch)and st.run0 then set(ch,'RunningAcceleration',st.run0)end
 if valid(ch)and st.sprint0 and prop(ch,'FlashMode')==true then set(ch,'SprintingSpeed',st.sprint0)
  local mv=prop(ch,'CharacterMovement');if valid(mv)and sprinting(ch)then set(mv,'MaxWalkSpeed',st.sprint0)end end
 if valid(fly)then
  if st.fly0 then set(fly,'SprintFlySpeed',st.fly0)end
  local fm=prop(fly,'CharacterMovement');if valid(fm)and st.flyAcc0 then set(fm,'MaxAcceleration',st.flyAcc0)end
 end
end
M.restore=restore
function M.step(pc,now)
 M.read(false,now)
 local pawn=valid(pc)and prop(pc,'Pawn');if not valid(pawn)then S.active=false;S.addr=nil;return end
 local cls;pcall(function()cls=StaticFindObject(M.ALS_CLASS)end)
 local ch,fly=pawn,nil
 local isALS=false;if valid(cls)then pcall(function()isALS=pawn:IsA(cls)end)end
 if not isALS then local r=prop(pawn,'PlayerReference');if valid(r)then ch=r;fly=pawn end end
 local flash=prop(ch,'FlashMode')==true
 local want=flash and M.any(S)
 local st=S.run
 if want then
  if not st then st={ch=ch,fly=fly,sprint0=nil,fly0=nil,flyAcc0=nil,fric0=nil};S.run=st end
  st.ch=ch
  if st.fly~=fly then if valid(st.fly)then restore({fly=st.fly,fly0=st.fly0,flyAcc0=st.flyAcc0})end;st.fly=fly;st.fly0=nil;st.flyAcc0=nil end
  -- the game's sprint speed (Flash M x 2000) is kept once; the cap is written over it
  local sp=prop(ch,'SprintingSpeed')
  if S.cap>0 then if not st.sprint0 and type(sp)=='number'and math.abs(sp-S.cap)>.5 then st.sprint0=sp end;if type(sp)=='number'and math.abs(sp-S.cap)>.5 then set(ch,'SprintingSpeed',S.cap)end
  elseif st.sprint0 then set(ch,'SprintingSpeed',st.sprint0);local mv=prop(ch,'CharacterMovement');if valid(mv)and sprinting(ch)then set(mv,'MaxWalkSpeed',st.sprint0)end;st.sprint0=nil end
  local mv=prop(ch,'CharacterMovement');if valid(mv)and not st.fric0 then local f=prop(mv,'GroundFriction');if type(f)=='number'and f>0 then st.fric0=math.max(f,M.FRICTION*.999)end end
  S.fric0=st.fric0
  S.addr=addr(ch);S.active=true
  -- job 2981: ALS reads RunningAcceleration for its own MaxAcceleration: set it (kept / restored) so ALS computes the fast value itself
  -- job 2982: the acceleration rate stays the game's (no RunningAcceleration / MaxAcceleration change for SINIRSIZ ORAN)
  if st.run0 then set(ch,'RunningAcceleration',st.run0);st.run0=nil end
  S.run0=st.run0
  if not fly then M.applyGround(ch)end -- every fast round on top of ALS's per-frame values
  if valid(fly)then
   if S.cap>0 then local v=prop(fly,'SprintFlySpeed');if type(v)=='number'then if not st.fly0 and math.abs(v-S.cap)>.5 then st.fly0=v end;if math.abs(v-S.cap)>.5 then set(fly,'SprintFlySpeed',S.cap)end end
   elseif st.fly0 then set(fly,'SprintFlySpeed',st.fly0);st.fly0=nil end
   local fm=prop(fly,'CharacterMovement')
   if valid(fm)then local a=prop(fm,'MaxAcceleration')
    if st.flyAcc0 then set(fm,'MaxAcceleration',st.flyAcc0);st.flyAcc0=nil end end -- job 2982: the flight acceleration stays the game's
  end
  local line=stateLine('on',fly~=nil);if line~=S.logged then S.logged=line;log(line)end
 else
  if st then restore(st);S.run=nil end
  S.active=false;S.addr=nil
  if S.logged and not S.logged:find('mode=off',1,true)then S.logged=stateLine('off',false);log(S.logged..(flash and' (rows off)'or''))end
 end
end
local okT,Travel=pcall(require,'goku_travel_guard')
if okT and type(Travel)=='table'and Travel.loop and not M.NO_LOOP then
 local okH,helpers=pcall(require,'UEHelpers')
 Travel.listen(function()S.active=false;S.addr=nil;S.run=nil end)
 Travel.loop(M.FAST,function() -- job 2981: fast only while active; idle = one clock compare per call, a real round every M.LOOP ms
  local now=os.clock();if not S.active and now<S.idleAt then return end;S.idleAt=now+M.LOOP/1000
  local ok,why=pcall(function()M.step(okH and helpers.GetPlayerController()or nil,now)end);if not ok and not S.err then S.err=true;log('FLASH_TUNE '..tostring(why))end end)
end
return M
