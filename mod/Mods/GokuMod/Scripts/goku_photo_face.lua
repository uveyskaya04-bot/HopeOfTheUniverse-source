-- Temporary morph presets. Native animation and cloth remain frozen while the face refreshes.
local M={rows={
 {title='ORIJINAL'},
 {title='NORMAL'},
 {title='GULUMSE',eyes={'MT_E_Smile1','MT_E_Calm1'},mouth={'LMT_02_Smile1','LMT_03_Smile1'},weight=.75},
 {title='CIDDI',eyes={'MT_E_Anger1','MT_E_Calm1'},weight=.8},
 {title='OFKELI',eyes={'MT_E_Anger3','MT_E_Anger2','MT_E_Anger1'},mouth={'LMT_06_Clench3','LMT_01_Clench1'},weight=.9},
 {title='SASKIN',eyes={'MT_E_Surprise1','MT_E_Surprise3'},mouth={'LMT_00_Normal1'},weight=.6},
 {title='GOZLER KAPALI',eyes={'MT_E_CloseBothEyes1','MT_E_CloseBothEyes2'},mouth={'LMT_02_Smile1'},weight=.8},
 {title='DIS SIKMA',eyes={'MT_E_Anger1'},mouth={'LMT_01_Clench1','LMT_06_Clench3'},weight=.75},
 {title='ALAYCI',eyes={'MT_E_Calm1'},mouth={'LMT_03_Smile1','LMT_02_Smile1'},weight=.8},
 {title='GENIS GULUMSE',eyes={'MT_E_Smile1'},mouth={'LMT_02_Smile2'},weight=.85},
 {title='UZGUN',eyes={'MT_E_Sad1'},mouth={'LMT_07_Displeasure1'},weight=.8},
 {title='SOL GOZ KIRP',eyes={'MT_E_CloseLeftEye1','MT_E_CloseLeftEye2'},mouth={'LMT_02_Smile1'},weight=.8},
 {title='SAG GOZ KIRP',eyes={'MT_E_CloseRightEye1','MT_E_CloseRightEye2'},mouth={'LMT_02_Smile1'},weight=.8},
 {title='BAGIR',eyes={'MT_E_Anger3','MT_E_Anger2'},mouth={'LMT_06_Shout3','LMT_01_Shout1'},weight=.8},
 {title='RAHATSIZ',eyes={'MT_E_Displeasure1'},mouth={'LMT_07_Displeasure1','LMT_01_Clench1'},weight=.8},
 -- FACE_MORE (user 01.11 10:00 'daha fazla yuz animasyonu secenegi'): more DBSZ eye / mouth pairs
 {title='SINSI GULUS',eyes={'MT_E_Anger1'},mouth={'LMT_03_Smile1','LMT_02_Smile1'},weight=.85},
 {title='KENDINDEN EMIN',eyes={'MT_E_Anger2','MT_E_Anger1'},mouth={'LMT_02_Smile1'},weight=.8},
 {title='SAVAS COSKUSU',eyes={'MT_E_Anger1'},mouth={'LMT_05_Smile3','LMT_04_Smile3','LMT_02_Smile2'},weight=.9},
 {title='KAHKAHA',eyes={'MT_E_Smile1','MT_E_Calm1'},mouth={'LMT_03_Smile2','LMT_02_Smile2'},weight=1},
 {title='SASKIN BAGIRIS',eyes={'MT_E_Surprise1','MT_E_Surprise3'},mouth={'LMT_01_Shout1','LMT_06_Shout3'},weight=.8},
 {title='KORKMUS',eyes={'MT_E_Surprise3','MT_E_Surprise1'},mouth={'LMT_07_Displeasure2','LMT_01_Clench1'},weight=.85},
 {title='ACI CEKEN',eyes={'MT_E_CloseLeftEye1','MT_E_CloseRightEye1'},mouth={'LMT_06_Clench3','LMT_01_Clench1'},weight=.9},
 {title='GOZ KAPALI BAGIRIS',eyes={'MT_E_CloseBothEyes1'},mouth={'LMT_06_Shout3','LMT_01_Shout1'},weight=.8},
 {title='SAKIN GULUMSEME',eyes={'MT_E_Calm1'},mouth={'LMT_02_Smile1'},weight=.5},
 {title='HUZUNLU GULUMSEME',eyes={'MT_E_Sad1','MT_E_Calm1'},mouth={'LMT_02_Smile1'},weight=.7},
 {title='SINIRDEN DIS SIKMA',eyes={'MT_E_Anger3','MT_E_Anger2'},mouth={'LMT_05_Clench2','LMT_04_Clench2','LMT_06_Clench3'},weight=.9},
 {title='HAYAL KIRIKLIGI',eyes={'MT_E_Displeasure1'},mouth={'LMT_07_Displeasure2','LMT_07_Displeasure1'},weight=.8},
 {title='GOZ KIRPIP GUL',eyes={'MT_E_CloseRightEye1','MT_E_CloseLeftEye1'},mouth={'LMT_05_Smile3','LMT_03_Smile2'},weight=.85},
 {title='KONSANTRE',eyes={'MT_E_CloseBothEyes2','MT_E_CloseBothEyes1'},mouth={'LMT_01_Clench1'},weight=.75},
 {title='ALAYCI OFKE',eyes={'MT_E_Anger2'},mouth={'LMT_03_Smile2','LMT_02_Smile2'},weight=.85}}}

local function valid(o)return o and o:IsValid()end
local function prop(o,k)local ok,v=pcall(function()return o:GetPropertyValue(k)end);if ok then return v end end
local function each(a,fn)
 if not a then return end
 if type(a)=='table'then for _,v in pairs(a)do fn(v)end;return end
 a:ForEach(function(_,v)local ok,x=pcall(function()return v:get()end);fn(ok and x or v)end)
end
function M.new(pc,log)
 local state={index=1};local candidates={}
 local pawn=pc:K2_GetPawn()
 if valid(pawn)then
  for _,k in ipairs({'Mesh','VisualMesh'})do local c=prop(pawn,k);if valid(c)then candidates[#candidates+1]=c end end
 end
 for _,c in ipairs(candidates)do
  local sk=prop(c,'SkeletalMesh');local name=valid(sk)and sk:GetFullName()or ''
  if name:find('/Game/Goku',1,true)then
   local names={}
   each(prop(sk,'MorphTargets'),function(m)
    if valid(m)then local n=m:GetFName():ToString();if n:find('^MT_E_')or n:find('^LMT_')then names[n]=true end end
   end)
   if next(names)then state.component=c;state.names=names;state.saved={}
    for n in pairs(names)do state.saved[n]=c:GetMorphTarget(FName(n))or 0 end
    break
   end
  end
 end
 local choices={}
 for i,row in ipairs(M.rows)do
  local available=i<=2
  if not available and state.names then for _,list in ipairs({row.eyes or{},row.mouth or{}})do for _,n in ipairs(list)do if state.names[n]then available=true end end end end
  if available then choices[#choices+1]=row end
 end
 local api={}
 function api.label()return state.component and choices[state.index].title or 'BU MODELDE YOK' end
 local function freezeFace()
  if state.owned then return end
  local c=state.component
  state.pause=prop(c,'bPauseAnims');local tick=prop(c,'PrimaryComponentTick');state.tickPaused=tick and tick.bTickEvenWhenPaused or false
  state.clothPaused=c:IsClothingSimulationSuspended();state.owned=true
  c:SetPropertyValue('bPauseAnims',true);c:SuspendClothingSimulation();c:SetTickableWhenPaused(true)
 end
 local function apply()
  local c=state.component;if not valid(c)then return end
  freezeFace();local row=choices[state.index];local values={}
  if state.index==1 then values=state.saved
  else
   for _,list in ipairs({row.eyes or {},row.mouth or {}})do
    for _,n in ipairs(list)do if state.names[n]then values[n]=row.weight or 1;break end end
   end
  end
  for n in pairs(state.names)do c:SetMorphTarget(FName(n),values[n]or 0,false)end
  -- CLAUDE FACE_FIX: the KARAKTERIM render copies (SkeletalMeshActor props wearing the same mesh) show the same face
  pcall(function()local sk=prop(c,'SkeletalMesh');local want=valid(sk)and sk:GetFullName();if not want then return end
   for _,a in ipairs(FindAllOf('SkeletalMeshActor')or{})do local cc=valid(a)and prop(a,'SkeletalMeshComponent')
    if valid(cc)then local m=prop(cc,'SkeletalMesh');if valid(m)and m:GetFullName()==want then for n in pairs(state.names)do cc:SetMorphTarget(FName(n),values[n]or 0,false)end end end end end)
 end
 function api.cycle(delta)
  if not state.component then return end
  state.index=(state.index-1+delta)%#choices+1;apply()
 end
 function api.close(travel)
  local c=state.component;if travel or not state.owned or not valid(c)then state.component=nil;return end
  for n,v in pairs(state.saved)do c:SetMorphTarget(FName(n),v,false)end
  c:SetPropertyValue('bPauseAnims',state.pause);c:SetTickableWhenPaused(state.tickPaused)
  if not state.clothPaused then c:ResumeClothingSimulation()end
  state.component=nil
 end
 return api
end
return M
