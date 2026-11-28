-- Visual-only native UDS preview. No sky tick, weather transition, date or delegate calls.
local Plan=require('goku_photo_environment_plan')
local M={};local keep;local serial=0
local function valid(o)return o and o:IsValid()end
local function prop(o,k)return o:GetPropertyValue(k)end
local function method(o,n,...)return o[n](o,...)end
local function unwrap(v)local ok,x=pcall(function()return v:get()end);if ok then return x end;return v end
local function copy(v,t)
 if type(t)=='table'then
  local out={};if type(v)=='table'then for i,x in ipairs(v)do out[i]=copy(x,t.array)end
  else v:ForEach(function(_,x)out[#out+1]=copy(unwrap(x),t.array)end)end;return out
 elseif t=='number'or t=='boolean'then assert(type(v)==t,'Native environment property type mismatch');return v
 elseif t=='string'then return type(v)=='string'and v or v:ToString()
 else local out={};for k in t:gmatch('.')do out[k]=assert(tonumber(v[k]),'Invalid native vector field')end;return out end
end
local function capture(o,plan)
 local s={};for k,t in pairs(plan)do local ok,v=pcall(function()return copy(prop(o,k),t)end);assert(ok,'Native environment snapshot '..k..': '..tostring(v));s[k]=v end;return s
end
local function restore(o,s,log)
 for k,v in pairs(s)do local ok,e=pcall(function()o:SetPropertyValue(k,v)end);if not ok then log('PHOTO_ENV restore '..k..' '..tostring(e))end end
end
M.weather={{title='ACIK',name='Clear_Skies'},{title='AZ BULUTLU',name='Partly_Cloudy'},{title='BULUTLU',name='Cloudy'},{title='KAPALI',name='Overcast'},{title='SISLI',name='Foggy'},{title='HAFIF YAGMUR',name='Rain_Light'},{title='YAGMUR',name='Rain'},{title='FIRTINA',name='Rain_Thunderstorm'},{title='HAFIF KAR',name='Snow_Light'},{title='KAR',name='Snow'},{title='TIPI',name='Snow_Blizzard'}}
local skyCalls={'Cache Properties','Update Active Variables','Update Directional Light Rotations'}
local particleCalls={'Update Active Rain Parameters','Update Active Snow Parameters','Update Active Dust Parameters','Update Active Wind Debris Parameters'}
function M.new(pc,log)
 local world=pc:GetWorld():GetFullName();local sky,weather
 for _,o in ipairs(FindAllOf('Ultra_Dynamic_Sky_C')or{})do if valid(o)and o:GetWorld():GetFullName()==world and not o:GetFullName():find('Default__',1,true)then sky=o;break end end
 if not sky then return{available=false,close=function()end}end
 for _,o in ipairs(FindAllOf('Ultra_Dynamic_Weather_C')or{})do if valid(o)and o:GetWorld():GetFullName()==world and not o:GetFullName():find('Default__',1,true)then weather=o;break end end
 -- Owned tables include all 873 primitive/vector/cache-array properties. DateTime,
 -- timers, multicast delegates and the persistent ubergraph frame are never accessed.
 local original=capture(sky,Plan.Ultra_Dynamic_Sky);local weatherOriginal=weather and capture(weather,Plan.Ultra_Dynamic_Weather)
 local originalLocal=weather and prop(weather,'Local Weather State');if weather and not valid(originalLocal)then weather=nil;weatherOriginal=nil end
 -- The optional source library can be collected after preload. Never dereference
 -- its Outer here: UE4SS GetOuter on a null UObject is a native crash, not a Lua error.
 if not valid(keep)then
  local class=StaticFindObject('/Script/Engine.ObjectLibrary')
  assert(valid(class),'Photo environment retention class unavailable')
  local outer=class:GetOuter();assert(valid(outer),'Photo environment retention owner unavailable')
  -- Engine package lifetime avoids retaining a previous gameplay world across travel.
  keep=StaticConstructObject(class,outer,FName('GokuPhotoEnvironmentRetention'),0x80,0,false,false,nil)
  assert(valid(keep),'Photo environment retention unavailable')
 end
 local particleActivity={}
 if weather then for _,n in ipairs({'Rain_Particles','Snow_Particles','Dust_Particles','Wind_Debris_Particles'})do local c=prop(weather,n);if valid(c)then particleActivity[#particleActivity+1]={component=c,active=c:IsActive()}end end end
 local refs={};if valid(originalLocal)then refs[#refs+1]=originalLocal end;keep:SetPropertyValue('Objects',refs)
 local api={available=true,weatherAvailable=weather~=nil,hour=original['Time of Day']/100,changed=false}
 local function renderSky(recache)
  local tick=prop(sky,'Current Tick Set');local override=prop(sky,'Override with New Changes');local filling=prop(sky,'Filling Starting Cache')
  local ok,e=pcall(function()
   if recache then sky:SetPropertyValue('Filling Starting Cache',true);method(sky,skyCalls[1])end
   sky:SetPropertyValue('Override with New Changes',true)
   for i=0,2 do sky:SetPropertyValue('Current Tick Set',i);method(sky,skyCalls[2]);method(sky,skyCalls[3])end
  end)
  sky:SetPropertyValue('Current Tick Set',tick);sky:SetPropertyValue('Override with New Changes',override);sky:SetPropertyValue('Filling Starting Cache',filling)
  if not ok then error(e)end
 end
 local function renderWeather(recache)
  if not weather then return end
  local filling=prop(weather,'Filling Starting Cache')
  local ok,e=pcall(function()
   if recache then weather:SetPropertyValue('Filling Starting Cache',true);method(weather,'Cache Properties')end
   method(weather,'Update Material Effect Parameters')
   for _,n in ipairs(particleCalls)do method(weather,n)end
   for _,n in ipairs({'Rain_Particles','Snow_Particles','Dust_Particles','Wind_Debris_Particles'})do local c=prop(weather,n);if valid(c)then method(weather,'Set Shared Weather Particle Parameters',c)end end
  end)
  weather:SetPropertyValue('Filling Starting Cache',filling);if not ok then error(e)end
 end
 function api.time(hour)
  assert(type(hour)=='number'and hour==hour and hour>=0 and hour<24,'Saat 0 ile24 arasinda olmali')
  api.changed=true;sky:SetPropertyValue('Time of Day',hour*100);api.hour=hour;renderSky(true)
 end
 function api.setWeather(index)
  if not weather then return false end
  local row=assert(M.weather[index]);local p='/Game/UltraDynamicSky/Blueprints/Weather_Effects/Weather_Presets/'..row.name
  local obj=StaticFindObject(p..'.'..row.name)
  if not valid(obj)then obj=StaticFindObject('/Script/AssetRegistry.Default__AssetRegistryHelpers'):GetAsset({ObjectPath=FName(p..'.'..row.name),PackageName=FName(p),PackagePath=FName(p:match('(.+)/[^/]+$')),AssetName=FName(row.name),AssetClass=FName('UDS_Weather_Settings_C')})end
  assert(valid(obj),'Native hava onayari bulunamadi')
  serial=serial+1;local preview=StaticConstructObject(obj:GetClass(),keep,FName('GokuPhotoWeather'..serial),0,0,false,false,obj);assert(valid(preview),'Photo weather copy unavailable')
  api.changed=true;refs[2]=preview;keep:SetPropertyValue('Objects',refs)
  -- Only the owned preset copy is used for rendering. Original weather state,
  -- transition progress, overrides, random weather and quest timers stay untouched.
  weather:SetPropertyValue('Local Weather State',preview)
  sky:SetPropertyValue('Cloud Coverage',math.max(0,math.min(10,prop(preview,'Cloud Coverage')))*.3)
  sky:SetPropertyValue('Fog',prop(preview,'Fog'));sky:SetPropertyValue('Dust Amount',prop(preview,'Dust')/10)
  renderWeather(true);renderSky(true)
  for _,name in ipairs({'Rain_Particles','Snow_Particles','Dust_Particles','Wind_Debris_Particles'})do
   local c=prop(weather,name);if valid(c)and c:IsActive()then pcall(function()c:AdvanceSimulation(60,1/60)end)end
  end
  return true
 end
 function api.close(travel)
  if not travel and api.changed and valid(sky)and sky:GetWorld():GetFullName()==world then
   if weather and valid(weather)then
    local restored,why=pcall(function()weather:SetPropertyValue('Local Weather State',originalLocal)end);if not restored then log('PHOTO_ENV local state restore '..tostring(why))end;restore(weather,weatherOriginal,log)
    local ok,e=pcall(function()renderWeather(false)end);if not ok then log('PHOTO_ENV render restore '..tostring(e))end
    restore(weather,weatherOriginal,log)
    for _,row in ipairs(particleActivity)do if valid(row.component)then local ok,e=pcall(function()row.component:SetActive(row.active,false)end);if not ok then log('PHOTO_ENV particle restore '..tostring(e))end end end
   end
   restore(sky,original,log);local ok,e=pcall(function()renderSky(false)end);if not ok then log('PHOTO_ENV sky restore '..tostring(e))end;restore(sky,original,log)
  end
  keep:SetPropertyValue('Objects',{});sky=nil;weather=nil;original=nil;weatherOriginal=nil
 end
 return api
end
return M
