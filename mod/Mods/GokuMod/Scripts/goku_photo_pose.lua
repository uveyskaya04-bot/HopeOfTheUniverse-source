-- Claude 2026-10-30 (user 21:48): photo-mode POZ panel. Target = KARAKTERIM (a render copy of the player, the real pawn is hidden
-- while posed) or any added photo character. Pose = the bone presets or a skill / transformation clip at ANIMASYON % of its length.
-- KAFA KAMERAYI TAKIP: the target's head turns to the camera every frame; switching it off leaves the head where it is.
local NPC=require('goku_photo_npcs')
local M={}
local function valid(o)if not o then return false end;local ok,r=pcall(function()return o:IsValid()end);return ok and r==true end
local Style=require('goku_photo_style') -- PHOTO_STYLE
local function text(v)if type(v)=='string'then return v end;local ok,s=pcall(function()return v:ToString()end);return ok and s or''end
local function num(v)return tonumber((text(v):gsub(',','.')))end
local K='/Game/GokuForms/Animations/Kamehameha/ALS/A_0000_40_S_BST_a001_ry1_'
local B='/Game/GokuBeamSpecials/Animations/ALS/'
local PH={{'1IN1','GIRIS'},{'2CG1','SARJ'},{'3HT1','ATES'},{'4LP1','ATES DONGU'},{'6OT2','BITIS'}}
local CLIPS={}
local function skill(title,prefix)for _,p in ipairs(PH)do local n=prefix..p[1];CLIPS[#CLIPS+1]={title=title..' - '..p[2],path=n..'.'..n:match('[^/]+$')}end end
skill('KAMEHAMEHA',K)
skill('FINAL FLASH',B..'A_0020_31_S_BST_a001_ry1_')
skill('FINAL FLASH (BLUE)',B..'A_0020_63_S_BST_a001_ry1_')
skill('GALICK GUN',B..'A_0020_60_S_BST_a001_ry1_')
skill('MOUTH BEAM',B..'A_0555_S_BST_a002_ry2_')
skill('GIGANTIC CANNON','/Game/GokuSkills30/Animations/ALS/A_0554_S_BST_a001_ry1_')
for _,c in ipairs({{'SSJ DONUSUM - GIRIS','/Game/GokuForms/Animations/ALS/A_0000_41_A_STD_g001_FMC1_1IN'},{'SSJ DONUSUM - PATLAMA','/Game/GokuForms/Animations/ALS/A_0000_41_A_STD_g001_FMC1_LPOT'}})do
 CLIPS[#CLIPS+1]={title=c[1],path=c[2]..'.'..c[2]:match('[^/]+$')}end
do local ok,list=pcall(require,'goku_photo_cp_poses');if ok and type(list)=='table'then for _,c in ipairs(list)do CLIPS[#CLIPS+1]=c end end end -- CP_POSES (user 31.10 20:11)
M.clips=CLIPS
local HEAD={'head','head1','b_head','cc_base_head'}
local function qmul(a,b)return{X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W,W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z}end
local function axis(v,deg)local h=math.rad(deg)/2;local s=math.sin(h);return{X=v.X*s,Y=v.Y*s,Z=v.Z*s,W=math.cos(h)}end
local function rot(q,v)local p=qmul(qmul(q,{X=v.X,Y=v.Y,Z=v.Z,W=0}),{X=-q.X,Y=-q.Y,Z=-q.Z,W=q.W});return{X=p.X,Y=p.Y,Z=p.Z}end
function M.new(o,log,ctx)
 local tree,root,font,npcs=ctx.tree,ctx.root,ctx.font,ctx.npcs
 local api={};local controls={};local buttons={};local serial=0;local y=0;local follow={}
 local dark={R=.018,G=.03,B=.05,A=.62};local accent={R=.35,G=.95,B=.55,A=1};local white={R=.95,G=.97,B=1,A=1} -- PHOTO_GLASS
 local function make(class,n)serial=serial+1;local w=StaticConstructObject(StaticFindObject('/Script/UMG.'..class),tree,FName('GokuPhotoPose_'..n..serial),0,0,false,false,nil);assert(valid(w),'Photo pose control unavailable');return w end
 local H=380
 local panel=make('CanvasPanel','Panel');local slot=root:AddChildToCanvas(panel);slot:SetPosition({X=ctx.x,Y=ctx.y});slot:SetSize({X=420,Y=H});slot:SetZOrder(40)
 panel:SetRenderTransformPivot({X=0,Y=0});panel:SetRenderScale({X=ctx.scale,Y=ctx.scale})
 local function put(w,x,yy,width,height)local s=panel:AddChildToCanvas(w);s:SetPosition({X=x,Y=yy});s:SetSize({X=width,Y=height});s:SetZOrder(2);return w end
 local function label(n,value,x,yy,w,h,size,color)
  local t=make('TextBlock',n);local f=t:GetPropertyValue('Font');f.FontObject=font.FontObject;f.TypefaceFontName=font.TypefaceFontName;f.Size=size or 14;t:SetFont(f);t:SetText(FText(value));t:SetColorAndOpacity({SpecifiedColor=color or white,ColorUseRule=0});return put(t,x,yy,w,h)
 end
 local function big(c)pcall(function()local f=c:GetPropertyValue('Font');f.Size=14;c:SetPropertyValue('Font',f)end)pcall(function()local s=c:GetPropertyValue('WidgetStyle');s.Font.Size=14;c:SetPropertyValue('WidgetStyle',s)end)end
 local bg=make('Border','Background');bg:SetBrushColor(dark);put(bg,0,0,420,H):GetPropertyValue('Slot'):SetZOrder(0)
 local line=make('Border','Accent');line:SetBrushColor(accent);put(line,0,0,420,3)
 local function heading(s)y=y+8;label('Heading',s,16,y,388,26,17,accent);y=y+30 end
 local function combo(n,items,width,x)local c=make('ComboBoxString',n);for _,s in ipairs(items)do c:AddOption(s)end;c:SetSelectedOption(items[1]or'');big(c);put(c,x or 16,y,width or 388,32);pcall(Style.combo,c);controls[n]=c;return c end
 local function input(n,value,width,x)local c=make('EditableTextBox',n);c:SetText(FText(value));big(c);put(c,x or 16,y,width or 388,32);pcall(Style.input,c);controls[n]=c;return c end
 local function button(n,title,fn,width,x)
  local b=make('Button',n);b:SetPropertyValue('IsFocusable',false);b:SetBackgroundColor({R=.08,G=.3,B=.18,A=1})
  local t=make('TextBlock','ButtonLabel');local f=t:GetPropertyValue('Font');f.FontObject=font.FontObject;f.Size=14;t:SetFont(f);t:SetText(FText(title));t:SetJustification(1);b:SetContent(t)
  put(b,x or 16,y,width or 388,32);buttons[#buttons+1]={button=b,action=fn,pressed=false,label=t};return b,t
 end
 heading('POZ')
 label('TargetHint','Kime: karakterim veya eklenen karakter',16,y,388,22,13);y=y+24
 combo('Target',{'KARAKTERIM'});y=y+40
 local poses={};for i,p in ipairs(NPC.presets)do poses[#poses+1]=p end;for _,c in ipairs(CLIPS)do poses[#poses+1]=c.title end
 combo('Pose',poses);y=y+40
 label('PctHint','ANIMASYON % (skill pozlari: 0 = basi, 100 = sonu)',16,y,388,22,13);y=y+24
 input('Pct','50',120);local _,applyLabel=button('Apply','POZU UYGULA',function()end,256,148);y=y+40
 local _,followLabel=button('Follow','KAFA KAMERAYI TAKIP: KAPALI',function()end);y=y+40
 local status=label('Status','Kafa takibi kapaninca kafa son yerinde kalir.',16,y,388,44,13,accent);y=y+48
 assert(y<=H,'Photo pose panel overflow')
 -- PHOTO_TARGET_FIX (user 01.11 09:59): options map to the group objects themselves, so adding / removing characters can never
 -- move the selection onto another (already posed) character.
 local optionGroup={}
 local function targetIndex()
  local s=text(controls.Target:GetSelectedOption())
  if s=='KARAKTERIM'or s==''then
   for i,g in ipairs(npcs.groups)do if g.player then return i end end
   return npcs.addPlayer(o.pawn)
  end
  local g=optionGroup[s];if g then for i,x in ipairs(npcs.groups)do if x==g then return i end end end
  return nil
 end
 local function refreshTargets()
  local keepGroup=optionGroup[text(controls.Target:GetSelectedOption())];controls.Target:ClearOptions();controls.Target:AddOption('KARAKTERIM');optionGroup={}
  local pick='KARAKTERIM'
  for i,g in ipairs(npcs.groups)do if not g.player then local label=i..': '..g.title;optionGroup[label]=g;controls.Target:AddOption(label);if g==keepGroup then pick=label end end end
  controls.Target:SetSelectedOption(pick)
 end
 local function headOf(g)
  for _,p in ipairs(g.parts)do local c=p.component
   if valid(c)then for _,n in ipairs(HEAD)do local ok,i=pcall(function()return c:GetBoneIndex(FName(n))end);if ok and i and i>=0 then return p,n end end end
  end
 end
 local function poseable(p)
  if not valid(p.poseable)then
   local id={Translation={X=0,Y=0,Z=0},Rotation={X=0,Y=0,Z=0,W=1},Scale3D={X=1,Y=1,Z=1}}
   p.poseable=p.actor:AddComponentByClass(StaticFindObject('/Script/Engine.PoseableMeshComponent'),true,id,false);assert(valid(p.poseable),'Native pose component unavailable')
   p.poseable:K2_AttachToComponent(p.component,FName('None'),2,2,2,false);p.poseable:SetSkeletalMesh(p.component:GetPropertyValue('SkeletalMesh'),true);p.poseable:SetCollisionEnabled(0);p.poseable:SetTickableWhenPaused(true)
   for i=0,p.component:GetNumMaterials()-1 do pcall(function()p.poseable:SetMaterial(i,p.component:GetMaterial(i))end)end
  end
  pcall(function()p.component:SetPropertyValue('VisibilityBasedAnimTickOption',0)end)
  return p.poseable
 end
 local function aim(g)
  local p,bone=headOf(g);if not p then return false end
  local pose=poseable(p)
  if p.presetActive then
   -- Preserve the chosen whole-body preset; reset only the head baseline before aiming.
   if p.headRevision~=g.poseRevision or not p.headBase then
    local b=pose:GetBoneTransformByName(FName(bone),1)
    p.headBase={Rotation={X=b.Rotation.X,Y=b.Rotation.Y,Z=b.Rotation.Z,W=b.Rotation.W},Translation={X=b.Translation.X,Y=b.Translation.Y,Z=b.Translation.Z},Scale3D={X=b.Scale3D.X,Y=b.Scale3D.Y,Z=b.Scale3D.Z}}
    p.headRevision=g.poseRevision
   else pose:SetBoneTransformByName(FName(bone),p.headBase,1)end
  else pose:CopyPoseFromSkeletalComponent(p.component);p.headBase=nil;p.headRevision=nil end
  local cam=o.pc:GetPropertyValue('PlayerCameraManager'):GetCameraLocation()
  local old=pose:GetBoneTransformByName(FName(bone),0);local h=old.Translation
  local d={X=cam.X-h.X,Y=cam.Y-h.Y,Z=cam.Z-h.Z};local yawFace=math.rad(g.yaw or 0)
  local yawTo=math.atan(d.Y,d.X);local dy=math.deg(yawTo-yawFace);dy=(dy+540)%360-180;dy=math.max(-75,math.min(75,dy))
  local pitch=math.deg(math.atan(d.Z,math.sqrt(d.X*d.X+d.Y*d.Y)));pitch=math.max(-40,math.min(40,pitch))
  local a=yawFace+math.rad(dy);local fwd={X=math.cos(a),Y=math.sin(a),Z=0};local right={X=-math.sin(a),Y=math.cos(a),Z=0}
  local qp=axis(right,pitch);if rot(qp,fwd).Z*pitch<0 then qp=axis(right,-pitch)end
  local q=qmul(qp,axis({X=0,Y=0,Z=1},dy))
  pose:SetBoneTransformByName(FName(bone),{Rotation=qmul(q,old.Rotation),Translation=old.Translation,Scale3D=old.Scale3D},0)
  pose:SetVisibility(true,false);p.component:SetVisibility(false,false);return true
 end
 local function showBase(g)for _,p in ipairs(g.parts)do if valid(p.poseable)then p.poseable:SetVisibility(false,false)end;if valid(p.component)then p.component:SetVisibility(true,false)end end end
 buttons[1].action=function()
  local i=assert(targetIndex(),'Once bir hedef sec');local g=assert(npcs.groups[i],'Hedef yok');local which=controls.Pose:GetSelectedIndex()+1
  if which<=#NPC.presets then assert(npcs.preset(i,which),'Bu model bu poza uygun degil')
  else
   local clip=CLIPS[which-#NPC.presets];local pct=assert(num(controls.Pct:GetText()),'Animasyon % sayi olmali');assert(pct>=0 and pct<=100,'Animasyon %0-100')
   assert(npcs.posePercent(i,clip.path,pct/100),'Bu model bu skill pozuna uygun degil (iskelet farkli)')
  end
  status:SetText(FText('Poz uygulandi: '..text(controls.Pose:GetSelectedOption())));refreshTargets()
 end
 buttons[2].action=function()
  local i=assert(targetIndex(),'Once bir hedef sec');local g=assert(npcs.groups[i]);follow[g]=not follow[g]
  if follow[g]then assert(aim(g),'Bu modelde kafa kemigi bulunamadi')end
  followLabel:SetText(FText(follow[g]and'KAFA KAMERAYI TAKIP: ACIK'or'KAFA KAMERAYI TAKIP: KAPALI'));refreshTargets()
 end
 local selected
 function api.typing()
  local c=controls.Pct;if valid(c)and(c:HasKeyboardFocus()or c:HasFocusedDescendants())then return true end
  for _,n in ipairs({'Target','Pose'})do local c2=controls[n];if valid(c2)and c2:IsOpen()then return true end end
  return false
 end
 function api.show(show)panel:SetVisibility(show and 4 or 1)end
 local count=-1
 function api.tick(editing)
  if #npcs.groups~=count then count=#npcs.groups;pcall(refreshTargets)end
  for g,on in pairs(follow)do if on then local ok=pcall(aim,g);if not ok then follow[g]=nil end end end
  if not editing then return end
  local s=text(controls.Target:GetSelectedOption())
  if s~=selected then selected=s;local g;pcall(function()local i=(s=='KARAKTERIM')and nil or tonumber(s:match('^(%d+):'));if i then g=npcs.groups[i]else for _,x in ipairs(npcs.groups)do if x.player then g=x end end end end)
   followLabel:SetText(FText((g and follow[g])and'KAFA KAMERAYI TAKIP: ACIK'or'KAFA KAMERAYI TAKIP: KAPALI'))end
  for _,row in ipairs(buttons)do
   local pressed=row.button:IsPressed()
   if row.pressed and not pressed and row.button:IsHovered()then
    local ok,e=pcall(row.action);if not ok then status:SetText(FText(tostring(e):match(':%d+: (.+)$')or tostring(e)));log('PHOTO_POSE '..tostring(e))end
   end
   row.pressed=pressed
  end
 end
 function api.close(travel)follow={};if not travel then pcall(function()panel:RemoveFromParent()end)end end
 return api
end
return M
