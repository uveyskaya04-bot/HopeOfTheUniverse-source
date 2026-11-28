-- Native wings retain their own skeleton, hair shader, wind and animation blueprint.
-- White replaces painted diffuse color while retaining native feather alpha and animation.
-- Claude 2026-11-22 job 2390 WING_FORM (user 21:10 'beyaz kanadin yanina forma gore kanadi ekle (kanat form ile ayni rengi alacak); ayarlarimiza
--  da kanadin boyutunu degistirebilecegimiz ayar ekle'): the native wing selection of the stash / costume menu (StashMenu_C: BLACK / GOLD / BROWN /
--  PURPLE / REMOVE + our BEYAZ KANAT) gets a second button of the same widget class (WBP_WhiteWing) right of BEYAZ KANAT, label FORMA GORE
--  (EN BY FORM), its background tinted in the colour you would get. Selection = SaveBuffer WINGS 'FORM' (one wing slot: WHITE / FORM / the
--  native colours exclude each other exactly like before). FORMA GORE = the same white feather wings with the current form's aura colour on
--  the dynamic material's own colour parameters (goku_wings_form.params; colour table goku_charge_tint / F4 aura), repainted live on a form or
--  hero change. KANAT BOYUTU (Mods/GokuVisualPreview/wing_size.txt, AYARLAR > GORSEL) scales both of our wings live (RelativeScale3D x k, the
--  wing grows from its back attachment; the game's own scale is kept as the base). The WING component is marked in goku_own_parts (job 2250)
--  so the native-part hider never hides it. M.tick(logger,state) gets main.lua's state (form); without it the wings stay white.
--  Optional: Mods/GokuVisualPreview/wing_button_offset.txt 'x=0 y=0' moves the FORMA GORE button (pixels). Undo: restore.json of job 2390.
-- Claude 2026-11-23 job 2396 WING_HEIGHT (user 01:47): KANAT KONUMU -500 .. 1000 cm; KANAT YUKSEKLIGI (wing_height.txt, up = actor up in the
--  probed parent frame, measured with the back direction), x KANAT BOYUTU.
-- Claude 2026-11-23 job 2395 WING_PROBE (user 01:08 'kanat boyutu ve konumu ayarlari hicbiri calismadi'; log 'world transform R nil'): the
--  anchor / back direction come from a 3-nudge probe of the relative location (world location only), see measure().
-- Claude 2026-11-23 job 2394 WING_OFFSET (user 00:17): the fixed 10 cm push is gone; AYARLAR > GORSEL > KANAT KONUMU (cm, -50..100, default 0,
--  minus = forward into the back, plus = away from it, x KANAT BOYUTU) in Mods/GokuVisualPreview/wing_offset.txt, read every 1 s.
-- Claude 2026-11-23 job 2393 WING_ANCHOR_SELF: the anchor / back direction are read from the WING component itself (2391 needed the attach
--  parent, which this UE4SS build did not return: 'no attach parent' in game, wings stayed at the hips).
-- Claude 2026-11-22 job 2391 WING_ANCHOR (user 23:35): KANAT BOYUTU keeps the wing roots at the back at every size (no more wings at the
--  hips at x0.5) and both wings sit 10 cm further back (Mods/GokuVisualPreview/wing_tune.txt 'back=10', cm, x size). Undo: restore.json of 2391.
local M={}
local UEHelpers=require('UEHelpers')
local function valid(o)return o and o:IsValid()end
local function prop(o,k)if not valid(o)then return end;local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function full(o)return valid(o)and o:GetFullName()or''end
local function text(v)if type(v)=='string'then return v end;local ok,s=pcall(function()return v:ToString()end);return ok and s or''end
local log=function(s)print('[GokuWings] '..tostring(s)..'\n')end
local cache,selectors,white={},{},{}
local nextMenu=0
local pendingWhite=false
local Form do local ok,m=pcall(require,'goku_wings_form');if ok and type(m)=='table'then Form=m end end -- job 2390
local OwnParts do local ok,m=pcall(require,'goku_own_parts');if ok and type(m)=='table'then OwnParts=m end end -- job 2390: WING never hidden
local W={size=1,sizeAt=-1e9,lang='tr',langAt=-1e9,dx=0,dy=0,tuneAt=-1e9,rgb=nil,form=nil,logs=0,scales={}} -- job 2390 (numbers / strings only)
local function readFile(p)local ok,f=pcall(io.open,p,'r');if not ok or not f then return nil end;local s=f:read('a');f:close();return s end
local function L(s)if W.logs<40 then W.logs=W.logs+1;pcall(log,'WING_FORM '..s)end end
local function settings()
 if not Form then return end
 local now=os.clock()
 if now-W.sizeAt>=1 or now<W.sizeAt then W.sizeAt=now;local k=Form.parseSize(readFile(Form.SIZE_FILE));if k~=W.size then L('KANAT BOYUTU x'..k);W.size=k end end
 if now-W.langAt>=2 or now<W.langAt then W.langAt=now;W.lang=Form.parseLang(readFile(Form.LANG_FILE))end
 if now-W.tuneAt>=5 or now<W.tuneAt then W.tuneAt=now;W.dx,W.dy=Form.parseOffset(readFile(Form.TUNE_FILE))
  end
  if Form.offsetOf and(now-(W.offAt or -1e9)>=1 or now<(W.offAt or 0))then W.offAt=now;local b=Form.offsetOf(readFile(Form.OFFSET_FILE),readFile(Form.TUNE2_FILE));if b~=W.back then L('KANAT KONUMU '..b..' cm');W.back=b end
   if Form.heightOf then local h=Form.heightOf(readFile(Form.HEIGHT_FILE));if h~=W.up then L('KANAT YUKSEKLIGI '..h..' cm');W.up=h end end end -- job 2394 / 2396 (every 1 s)
end
local function clearMaterials(component,count)
 for i=0,math.max(count or 0,component:GetNumMaterials())-1 do component:SetMaterial(i,nil)end
end
local function load(path,class)
 local v=cache[path];if valid(v)then return v end
 v=StaticFindObject(path)
 if not valid(v)then
  local registry=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers')
  local package,n=path:match('^(.*)%.([^%.]+)$');local folder=package:match('^(.*)/[^/]+$')
  v=registry:GetAsset({ObjectPath=FName(path),PackageName=FName(package),PackagePath=FName(folder),AssetName=FName(n),AssetClass=FName(class)})
 end
 assert(valid(v),'Missing wing asset: '..path);cache[path]=v;return v
end
-- job 2390: label + colour of the FORMA GORE button (WBP_WhiteWing: WhiteWingButton > WhiteWingLabel)
local function formButton(row,rgb)
 local w=row.form;if not valid(w)then return end
 local lab=Form and Form.label(W.lang)or'FORMA GORE'
 if row.label~=lab then
  local t=prop(w,'WhiteWingLabel');local b=prop(w,'WhiteWingButton')
  if not valid(t)and valid(b)then pcall(function()t=b:GetChildAt(0)end)end
  if valid(t)and pcall(function()t:SetText(FText(lab))end)then row.label=lab else row.label=lab;L('label not set (no TextBlock)')end
 end
 local key=Form and Form.key(rgb)or'white'
 if row.color~=key then row.color=key
  local b=prop(w,'WhiteWingButton')
  if valid(b)and Form then pcall(function()b:SetBackgroundColor(Form.buttonColor(rgb))end)end
 end
end
local function addFormSelector(menu,row,parent,cls,factory,base,whiteSlot)
 local widget=factory:Create(menu,cls,menu:GetOwningPlayer());if not valid(widget)then L('FORMA GORE selector creation failed');return end
 local slot=parent:AddChild(widget);if not valid(slot)then L('FORMA GORE selector slot missing');return end
 local size=base:GetSize();local p=whiteSlot:GetPosition()
 slot:SetAnchors({Minimum={X=0,Y=.5},Maximum={X=0,Y=.5}})
 slot:SetPosition({X=p.X+size.X+8+W.dx,Y=p.Y+W.dy});slot:SetSize({X=size.X,Y=size.Y});slot:SetZOrder(1)
 row.form=widget;row.label=nil;row.color=nil;pcall(formButton,row,W.rgb) -- label + tint at once (no 'BEYAZ KANAT' text on it for a frame)
 L(string.format('FORMA GORE added right of BEYAZ KANAT (x=%.0f y=%.0f w=%.0f h=%.0f)',p.X+size.X+8+W.dx,p.Y+W.dy,size.X,size.Y))
end
local function addSelector(menu)
 local key=full(menu);local old=selectors[key]
 if old and valid(old.widget)and valid(old.menu)then return end
 local brown=prop(menu,'BROWNWINGS');local remove=prop(menu,'REMOVEWING');if not valid(brown)or not valid(remove)then return end
 local parent=brown:GetParent();if not valid(parent)then return end
 local cls=load('/Game/GokuAccessories/UI/WBP_WhiteWing.WBP_WhiteWing_C','BlueprintGeneratedClass')
 local factory=StaticFindObject('/Script/UMG.Default__WidgetBlueprintLibrary')
 local widget=factory:Create(menu,cls,menu:GetOwningPlayer());assert(valid(widget),'White wing selector creation failed')
 local slot=parent:AddChild(widget);assert(valid(slot),'White wing selector slot missing')
 local base=prop(brown,'Slot');local last=prop(remove,'Slot')
 local size=base:GetSize();local p=last:GetPosition()
 slot:SetAnchors({Minimum={X=0,Y=.5},Maximum={X=0,Y=.5}})
 slot:SetPosition({X=p.X,Y=p.Y-size.Y-8});slot:SetSize({X=size.X,Y=size.Y});slot:SetZOrder(1)
 local row={widget=widget,menu=menu};selectors[key]=row;log('BEYAZ KANAT added to native wing selection')
 if Form then local ok,e=pcall(addFormSelector,menu,row,parent,cls,factory,base,slot);if not ok then L('FORMA GORE selector: '..tostring(e))end end -- job 2390
end
local function pollSelectors(owner,actor)
 for key,row in pairs(selectors)do
  if valid(row.widget)then
   if prop(row.widget,'WhiteRequested')==true then row.widget:SetPropertyValue('WhiteRequested',false);pendingWhite='WHITE'end
   if row.form and valid(row.form)then -- job 2390
    if prop(row.form,'WhiteRequested')==true then row.form:SetPropertyValue('WhiteRequested',false);pendingWhite='FORM'end
    pcall(formButton,row,W.rgb)
   end
  else selectors[key]=nil end
 end
 if os.clock()<nextMenu then return end;nextMenu=os.clock()+.5
 local pc;pcall(function()pc=owner:GetController()end)
 if not valid(pc)and valid(actor)then pcall(function()pc=actor:GetController()end)end
 if not valid(pc)or prop(pc,'bShowMouseCursor')~=true then return end
 for _,menu in ipairs(FindAllOf('StashMenu_C')or{})do if valid(menu)and not full(menu):find('Default__',1,true)then addSelector(menu)end end
end
-- job 2390: write one parameter set (white or form colour) on every material of a wing
local function paint(materials,rgb)
 local P=Form and Form.params(rgb)or nil
 for _,d in ipairs(materials or{})do if valid(d)then
  if P then
   for _,n in ipairs(Form.VECTORS)do local c=P[n];d:SetVectorParameterValue(FName(n),{R=c.R,G=c.G,B=c.B,A=c.A})end
   d:SetScalarParameterValue(FName('Brightness'),P.Brightness)
  else
   d:SetVectorParameterValue(FName('RootColor'),{R=.88,G=.9,B=.94,A=1})
   d:SetVectorParameterValue(FName('2ndUVRootColor'),{R=.88,G=.9,B=.94,A=1})
   d:SetVectorParameterValue(FName('2ndUVTipColor'),{R=1,G=1,B=1,A=1})
   d:SetVectorParameterValue(FName('TipColor'),{R=.95,G=.98,B=1.0,A=1})
   d:SetScalarParameterValue(FName('Brightness'),1.12)
  end
 end end
end
-- job 2390: KANAT BOYUTU on one of our wings (k = 1 -> the game's own scale)
-- job 2391 WING_ANCHOR (user 23:35): the size grows / shrinks around the wing ROOTS (anchor = the wing skeleton's root-child bones, read once
--  in component space), not around the component origin (x0.5 sat at the hips); + BACK cm (job 2394: KANAT KONUMU wing_offset.txt, default 0) behind the
--  back, x k, so the feathers do not cut into the shoulders. Back direction = the character's back (actor -forward while it stands upright)
--  in the attach parent's (spine socket) space, measured once. One WING_PLACE log line per component.
local function vec(v)local o={};if v==nil or not pcall(function()o.X=tonumber(v.X);o.Y=tonumber(v.Y);o.Z=tonumber(v.Z)end)or not(o.X and o.Y and o.Z)then return nil end;return o end
local function rotr(v)local o={};if v==nil or not pcall(function()o.Pitch=tonumber(v.Pitch);o.Yaw=tonumber(v.Yaw);o.Roll=tonumber(v.Roll)end)or not(o.Pitch and o.Yaw and o.Roll)then return nil end;return o end
local function fstr(v)local s;pcall(function()s=type(v)=='string'and v or v:ToString()end);return s end
-- job 2393 WING_ANCHOR_SELF: no attach parent needed (2391 logged 'no attach parent' in game): the wing's own world transform + bones
-- job 2395 WING_PROBE: K2_GetComponentRotation returns nothing in this UE4SS (2394 log 'world transform R nil'); the parent map is probed
--  by nudging the relative location (K2_GetComponentLocation works), no world rotation / attach parent needed.
local function v3(v)return v and string.format('%.1f,%.1f,%.1f',v.X,v.Y,v.Z)or'-'end
local function wloc(c)local v;pcall(function()v=vec(c:K2_GetComponentLocation())end);return v end
-- relative location write, verified by reading the property back: K2_SetRelativeLocation (out param SweepHitResult) first; if that does
--  not land, the RelativeLocation property is written and SetRelativeScale3D (no out params) is called twice (a tiny change, then the real
--  scale) so the engine runs UpdateComponentToWorld with the new location. Returns the method that worked or nil.
local function near3(a,b)return a and b and math.abs(a.X-b.X)<1e-3 and math.abs(a.Y-b.Y)<1e-3 and math.abs(a.Z-b.Z)<1e-3 end
local function setRel(c,l,scale)
 local m=W.relMethod
 if m~='prop'then
  local ok=pcall(function()c:K2_SetRelativeLocation({X=l.X,Y=l.Y,Z=l.Z},false,{},true)end)
  if ok and near3(vec(prop(c,'RelativeLocation')),l)then W.relMethod='K2';return'K2'end
 end
 local s=scale or vec(prop(c,'RelativeScale3D'))
 pcall(function()c:SetPropertyValue('RelativeLocation',{X=l.X,Y=l.Y,Z=l.Z})end)
 if s then pcall(function()c:SetRelativeScale3D({X=s.X*1.0001,Y=s.Y*1.0001,Z=s.Z*1.0001})end);pcall(function()c:SetRelativeScale3D({X=s.X,Y=s.Y,Z=s.Z})end)end
 if near3(vec(prop(c,'RelativeLocation')),l)then W.relMethod='prop';return'prop+scale'end
end
local function probeOnce(c,cur,why)
 local O0=wloc(c);if not O0 then why[#why+1]='K2_GetComponentLocation nil';return nil end
 local l=cur.loc;local P={};local how
 for i,ax in ipairs({'X','Y','Z'})do
  local t={X=l.X,Y=l.Y,Z=l.Z};t[ax]=t[ax]+10;how=setRel(c,t,cur.scale);P[i]=wloc(c)
 end
 setRel(c,l,cur.scale) -- back to where it was
 local cols=Form.probeCols(O0,P[1],P[2],P[3],10)
 if not cols then why[#why+1]='probe: nudge did not move the wing ('..tostring(how)..')';return nil end
 return cols,O0,how
end
-- the probe runs off the game thread (LoopAsync): it is done twice and kept only when both agree (no frame update in between)
local function probe(c,cur,why)
 local a,O0,how=probeOnce(c,cur,why);if not a then return nil end
 local b,O1=probeOnce(c,cur,why);if not b then return nil end
 for i=1,3 do if math.abs(a[i].X-b[i].X)>.02 or math.abs(a[i].Y-b[i].Y)>.02 or math.abs(a[i].Z-b[i].Z)>.02 then why[#why+1]='probe: moved during the probe, retry';return nil end end
 if math.abs(O0.X-O1.X)>.05 or math.abs(O0.Y-O1.Y)>.05 or math.abs(O0.Z-O1.Z)>.05 then why[#why+1]='probe: moved during the probe, retry';return nil end
 return a,O0,how
end
local function measure(c,rec,cur)
 local now=os.clock();if rec.mAt and now-rec.mAt<2 and now>=rec.mAt then return end;rec.mAt=now;rec.tries=(rec.tries or 0)+1
 local why={}
 local cols,O0,how=probe(c,cur,why)
 if cols and not rec.ax then
  local n=0;local okN,eN=pcall(function()n=tonumber(c:GetNumBones())or 0 end);if not okN then why[#why+1]='GetNumBones '..tostring(eN)end
  local names,parents={},{}
  for i=0,math.min(n,256)-1 do local nm;pcall(function()nm=fstr(c:GetBoneName(i))end);names[i]=nm end
  for i=1,math.min(n,256)-1 do local nm=names[i];if nm then pcall(function()parents[nm]=fstr(c:GetParentBone(FName(nm)))end)end end
  local bones=Form.anchorBones(names,parents);local worlds={}
  for _,b in ipairs(bones)do local w;local okW,eW=pcall(function()w=vec(c:GetSocketLocation(FName(b)))end);if w then worlds[#worlds+1]=w else why[#why+1]='GetSocketLocation '..b..' '..tostring(eW)end end
  local W;if #worlds>0 then W={X=0,Y=0,Z=0};for _,w in ipairs(worlds)do W.X=W.X+w.X/#worlds;W.Y=W.Y+w.Y/#worlds;W.Z=W.Z+w.Z/#worlds end end
  local first={};for i=0,math.min(n,6)-1 do first[#first+1]=tostring(names[i])end
  if W then rec.ax=Form.anchorFromProbe(W,O0,cols,cur.rot,cur.scale);rec.bones=table.concat(bones,'+')..' ('..n..' bones: '..table.concat(first,',')..')'end
  if not rec.ax then why[#why+1]='no wing root bones ('..n..' bones: '..table.concat(first,',')..')' -- fallback: the character's upper spine socket
   local owner,mesh;pcall(function()owner=c:GetOwner()end);if valid(owner)then mesh=prop(owner,'Mesh')end
   if valid(mesh)and not rec.ws then for _,sn in ipairs({'spine_03','spine_02','spine_04','Spine2','Spine1'})do local w
    pcall(function()if mesh:DoesSocketExist(FName(sn))then w=vec(mesh:GetSocketLocation(FName(sn)))end end)
    if w then rec.ax=Form.anchorFromProbe(w,O0,cols,cur.rot,cur.scale);rec.bones='owner Mesh socket '..sn;break end
   end end
  end
 end
 if cols and not rec.bp then
  local owner;pcall(function()owner=c:GetOwner()end)
  local f,u;if valid(owner)then pcall(function()f=vec(owner:GetActorForwardVector())end);pcall(function()u=vec(owner:GetActorUpVector())end)end
  if f and u and math.abs(f.Z)<.3 and u.Z>.9 then -- upright: the actor's -forward is the back of the body
   local h=math.sqrt(f.X*f.X+f.Y*f.Y);if h>1e-3 then rec.bp=Form.solve3(cols,{X=-f.X/h,Y=-f.Y/h,Z=0})end
   rec.bu=Form.solve3(cols,{X=0,Y=0,Z=1}) -- job 2396: up (actor upright = world up) in the same probed parent frame
  else why[#why+1]='back: actor not upright / no owner'end
 end
 if(rec.ax and rec.bp)or rec.tries>=8 then rec.measured=true
  L(string.format('WING_PLACE %s method=probe(%s) loc0=%s rot0=%.1f,%.1f,%.1f scale0=%s world=%s anchor=%s via %s back=%s up=%s%s',
   tostring(full(c):match('[^%.]+$')),tostring(how),v3(rec.l0 or cur.loc),cur.rot.Pitch,cur.rot.Yaw,cur.rot.Roll,v3(rec.s0 or cur.scale),v3(O0),v3(rec.ax),tostring(rec.bones),v3(rec.bp),v3(rec.bu),
   #why>0 and(' | '..table.concat(why,'; '))or''))
 end
end
local function readCur(component)
 local loc=vec(prop(component,'RelativeLocation'));local scale=vec(prop(component,'RelativeScale3D'));local rot=rotr(prop(component,'RelativeRotation'))
 if loc and scale and rot then return{loc=loc,scale=scale,rot=rot}end
end
local function writeT(component,t)
 pcall(function()component:SetRelativeScale3D(t.scale)end)
 local how=setRel(component,t.loc,t.scale) -- job 2395: verified location write
 if not how and not W.relFailLogged then W.relFailLogged=true;L('WING_PLACE relative location could not be written (K2 + property both failed)')end
end
local function scaleWing(component,k,restore)
 if not Form then return end
 local key=full(component);if key==''then return end
 local cur=readCur(component);if not cur then return end
 local rec=W.scales[key]
 if restore then -- job 2391: native wings -> the game's own place and size
  local t=Form.restoreStep(rec);if t then writeT(component,t);rec.wl,rec.ws=t.loc,t.scale end;return
 end
 if not rec then rec={};W.scales[key]=rec end
 if not rec.measured then pcall(measure,component,rec,cur)end -- anchor / back read from the current pose (any size)
 local l0,s0=rec.l0,rec.s0
 local t,write;t,rec,write=Form.placeStep(rec,cur,k,W.back or Form.BACK,W.up or 0);W.scales[key]=rec -- job 2394: W.back = KANAT KONUMU cm
 if(l0 and rec.l0~=l0)or(s0 and rec.s0~=s0)then -- job 2395: the game re-set the wing (equip / menu): new base, placed again at once
  rec.rebase=(rec.rebase or 0)+1;local now=os.clock()
  if not rec.rbAt or now-rec.rbAt>10 or now<rec.rbAt then rec.rbAt=now;rec.rebase=1 end
  if rec.rebase==20 and not rec.rbLogged then rec.rbLogged=true;L('WING_PLACE the game re-sets this wing very often (20 x in 10 s): '..tostring(full(component):match('[^%.]+$')))end
 end
 if write then writeT(component,t)end
end
local function applyWhite(component,rgb)
 local mesh=load('/Game/Wings/Mesh/SK_Wings.SK_Wings','SkeletalMesh')
 local key=full(component);local old=white[key];local current=prop(component,'SkeletalMesh')
 if valid(current)and full(current:GetSkeleton())~=full(mesh:GetSkeleton())then return end
 local changed=full(current)~=full(mesh)
 local ckey=Form and Form.key(rgb)or'white'
 if changed then component:SetSkeletalMesh(mesh,true)end
 if not old or changed or not valid(old.material)then
  clearMaterials(component)
  local count=component:GetNumMaterials();local last;local materials={}
  local diffuse=load('/Game/GokuAccessories/T_WhiteWingDiffuse.T_WhiteWingDiffuse','Texture2D')
  for i=0,count-1 do
   local d=component:CreateDynamicMaterialInstance(i,nil,FName('None'));assert(valid(d),'White wing material creation failed')
   d:SetTextureParameterValue(FName('Diffuse'),diffuse)
   d:SetVectorParameterValue(FName('RootColor'),{R=.88,G=.9,B=.94,A=1})
   d:SetVectorParameterValue(FName('2ndUVRootColor'),{R=.88,G=.9,B=.94,A=1})
   d:SetVectorParameterValue(FName('2ndUVTipColor'),{R=1,G=1,B=1,A=1})
   d:SetVectorParameterValue(FName('TipColor'),{R=.95,G=.98,B=1.0,A=1})
   d:SetScalarParameterValue(FName('Brightness'),1.12)
   d:SetScalarParameterValue(FName('RandomValueVariation'),0)
   d:SetScalarParameterValue(FName('RandomHueVariation'),0)
   d:SetScalarParameterValue(FName('OcclusionAmtRootTip'),.2)
   d:SetScalarParameterValue(FName('Specular'),.4)
   d:SetScalarParameterValue(FName('Roughness'),.42);last=d;materials[#materials+1]=d
  end
  if rgb then paint(materials,rgb)end -- job 2390 FORMA GORE
  white[key]={component=component,material=last,count=count,materials=materials,ckey=ckey}
  if rgb then L('FORMA GORE wings: form colour '..ckey..' ('..tostring(W.form)..')')else log('Native white feather wings: neutral diffuse applied')end
 else
  for i,d in ipairs(old.materials or{})do
   if valid(d)and full(component:GetMaterial(i-1))~=full(d)then component:SetMaterial(i-1,d)end
  end
  if old.ckey~=ckey then old.ckey=ckey;paint(old.materials,rgb);L((rgb and'FORMA GORE colour '..ckey or'BEYAZ KANAT white')..' ('..tostring(W.form)..')')end -- job 2390: live repaint
 end
 if not component:IsVisible()then component:SetVisibility(true,false)end
 component:SetHiddenInGame(false,false)
 if OwnParts then pcall(OwnParts.mark,component)end -- job 2390
 scaleWing(component,W.size) -- job 2390 KANAT BOYUTU
end
function M.sync(active,owner,logger,st)
 if logger then log=logger end
 if not active or not valid(owner)then return end
 pcall(settings) -- job 2390
 do local form=type(st)=='table'and st.form or nil -- job 2390: form colour of the current hero / form
  if form~=W.form or W.rgbAt==nil or os.clock()-W.rgbAt>2 or os.clock()<W.rgbAt then
   W.form=form;W.rgbAt=os.clock();W.rgb=Form and Form.colorOf(form,Form.auraForms(),package.loaded['goku_shared_aura'])or nil
  end
 end
 pollSelectors(owner,active.actor)
 local buffer=prop(owner,'SaveBuffer');if not valid(buffer)then return end
 if pendingWhite then buffer:SetPropertyValue('WINGS',pendingWhite==true and'WHITE'or pendingWhite);pendingWhite=false end
 local selected=text(prop(buffer,'WINGS'))
 if selected~='WHITE'and selected~='FORM'then
  local native={BLACK='SK_WingsBLACK',GOLD='SK_WingsGOLD',BROWN='SK_WingsBROWN',PURPLE='SK_WingsPURPLE'}
  for key,row in pairs(white)do
   if valid(row.component)then
    scaleWing(row.component,1,true) -- job 2390 / 2391: native wings keep the game's own place and size
    local n=native[selected]
    if n then row.component:SetSkeletalMesh(load('/Game/Wings/Mesh/'..n..'.'..n,'SkeletalMesh'),true)end
    clearMaterials(row.component,row.count)
   end
   white[key]=nil
  end
  return
 end
 local rgb=selected=='FORM'and W.rgb or nil -- job 2390: FORM without a known colour = white
 local seen={};local actors={};local initialize={}
 for _,actor in ipairs({owner,active.actor})do
  if valid(actor)then
   local wing=prop(actor,'WING');local key=full(wing)
   if valid(wing)and not seen[key]then seen[key]=true;actors[#actors+1]={actor=actor,wing=wing};if not white[key]then initialize[#initialize+1]=actor end end
  end
 end
 -- Use the normal game's equip path first so opening/flight animation state is
 -- initialized just like a native color selection, then retain WHITE as selection.
 if #initialize>0 then
  buffer:SetPropertyValue('WINGS','GOLD')
  for _,actor in ipairs(initialize)do pcall(function()actor:WingsCheck()end)end
  buffer:SetPropertyValue('WINGS',selected)
 end
 for _,row in ipairs(actors)do applyWhite(row.wing,rgb)end
end
-- The existing guarded main timer also runs this before its native-menu early
-- return. Thus selection works while the game/menu pauses the Goku appearance.
function M.tick(logger,st)
 local controller=UEHelpers.GetPlayerController();if not valid(controller)then return end
 local pawn=prop(controller,'Pawn');if not valid(pawn)or pawn:IsActorBeingDestroyed()then return end
 local owner=prop(pawn,'PlayerReference');if not valid(owner)then owner=pawn end
 if owner:IsActorBeingDestroyed()then return end
 return M.sync({actor=pawn},owner,logger,st)
end
-- PageUp opens the ORIGINAL customization scroll rather than changing WINGS.
;(function(f)local okKB,KB=pcall(require,'goku_keybinds');if okKB then return KB.reg('customization',f)end;return RegisterKeyBind(0x21,f)end)(function()require('goku_travel_guard').queue(function() -- CLAUDE 2650 KEYBINDS (no file = PageUp)
 local ok,e=pcall(function()require('goku_customization').toggle(log)end)
 if not ok then log('CUSTOMIZATION '..tostring(e))end
end)end)
ExecuteWithDelay(5500,function()require('goku_travel_guard').queue(function()
 local ok,e=pcall(function()require('goku_customization').preload()end)
 if not ok then log('CUSTOMIZATION preload '..tostring(e))end
end)end)
local ok,Travel=pcall(require,'goku_travel_guard')
if ok then Travel.listen(function()cache={};selectors={};white={};nextMenu=0;W.rgbAt=nil end)end -- job 2390: W.scales keeps numbers only
return M
