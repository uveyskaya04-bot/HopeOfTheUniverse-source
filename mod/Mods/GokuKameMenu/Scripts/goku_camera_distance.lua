-- Claude 2026-10-22 (user): typed camera distance percentage (e.g. 150 = 50% farther than normal).
-- Text box + button in the ENERGY menu under the power percentage; stored in camera_percent.txt.
-- Applied to the current pawn's SpringArm TargetArmLength (ground ALS pawn and flight pawn both have one).
-- If something else is changing the arm at that moment (Kamehameha firing pull-back, native zoom) it is
-- left alone and re-applied when it returns to its normal length.
local Travel=require('goku_travel_guard')
local M={percent=100,MIN=10,MAX=1000}
local path='Mods/GokuKameMenu/camera_percent.txt'
local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function finite(v)return type(v)=='number' and v==v and math.abs(v)<math.huge end
function M.parse(text)
 if type(text)~='string' then return nil end
 local s=text:match('^%s*(.-)%s*$'):gsub('%%',''):gsub(',','.')
 local n=tonumber(s);if not n or n~=n then return nil end
 if n<M.MIN or n>M.MAX then return nil end
 return n
end
function M.format(n)return (string.format('%.2f',n):gsub('0+$',''):gsub('%.$',''))end
do local f=io.open(path,'r');if f then local n=M.parse(f:read('*l') or '');f:close();if n then M.percent=n end end end
function M.set(text)
 local n=M.parse(text);if not n then return nil,M.MIN..'-'..M.MAX..' arasi yaz' end
 local f=io.open(path,'w');if f then f:write(tostring(n));f:close()end
 M.percent=n;return n
end
-- ---------- apply ----------
-- Claude 2026-10-22 v2 (user: camera distance does nothing): the ground ALS pawn has two arms and its
-- view camera (FollowCamera) hangs on CameraBoom, not on SpringArm (that one carries BeamCamera); the
-- game also re-writes the arm length itself (camera settings lerp). So the extra distance is now put on
-- the camera component: it is slid back along the arm by (percent-100)% of the current arm length.
-- Flight pawn (BP_Player): Camera on SpringArm, same rule.
local helpers=require('UEHelpers')
-- Claude 2026-11-05 job 1031 (user 19:28): while Kaioken is on, the camera is pulled back with the tier so the growing red aura does
-- not block the view: +0 at x1 .. +3 m at x20 (job 1032, user 19:54: was +7 m), following the aura scale written next to the tier, on top of the player's own distance, blended smoothly (also back to 0 when it ends).
-- It never touches camera_percent.txt (the user's setting); the offset is added only at apply time.
M.KAI_FILE='Mods/GokuMod/kaioken_state.txt';M.KAI_MAX_CM=300;M.KAI_BLEND=4
local kai={tier=0,scale=0,readAt=0,cur=0,at=nil}
-- offset from the aura scale (1.5 at x1 .. 15 at x20) so the camera follows the real aura size
function M.kaiTarget(tier,scale)tier=tonumber(tier)or 0;if tier<=0 then return 0 end;scale=tonumber(scale)or 1.5;return M.KAI_MAX_CM*math.max(0,math.min(1,(scale-1.5)/13.5))end
-- exponential blend toward target (dt seconds); snaps when within 1 cm
function M.kaiBlend(cur,target,dt)local k=1-math.exp(-M.KAI_BLEND*math.max(0,dt));local v=cur+(target-cur)*k;if math.abs(target-v)<1 then v=target end;return v end
local function kaiOffset()return 0 end -- CLAUDE 2440 SHELF_CLEAN: Kaioken shelved for good -> no pull-back, no kaioken_state.txt read (was 10 / s)
M.kai=kai
local rigs={} -- [camera fullName]={base=relative X,applied=offset}
local reported={}
local function rig(pawn)
 for _,pair in ipairs({{'FollowCamera','CameraBoom'},{'Camera','SpringArm'},{'FollowCamera','SpringArm'}})do
  local cam,arm=prop(pawn,pair[1]),prop(pawn,pair[2])
  if valid(cam)and valid(arm)then return cam,arm end
 end
end
local function apply()
 -- CLAUDE 2433 CAMERA_IDLE (PERF 'goku_camera_distance 219-226 ms / 1004 calls' per 60 s): at 100 % with no Kaioken pull-back and nothing
 --  applied on any camera there is nothing to write - the 50 ms round only reads the Kaioken file (as before) and makes no engine call.
 local kaiNow;if M.percent==100 then kaiNow=kaiOffset();if kaiNow==0 then local any=false;for _,e in pairs(rigs)do if e.applied~=0 then any=true;break end end;if not any then return end end end
 local pc=helpers.GetPlayerController();if not valid(pc)then return end
 local pawn=pc.Pawn;if not valid(pawn)then return end
 local cam,arm=rig(pawn)
 if not cam then
  local key=pawn:GetFullName();if not reported[key]then reported[key]=true;print('[GokuKameMenu] CAMERA_DISTANCE no camera arm on '..key..'\n')end
  return
 end
 local name=cam:GetFullName();local e=rigs[name]
 local rel=prop(cam,'RelativeLocation');if not rel then return end
 local x,y,z=rel.X,rel.Y,rel.Z;if not(finite(x)and finite(y)and finite(z))then return end
 local length=prop(arm,'TargetArmLength');if not finite(length)then return end
 if not e then e={base=x,applied=0};rigs[name]=e;print(string.format('[GokuKameMenu] CAMERA_DISTANCE camera %s arm=%.1f relX=%.1f\n',name,length,x))end
 -- the game moved the camera itself: take that as the new base
 if math.abs(x-(e.base-e.applied))>1 then e.base=x+e.applied end
 local offset=math.max(-length*.9,length*(M.percent-100)/100)+(kaiNow or kaiOffset()) -- CLAUDE 2433: read once per round
 if math.abs(offset-e.applied)>.5 then
  cam:K2_SetRelativeLocation({X=e.base-offset,Y=y,Z=z},false,{},true);e.applied=offset
 end
end
Travel.listen(function()rigs={};kai.cur=0;kai.at=nil end)
Travel.loop(50,function()local ok,why=pcall(apply);if not ok and not reported.err then reported.err=true;print('[GokuKameMenu] CAMERA_DISTANCE '..tostring(why)..'\n')end end)
-- ---------- menu UI ----------
local current
local function dress(input,button,label,color)
 -- Claude 2026-10-22 (user: the numbers are hard to read): bigger text, coloured button, shadowed label
 pcall(function()input:GetPropertyValue('WidgetStyle').Font.Size=20 end)
 pcall(function()input:SetRenderTransformPivot({X=0,Y=.5});input:SetRenderScale({X=1.3,Y=1.3})end)
 pcall(function()input:SetJustification(1)end)
 pcall(function()button:SetBackgroundColor(color)end)
 pcall(function()button:SetRenderTransformPivot({X=0,Y=.5});button:SetRenderScale({X=1.15,Y=1.15})end)
 pcall(function()label:SetJustification(1)end)
 pcall(function()label:SetShadowOffset({X=1.5,Y=1.5})end)
 pcall(function()label:SetShadowColorAndOpacity({R=0,G=0,B=0,A=.9})end)
end
local function slot(canvas,w,x,y,width,height)
 local s=canvas:AddChildToCanvas(w)
 s:SetMinimum({X=0,Y=.5});s:SetMaximum({X=0,Y=.5})
 s:SetPosition({X=x,Y=y});s:SetSize({X=width,Y=height});s:SetZOrder(10)
end
-- CLAUDE 2680 ECO_MOVE (user 23.11 23:36): the KAMERA UZAKLIGI row moved to AYARLAR > KAMERA (goku_settings_panel, same file / range / M.set);
--  the ECO menu shows no KAMERA UZAKLIGI row any more. M.ECO_ROW=true brings the old ECO row back (goku_menu_layout then uses its 3-row panel again).
M.ECO_ROW=false
function M.closed()if current then current.pressed=false end end
function M.tick(menu,log)
 if not M.ECO_ROW then return end -- CLAUDE 2680
 if not valid(menu) or not menu:IsInViewport() or not menu:IsVisible()then M.closed();return end
 local canvas=menu:GetPropertyValue('ENERGY_MENU')
 if not valid(canvas) or not canvas:IsVisible()then M.closed();return end
 if not current or not valid(current.menu) or current.menu:GetFullName()~=menu:GetFullName() then
  local old=menu:GetPropertyValue('PERCENTAGE');if not valid(old)then return end
  local tree=menu:GetPropertyValue('WidgetTree');local outer=valid(tree) and tree or menu
  local function make(cls,name)return StaticConstructObject(StaticFindObject('/Script/UMG.'..cls),outer,FName(name),0,0,false,false,nil)end
  local input=make('EditableTextBox','GokuCameraDistanceInput')
  local button=make('Button','GokuCameraDistanceApply')
  local label=make('TextBlock','GokuCameraDistanceLabel')
  assert(valid(input) and valid(button) and valid(label),'Kamera girisi olusturulamadi')
  input:SetText(FText(M.format(M.percent)));input:SetHintText(FText('KAMERA % (100 = normal)'))
  label:SetText(FText('UYGULA'));button:SetContent(label)
  local p=old:GetPropertyValue('Slot'):GetPosition()
  -- Claude 2026-11-07 job 1375 MENU_LAYOUT: one tidy panel (goku_menu_layout) instead of loose render-scaled boxes
  local okL,errL=pcall(function()require('goku_menu_layout').row(menu,canvas,outer,2,'KAMERA UZAKLIGI %',input,button,label,{R=.08,G=.5,B=.42,A=1},p,log)end)
  if not okL then
   label:SetText(FText('KAMERA UZAKLIGI %'))
   slot(canvas,input,15,p.Y+84,150,40)
   slot(canvas,button,15,p.Y+136,150,34)
   dress(input,button,label,{R=.08,G=.5,B=.42,A=1})
   log('MENU_LAYOUT fallback row 2: '..tostring(errL))
  end
  current={menu=menu,input=input,button=button,label=label}
  log('Kamera uzakligi yuzdesi ENERGY menusune eklendi')
 end
 pcall(function()require('goku_menu_layout').tick(menu,canvas,log)end) -- Claude 2026-11-07 job 1375 MENU_LAYOUT
 local c=current;local down=c.button:IsPressed()==true
 if down and not c.pressed then
  local n,why=M.set(c.input:GetText():ToString())
  if n then c.input:SetText(FText(M.format(n)));c.label:SetText(FText('UYGULA'));pcall(function()require('goku_menu_layout').status(menu,'',false)end);log('Kamera uzakligi: %'..M.format(n));pcall(apply)
  else pcall(function()require('goku_menu_layout').status(menu,why,true)end) end
 end
 c.pressed=down
end
Travel.listen(function()current=nil end)
return M
-- job 1375 MENU_LAYOUT
