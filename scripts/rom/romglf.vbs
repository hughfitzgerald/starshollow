'*****************************************************************************************************
' ROM instead of GLF
'*****************************************************************************************************
' This file takes the place of glf.vbs in the ROM build (build-rom.py). The rules, scoring, light shows,
' sound choices and slides run in a PinMAME ROM compiled from GLF's MPF export; what is left here is what
' a real machine has outside its CPU: switches, coils, flippers, slings, diverters, drop targets, the
' magnet and the trough. ConfigureGlfDevices and everything in src/vpx run unchanged on top of it.
'
' link.vbs moves the messages, glf_shim.vbs answers GLF's calls (events, player and machine variables,
' delays). GLF settings that belong to the rules (credits, high scores, sound buses, shot profiles) are
' accepted and ignored: the ROM has its own copy.

Dim RomCtl, RomRunning, RomSpoke
RomRunning = False : RomSpoke = False

' ---- what GLF code reads directly
Dim glf_BIP, glf_ball_audit_extra_balls, glf_gameStarted, glf_gameTilted, glf_plunger, glf_credits, glf_currentPlayer, glf_playerState
Dim glf_ball_devices, glf_ball_holds, glf_multiball_locks, glf_modes, glf_lightNames, glf_lightMaps, glf_debug_level, glf_lastEventExecutionTime, bcpController, useBCP
glf_BIP = 0 : glf_ball_audit_extra_balls = 0 : glf_gameStarted = False : glf_gameTilted = False : glf_credits = Null : glf_currentPlayer = Null
glf_debug_level = "Info" : glf_lastEventExecutionTime = 0 : bcpController = Null : useBCP = False : glf_plunger = Null
Set glf_ball_devices = CreateObject("Scripting.Dictionary") : Set glf_ball_holds = CreateObject("Scripting.Dictionary")
Set glf_multiball_locks = CreateObject("Scripting.Dictionary") : Set glf_modes = CreateObject("Scripting.Dictionary") : Set glf_lightMaps = CreateObject("Scripting.Dictionary") : Set glf_lightNames = CreateObject("Scripting.Dictionary")

Class RomPlayers
	Public Count
End Class
Set glf_playerState = New RomPlayers : glf_playerState.Count = 0
Function Getglf_currentPlayerNumber() : Getglf_currentPlayerNumber = ShPlayer - 1 : End Function
Function GlfKwargs() : Set GlfKwargs = CreateObject("Scripting.Dictionary") : End Function
Sub Glf_WriteDebugLog(name, message)
	If glf_debug_level = "Debug" Then Debug.Print name & ": " & message
End Sub
Const RomTiltFadeMs = 500
Dim RomTiltSensitivity : RomTiltSensitivity = 5
Sub Glf_Options(eventId)
	RomTiltSensitivity = Table1.Option("Tilt Sensitivity (digital nudge)", 1, 10, 1, 5, 0, Array("1", "2", "3", "4", "5", "6", "7", "8", "9", "10"))
End Sub

' ---- settings the ROM already has: every property and method is there and does nothing
Class RomIgnored
	Public Sub Add(a, b) : End Sub
	Public Property Let FreePlay(v) : End Property
	Public Property Let Value(v) : End Property
	Public Property Let Credits(v) : End Property
	Public Property Let EnterInitialsTimeout(v) : End Property
	Public Property Let AwardSlideDisplayTime(v) : End Property
	Public Property Let SimultaneousSounds(v) : End Property
	Public Property Let Volume(v) : End Property
	Public Property Let File(v) : End Property
	Public Property Let Bus(v) : End Property
	Public Property Let Loops(v) : End Property
	Public Property Let Duration(v) : End Property
	Public Property Let EventsWhenStopped(v) : End Property
	Public Property Let Show(v) : End Property
	Public Property Let Key(v) : End Property
	Public Property Let Speed(v) : End Property
	Public Property Let Priority(v) : End Property
	Public Property Let SyncMs(v) : End Property
	Public Property Let RotationPattern(v) : End Property
	Public Property Let StateNamesToNotRotate(v) : End Property
	Public Property Let ProfileLoop(v) : End Property
	Public Property Let AdvanceOnHit(v) : End Property
	Public Property Let Block(v) : End Property
	Public Function Switches(n) : Set Switches = Me : End Function
	Public Function Events(n) : Set Events = Me : End Function
	Public Function Categories() : Set Categories = Me : End Function
	Public Function Defaults(n) : Set Defaults = Me : End Function
	Public Function States(n) : Set States = Me : End Function
	Public Function Tokens() : Set Tokens = Me : End Function
End Class
Dim RomNothing : Set RomNothing = New RomIgnored
Function CreateGlfSoundBus(n) : Set CreateGlfSoundBus = RomNothing : End Function
Function CreateGlfSound(n) : Set CreateGlfSound = RomNothing : End Function
Function GlfShotProfiles(n) : Set GlfShotProfiles = RomNothing : End Function
Function EnableGlfCredits() : Set EnableGlfCredits = RomNothing : End Function
Function EnableGlfHighScores() : Set EnableGlfHighScores = RomNothing : End Function

Class RomVarSettings		' the starting value counts until the ROM reports the real one
	Public Name
	Public Property Let InitialValue(v) : ShimMachineVarFor Name : glf_machine_vars(Name).Known = v : End Property
	Public Property Let ValueType(v) : End Property
	Public Property Let Persist(v) : End Property
End Class
Function CreateMachineVar(n)
	Set CreateMachineVar = New RomVarSettings : CreateMachineVar.Name = n
End Function
Dim RomPlayerStart : Set RomPlayerStart = CreateObject("Scripting.Dictionary")
RomPlayerStart("score") = 0 : RomPlayerStart("ball") = 0
Sub Glf_SetInitialPlayerVar(n, v) : RomPlayerStart(n) = v : End Sub
Sub RomNewPlayer(p)
	Dim k : ShState(p).RemoveAll
	For Each k In RomPlayerStart.Keys : ShState(p)(k) = RomPlayerStart(k) : Next
End Sub

'********************* Switches *********************
' PinMAME looks at a switch now and then, so a switch stays closed (or open) for at least SwHoldMs; hits that come faster wait their turn.
Const SwHoldMs = 12
Dim RomSwitch, SwLevel(95), SwShown(95), SwSince(95), SwPulses(95), SwBusy, SwLevelNames
Set RomSwitch = CreateObject("Scripting.Dictionary") : Set SwBusy = CreateObject("Scripting.Dictionary") : Set SwLevelNames = CreateObject("Scripting.Dictionary")
For ShI = 0 To 95 : SwLevel(ShI) = False : SwShown(ShI) = False : SwSince(ShI) = -1000 : SwPulses(ShI) = 0 : Next

Sub SwSet(name, closed)
	Dim n : If Not RomSwitch.Exists(name) Then Exit Sub
	n = RomSwitch(name)
	If closed And Not SwLevel(n) Then SwPulses(n) = SwPulses(n) + 1
	SwLevel(n) = closed : SwBusy(n) = True : SwStep n
End Sub
Sub SwPulse(name)
	SwSet name, True : SwSet name, False
End Sub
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

' A ball on a switch. The table script's own listeners hear it at once, with the ball
Sub RomSwitchHit(name, ball)
	If SwLevelNames.Exists(name) Then SwSet name, True Else SwPulse name
	If RomDeviceAt.Exists(name) Then RomDeviceAt(name).BallIn ball
	If glf_gameTilted Then Exit Sub
	If RomAutoFire.Exists(name) Then RomAutoFire(name).Hit ball
	RomLocal name & "_active", ball
End Sub
Sub RomSwitchUnhit(name, ball)
	If SwLevelNames.Exists(name) Then SwSet name, False
	If RomDeviceAt.Exists(name) Then RomDeviceAt(name).BallOut
	If Not glf_gameTilted Then RomLocal name & "_inactive", ball
End Sub
' Drop and standup targets tell of a hit by dispatching <switch>_active and _inactive themselves (DTAction, STAction); every dispatched event passes here
Sub RomSwitchEvent(evt)
	Dim name, closed
	If Right(evt, 7) = "_active" Then
		name = Left(evt, Len(evt) - 7) : closed = True
	ElseIf Right(evt, 9) = "_inactive" Then
		name = Left(evt, Len(evt) - 9) : closed = False
	Else
		Exit Sub
	End If
	If RomSwitch.Exists(name) Then SwSet name, closed
End Sub
Sub RomTargetHit(name, id, drop)
	If glf_gameTilted Then Exit Sub
	If drop Then DTHit id Else STHit id
End Sub
Sub RomLocal(evt, ball)
	If ShListeners.Exists(evt) Then ShQueue.Add ShQIn, Array(evt, ball) : ShQIn = ShQIn + 1
End Sub
Sub RunAutoFireDispatchPinEvent(evt, ball) : DispatchPinEvent evt, ball : End Sub

'********************* Devices *********************
Dim RomDeviceAt, RomDeviceForCoil, RomAutoFire, RomFlippers
Set RomDeviceAt = CreateObject("Scripting.Dictionary") : Set RomDeviceForCoil = CreateObject("Scripting.Dictionary")
Set RomAutoFire = CreateObject("Scripting.Dictionary") : Set RomFlippers = CreateObject("Scripting.Dictionary")
Dim RomListens : RomListens = 0
' calls obj.On(what) when one of the events comes
Sub RomWhen(events, obj, what, priority)
	Dim e
	For Each e In events : RomListens = RomListens + 1 : AddPinEventListener e, "romdevice" & RomListens, "RomDeviceEvent", priority, Array(obj, what) : Next
End Sub
Function RomDeviceEvent(args) : args(0)(0).Happened args(0)(1) : RomDeviceEvent = Null : End Function

Class RomBallDevice
	Public Name, Ball, Full, Since, EjectCallback, EjectTimeout, MechanicalEject, AutoFireOnUnexpectedBall, EjectAllEvents, Debug
	Private Sub Class_Initialize() : Full = False : Since = 0 : Ball = Null : EjectCallback = "" : End Sub
	Public Property Let BallSwitches(v) : Set RomDeviceAt(v(0)) = Me : End Property
	Public Property Let DefaultDevice(v) : If v Then Set glf_plunger = Me
	End Property
	Public Sub BallIn(b)
		If IsObject(b) Then Set Ball = b
		Full = True : Since = GameTime
	End Sub
	Public Sub BallOut()
		Full = False : Ball = Null
		RomLocal "balldevice_" & Name & "_ball_exiting", Null
	End Sub
	Public Function HasBall() : HasBall = Full : End Function
	Public Property Get Balls() : Balls = 0 : If Full Then Balls = 1
	End Property
	Public Sub Eject()		' not before the ROM has seen the ball: it needs 100 ms (entrance_count_delay)
		If Not Full Or EjectCallback = "" Then Exit Sub
		If GameTime - Since < 200 Then SetDelay "romeject_" & Name, "RomEjectLater", Name, 200 Else GetRef(EjectCallback)(Ball)
	End Sub
	Public Sub EjectAll() : RomAsk "script_eject_" & Name : End Sub
End Class
Function CreateGlfBallDevice(n)
	Dim d : Set d = New RomBallDevice : d.Name = n : glf_ball_devices.Add n, d
	If RomCoils.Exists("c_balldevice_" & n & "_eject") Then Set RomDeviceForCoil(RomCoils("c_balldevice_" & n & "_eject")) = d
	Set CreateGlfBallDevice = d
End Function
Function RomEjectLater(n) : glf_ball_devices(n).Eject : RomEjectLater = Null : End Function
Class RomHold
	Public Name
	Public Sub ReleaseAll() : RomAsk "script_release_" & Name : End Sub
End Class
Class RomLock
	Public Name
	Public Sub Disable() : RomAsk "script_disable_" & Name : End Sub
End Class
Sub RomAsk(evt)
	If RomEvent.Exists(evt) Then RomPost RomEvent(evt) Else Debug.Print "ROM: it has no " & evt
End Sub
' glf_BIP = glf_BIP + 1 and - 1 in the table script become calls to these
Sub RomBallAdded() : glf_BIP = glf_BIP + 1 : RomAsk "script_ball_added" : End Sub
Sub RomBallRemoved() : glf_BIP = glf_BIP - 1 : RomAsk "script_ball_removed" : End Sub

Class RomMode		' glf_modes("x").GetValue("active")
	Public Active
	Public Function GetValue(what) : GetValue = Active : End Function
	Public Sub Happened(what) : Active = (what = "on") : End Sub
End Class

Class RomFlipper
	Public Enabled, Up, Switch, ActionCallback
	Private Sub Class_Initialize() : Enabled = False : Up = False : End Sub
	Public Property Let EnableEvents(v) : RomWhen v, Me, "enable", 1000 : End Property
	Public Property Let DisableEvents(v) : RomWhen v, Me, "disable", 1000 : End Property
	Public Sub Happened(what)
		Enabled = (what = "enable")
		If Not Enabled And Up Then Press False
	End Sub
	Public Sub Press(down)
		If down And Not Enabled Then Exit Sub
		If down = Up Then Exit Sub
		Up = down
		If down Then GetRef(ActionCallback)(1) Else GetRef(ActionCallback)(0)
	End Sub
End Class
Function CreateGlfFlipper(n) : Set CreateGlfFlipper = New RomFlipper : Set RomFlippers(n) = CreateGlfFlipper : End Function

Class RomCoilDevice		' slings and bumpers: the coil answers its switch without asking the CPU
	Public Enabled, ActionCallback, EnabledCallback, DisabledCallback
	Private Sub Class_Initialize() : Enabled = False : End Sub
	Public Property Let Switch(v) : Set RomAutoFire(v) = Me : End Property
	Public Property Let EnableEvents(v) : RomWhen v, Me, "enable", 1000 : End Property
	Public Property Let DisableEvents(v) : RomWhen v, Me, "disable", 1000 : End Property
	Public Sub Happened(what)
		Enabled = (what = "enable")
		If Enabled Then GetRef(EnabledCallback)(Null) Else GetRef(DisabledCallback)(Null)
	End Sub
	Public Sub Hit(ball)
		If Enabled Then GetRef(ActionCallback)(Array(1, ball))
	End Sub
End Class
Function CreateGlfAutoFireDevice(n) : Set CreateGlfAutoFireDevice = New RomCoilDevice : End Function

Class RomDiverter
	Public Enabled, ActionCallback
	Private Sub Class_Initialize() : Enabled = False : End Sub
	Public Property Let EnableEvents(v) : RomWhen v, Me, "enable", 1001 : End Property
	Public Property Let ActivateEvents(v) : RomWhen v, Me, 1, 1000 : End Property
	Public Property Let DeactivateEvents(v) : RomWhen v, Me, 0, 1000 : End Property
	Public Sub Happened(what)
		If what = "enable" Then
			Enabled = True
		ElseIf Enabled Then
			GetRef(ActionCallback)(what)
		End If
	End Sub
End Class
Function CreateGlfDiverter(n) : Set CreateGlfDiverter = New RomDiverter : End Function

Class RomStandup		' wired up by RomTargets, from the build script
	Public Switch, UseRothStanduptarget, RothSTSwitchID
End Class
Function CreateGlfStanduptarget(n) : Set CreateGlfStanduptarget = New RomStandup : RomTargets.Add RomTargets.Count, CreateGlfStanduptarget : End Function
Class RomDropTarget
	Public Switch, ActionCallback, UseRothDroptarget, RothDTSwitchID
	Public Property Let KnockdownEvents(v) : RomWhen v, Me, 1, 1000 : End Property
	Public Property Let ResetEvents(v) : RomWhen v, Me, 0, 1000 : End Property
	Public Property Let EnableKeepUpEvents(v) : RomWhen v, Me, 3, 1000 : End Property
	Public Property Let DisableKeepUpEvents(v) : RomWhen v, Me, 4, 1000 : End Property
	Public Sub Happened(what)
		Dim down : down = SwLevel(RomSwitch(Switch))
		If what = 1 And down Then Exit Sub
		If what = 0 And Not down Then Exit Sub
		GetRef(ActionCallback)(what)
	End Sub
End Class
Dim RomTargets : Set RomTargets = CreateObject("Scripting.Dictionary")
Function CreateGlfDroptarget(n) : Set CreateGlfDroptarget = New RomDropTarget : RomTargets.Add RomTargets.Count, CreateGlfDroptarget : End Function

Class RomMagnet
	Public Enabled, Active, GrabTime, ActionCallback, Name
	Private Sub Class_Initialize() : Enabled = False : Active = False : GrabTime = 1500 : End Sub
	Public Property Let EnableEvents(v) : RomWhen v, Me, "enable", 1000 : End Property
	Public Property Let DisableEvents(v) : RomWhen v, Me, "disable", 1000 : End Property
	Public Property Let GrabSwitch(v) : RomWhen Array(v & "_active"), Me, "grab", 1000 : End Property
	Public Sub Happened(what)
		If what <> "grab" Then Enabled = (what = "enable") : Exit Sub
		If Active Or Not Enabled Then Exit Sub
		Active = True : GetRef(ActionCallback)(1)
		DispatchPinEvent "magnet_" & Name & "_grabbing_ball", Null
		SetDelay "magnet_" & Name & "_grabbing_done", "RomMagnetGrabbed", "magnet_" & Name & "_grabbed_ball", GrabTime
	End Sub
End Class
Function CreateGlfMagnet(n) : Set CreateGlfMagnet = New RomMagnet : CreateGlfMagnet.Name = n : End Function
Function RomMagnetGrabbed(evt) : DispatchPinEvent evt, Null : RomMagnetGrabbed = Null : End Function

'********************* Trough *********************
' The ROM has six ball switches here: five in the trough and the drain. A ball moves on 100 ms after the last change, as in GLF.
' While the captive ball is loose, a drained ball waits longer: the ROM has to count it first and may ask for it to go down the subway (ReturnCaptiveFromDrain).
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
	SwSet "s_drain", True : DrainSince = GameTime
	If glf_gameStarted Then DispatchPinEvent GLF_BALL_DRAIN, 1
	UpdateTrough
End Sub
Sub Drain_UnHit() : SwSet "s_drain", False : UpdateTrough : End Sub
Sub UpdateTrough() : SetDelay "update_trough", "UpdateTroughDebounced", Null, 100 : End Sub
Sub UpdateTroughDebounced(args)
	Dim wait
	If swTrough1.BallCntOver = 0 Then swTrough2.kick 57, 10
	If swTrough2.BallCntOver = 0 Then swTrough3.kick 57, 10
	If swTrough3.BallCntOver = 0 Then swTrough4.kick 57, 10
	If swTrough4.BallCntOver = 0 Then swTrough5.kick 57, 10
	If swTrough5.BallCntOver = 0 And Drain.BallCntOver > 0 Then
		wait = DrainWaitMs : If glf_gameStarted And glf_machine_vars("captive_ball_captive").GetValue() = 0 Then wait = DrainWaitCaptiveMs
		If GameTime - DrainSince >= wait Then Drain.kick 57, 10 Else SetDelay "update_trough", "UpdateTroughDebounced", Null, 50
	End If
End Sub

'********************* What the ROM says *********************
Dim MsgVolume(1023), MsgAction(1023), MsgExpire(1023), MsgPriority(1023), MsgMode(1023)

Sub RomMessage(id, args)
	Dim kw, k
	If Not RomSpoke Then		' it is up: now it can be told where the balls are
		RomSpoke = True
		For k = 1 To 95 : If SwLevel(k) Then SwBusy(k) = True : SwPulses(k) = 1
		Next
	End If
	Select Case MsgKind(id)
		Case mSoundPlay : PlaySound MsgFile(id), MsgLoops(id), MsgVolume(id), 0, 0, 0, 0, 0, 0
		Case mSoundStop : StopSound MsgFile(id)
		Case mSlide, mWidget
			If Not IsObject(bcpController) Then Exit Sub
			If MsgKind(id) = mWidget Then bcpController.PlayWidget MsgName(id), MsgMode(id), "", MsgPriority(id), MsgExpire(id) : Exit Sub
			Set kw = GlfKwargs()
			For Each k In args.Keys : kw(KeyName(k)) = args(k) : Next
			bcpController.PlaySlide MsgName(id), MsgMode(id), "", MsgAction(id), MsgExpire(id), MsgPriority(id), kw
		Case mEvent
			RomNews MsgName(id), args
			k = ShimMessage(id, args)
		Case Else
			k = ShimMessage(id, args)
			If MsgName(id) = "balls_in_play" Then glf_BIP = glf_machine_vars("balls_in_play").Known
			If MsgName(id) = "ball" And ShPlayer > 0 Then glf_currentPlayer = "PLAYER " & ShPlayer
	End Select
End Sub
' GLF's own state, kept up to date before the listeners run
Sub RomNews(evt, args)
	Dim k
	Select Case evt
		Case "game_started" : glf_gameStarted = True : glf_gameTilted = False
		Case "game_ended" : glf_gameStarted = False : glf_gameTilted = False : glf_playerState.Count = 0 : glf_currentPlayer = Null : ShPlayer = 0
		Case "tilt" : glf_gameTilted = True
		Case "tilt_clear" : glf_gameTilted = False : DispatchPinEvent "tilt_mode_tilt_clear", Null		' GLF's name for it
		Case "player_added"
			For Each k In args.Keys
				If KeyName(k) = "num" Then glf_playerState.Count = args(k) : RomNewPlayer args(k)
			Next
	End Select
	If Left(evt, 5) = "mode_" And Right(evt, 9) = "_stopping" Then If IsObject(bcpController) Then bcpController.ModeStop Mid(evt, 6, Len(evt) - 14)
End Sub

' A coil was pulsed
Sub RomCoil(n, ms)
	If n = RomCoils("c_trough_eject") Then
		If swTrough1.BallCntOver > 0 Then swTrough1.kick 90, 10 : DispatchPinEvent "trough_eject", Null
	ElseIf RomDeviceForCoil.Exists(n) Then
		RomDeviceForCoil(n).Eject
	End If
End Sub

'********************* Start and end *********************
Sub Glf_Init(table)
	Dim x, i, s, name
	RomTables
	For Each x In Glf_Lights
		x.Color = 0 : x.State = 1 : glf_lightNames.Add x.Name, x
	Next
	For i = 0 To LastLight : ShowLight i : Next		' dark, and their lightmaps with them
	For Each name In Array("scoop_hold", "captive_ramp_kicker_hold") : Set x = New RomHold : x.Name = name : glf_ball_holds.Add name, x : Next
	Set x = New RomLock : x.Name = "multiball_lock" : glf_multiball_locks.Add "multiball_lock", x
	Set x = New RomMode : x.Active = False : glf_modes.Add "fd_punch", x
	RomWhen Array("mode_fd_punch_started"), x, "on", 1000 : RomWhen Array("mode_fd_punch_stopping"), x, "off", 1000
	If glf_machine_vars("credits_string").Known = "" Or glf_machine_vars("credits_string").Known = 0 Then glf_machine_vars("credits_string").Known = "FREE PLAY"
	glf_machine_vars("free_play").Known = 1
	ReDim gBOT(4)
	i = 0
	For Each x In Array(swTrough1, swTrough2, swTrough3, swTrough4, swTrough5)
		x.DestroyBall : Set gBOT(i) = x.CreateSizedballWithMass(Ballsize / 2, Ballmass) : i = i + 1
		SwSet "s_trough" & i, True
	Next
	s = ""		' the handlers GLF makes for the members of its collections
	For Each x In Glf_Switches
		s = s & "Sub " & x.Name & "_Hit() : RomSwitchHit """ & x.Name & """, ActiveBall : End Sub" & vbCrLf
		s = s & "Sub " & x.Name & "_UnHit() : RomSwitchUnhit """ & x.Name & """, ActiveBall : End Sub" & vbCrLf
	Next
	For Each x In Glf_Slingshots : s = s & "Sub " & x.Name & "_Slingshot() : RomSwitchHit """ & x.Name & """, ActiveBall : End Sub" & vbCrLf : Next
	For Each x In Glf_Spinners : s = s & "Sub " & x.Name & "_Spin() : RomSwitchHit """ & x.Name & """, ActiveBall : End Sub" & vbCrLf : Next
	For Each i In RomTargets.Keys
		Set x = RomTargets(i)
		If TypeName(x) = "RomDropTarget" Then name = x.RothDTSwitchID & ", True" Else name = x.RothSTSwitchID & ", False"
		s = s & "Sub " & x.Switch & "_Hit() : RomTargetHit """ & x.Switch & """, " & name & " : End Sub" & vbCrLf
	Next
	ExecuteGlobal s
	RomStart
End Sub

Sub RomStart()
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
Sub Glf_Exit() : If RomRunning Then RomCtl.Stop : RomRunning = False
End Sub
Sub RomPause(paused) : If RomRunning Then RomCtl.Pause = paused
End Sub

Sub Glf_GameTimer_Timer()
	glf_lastEventExecutionTime = GameTime + 1
	If RomRunning Then LinkPoll : SwTick
	ShimTick
End Sub

'********************* Keys *********************
Sub Glf_KeyDown(ByVal keycode)
	RomKey keycode, True
	If keycode = LeftFlipperKey Then RomFlippers("left").Press True
	If keycode = RightFlipperKey Then RomFlippers("right").Press True
	If keycode = LeftTiltKey Then Nudge 90, 2 : Glf_CheckTilt
	If keycode = RightTiltKey Then Nudge 270, 2 : Glf_CheckTilt
	If keycode = CenterTiltKey Then Nudge 0, 3 : Glf_CheckTilt
	If keycode = MechanicalTilt Then SetDelay "mechanical_tilt", "RomMechanicalTilt", Null, 300
End Sub
Sub Glf_KeyUp(ByVal keycode)
	RomKey keycode, False
	If keycode = LeftFlipperKey Then RomFlippers("left").Press False
	If keycode = RightFlipperKey Then RomFlippers("right").Press False
End Sub
Sub RomKey(keycode, down)
	If keycode = StartGameKey Then SwSet "s_start", down
	If keycode = LeftFlipperKey Then SwSet "s_left_flipper", down
	If keycode = RightFlipperKey Then SwSet "s_right_flipper", down
	If keycode = LockbarKey Then SwSet "s_lockbar_key", down
	If keycode = PlungerKey Then SwSet "s_plunger_key", down
	If keycode = RightMagnaSave Then SwSet "s_right_magna_key", down
End Sub
' Nudges add up and fade; too much of it is a warning. How many warnings make a tilt is the ROM's business.
Dim RomTilt, RomTiltTime : RomTilt = 0 : RomTiltTime = 0
Sub Glf_CheckTilt()
	RomTilt = RomTilt - (GameTime - RomTiltTime) / RomTiltFadeMs : If RomTilt < 0 Then RomTilt = 0
	RomTiltTime = GameTime : RomTilt = RomTilt + RomTiltSensitivity
	If RomTilt > 10 Then SwPulse "s_tilt_warning" : RomTilt = RomTiltSensitivity
End Sub
Function RomMechanicalTilt(args) : SwPulse "s_tilt_warning" : RomMechanicalTilt = Null : End Function
