'*******************************************
'  The table's parts, driven by the rules
'*******************************************
' Modes, scores, lights, shows, the choice of every sound and slide, and all decisions about balls are rules in
' mpf/ (Mission Pinball Framework config files). The LibMPF plugin runs them inside VPX. This file is the wiring
' of a real machine: a switch goes to the rules, and a coil the rules name moves its part. It decides nothing.
'
' What the rules need from here is numbered in rules_tables.vbs, which `npm run rules` writes.

Dim Rules, RulesRunning, RulesTilted, RulesGameOn, RulesPlayer, RulesPlayers, RulesDebugOn, RulesI
RulesRunning = False : RulesTilted = False : RulesGameOn = False : RulesPlayer = 0 : RulesPlayers = 0 : RulesDebugOn = False

'********************* Start and end *********************
Sub RulesInit()
	Dim x, i, found
	RulesTables
	For i = 0 To LastLight
		LightObj(i).Color = 0 : LightObj(i).State = 1 : RulesLightNames.Add LightObj(i).Name, LightObj(i)
	Next
	For i = 0 To LastLight : ShowLight i, 0 : Next		' dark, and their lightmaps with them
	ReDim gBOT(4)
	i = 0
	For Each x In Array(swTrough1, swTrough2, swTrough3, swTrough4, swTrough5)
		x.DestroyBall : Set gBOT(i) = x.CreateSizedballWithMass(Ballsize / 2, Ballmass) : i = i + 1
	Next
	Bumper1Disabled Null : Bumper5Disabled Null

	On Error Resume Next
	Set Rules = CreateObject("LibMPF.Controller")
	If Err Then
		Err.Clear
		RulesProblem "This table needs the LibMPF plugin. Put it into VPX's plugins folder and turn it on ([Plugin.LibMPF] Enable = 1)."
		Exit Sub
	End If
	found = Rules.Load(cRules)
	If Err Then found = False : Err.Clear
	If Not found Then RulesProblem "The rules did not load: " & Rules.Problem : Exit Sub
	On Error Goto 0

	For i = 1 To 5 : Rules.Switch("s_trough" & i) = True : Next		' how things stand before the start
	Rules.Start
	RulesRunning = True
	RulesOptions
End Sub

Sub RulesProblem(text)
	Debug.Print "Rules: " & text
	MsgBox text
End Sub

Sub RulesExit()
	If RulesRunning Then RulesRunning = False : Rules.Stop
End Sub

' Once per frame (a timer with interval -1)
Sub RulesTimer_Timer()
	If RulesRunning Then RulesPoll
	RulesWaitTick
End Sub

Sub RulesPoll()
	Dim c, i, id, args
	Rules.Step
	c = Rules.ChangedLights		' (n, 0) which light, (n, 1) its color at full strength, (n, 2) how bright, 0-1000
	If Not IsEmpty(c) Then
		For i = 0 To UBound(c) : ShowLight c(i, 0), DimColor(c(i, 1), c(i, 2)) : Next
	End If
	id = Rules.NextMessage
	Do While id >= 0
		If id = 65535 Then
			RulesCoil Rules.ArgKey(0), CLng(Rules.ArgNumber(0))
		Else
			Set args = CreateObject("Scripting.Dictionary")
			For i = 0 To Rules.ArgCount - 1
				If Rules.ArgIsText(i) Then args(RulesKeyName(Rules.ArgKey(i))) = Rules.ArgText(i) Else args(RulesKeyName(Rules.ArgKey(i))) = Rules.ArgNumber(i)
			Next
			RulesMessage id, args
		End If
		id = Rules.NextMessage
	Loop
End Sub

'********************* Lights *********************
' Lights are always on (State 1), and only their colour changes: black is off. Inserts, sign bulbs, the baked
' lightmaps and the backglass read that colour.
Function DimColor(c, scale)
	Dim f : f = scale / 1000 : f = f * f		' the plugin gives the square root, for lights whose intensity is set
	DimColor = RGB(CInt((c And 255) * f), CInt(((c \ 256) And 255) * f), CInt(((c \ 65536) And 255) * f))
End Function

Sub ShowLight(i, c)
	Dim m : LightObj(i).Color = c
	If IsArray(LightMaps(i)) Then
		For Each m In LightMaps(i) : m.Color = c : Next
	End If
End Sub

'********************* Sounds *********************
Function BusVolume(bus)		' for a sound without a volume of its own in mpf/
	Select Case bus
		Case "mus" : BusVolume = 0.2
		Case "sfx" : BusVolume = 0.3
		Case "voc" : BusVolume = 0.5
	End Select
End Function

'********************* What the rules have told us *********************
Dim RulesVars, RulesPlayerVars(4), RulesLightNames
Set RulesVars = CreateObject("Scripting.Dictionary") : Set RulesLightNames = CreateObject("Scripting.Dictionary")
For RulesI = 0 To 4 : Set RulesPlayerVars(RulesI) = CreateObject("Scripting.Dictionary") : Next

Function RulesVar(name)			' a machine variable
	RulesVar = 0 : If RulesVars.Exists(name) Then RulesVar = RulesVars(name)
End Function
Function RulesPlayerVar(player, name)	' player counts from 1; RulesPlayer is the one whose turn it is
	RulesPlayerVar = 0 : If RulesPlayerVars(player).Exists(name) Then RulesPlayerVar = RulesPlayerVars(player)(name)
End Function
Sub RulesDebug(name, message)
	If RulesDebugOn Then Debug.Print name & ": " & message
End Sub

Sub RulesMessage(id, args)
	Dim name : name = MsgName(id)
	Select Case MsgKind(id)
		Case mSoundPlay : PlaySound MsgFile(id), MsgLoops(id), MsgVolume(id), 0, 0, 0, 0, 0, 0
		Case mSoundStop : StopSound MsgFile(id)
		Case mWidget : If IsObject(DmdPlayer) Then DmdPlayer.PlayWidget name, MsgMode(id), "", MsgPriority(id), MsgExpire(id)
		Case mSlide
			If Not IsObject(DmdPlayer) Then Exit Sub
			If args.Exists("award") Then args("label") = args("award")		' what the high score slides call it
			DmdPlayer.PlaySlide name, MsgMode(id), "", MsgAction(id), MsgExpire(id), MsgPriority(id), args
		Case mEvent
			RulesDof name
			Select Case name
				Case "game_started" : RulesTilted = False
				Case "game_ended" : RulesTilted = False : RulesPlayers = 0 : RulesPlayer = 0
				Case "tilt" : RulesTilted = True
				Case "tilt_clear" : RulesTilted = False
				Case "player_added" : RulesPlayers = args("num") : RulesPlayerVars(RulesPlayers).RemoveAll
			End Select
			If Left(name, 5) = "mode_" And Right(name, 9) = "_stopping" Then If IsObject(DmdPlayer) Then DmdPlayer.ModeStop Mid(name, 6, Len(name) - 14)
		Case mMachineVar : RulesVars(name) = args("value")
		Case mPlayerVar
			If args("player_num") < 1 Or args("player_num") > 4 Then Exit Sub
			If name = "ball" Then RulesPlayer = args("player_num")		' changes when a player's turn begins
			RulesPlayerVars(args("player_num"))(name) = args("value")
	End Select
End Sub

'********************* Things to do a little later *********************
Dim RulesWaiting : Set RulesWaiting = CreateObject("Scripting.Dictionary")
Sub RulesLater(name, callback, arg, ms)
	If RulesWaiting.Exists(name) Then RulesWaiting.Remove name
	RulesWaiting.Add name, Array(GameTime + ms, callback, arg)
End Sub
Sub RulesCancel(name)
	If RulesWaiting.Exists(name) Then RulesWaiting.Remove name
End Sub
Sub RulesWaitTick()
	Dim k, d, r : If RulesWaiting.Count = 0 Then Exit Sub
	For Each k In RulesWaiting.Keys
		If RulesWaiting.Exists(k) Then
			d = RulesWaiting(k)
			If d(0) <= GameTime Then RulesWaiting.Remove k : r = GetRef(d(1))(d(2))
		End If
	Next
End Sub

'********************* Switches *********************
' The _Hit subs are in switches.vbs. The rules work a switch out at once, however short it was.
Sub SwSet(name, closed)
	If RulesRunning Then Rules.Switch(name) = closed
End Sub
Sub SwPulse(name)
	If RulesRunning Then Rules.Pulse name
End Sub

' What a ball does by itself where it crosses a switch (called by the _Hit subs in switches.vbs)
Dim LaneBall : LaneBall = Null		' the ball in the plunger lane
Sub RulesBallAt(name, ball)
	If RulesPlayers > 0 Then RulesDof name & "_active"
	Select Case name
		Case "s_Trigger1" : Set LaneBall = ball : PlungerHasBall = True
		Case "s_LeftInlane" : leftInlaneSpeedLimit ball
		Case "s_RightInlane" : rightInlaneSpeedLimit ball
		Case "s_enter_left_ramp" : EnterLeftRampListener Array(Null, ball)
		Case "s_complete_left_ramp" : CompleteLeftRampListener Array(Null, ball)
		Case "s_enter_right_ramp" : EnterRightRampListener Array(Null, ball)
		Case "s_complete_right_ramp" : CompleteRightRampListener Array(Null, ball)
	End Select
	If RulesTilted Or Not RulesGameOn Then Exit Sub
	Select Case name		' slings and bumpers answer their own switch
		Case "s_LeftSlingShot" : LeftSlingshotAction Array(1, ball)
		Case "s_RightSlingShot" : RightSlingshotAction Array(1, ball)
		Case "s_TopSlingShot" : TopSlingshotAction Array(1, ball)
		Case "s_Bumper1" : Bumper1Action Array(1, ball)
		Case "s_Bumper5" : Bumper5Action Array(1, ball)
	End Select
End Sub
Sub RulesBallLeaves(name)
	If RulesPlayers > 0 Then RulesDof name & "_inactive"
	If name = "s_Trigger1" Then LaneBall = Null : PlungerHasBall = False
End Sub

'********************* Coils *********************
Sub RulesKick(kicker, angle, force)
	If kicker.BallCntOver = 0 Then Exit Sub
	SoundSaucerKick 1, kicker
	kicker.Kick angle, force
End Sub
' A kicker that is switched off with a ball in it never tells when the ball leaves. So that is left undone; the rules ask again when it is empty
Sub RulesKickerOn(kicker, isOn)
	If isOn Or kicker.BallCntOver = 0 Then kicker.Enabled = isOn
End Sub
Dim ScoopUp, LocksToSubway, RampKickerOut, DropKickerLeft
ScoopUp = False : LocksToSubway = False : RampKickerOut = False : DropKickerLeft = False

Sub RulesCoil(n, ms)		' ms 65535: switched on until further notice, 0: switched off
	Dim isOn : isOn = (ms > 0)
	Select Case RulesCoilName(n)
		' ---- balls
		Case "c_trough_eject" : If swTrough1.BallCntOver > 0 Then swTrough1.kick 90, 10 : RandomSoundBallRelease swTrough1
		Case "c_balldevice_plunger_eject"
			If IsObject(LaneBall) Then KickBall LaneBall, 0, 45, 0, 0 : SoundPlungerPull : SoundPlungerReleaseBall()
		Case "c_scoop_up" : ScoopUp = isOn
		Case "c_balldevice_scoop_eject"
			If ScoopUp Then RulesKick s_VUK1, 85, 100 Else RulesKick s_VUK1, -19, 50		' up to the captive ball spot, or back into play
		Case "c_drop_kicker_left" : DropKickerLeft = isOn
		Case "c_balldevice_drop_target_kicker_eject"
			If DropKickerLeft Then RulesKick s_DropTargetKicker, 180, 10 Else RulesKick s_DropTargetKicker, -110, 10
		Case "c_balldevice_hidden_upper_right_kicker_eject" : RulesKick s_HiddenUpperRightKicker, 160, 15
		Case "c_lock1_on" : RulesKickerOn s_Lock1, isOn
		Case "c_lock2_on" : RulesKickerOn s_Lock2, isOn
		Case "c_locks_to_subway" : LocksToSubway = isOn
		Case "c_balldevice_lock1_eject"
			If LocksToSubway Then s_Lock1.Kick 173, 10 Else s_Lock1.Kick 262.5, 50
		Case "c_balldevice_lock2_eject"
			If LocksToSubway Then s_Lock2.Kick 173, 10 Else s_Lock2.Kick 262.5, 50
		Case "c_balldevice_subway_trough_eject" : s_subway_trough_kicker.Kick 128, 30
		Case "c_ramp_kicker_out" : RampKickerOut = isOn
		Case "c_balldevice_captive_ramp_kicker_eject"
			If RampKickerOut Then RulesKick s_CaptiveRampKicker, -90, 70 Else RulesKick s_CaptiveRampKicker, -167, 22		' out to the left scoop, or up to the captive ball spot
		Case "c_captive_upper_on" : RulesKickerOn s_CaptiveRampUpperKicker, isOn
		Case "c_balldevice_captive_ramp_upper_kicker_eject" : RulesKick s_CaptiveRampUpperKicker, -160, 45
		Case "c_balldevice_drain_subway_kicker_eject" : RulesKick s_DrainSubwayKicker, 8, 85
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
		Case "c_game_on" : RulesGameOn = isOn
			If isOn Then
				Bumper1Enabled Null : Bumper5Enabled Null
			Else
				Bumper1Disabled Null : Bumper5Disabled Null
				RulesFlip True, False : RulesFlip False, False
			End If
	End Select
End Sub

'********************* Trough *********************
' Balls roll on by themselves, a tenth of a second after the last one moved, as they do down a real trough. The rules see five switches there and the drain's.
' While the captive ball is loose a ball stays in the drain a little longer, because the rules may want it to go down the subway.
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
	If RulesPlayers > 0 Then RandomSoundDrain Drain : RulesDof "ball_drain"
	UpdateTrough
End Sub
Sub Drain_UnHit() : SwSet "s_drain", False : SwSet "s_drain_company", False : UpdateTrough : End Sub
Sub UpdateTrough() : RulesLater "trough", "TroughRolls", Null, 100 : End Sub
Function TroughRolls(arg)
	Dim wait : TroughRolls = Null
	If swTrough1.BallCntOver = 0 Then swTrough2.kick 57, 10
	If swTrough2.BallCntOver = 0 Then swTrough3.kick 57, 10
	If swTrough3.BallCntOver = 0 Then swTrough4.kick 57, 10
	If swTrough4.BallCntOver = 0 Then swTrough5.kick 57, 10
	If Drain.BallCntOver = 0 Then Exit Function
	SwSet "s_drain_company", DrainHasCompany()
	If swTrough5.BallCntOver > 0 Then Exit Function
	wait = DrainWaitMs : If RulesPlayers > 0 And RulesVar("captive_ball_captive") = 0 Then wait = DrainWaitCaptiveMs
	If GameTime - DrainSince >= wait Then Drain.kick 57, 10 Else RulesLater "trough", "TroughRolls", Null, 50
End Function

'********************* The player's settings *********************
Dim RulesTiltSensitivity, RulesFreePlay : RulesTiltSensitivity = 5 : RulesFreePlay = -1
Sub RulesOptions()		' called when the table starts, and when an option changes
	Dim v : If Not RulesRunning Then Exit Sub
	Rules.SetMachineVar "game_modes_enabled", GameModesEnabled
	Rules.SetMachineVar "balls_per_game", 1 + 2 * Table1.Option("Balls Per Game", 1, 2, 1, 1, 0, Array("3 Balls", "5 Balls"))
	RulesTiltSensitivity = Table1.Option("Tilt Sensitivity (digital nudge)", 1, 10, 1, 5, 0, Array("1", "2", "3", "4", "5", "6", "7", "8", "9", "10"))
	v = Table1.Option("Free Play", 0, 1, 1, 0, 0, Array("Off (coins)", "On"))
	If v <> RulesFreePlay Then
		RulesFreePlay = v
		If v = 1 Then Rules.PostEvent "enable_free_play" Else Rules.PostEvent "enable_credit_play"
	End If
End Sub

'********************* Keys *********************
Sub RulesKeyDown(ByVal keycode)
	RulesKey keycode, True
	If keycode = LeftFlipperKey Then RulesFlip True, True
	If keycode = RightFlipperKey Then RulesFlip False, True
	If keycode = LeftTiltKey Then Nudge 90, 2 : RulesNudged
	If keycode = RightTiltKey Then Nudge 270, 2 : RulesNudged
	If keycode = CenterTiltKey Then Nudge 0, 3 : RulesNudged
	If keycode = MechanicalTilt Then RulesLater "mechanical_tilt", "RulesPlumbBob", Null, 300
	If keycode = AddCreditKey Or keycode = AddCreditKey2 Then SwPulse "s_add_credit"
End Sub
Sub RulesKeyUp(ByVal keycode)
	RulesKey keycode, False
	If keycode = LeftFlipperKey Then RulesFlip True, False
	If keycode = RightFlipperKey Then RulesFlip False, False
End Sub
Sub RulesKey(keycode, down)
	If keycode = StartGameKey Then SwSet "s_start", down
	If keycode = LeftFlipperKey Then SwSet "s_left_flipper", down
	If keycode = RightFlipperKey Then SwSet "s_right_flipper", down
	If keycode = LockbarKey Then SwSet "s_lockbar_key", down
	If keycode = PlungerKey Then SwSet "s_plunger_key", down
	If keycode = RightMagnaSave Then SwSet "s_right_magna_key", down
End Sub
Dim FlipUp(1) : FlipUp(0) = False : FlipUp(1) = False
Sub RulesFlip(isLeft, up)
	Dim i : i = 1 : If isLeft Then i = 0
	If up And Not RulesGameOn Then Exit Sub
	If FlipUp(i) = up Then Exit Sub
	FlipUp(i) = up
	If isLeft Then SolLFlipper up Else SolRFlipper up
End Sub
' Nudges add up and fade; too much of it is a warning. How many warnings make a tilt is the rules' business.
Const RulesTiltFadeMs = 500
Dim RulesTilt, RulesTiltTime : RulesTilt = 0 : RulesTiltTime = 0
Sub RulesNudged()
	RulesTilt = RulesTilt - (GameTime - RulesTiltTime) / RulesTiltFadeMs : If RulesTilt < 0 Then RulesTilt = 0
	RulesTiltTime = GameTime : RulesTilt = RulesTilt + RulesTiltSensitivity
	If RulesTilt > 10 Then SwPulse "s_tilt_warning" : RulesTilt = RulesTiltSensitivity
End Sub
Function RulesPlumbBob(arg) : SwPulse "s_tilt_warning" : RulesPlumbBob = Null : End Function
