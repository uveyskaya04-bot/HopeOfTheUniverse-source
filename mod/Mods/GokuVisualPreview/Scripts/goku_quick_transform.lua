local M={};local quick=false;local started=false
local path='Mods/GokuVisualPreview/quick_transform.txt'
function M.enabled() -- job 1434b SETTINGS_AUDIT: re-read every 2 s (MODU SIFIRLA / no file = SINEMATIK)
 local t=os.clock();if t-(M.at or -10)>=2 or t<(M.at or 0)then M.at=t;local f=io.open(path,'r');local v=false;if f then v=f:read('*l')=='1';f:close()end;quick=v end
 return quick end
function M.start(log)
 if started then return end;started=true
 local f=io.open(path,'r');if f then quick=f:read('*l')=='1';f:close()end
 -- Claude 2026-10-29 (user 17:29): moved from CTRL+END to F6 (no modifier).
 require('goku_keybinds').reg('quickTransform',function()require('goku_travel_guard').queue(function() -- CLAUDE 2650 KEYBINDS (no file = F6)
  local pc=require('UEHelpers').GetPlayerController();if not pc or not pc:IsValid()then return end
  if require('goku_travel_guard').cameraActive()then return end
  local gs=StaticFindObject('/Script/Engine.Default__GameplayStatics');if gs:IsGamePaused(pc)then return end
  quick=not quick;local out=io.open(path,'w');if out then out:write(quick and '1' or '0');out:close()end
  local msg='F6 DONUSUM: '..(quick and 'DOGRUDAN (REPLIK ACIK)'or'SINEMATIK')
  log(msg);StaticFindObject('/Script/Engine.Default__KismetSystemLibrary'):PrintString(pc,(function(s)local ok,L=pcall(require,'goku_lang');return ok and type(L)=='table'and L.L(s)or s end)(msg),true,false,{R=.3,G=.8,B=1,A=1},3,FName('None'))
 end)end)
end
return M
-- job 1366 MOD_ENGLISH: F6 message through goku_lang
