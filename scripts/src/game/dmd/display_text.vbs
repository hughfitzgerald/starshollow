'*******************************************
'  What slides say that the rules do not send
'*******************************************

' Scores named on slides. The points themselves are awarded in mpf/: change both.
Const JDSuperJackpotScore = 4000000		' mpf/modes/jd_multiball
Const JDWinScore = 7500000		' mpf/modes/jd_multiball
Const LoganTotallyBashedScore = 7500000		' mpf/modes/ll_multiball
Const LoganLockedAwayScore = 7500000		' mpf/modes/ll_multiball
Const ReplayScore = 15000000		' mpf/modes/base (player_score{value >= ...})

' The mystery awards: the short name ends the slide's name (mystery_<short>), in the order they are laid out. Which one
' comes up, and what it does, is in mpf/modes/mystery.
Class MysteryAward
	Public Short, Text
End Class
Function NewMysteryAward(short, text)
	Set NewMysteryAward = New MysteryAward
	NewMysteryAward.Short = short
	NewMysteryAward.Text = text
End Function
Dim mysteryAwards : mysteryAwards = Array( _
	NewMysteryAward("eb", "Lite Extra Ball"), _
	NewMysteryAward("ab", "Add-a-Ball"), _
	NewMysteryAward("bs", "Big Score"), _
	NewMysteryAward("ib", "Increase Bonus"), _
	NewMysteryAward("jd", "Jess/Dean MB"), _
	NewMysteryAward("ss", "Small Score"), _
	NewMysteryAward("al", "Advance Logan"), _
	NewMysteryAward("ms", "Medium Score"))

' The letters to choose from for initials, by number. The same as `letters` in mpf/config/media.yaml.
Function AZLookup(idx)
    Dim Values : Values = Array("A","B","C","D","E","F","G","H","I","J","K","L","M","N","O","P","Q","R","S","T","U","V","W","X","Y","Z","0","1","2","3","4","5","6","7","8","9","_")
    Dim Count : Count = UBound(Values) + 1
    Dim WrappedIndex : WrappedIndex = ((idx Mod Count) + Count) Mod Count
    AZLookup = Values(WrappedIndex)
End Function
