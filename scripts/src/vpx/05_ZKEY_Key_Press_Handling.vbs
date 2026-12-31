
'*******************************************
'  ZKEY: Key Press Handling
'*******************************************
' RulesKeyDown and RulesKeyUp (game/rules.vbs) report the keys to the rules, move the flippers and
' nudge the table. Here are only the sounds, the plunger and the shot tester.

Sub Table1_KeyDown(ByVal keycode)
	' The rules' credits mode refuses a start or add-player press with no credit.
	RulesKeyDown keycode

	' Debug shot tester (ZTST): 2 = blocker posts, W/E/R/Y/U/I/P/A/S/F/G = shots
	DebugShotTableKeyDownCheck keycode

	If keycode = 18 Then KickBall ActiveBall, 0, 35.1, 0, 0 ' Kick the ball to the skillshot
	' If keycode = 18 Then KickBall ActiveBall, 0, 35.7, 0, 0 ' Kick the ball to the bonus lanes


	'Plunger
	If keycode = PlungerKey Then
		Plunger.Pullback
		SoundPlungerPull
	End If

	'Nudging - RulesKeyDown does the nudge, here is only the sound
	If keycode = LeftTiltKey Then
		SoundNudgeLeft
	End If
	If keycode = RightTiltKey Then
		SoundNudgeRight
	End If
	If keycode = CenterTiltKey Then
		SoundNudgeCenter
	End If
	If keycode = MechanicalTilt Then
		SoundNudgeCenter()
	End If

	'Coin / start sounds
	If keycode = StartGameKey Then SoundStartButton
	If keycode = AddCreditKey Or keycode = AddCreditKey2 Then
		Select Case Int(Rnd * 3)
			Case 0 : PlaySound ("Coin_In_1"), 0, CoinSoundLevel, 0, 0.25
			Case 1 : PlaySound ("Coin_In_2"), 0, CoinSoundLevel, 0, 0.25
			Case 2 : PlaySound ("Coin_In_3"), 0, CoinSoundLevel, 0, 0.25
		End Select
	End If
End Sub


Sub Table1_KeyUp(ByVal keycode)
	RulesKeyUp keycode

	DebugShotTableKeyUpCheck keycode

	If keycode = PlungerKey Then
		Plunger.Fire
		' PlungerHasBall is maintained by RulesBallAt and RulesBallLeaves.
		' Do NOT use s_Trigger1.BallCntOver here - that is a Kicker
		' property and this table's plunger switch is a Trigger.
		If PlungerHasBall Then
			SoundPlungerReleaseBall()
		Else
			SoundPlungerReleaseNoBall()
		End If
	End If
End Sub
