-- Elapsed active time, never a multiplied stat captured back as a new base.
local M={}
-- Claude 2026-11-01 (user): Broly SSJ6-SSJ10 take the same passive growth
local passive={BrolySSJ=true,BrolySSJ2=true,BrolySSJ3=true,BrolySSJ4=true,BrolySSJ5=true,BrolyFullPowerSSJ=true,BrolyFullPowerSSJ3=true,BrolySSJ6=true,BrolySSJ7=true,BrolySSJ8=true,BrolySSJ9=true,BrolySSJ10=true,BrolyUltraLegendary=true}
local function finite(x)return type(x)=='number'and x==x and math.abs(x)<math.huge end
-- IKARI_RAGE (user 01.11 17:07): Ikari always starts at x10. Its target is the lock-on opponent's power +25% (cap x50,000,000, the target
-- only rises). Broly closes the gap at a speed set by the current health: 75-100% -> the whole gap in 10 min, 50-75% -> 5 min,
-- 25-50% -> 2.5 min, below 25% -> 1 s. The climb is even in log scale (same 'x per second' feel for small and huge gaps); the
-- reached multiplier never drops. 'strong' holds the reached multiplier so fast travel keeps it.
M.CAP=50000000;M.MARGIN=1.25;M.START=10
function M.closeTime(hp)
 if not finite(hp)then return 600 end
 if hp>=.75 then return 600 elseif hp>=.5 then return 300 elseif hp>=.25 then return 150 end
 return 1
end
function M.new()
 local s={form=nil,elapsed=0,strong=0,last=nil,target=0}
 function s:select(form)
  if self.form~=form then self.form=form;self.elapsed=0;self.strong=0;self.target=0;self.last=nil;self.fresh=true end
 end
 function s:value()return math.max(M.START,math.min(M.CAP,self.strong or 0))end
 -- target from 'ratio' = opponent power / our power while our stats reflect multiplier 'applied'
 function s:aim(ratio,applied)
  if self.form~='BrolyIkari'or not finite(ratio)or not finite(applied)or ratio<=0 or applied<=0 then return nil end
  local t=math.min(M.CAP,applied*ratio*M.MARGIN)
  if t>(self.target or 0)then self.target=t end
  return self.target
 end
 function s:challenge(ratio,current)self.fresh=nil;return self:aim(ratio,current)end
 function s:factor()
  if self.form=='BrolyIkari'then return self:value()/10 end
  return passive[self.form]and(1+5*math.min(1,self.elapsed/900))or 1
 end
 function s:tick(now,active,info)
  if not finite(now)then return self:factor()end
  local dt=self.last and math.max(0,math.min(1,now-self.last))or 0;self.last=now
  if active then self.elapsed=self.elapsed+dt end
  if active and self.form=='BrolyIkari'then
   if type(info)=='table'then self:aim(info.ratio,info.applied)end
   local v=self:value();local t=self.target or 0
   if t>v then
    local T=M.closeTime(type(info)=='table'and info.hp or 1)
    v=math.min(t,v*math.exp(math.log(t/M.START)/T*dt));self.strong=v
   end
  end
  return self:factor()
 end
 return s
end
return M
-- Claude 2026-11-12 job 1418b BROLY_UL: passive growth for BrolyUltraLegendary
