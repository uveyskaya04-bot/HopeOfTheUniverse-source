-- Temporary native immunity; no permanent god mode.
-- CLAUDE 2904 TRANSFORM_VITALS (user 26.11 'donusum sahnesi boyunca manam veya canim azalmasin' -> all transformation scenes): while a
--  transformation runs, health and Ki never go below the share (value / maximum) they had when it began (a drop is written back, a rise
--  is kept). Shares, not values: the form switch rescales the maxima. Nothing is written at the end.
local M={}
local VITALS={{'HealthPlayer','HealthMaximumPlayer'},{'KiMeter','KiMeterMaximum'}} -- CLAUDE 2904
local function valid(o)
 if not o then return false end
 local ok,v=pcall(function()return o:IsValid()and not o:IsActorBeingDestroyed()end)
 return ok and v
end
local function read(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
function M.new(log)
 local current
 log=log or function()end
 local function restore()
  local old=current;current=nil;if not old then return end
  if (old.fix or 0)>0 then log('TRANSFORM_VITALS '..tostring(old.fix)..' health / Ki drops undone during the transformation (job 2904)')end
  for _,row in ipairs(old.rows)do
   if valid(row.actor)then
    for name,saved in pairs(row.flags)do
     -- Restore only values still owned by this guard.
     if read(row.actor,name)==saved.forced then
      local ok,e=pcall(function()row.actor:SetPropertyValue(name,saved.previous)end)
      if not ok then log('TRANSFORM_IMMUNITY restore '..tostring(e))end
     end
    end
   end
  end
 end
 local function acquire(active)
  if current and current.active==active then return end
  restore();assert(active and valid(active.actor),'Transformation owner unavailable')
  current={active=active,rows={}}
  local seen={}
  local function add(actor)
   if not valid(actor)then return end
   local name=actor:GetFullName();if seen[name]then return end;seen[name]=true
   local row={actor=actor,flags={},vit={}};current.rows[#current.rows+1]=row
   for _,p in ipairs(VITALS)do local c,m=read(actor,p[1]),read(actor,p[2]);if type(c)=='number'and type(m)=='number'and m>0 and c==c then row.vit[p[1]]=math.max(0,math.min(1,c/m))end end -- CLAUDE 2904
   for k,forced in pairs({bCanBeDamaged=false,Invincible=true})do
    local before=read(actor,k)
    if type(before)=='boolean'then
     row.flags[k]={previous=before,forced=forced}
     actor:SetPropertyValue(k,forced)
    end
   end
  end
  local ok,e=pcall(function()
   add(active.actor)
   local ref=read(active.actor,'PlayerReference')
   -- Flight hands damage to its native walking player, never to arbitrary targets.
   if valid(ref)and type(read(ref,'HealthPlayer'))=='number'and ref:GetWorld():GetFullName()==active.actor:GetWorld():GetFullName()then add(ref)end
  end)
  if not ok then restore();error(e)end
 end
 local api={}
 function api.begin(active)acquire(active)end
 function api.ensure(active)
  acquire(active)
  for _,row in ipairs(current.rows)do
   if valid(row.actor)then
    for k,saved in pairs(row.flags)do if read(row.actor,k)~=saved.forced then row.actor:SetPropertyValue(k,saved.forced)end end
    for _,p in ipairs(VITALS)do local want=row.vit and row.vit[p[1]] -- CLAUDE 2904 TRANSFORM_VITALS
     if want then local c,m=read(row.actor,p[1]),read(row.actor,p[2])
      if type(c)=='number'and type(m)=='number'and m>0 then local f=c/m
       if f<want-1e-9 then pcall(function()row.actor:SetPropertyValue(p[1],want*m)end);current.fix=(current.fix or 0)+1
       elseif f>want then row.vit[p[1]]=math.min(1,f)end end end end
   end
  end
 end
 function api.release(active)
  if not active or current and current.active==active then restore()end
 end
 function api.clear()restore()end
 require('goku_travel_guard').listen(api.clear)
 return api
end
return M
