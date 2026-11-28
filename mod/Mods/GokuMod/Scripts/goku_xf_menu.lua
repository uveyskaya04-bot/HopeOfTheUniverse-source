-- Claude 2026-11-12 job 1424c XF_COSTUMES + job 1424d COSTUME_SCROLL (user 13:36 / 13:37): the F2 grid of the Vegeta-data heroes
-- (Vegeta, Gohan, Trunks, Gogeta, Vegito, Kale, Caulifla, Kefla) is ONE list per form: Original first, then every costume the form
-- supports (Costume1..27 slots, then the cross-form XF<key> outfits of job 1424c) - no 2nd page any more. The grid's 28 card widgets
-- are re-bound: card ci shows entry offset+ci of that list (ci 1..15; goku_costume_scroll keeps 15 visible, wheel / . , scroll);
-- the other cards get a never-supported dummy (hidden). job 1424e: series order + M.locate (open on the worn costume's row).
-- Pure Lua, no hooks.
local M={}
local V
local KEY='VegetaCostumes'
local Scroll;local function sc()if Scroll==nil then local ok,m=pcall(require,'goku_costume_scroll');Scroll=ok and m or false end;return Scroll or nil end
function M.bind(v)V=v end
local function list(form)
 local out={};if not(V and form)then return out end
 local sp=(V.source_profiles or{})[form];if type(sp)~='table'then return out end
 for i,r in ipairs(V.costumes or{})do if type(r.name)=='string'and sp[r.name]then out[#out+1]=i end end
 -- job 1424e: series groups (XENO / SDBH / CRIMSON ... together), Original first (goku_costume_scroll.group)
 local s=sc();if s and s.group then local labels=(V.costume_labels or{})[form]or{}
  local ok,g=pcall(s.group,out,function(k)local r=V.costumes[k];return labels[r.name]or r.title or r.name end,function(k)return V.costumes[k].name=='Original'end)
  if ok and type(g)=='table'then out=g end end
 return out
end
M.list=list
function M.locate(form,name)for i,k in ipairs(list(form))do if V.costumes[k].name==name then return i end end end
local function win()local s=sc();return s and s.window()or 28 end
local function off()local s=sc();return s and s.offset(KEY)or 0 end
local DUMMY={name='-',title=''}
-- card ci of the grid -> (row shown, its own costume index)
function M.view(form,ci,row)
 if ci>win()then return DUMMY,ci end
 local k=list(form)[off()+ci];if not k then return DUMMY,ci end
 return V.costumes[k],k
end
-- click on card i: false = empty card, number = index of the costume in V.costumes
function M.pick(form,i)
 if i>win()then return false end
 local k=list(form)[off()+i];if not k then return false end;return k
end
function M.slot(form,ci)if ci>win()then return nil end;local k=list(form)[off()+ci];return k and V.costumes[k].name or nil end
function M.turn()return false end -- job 1424d: '.' / ',' now scroll the 15-card window (goku_costume_scroll)
-- called at the top of the grid prepare: tells the scroll pass the list length
function M.heading(w,form,set,fam)
 local s=sc();if s then s.setTotal(KEY,#list(form))end
end
return M
