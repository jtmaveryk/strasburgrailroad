-- Supply the Sound instance in Edit after permission has been restored or a replacement is ready.
return function(sound, replacement)
	assert(not game:GetService("RunService"):IsRunning())
	assert(sound:IsA("Sound") and sound:GetAttribute("OriginalSoundId") and sound.SoundId == "")
	sound.SoundId = replacement or sound:GetAttribute("OriginalSoundId")
	sound.Playing = sound:GetAttribute("OriginalPlaying") == true
	sound:SetAttribute("OriginalPlaying", nil)
	sound:SetAttribute("OriginalSoundId", nil)
	sound:SetAttribute("SoundFailure", nil)
end
