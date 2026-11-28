-- UE5 AudioTimeSeconds pauses with the world but ignores global time dilation.
-- Character animations are compensated by tempo; transformation deadlines must match.
local gameplay=StaticFindObject('/Script/Engine.Default__GameplayStatics')
return function(actor)
 return gameplay:GetAudioTimeSeconds(actor)
end
