local M={SECONDS=6}
function M.fraction(age)
 local t=math.max(0,math.min(1,(age or 0)/M.SECONDS))
 return t^.65
end
return M
