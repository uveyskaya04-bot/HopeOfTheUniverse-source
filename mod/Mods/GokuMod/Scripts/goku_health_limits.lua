-- Patch 1.45: native HealthPlayer/HealthMaximumPlayer are IEEE-754 doubles.
local M={maximum=0x1.fffffffffffffp1023}
local function finite(x)return type(x)=='number'and x==x and math.abs(x)<math.huge end
function M.split(base,factor)
 assert(finite(base)and base>=1 and finite(factor)and factor>0,'Invalid health basis')
 if base<=M.maximum/factor then local full=math.max(1,base*(factor+0.0));assert(finite(full));return full,full,1 end
 -- Represent a theoretical overflow reserve in factor-sized units, never infinity.
 return M.maximum,base,factor
end
function M.expanded(current,previous,newMax)
 assert(finite(current)and finite(previous)and previous>0 and finite(newMax)and newMax>0)
 local bounded=math.max(0,math.min(current,previous))
 if newMax>previous then return newMax-(previous-bounded)end
 return math.min(newMax,bounded)
end
return M
