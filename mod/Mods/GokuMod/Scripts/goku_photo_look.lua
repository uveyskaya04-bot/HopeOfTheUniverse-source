-- Claude 2026-10-31 (user 19:22 'foto modunu cyberpunk foto modundan farksiz gorm ek istiyorum, daha estetik, daha fazla secenek,
-- yazilar okunur'): PHOTO_LOOK v2. Cyberpunk-style photo panel on the right edge: dark glass panel, yellow accent, five tabs
-- (KAMERA / RENK / EFEKT / ISIK / CERCEVE / ETIKET; job 835 adds Dragon Ball frames, SFX stickers and an episode card), every setting a live slider with its value shown, 16-18 pt text.
-- Built only from the game's own post-process (photo CameraComponent.PostProcessSettings), PointLights and owned UMG/textures.
-- Exposure and roll stay on the existing keys (7/8, R/F). Everything is removed when photo mode closes.
local M={}
local function valid(o)return o and o:IsValid()end
M.FILTERS={
 {'NORMAL',     {c=1,s=1,t=6500,g={1,1,1}}},
 {'SICAK',      {c=1.05,s=1.12,t=4700,g={1.08,1,.88}}},
 {'SOGUK',      {c=1.05,s=.95,t=9000,g={.9,1,1.12}}},
 {'SIYAH-BEYAZ',{c=1.18,s=0,t=6500,g={1,1,1}}},
 {'SEPYA',      {c=1.05,s=.22,t=4200,g={1.14,1,.78}}},
 {'SINEMA',     {c=1.22,s=.88,t=5600,g={1,.97,.92}}},
 {'NEON',       {c=1.25,s=1.6,t=8200,g={1.06,.88,1.18}}},
 {'SOLUK',      {c=.84,s=.6,t=6800,g={1,1,1}}},
 {'KAN KIRMIZI',{c=1.15,s=1.2,t=5200,g={1.2,.85,.82}}},
 {'MATRIX',     {c=1.12,s=.7,t=6500,g={.85,1.15,.85}}},
}
M.FRAMES={'YOK','SINEMA BANTLARI','INCE','KALIN','POLAROID','NEON','KOSELER','MANGA PANELI','Z SAHNE','EJDER RADARI','HIZ CIZGILERI'}
-- Claude 2026-11-05 job 835 (user 16:38 'olur'): Dragon Ball photo extras. Original PNGs (no anime/game artwork) in
-- Mods/GokuMod/PhotoDB/, loaded at runtime with KismetRenderingLibrary.ImportFileAsTexture2D like the F1/F3 icon files.
M.FRAME_FILES={[8]='frame_manga.png',[9]='frame_zscene.png',[10]='frame_radar.png',[11]='frame_speed.png'}
M.DB_DIR='Mods/GokuMod/PhotoDB/'
M.TITLE_FILE='Mods/GokuMod/photo_title.txt'
M.STICKERS={
 {'KAMEHAMEHA','/Game/GokuSkills30/UI/T_Hex_Kamehameha'},{'FINAL FLASH','/Game/GokuSkills30/UI/T_Hex_FinalFlash'},{'GALICK GUN','/Game/GokuSkills30/UI/T_Hex_GalickGun'},
 {'MOUTH BEAM','/Game/GokuSkills30/UI/T_Hex_MouthBeam'},{'GIGANTIC CANNON','/Game/GokuSkills30/UI/T_Hex_GiganticCannon'},{'PLANET CRUSHER','/Game/GokuSkills30/UI/T_Hex_PlanetCrusher'},
 {'GOKU','/Game/GokuUIFix/UI/T_BaseGoku'},{'VEGETA','/Game/GokuVegetaRevisionUI/Icons/T_Icon_VegetaBase'}, -- job 1540: MINI VEGETA sticker removed (Mini Vegeta out of the mod)

 {'BLACK','/Game/GokuBlack/UI/Portraits/T_BlackBase'},{'BROLY','/Game/GokuSkills30/UI/T_Char_BrolyBase'},{'TRUNKS','/Game/GokuTrunks/Portraits/T_TRP_face_988ce6fc62d7'},
 {'DODODO','file:sfx_dododo.png',1},{'GOGOGO','file:sfx_gogogo.png',1},{'BAAN','file:sfx_baan.png',1},{'ZUDON','file:sfx_zudon.png',1},{'SHUN','file:sfx_shun.png',1},
 {'YAZI KAMEHAMEHA!!','file:txt_kamehameha.png',3.2},{'YAZI FINAL FLASH!!','file:txt_finalflash.png',3.2},{'YAZI KAKAROT!!!','file:txt_kakarot.png',3.2},
 {'TO BE CONTINUED','file:banner_continued.png',4}}
local fileTex,keep={},nil
local function fileTexture(name) -- DB_PHOTO_FILES: runtime PNG, rooted against GC
 local t=fileTex[name];if valid(t)then return t end
 local lib=StaticFindObject('/Script/Engine.Default__KismetRenderingLibrary');local pc=nil
 pcall(function()pc=require('UEHelpers').GetPlayerController()end)
 if not(valid(lib)and valid(pc))then return nil end
 local rel=M.DB_DIR..name;local paths={rel}
 pcall(function()local sys=StaticFindObject('/Script/Engine.Default__KismetSystemLibrary');local d=sys:GetProjectDirectory();d=type(d)=='string'and d or d:ToString();paths[2]=d..'Binaries/Win64/'..rel end)
 for _,p in ipairs(paths)do
  local ok,tex=pcall(function()return lib:ImportFileAsTexture2D(pc,p)end)
  if ok and valid(tex)then
   fileTex[name]=tex
   pcall(function()
    if not valid(keep)then local cls=StaticFindObject('/Script/Engine.ObjectLibrary');keep=StaticConstructObject(cls,cls:GetOuter(),FName('GokuPhotoDBRetention'),0x80,0,false,false,nil)end
    local list={};for _,x in pairs(fileTex)do if valid(x)then list[#list+1]=x end end;keep:SetPropertyValue('Objects',list)
   end)
   return tex
  end
 end
 return nil
end
M.fileTexture=fileTexture
local function texture(path)
 if path:sub(1,5)=='file:'then return fileTexture(path:sub(6))end
 local n=path:match('[^/]+$');local o=StaticFindObject(path..'.'..n)
 if not valid(o)and type(LoadAsset)=='function'then pcall(function()o=LoadAsset(path..'.'..n)end)end
 return valid(o)and o or nil
end
local function hsv(h,s,v)
 h=(h%360)/60;local i=math.floor(h);local f=h-i;local p,q,t=v*(1-s),v*(1-s*f),v*(1-s*(1-f))
 local r=({{v,t,p},{q,v,p},{p,v,t},{p,q,v},{t,p,v},{v,p,q}})[i+1];return{R=r[1],G=r[2],B=r[3],A=1}
end
function M.new(o,log,ctx)
 local tree,root,font=ctx.tree,ctx.root,ctx.font
 local api={};local serial=0;local tabs={};local tabNames={'KAMERA','RENK','EFEKT','ISIK','CERCEVE','ETIKET'};local isText={};local current=1
 local sliders={};local buttons={};local lights={};local stickers={};local frame={};local aspect={};local card={}
 local W,H=480,690
 local glass={R=.012,G=.016,B=.024,A=.80};local yellow={R=1,G=.86,B=.18,A=1};local white={R=.96,G=.97,B=1,A=1};local dim={R=.86,G=.89,B=.93,A=1} -- PHOTO_GLASS
 local function make(class,n)serial=serial+1;local w=StaticConstructObject(StaticFindObject('/Script/UMG.'..class),tree,FName('GokuPhotoLook_'..n..serial),0,0,false,false,nil);assert(valid(w),'Photo look control unavailable '..class);return w end
 local panel=make('CanvasPanel','Panel');local ps=root:AddChildToCanvas(panel);ps:SetMinimum({X=1,Y=0});ps:SetMaximum({X=1,Y=0})
 local sc=math.max(.85,ctx.scale or 1)
 ps:SetPosition({X=-(math.floor(W*sc)+24),Y=44});ps:SetSize({X=W,Y=H});ps:SetZOrder(40)
 panel:SetRenderTransformPivot({X=0,Y=0});panel:SetRenderScale({X=sc,Y=sc})
 local function put(w,x,y,width,height,z)local s=panel:AddChildToCanvas(w);s:SetPosition({X=x,Y=y});s:SetSize({X=width,Y=height});s:SetZOrder(z or 2);return w end
 local function label(n,value,x,y,w,h,size,color,just)
  local t=make('TextBlock',n);local f=t:GetPropertyValue('Font');f.FontObject=font.FontObject;f.TypefaceFontName=font.TypefaceFontName;f.Size=size or 16;t:SetFont(f)
  t:SetText(FText(value));t:SetColorAndOpacity({SpecifiedColor=color or white,ColorUseRule=0});if just then pcall(function()t:SetJustification(just)end)end
  pcall(function()t:SetShadowOffset({X=2,Y=2});t:SetShadowColorAndOpacity({R=0,G=0,B=0,A=1})end);isText[t]=true;return put(t,x,y,w,h,3)
 end
 local function rect(n,color,x,y,w,h,z)local b=make('Border',n);b:SetBrushColor(color);b:SetVisibility(3);return put(b,x,y,w,h,z or 1)end
 rect('Glass',glass,0,0,W,H,0);rect('Top',yellow,0,0,W,4);rect('Side',yellow,0,0,3,H)
 label('Title','FOTO MODU',22,14,300,30,20,yellow);label('Sub','GORUNUM AYARLARI',22,42,300,22,14,dim)
 local function button(n,title,x,y,w,h,fn,size)
  local b=make('Button',n);b:SetPropertyValue('IsFocusable',false);b:SetBackgroundColor({R=.16,G=.17,B=.2,A=1})
  local t=make('TextBlock','BtnText');local f=t:GetPropertyValue('Font');f.FontObject=font.FontObject;f.Size=size or 15;t:SetFont(f);t:SetText(FText(title));t:SetJustification(1)
  t:SetColorAndOpacity({SpecifiedColor=white,ColorUseRule=0});b:SetContent(t);put(b,x,y,w,h,3)
  local row={button=b,text=t,action=fn,pressed=false};buttons[#buttons+1]=row;return row
 end
 -- tabs
 local tabRows={}
 for i,name in ipairs(tabNames)do
  tabs[i]={widgets={}}
  tabRows[i]=button('Tab'..name,name,14+(i-1)*76,72,73,36,function()api.tab(i)end,15)
 end
 local underline=rect('TabLine',yellow,14,108,73,3,3)
 local tab,y=1,124
 local function own(w)tabs[tab].widgets[#tabs[tab].widgets+1]=w;return w end
 local function begin(i)tab=i;y=124 end
 local function slider(key,title,min,max,value,step,fmt,apply)
  own(label('L'..key,title,22,y,320,26,18,white))
  local vt=own(label('V'..key,'',W-160,y,138,26,18,yellow,2))
  local s=make('Slider','S'..key);s:SetMinValue(min);s:SetMaxValue(max);s:SetStepSize(step or (max-min)/100);s:SetValue(value)
  pcall(function()s:SetSliderBarColor({R=.35,G=.38,B=.44,A=1});s:SetSliderHandleColor(yellow)end);pcall(function()s:SetPropertyValue('IsFocusable',false)end)
  own(put(s,22,y+29,W-44,22,3))
  local row={s=s,vt=vt,fmt=fmt or'%.2f',apply=apply,last=nil,key=key,tab=tab};sliders[key]=row;y=y+58 -- CLAUDE 1720: tab = only polled while that tab is open
  return row
 end
 local function ownButton(row)own(row.button);row.tab=tab;return row end -- CLAUDE 1720: tab buttons (no tab) are always polled
 local function value(k)local r=sliders[k];local ok,v=pcall(function()return r.s:GetValue()end);return ok and type(v)=='number'and v or 0 end
 local function setValue(k,v)local r=sliders[k];if r then pcall(function()r.s:SetValue(v)end)end end
 -- ---------- post process ----------
 local function pp()return o.comp:GetPropertyValue('PostProcessSettings')end
 local function v4(x)return{X=x,Y=x,Z=x,W=1}end
 local function filter()return M.FILTERS[math.max(1,math.min(#M.FILTERS,math.floor(value('Filter')+.5)))]end
 local function applyLook()
  local f=filter()[2];local k=value('FilterAmt')/100
  local function mix(a,b)return a+(b-a)*k end
  local s=pp()
  local c=value('Contrast')*mix(1,f.c);local sat=value('Saturation')*mix(1,f.s)
  s.bOverride_ColorContrast=true;s.ColorContrast=v4(c)
  s.bOverride_ColorSaturation=true;s.ColorSaturation=v4(sat)
  s.bOverride_ColorGamma=true;s.ColorGamma=v4(value('Gamma'))
  s.bOverride_ColorGain=true;s.ColorGain={X=mix(1,f.g[1]),Y=mix(1,f.g[2]),Z=mix(1,f.g[3]),W=1}
  pcall(function()s.bOverride_ColorGainHighlights=true;s.ColorGainHighlights=v4(value('Highlights'))end)
  pcall(function()s.bOverride_ColorGainShadows=true;s.ColorGainShadows=v4(value('Shadows'))end)
  s.bOverride_WhiteTemp=true;s.WhiteTemp=value('Temp')+(f.t-6500)*k
  s.bOverride_WhiteTint=true;s.WhiteTint=value('Tint')
  s.bOverride_VignetteIntensity=true;s.VignetteIntensity=value('Vignette')
  pcall(function()s.bOverride_FilmGrainIntensity=true;s.FilmGrainIntensity=value('Grain')end)
  pcall(function()s.bOverride_FilmGrainTexelSize=true;s.FilmGrainTexelSize=value('GrainSize')end)
  s.bOverride_SceneFringeIntensity=true;s.SceneFringeIntensity=value('Fringe')
  s.bOverride_BloomIntensity=true;s.BloomIntensity=value('Bloom')
  pcall(function()s.bOverride_LensFlareIntensity=true;s.LensFlareIntensity=value('Flare')end)
  local focus=value('Focus')
  if focus>0 then s.bOverride_DepthOfFieldFocalDistance=true;s.DepthOfFieldFocalDistance=focus*100;s.bOverride_DepthOfFieldFstop=true;s.DepthOfFieldFstop=value('Fstop')
   pcall(function()s.bOverride_DepthOfFieldSensorWidth=true;s.DepthOfFieldSensorWidth=value('Sensor')end)
  else s.bOverride_DepthOfFieldFocalDistance=false;s.bOverride_DepthOfFieldFstop=false;pcall(function()s.bOverride_DepthOfFieldSensorWidth=false end)end
  o.comp:SetPostProcessBlendWeight(1)
 end
 local fov0=90;pcall(function()local v=o.comp:GetPropertyValue('FieldOfView');if type(v)=='number'then fov0=v end end)
 -- KAMERA
 begin(1)
 slider('Fov','GORUS ACISI',10,120,fov0,1,'%.0f',function()pcall(function()o.comp:SetFieldOfView(value('Fov'))end)end)
 slider('Focus','ODAK MESAFESI (0 = KAPALI)',0,100,0,.5,function(v)return v<=0 and'KAPALI'or string.format('%.1f m',v)end,applyLook)
 slider('Fstop','DIYAFRAM (f)',.7,22,2.8,.1,'f/%.1f',applyLook)
 slider('Sensor','BULANIKLIK GUCU',10,100,24.5,.5,'%.0f',applyLook)
 own(label('KeyHint','TUSLAR (LOOK_HELP)\nW A S D / Q E  kamera hareketi\nSAG FARE / OKLAR  kamerayi cevir\n1: fare / kamera    2: paneli gizle\n3 / 4  yuz ifadesi    5 / 6  form\n7 / 8  pozlama    9 / 0  gorus acisi\nR / F  kamera egimi    NUM + / -  hiz\nF8 donuk / canli    G  izgara\nP kaydet    F12 Steam    DELETE / ESC cik',22,y+6,W-44,270,16,dim))
 -- RENK
 begin(2)
 slider('Filter','FILTRE',1,#M.FILTERS,1,1,function(v)return M.FILTERS[math.max(1,math.min(#M.FILTERS,math.floor(v+.5)))][1]end,applyLook)
 slider('FilterAmt','FILTRE GUCU',0,100,100,1,'%%%.0f',applyLook)
 slider('Contrast','KONTRAST',.5,1.8,1,.01,'%.2f',applyLook)
 slider('Saturation','DOYGUNLUK',0,2,1,.01,'%.2f',applyLook)
 slider('Temp','SICAKLIK',2000,12000,6500,50,'%.0f K',applyLook)
 slider('Tint','RENK TONU (YESIL - MOR)',-1,1,0,.01,'%.2f',applyLook)
 slider('Gamma','GAMA',.5,1.6,1,.01,'%.2f',applyLook)
 slider('Highlights','PARLAK ALANLAR',.5,1.6,1,.01,'%.2f',applyLook)
 slider('Shadows','GOLGELER',.5,1.6,1,.01,'%.2f',applyLook)
 -- EFEKT
 begin(3)
 slider('Vignette','VINYET',0,1,.4,.01,'%.2f',applyLook)
 slider('Grain','FILM GRENI',0,1,0,.01,'%.2f',applyLook)
 slider('GrainSize','GREN BOYUTU',0,4,1,.05,'%.2f',applyLook)
 slider('Fringe','KROMATIK SAPMA',0,5,0,.05,'%.2f',applyLook)
 slider('Bloom','PARILTI (BLOOM)',0,8,.675,.05,'%.2f',applyLook)
 slider('Flare','LENS PARLAMASI',0,4,0,.05,'%.2f',applyLook)
 local resetY=y+4
 ownButton(button('Reset','TUM AYARLARI SIFIRLA',22,resetY,W-44,36,function()
  for k,v in pairs({Focus=0,Fstop=2.8,Sensor=24.5,Filter=1,FilterAmt=100,Contrast=1,Saturation=1,Temp=6500,Tint=0,Gamma=1,Highlights=1,Shadows=1,Vignette=.4,Grain=0,GrainSize=1,Fringe=0,Bloom=.675,Flare=0})do setValue(k,v)end
  applyLook()end))
 -- ISIK
 local slot=1
 local function lightData(i)lights[i]=lights[i]or{hue=40,sat=.3,power=8,range=12,dist=2.5,height=0,soft=10};return lights[i]end
 local function lightUpdate()
  local d=lightData(slot)
  d.hue,d.sat,d.power,d.range,d.dist,d.height,d.soft=value('LHue'),value('LSat'),value('LPower'),value('LRange'),value('LDist'),value('LHeight'),value('LSoft')
  local a=d.actor;if not valid(a)then return end
  local c=d.comp;if not valid(c)then return end
  pcall(function()c:SetIntensity(d.power*1000)end);pcall(function()c:SetLightColor(hsv(d.hue,d.sat,1),true)end)
  pcall(function()c:SetAttenuationRadius(d.range*100)end);pcall(function()c:SetSourceRadius(d.soft)end)
  local src=valid(o.cam)and o.cam or o.pawn
  pcall(function()local p=src:K2_GetActorLocation();local fw=src:GetActorForwardVector()
   a:K2_SetActorLocation({X=p.X+fw.X*d.dist*100,Y=p.Y+fw.Y*d.dist*100,Z=p.Z+fw.Z*d.dist*100+d.height*100},false,{},true)end)
 end
 local function loadSlot()
  local d=lightData(slot)
  for k,v in pairs({LHue=d.hue,LSat=d.sat,LPower=d.power,LRange=d.range,LDist=d.dist,LHeight=d.height,LSoft=d.soft})do setValue(k,v);sliders[k].last=nil end
 end
 local lightButton
 local function paintLight()
  if lightButton then local on=valid(lightData(slot).actor);pcall(function()lightButton.text:SetText(FText(on and('ISIK '..slot..' KAPAT')or('ISIK '..slot..' AC')))end)
   pcall(function()lightButton.button:SetBackgroundColor(on and{R=.55,G=.16,B=.14,A=1}or{R=.55,G=.45,B=.08,A=1})end)end
 end
 begin(4)
 slider('LSlot','ISIK SECIMI',1,3,1,1,'%.0f / 3',function()slot=math.max(1,math.min(3,math.floor(value('LSlot')+.5)));loadSlot();paintLight()end)
 slider('LHue','RENK',0,360,40,1,'%.0f',lightUpdate)
 slider('LSat','RENK DOYGUNLUGU',0,1,.3,.01,'%.2f',lightUpdate)
 slider('LPower','GUC',0,100,8,.5,'%.1f',lightUpdate)
 slider('LRange','ETKI MESAFESI',1,60,12,.5,'%.1f m',lightUpdate)
 slider('LDist','KAMERADAN UZAKLIK',0,20,2.5,.1,'%.1f m',lightUpdate)
 slider('LHeight','YUKSEKLIK',-5,10,0,.1,'%.1f m',lightUpdate)
 slider('LSoft','YUMUSAKLIK',0,100,10,1,'%.0f',lightUpdate)
 lightButton=ownButton(button('LightToggle','ISIK 1 AC',22,y+2,W-44,36,function()
  local d=lightData(slot)
  if valid(d.actor)then pcall(function()d.actor:K2_DestroyActor()end);d.actor=nil;d.comp=nil;log('PHOTO_LIGHT '..slot..' off')
  else
   local src=valid(o.cam)and o.cam or o.pawn;local p=src:K2_GetActorLocation()
   local world=valid(o.world)and o.world or o.pawn:GetWorld()
   local a=world:SpawnActor(StaticFindObject('/Script/Engine.PointLight'),p,{Pitch=0,Yaw=0,Roll=0});assert(valid(a),'Isik olusturulamadi')
   local c=a:GetPropertyValue('PointLightComponent');if not valid(c)then c=a:GetPropertyValue('LightComponent')end;assert(valid(c),'Isik bileseni yok')
   pcall(function()c:SetMobility(2)end);pcall(function()c:SetCastShadows(true)end)
   d.actor,d.comp=a,c;lightUpdate();log(string.format('PHOTO_LIGHT %d on hue=%.0f power=%.1f',slot,d.hue,d.power))
  end
  paintLight()
 end))
 -- CERCEVE / CIKARTMA
 local function clearFrame()for _,w in ipairs(frame)do pcall(function()w:RemoveFromParent()end)end;frame={}end
 local function bar(color,ax,ay,bx,by,ox,oy,w,h)
  local b=StaticConstructObject(StaticFindObject('/Script/UMG.Border'),tree,FName('GokuPhotoFrame'..#frame..serial),0,0,false,false,nil);serial=serial+1
  b:SetBrushColor(color);local s=root:AddChildToCanvas(b);s:SetZOrder(5);s:SetMinimum({X=ax,Y=ay});s:SetMaximum({X=bx,Y=by});s:SetPosition({X=ox,Y=oy});s:SetSize({X=w,Y=h});b:SetVisibility(3);frame[#frame+1]=b
 end
 local function drawFrame()
  clearFrame()
  local i=math.max(1,math.min(#M.FRAMES,math.floor(value('Frame')+.5)));local t=math.floor(value('FrameSize'))
  local col=value('FrameSat')<=0 and{R=value('FrameBright'),G=value('FrameBright'),B=value('FrameBright'),A=1}or hsv(value('FrameHue'),value('FrameSat'),value('FrameBright'))
  local function border(th,bottom)bar(col,0,0,1,0,0,0,0,th);bar(col,0,1,1,1,0,-(bottom or th),0,bottom or th);bar(col,0,0,0,1,0,0,th,0);bar(col,1,0,1,1,-th,0,th,0)end
  if i==2 then bar({R=0,G=0,B=0,A=1},0,0,1,0,0,0,0,t*4);bar({R=0,G=0,B=0,A=1},0,1,1,1,0,-t*4,0,t*4)
  elseif i==3 then border(math.max(2,math.floor(t/3)))
  elseif i==4 then border(t)
  elseif i==5 then border(t,t*4)
  elseif i==6 then border(math.max(3,math.floor(t/4)));bar(col,0,0,1,0,t,t,-t*2,2);bar(col,0,1,1,1,t,-t-2,-t*2,2)
  elseif M.FRAME_FILES[i]then -- DB_FRAMES: full-screen texture, PARLAKLIK = opacity
   local tex=assert(fileTexture(M.FRAME_FILES[i]),'Cerceve resmi yuklenemedi: '..M.FRAME_FILES[i])
   local img=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),tree,FName('GokuPhotoFrameImg'..serial),0,0,false,false,nil);serial=serial+1
   img:SetBrushFromTexture(tex,false);local s=root:AddChildToCanvas(img);s:SetZOrder(5);s:SetMinimum({X=0,Y=0});s:SetMaximum({X=1,Y=1});s:SetPosition({X=0,Y=0});s:SetSize({X=0,Y=0})
   pcall(function()img:SetRenderOpacity(math.max(.05,value('FrameBright')))end);img:SetVisibility(3);frame[#frame+1]=img
  elseif i==7 then local L=t*5;for _,c in ipairs({{0,0,1,1},{1,0,-1,1},{0,1,1,-1},{1,1,-1,-1}})do
    local ax,ay,sx,sy=c[1],c[2],c[3],c[4];bar(col,ax,ay,ax,ay,sx>0 and 30 or-30-L,sy>0 and 30 or-36,L,6);bar(col,ax,ay,ax,ay,sx>0 and 30 or-36,sy>0 and 30 or-30-L,6,L)end end
 end
 local function stickerPos()
  local w=stickers[#stickers];if not valid(w)then return end
  pcall(function()local s=w.Slot;local a={X=value('SX')/100,Y=value('SY')/100};s:SetMinimum(a);s:SetMaximum(a);local z=value('SSize');s:SetSize({X=z*(aspect[w]or 1),Y=z})end)
  pcall(function()w:SetRenderTransformAngle(value('SRot'))end);pcall(function()w:SetRenderOpacity(value('SOpacity')/100)end)
 end
 begin(5)
 slider('Frame','CERCEVE',1,#M.FRAMES,1,1,function(v)return M.FRAMES[math.max(1,math.min(#M.FRAMES,math.floor(v+.5)))]end,drawFrame)
 slider('FrameSize','KALINLIK',4,80,24,1,'%.0f px',drawFrame)
 slider('FrameHue','CERCEVE RENGI',0,360,45,1,'%.0f',drawFrame)
 slider('FrameSat','RENK DOYGUNLUGU (0 = BEYAZ/SIYAH)',0,1,0,.01,'%.2f',drawFrame)
 slider('FrameBright','PARLAKLIK',0,1,1,.01,'%.2f',drawFrame)
 begin(6)
 slider('Sticker','CIKARTMA',1,#M.STICKERS,1,1,function(v)return M.STICKERS[math.max(1,math.min(#M.STICKERS,math.floor(v+.5)))][1]end,nil)
 slider('SX','YATAY KONUM',0,100,85,.5,'%%%.0f',stickerPos)
 slider('SY','DIKEY KONUM',0,100,78,.5,'%%%.0f',stickerPos)
 slider('SSize','BOYUT',40,600,200,5,'%.0f px',stickerPos)
 slider('SRot','DONDURME',-180,180,0,1,'%.0f',stickerPos)
 slider('SOpacity','OPAKLIK',10,100,100,1,'%%%.0f',stickerPos)
 ownButton(button('StickerAdd','CIKARTMA EKLE',22,y+2,(W-52)/2,36,function()
  assert(#stickers<10,'En fazla 10 cikartma')
  local row=M.STICKERS[math.max(1,math.min(#M.STICKERS,math.floor(value('Sticker')+.5)))];local tex=assert(texture(row[2]),'Resim yuklenemedi: '..row[1])
  local img=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),tree,FName('GokuPhotoSticker'..serial),0,0,false,false,nil);serial=serial+1
  img:SetBrushFromTexture(tex,false);local s=root:AddChildToCanvas(img);s:SetAlignment({X=.5,Y=.5});s:SetZOrder(6);img:SetVisibility(3);aspect[img]=row[3]or 1
  pcall(function()img:SetRenderTransformPivot({X=.5,Y=.5})end)
  stickers[#stickers+1]=img;stickerPos()
 end))
 ownButton(button('StickerDel','SONUNCUYU SIL',30+(W-52)/2,y+2,(W-52)/2,36,function()local w=table.remove(stickers);if valid(w)then aspect[w]=nil;pcall(function()w:RemoveFromParent()end)end end))
 y=y+44
 -- DB_TITLE: episode title card, text typed here (saved to photo_title.txt)
 local function readTitle()local f=io.open(M.TITLE_FILE,'r');local t=f and f:read('*l');if f then f:close()end;return(t and t~='')and t or'BOLUM 1: YENI BIR GUC UYANIYOR'end
 local titleBox=make('EditableTextBox','Title');titleBox:SetText(FText(readTitle()))
 pcall(function()local st=titleBox:GetPropertyValue('WidgetStyle');st.Font.Size=15;titleBox:SetPropertyValue('WidgetStyle',st)end)
 own(put(titleBox,22,y,W-44-160,34,3))
 local function titleText()local ok,v=pcall(function()return titleBox:GetText():ToString()end);return ok and v or''end
 local function clearCard()for _,w in ipairs(card)do pcall(function()w:RemoveFromParent()end)end;card={}end
 local function drawCard()
  local tex=assert(fileTexture('card_episode.png'),'Bolum karti resmi yuklenemedi')
  local img=StaticConstructObject(StaticFindObject('/Script/UMG.Image'),tree,FName('GokuPhotoCard'..serial),0,0,false,false,nil);serial=serial+1
  img:SetBrushFromTexture(tex,false);local s=root:AddChildToCanvas(img);s:SetZOrder(7);s:SetMinimum({X=0,Y=1});s:SetMaximum({X=0,Y=1});s:SetPosition({X=40,Y=-250});s:SetSize({X=1000,Y=200});img:SetVisibility(3)
  local t=StaticConstructObject(StaticFindObject('/Script/UMG.TextBlock'),tree,FName('GokuPhotoCardText'..serial),0,0,false,false,nil);serial=serial+1
  local f=t:GetPropertyValue('Font');f.FontObject=font.FontObject;f.TypefaceFontName=font.TypefaceFontName;f.Size=40;t:SetFont(f)
  t:SetText(FText(titleText()));t:SetColorAndOpacity({SpecifiedColor={R=1,G=.86,B=.25,A=1},ColorUseRule=0})
  pcall(function()t:SetShadowOffset({X=3,Y=3});t:SetShadowColorAndOpacity({R=0,G=0,B=0,A=1})end)
  local ts=root:AddChildToCanvas(t);ts:SetZOrder(8);ts:SetMinimum({X=0,Y=1});ts:SetMaximum({X=0,Y=1});ts:SetPosition({X=80,Y=-200});ts:SetSize({X=860,Y=100});t:SetVisibility(3)
  card={img,t};card.text=t;card.last=titleText()
 end
 ownButton(button('Card','BOLUM KARTI',W-22-150,y-1,150,36,function()
  if #card>0 then clearCard()else drawCard()
   pcall(function()local f=io.open(M.TITLE_FILE,'w');if f then f:write(titleText());f:close()end end)end
 end))
 y=y+42
 own(label('FrameHint','Cerceve/cikartma/kart P kaydina dahil (P: arayuzlu kayit). Yazilar: Mods/GokuMod/PhotoDB.',22,y,W-44,40,12,dim))
 -- status line
 local status=label('Status','',22,H-32,W-44,24,15,yellow)
 function api.tab(i)
  current=i
  for k,t in ipairs(tabs)do for _,w in ipairs(t.widgets)do pcall(function()w:SetVisibility(k==i and(isText[w]and 3 or 0)or 1)end)end end
  for k,row in ipairs(tabRows)do pcall(function()row.button:SetBackgroundColor(k==i and{R=.5,G=.42,B=.06,A=1}or{R=.16,G=.17,B=.2,A=1})end)end
  pcall(function()underline.Slot:SetPosition({X=14+(i-1)*76,Y=108})end)
 end
 api.tab(1) for key,row in pairs(sliders)do pcall(function()local v=row.s:GetValue();row.vt:SetText(FText(type(row.fmt)=='function'and row.fmt(v)or string.format(row.fmt,v)))end)end -- LOOK_READABLE
 function api.typing()local ok,f=pcall(function()return titleBox:HasKeyboardFocus()or titleBox:HasFocusedDescendants()end);return ok and f==true end
 function api.overlay()return #frame>0 or #stickers>0 or #card>0 end -- DB_SHOT: P uses 'Shot showui' when something is on screen
 local visible=true
 local native;pcall(function()native=o.widget:GetPropertyValue('PhotoPanel')end) -- LOOK_HELP: the native help panel sits under ours
 local function nativeShow(v)if valid(native)then pcall(function()native:SetVisibility(v and 3 or 1)end)end end
 function api.show(show)visible=show;panel:SetVisibility(show and 4 or 1);nativeShow(false)end -- LOOK_HIDE2: key 2 hides everything
 function api.tick(editing)
  if #card>0 and card.text then local t=titleText();if t~=card.last then card.last=t;pcall(function()card.text:SetText(FText(t))end)end end
  if not editing then return end
  -- CLAUDE 1720 PHOTO_FRAME: only the sliders / buttons of the open tab are polled (a hidden slider cannot be moved; a value set from
  --  code while its tab is closed - TUM AYARLARI SIFIRLA - is picked up the first time its tab is open). Was ~40 slider reads per tick.
  for key,row in pairs(sliders)do if row.tab==nil or row.tab==current then
   local v=value(key)
   if row.last~=v then
    local first=row.last==nil;row.last=v
    pcall(function()row.vt:SetText(FText(type(row.fmt)=='function'and row.fmt(v)or string.format(row.fmt,v)))end)
    if not first and row.apply then local ok,e=pcall(row.apply);if not ok then status:SetText(FText(tostring(e):match(':%d+: (.+)$')or tostring(e)));log('PHOTO_LOOK '..key..' '..tostring(e))end end
   end
  end end
  for _,row in ipairs(buttons)do if row.tab==nil or row.tab==current then
   local pressed=row.button:IsPressed()
   if row.pressed and not pressed and row.button:IsHovered()then
    local ok,e=pcall(row.action);if ok then status:SetText(FText(''))else status:SetText(FText(tostring(e):match(':%d+: (.+)$')or tostring(e)));log('PHOTO_LOOK '..tostring(e))end
   end
   row.pressed=pressed
  end end
 end
 function api.close()
  for _,d in pairs(lights)do if valid(d.actor)then pcall(function()d.actor:K2_DestroyActor()end)end end;lights={}
  for _,w in ipairs(stickers)do pcall(function()w:RemoveFromParent()end)end;stickers={}
  clearFrame();clearCard();aspect={};nativeShow(true);pcall(function()panel:RemoveFromParent()end)
 end
 log('PHOTO_LOOK v2 ready ('..#tabNames..' sekme)')
 return api
end
return M
