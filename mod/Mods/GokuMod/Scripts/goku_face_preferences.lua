-- FACE_PREFS2 (Claude 2026-11-01, user 10:09 'PD ye de ekleme'): idle face choices for the Page Down list (GokuMod) and the face
-- driver (GokuVisualPreview); both Scripts folders carry this same file. Expression names are goku_face.lua X entries.
local M={path='Mods/GokuVisualPreview/idle_face.txt',value='Auto'}
M.rows={{name='Auto',title='OTOMATIK'},{name='Normal',title='NORMAL'},{name='Smile',title='HAFIF GULUMSE'},{name='Calm',title='SAKIN'},{name='Serious',title='CIDDI'},{name='Angry',title='OFKELI'},{name='Clench',title='DIS SIKMA'},
 {name='Smirk',title='SINSI GULUS'},{name='Confident',title='KENDINDEN EMIN'},{name='Grin',title='SAVAS COSKUSU'},{name='BigSmile',title='GENIS GULUMSE'},{name='CalmSmile',title='SAKIN GULUMSEME'},
 {name='Surprised',title='SASKIN'},{name='Displeased',title='HOSNUTSUZ'},{name='Sad',title='UZGUN'},{name='Wink',title='GOZ KIRP'},{name='EyesClosed',title='GOZLER KAPALI'},
 {name='Furious',title='COK OFKELI'},{name='Pain',title='ACI CEKEN'},{name='Focused',title='KONSANTRE'}}
M.expressions={Normal={'Normal1',0},Smile={'Smile1Smile1',.55},Calm={'Normal1',0},Serious={'Anger1Normal1',.65},Angry={'Anger2Clench3',.75},Clench={'Anger1Clench1',.6},
 Smirk={'Anger1Smile1Flip',.7},Confident={'Anger2Smile1',.7},Grin={'Smile1Clench2Flip',.7},BigSmile={'Smile1Big',.8},CalmSmile={'Calm1Smile',.5},
 Surprised={'Surprise1Normal',.7},Displeased={'Displeasure2',.7},Sad={'Sad1Normal',.7},Wink={'WinkSmile',.85},EyesClosed={'Close2Normal1',.8},
 Furious={'Anger3Clench3',.85},Pain={'CloseLeft1Clench3',.7},Focused={'Close1Clench3',.55}}
local allowed={};for _,r in ipairs(M.rows)do allowed[r.name]=true end
local nextRead=0
function M.get()
 if os.clock()>=nextRead then
  nextRead=os.clock()+.5;local f=io.open(M.path,'r')
  if f then local v=f:read('*l');f:close();if allowed[v]then M.value=v end end
 end
 return M.value
end
function M.set(v)
 assert(allowed[v],'Unknown face choice');local f=io.open(M.path,'w');if not f then return false end;f:write(v..'\n');f:close();M.value=v;nextRead=os.clock()+.5;return true
end
return M
