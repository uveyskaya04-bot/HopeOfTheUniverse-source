-- Claude 2026-11-21 job 2130 DB_SFX (user 21.11: 'kamehame ha patlamasinda cikacak sesler ... 2-10-16 her patlamada ... 3-5-6-13-14-15-17 /
--  Ziplarken cikacaklar: 9 / bazi seslerin icinde 1 den fazla efekt olabiliyor / bizim yeni ses ayarimiz dragonball ses ayarinda yumruk
--  sesleri vs de bu ayarlarda olucak' + 'her gruptan 1 ses calicak'): the 'Dragon Ball tarzi' sounds of AYARLAR > MUZIK VE SES > SESLER.
--  SESLER = DRAGON BALL (SADECE BEN / HERKES) (Mods/GokuVisualPreview/sfx_mode.txt me | all) adds, on top of the DBSZ hit / landing sounds
--  (GokuVisualPreview goku_sfx + dbsz_sfx, unchanged):
--  * Kamehameha explosion (kamehameha_blast_feedback.explode): exactly ONE clip of group A (ground shaking: 02 Ground Shaking, the 3 hits of
--    10 Landing, 16 Ground Rumbling) and ONE of group B (explosion: 03 Catastrophic Explosion x4, 05 Destruction 2, 06 Explosion 2, 13 DBZ
--    Explosion 5-8 x4, 14 / 15 / 17 DBZ Explosion 2 / 4 / 1) at the same time, instead of the Explosion_Planet / Space / NukeLayer /
--    Variant_01..09 layers (and the Explosion_Shockwave arrival sound); same 2D play and the same distance falloff as those layers. The
--    shock sphere's ShockImpact / ShockApproach sounds are silent too while M.MUTE_SHOCK (one A + one B per blast, nothing else).
--    VANILLA = the old layers exactly as before.
--  * Jump: each jump of the PLAYER (pawn / its PlayerReference: Walking -> Falling with an upward speed of 55-115 % of JumpZVelocity)
--    plays one of the 5 whooshes of 09 Jump 2, attached to the jumping body. The game's own jump sound is NOT muted (its asset name is not
--    known yet: compare the 'SFX play DB_Jump' times with GokuVisualPreview's 'SFX other <asset>' lines). NPC jumps unchanged.
--  * Rotation per group: a shuffled bag, never the same clip twice in a row (also across two bags).
--  Clips: ZZ_GokuSfxDB_P /Game/GokuSfxDB/Sfx/DB_<id> (cut from the user's MP3s: silence trimmed, short fades, loudness matched to the old
--  explosion layers / DBSZ sounds). Loaded by goku_skill_preload (pinned, never inside the blast; a clip not resident yet is skipped this
--  time, with no DB clip at all the old layers play). Log: SFX play DB_Expl A=<id> B=<id>, SFX play DB_Jump <id>, DB_SFX ....
-- Claude 2026-11-21 job 2131 DB_CLOTH (user: 18 Clothes, 'kostum degistirince'): + group C = the 12 clothing sounds of 18 Clothes. A MANUAL costume
--  change of the player - F2 costume menu pick that changes the costume (Goku / Black, Broly, Vegeta family + DBSZ outfits, the ALTERNATIF body
--  costumes), F7 torn costume on / off, B body NORMAL <-> ALTERNATIF - plays one of them (shuffled bag, no immediate repeat), attached to the
--  player's pawn. The key / menu code of GokuMod and GokuVisualPreview (other Lua states) writes Mods/GokuVisualPreview/sfx_cloth.txt
--  ('<os.clock> <f2|f7|b>', goku_cloth_cue.lua, only while SESLER is DRAGON BALL); this state reads it every 0.1 s and plays it. The HP based
--  ALTERNATIF costume (job 2120, goku_altbody M.key) and YARALAR write nothing = silent. Log: SFX play DB_Cloth <id> (<f2|f7|b>).
-- Claude 2026-11-21 job 2132 DB_HIGHJUMP (user: the DB jump works; 'CTRL+SPACE ... daha yuksege ziplar, ona da ekle, %30 daha yuksek ses'): the
--  high jump (Ctrl + Space) plays the same 5-clip rotation at volume x1.3. A take-off (Walking -> Falling of the pawn or its PlayerReference) is
--  HIGH when its upward speed is at least a jump's (>= 55 % of JumpZVelocity, no upper limit) AND the player was in the high-jump input: Ctrl
--  (Left / Right) held at the take-off (pc:IsInputKeyDown, game thread, read only at a take-off) or the walking body crouched (ALS Stance) in
--  the last 0.5 s on the ground (ALS Ctrl = crouch toggle). Otherwise the 2130 rule: 55-115 % of JumpZVelocity = normal jump; faster without
--  Ctrl (a hit launch) = no sound. One take-off = one decision = one sound (both bodies share the 0.35 s gap). No key bind (Space is bound by
--  goku_warp in this state). The first 30 take-offs are logged with their numbers: DB_SFX takeoff ... -> normal | high | ignored.
--  Log: SFX play DB_Jump <id> (high, vol x1.3).
-- Claude 2026-11-21 job 2136 EXPL_SFX_ROW (user: the Kamehameha explosion sound gets its own row, independent of SESLER): AYARLAR > MUZIK VE SES
--  'PATLAMA SESI: VANILLA / DB' = Mods/GokuKameMenu/explosion_sfx.txt (vanilla | db). M.explOn() decides the explosion (blast_feedback A+B pair,
--  shock sphere mute); SESLER (M.on) keeps the jump / costume sounds (and goku_sfx / dbsz_sfx the hits / landings). No file: DB when SESLER is
--  DRAGON BALL (me / all), else VANILLA (read only; nothing is written). The clips are pinned when either is DB.
local M={FILE='Mods/GokuVisualPreview/sfx_mode.txt',EXPL_FILE='Mods/GokuKameMenu/explosion_sfx.txt',DIR='/Game/GokuSfxDB/Sfx/',VOL_A=.85,VOL_B=1.0,VOL_J=1.0,MUTE_SHOCK=true,
 JUMP_MS=33,HIGH_VOL=1.3,CROUCH_WIN=.5,CTRL_KEYS={'LeftControl','RightControl'},CLOTH_FILE='Mods/GokuVisualPreview/sfx_cloth.txt',CLOTH_EVERY=.1,CLOTH_MAX_AGE=1.5,VOL_C=1.0,CLOTH_KINDS={f2=true,f7=true,b=true},JUMP_LO=.55,JUMP_HI=1.15,JUMP_GAP=.35,JUMP_Z_DEFAULT=600,PC_GAP=2}
M.GROUPS={
 A={'DB_A02','DB_A10a','DB_A10b','DB_A10c','DB_A16'},
 B={'DB_B03a','DB_B03b','DB_B03c','DB_B03d','DB_B05','DB_B06','DB_B13a','DB_B13b','DB_B13c','DB_B13d','DB_B14','DB_B15','DB_B17'},
 J={'DB_J1','DB_J2','DB_J3','DB_J4','DB_J5'},
 C={'DB_C01','DB_C02','DB_C03','DB_C04','DB_C05','DB_C06','DB_C07','DB_C08','DB_C09','DB_C10','DB_C11','DB_C12'}} -- job 2131
-- clip lengths in seconds (the 2D explosion tails are tracked until then + 2 s, like the old layers)
M.DUR={DB_A02=5.06,DB_A10a=.56,DB_A10b=.34,DB_A10c=1.74,DB_A16=9.17,DB_B03a=8.16,DB_B03b=12.03,DB_B03c=6.14,DB_B03d=8.25,DB_B05=6.05,
 DB_B06=4.11,DB_B13a=9.22,DB_B13b=7.59,DB_B13c=9.71,DB_B13d=8.31,DB_B14=6.03,DB_B15=12.53,DB_B17=7.04,DB_J1=.49,DB_J2=.56,DB_J3=.72,DB_J4=.71,DB_J5=.64,
 DB_C01=1.11,DB_C02=.93,DB_C03=.92,DB_C04=2.42,DB_C05=2.92,DB_C06=.70,DB_C07=.76,DB_C08=.74,DB_C09=.92,DB_C10=.71,DB_C11=.97,DB_C12=1.61} -- job 2131 C
M.rnd=math.random
M.bag={};M.last={}
local log=function()end
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
function M.path(id)return M.DIR..id..'.'..id end
-- pure: SESLER mode text -> 'vanilla' | 'me' | 'all'
function M.parseMode(s)s=tostring(s or''):lower():match('^%s*(%S*)')or'';if s=='me'or s=='all'then return s end;return'vanilla'end
local modeV,modeAt='vanilla',-10
function M.mode(now)now=now or os.clock();if now-modeAt<1 and now>=modeAt then return modeV end;modeAt=now
 local v;pcall(function()local f=io.open(M.FILE,'r');if f then v=f:read('*l');f:close()end end);modeV=M.parseMode(v);return modeV end
function M.on()return M.mode()~='vanilla'end
-- job 2136: pure: explosion_sfx.txt text + SESLER mode -> 'db' | 'vanilla'
function M.parseExpl(v,ses)v=tostring(v or''):lower():match('^%s*(%S*)')or'';if v=='db'or v=='vanilla'then return v end;return(ses=='me'or ses=='all')and'db'or'vanilla'end
local explV,explAt='vanilla',-10
function M.explMode(now)now=now or os.clock();if now-explAt<1 and now>=explAt then return explV end;explAt=now
 local v;pcall(function()local f=io.open(M.EXPL_FILE,'r');if f then v=f:read('*l');f:close()end end);explV=M.parseExpl(v,M.mode(now));return explV end
function M.explOn()return M.explMode()=='db'end
-- pure: a new shuffled bag for a group; its first clip is never the one played last
function M.shuffle(list,last,r)
 r=r or M.rnd;local b={};for i,v in ipairs(list)do b[i]=v end
 for i=#b,2,-1 do local j=math.floor(r()*i)+1;if j>i then j=i end;b[i],b[j]=b[j],b[i]end
 if #b>1 and b[1]==last then b[1],b[#b]=b[#b],b[1]end
 return b
end
-- the clip the next take() of this group returns (no state change except filling an empty bag)
function M.peek(g)
 local list=M.GROUPS[g];if not list or #list==0 then return nil end
 local b=M.bag[g];if not b or #b==0 then b=M.shuffle(list,M.last[g]);M.bag[g]=b end
 return b[1]
end
function M.take(g)local id=M.peek(g);if id then table.remove(M.bag[g],1);M.last[g]=id end;return id end
-- the resident clip object (goku_skill_preload: never a blocking load here; a missing one is queued)
local SP
local function preloader()if SP==nil then local ok,P=pcall(require,'goku_skill_preload');SP=ok and type(P)=='table'and P or false end;return SP or nil end
function M.get(id)local P=preloader();if not P then return nil end;local ok,o=pcall(P.get,M.path(id),'SoundWave');if ok and valid(o)then return o end end
-- next resident clip of a group: the bag order, a clip that is not resident yet is passed over (queued) - at most one round
function M.pick(g)
 local n=#(M.GROUPS[g]or{})
 for _=1,n do local id=M.take(g);if not id then return nil end;local o=M.get(id);if o then return o,id,M.DUR[id]or 10 end end
end
-- blast_feedback.prepare (charge start): the two clips of the next blast are asked for (queued first if not resident)
function M.prepare()if not M.explOn()then return end;M.pinAll();for _,g in ipairs({'A','B'})do local id=M.peek(g);if id then M.get(id)end end end
-- blast_feedback.explode: one A + one B -> sA,idA,durA,sB,idB,durB
function M.pair()local sA,idA,dA=M.pick('A');local sB,idB,dB=M.pick('B');return sA,idA,dA,sB,idB,dB end
-- shock sphere: its own sounds silent in the DB modes
function M.muteShock()return M.MUTE_SHOCK==true and M.explOn()end -- job 2136: PATLAMA SESI
-- every clip pinned in goku_skill_preload (queued first; before its start = loaded in the menu at full speed)
function M.pinAll()
 if M.pinned then return end;local P=preloader();if not P or type(P.pin)~='function'then return end;M.pinned=true
 local list={};for _,g in ipairs({'B','A','J','C'})do for _,id in ipairs(M.GROUPS[g])do list[#list+1]={M.path(id),'SoundWave'}end end
 pcall(P.pin,list);log('DB_SFX '..#list..' Dragon Ball clips pinned for preload (SESLER = DRAGON BALL)')
end
-- job 2132: pure: a take-off -> 'normal' | 'high' | nil (no sound)
function M.takeoff(prevMode,md,vz,jz,ctrl,crouch)
 if not(prevMode==1 or prevMode==2)or md~=3 then return nil end
 vz=tonumber(vz);jz=tonumber(jz);if not vz then return nil end;if not jz or jz<=0 then jz=M.JUMP_Z_DEFAULT end
 if vz<jz*M.JUMP_LO then return nil end
 if ctrl or crouch then return'high'end
 if vz<=jz*M.JUMP_HI then return'normal'end
 return nil
end
-- pure: one body's movement this tick -> true when it just jumped
function M.jumped(prevMode,md,vz,jz)
 if not(prevMode==1 or prevMode==2)or md~=3 then return false end
 vz=tonumber(vz);jz=tonumber(jz);if not vz then return false end;if not jz or jz<=0 then jz=M.JUMP_Z_DEFAULT end
 return vz>=jz*M.JUMP_LO and vz<=jz*M.JUMP_HI
end
local J={pc=nil,pcAt=-10,prev={},lastAt=-10,n=0,errs=0}
M.J=J
local gs
local function playJump(body,now,high)
 local s,id=M.pick('J');if not s then if J.errs<5 then J.errs=J.errs+1;log('DB_SFX jump clip not loaded yet (skipped)')end;return end
 local vol=M.VOL_J*(high and M.HIGH_VOL or 1) -- job 2132
 gs=valid(gs)and gs or StaticFindObject('/Script/Engine.Default__GameplayStatics');if not valid(gs)then return end
 local comp=body;pcall(function()local m=body:GetPropertyValue('Mesh');if valid(m)then comp=m end end)
 local ok=pcall(function()gs:SpawnSoundAttached(s,comp,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,vol,1,0,nil,nil,true)end)
 if not ok then ok=pcall(function()gs:PlaySound2D(body,s,vol,1,0,nil,nil,false)end)end
 if J.n<40 then J.n=J.n+1
  if high then log(string.format('SFX play DB_Jump %s (high, vol x%.1f)%s',id,M.HIGH_VOL,ok and''or' failed'))
  else log(string.format('SFX play DB_Jump %s (%s, t=%.2f)',id,ok and'attached'or'failed',now))end end
end
-- job 2131: pure: bridge line -> clock, kind (nil when malformed)
function M.parseCloth(line)local t,k=tostring(line or''):match('^%s*(%S+)%s+(%a%w*)');t=tonumber(t);if t and k and M.CLOTH_KINDS[k]then return t,k end end
local function readCloth()local v;pcall(function()local f=io.open(M.CLOTH_FILE,'r');if f then v=f:read('*l');f:close()end end);return v end
local function pawnNow(now)
 if not valid(J.pc)then J.pc=nil
  if now-J.pcAt<M.PC_GAP and now>=J.pcAt then return nil end;J.pcAt=now
  local ok,pc=pcall(FindFirstOf,'PlayerController');if ok and valid(pc)then J.pc=pc else return nil end end
 local p=prop(J.pc,'Pawn');if valid(p)then return p end
end
function M.playCloth(kind,now)
 local s,id=M.pick('C');if not s then if J.errs<5 then J.errs=J.errs+1;log('DB_SFX cloth clip not loaded yet (skipped)')end;return false end
 local pawn=pawnNow(now);if not pawn then return false end
 gs=valid(gs)and gs or StaticFindObject('/Script/Engine.Default__GameplayStatics');if not valid(gs)then return false end
 local comp=pawn;pcall(function()local m=pawn:GetPropertyValue('Mesh');if valid(m)then comp=m end end)
 local ok=pcall(function()gs:SpawnSoundAttached(s,comp,FName('None'),{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},0,true,M.VOL_C,1,0,nil,nil,true)end)
 if not ok then ok=pcall(function()gs:PlaySound2D(pawn,s,M.VOL_C,1,0,nil,nil,false)end)end
 if(J.cn or 0)<40 then J.cn=(J.cn or 0)+1;log(string.format('SFX play DB_Cloth %s (%s)%s',id,kind,ok and''or' failed'))end
 return ok
end
function M.clothTick(now)
 now=now or os.clock()
 if J.clothAt and now>=J.clothAt and now-J.clothAt<M.CLOTH_EVERY then return end;J.clothAt=now
 if not M.on()then return end -- VANILLA: no file read, nothing played (goku_cloth_cue writes nothing then either)
 local line=readCloth();if line==nil or line==J.clothLine then return end;J.clothLine=line
 local t,k=M.parseCloth(line);if not t then return end
 if now-t>M.CLOTH_MAX_AGE or now<t-.05 then return end -- old / another session's cue
 M.playCloth(k,now)
end
-- job 2132: Ctrl held now (game thread; only called at a take-off)
local keyArgs={}
function M.ctrlDown(pc)
 if not valid(pc)then return false end
 for _,n in ipairs(M.CTRL_KEYS)do local k=keyArgs[n];if not k then k={KeyName=FName(n)};keyArgs[n]=k end
  local okK,d=pcall(function()return pc:IsInputKeyDown(k)end);if okK and d==true then return true end end
 return false
end
function M.jumpTick(now)
 now=now or os.clock()
 if not M.on()then J.prev={};return end
 if not valid(J.pc)then J.pc=nil
  if now-J.pcAt<M.PC_GAP and now>=J.pcAt then return end;J.pcAt=now
  local ok,pc=pcall(FindFirstOf,'PlayerController');if ok and valid(pc)then J.pc=pc else return end end
 local pawn=prop(J.pc,'Pawn');if not valid(pawn)then J.prev={};return end
 local bodies={pawn,prop(pawn,'PlayerReference')}
 for i=1,2 do local b=bodies[i];local md,cm
  if valid(b)then cm=prop(b,'CharacterMovement');if valid(cm)then md=tonumber(prop(cm,'MovementMode'))end end
  local pm=J.prev[i];J.prev[i]=md
  J.noStance=J.noStance or{};J.stanceMiss=J.stanceMiss or{}
  if(md==1 or md==2)and not J.noStance[i]then -- job 2132: ALS crouch (Ctrl) seen on the ground; per body, the read stops after 30 misses (no such property)
   local okS,st=pcall(function()return b:GetPropertyValue('Stance')end);st=okS and tonumber(st)or nil
   if st==nil then J.stanceMiss[i]=(J.stanceMiss[i]or 0)+1;if J.stanceMiss[i]>=30 then J.noStance[i]=true end else J.stanceMiss[i]=0;if st==1 then J.crouchAt=now end end
  end
  if md==3 and pm~=3 and pm~=nil then
   local v=prop(cm,'Velocity');local vz;pcall(function()vz=v.Z end)
   if(pm==1 or pm==2)and(now-J.lastAt>=M.JUMP_GAP or now<J.lastAt)then
    local jz=prop(cm,'JumpZVelocity');local ctrl=M.ctrlDown(J.pc)
    local crouch=J.crouchAt~=nil and now>=J.crouchAt and now-J.crouchAt<=M.CROUCH_WIN
    local kind=M.takeoff(pm,md,vz,jz,ctrl,crouch)
    if(J.tn or 0)<30 then J.tn=(J.tn or 0)+1;log(string.format('DB_SFX takeoff body %d mode %s->3 vz=%.0f jz=%s ctrl=%s crouch=%s -> %s',i,tostring(pm),tonumber(vz)or 0,tostring(jz),tostring(ctrl),tostring(crouch),kind or'ignored'))end
    if kind then J.lastAt=now;playJump(b,now,kind=='high')end
   end
  end
 end
end
function M.start(logger)
 if M.started then return end;M.started=true;log=logger or log
 if M.on()or M.explOn()then M.pinAll()end -- job 2136
 J.clothLine=readCloth() -- job 2131: a cue left from an earlier session is never played
 do local okT,T=pcall(require,'goku_travel_guard')
  if okT and type(T)=='table'then
   if T.listen then T.listen(function()J.pc=nil;J.pcAt=-10;J.prev={}end)end -- no handle of the old world is touched again
   if T.loop then T.loop(M.JUMP_MS,function()
    local now=os.clock()
    if now-(J.modeAt or -10)>=1 or now<(J.modeAt or 0)then J.modeAt=now;if M.on()or M.explOn()then M.pinAll()end end -- job 2136
    local ok,e=pcall(M.jumpTick,now);if not ok and J.errs<5 then J.errs=J.errs+1;log('DB_SFX jump '..tostring(e))end
    ok,e=pcall(M.clothTick,now);if not ok and J.errs<5 then J.errs=J.errs+1;log('DB_SFX cloth '..tostring(e))end -- job 2131
    return false end,'goku_db_sfx')end
  end
 end
 log('DB_SFX ready (SESLER '..M.mode()..'; Kamehameha explosion: 1 of '..#M.GROUPS.A..' ground + 1 of '..#M.GROUPS.B..' explosion clips, jump: '..#M.GROUPS.J..' clips, player only; costume change: '..#M.GROUPS.C..' clips)')
end
return M
