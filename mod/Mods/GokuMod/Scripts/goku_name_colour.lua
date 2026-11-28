-- goku_name_colour.lua - CLAUDE 2610 NAME_COLOUR (user 23.11 19:15 T wheel: 'her formun ismi kendi renginde olsun').
--  Each form card's name label (Caption_<n> / Below_Forms_<n> / Title_<n> / Label_<n> TextBlock on the wheel canvas) takes the colour of
--  the card's own frame: main.lua frameColour(name) = the key that picks Icons/card_frame_<key>.png; RGB below = the solid colour of that
--  png (sampled), sRGB -> linear (FLinearColor). Very dark frame colours are lifted toward white to luminance MIN_Y so the text stays
--  readable (the label's own outline / shadow untouched). Only SetColorAndOpacity of the name labels; badges, tooltip, layout unchanged.
--  Called once per wheel open from main.lua addFormFrames (prepare); one canvas pass, no FindAllOf, colour cached per key.
--  (own file: main.lua is at Lua's 200 main-chunk local limit)
local NameColour={log={}}
local NAME_RGB={gold={255,200,40},red={235,45,45},blue={40,175,255},silver={205,215,232},purple={160,80,240},green={70,210,90},white={255,255,255},
 pink={255,105,190},goku={40,120,255},vegeta={140,60,220},broly={30,130,60},gohan={130,50,200},trunks={255,170,210}}
NameColour.MIN_Y=.22
local NAME_PREFIX={Caption=true,Below_Forms=true,Title=true,Label=true}
local nameLin={}
local function nameColour(key)
 local c=nameLin[key];if c then return c end
 local s=NAME_RGB[key]or NAME_RGB.white;local l={}
 for i=1,3 do local v=s[i]/255;l[i]=v<=.04045 and v/12.92 or((v+.055)/1.055)^2.4 end
 local y=.2126*l[1]+.7152*l[2]+.0722*l[3]
 if y<NameColour.MIN_Y then local t=(NameColour.MIN_Y-y)/(1-y);for i=1,3 do l[i]=l[i]+(1-l[i])*t end end
 c={SpecifiedColor={R=l[1],G=l[2],B=l[3],A=1},ColorUseRule=0};nameLin[key]=c;return c
end
NameColour.colour=nameColour
-- CLAUDE 2611 TIP_TITLE (user 23.11 21:11: 'aciklamadaki form ismi form rengiyle uyumlu degil'): tint() remembers each card's frame key, so the
--  wheel's hover info title (form_radial fillPanel) takes the same colour as the card name (same lift); unknown name -> nil (title stays gold).
NameColour.key={}
NameColour.forName=function(n)local k=NameColour.key[n];if k then return nameColour(k)end end
NameColour.tint=function(canvas,list,tag,frameColour,log)
 local cols={};for _,e in ipairs(list)do cols[e.name]=frameColour(e.name);NameColour.key[e.name]=cols[e.name]end -- CLAUDE 2611: + key per card
 local n,seen=0,{}
 for i=0,canvas:GetChildrenCount()-1 do local c=canvas:GetChildAt(i)
  if c and c:IsValid()then local pre,nm=c:GetFName():ToString():match('^(.-)_(%w+)$')
   if nm and cols[nm]and NAME_PREFIX[pre]and c:GetClass():GetFName():ToString()=='TextBlock'then
    if pcall(function()c:SetColorAndOpacity(nameColour(cols[nm]))end)then n=n+1;seen[#seen+1]=nm..'='..cols[nm]end
   end
  end
 end
 if not NameColour.log[tag]then NameColour.log[tag]=true;log('NAME_COLOUR '..tag..' '..n..' isim: '..table.concat(seen,' '))end
 return n
end
return NameColour
