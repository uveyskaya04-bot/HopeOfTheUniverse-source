-- Claude 2026-11-23 job 2313 NATIVE_PICK (user 01:12: 'diyelim slot 1'de Kamehameha var ama oraya Mana Wave'i eklemek istiyorum ama
--  olmuyor'). Cause (UE4SS.log 23.11 01:12:26 / 01:12:30 'Kamehameha kept in slot 1' + 'native Current_Ki_Selection beam'): our beams
--  live in a native slot only while the game menu is closed; underneath, the slot keeps the native id that was there before (sticky
--  'previous', kame_slot.txt). Choosing Mana Wave ('beam') when 'beam' was that underlying id leaves the slot value unchanged, so the
--  sticky rule ('slot still = previous -> put Kamehameha back') could not tell 'nothing chosen' from 'Mana Wave chosen' and re-applied
--  Kamehameha. Any OTHER native (e.g. Spirit Bomb 'bomb', 01:13:00) already worked.
-- Fix: while the BLAST SELECT page is open, a click on a native skill hex (hex-sized native Button of the Beam_Ki canvas, enabled) for the
--  page's loadout slot (SlotNumber?) clears the sticky / pending choice of every beam runtime for that slot (kamehameha_runtime
--  instance.forget) -> after the menu closes the native skill stays. Picking our card again works as before (it sets a new sticky).
--  Clicks are polled (IsPressed, or hovered + left mouse down), no hooks / keybinds; BACK / tabs / our cards are never counted.
local M={VERSION=2313,GAP=.3}
local function valid(o)local ok,v=pcall(function()return o and o:IsValid()end);return ok and v==true end
local function nameOf(w)local ok,n=pcall(function()return w:GetFName():ToString()end);return ok and n or'?'end
local function classOf(w)local ok,n=pcall(function()return w:GetClass():GetFName():ToString()end);return ok and n or'?'end
local st=nil
M.picks=0
-- native skill hex buttons of the page (same size rule as goku_blast_hex; our Goku* widgets and WBP cards are not Buttons of this canvas)
function M.buttons(menu)
 local out={}
 local canvas;pcall(function()local b=menu:GetPropertyValue('Beam_Ki');if valid(b)then canvas=b:GetParent()end end)
 if not valid(canvas)then return out end
 local H;pcall(function()H=require('goku_blast_hex')end)
 local n=0;pcall(function()n=canvas:GetChildrenCount()end)
 for i=0,n-1 do
  local c;pcall(function()c=canvas:GetChildAt(i)end)
  if valid(c)and classOf(c)=='Button'and not nameOf(c):find('^Goku')then
   local b=H and H.box and H.box(c)
   if b and b[3]>=(H.MINW or 120)and b[3]<=(H.MAXW or 420)and b[4]>=(H.MINH or 100)and b[4]<=(H.MAXH or 380)then out[#out+1]=c end
  end
 end
 return out
end
local function lmbDown(menu)
 local ok,v=pcall(function()local pc=menu:GetOwningPlayer();return pc:IsInputKeyDown({KeyName=FName('LeftMouseButton')})end)
 return ok and v==true
end
function M.picked(menu,button,log)
 local slot;pcall(function()slot=menu:GetPropertyValue('SlotNumber?')end)
 if slot~=1 and slot~=2 and slot~=3 then return false end
 local R;pcall(function()R=require('kamehameha_runtime')end)
 local n=0
 for _,inst in ipairs(R and R.instances or{})do if pcall(inst.forget,slot)then n=n+1 end end
 M.picks=M.picks+1
 if log then log(string.format('NATIVE_PICK %s for loadout slot %d: our beam sticky / pending cleared in %d runtimes (job 2313)',nameOf(button),slot,n))end
 return true
end
-- called every ~50 ms from main.lua while the native menu is open
function M.tick(menu,log,now)
 if not valid(menu)then return end
 now=now or os.clock()
 local name;pcall(function()name=menu:GetFullName()end)
 if not st or st.name~=name or now-st.last>M.GAP or now<st.last then st={name=name,list=M.buttons(menu),was={},last=now,fresh=true}end
 st.last=now
 local down=lmbDown(menu)
 for i,b in ipairs(st.list)do
  local pressed=false
  if valid(b)then
   pcall(function()pressed=b:IsPressed()==true end)
   if not pressed and down then pcall(function()pressed=b:IsHovered()==true end)end
  end
  -- a button already held when the page was (re)opened is not a new click
  if pressed and not st.was[i]and not st.fresh then
   local en=true;pcall(function()en=b:GetIsEnabled()~=false end)
   if en then M.picked(menu,b,log)end
  end
  st.was[i]=pressed
 end
 st.fresh=false
end
function M.reset()st=nil end
return M
