'*****************************************************************************************************
' The table's parts, driven by the ROM
'*****************************************************************************************************
' The rules, scores, lights, sound choices, slides and all decisions about balls run in a PinMAME ROM. This
' file is the wiring of a real machine: switches go to the ROM, and a coil the ROM names moves its part.
' link.vbs, before this, carries the messages both ways.

Dim RomCtl, RomRunning, RomSpoke, RomTilted, RomGameOn, RomPlayer, RomPlayers, RomDebugOn, RomI
RomRunning = False : RomSpoke = False : RomTilted = False : RomGameOn = False : RomPlayer = 0 : RomPlayers = 0 : RomDebugOn = False

'********************* What the ROM has told us *********************
Dim RomVars, RomPlayerVars(4), RomLightNames, KeyName(255)
Set RomVars = CreateObject("Scripting.Dictionary") : Set RomLightNames = CreateObject("Scripting.Dictionary")
For RomI = 0 To 4 : Set RomPlayerVars(RomI) = CreateObject("Scripting.Dictionary") : Next

Function RomVar(name)			' a machine variable
	RomVar = 0 : If RomVars.Exists(name) Then RomVar = RomVars(name)
End Function
Function RomPlayerVar(player, name)	' player counts from 1; RomPlayer is the one whose turn it is
	RomPlayerVar = 0 : If RomPlayerVars(player).Exists(name) Then RomPlayerVar = RomPlayerVars(player)(name)
End Function
Sub RomDebug(name, message)
	If RomDebugOn Then Debug.Print name & ": " & message
End Sub

'********************* Things to do a little later *********************
Dim RomWaiting : Set RomWaiting = CreateObject("Scripting.Dictionary")
Sub RomLater(name, callback, arg, ms)
	If RomWaiting.Exists(name) Then RomWaiting.Remove name
	RomWaiting.Add name, Array(GameTime + ms, callback, arg)
End Sub
Sub RomCancel(name)
	If RomWaiting.Exists(name) Then RomWaiting.Remove name
End Sub
Sub RomWaitTick()
	Dim k, d, r : If RomWaiting.Count = 0 Then Exit Sub
	For Each k In RomWaiting.Keys
		If RomWaiting.Exists(k) Then
			d = RomWaiting(k)
			If d(0) <= GameTime Then RomWaiting.Remove k : r = GetRef(d(1))(d(2))
		End If
	Next
End Sub

'********************* Switches *********************
' PinMAME looks at a switch now and then, so a switch stays closed (or open) for at least SwHoldMs; hits that come faster wait their turn.
Const SwHoldMs = 12
Dim RomSwitch, SwLevel(95), SwShown(95), SwSince(95), SwPulses(95), SwBusy
Set RomSwitch = CreateObject("Scripting.Dictionary") : Set SwBusy = CreateObject("Scripting.Dictionary")
For RomI = 0 To 95 : SwLevel(RomI) = False : SwShown(RomI) = False : SwSince(RomI) = -1000 : SwPulses(RomI) = 0 : Next

Sub SwSet(name, closed)
	Dim n : If Not RomSwitch.Exists(name) Then Exit Sub
	n = RomSwitch(name)
	If closed And Not SwLevel(n) Then SwPulses(n) = SwPulses(n) + 1
	SwLevel(n) = closed : SwBusy(n) = True : SwStep n
End Sub
Sub SwPulse(name) : SwSet name, True : SwSet name, False : End Sub
Sub SwShow(n, closed)
	SwShown(n) = closed : SwSince(n) = GameTime : RomCtl.Switch(n) = closed
End Sub
Sub SwStep(n)
	If Not RomSpoke Then Exit Sub		' PinMAME forgets switches set while it is still starting
	If GameTime - SwSince(n) < SwHoldMs Then Exit Sub
	If SwShown(n) Then
		If SwPulses(n) > 0 Or Not SwLevel(n) Then SwShow n, False Else SwBusy.Remove n
	ElseIf SwPulses(n) > 0 Then
		SwPulses(n) = SwPulses(n) - 1 : SwShow n, True
	Else
		SwBusy.Remove n
	End If
End Sub
Sub SwTick()
	Dim n : If SwBusy.Count = 0 Then Exit Sub
	For Each n In SwBusy.Keys : SwStep n : Next
End Sub

' what a ball does by itself where it crosses a switch (called by the _Hit subs at the end of the tables)
Dim LaneBall : LaneBall = Null		' the ball in the plunger lane
Sub RomBallAt(name, ball)
	If RomPlayers > 0 Then RomDof name & "_active"
	Select Case name
		Case "s_Trigger1" : Set LaneBall = ball : PlungerHasBall = True
		Case "s_LeftInlane" : leftInlaneSpeedLimit ball
		Case "s_RightInlane" : rightInlaneSpeedLimit ball
		Case "s_enter_left_ramp" : EnterLeftRampListener Array(Null, ball)
		Case "s_complete_left_ramp" : CompleteLeftRampListener Array(Null, ball)
		Case "s_enter_right_ramp" : EnterRightRampListener Array(Null, ball)
		Case "s_complete_right_ramp" : CompleteRightRampListener Array(Null, ball)
	End Select
	If RomTilted Or Not RomGameOn Then Exit Sub
	Select Case name		' slings and bumpers answer their own switch
		Case "s_LeftSlingShot" : LeftSlingshotAction Array(1, ball)
		Case "s_RightSlingShot" : RightSlingshotAction Array(1, ball)
		Case "s_TopSlingShot" : TopSlingshotAction Array(1, ball)
		Case "s_Bumper1" : Bumper1Action Array(1, ball)
		Case "s_Bumper5" : Bumper5Action Array(1, ball)
	End Select
End Sub
Sub RomBallLeaves(name)
	If RomPlayers > 0 Then RomDof name & "_inactive"
	If name = "s_Trigger1" Then LaneBall = Null : PlungerHasBall = False
End Sub

'********************* Coils *********************
Sub RomKick(kicker, angle, force)
	If kicker.BallCntOver = 0 Then Exit Sub
	SoundSaucerKick 1, kicker
	kicker.Kick angle, force
End Sub
' A kicker that is switched off with a ball in it never tells when the ball leaves. So that is left undone; the ROM asks again when it is empty
Sub RomKickerOn(kicker, isOn)
	If isOn Or kicker.BallCntOver = 0 Then kicker.Enabled = isOn
End Sub
Dim ScoopUp, LocksToSubway, RampKickerOut, DropKickerLeft
ScoopUp = False : LocksToSubway = False : RampKickerOut = False : DropKickerLeft = False

Sub RomCoil(n, ms)		' ms 65535: switched on until further notice, 0: switched off
	Dim isOn : isOn = (ms > 0)
	Select Case RomCoilName(n)
		' ---- balls
		Case "c_trough_eject" : If swTrough1.BallCntOver > 0 Then swTrough1.kick 90, 10 : RandomSoundBallRelease swTrough1
		Case "c_balldevice_plunger_eject"
			If IsObject(LaneBall) Then KickBall LaneBall, 0, 45, 0, 0 : SoundPlungerPull : SoundPlungerReleaseBall()
		Case "c_scoop_up" : ScoopUp = isOn
		Case "c_balldevice_scoop_eject"
			If ScoopUp Then RomKick s_VUK1, 85, 100 Else RomKick s_VUK1, -19, 50		' up to the captive ball spot, or back into play
		Case "c_drop_kicker_left" : DropKickerLeft = isOn
		Case "c_balldevice_drop_target_kicker_eject"
			If DropKickerLeft Then RomKick s_DropTargetKicker, 180, 10 Else RomKick s_DropTargetKicker, -110, 10
		Case "c_balldevice_hidden_upper_right_kicker_eject" : RomKick s_HiddenUpperRightKicker, 160, 15
		Case "c_lock1_on" : RomKickerOn s_Lock1, isOn
		Case "c_lock2_on" : RomKickerOn s_Lock2, isOn
		Case "c_locks_to_subway" : LocksToSubway = isOn
		Case "c_balldevice_lock1_eject"
			If LocksToSubway Then s_Lock1.Kick 173, 10 Else s_Lock1.Kick 262.5, 50
		Case "c_balldevice_lock2_eject"
			If LocksToSubway Then s_Lock2.Kick 173, 10 Else s_Lock2.Kick 262.5, 50
		Case "c_balldevice_subway_trough_eject" : s_subway_trough_kicker.Kick 128, 30
		Case "c_ramp_kicker_out" : RampKickerOut = isOn
		Case "c_balldevice_captive_ramp_kicker_eject"
			If RampKickerOut Then RomKick s_CaptiveRampKicker, -90, 70 Else RomKick s_CaptiveRampKicker, -167, 22		' out to the left scoop, or up to the captive ball spot
		Case "c_captive_upper_on" : RomKickerOn s_CaptiveRampUpperKicker, isOn
		Case "c_balldevice_captive_ramp_upper_kicker_eject" : RomKick s_CaptiveRampUpperKicker, -160, 45
		Case "c_balldevice_drain_subway_kicker_eject" : RomKick s_DrainSubwayKicker, 8, 85
		Case "c_drain_subway_gate" : DrainSubwayGate.Collidable = Not isOn
		Case "c_drain_to_subway" : If Drain.BallCntOver > 0 Then Drain.kick 93, 10
		' ---- diverters, gates, magnet, knocker
		Case "c_ramp_diverter" : RampDiverterAction isOn
		Case "c_subway_diverter" : SubwayDiverterAction isOn
		Case "c_captive_diverter" : CaptiveDiverterAction isOn
		Case "c_left_orbit_diverter" : LeftOrbitDiverterAction isOn
		Case "c_right_orbit_diverter" : RightOrbitDiverterAction isOn
		Case "c_skillshot_diverter" : SkillshotDiverterAction isOn
		Case "c_orbit_gate" : OrbitGateAction isOn
		Case "c_orbit_gate2" : OrbitGate2Action isOn
		Case "c_magnet" : GrabMagnetAction isOn
		Case "c_knocker" : KnockerSolenoid
		' ---- drop targets: 0 raises, 1 drops, 3 and 4 keep it up or let it go
		Case "c_dt1_up" : DT1Callback 0
		Case "c_dt1_down" : DT1Callback 1
		Case "c_dt2_up" : DT2Callback 0
		Case "c_dt2_down" : DT2Callback 1
		Case "c_dt2_keep_up" : If isOn Then DT2Callback 3 Else DT2Callback 4
		Case "c_dt3_up" : DT3Callback 0
		Case "c_dt3_down" : DT3Callback 1
		Case "c_dt4_up" : DT4Callback 0
		Case "c_dt4_down" : DT4Callback 1
		Case "c_dt5_up" : DT5Callback 0
		Case "c_dt5_down" : DT5Callback 1
		Case "c_dt6_up" : DT6Callback 0
		Case "c_dt6_down" : DT6Callback 1
		Case "c_dt7_up" : DT7Callback 0
		Case "c_dt7_down" : DT7Callback 1
		Case "c_dt8_up" : DT8Callback 0
		Case "c_dt8_down" : DT8Callback 1
		' ---- the relay for flippers, slings and bumpers
		Case "c_game_on" : RomGameOn = isOn
			If isOn Then
				Bumper1Enabled Null : Bumper5Enabled Null
			Else
				Bumper1Disabled Null : Bumper5Disabled Null
				RomFlip True, False : RomFlip False, False
			End If
	End Select
End Sub

'********************* Trough *********************
' Balls roll on by themselves, a tenth of a second after the last one moved, as they do down a real trough. The ROM sees five switches there and the drain's.
' While the captive ball is loose a ball stays in the drain a little longer, because the ROM may want it to go down the subway.
Const DrainWaitMs = 100, DrainWaitCaptiveMs = 900
Dim DrainSince : DrainSince = 0
Sub swTrough1_Hit() : SwSet "s_trough1", True : UpdateTrough : End Sub
Sub swTrough1_UnHit() : SwSet "s_trough1", False : UpdateTrough : End Sub
Sub swTrough2_Hit() : SwSet "s_trough2", True : UpdateTrough : End Sub
Sub swTrough2_UnHit() : SwSet "s_trough2", False : UpdateTrough : End Sub
Sub swTrough3_Hit() : SwSet "s_trough3", True : UpdateTrough : End Sub
Sub swTrough3_UnHit() : SwSet "s_trough3", False : UpdateTrough : End Sub
Sub swTrough4_Hit() : SwSet "s_trough4", True : UpdateTrough : End Sub
Sub swTrough4_UnHit() : SwSet "s_trough4", False : UpdateTrough : End Sub
Sub swTrough5_Hit() : SwSet "s_trough5", True : UpdateTrough : End Sub
Sub swTrough5_UnHit() : SwSet "s_trough5", False : UpdateTrough : End Sub
Sub Drain_Hit()
	SwSet "s_drain_company", DrainHasCompany() : SwSet "s_drain", True : DrainSince = GameTime
	If RomPlayers > 0 Then RandomSoundDrain Drain : RomDof "ball_drain"
	UpdateTrough
End Sub
Sub Drain_UnHit() : SwSet "s_drain", False : SwSet "s_drain_company", False : UpdateTrough : End Sub
Sub UpdateTrough() : RomLater "trough", "TroughRolls", Null, 100 : End Sub
Function TroughRolls(arg)
	Dim wait : TroughRolls = Null
	If swTrough1.BallCntOver = 0 Then swTrough2.kick 57, 10
	If swTrough2.BallCntOver = 0 Then swTrough3.kick 57, 10
	If swTrough3.BallCntOver = 0 Then swTrough4.kick 57, 10
	If swTrough4.BallCntOver = 0 Then swTrough5.kick 57, 10
	If Drain.BallCntOver = 0 Then Exit Function
	SwSet "s_drain_company", DrainHasCompany()
	If swTrough5.BallCntOver > 0 Then Exit Function
	wait = DrainWaitMs : If RomPlayers > 0 And RomVar("captive_ball_captive") = 0 Then wait = DrainWaitCaptiveMs
	If GameTime - DrainSince >= wait Then Drain.kick 57, 10 Else RomLater "trough", "TroughRolls", Null, 50
End Function

'********************* What the ROM says *********************
Dim MsgVolume(1023), MsgAction(1023), MsgExpire(1023), MsgPriority(1023), MsgMode(1023)
Sub RomMessage(id, args)
	Dim kw, k, p, v, name : name = MsgName(id)
	If Not RomSpoke Then		' it is up: now it can be told where the balls are
		RomSpoke = True
		For k = 1 To 95 : If SwLevel(k) Then SwBusy(k) = True : SwPulses(k) = 1
		Next
	End If
	Select Case MsgKind(id)
		Case mSoundPlay : PlaySound MsgFile(id), MsgLoops(id), MsgVolume(id), 0, 0, 0, 0, 0, 0
		Case mSoundStop : StopSound MsgFile(id)
		Case mWidget : If IsObject(DmdPlayer) Then DmdPlayer.PlayWidget name, MsgMode(id), "", MsgPriority(id), MsgExpire(id)
		Case mSlide
			If Not IsObject(DmdPlayer) Then Exit Sub
			Set kw = CreateObject("Scripting.Dictionary")
			For Each k In args.Keys : kw(KeyName(k)) = args(k) : Next
			If kw.Exists("award") Then kw("label") = kw("award")		' what the high score slides call it
			DmdPlayer.PlaySlide name, MsgMode(id), "", MsgAction(id), MsgExpire(id), MsgPriority(id), kw
		Case mEvent
			RomDof name
			Select Case name
				Case "game_started" : RomTilted = False
				Case "game_ended" : RomTilted = False : RomPlayers = 0 : RomPlayer = 0
				Case "tilt" : RomTilted = True
				Case "tilt_clear" : RomTilted = False
				Case "player_added"
					For Each k In args.Keys
						If KeyName(k) = "num" Then RomPlayers = args(k) : RomPlayerVars(RomPlayers).RemoveAll
					Next
			End Select
			If Left(name, 5) = "mode_" And Right(name, 9) = "_stopping" Then If IsObject(DmdPlayer) Then DmdPlayer.ModeStop Mid(name, 6, Len(name) - 14)
		Case Else
			p = 0 : v = 0
			For Each k In args.Keys
				If KeyName(k) = "player_num" Then p = args(k)
				If KeyName(k) = "value" Then v = args(k)
			Next
			If MsgKind(id) = mMachineVar Then
				RomVars(name) = v
			ElseIf p >= 1 And p <= 4 Then
				If name = "ball" Then RomPlayer = p		' changes when a player's turn begins
				RomPlayerVars(p)(name) = v
			End If
	End Select
End Sub

'********************* Start and end *********************
Sub RomInit()
	Dim x, i
	RomTables
	For i = 0 To LastLight
		LightObj(i).Color = 0 : LightObj(i).State = 1 : RomLightNames.Add LightObj(i).Name, LightObj(i)
	Next
	For i = 0 To LastLight : ShowLight i : Next		' dark, and their lightmaps with them
	ReDim gBOT(4)
	i = 0
	For Each x In Array(swTrough1, swTrough2, swTrough3, swTrough4, swTrough5)
		x.DestroyBall : Set gBOT(i) = x.CreateSizedballWithMass(Ballsize / 2, Ballmass) : i = i + 1
		SwSet "s_trough" & i, True
	Next
	Bumper1Disabled Null : Bumper5Disabled Null
	On Error Resume Next
	Set RomCtl = CreateObject("VPinMAME.Controller")
	If Err Then RomProblem "PinMAME is not available: " & Err.Description : Exit Sub
	With RomCtl
		.GameName = cRomName
		If Err Then RomProblem "PinMAME does not know " & cRomName & ". It needs a version with Stern Spike 1 support." : Exit Sub
		.ShowTitle = False
		.ShowDMDOnly = True
		.ShowFrame = False
		.HandleKeyboard = False
		.HandleMechanics = 0
		.SolMask(2) = 2		' lamps report 0-255 instead of on or off
		.Hidden = True
		Err.Clear			' some of these do nothing outside Windows
		.Run
		If Err Then RomProblem "The ROM did not start: " & Err.Description : Exit Sub
	End With
	On Error Goto 0
	RomRunning = True
End Sub
Sub RomProblem(text)
	Debug.Print "ROM: " & text
	MsgBox text
End Sub
Sub RomExit() : If RomRunning Then RomCtl.Stop : RomRunning = False
End Sub
Sub RomPause(paused) : If RomRunning Then RomCtl.Pause = paused
End Sub
Sub RomTimer_Timer()
	If RomRunning Then LinkPoll : SwTick
	RomWaitTick
End Sub

'********************* The player's settings *********************
Dim RomTiltSensitivity, RomFreePlay : RomTiltSensitivity = 5 : RomFreePlay = -1
Sub RomOptions()
	Dim v
	RomSetVar True, varBallsPerGame, 1 + 2 * Table1.Option("Balls Per Game", 1, 2, 1, 1, 0, Array("3 Balls", "5 Balls"))
	RomTiltSensitivity = Table1.Option("Tilt Sensitivity (digital nudge)", 1, 10, 1, 5, 0, Array("1", "2", "3", "4", "5", "6", "7", "8", "9", "10"))
	v = Table1.Option("Free Play", 0, 1, 1, 1, 0, Array("Off (coins)", "On"))
	If v <> RomFreePlay Then RomFreePlay = v : If v = 1 Then RomPost evFreePlay Else RomPost evCreditPlay
End Sub

'********************* Keys *********************
Sub RomKeyDown(ByVal keycode)
	RomKey keycode, True
	If keycode = LeftFlipperKey Then RomFlip True, True
	If keycode = RightFlipperKey Then RomFlip False, True
	If keycode = LeftTiltKey Then Nudge 90, 2 : RomNudged
	If keycode = RightTiltKey Then Nudge 270, 2 : RomNudged
	If keycode = CenterTiltKey Then Nudge 0, 3 : RomNudged
	If keycode = MechanicalTilt Then RomLater "mechanical_tilt", "RomPlumbBob", Null, 300
	If keycode = AddCreditKey Or keycode = AddCreditKey2 Then SwPulse "s_add_credit"
End Sub
Sub RomKeyUp(ByVal keycode)
	RomKey keycode, False
	If keycode = LeftFlipperKey Then RomFlip True, False
	If keycode = RightFlipperKey Then RomFlip False, False
End Sub
Sub RomKey(keycode, down)
	If keycode = StartGameKey Then SwSet "s_start", down
	If keycode = LeftFlipperKey Then SwSet "s_left_flipper", down
	If keycode = RightFlipperKey Then SwSet "s_right_flipper", down
	If keycode = LockbarKey Then SwSet "s_lockbar_key", down
	If keycode = PlungerKey Then SwSet "s_plunger_key", down
	If keycode = RightMagnaSave Then SwSet "s_right_magna_key", down
End Sub
Dim FlipUp(1) : FlipUp(0) = False : FlipUp(1) = False
Sub RomFlip(isLeft, up)
	Dim i : i = 1 : If isLeft Then i = 0
	If up And Not RomGameOn Then Exit Sub
	If FlipUp(i) = up Then Exit Sub
	FlipUp(i) = up
	If isLeft Then SolLFlipper up Else SolRFlipper up
End Sub
' Nudges add up and fade; too much of it is a warning. How many warnings make a tilt is the ROM's business.
Const RomTiltFadeMs = 500
Dim RomTilt, RomTiltTime : RomTilt = 0 : RomTiltTime = 0
Sub RomNudged()
	RomTilt = RomTilt - (GameTime - RomTiltTime) / RomTiltFadeMs : If RomTilt < 0 Then RomTilt = 0
	RomTiltTime = GameTime : RomTilt = RomTilt + RomTiltSensitivity
	If RomTilt > 10 Then SwPulse "s_tilt_warning" : RomTilt = RomTiltSensitivity
End Sub
Function RomPlumbBob(arg) : SwPulse "s_tilt_warning" : RomPlumbBob = Null : End Function
