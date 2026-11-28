local M={}
function M.filtered(catalog,query,mode)
 local rows={};for _,r in ipairs(catalog)do if r.search:find(query,1,true)then rows[#rows+1]=r end end
 local function alpha(a,b)local x,y=a.title:lower(),b.title:lower();if x==y then return a.id<b.id end;return x<y end
 table.sort(rows,function(a,b)
  if mode==1 or mode==2 then
   local x,y=tonumber(a.power),tonumber(b.power)
   if x and not y then return true elseif y and not x then return false end
   if x and y and x~=y then if mode==1 then return x>y else return x<y end end
  end
  return alpha(a,b)
 end)
 return rows
end
return M
