-- Claude 2026-11-03 job 615 (user 03.11 00:34 / 08:06 'DBSZ iskeleti, once Goku'): OPTIONAL DBSZ-skeleton body for Goku SSJ.
-- v2 (user 09:12 'butun herolarin iskelet ayarini sirayla yap'): every hero form listed in dbsz_table.lua (Goku SSJ..MUI by the
-- /GokuForms/<F>/ body, Vegeta / Mini / Trunks / Gohan / Gogeta / Vegito forms by the active power-form marker) gets its own DBSZ
-- mesh (ZZ_GokuDBSZ<Family>_P) and its family's DBSZ clips (variant clips first). Forms without a DBSZ build keep the game body.
-- A SkeletalMeshActor with the owned /Game/GokuDBSZ/Goku/Mesh/Goku_DBSZ_SSJ (its own DBSZ skeleton, ZZ_GokuDBSZ_P) follows the
-- pawn mesh and plays DBSZ clips (single node) chosen from the movement state; the game body stays hidden but keeps ticking
-- (VisibilityBasedAnimTickOption=0) so gameplay, sockets, beams and collisions are unchanged. Our own clips (Kamehameha,
-- skills, transformations = dynamic or /Game/Goku montages), cutscenes and photo/camera modes show the game body again.
-- Native game montages: hit reactions -> DBSZ reaction, everything else (melee) -> DBSZ rush chain R1_1..R1_5.
-- v3 (user 21:34 video): melee only for the game's basic melee chain (melee_basic*) - every other native montage (TeleportKick,
-- skills, throws) keeps the game body; heavy/smash montages -> DBSZ heavy (HEV); a game body in single-node mode (our Kamehameha /
-- Galick Gun / Final Flash holds, skill poses) always shows the game body; no forward lunge while the DBSZ rush plays (root motion of
-- the game's melee montage ignored, horizontal speed capped); the DBSZ component never throttles its animation (URO off, tick 0).
-- Setting: AYARLAR > OYNANIS > DBSZ ISKELET (file Mods/GokuKameMenu/dbsz_skeleton.txt: on|off, yaw offset, z offset; no file = ON for the first test).
local M={}
local Travel=require('goku_travel_guard')
local FILE='Mods/GokuKameMenu/dbsz_skeleton.txt'
local function valid(o)
 if o==nil or type(o)~='userdata'and type(o)~='table'then return false end
 local ok,r=pcall(function()return o:IsValid()end);return ok and r==true
end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function each(a,fn)
 if not a then return end
 if type(a)=='table'then for _,v in pairs(a)do fn(v)end;return end
 a:ForEach(function(_,v)local ok,x=pcall(function()return v:get()end);if ok then if x~=nil then fn(x)end else fn(v)end end)
end
local cfg={on=false,yaw=0,z=0,at=-1}
local function read()
 if os.clock()-cfg.at<1 then return cfg end
 cfg.at=os.clock();local f=io.open(FILE,'r')
 if not f then cfg.on=true;return cfg end
 local a=f:read('*l');local b=f:read('*l');local c=f:read('*l');f:close()
 cfg.on=a=='on';cfg.yaw=tonumber(b)or 0;cfg.z=tonumber(c)or 0;return cfg
end
function M.enabled()return read().on end
function M.set(on)
 local c=read();local f=io.open(FILE,'w');if not f then return end
 f:write((on and'on'or'off')..'\n'..tostring(c.yaw)..'\n'..tostring(c.z));f:close();cfg.at=-1
end
local TABLE=(function()local ok,t=pcall(require,'dbsz_table');return ok and type(t)=='table'and t or{forms={},libraries={}}end)()
-- Claude 2026-11-04 v15 (user 10:44 'kostumleri her formda secebilelim', 11:11 option 1): DBSZ costume parts (dbsz_parts.lua, job 713):
-- a body-only mesh per form + a clothes-only mesh per outfit of the family; the avatar = body + chosen outfit (leader pose). The
-- choice comes from Mods/GokuKameMenu/dbsz_outfit.txt (<Family>=<outfit id> per line, written by the F2 costume menu); no line =
-- the form's own outfit. Forms without parts keep their full mesh as before.
local PARTS=(function()local ok,t=pcall(require,'dbsz_parts');return ok and type(t)=='table'and t.families or{}end)()
local OUTFILE='Mods/GokuKameMenu/dbsz_outfit.txt'
local outf={at=-10,map={}}
local function outfitChoice(fam)
 if os.clock()-outf.at>2 then
  outf.at=os.clock();outf.map={}
  local f=io.open(OUTFILE,'r');if f then for l in f:lines()do local k,v=l:match('^(%w+)=(%S+)')
   if k then outf.map[k]=v end end;f:close()end
 end
 return outf.map[fam]
end
local function familyOf(key)
 if not key then return end
 if key:find('^Goku:')then return'Goku'end
 if key:find('^Broly')then return'Broly'end
 for _,x in ipairs({'Trunks','Gohan','Gogeta','Vegito','Mini'})do if key:find('^Vegeta'..x)then return x end end
 if key:find('^Vegeta')then return'Vegeta'end
end
-- body mesh + clothes mesh of the current form (nil = no parts for it)
local function partsFor(key)
 local fam=familyOf(key);local P=fam and PARTS[fam];if not P then return end
 local body=P.bodies and P.bodies[key];if not body then return end
 local want=outfitChoice(fam);local o
 for _,x in ipairs(P.outfits or{})do if x.id==want then o=x end end
 if not o then
  local orig=P.origin and P.origin[key]
  for _,x in ipairs(P.outfits or{})do if x.id==orig then o=x end end
 end
 if not o then return end
 return body,o.mesh,o.id
end
local CLIP={idleG='A_STD_b002_STD_G_LP',idleF='A_STD_b001_STD_F_LP',move='B_MVE_a001_MOVE_C_F',dash='B_MVE_d002_DS_F_2LP',
 up='B_MVE_e002_JP_N_2UP',down='B_MVE_e002_JP_N_3DW',land='B_MVE_e003_JP_N_4OT'}
local HITS={'A_STD_h001_RCa_2HT','A_STD_h002_RCb_2HT','A_STD_h003_RCc_2HT'}
-- Claude 23:50 (SZ scan 632, AM_0000_40_actRSHA1..5 / SMM / HF): SZ rush step = IN at x3 (x2 for 4-5) -> HT (x1.5 on step 2) -> OT,
-- the next press cancels OT (BP_AnimNotifyStateActionCancel); smash = SMF IN -> CG held (x0.3) -> HT/OT once per charge level;
-- heavy (HF) = HEV IN -> HT -> OT. Clip entries 'name@rate'.
-- Claude 00:30 job 641 (user 00:07 'animasyonlar ve kamera elinden geldigince dbsz ya sadik kalsin', SZ scan AM_0000_40_act*):
-- every sequence below is the SZ montage itself: clip, play rate and the segment time until the next section starts.
local SZACT={
 RSHA1={{c='C_ATC_a001_R1_1_IN',r=3.0,d=0.03},{c='C_ATC_a001_R1_1_HT',r=1.0,d=0.20},{c='C_ATC_a001_R1_1_OT',r=1.0,d=0.30}},
 RSHA2={{c='C_ATC_a002_R1_2_IN',r=3.0,d=0.03},{c='C_ATC_a002_R1_2_HT',r=1.5,d=0.14},{c='C_ATC_a002_R1_2_OT',r=1.0,d=0.30}},
 RSHA3={{c='C_ATC_a003_R1_3_IN',r=3.0,d=0.03},{c='C_ATC_a003_R1_3_HT',r=1.0,d=0.20},{c='C_ATC_a003_R1_3_OT',r=1.0,d=0.30}},
 RSHA4={{c='C_ATC_a004_R1_4_IN',r=2.0,d=0.05},{c='C_ATC_a004_R1_4_HT',r=1.0,d=0.20},{c='C_ATC_a004_R1_4_OT',r=1.0,d=0.30}},
 RSHA5={{c='C_ATC_a005_R1_5_IN',r=2.0,d=0.08},{c='C_ATC_a005_R1_5_HT',r=1.0,d=0.20},{c='C_ATC_a005_R1_5_OT',r=1.0,d=0.30}},
 RSHB1={{c='C_ATC_a006_R2_1_IN',r=3.0,d=0.03},{c='C_ATC_a006_R2_1_HT',r=1.0,d=0.20},{c='C_ATC_a006_R2_1_OT',r=1.0,d=0.30}},
 RSHB2={{c='C_ATC_a007_R2_2_IN',r=3.0,d=0.03},{c='C_ATC_a007_R2_2_HT',r=1.5,d=0.14},{c='C_ATC_a007_R2_2_OT',r=1.0,d=0.30}},
 RSHB3={{c='C_ATC_a008_R2_3_IN',r=3.0,d=0.03},{c='C_ATC_a008_R2_3_HT',r=1.0,d=0.20},{c='C_ATC_a008_R2_3_OT',r=1.0,d=0.30}},
 RSHB4={{c='C_ATC_a009_R2_4_IN',r=2.0,d=0.05},{c='C_ATC_a009_R2_4_HT',r=1.0,d=0.20},{c='C_ATC_a009_R2_4_OT',r=1.0,d=0.30}},
 RSHB5={{c='C_ATC_a010_R2_5_IN',r=2.0,d=0.08},{c='C_ATC_a010_R2_5_HT',r=1.0,d=0.20},{c='C_ATC_a010_R2_5_OT',r=1.0,d=0.30}},
 VASF={{c='B_MVE_e001_JP_N_1IN',r=1.5,d=0.13},{c='C_ATC_b001_SMF_2CG',r=6.0,d=0.09},{c='C_ATC_b001_SMF_3HT',r=1.0,d=0.33},{c='C_ATC_b001_SMF_4OT',r=0.5,d=0.23}},
 VASN={{c='B_MVE_e001_JP_N_1IN',r=1.5,d=0.13},{c='C_ATC_b004_SML_2CG',r=6.0,d=0.09},{c='C_ATC_b004_SML_3HT',r=1.0,d=0.33},{c='C_ATC_b004_SML_4OT',r=0.5,d=0.23}},
 ASC={{c='A_STD_e005_MIKIWAME',r=2.5,d=0.07},{c='A_STD_e005_MKWME_LP',r=1.0,d=2.00},{c='A_STD_e005_MKWME_LP',r=1.0,d=2.00},{c='A_STD_e005_MKWME_OT',r=1.0,d=0.33}},
 SZCAMA={{c='C_ATC_b001_SMF_2CG',r=4.0,d=0.06},{c='C_ATC_b001_SMF_3HT',r=1.0,d=0.34},{c='C_ATC_b001_SMF_4OT',r=0.6,d=0.23}},
 SZCE={{c='C_ATC_d001_DRWO_HT',r=1.0,d=0.25},{c='C_ATC_d001_DRWO_LP',r=1.0,d=1.00},{c='C_ATC_d001_DRWO_OT',r=1.0,d=0.50}},
 DS1={{c='C_ATC_c003_LFS_1IN',r=2.0,d=0.05},{c='C_ATC_c003_LFS_2CG',r=1.5,d=0.33},{c='C_ATC_c003_LFS_3HT',r=1.5,d=0.23},{c='C_ATC_c003_LFS_4OT',r=1.0,d=0.23}},
 HF={{c='C_ATC_c001_HEV_1IN',r=1.0,d=0.10},{c='C_ATC_c001_HEV_2CG',r=0.5,d=1.00},{c='C_ATC_c001_HEV_3HT',r=1.0,d=0.40},{c='C_ATC_c001_HEV_4OT',r=1.0,d=0.33},{c='C_ATC_c001_HEV_3HT',r=1.0,d=0.40},{c='C_ATC_c001_HEV_4OT',r=1.0,d=0.34},{c='C_ATC_c001_HEV_3HT',r=1.0,d=0.40},{c='C_ATC_c001_HEV_4OT',r=1.0,d=0.33}},
 CHG={{c='A_STD_f001_CHGE_1IN',r=1.0,d=0.33},{c='A_STD_f001_CHGE_2LP',r=1.0,d=1.00},{c='A_STD_f001_CHGE_3OT',r=1.0,d=0.50}},
 FLK={{c='C_ATC_c005_BKK_1IN',r=0.6,d=0.17},{c='C_ATC_c005_BKK_1IN',r=1.0,d=0.48},{c='C_ATC_c005_BKK_2OT',r=1.0,d=0.25}},
}
local COMBO={1,2,3,4,5,6,7,8,9,10}
-- rush attack: dash-in, the ten rush hits (hit sections only, x1.3) and the smash finisher
local RUSHSKILL={{c='B_MVE_d001_DS_F_1IN',r=1.5,d=.2}}
for i=1,10 do local r=(i<=5 and SZACT['RSHA'..i]or SZACT['RSHB'..(i-5)])[2];RUSHSKILL[#RUSHSKILL+1]={c=r.c,r=1.3,d=.13}end
RUSHSKILL[#RUSHSKILL+1]={c='C_ATC_b001_SMF_3HT',r=1,d=.33};RUSHSKILL[#RUSHSKILL+1]={c='C_ATC_b001_SMF_4OT',r=1,d=.3}
local function rushSeq(i)return i<=5 and SZACT['RSHA'..i]or SZACT['RSHB'..(i-5)]end
local HEAVY={'C_ATC_c001_HEV_1IN','C_ATC_c001_HEV_3HT','C_ATC_c001_HEV_4OT'}
local SMASH_IN,SMASH_CG='C_ATC_b001_SMF_1IN','C_ATC_b001_SMF_2CG@0.3'
local SMASHDIR={F='b001_SMF',U='b002_SMU',D='b003_SMD',L='b004_SML',R='b005_SMR'}
local function smashSeq(lv,dir)local b='C_ATC_'..(SMASHDIR[dir or'F']or SMASHDIR.F);local q={};for _=1,math.max(1,math.min(4,lv or 1))do q[#q+1]={c=b..'_3HT',r=1,d=.33};q[#q+1]={c=b..'_4OT',r=1,d=.23}end;return q end
local retained={}
local cache={}
local entry,meshAsset,entryKey
local function libraryReady(p)
 if valid(retained[p])then return true end
 local n=p:match('[^/]+$');local source=StaticFindObject(p..'.'..n)
 if not valid(source)then pcall(function()source=require('goku_skill_preload').get(p..'.'..n,'ObjectLibrary')end);if not valid(source)then return false end end -- Claude 2026-11-14 job 1492 SKILL_PRELOAD: no blocking library load when the avatar starts
 if not valid(source)then
  local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
  if valid(registry)then pcall(function()source=registry:GetAsset({ObjectPath=FName(p..'.'..n),PackageName=FName(p),PackagePath=FName(p:match('(.+)/[^/]+$')),AssetName=FName(n),AssetClass=FName('ObjectLibrary')})end)end
 end
 if not valid(source)then return false end
 retained[p]=StaticConstructObject(StaticFindObject('/Script/Engine.ObjectLibrary'),source:GetOuter(),FName('GokuDBSZRetained_'..n),0x80,0,false,false,source)
 return valid(retained[p])
end
local partBody,partClothes,partId
local function preload()
 if not entry then return false end
 if not libraryReady(entry.library)then return false end
 partBody,partClothes,partId=nil,nil,nil
 local b,c,id=partsFor(entryKey)
 if b and c then
  local nb,nc=b:match('[^/]+$'),c:match('[^/]+$')
  local ab,ac=StaticFindObject(b..'.'..nb),StaticFindObject(c..'.'..nc)
  if valid(ab)and valid(ac)then partBody,partClothes,partId=ab,ac,id;meshAsset=ab;return true end
  if not outf.warned then outf.warned=true;if M.log then pcall(M.log,'DBSZ_AVATAR PARTS assets missing for '..tostring(entryKey)..' '..tostring(id))end end -- Claude 2026-11-15 job 1520 (audit #6): was the nil global 'log'
 end
 local n=entry.mesh:match('[^/]+$');meshAsset=StaticFindObject(entry.mesh..'.'..n);return valid(meshAsset)
end
local function clip(name)
 local ck=entry.anims..'|'..name;local row=cache[ck];if row~=nil then return row or nil end
 for _,pre in ipairs(entry.prefixes)do
  local n='DBSZ_'..pre..name;local a=StaticFindObject(entry.anims..n..'.'..n)
  if valid(a)then pcall(function()a:SetPropertyValue('bForceRootLock',true)end);local ok,len=pcall(function()return a:GetPlayLength()end);row={asset=a,len=(ok and type(len)=='number'and len>0)and len or 1};cache[ck]=row;return row end
 end
 cache[ck]=false
end
local function formEntry(path)
 local g=path:match('/GokuForms/([%w_]+)/Mesh/')
 -- Claude 2026-11-04 v16 (job 717: the 13 extra Goku forms live outside /GokuForms/): their mesh folders / asset names
 if not g then
  g=path:match('/GokuExtraForms/([%w_]+)/')or path:match('/GokuSSJ5/(SSJ5)/')or path:match('/GokuAF6/(SSJ6%w*)/')or path:match('/GokuSSJ7/(GokuAFSSJ%d+)/')
   or path:match('/GokuWardrobe/(SSJ7Hell)/')or path:match('/GokuSSJ7/(SSJ7)/')or path:match('/GokuUltraDivine/(UltraDivine)/')or path:match('/GokuCC/%w*(CCGoku)/')or path:match('/GokuBlue4/Mesh/Goku_(SSB4)_')
  if not g and path:find('/GokuMod/Mesh/Goku_ALS',1,true)then g='Base'end
  if g=='SSJ7'then g='SSJ7Hell'end
 end
 if g then g=g:gsub('_Damaged$','');entryKey='Goku:'..g;return TABLE.forms['Goku:'..g]end
 local ok,name=pcall(function()return require('special_beams').form()end)
 if ok and type(name)=='string'then entryKey=name;return TABLE.forms[name]end
end
local st={}
local function log(s)if M.log then M.log('DBSZ_AVATAR '..s)end end
local function restore()
 for _,h in pairs(st.hidden or{})do if valid(h.c)then pcall(function()h.c:SetVisibility(h.visible,false)end)end end
 if valid(st.source)and st.tick~=nil then pcall(function()st.source:SetPropertyValue('VisibilityBasedAnimTickOption',st.tick)end)end
end
local function rootMotion(on)
 -- on=false: the game's melee montage may not push the pawn forward (ERootMotionMode 1 = IgnoreRootMotion)
 local inst=valid(st.source)and st.source:GetAnimInstance()or nil;if not valid(inst)then return end
 if not on then
  if st.rmm==nil then st.rmm=prop(inst,'RootMotionMode')or 3;pcall(function()inst:SetPropertyValue('RootMotionMode',1)end)end
 elseif st.rmm~=nil then pcall(function()inst:SetPropertyValue('RootMotionMode',st.rmm)end);st.rmm=nil end
end
local function cleanup(travel)
 if not travel then
  pcall(rootMotion,true)
  restore()
  if valid(st.actor2)then pcall(function()st.actor2:K2_DestroyActor()end)end
  if valid(st.actor)then pcall(function()st.actor:K2_DestroyActor()end)end
 end
 st={}
end
M.stop=function()cleanup(false)end
local function hideGame(show)
 -- show=true: native body visible (our clips / unknown), false: DBSZ body visible
 for _,h in pairs(st.hidden)do if valid(h.c)then local v=h.c:IsVisible();local want=show and h.visible or false;if v~=want then h.c:SetVisibility(want,false)end end end
 if valid(st.comp)then local v=st.comp:IsVisible();if v==show then st.comp:SetVisibility(not show,false)end end
 if valid(st.comp2)then local v=st.comp2:IsVisible();if v==show then st.comp2:SetVisibility(not show,false)end end
end
local function create(pawn,source)
 local s={source=source,pawn=pawn,key=source:GetFullName()..'|'..pawn:GetFullName()..'|'..entry.mesh..'|'..tostring(partId),hidden={},tick=prop(source,'VisibilityBasedAnimTickOption'),combo=0,comboAt=-10}
 local ok,err=pcall(function()
  s.actor=pawn:GetWorld():SpawnActor(StaticFindObject('/Script/Engine.SkeletalMeshActor'),source:K2_GetComponentLocation(),{Pitch=0,Yaw=0,Roll=0});assert(valid(s.actor),'spawn failed')
  s.actor:SetActorEnableCollision(false)
  local c=s.actor:GetPropertyValue('SkeletalMeshComponent');assert(valid(c),'component missing')
  c:SetCollisionEnabled(0);pcall(function()c:SetAllowClothActors(false)end);c:SetSkeletalMesh(meshAsset,true)
  pcall(function()c:SetPropertyValue('bEnableUpdateRateOptimizations',false)end)
  pcall(function()c:SetPropertyValue('VisibilityBasedAnimTickOption',0)end)
  pcall(function()c:SetComponentTickInterval(0)end);pcall(function()s.actor:SetActorTickInterval(0)end)
  s.actor:K2_AttachToComponent(source,FName('None'),2,2,2,false)
  local k=read()
  if k.yaw~=0 then pcall(function()s.actor:K2_SetActorRelativeRotation({Pitch=0,Yaw=k.yaw,Roll=0},false,{},false)end)end
  if k.z~=0 then pcall(function()s.actor:K2_SetActorRelativeLocation({X=0,Y=0,Z=k.z},false,{},false)end)end
  s.comp=c
  if partClothes then
   -- v18 (16:21 test: Vegeta rush showed only the hair): the clothes live on a second SkeletalMeshActor (a constructed component
   -- never rendered); it is attached to the body component and copies its pose (leader pose).
   local a2=pawn:GetWorld():SpawnActor(StaticFindObject('/Script/Engine.SkeletalMeshActor'),source:K2_GetComponentLocation(),{Pitch=0,Yaw=0,Roll=0});assert(valid(a2),'clothes actor')
   a2:SetActorEnableCollision(false)
   local c2=a2:GetPropertyValue('SkeletalMeshComponent');assert(valid(c2),'clothes component')
   c2:SetCollisionEnabled(0);pcall(function()c2:SetAllowClothActors(false)end);c2:SetSkeletalMesh(partClothes,true)
   pcall(function()c2:SetPropertyValue('bEnableUpdateRateOptimizations',false)end);pcall(function()c2:SetPropertyValue('VisibilityBasedAnimTickOption',0)end)
   pcall(function()c2:SetComponentTickInterval(0)end);pcall(function()a2:SetActorTickInterval(0)end)
   a2:K2_AttachToComponent(c,FName('None'),2,2,2,false)
   pcall(function()a2:K2_SetActorRelativeLocation({X=0,Y=0,Z=0},false,{},false)end);pcall(function()a2:K2_SetActorRelativeRotation({Pitch=0,Yaw=0,Roll=0},false,{},false)end)
   local okL=pcall(function()c2:SetLeaderPoseComponent(c,true,false)end);if not okL then okL=pcall(function()c2:SetLeaderPoseComponent(c,true)end)end;if not okL then okL=pcall(function()c2:SetMasterPoseComponent(c,true)end)end
   s.actor2=a2;s.comp2=c2
   local mats=-1;pcall(function()mats=c2:GetNumMaterials()end)
   log('PARTS '..tostring(entryKey)..' outfit '..tostring(partId)..' leaderpose='..tostring(okL)..' clothes='..tostring(partClothes:GetFName():ToString())..' materials='..tostring(mats)..' visible='..tostring(c2:IsVisible()))
  end
  -- Claude 01:10 job 645 (user 00:07 'animasyonlar ... yuz animasyonlarina kadar dbsz ya sadik kalsin'): face morphs the game
  -- body gets from goku_face (DBSZ expressions, blinks, lip sync) are mirrored onto the DBSZ body (same DBSZ morph names).
  s.morphs={}
  pcall(function()local mt=meshAsset:GetPropertyValue('MorphTargets');each(mt,function(m)if valid(m)then local n=m:GetFName():ToString();if n:find('^L?MT_')then s.morphs[#s.morphs+1]=FName(n)end end end)end)
  source:SetPropertyValue('VisibilityBasedAnimTickOption',0)
  local cls=StaticFindObject('/Script/Engine.SkeletalMeshComponent')
  local okl,list=pcall(function()return pawn:K2_GetComponentsByClass(cls)end)
  if okl then each(list,function(x)if valid(x)then s.hidden[x:GetFullName()]={c=x,visible=x:IsVisible()}end end)end
  if not s.hidden[source:GetFullName()]then s.hidden[source:GetFullName()]={c=source,visible=true}end
 end)
 if not ok then st=s;cleanup(false);log('skip '..tostring(err));return false end
 st=s;log('created on '..pawn:GetFullName());return true
end
local function play(name,loop)
 if st.clip==name then return true end
 local base,rate,dur
 if type(name)=='table'then base,rate,dur=name.c,name.r or 1,name.d
 else base,rate=name:match('^(.-)@([%d%.]+)$');base=base or name;rate=tonumber(rate)or 1 end
 local row=clip(base);if not row then return false end
 local ok=pcall(function()st.comp:PlayAnimation(row.asset,loop==true)end)
 if ok then pcall(function()st.comp:SetPlayRate(rate)end);st.clip=name;st.until_=loop and nil or(os.clock()+(dur or row.len/rate)) end
 return ok
end
local seenMontage={}
local function same(a,b)return valid(a)and valid(b)and a:GetFullName()==b:GetFullName()end
local function montageKind(inst)
 local ok,m=pcall(function()return inst:GetCurrentActiveMontage()end)
 if not ok or not valid(m)then return nil end
 local n=m:GetFullName()
 if n:find('Transient',1,true)or n:find('/Game/Goku',1,true)or not n:find('/Game/',1,true)then return'own',m end
 local l=n:lower();local kind='own'
 if l:find('block')or l:find('guard')then kind='guard'
 elseif l:find('hit')or l:find('react')or l:find('damage')or l:find('knock')or l:find('stagger')then kind='hit'
 elseif l:find('heavy')or l:find('smash')then kind='heavy'
 elseif l:find('melee_basic')or l:find('/tim_anims/melee')then kind='melee'end
 -- Claude 09:49 (user 'R ye basinca da saldiri animasyonuna giriyor'): unknown native montages keep the game body; names logged once
 if not seenMontage[n]then seenMontage[n]=true;log('montage '..n..' -> '..kind)end
 return kind,m
end
-- Claude 21:50 (user 21:40 + mouse picture: side thumb button): HEAVY ATTACK on the side mouse buttons (ThumbMouseButton /
-- ThumbMouseButton2). Works with or without the DBSZ body: hits the locked target, or the nearest enemy within 6 m in front, for
-- Spirit x form multiplier x 1500 x power % / 100 (about three Kamehameha pulses) through the same native health route as our beams,
-- knocks it back, 1.1 s cooldown. Claude 21:55 (user 21:43 'hasari normal duz vurusun 4 kati olsun'): the damage is 4x the last
-- measured native light hit (health drop of the target while a melee_basic montage plays, per form multiplier); until the first light
-- hit of the session is measured the Spirit formula above is used. The DBSZ body plays the DBSZ heavy (HEV in / hit / out).
-- Claude 00:20 (user 23:54 'agir saldiri sol tik basili tutma olucak'): the side buttons no longer fire a heavy; heavy = LMB hold.
local heavyAt,manaApi=-10,nil
local szInput
local function dist2(a,b)return(a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2 end
-- Claude 00:05 (user video 23:45, log 23:46:14 'HEAVY MannequinCharacter_C_0'): the heavy hit our own parked ground pawn while
-- the flight pawn was active and emptied the player's health. Never target the player's pawns, a parked/hidden snapshot or a
-- player-controlled character.
local function friendly(a,pawn)
 if same(a,pawn)then return true end
 local ref=prop(pawn,'PlayerReference');if valid(ref)and same(a,ref)then return true end
 local n='';pcall(function()n=a:GetFullName()end)
 if n:find('MannequinCharacter_C',1,true)or n:find('BP_Player_C',1,true)then return true end
 local pc=false;pcall(function()pc=a:IsPlayerControlled()==true end);if pc then return true end
 if prop(a,'bHidden')==true then return true end
 return false
end
local function heavyTarget(pawn)
 local t=prop(pawn,'LockONActor');if valid(t)and not friendly(t,pawn)then return t end
 local okP,P=pcall(function()return pawn:K2_GetActorLocation()end);if not okP then return end
 local okF,F=pcall(function()return pawn:GetActorForwardVector()end)
 local best,bd=nil,600*600
 for _,cls in ipairs({'ALS_BaseCharacter_C','Dajir_Character_C','Insect_Character_C'})do
  local ok,all=pcall(FindAllOf,cls)
  for _,a in ipairs(ok and all or{})do
   if valid(a)and not friendly(a,pawn)and prop(a,'dead?')~=true and prop(a,'RealmAlly')~=true then
    local okq,q=pcall(function()return a:K2_GetActorLocation()end)
    if okq then
     local d=dist2(P,q);local front=true
     if okF then front=(q.X-P.X)*F.X+(q.Y-P.Y)*F.Y>=-50 end
     if d<bd and front then best,bd=a,d end
    end
   end
  end
 end
 return best
end
local meleeUnit=nil
local function hp(a)local h=tonumber(prop(a,'HealthAI'));if h==nil then h=tonumber(prop(a,'Health'))end;return h end
local function formMult(pawn)
 local src=prop(pawn,'PlayerReference');if not valid(src)then src=pawn end
 local fm=tonumber(prop(src,'TransformMultipler'))or tonumber(prop(pawn,'TransformMultipler'))or 1;if fm<1 then fm=1 end;return fm
end
local probe={}
-- v12 (log 10:20:44: the throw's own damage was taken as the native light hit -> 7.55e8): our own hits pause the measurement
local ownHitAt=-10
local function measureMelee(pawn,active)
 -- while the game's light chain plays, the target's health drop per hit = one native light hit
 if not active then probe={};return end
 local now=os.clock()
 if not valid(probe.t)or now>=(probe.at or 0)then probe.t=heavyTarget(pawn);probe.at=now+.5;probe.h=valid(probe.t)and hp(probe.t)or nil;return end
 local h=hp(probe.t);if h==nil then return end
 if now-heavyAt<.6 or now-ownHitAt<.6 then probe.h=h;return end
 if probe.h and h<probe.h then
  local d=probe.h-h
  if d>0 and d==d and d<math.huge then meleeUnit=d/formMult(pawn);if not probe.logged then probe.logged=true;log('HEAVY light hit measured '..string.format('%.4g',d))end end
 end
 probe.h=h
end
local function probeTick(pawn)
 local src0=prop(pawn,'Mesh');if not valid(src0)then return end
 local inst0=src0:GetAnimInstance();if not valid(inst0)then return end
 local mm;pcall(function()mm=inst0:GetCurrentActiveMontage()end)
 measureMelee(pawn,valid(mm)and mm:GetFullName():lower():find('melee_basic',1,true)~=nil)
end
-- Claude 03:00 job 655 (user 00:07 'skillerden cikan efektler-sfx'): SZ battle SE (ZZ_GokuSZSFX_P) on our SZ moves
local SFX=(function()local ok,m=pcall(require,'dbsz_sfx');return ok and m or nil end)()
local function sfx(id,actor,vol)if SFX then pcall(SFX.play,id,actor,vol)end end
local HITSFX={HEAVY={'SZ_HitL','SZ_HitLB'},VANISH={'SZ_HitM','SZ_HitMB'},RUSH={'SZ_HitS','SZ_HitM','SZ_Jab'},['RUSH finish']='SZ_BlowOff',THROW='SZ_Throw',PERCEPTION='SZ_GuardExp',SKILL={'SZ_HitL','SZ_HitLB'},['SKILL finish']='SZ_BlowOff'}
local function heavyHit(pc,pawn,mult,target,push,tag)
 ownHitAt=os.clock()
 mult=mult or 4;push=push or 2600;tag=tag or'HEAVY'
 target=valid(target)and target or heavyTarget(pawn);if not valid(target)then log(tag..' no target');return end
 local src=prop(pawn,'PlayerReference');if not valid(src)then src=pawn end
 local buf=prop(src,'SaveBuffer');local stat=valid(buf)and tonumber(prop(buf,'SpiritNumberStatF'))or 0
 local fm=tonumber(prop(src,'TransformMultipler'))or tonumber(prop(pawn,'TransformMultipler'))or 1;if fm<1 then fm=1 end
 local frac=1;pcall(function()frac=require('goku_power_fraction').fraction()end)
 local dmg=meleeUnit and meleeUnit*formMult(pawn)*mult or stat*fm*1500*frac/100*mult/4
 do local okS,S=pcall(require,'goku_skill_damage');if okS and type(S)=='table'and S.scale then local okX,x=pcall(S.scale,dmg);if okX and type(x)=='number'and x==x then dmg=x end end end -- CLAUDE 2420 SKILL_DMG x0.1
 if not(dmg>0)then log('HEAVY no damage stat');return end
 manaApi=manaApi or require('kamehameha_mana').new(function(x)log(x)end)
 local ok,applied,route=pcall(manaApi.damage,{},target,dmg)
 sfx(HITSFX[tag]or'SZ_HitM',target,1)
 pcall(function()
  local P=pawn:K2_GetActorLocation();local q=target:K2_GetActorLocation();local dx,dy=q.X-P.X,q.Y-P.Y;local l=math.sqrt(dx*dx+dy*dy)
  if l>1 and push>0 and target.LaunchCharacter then target:LaunchCharacter({X=dx/l*push,Y=dy/l*push,Z=push*.17},true,true)end
 end)
 log(tag..' '..target:GetFullName():match('[^%.]+$')..' dmg='..string.format('%.3g',dmg)..(meleeUnit and(' ('..mult..'x light)')or' (spirit formula)')..' ok='..tostring(ok)..' '..tostring(route))
end
-- Claude 22:20 (user 22:12, SZ log: smash = HOLD the rush button, ChargeLv 1..4 in ~0.5 s, release = one heavy hit): holding the
-- left mouse button longer than 0.3 s charges a smash (level 1..4, +1 every 0.15 s); release hits for 1.5 / 2.25 / 3 / 4x the light
-- hit. Not while aiming (right mouse), in menus or while our beams / skills hold the game body (single-node pose).
local LMB,RMB={KeyName=FName('LeftMouseButton')},{KeyName=FName('RightMouseButton')}
local charge={at=nil,level=0,on=false,blocked=false}
-- smash direction at release (SZ: stick direction -> SMU/SMD/SML/SMR): A / D / Space / Left Ctrl
local DIRK={L={KeyName=FName('A')},R={KeyName=FName('D')},U={KeyName=FName('SpaceBar')},D={KeyName=FName('LeftControl')}}
-- Claude 2026-11-04 v10 (user 09:33/09:41 'konsolla oynamak istesem ... kontroller sparking zero iskeleti kullanildigi zaman hepsi birebir olsun'):
-- Xbox pad = the Sparking Zero standard layout measured in the SZ input log (03.11 22:03): X tap = rush, X hold = smash (left stick picks
-- the direction), X+A = vanishing assault, RB = super perception, RB+X = throw, Y during a rush = rush chain (our RUSH ATTACK).
-- v11 (user 10:07 'konsolda vanilla oyunun kontrollerini hice sayip kendi kontrollerimizi eklicez' + SZ Standard screenshot 10:10):
-- B = perception, RB = guard, LB = ascend/jump, LT = descend, RT hold = ki charge, A = step / short dash, X = rush, Y = ki blast.
-- While the DBSZ skeleton is ON the game's own pad bindings are replaced in memory (InputSettings, never saved to Input.ini).
local PAD={X={KeyName=FName('Gamepad_FaceButton_Left')},Y={KeyName=FName('Gamepad_FaceButton_Top')},A={KeyName=FName('Gamepad_FaceButton_Bottom')},
 B={KeyName=FName('Gamepad_FaceButton_Right')},RB={KeyName=FName('Gamepad_RightShoulder')},LB={KeyName=FName('Gamepad_LeftShoulder')},
 RT={KeyName=FName('Gamepad_RightTrigger')},SL={KeyName=FName('Gamepad_LeftStick_Left')},SR={KeyName=FName('Gamepad_LeftStick_Right')},SU={KeyName=FName('Gamepad_LeftStick_Up')},SD={KeyName=FName('Gamepad_LeftStick_Down')}}
local padWas={}
local function padKey(pc,k)local ok,v=pcall(function()return pc:IsInputKeyDown(PAD[k])end);return ok and v==true end
local function padEdge(pc,k)local v=padKey(pc,k);local e=v and not padWas[k];padWas[k]=v;return e end
local CHARGE_MULT={1.5,2.25,3,4}
local function chargeInput(pc,pawn)
 local function key(k)local ok,v=pcall(function()return pc:IsInputKeyDown(k)end);return ok and v==true end
 local padX=padKey(pc,'X')and not padKey(pc,'RB')and not padKey(pc,'A')
 local down=key(LMB)or padX;local now=os.clock()
 if down and not charge.at then
  charge.at=now;charge.level=0;charge.on=false
  local single=false;pcall(function()single=prop(pawn,'Mesh'):GetAnimationMode()==1 end)
  charge.blocked=single or key(RMB)or prop(pc,'bShowMouseCursor')==true
 end
 if down and charge.at then
  if key(RMB)then charge.blocked=true end
  -- Claude 00:05 (log 23:45:36): a held LMB also starts vanilla moves (TeleportKick); a non-light game montage cancels the charge
  if not charge.blocked then pcall(function()local mm=prop(pawn,'Mesh'):GetAnimInstance():GetCurrentActiveMontage();if valid(mm)and not mm:GetFullName():lower():find('melee_basic',1,true)then charge.blocked=true end end)end
  local held=now-charge.at
  if not charge.blocked and held>=.45 then
   local lv=math.min(4,1+math.floor((held-.45)/.15))
   if lv~=charge.level then charge.level=lv;if lv==1 then log('HEAVY charge start');sfx('SZ_Swish0',pawn,.8)end end
   charge.on=true;return'charge'
  end
  return false
 end
 if not down and charge.at then
  local was=charge.on and not charge.blocked;local lv=charge.level
  charge.at=nil;charge.on=false;charge.level=0
  if was and lv>0 and now-heavyAt>=.4 then heavyAt=now;st.smashLv=lv;st.smashDir=(key(DIRK.L)or padKey(pc,'SL'))and'L'or(key(DIRK.R)or padKey(pc,'SR'))and'R'or(key(DIRK.U)or padKey(pc,'SU'))and'U'or(key(DIRK.D)or padKey(pc,'SD'))and'D'or'F';sfx('SZ_Smash'..lv,pawn,1);pcall(heavyHit,pc,pawn,CHARGE_MULT[lv]);log('HEAVY charge level '..lv);return'release'end
 end
 return false
end

-- Claude 00:40 job 641 (user 00:07 '4: uyarlamalari yap'; SZ log 22:03: X+A vanish, RB+X throw, RB perception): SZ moves on free keys.
-- Keys from Mods/GokuKameMenu/dbsz_keys.txt (vanish / throw / perception, one UE key name per line); defaults Mouse 4 = vanish
-- (teleport behind the target + SZ VASF strike), Mouse 5 = throw (SZ SZCE grab: hold in front, toss), G = perception (SZ ASC stance
-- 1.2 s: a hit taken in the stance is undone and answered with a vanish counter SZCAMA). Damage is a placeholder (1x / 2x light hit,
-- user 00:07: 'hasar mantigini sonra ayarlariz'). Works with or without the DBSZ body; the DBSZ body plays the SZ montage.
local KEYFILE='Mods/GokuKameMenu/dbsz_keys.txt'
local szk={at=-10,was={}}
local function szKeys()
 if os.clock()-szk.at<5 and szk.list then return szk.list end
 szk.at=os.clock();local n={'ThumbMouseButton','ThumbMouseButton2','B','V'}
 local f=io.open(KEYFILE,'r');if f then for i=1,4 do local l=f:read('*l');if l and l:match('^[%w_]+$')then n[i]=l end end;f:close()end
 szk.list={vanish={KeyName=FName(n[1])},throw={KeyName=FName(n[2])},perception={KeyName=FName(n[3])},rush={KeyName=FName(n[4])}};return szk.list
end
local function behind(pawn,target,dist)
 local P=pawn:K2_GetActorLocation();local q=target:K2_GetActorLocation();local dx,dy=q.X-P.X,q.Y-P.Y;local l=math.sqrt(dx*dx+dy*dy);if l<1 then dx,dy,l=1,0,1 end
 local to={X=q.X+dx/l*dist,Y=q.Y+dy/l*dist,Z=q.Z};local yaw=math.deg(math.atan(-dy,-dx))
 pcall(function()pawn:K2_SetActorLocation(to,false,{},true)end)
 pcall(function()pawn:K2_SetActorRotation({Pitch=0,Yaw=yaw,Roll=0},true)end)
 st.pin=nil
 pcall(function()local c=pawn:GetController();if valid(c)then c:SetControlRotation({Pitch=0,Yaw=yaw,Roll=0})end end)
end
local sza={at=-10,stance=nil}
M.szAction=nil
-- player health lives on the ground pawn (the flight pawn points to it through PlayerReference): HealthPlayer, else HealthAI
local function healthOf(pawn)
 local src=prop(pawn,'PlayerReference');if not valid(src)then src=pawn end
 for _,k in ipairs({'HealthPlayer','HealthAI','Health'})do local h=tonumber(prop(src,k));if h then return k,h,src end end
end
szInput=function(pc,pawn)
 local K=szKeys();local now=os.clock()
 local function edge(name)local ok,v=pcall(function()return pc:IsInputKeyDown(K[name])end);v=ok and v==true;local e=v and not szk.was[name];szk.was[name]=v;return e end
 local ev,et,ep,er=edge('vanish'),edge('throw'),edge('perception'),edge('rush')
 local px,pa,py=padEdge(pc,'X'),padEdge(pc,'A'),padEdge(pc,'Y')
 local hx,ha,hrb=padKey(pc,'X'),padKey(pc,'A'),padKey(pc,'RB')
 if(px and ha)or(pa and hx)then ev=true end
 if px and hrb then et=true;sza.stance=nil;sza.at=-10 end
 local pb=padEdge(pc,'B')
 if pb then ep=true end
 if py and not padKey(pc,'RT')and(st.rush or st.seq~=nil or now-(st.comboAt or -10)<1.5)then er=true end
 -- perception stance: a hit taken inside the window is undone and answered
 if sza.stance then
  local s0=sza.stance
  if now>s0.untilT then sza.stance=nil
  else
   local k,h,hs=healthOf(pawn)
   if k and s0.h and h<s0.h-1e-6 then
    pcall(function()hs:SetPropertyValue(k,s0.h)end);sza.stance=nil
    local t=heavyTarget(pawn)
    if valid(t)then behind(pawn,t,140);pcall(heavyHit,pc,pawn,2,t,1800,'PERCEPTION')end
    sza.at=now;log('PERCEPTION counter');return'perceptionHit'
   end
  end
 end
 if prop(pc,'bShowMouseCursor')==true then return false end
 if now-sza.at<.6 then return false end
 if ev then
  local t=heavyTarget(pawn);if not valid(t)then log('VANISH no target');return false end
  sza.at=now;sfx('SZ_Dash',pawn,1);behind(pawn,t,140);pcall(heavyHit,pc,pawn,1,t,900,'VANISH');return'vanish'
 end
 if et then
  local t=heavyTarget(pawn);if not valid(t)then log('THROW no target');return false end
  sza.at=now;sza.hold={t=t,untilT=now+1.25};sfx('SZ_Catch',pawn,1);return'throw'
 end
 -- Claude 02:00 job 652 (user 00:07 '9: yap' - DBSZ rush attack with its camera): V = RUSH ATTACK (SZ dash-in rush: dash to
 -- the target, 10 fast blows that keep it in front, a smash finisher that launches it; camera pulled in and swung to the side).
 -- 6 s cooldown. Damage placeholder: 0.5x light per blow, 3x on the finisher (user: rush damage logic later).
 if er and now-(sza.rushAt or -10)>=6 then
  local t=heavyTarget(pawn);if not valid(t)then log('RUSH no target');return false end
  sza.at=now;sza.rushAt=now;sza.rush={t=t,i=0,next=now+.22,untilT=now+2.2};sfx('SZ_DashSuper',pawn,1);log('RUSH start');return'rushskill'
 end
 if ep then
  local _,h=healthOf(pawn);sza.at=now;sza.stance={untilT=now+1.2,h=h};sfx('SZ_Perception',pawn,1);log('PERCEPTION stance');return'perception'
 end
 return false
end
local function rushTick(pc,pawn)
 local r=sza.rush;if not r then return end
 local now=os.clock()
 if not valid(r.t)or now>r.untilT then sza.rush=nil;return end
 if now<r.next then return end
 r.i=r.i+1;r.next=now+(r.i<10 and .13 or 99);st.pin=nil
 pcall(function()
  local q=r.t:K2_GetActorLocation();local P=pawn:K2_GetActorLocation();local dx,dy=q.X-P.X,q.Y-P.Y;local l=math.sqrt(dx*dx+dy*dy);if l<1 then dx,dy,l=1,0,1 end
  local to={X=q.X-dx/l*110,Y=q.Y-dy/l*110,Z=q.Z};pawn:K2_SetActorLocation(to,false,{},true)
  pawn:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(dy,dx)),Roll=0},true)
 end)
 if r.i<10 then pcall(heavyHit,pc,pawn,.5,r.t,0,'RUSH')else pcall(heavyHit,pc,pawn,3,r.t,3400,'RUSH finish');sza.rush=nil end
end
local function szHoldTick(pc,pawn)
 pcall(rushTick,pc,pawn)
 local hd=sza.hold;if not hd then return end
 if not valid(hd.t)then sza.hold=nil;return end
 local now=os.clock()
 local okP,P=pcall(function()return pawn:K2_GetActorLocation()end);local okF,F=pcall(function()return pawn:GetActorForwardVector()end)
 if now<hd.untilT then
  if okP and okF then pcall(function()hd.t:K2_SetActorLocation({X=P.X+F.X*110,Y=P.Y+F.Y*110,Z=P.Z+20},false,{},true)end)end
 else
  sza.hold=nil
  if okF then pcall(function()hd.t:K2_SetActorLocation({X=P.X+F.X*110,Y=P.Y+F.Y*110,Z=P.Z+60},false,{},true)end)end
  pcall(heavyHit,pc,pawn,2,hd.t,3200,'THROW')
 end
end
local function heavyInput(pc,pawn)
 local c=chargeInput(pc,pawn);if c then return c end
 return szInput(pc,pawn)
end
local function mirrorFace()
 if not st.morphs or #st.morphs==0 or not valid(st.comp)or not valid(st.source)then return end
 st.mi=(st.mi or 0)+1;if st.mi%2==1 then return end
 for _,n in ipairs(st.morphs)do local ok,v=pcall(function()return st.source:GetMorphTarget(n)end);if ok and type(v)=='number'then pcall(function()st.comp:SetMorphTarget(n,v,false)end)end end
end
-- Claude 01:15 job 645 (user 00:07 'kamera elinden geldigince dbsz ya sadik kalsin'): SZ pulls the camera in on smashes, vanishes,
-- throws and perception counters; here a short field-of-view punch on the pawn's own camera (back to the original over 0.4 s).
local cam={}
local function camPunch(pawn,amount,dur,side)
 local c=cam.c
 if not valid(c)or cam.pawn~=pawn:GetFullName()then
  c=nil;pcall(function()local l2=pawn:K2_GetComponentsByClass(StaticFindObject('/Script/Engine.CameraComponent'));each(l2,function(x)if not c and valid(x)then c=x end end)end)
  cam.c=c;cam.pawn=pawn:GetFullName();cam.base=nil
 end
 if not valid(c)then return end
 if not cam.base then cam.base=tonumber(prop(c,'FieldOfView'))or 90 end
 cam.kick=amount;cam.at=os.clock();cam.dur=dur or .4;cam.side=side or 0
 if cam.side~=0 and not cam.loc then cam.loc=prop(c,'RelativeLocation')end
end
local function camTick()
 if not cam.at or not valid(cam.c)or not cam.base then return end
 local k=(os.clock()-cam.at)/(cam.dur or .4)
 if k>=1 then
  pcall(function()cam.c:SetFieldOfView(cam.base)end)
  if cam.loc then local L=cam.loc;pcall(function()cam.c:K2_SetRelativeLocation({X=L.X,Y=L.Y,Z=L.Z},false,{},false)end);cam.loc=nil end
  cam.at=nil;return
 end
 local e=k<.15 and k/.15 or(k>.8 and(1-k)/.2 or 1)
 if(cam.dur or .4)<=.5 then e=k<.15 and k/.15 or 1-(k-.15)/.85 end
 pcall(function()cam.c:SetFieldOfView(cam.base-cam.kick*e)end)
 if cam.loc and(cam.side or 0)~=0 then local L=cam.loc;pcall(function()cam.c:K2_SetRelativeLocation({X=L.X,Y=L.Y+cam.side*e,Z=L.Z+cam.side*.25*e},false,{},false)end)end
end
local PADREMAP={
 -- game action / axis bindings removed from the pad while the DBSZ skeleton is on (log 10:11 INPUT 73 bindings)
 drop={{'AimAction','Gamepad_LeftTrigger'},{'AttackButton','Gamepad_RightTrigger'},{'BLOCKING','Gamepad_LeftShoulder'},{'CameraAction','Gamepad_RightThumbstick'},
  {'dash','Gamepad_FaceButton_Left'},{'HealthButton','Gamepad_RightShoulder'},{'InteractButton','Gamepad_FaceButton_Top'},{'Jump','Gamepad_FaceButton_Bottom'},
  {'JumpAction','Gamepad_FaceButton_Bottom'},{'Skill','Gamepad_RightShoulder'},{'Slide','Gamepad_FaceButton_Top'},{'StanceAction','Gamepad_FaceButton_Right'},
  {'SuperZoom','Gamepad_RightShoulder'},{'ZoomInController','Gamepad_RightThumbstick'},{'SprintAction','Gamepad_LeftThumbstick'}},
 -- Sparking Zero Standard: X rush = the game's melee, A step = the game's dash (held: sprint), RB guard, LB ascend/jump, Y ki blast = the game's skill
 add={{'AttackButton','Gamepad_FaceButton_Left'},{'dash','Gamepad_FaceButton_Bottom'},{'SprintAction','Gamepad_FaceButton_Bottom'},{'BLOCKING','Gamepad_RightShoulder'},
  {'Jump','Gamepad_LeftShoulder'},{'JumpAction','Gamepad_LeftShoulder'},{'Skill','Gamepad_FaceButton_Top'}},
 axis={{'MoveUp','Gamepad_LeftShoulder',1},{'MoveUp','Gamepad_LeftTrigger',-1}}}
local padRemapped=false
local function inputSettings()local S=StaticFindObject('/Script/Engine.Default__InputSettings');return valid(S)and S or nil end
local function actionMap(a,k)return{ActionName=FName(a),bShift=false,bCtrl=false,bAlt=false,bCmd=false,Key={KeyName=FName(k)}}end
local function axisMap(a,k,sc)return{AxisName=FName(a),Scale=sc,Key={KeyName=FName(k)}}end
local function padRemap(on)
 if on==padRemapped then return end
 local S=inputSettings();if not S then return end
 local okA,okR=0,0
 for _,d in ipairs(PADREMAP.drop)do if pcall(function()if on then S:RemoveActionMapping(actionMap(d[1],d[2]),false)else S:AddActionMapping(actionMap(d[1],d[2]),false)end end)then okR=okR+1 end end
 for _,d in ipairs(PADREMAP.add)do if pcall(function()if on then S:AddActionMapping(actionMap(d[1],d[2]),false)else S:RemoveActionMapping(actionMap(d[1],d[2]),false)end end)then okA=okA+1 end end
 for _,d in ipairs(PADREMAP.axis)do if pcall(function()if on then S:AddAxisMapping(axisMap(d[1],d[2],d[3]),false)else S:RemoveAxisMapping(axisMap(d[1],d[2],d[3]),false)end end)then okA=okA+1 end end
 local rb=pcall(function()S:ForceRebuildKeymaps()end)
 padRemapped=on;log('PAD '..(on and'SZ layout'or'game layout')..' removed='..okR..' added='..okA..' rebuild='..tostring(rb))
end
-- RT hold = SZ ki charge (no face button with it): the DBSZ CHG stance and the ki meter fills (a quarter of the maximum per second)
local kiCharge={on=false,at=0}
local function kiChargeTick(pc,pawn,dt)
 local rt=false;pcall(function()rt=pc:IsInputKeyDown({KeyName=FName('Gamepad_RightTrigger')})==true end)
 local busy=padKey(pc,'X')or padKey(pc,'Y')or padKey(pc,'A')or padKey(pc,'B')
 local was=kiCharge.on;kiCharge.on=rt and not busy
 if rt~=kiCharge.rtWas then
  kiCharge.rtWas=rt;local S=inputSettings()
  if S and padRemapped then pcall(function()if rt then S:RemoveActionMapping(actionMap('Skill','Gamepad_FaceButton_Top'),false)else S:AddActionMapping(actionMap('Skill','Gamepad_FaceButton_Top'),false)end;S:ForceRebuildKeymaps()end)end
 end
 if kiCharge.on~=was then log('KICHARGE '..(kiCharge.on and'start'or'end'))end
 if not kiCharge.on then return false end
 -- v13 (user 10:27 'ki sarji animasyonuna giriyor ama sarj etmiyordu'): the ki meter lives on the ALS ground body (GokuMod reads it
 -- there); the pawn itself is tried first, then its PlayerReference - whichever really has KiMeter / KiMeterMaximum gets filled.
 local src,k0,km=nil,nil,nil
 for _,c in ipairs({pawn,prop(pawn,'PlayerReference')})do
  if valid(c)then local a0,b0=tonumber(prop(c,'KiMeter')),tonumber(prop(c,'KiMeterMaximum'));if a0 and b0 and b0>0 then src,k0,km=c,a0,b0;break end end
 end
 if not src then if not kiCharge.warned then kiCharge.warned=true;log('KICHARGE no KiMeter on '..pawn:GetFullName():match('[^%.]+$'))end
 elseif k0<km then
  local nv=math.min(km,k0+km*.25*dt);pcall(function()src:SetPropertyValue('KiMeter',nv)end)
  if os.clock()-(kiCharge.logAt or 0)>1 then kiCharge.logAt=os.clock();log(string.format('KICHARGE %s %.4g/%.4g',src:GetFullName():match('[^%.]+$'),nv,km))end
 end
 local cm=prop(pawn,'CharacterMovement');local v=valid(cm)and prop(cm,'Velocity')
 if v then pcall(function()cm:SetPropertyValue('Velocity',{X=0,Y=0,Z=0})end)end
 return true
end
-- Claude 2026-11-04 v19 (16:59 test): cut camera re-asserted every tick (the lock-on camera stole single frames).
-- Claude 2026-11-04 v18 (16:20 in-game test, NHF played twice): the SZ cut camera is bound to the attacker, so the camera origin now
-- follows the pawn during SD/HT (the dash left Goku out of frame when the target was 60 m away).
-- Claude 2026-11-04 v14 (user 10:00/10:01 'dbsz da ki ssjblue goku da ki no hard feelings skilli gibi ... yap'): per-form DBSZ rush skills.
-- First: Goku SSB "No Hard Feelings" (SZ 0000_43 actSPM2, montages AM_0000_43_actSPM2_*): SD dash-in (1in0, 2.17 s, closing on the
-- target) -> SI strike (3HT0 x1.5, 0.78 s; hit = target within 300 cm in front) -> hit: the ADM sequence (Ah1P0 3.33 s; blows at
-- 1.59 / 3.04 s = the SequentialAttack notifies, the last one launches) -> HI out (COT00 1 s); miss: OT (5OT0 1 s). The camera is
-- the SZ cut camera (LSCAM_0000_43_actSPM2_SD / _ADMHD1P keys in dbsz_nhf_cam.lua) on an own CameraActor placed relative to the
-- attacker's start position and yaw (goku_transform_cam method). Keys: keyboard H, pad RT+Y. Damage placeholders (1x/2x/4x light).
-- SZ sounds of this skill (BTLSE_0000_43 cues 4312200-4312240, voice cues 4302200/01/20/21/22/40) are not extracted yet -> generic SZ SFX.
local SKILLS={
 NHF={forms={['Goku:SSB']=true,['Goku:SSB2']=true,['Goku:SSB3']=true,['Goku:SSB4']=true},cd=8,cam='dbsz_nhf_cam',hold=130,
  SD={c='S_DEM_d001_bw2_1in0',r=1,d=2.1667},HT={c='S_DEM_d001_bw2_3HT0',r=1.5,d=.7778},OT={c='S_DEM_d001_bw2_5OT0',r=1,d=1.0},
  HD={c='S_DEM_d001_bw2_Ah1P0',r=1,d=3.3333},HI={c='S_DEM_d001_bw2_COT00',r=1,d=1.0},
  hits={{t=1.59,mult=2,push=0},{t=3.04,mult=4,push=3400}},
  -- v17 (job 720): the skill's own SE from BTLSE_0000_43 (LSSND cue times: SD 6F / 45F / 114F, HD1P 0 / 174F)
  sfx={SD={{t=.1,id='SZ_NHF_SD1'},{t=.75,id='SZ_NHF_SD2'},{t=1.9,id='SZ_NHF_SD3'}},HD={{t=0,id='SZ_NHF_HD1'},{t=2.9,id='SZ_NHF_HD2'}}}},
}
local skill=nil
local scam={}
local function quatPY(P,Y,R)
 local hp,hy,hr=math.rad(P)/2,math.rad(Y)/2,math.rad(R)/2
 local SP,CP,SY,CY,SR,CR=math.sin(hp),math.cos(hp),math.sin(hy),math.cos(hy),math.sin(hr),math.cos(hr)
 return {X=CR*SP*SY-SR*CP*CY,Y=-CR*SP*CY-SR*CP*SY,Z=CR*CP*SY-SR*SP*CY,W=CR*CP*CY+SR*SP*SY}
end
local function skillCamera(pawn)
 if valid(scam.a)and scam.pawn==pawn:GetFullName()then return scam.a end
 local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics');local cls=StaticFindObject('/Script/Engine.CameraActor')
 local T={Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
 local a;local ok,why=pcall(function()a=gs:BeginDeferredActorSpawnFromClass(pawn,cls,T,1,pawn);gs:FinishSpawningActor(a,T)end)
 if not ok or not valid(a)then log('SKILL camera spawn failed '..tostring(why));return end
 pcall(function()local c=a:GetPropertyValue('CameraComponent');c:SetPropertyValue('bConstrainAspectRatio',false);c:SetPropertyValue('AspectRatio',16/9);c:SetPropertyValue('bOverrideAspectRatioAxisConstraint',true);c:SetPropertyValue('AspectRatioAxisConstraint',0);scam.c=c end)
 scam.a=a;scam.pawn=pawn:GetFullName();return a
end
local function camSample(rows,t)
 if t<=rows[1][1]then return rows[1]end
 if t>=rows[#rows][1]then return rows[#rows]end
 local lo=1;for i=1,#rows-1 do if rows[i][1]<=t and t<=rows[i+1][1]then lo=i;break end end
 local a,b=rows[lo],rows[lo+1];local u=(t-a[1])/math.max(1e-6,b[1]-a[1]);local r={}
 for k=1,8 do r[k]=a[k]+(b[k]-a[k])*u end;return r
end
local function camPlace(sk,rows,t)
 if not rows or not valid(scam.a)then return end
 -- v19 (16:59 test, lock-on active): the game's lock-on loop keeps re-setting the view target, so single frames showed the
 -- follow camera instead of the cut camera; the cut camera is re-asserted every tick until the skill blends back.
 if sk.pc and not sk.camBack then pcall(function()local vt=sk.pc:GetViewTarget();if not valid(vt)or vt:GetFullName()~=scam.a:GetFullName()then sk.pc:SetViewTargetWithBlend(scam.a,0,0,0,false)end end)end
 local o=sk.origin;local s=camSample(rows,t)
 local c,sn=math.cos(math.rad(o.yaw)),math.sin(math.rad(o.yaw))
 local w={X=o.X+s[2]*c-s[3]*sn,Y=o.Y+s[2]*sn+s[3]*c,Z=o.Z+s[4]}
 local l={X=o.X+s[5]*c-s[6]*sn,Y=o.Y+s[5]*sn+s[6]*c,Z=o.Z+s[7]}
 local dx,dy,dz=l.X-w.X,l.Y-w.Y,l.Z-w.Z;local hd=math.sqrt(dx*dx+dy*dy)
 local Y=hd>1 and math.deg(math.atan(dy,dx))or o.yaw;local P=math.deg(math.atan(dz,math.max(1,hd)))
 pcall(function()scam.a:K2_SetActorTransform({Translation=w,Rotation=quatPY(P,Y,0),Scale3D={X=1,Y=1,Z=1}},false,{},true)end)
 if valid(scam.c)then pcall(function()scam.c:SetFieldOfView(math.max(5,math.min(120,s[8])))end)end
end
local function skillStart(pc,pawn,name)
 local def=SKILLS[name];if not def then return end
 if not(entryKey and def.forms[entryKey])then return end
 local now=os.clock();if now-(def.lastAt or -99)<def.cd then return end
 local t=heavyTarget(pawn);if not valid(t)then log('SKILL '..name..' no target');return end
 local P=pawn:K2_GetActorLocation();local q=t:K2_GetActorLocation();local dx,dy=q.X-P.X,q.Y-P.Y
 local yaw=math.deg(math.atan(dy,dx))
 pcall(function()pawn:K2_SetActorRotation({Pitch=0,Yaw=yaw,Roll=0},true)end)
 local hh=88;pcall(function()hh=tonumber(prop(prop(pawn,'CapsuleComponent'),'CapsuleHalfHeight'))or 88 end)
 skill={def=def,name=name,phase='SD',t0=now,pt=now,lastT=now,target=t,hh=hh,pc=pc,origin={X=P.X,Y=P.Y,Z=P.Z-hh,yaw=yaw},hits={}}
 def.lastAt=now
 if def.cam then local ok,rows=pcall(require,def.cam);if ok and type(rows)=='table'then skill.cam=rows else log('SKILL camera data missing '..tostring(rows))end end
 if skill.cam and skillCamera(pawn)then camPlace(skill,skill.cam.SD,0);pcall(function()pc:SetViewTargetWithBlend(scam.a,.15,0,0,false)end)end
 st.seq=nil;st.rush=nil;st.queued=0;st.clip=nil;st.pin=nil;sza.rush=nil;sza.hold=nil;sza.stance=nil
 -- Claude 2026-11-15 job 1520 (audit #9): require('goku_voice') removed - that module lives only in GokuVisualPreview (other Lua state), so the call always
 --  failed silently. No cross-state bridge carries voice categories (taunt_request.txt only weak/strong/victory, one slot, 1 s poll);
 --  the VisualPreview montage watcher keeps voicing the montages it sees.
 log('SKILL '..name..' start');return true
end
local function skillEnd(pc,pawn,why)
 if not skill then return end
 if valid(scam.a)and not skill.camBack then pcall(function()pc:SetViewTargetWithBlend(pawn,.35,0,0,false)end)end
 log('SKILL '..skill.name..' end '..tostring(why));skill=nil;st.pin=nil;st.clip=nil
end
local function skillSfx(s,pawn,phase,t)
 local list=s.def.sfx and s.def.sfx[phase];if not list then return end
 s.sfxDone=s.sfxDone or{}
 for i,e in ipairs(list)do local k=phase..i;if not s.sfxDone[k]and t>=e.t then s.sfxDone[k]=true;sfx(e.id,pawn,1)end end
end
local function skillTick(pc,pawn)
 local s=skill;if not s then return end
 local def=s.def;local now=os.clock();local t=now-s.pt;local dt=math.min(.1,now-s.lastT);s.lastT=now
 pcall(skillSfx,s,pawn,s.phase,t)
 if not valid(pawn)then skillEnd(pc,pawn,'pawn');return end
 local tgt=valid(s.target)and s.target or nil
 local okP,P=pcall(function()return pawn:K2_GetActorLocation()end);if not okP then skillEnd(pc,pawn,'loc');return end
 local F;pcall(function()F=pawn:GetActorForwardVector()end);F=F or{X=1,Y=0,Z=0}
 local function face(q)local dx,dy=q.X-P.X,q.Y-P.Y;if dx*dx+dy*dy>1 then pcall(function()pawn:K2_SetActorRotation({Pitch=0,Yaw=math.deg(math.atan(dy,dx)),Roll=0},true)end)end end
 local function hold(dist)
  if not tgt or s.launched then return end
  pcall(function()tgt:K2_SetActorLocation({X=P.X+F.X*dist,Y=P.Y+F.Y*dist,Z=P.Z},false,{},true)end)
  pcall(function()local cm=prop(tgt,'CharacterMovement');if valid(cm)then cm:SetPropertyValue('Velocity',{X=0,Y=0,Z=0})end end)
 end
 pcall(function()local cm0=prop(pawn,'CharacterMovement');if valid(cm0)then cm0:SetPropertyValue('Velocity',{X=0,Y=0,Z=0})end end)
 if s.phase=='SD'or s.phase=='HT'then s.origin.X,s.origin.Y,s.origin.Z=P.X,P.Y,P.Z-(s.hh or 88)end
 if s.phase=='SD'then
  if tgt then
   local okq,q=pcall(function()return tgt:K2_GetActorLocation()end)
   if okq then
    face(q);local dx,dy,dz=q.X-P.X,q.Y-P.Y,q.Z-P.Z;local l=math.sqrt(dx*dx+dy*dy)
    if l>170 then local step=math.min(l-170,4500*dt);pcall(function()pawn:K2_SetActorLocation({X=P.X+dx/l*step,Y=P.Y+dy/l*step,Z=P.Z+dz*(step/l)},false,{},true)end)end
   end
  end
  camPlace(s,s.cam and s.cam.SD,t)
  if t>=def.SD.d then s.phase='HT';s.pt=now;s.clipKey=nil end
  return def.SD
 elseif s.phase=='HT'then
  camPlace(s,s.cam and s.cam.SD,def.SD.d+t)
  if not s.checked and t>=.35 then
   s.checked=true;local hit=false
   if tgt then local okq,q=pcall(function()return tgt:K2_GetActorLocation()end);if okq then local dx,dy=q.X-P.X,q.Y-P.Y;local l=math.sqrt(dx*dx+dy*dy);hit=l<=300 and(dx*F.X+dy*F.Y)/math.max(1,l)>.3 end end
   if hit then
    s.phase='HD';s.pt=now;local yaw=s.origin.yaw;pcall(function()yaw=pawn:K2_GetActorRotation().Yaw end);s.origin={X=P.X,Y=P.Y,Z=P.Z-(s.hh or 88),yaw=yaw}
    pcall(heavyHit,pc,pawn,1,tgt,0,'SKILL');log('SKILL hit');return def.HD
   else s.phase='OT';s.pt=now;log('SKILL miss');return def.OT end
  end
  return def.HT
 elseif s.phase=='HD'then
  hold(def.hold)
  camPlace(s,s.cam and s.cam.ADM,t)
  for i,h in ipairs(def.hits)do
   if not s.hits[i]and t>=h.t then s.hits[i]=true;if i==#def.hits then s.launched=true end;pcall(heavyHit,pc,pawn,h.mult,tgt,h.push,i==#def.hits and'SKILL finish'or'SKILL')end
  end
  if t>=def.HD.d then s.phase='HI';s.pt=now end
  return def.HD
 elseif s.phase=='HI'then
  camPlace(s,s.cam and s.cam.ADM,def.HD.d+t)
  if t>=.3 and not s.camBack then s.camBack=true;pcall(function()pc:SetViewTargetWithBlend(pawn,.5,0,0,false)end)end
  if t>=def.HI.d then skillEnd(pc,pawn,'done');return end
  return def.HI
 elseif s.phase=='OT'then
  if t>=.1 and not s.camBack then s.camBack=true;pcall(function()pc:SetViewTargetWithBlend(pawn,.4,0,0,false)end)end
  if t>=def.OT.d then skillEnd(pc,pawn,'miss');return end
  return def.OT
 end
end
local skillKeys={H={KeyName=FName('H')}}
local skillWas={}
local function skillInput(pc,pawn)
 if skill then return end
 local kb=false;pcall(function()kb=pc:IsInputKeyDown(skillKeys.H)==true end)
 local e1=kb and not skillWas.H;skillWas.H=kb
 local rt=padKey(pc,'RT')
 local y=padKey(pc,'Y');local e2=rt and y and not skillWas.Y;skillWas.Y=y
 if e1 or e2 then
  if prop(pc,'bShowMouseCursor')==true then return end
  local def=nil;for n,d in pairs(SKILLS)do if entryKey and d.forms[entryKey]then def=n end end
  if def then skillStart(pc,pawn,def)elseif e1 or e2 then if os.clock()-(skillWas.noteAt or -99)>5 then skillWas.noteAt=os.clock();log('SKILL none for '..tostring(entryKey))end end
 end
end
-- Claude 2026-11-04 v10: one-time log of the game's own input bindings (does 9 Days map the pad to melee / ki / dash?)
local probedInput=false
local function inputProbe()
 if probedInput then return end;probedInput=true
 local S=StaticFindObject('/Script/Engine.Default__InputSettings');if not valid(S)then log('INPUT no InputSettings');return end
 local rows={}
 for _,prop0 in ipairs({'ActionMappings','AxisMappings'})do
  pcall(function()
   S[prop0]:ForEach(function(_,e)
    local v=e:get();local n,k='?','?'
    pcall(function()n=(prop0=='ActionMappings'and v.ActionName or v.AxisName):ToString()end)
    pcall(function()k=v.Key.KeyName:ToString()end)
    rows[#rows+1]=n..'='..k
   end)
  end)
 end
 log('INPUT '..#rows..' bindings: '..table.concat(rows,' '))
end
local lastError,retryAt=nil,0
local function tick()
 if os.clock()<retryAt then return end
 if not probedInput then pcall(inputProbe)end
 local dtK=os.clock()-(kiCharge.at or 0);kiCharge.at=os.clock();if dtK>.2 then dtK=.032 end
 local k=read()
 pcall(padRemap,k.on==true)
 local pc=require('UEHelpers').GetPlayerController();if not valid(pc)then cleanup(true);return end
 if not k.on then local p0=pc:K2_GetPawn();if valid(p0)then local h0=heavyInput(pc,p0);pcall(szHoldTick,pc,p0);pcall(probeTick,p0);pcall(camTick);if h0=='rushskill'then pcall(camPunch,p0,14,2.3,70)elseif h0=='release'or h0=='vanish'or h0=='throw'or h0=='perceptionHit'then pcall(camPunch,p0,8)end end;if st.actor then cleanup(false)end;return end
 local pawn=pc:K2_GetPawn();if not valid(pawn)then if st.actor then cleanup(false)end;return end
 local heavyNow=heavyInput(pc,pawn);pcall(szHoldTick,pc,pawn);pcall(probeTick,pawn);pcall(camTick)
 if heavyNow=='release'then pcall(camPunch,pawn,6+2*(st.smashLv or 1))elseif heavyNow=='vanish'or heavyNow=='throw'or heavyNow=='perceptionHit'then pcall(camPunch,pawn,8)elseif heavyNow=='rushskill'then pcall(camPunch,pawn,14,2.3,70)end
 local source=prop(pawn,'Mesh');if not valid(source)then return end
 local model=prop(source,'SkeletalMesh');local path=valid(model)and model:GetFullName()or''
 local cine=prop(pc,'bCinematicMode')==true or Travel.cameraActive()
 entry=not cine and formEntry(path)or nil
 if not entry then if st.actor then cleanup(false)end;return end
 if not preload()then if st.actor then cleanup(false)end;return end
 if st.actor and(not valid(st.actor)or st.key~=source:GetFullName()..'|'..pawn:GetFullName()..'|'..entry.mesh..'|'..tostring(partId))then cleanup(false)end
 if not st.actor and not create(pawn,source)then return end
 pcall(mirrorFace)
 local inst=source:GetAnimInstance();local kind,m=nil,nil
 if valid(inst)then kind,m=montageKind(inst)end
 local now=os.clock()
 -- Claude 09:48 (user): the DBSZ fighting stance only in a fight; a normal stand always uses the game's own idle body.
 if m then st.fightUntil=now+10 end
 pcall(skillInput,pc,pawn)
 if skill then
  st.fightUntil=now+10;hideGame(false);st.seq=nil;st.rush=nil;st.queued=0;st.montage=m
  local okS,clip=pcall(skillTick,pc,pawn)
  if not okS then log('SKILL error '..tostring(clip));pcall(skillEnd,pc,pawn,'error')
  elseif clip then if st.clip~=clip then st.clip=nil;play(clip,false)end;return end
  return
 end
 local okK,kc=pcall(kiChargeTick,pc,pawn,dtK)
 if okK and kc and not heavyNow then
  st.fightUntil=now+10;hideGame(false);st.seq=nil;st.rush=nil;st.montage=m
  local C1,C2=SZACT.CHG[1],SZACT.CHG[2]
  if st.clip==C1 then if not(st.until_ and now<st.until_)then play(C2,true)end elseif st.clip~=C2 then st.clip=nil;play(C1,false)end
  return
 end
 if heavyNow=='charge'then
  st.fightUntil=now+10;hideGame(false);st.seq=nil;st.rush=nil;st.queued=0;st.montage=m
  local IN,CG=SMASH_IN,SMASH_CG
  if st.clip~=CG and not(st.clip==IN and st.until_ and now<st.until_)then if st.clip~=IN then st.clip=nil;play(IN,false)else st.clip=nil;if not play(CG,true)then play(IN,false)end end end
  return
 end
 local SZSEQ={release=smashSeq(st.smashLv,st.smashDir),vanish=SZACT.VASF,throw=SZACT.SZCE,perceptionHit=SZACT.SZCAMA,rushskill=RUSHSKILL}
 if heavyNow=='perception'then
  st.fightUntil=now+10;hideGame(false);st.clip=nil;st.queued=0;st.rush=nil;st.montage=m
  st.seq={SZACT.ASC[1],{c=SZACT.ASC[2].c,r=1,d=1.13},SZACT.ASC[4]};st.seqi=1
  if not play(st.seq[1],false)then st.seq={{c='A_STD_d001_GRD_A_LP',r=1,d=1.2}};play(st.seq[1],false)end
  return
 end
 if SZSEQ[heavyNow]then st.fightUntil=now+10;hideGame(false);st.clip=nil;st.queued=0;st.rush=nil;st.montage=m;st.seq=SZSEQ[heavyNow];st.seqi=1;play(st.seq[1],false);return end
 -- Claude 21:40 (user video: Galick Gun / Final Flash not shown): a single-node game body = our beam / skill pose -> game body
 local single=false;pcall(function()single=source:GetAnimationMode()==1 end)
 if single and kind~='hit'then kind='own'end
 local rush=(kind=='melee'or kind=='heavy')or(st.seq~=nil and m~=nil)
 rootMotion(not rush)
 if rush then
  local cm0=prop(pawn,'CharacterMovement');local v0=valid(cm0)and prop(cm0,'Velocity')
  -- Claude 2026-11-04 v10 (user 09:31 video 09-20-59: 'vurus atarken hala ileri atiliyor'): the 450 cap still let the game's melee
  -- lunge carry the pawn forward. In a DBSZ rush the fighter stays where the chain began: horizontal speed 0, position held within
  -- 35 units of the chain start (our own vanish / rush-attack teleports and the SZ dash attack DS1 move it on purpose).
  local dash=st.seq~=nil and st.seq==SZACT.DS1
  if v0 and not dash then pcall(function()cm0:SetPropertyValue('Velocity',{X=0,Y=0,Z=v0.Z})end)end
  if not dash and not sza.rush then
   local okP,P=pcall(function()return pawn:K2_GetActorLocation()end)
   if okP and P then
    if not st.pin then st.pin={X=P.X,Y=P.Y}
    else
     local dx,dy=P.X-st.pin.X,P.Y-st.pin.Y;local l=math.sqrt(dx*dx+dy*dy)
     if l>35 then local k3=35/l;pcall(function()pawn:K2_SetActorLocation({X=st.pin.X+dx*k3,Y=st.pin.Y+dy*k3,Z=P.Z},false,{},false)end)end
    end
   end
  end
 else st.pin=nil
 end
 if kind=='own'then hideGame(true);st.clip=nil;st.seq=nil;st.rush=nil;return end
 -- Claude 17:35 (log: ALS Block_Flying): the game's block -> DBSZ guard loop while it lasts
 if kind=='guard'then hideGame(false);st.montage=m;st.until_=nil;play('A_STD_d001_GRD_A_LP',true);return end
 local pos=-1;if m then pcall(function()pos=inst:Montage_GetPosition(m)end)end
 local restarted=m and same(m,st.montage)and st.mpos and pos+.05<st.mpos
 if m then st.mpos=pos end
 if m and(restarted or not same(m,st.montage))then
  st.montage=m;hideGame(false)
  if kind=='hit'then st.clip=nil;st.seq=nil;st.rush=nil;st.queued=0;play(HITS[math.random(#HITS)],false)
  elseif kind=='heavy'then st.clip=nil;st.queued=0;st.rush=nil;st.seq={HEAVY[1],HEAVY[2],HEAVY[3]};st.seqi=1;play(st.seq[1],false)
  else
   -- Claude 17:32 (user 'dbsz deki gibi dengeli degil, asiri hizli ve isinlanir gibi'): the game fires melee_basic every ~0.25 s;
   -- one DBSZ rush step = its hit + recovery (HT then OT, ~0.5 s) and later hits wait in a 1-deep queue instead of restarting.
   local vv=pawn:GetVelocity();local sp=math.sqrt(vv.X*vv.X+vv.Y*vv.Y)
   if st.seq then st.queued=math.min(1,(st.queued or 0)+1)
   elseif sp>1500 and now-(st.dashAtkAt or -10)>1.5 then
    -- SZ dash attack (DS1 lift strike) when the chain starts out of a dash
    st.dashAtkAt=now;st.clip=nil;st.seq=SZACT.DS1;st.seqi=1;st.rush=nil;st.combo=0;st.comboAt=now;play(st.seq[1],false)
   else st.combo=(now-st.comboAt<1.5)and(st.combo%#COMBO+1)or 1;st.comboAt=now;st.clip=nil;st.seq=rushSeq(st.combo);st.rush=true;st.seqi=1;play(st.seq[1],false)end
  end
  return
 end
 if st.seq and st.until_ and now>=st.until_ then
  st.seqi=st.seqi+1
  -- SZ cancel window: a queued press skips the recovery (OT) of a rush step and starts the next step
  if st.rush and st.seqi==3 and(st.queued or 0)>0 then st.seqi=#st.seq+1 end
  if st.seqi>#st.seq then
   st.seq=nil;st.rush=nil
   if(st.queued or 0)>0 and st.combo>0 then st.queued=st.queued-1;st.combo=st.combo%#COMBO+1;st.comboAt=now;st.seq=rushSeq(st.combo);st.rush=true;st.seqi=1 end
  end
  if st.seq then st.clip=nil;play(st.seq[st.seqi],false);return end
 end
 if not m then st.montage=nil end
 local v=pawn:GetVelocity();local speed=math.sqrt(v.X*v.X+v.Y*v.Y)
 local still=speed<=150 and math.abs(v.Z)<=150
 if still and not(st.until_ and now<st.until_)and now>=(st.fightUntil or 0)then hideGame(true);st.clip=nil;return end
 hideGame(false)
 if st.until_ and now<st.until_ then return end
 st.until_=nil
 local cm=prop(pawn,'CharacterMovement');local mode=cm and prop(cm,'MovementMode')
 local falling=false;if cm then pcall(function()falling=cm:IsFalling()end)end
 local flying=mode==5 or(valid(model)and model:GetFullName():find('_Flight',1,true)~=nil)
 if flying then
  if speed>2200 then play(CLIP.dash,true)elseif speed>150 or math.abs(v.Z)>150 then play(CLIP.move,true)else play(CLIP.idleF,true)end
 elseif falling then
  st.air=true;if v.Z>0 then play(CLIP.up,true)else play(CLIP.down,true)end
 else
  if st.air then st.air=false;st.clip=nil;if play(CLIP.land,false)then return end end
  if speed>150 then play(CLIP.move,true)else play(CLIP.idleG,true)end
 end
end
local started=false
function M.start(_,logf)
 if started then return end;started=true;M.log=logf
 Travel.listen(function()cleanup(true)end)
 Travel.loop(32,function()
  local ok,e=pcall(tick)
  if not ok then cleanup(false);retryAt=os.clock()+3;if lastError~=tostring(e)then lastError=tostring(e);log('safe exit '..lastError)end end
 end)
 log('ready')
end
return M
