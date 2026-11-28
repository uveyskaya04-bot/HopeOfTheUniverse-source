-- Claude 2026-11-22 job 2390 WING_FORM (user 21:10 'bizim kiyafet menusundeki beyaz kanadin yanina forma gore kanadi ekle (kanat form ile
--  ayni rengi alacak); ayarlarimiza da kanadin boyutunu degistirebilecegimiz ayar ekle'). Pure helpers of goku_wings.lua (no UE calls here):
--  * FORMA GORE wings = the same native feather wings (/Game/Wings/Mesh/SK_Wings + our neutral T_WhiteWingDiffuse) as BEYAZ KANAT, the
--    dynamic material instance gets the current form's aura colour on its own colour parameters (RootColor / TipColor / 2ndUVRootColor /
--    2ndUVTipColor, the same parameters BEYAZ KANAT sets to white). Colour = goku_charge_tint.colorOf (job 2260): the curated aura family
--    colours of our F4 aura (goku_dbsz_aura.forms + goku_shared_aura donors / Broly uniqueNative), i.e. SSJ gold, Blue cyan, Rose pink,
--    God red, UI silver, Broly green ... Unknown form / no hero -> the white of BEYAZ KANAT.
--  * KANAT BOYUTU: Mods/GokuVisualPreview/wing_size.txt (plain factor, x0.1 and up, default x1), written by AYARLAR > OYNANIS > GORSEL >
--    KANAT BOYUTU (GokuKameMenu goku_settings_panel), read every 1 s; scales both of our wings (BEYAZ + FORMA GORE), native wings untouched.
local M={version=2396,SIZE_FILE='Mods/GokuVisualPreview/wing_size.txt',LANG_FILE='Mods/GokuMod/language.txt',
 TUNE_FILE='Mods/GokuVisualPreview/wing_button_offset.txt',MIN=.1,
 -- BEYAZ KANAT: exactly the values goku_wings used before job 2390
 WHITE={RootColor={R=.88,G=.9,B=.94,A=1},['2ndUVRootColor']={R=.88,G=.9,B=.94,A=1},['2ndUVTipColor']={R=1,G=1,B=1,A=1},
  TipColor={R=.95,G=.98,B=1.0,A=1},Brightness=1.12},
 ROOT=.78,ROOT2=.86,TIP=.3,TIP2=.45,BRIGHT=1.2,
 OURS={WHITE=true,FORM=true}}
function M.ours(sel)return M.OURS[sel]==true end
-- 'x1.5' / '1,5' / ' 2 ' -> number; nil / bad / nan / inf / <= 0 -> 1; below MIN -> MIN; no upper limit
function M.parseSize(text)
 local s=tostring(text or''):match('^%s*[xX]?%s*([%d%.,]+)')
 local v=s and tonumber((s:gsub(',','.')))
 if not v or v~=v or v==math.huge or v<=0 then return 1 end
 return math.max(M.MIN,v)
end
-- form -> {r,g,b} with peak 1, or nil (unknown form / no colour data)
function M.colorOf(form,forms,shared,tint)
 if type(form)~='string'or form==''then return nil end
 if not tint then local ok,t=pcall(require,'goku_charge_tint');if ok and type(t)=='table'then tint=t end end
 if not tint or type(tint.colorOf)~='function'then return nil end
 local ok,rgb=pcall(tint.colorOf,form,forms,shared)
 if ok and type(rgb)=='table'and #rgb>=3 then return{rgb[1],rgb[2],rgb[3]}end
end
-- the F4 aura family table that is already loaded in this Lua state (never loads the aura module itself)
function M.auraForms()
 local a=package.loaded['goku_dbsz_aura']or package.loaded['goku_omen_aura']
 if type(a)=='table'and type(a.forms)=='table'then return a.forms end
end
local function mix(c,t)return c+(1-c)*t end
local function lc(r,g,b)return{R=r,G=g,B=b,A=1}end
-- material parameter set: rgb nil -> BEYAZ KANAT (white); else the form colour (root deeper, tip lighter: the feather shading stays)
function M.params(rgb)
 if not rgb then return M.WHITE end
 local r,g,b=rgb[1],rgb[2],rgb[3]
 return{RootColor=lc(r*M.ROOT,g*M.ROOT,b*M.ROOT),['2ndUVRootColor']=lc(r*M.ROOT2,g*M.ROOT2,b*M.ROOT2),
  ['2ndUVTipColor']=lc(mix(r,M.TIP2),mix(g,M.TIP2),mix(b,M.TIP2)),TipColor=lc(mix(r,M.TIP),mix(g,M.TIP),mix(b,M.TIP)),Brightness=M.BRIGHT}
end
M.VECTORS={'RootColor','2ndUVRootColor','2ndUVTipColor','TipColor'}
function M.key(rgb)if not rgb then return'white'end;return string.format('%.3f,%.3f,%.3f',rgb[1],rgb[2],rgb[3])end
-- menu button colour (background tint of the FORMA GORE button = the colour you get)
function M.buttonColor(rgb)if not rgb then return lc(1,1,1)end;return lc(mix(rgb[1],.15),mix(rgb[2],.15),mix(rgb[3],.15))end
function M.parseLang(text)return tostring(text or''):lower():match('^%s*en')and'en'or'tr'end
function M.label(lang)return lang=='en'and'BY FORM'or'FORMA GORE'end
-- optional button offset file 'x=0 y=0' (pixels, added to the default place right of BEYAZ KANAT)
function M.parseOffset(text)
 local t=tostring(text or'')
 local x=tonumber(t:match('[xX]%s*=%s*(%-?[%d%.]+)'))or 0;local y=tonumber(t:match('[yY]%s*=%s*(%-?[%d%.]+)'))or 0
 if x~=x or math.abs(x)>4000 then x=0 end;if y~=y or math.abs(y)>4000 then y=0 end
 return x,y
end
-- Claude 2026-11-22 job 2391 WING_ANCHOR (user 23:35 test of 2390, screenshots: KANAT BOYUTU x0.5 -> 'kucultunce ayaklarima indi' (the wings
--  sat at the hips); x1 white wings cut into the shoulders: 'kanatlari bir tik daha geriye cek ki cok icine girmesin'). Cause: SetRelativeScale3D
--  scales around the WING component's own origin, which is far from the feathers (the wing skeleton's root sits away from the wing roots), so
--  a smaller scale pulled the feathers toward that origin = down to the legs. Fix: the wing-root anchor (mean of the wing skeleton's root-child
--  bones, read once in the component's local space) stays where it is at every size: RelativeLocation = loc0 + (1-k) * R(rot0) * (s0 * anchor),
--  plus BACK cm (job 2394: KANAT KONUMU, default 0) along the character's back, x k, in the attach parent's space. Pure helpers below (UE rotator convention).
M.BACK=0;M.TUNE2_FILE='Mods/GokuVisualPreview/wing_tune.txt' -- job 2394: default 0 (was a fixed 10 cm push)
-- Claude 2026-11-23 job 2394 WING_OFFSET (user 00:17: instead of the fixed push-back a settings row): AYARLAR > OYNANIS > GORSEL > KANAT KONUMU,
--  Mods/GokuVisualPreview/wing_offset.txt = cm (plain number), -50 .. 100, default 0 = the anchored wing root on the back with no extra offset;
--  minus = forward (toward / into the back), plus = backward (away from the back). Scaled with KANAT BOYUTU (x1 = real cm), like the 2391
--  offset. No file yet: an explicit 'back=' in the old wing_tune.txt is taken over once (migration), else 0.
M.OFFSET_FILE='Mods/GokuVisualPreview/wing_offset.txt';M.OFF_MIN=-500;M.OFF_MAX=1000 -- job 2396: x10 (was -50 .. 100)
-- Claude 2026-11-23 job 2396 WING_HEIGHT (user 01:47): KANAT YUKSEKLIGI, Mods/GokuVisualPreview/wing_height.txt = cm, -500 .. 1000, default 0,
--  plus = up, minus = down along the character's up axis (actor up, in the probed parent frame like the back direction), x KANAT BOYUTU.
M.HEIGHT_FILE='Mods/GokuVisualPreview/wing_height.txt'
function M.heightOf(text)if text==nil then return 0 end;return M.parseOffsetCm(text)or 0 end
function M.parseOffsetCm(text)
 local s=tostring(text or''):match('^%s*([%+%-]?[%d%.,]+)')
 local v=s and tonumber((s:gsub(',','.')))
 if not v or v~=v or math.abs(v)==math.huge then return nil end
 return math.max(M.OFF_MIN,math.min(M.OFF_MAX,v))
end
-- offset file text (nil = no file) + old wing_tune.txt text -> cm
function M.offsetOf(offText,tuneText)
 if offText~=nil then return M.parseOffsetCm(offText)or 0 end
 local b=tonumber((tostring(tuneText or''):match('[Bb][Aa][Cc][Kk]%s*=%s*(%-?[%d%.]+)')))
 if b and b==b then return math.max(M.OFF_MIN,math.min(M.OFF_MAX,b))end
 return 0
end
local rad=math.pi/180
-- FRotator {Pitch,Yaw,Roll} -> the three axes of FRotationMatrix
function M.axes(r)
 local P,Y,R=(r.Pitch or 0)*rad,(r.Yaw or 0)*rad,(r.Roll or 0)*rad
 local SP,CP,SY,CY,SR,CR=math.sin(P),math.cos(P),math.sin(Y),math.cos(Y),math.sin(R),math.cos(R)
 return{CP*CY,CP*SY,SP},{SR*SP*CY-CR*SY,SR*SP*SY+CR*CY,-SR*CP},{-(CR*SP*CY+SR*SY),CY*SR-CR*SP*SY,CR*CP}
end
function M.rotate(r,v)local X,Y,Z=M.axes(r);return{X=v.X*X[1]+v.Y*Y[1]+v.Z*Z[1],Y=v.X*X[2]+v.Y*Y[2]+v.Z*Z[2],Z=v.X*X[3]+v.Y*Y[3]+v.Z*Z[3]}end
function M.unrotate(r,w)local X,Y,Z=M.axes(r);return{X=w.X*X[1]+w.Y*X[2]+w.Z*X[3],Y=w.X*Y[1]+w.Y*Y[2]+w.Z*Y[3],Z=w.X*Z[1]+w.Y*Z[2]+w.Z*Z[3]}end
local function sub(a,b)return{X=a.X-b.X,Y=a.Y-b.Y,Z=a.Z-b.Z}end
local function div(a,s)return{X=a.X/((s and s.X~=0 and s.X)or 1),Y=a.Y/((s and s.Y~=0 and s.Y)or 1),Z=a.Z/((s and s.Z~=0 and s.Z)or 1)}end
local function mul(a,s)return{X=a.X*s.X,Y=a.Y*s.Y,Z=a.Z*s.Z}end
-- world point -> attach-parent space (parent socket world location P, rotator Rp, world scale Sp)
function M.toParent(w,P,Rp,Sp)return div(M.unrotate(Rp,sub(w,P)),Sp)end
-- world direction -> parent space (unit length in WORLD cm after the parent's scale)
function M.dirToParent(d,Rp,Sp)return div(M.unrotate(Rp,d),Sp)end
-- the anchor in the component's own unscaled space from the anchor bones' WORLD positions, measured with the current relative
-- loc / rot / scale: x = R(rot)^T (A_parent - loc) / scale
function M.anchorLocal(worlds,P,Rp,Sp,loc,rot,scale)
 if type(worlds)~='table'or #worlds==0 then return nil end
 local s={X=0,Y=0,Z=0}
 for _,w in ipairs(worlds)do local a=M.toParent(w,P,Rp,Sp);s.X=s.X+a.X;s.Y=s.Y+a.Y;s.Z=s.Z+a.Z end
 local n=#worlds;local A={X=s.X/n,Y=s.Y/n,Z=s.Z/n}
 return div(M.unrotate(rot,sub(A,loc)),scale)
end
-- Claude 2026-11-23 job 2393 WING_ANCHOR_SELF (user 00:01 test of 2391: x0.5 / x0.8 wings still at the hips; UE4SS.log 'WING_PLACE no attach
--  parent'): the attach parent is not readable here, so everything is taken from the WING component itself: its world transform
--  (K2_GetComponentLocation / Rotation / Scale) and its own relative rotation / scale. Parent space is implied: Rc = Rp * Rrel and Sc = Sp * Srel
--  (uniform scales), so a WORLD displacement D needs RelativeLocation += Rrel * (Srel / Sc) * Rc^T * D.
-- anchor (component space, unscaled) from the anchor bones' world positions and the component's world transform Lc / Rc / Sc
function M.anchorFromWorld(worlds,Lc,Rc,Sc)
 if type(worlds)~='table'or #worlds==0 then return nil end
 local s={X=0,Y=0,Z=0};for _,w in ipairs(worlds)do s.X=s.X+w.X;s.Y=s.Y+w.Y;s.Z=s.Z+w.Z end
 local n=#worlds;return div(M.unrotate(Rc,{X=s.X/n-Lc.X,Y=s.Y/n-Lc.Y,Z=s.Z/n-Lc.Z}),Sc)
end
-- world displacement D -> relative-location displacement (parent space) using only the component's own transforms
function M.worldToRel(D,Rc,Sc,rrel,srel)
 local l=M.unrotate(Rc,D);local f={X=srel.X/((Sc.X~=0 and Sc.X)or 1),Y=srel.Y/((Sc.Y~=0 and Sc.Y)or 1),Z=srel.Z/((Sc.Z~=0 and Sc.Z)or 1)}
 return M.rotate(rrel,{X=l.X*f.X,Y=l.Y*f.Y,Z=l.Z*f.Z})
end
-- Claude 2026-11-23 job 2395 WING_PROBE (user 01:08 'kanat boyutu ve konumu ayarlari hicbiri calismadi'; UE4SS.log 01:07 'WING_PLACE ...
--  world transform R nil': K2_GetComponentRotation gives nothing in this UE4SS, so 2393 never measured). No world rotation needed: the
--  parent's linear map Mp (relative location -> world) is PROBED: the relative location is nudged by 10 units along X / Y / Z and the
--  component's world location (K2_GetComponentLocation, which works) is read back; columns = (O_i - O_0) / 10. Then the anchor in parent space
--  u = Mp^-1 (W_root - O_0), the component-space anchor x = R(rot)^T u / scale, and the back direction bp = Mp^-1 (-forward) (world cm).
-- solve cols * v = d (cols = {c1,c2,c3} vectors); nil when singular
function M.solve3(cols,d)
 local a,b,c=cols[1],cols[2],cols[3]
 local function det(p,q,r)return p.X*(q.Y*r.Z-q.Z*r.Y)-q.X*(p.Y*r.Z-p.Z*r.Y)+r.X*(p.Y*q.Z-p.Z*q.Y)end
 local D=det(a,b,c);if not D or D~=D or math.abs(D)<1e-9 then return nil end
 return{X=det(d,b,c)/D,Y=det(a,d,c)/D,Z=det(a,b,d)/D}
end
-- probe result -> Mp columns (nil when the nudge did not move the component)
function M.probeCols(O0,Ox,Oy,Oz,step)
 step=step or 10
 if not(O0 and Ox and Oy and Oz)then return nil end
 local cols={sub(Ox,O0),sub(Oy,O0),sub(Oz,O0)}
 for i=1,3 do cols[i]={X=cols[i].X/step,Y=cols[i].Y/step,Z=cols[i].Z/step}end
 if not M.solve3(cols,{X=1,Y=0,Z=0})then return nil end
 return cols
end
-- component-space anchor from the world root point W, the component world location O, Mp columns and the current relative rot / scale
function M.anchorFromProbe(W,O,cols,rot,scale)
 if not(W and O and cols)then return nil end
 local u=M.solve3(cols,sub(W,O));if not u then return nil end
 return div(M.unrotate(rot,u),scale)
end
-- which bones mark the wing roots: the root's children (bone 0 = root); names = {i -> name}, parents = {name -> parent name}
function M.anchorBones(names,parents)
 local root=names[0];local out={}
 for i=1,#names do local n=names[i];if n and parents[n]==root then out[#out+1]=n end end
 if #out==0 and names[1]then out[1]=names[1]end
 return out
end
function M.parseTune(text)
 local b=tonumber((tostring(text or''):match('[Bb][Aa][Cc][Kk]%s*=%s*(%-?[%d%.]+)')))
 if not b or b~=b or math.abs(b)>200 then b=M.BACK end;return b
end
-- placement bookkeeping (numbers only). rec = {l0,s0,r0 = the game's own relative loc / scale / rotation, ax = anchor (component space),
--  bp = back direction (parent space), wl / ws = what we wrote}. cur = {loc,scale,rot}. Returns target {loc,scale}, rec, write?
function M.placeStep(rec,cur,k,back,up)
 local e=1e-3
 local function diff(a,b)return not b or math.abs(a.X-b.X)>e or math.abs(a.Y-b.Y)>e or math.abs(a.Z-b.Z)>e end
 rec=rec or{}
 if not rec.s0 or(rec.ws and diff(cur.scale,rec.ws))then rec.s0={X=cur.scale.X,Y=cur.scale.Y,Z=cur.scale.Z}end -- the game changed it -> new base
 if not rec.l0 or(rec.wl and diff(cur.loc,rec.wl))then rec.l0={X=cur.loc.X,Y=cur.loc.Y,Z=cur.loc.Z};rec.r0=cur.rot end
 rec.r0=rec.r0 or cur.rot
 local s={X=rec.s0.X*k,Y=rec.s0.Y*k,Z=rec.s0.Z*k}
 local l={X=rec.l0.X,Y=rec.l0.Y,Z=rec.l0.Z}
 if rec.ax and k~=1 then local d=M.rotate(rec.r0,mul(rec.ax,rec.s0));l.X=l.X+(1-k)*d.X;l.Y=l.Y+(1-k)*d.Y;l.Z=l.Z+(1-k)*d.Z end
 if rec.bp and back and back~=0 then l.X=l.X+rec.bp.X*back*k;l.Y=l.Y+rec.bp.Y*back*k;l.Z=l.Z+rec.bp.Z*back*k end
 if rec.bu and up and up~=0 then l.X=l.X+rec.bu.X*up*k;l.Y=l.Y+rec.bu.Y*up*k;l.Z=l.Z+rec.bu.Z*up*k end -- job 2396 KANAT YUKSEKLIGI
 local write=diff(cur.scale,s)or diff(cur.loc,l)
 rec.ws,rec.wl=s,l
 return{loc=l,scale=s},rec,write
end
-- back to the game's own placement (native wings): target = l0 / s0
function M.restoreStep(rec)if not rec or not rec.l0 then return nil end;return{loc=rec.l0,scale=rec.s0}end
-- scale bookkeeping (numbers only, keyed by component full name; no UE handles kept):
--  rec = {bx,by,bz = scale without us, sx,sy,sz = what we last wrote}; cur = scale read now; k = factor -> target, rec
--  a scale that differs from what we wrote = the game changed it -> that is the new base
function M.scaleStep(rec,cur,k)
 local e=1e-3
 if not rec then rec={bx=cur.X,by=cur.Y,bz=cur.Z}
 elseif rec.sx and(math.abs(cur.X-rec.sx)>e or math.abs(cur.Y-rec.sy)>e or math.abs(cur.Z-rec.sz)>e)then rec.bx,rec.by,rec.bz=cur.X,cur.Y,cur.Z end
 local t={X=rec.bx*k,Y=rec.by*k,Z=rec.bz*k}
 local write=math.abs(cur.X-t.X)>1e-4 or math.abs(cur.Y-t.Y)>1e-4 or math.abs(cur.Z-t.Z)>1e-4
 rec.sx,rec.sy,rec.sz=t.X,t.Y,t.Z
 return t,rec,write
end
return M
