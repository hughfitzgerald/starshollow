'*******************************************
'  CTB: Captive return test bed
'*******************************************
' NOT part of the table. scripts/captive-testbed.js appends this file (and a
' generated CTB_LoadConfig sub) to a staged copy of the table script, then
' plays that staged pack. See docs/captive-return-debugging.md, "Test bed".
'
' The table runs as usual, in attract mode (no game). For each run of each
' scenario the test bed only sets the scene up, using GLF machine vars and
' events and moving LoganBall. Everything after that is the table's own code
' and VPX physics: KickDrainToCaptivity, the drain_subway_kicker device and
' DrainSubwayKickerEject, the captive ramp kickers and the basement mode's
' captive_ball_is_home / captive_return_done.
'
' A run ends when:
'   home            GLF posts captive_return_done and the ball is at the captive spot
'   home_left       captive_return_done, but the ball is not at the captive spot
'   fell            ball center below FallZ (no floor under it)
'   escaped_up      ball center above EscapeZ inside the subway's footprint
'   switch:<name>   a switch that is not on the route home fired (e.g. a playfield
'                   kicker grabbed the ball from below)
'   out_of_bounds   ball outside the table's x/y box
'   stalled         ball barely moving for StallMs, not at home
'   timeout         run longer than the scenario's timeout
'   setup_failed    the scene could not be set up (e.g. the drain never caught the ball)
' Then the ball is put back at the captive spot, GLF state is reset, and the
' next run starts.
'
' Output, in CTB_OutDir: session.txt, results.tsv (one line per run),
' traj/<scenario>_<run>.tsv (every sample of the run), DONE at the end.

Dim CTB_fso : Set CTB_fso = Nothing
Dim CTB_OutDir : CTB_OutDir = ""
Dim CTB_Cfg : Set CTB_Cfg = CreateObject("Scripting.Dictionary")
Dim CTB_Scns : Set CTB_Scns = CreateObject("Scripting.Dictionary")
Dim CTB_Kickers : CTB_Kickers = Array()
Dim CTB_RouteSwitches : CTB_RouteSwitches = Array("s_DrainSubwayKicker", "s_CaptiveRampKicker", "s_CaptiveRampUpperKicker", "s_captive_ball")

Dim CTB_Booted : CTB_Booted = False
Dim CTB_State : CTB_State = "boot"
Dim CTB_StateT : CTB_StateT = 0
Dim CTB_ScnKeys, CTB_ScnIdx, CTB_RunIdx
Dim CTB_Scn
Dim CTB_Ball
Dim CTB_HomeX, CTB_HomeY, CTB_HomeZ
Dim CTB_OrigMass, CTB_OrigRadius
Dim CTB_DirtyTries : CTB_DirtyTries = 0
Dim CTB_RunNo : CTB_RunNo = 0
Dim CTB_UsingGlfPump : CTB_UsingGlfPump = False

' per run
Dim CTB_T0, CTB_Phase, CTB_Outcome, CTB_Detail
Dim CTB_TSubwayHit, CTB_TSubwayEject, CTB_TRampKicker, CTB_TUpperKicker, CTB_THome, CTB_TDone
Dim CTB_MaxZ, CTB_MaxZX, CTB_MaxZY, CTB_MaxZT, CTB_MinZ
Dim CTB_Switches, CTB_TrajN
Dim CTB_Traj()
Dim CTB_SlowSince, CTB_ReturnDone
Dim CTB_SwCount : Set CTB_SwCount = CreateObject("Scripting.Dictionary")

'----- config helpers, called from the generated CTB_LoadConfig -----
Function CTB_NewScenario(name)
	Dim s : Set s = CreateObject("Scripting.Dictionary")
	s("name") = name
	s("start") = "drain"          ' drain | subway_kicker | position
	s("trigger") = "kick"         ' drain start only: kick | recovery
	s("repeat") = 10
	s("timeout_ms") = 15000
	s("subway_kick_angle") = Empty ' Empty = the table's own DrainSubwayKickerEject
	s("subway_kick_force") = Empty
	s("drain_kick_angle") = Empty  ' Empty = the table's own KickDrainToCaptivity
	s("drain_kick_force") = Empty
	s("ball_mass") = Empty
	s("ball_radius") = Empty
	s("disable_parts") = Array()    ' parts whose Collidable is off for the run (e.g. DrainSubwayLid)
	s("dt2") = Empty                ' down | up | as_is (Empty = settings "dt2", default down)
	s("x") = 0 : s("y") = 0 : s("z") = 0
	s("vx") = 0 : s("vy") = 0 : s("vz") = 0
	CTB_Scns.Add name, s
	Set CTB_NewScenario = s
End Function

Function CTB_C(key, def)
	If CTB_Cfg.Exists(key) Then CTB_C = CTB_Cfg(key) Else CTB_C = def
End Function

'----- files -----
Function CTB_Path(rel)
	CTB_Path = CTB_OutDir & "/" & rel
End Function

Sub CTB_EnsureDirs()
	On Error Resume Next
	Set CTB_fso = CreateObject("Scripting.FileSystemObject")
	If Not CTB_fso.FolderExists(CTB_OutDir) Then CTB_fso.CreateFolder CTB_OutDir
	If Err.Number <> 0 Or Not CTB_fso.FolderExists(CTB_OutDir) Then
		' Fall back to a folder relative to VPX's working directory; the runner looks there too.
		Err.Clear
		CTB_OutDir = "captive_testbed_out"
		If Not CTB_fso.FolderExists(CTB_OutDir) Then CTB_fso.CreateFolder CTB_OutDir
	End If
	If Not CTB_fso.FolderExists(CTB_Path("traj")) Then CTB_fso.CreateFolder CTB_Path("traj")
	Err.Clear
	On Error GoTo 0
End Sub

Sub CTB_Append(rel, text)
	Dim f
	On Error Resume Next
	Set f = CTB_fso.OpenTextFile(CTB_Path(rel), 8, True)
	f.Write text
	f.Close
	Err.Clear
	On Error GoTo 0
End Sub

Sub CTB_Log(msg)
	CTB_Append "session.txt", gametime & vbTab & msg & vbLf
	On Error Resume Next
	Debug.Print "CTB: " & msg
	Err.Clear
	On Error GoTo 0
End Sub

'----- small helpers -----
Function CTB_Num(v)
	If IsEmpty(v) Or IsNull(v) Then CTB_Num = "" Else CTB_Num = Round(v, 2)
End Function

Function CTB_Dist2(ax, ay, bx, by)
	CTB_Dist2 = Sqr((ax - bx) ^ 2 + (ay - by) ^ 2)
End Function

Function CTB_InList(v, arr)
	Dim x
	CTB_InList = False
	For Each x In arr
		If x = v Then CTB_InList = True : Exit Function
	Next
End Function

Function CTB_PartInfo(name)
	Dim m
	On Error Resume Next
	Dim v : v = Eval(name & ".Collidable")
	If Err.Number <> 0 Then
		m = name & ": NOT IN TABLE (" & Err.Description & ")"
	Else
		m = name & ": collidable=" & v
		Err.Clear
		v = Eval(name & ".IsBottomSolid")
		If Err.Number = 0 Then m = m & " bottomSolid=" & v
		Err.Clear
		m = m & " z=" & Eval(name & ".HeightBottom") & ".." & Eval(name & ".HeightTop")
	End If
	Err.Clear
	On Error GoTo 0
	CTB_PartInfo = m
End Function

Sub CTB_Place(b, x, y, z, vx, vy, vz)
	On Error Resume Next
	b.X = x : b.Y = y : b.Z = z
	b.VelX = vx : b.VelY = vy : b.VelZ = vz
	b.AngMomX = 0 : b.AngMomY = 0 : b.AngMomZ = 0
	Err.Clear
	On Error GoTo 0
End Sub

Sub CTB_SetMachineVar(name, v)
	On Error Resume Next
	glf_machine_vars(name).Value = v
	If Err.Number <> 0 Then CTB_Log "could not set machine var " & name & ": " & Err.Description
	Err.Clear
	On Error GoTo 0
End Sub

Function CTB_MachineVar(name)
	On Error Resume Next
	CTB_MachineVar = glf_machine_vars(name).GetValue()
	Err.Clear
	On Error GoTo 0
End Function

Sub CTB_SetState(s)
	CTB_State = s
	CTB_StateT = gametime
End Sub

'----- the drive -----
' The runner adds a timer part, CTB_Timer, to the staged pack (enabled, 10 ms). If it
' is missing the GLF delay queue drives the test bed instead, once per frame.
Sub CTB_Timer_Timer()
	CTB_Tick
End Sub

Sub CTB_GlfPump(args)
	CTB_Tick
	If CTB_State <> "finished" Then SetDelay "ctb_pump", "CTB_GlfPump", Null, 1
End Sub

Function CTB_OnReset(args)
	If Not CTB_UsingGlfPump Then
		On Error Resume Next
		Dim en : en = CTB_Timer.Enabled
		If Err.Number <> 0 Then
			CTB_UsingGlfPump = True
			SetDelay "ctb_pump", "CTB_GlfPump", Null, 1
		End If
		Err.Clear
		On Error GoTo 0
	End If
	If IsObject(args(1)) Then
		Set CTB_OnReset = args(1)
	Else
		CTB_OnReset = args(1)
	End If
End Function
AddPinEventListener "reset_complete", "ctb_boot", "CTB_OnReset", 1, Null

Sub CTB_SetTickMs(ms)
	If CTB_UsingGlfPump Then Exit Sub
	On Error Resume Next
	If CTB_Timer.Interval <> ms Then CTB_Timer.Interval = ms
	Err.Clear
	On Error GoTo 0
End Sub

Sub CTB_Tick()
	Select Case CTB_State
		Case "boot" : CTB_TickBoot
		Case "next" : CTB_TickNext
		Case "wait_drain" : CTB_TickWaitDrain
		Case "run" : CTB_TickRun
		Case "recover" : CTB_TickRecover
		Case "settle" : If gametime - CTB_StateT > CTB_C("settle_ms", 1500) Then CTB_SetState "next"
		Case "finished"
	End Select
End Sub

Sub CTB_TickBoot()
	If gametime < CTB_C("boot_delay_ms", 5000) Then Exit Sub
	If Not IsObject(LoganBall) Then Exit Sub
	If Not glf_machine_vars.Exists("captive_ball_captive") Then Exit Sub
	If Not TroughIsFull() Then Exit Sub
	If Abs(LoganBall.VelX) + Abs(LoganBall.VelY) + Abs(LoganBall.VelZ) > 0.2 Then Exit Sub
	CTB_Boot
End Sub

Sub CTB_Boot()
	Dim sw, k, msg
	CTB_Booted = True
	CTB_LoadConfig
	CTB_EnsureDirs
	Set CTB_Ball = LoganBall
	CTB_HomeX = CTB_Ball.X : CTB_HomeY = CTB_Ball.Y : CTB_HomeZ = CTB_Ball.Z
	On Error Resume Next
	CTB_OrigMass = CTB_Ball.Mass
	CTB_OrigRadius = CTB_Ball.Radius
	Err.Clear
	On Error GoTo 0

	CTB_Log "test bed start, gametime " & gametime & ", " & Now()
	CTB_Log "build: " & CTB_C("build_label", "?")
	On Error Resume Next
	CTB_Log "VPX version: " & Version
	Err.Clear
	On Error GoTo 0
	CTB_Log "driver: " & CTB_IIf(CTB_UsingGlfPump, "GLF delay queue (no CTB_Timer part)", "CTB_Timer")
	CTB_Log "parts: " & CTB_PartInfo("DrainSubwayLid")
	CTB_Log "parts: " & CTB_PartInfo("DrainSubwayOuterWall")
	CTB_Log "parts: " & CTB_PartInfo("DrainSubway")
	CTB_Log "LoganBall home x=" & Round(CTB_HomeX, 1) & " y=" & Round(CTB_HomeY, 1) & " z=" & Round(CTB_HomeZ, 1) & _
		" mass=" & CTB_OrigMass & " radius=" & CTB_OrigRadius
	On Error Resume Next
	CTB_Log "trough ball 1: mass=" & gBOT(0).Mass & " radius=" & gBOT(0).Radius
	Err.Clear
	On Error GoTo 0

	For Each sw In glf_switches
		AddPinEventListener sw.Name & "_active", "ctb_sw", "CTB_OnSwitch", 1, sw.Name
	Next
	AddPinEventListener "captive_ball_is_home", "ctb_home", "CTB_OnHome", 1, Null
	AddPinEventListener "captive_return_done", "ctb_done", "CTB_OnReturnDone", 1, Null

	CTB_Append "results.tsv", Join(Array("scenario", "run", "outcome", "detail", "t_end", _
		"start", "trigger", "drain_kick_angle", "drain_kick_force", "subway_kick_angle", "subway_kick_force", "ball_mass", "ball_radius", _
		"t_subway_hit", "t_subway_eject", "t_ramp_kicker", "t_upper_kicker", "t_home", "t_return_done", _
		"subway_max_z", "subway_max_z_x", "subway_max_z_y", "subway_max_z_t", "min_z", _
		"end_x", "end_y", "end_z", "switches", "traj"), vbTab) & vbLf

	CTB_ScnKeys = CTB_Scns.Keys
	CTB_ScnIdx = 0
	CTB_RunIdx = 0
	CTB_Log CTB_Scns.Count & " scenario(s)"
	CTB_SetState "next"
End Sub

Function CTB_IIf(c, a, b)
	If c Then CTB_IIf = a Else CTB_IIf = b
End Function

'----- between runs -----
Function CTB_CleanState()
	Dim m : m = ""
	If CTB_Dist2(CTB_Ball.X, CTB_Ball.Y, CTB_HomeX, CTB_HomeY) > 40 Then m = m & " ball not home"
	If Abs(CTB_Ball.VelX) + Abs(CTB_Ball.VelY) + Abs(CTB_Ball.VelZ) > 1 Then m = m & " ball moving"
	If Drain.BallCntOver <> 0 Then m = m & " drain not empty"
	If Not TroughIsFull() Then m = m & " trough not full"
	If s_DrainSubwayKicker.BallCntOver <> 0 Then m = m & " subway kicker not empty"
	If s_CaptiveRampKicker.BallCntOver <> 0 Then m = m & " ramp kicker not empty"
	If s_CaptiveRampUpperKicker.BallCntOver <> 0 Then m = m & " upper kicker not empty"
	If glf_gameStarted Then m = m & " a game is running"
	CTB_CleanState = Trim(m)
End Function

Sub CTB_TickNext()
	Dim dirty
	CTB_SetTickMs CTB_C("tick_ms", 10)
	If CTB_ScnIdx > UBound(CTB_ScnKeys) Then
		CTB_Finish "all scenarios done"
		Exit Sub
	End If
	Set CTB_Scn = CTB_Scns(CTB_ScnKeys(CTB_ScnIdx))
	If CTB_RunIdx >= CTB_Scn("repeat") Then
		CTB_ScnIdx = CTB_ScnIdx + 1
		CTB_RunIdx = 0
		Exit Sub
	End If
	dirty = CTB_CleanState()
	If dirty <> "" Then
		CTB_DirtyTries = CTB_DirtyTries + 1
		CTB_Log "not ready for the next run (" & dirty & "), try " & CTB_DirtyTries
		If CTB_DirtyTries > 3 Then
			CTB_Finish "aborted: table not back to a clean state (" & dirty & ")"
			Exit Sub
		End If
		CTB_Recover
		Exit Sub
	End If
	CTB_DirtyTries = 0
	CTB_StartRun
End Sub

Sub CTB_Finish(why)
	CTB_Log "finished: " & why
	CTB_SetState "finished"
	On Error Resume Next
	CTB_Timer.Enabled = False
	Err.Clear
	CTB_Append "DONE", why & vbLf
	On Error GoTo 0
End Sub

'----- a run -----
Sub CTB_StartRun()
	Dim s : Set s = CTB_Scn
	CTB_RunNo = CTB_RunNo + 1
	CTB_Phase = "setup"
	CTB_Outcome = "" : CTB_Detail = ""
	CTB_TSubwayHit = Empty : CTB_TSubwayEject = Empty : CTB_TRampKicker = Empty
	CTB_TUpperKicker = Empty : CTB_THome = Empty : CTB_TDone = Empty
	CTB_MaxZ = -1E+30 : CTB_MaxZX = Empty : CTB_MaxZY = Empty : CTB_MaxZT = Empty : CTB_MinZ = 1E+30
	CTB_Switches = ""
	ReDim CTB_Traj(2000) : CTB_TrajN = 0
	CTB_SlowSince = Empty
	CTB_ReturnDone = False
	CTB_SwCount.RemoveAll
	CTB_T0 = gametime

	CTB_Log "run " & CTB_RunNo & ": " & s("name") & " #" & (CTB_RunIdx + 1) & " of " & s("repeat") & " (start " & s("start") & ")" & _
		CTB_IIf(UBound(s("disable_parts")) >= 0, " without " & Join(s("disable_parts"), ", "), "")

	On Error Resume Next
	If Not IsEmpty(s("ball_mass")) Then CTB_Ball.Mass = s("ball_mass")
	If Not IsEmpty(s("ball_radius")) Then CTB_Ball.Radius = s("ball_radius")
	Err.Clear
	On Error GoTo 0

	CTB_SetCollidable s("disable_parts"), False

	If Not IsEmpty(s("subway_kick_force")) Then
		glf_ball_devices("drain_subway_kicker").EjectCallback = "CTB_DrainSubwayKickerEject"
	End If

	' What the game has done by the time the last ball of a Logan multiball drains:
	' the captive ball is out of captivity, and the captive ramp kicker hold is off.
	CTB_SetMachineVar "captive_ball_captive", 0
	CTB_SetMachineVar "captive_returning", 0
	CTB_SetMachineVar "captive_capture_pending", 0
	DispatchPinEvent "disable_captive_ramp_kicker_hold", Null
	' Drop target 2 stands between the upper kicker and the captive spot. Attract mode
	' raises it (reset_complete); Logan qualify knocks it down and it stays down until
	' the next ball starts or another mode resets it.
	Dim dt2 : dt2 = s("dt2")
	If IsEmpty(dt2) Then dt2 = CTB_C("dt2", "down")
	If dt2 = "down" Then DispatchPinEvent "dt2_knockdown", Null
	If dt2 = "up" Then DispatchPinEvent "dt2_reset", Null

	Select Case s("start")
		Case "drain"
			CTB_Phase = "drain"
			CTB_Place CTB_Ball, Drain.X, Drain.Y, 25, 0, 0, 0
			CTB_SetState "wait_drain"
		Case "subway_kicker"
			CTB_Phase = "subway"
			CTB_TSubwayHit = 0
			CTB_Place CTB_Ball, s_DrainSubwayKicker.X, s_DrainSubwayKicker.Y, CTB_C("subway_kicker_z", -32), 0, 0, 0
			CTB_SetState "run"
		Case "position"
			CTB_Phase = "subway"
			CTB_TSubwayHit = 0 : CTB_TSubwayEject = 0
			s_CaptiveRampUpperKicker.Enabled = True
			CTB_Place CTB_Ball, s("x"), s("y"), s("z"), s("vx"), s("vy"), s("vz")
			CTB_SetState "run"
		Case Else
			CTB_EndRun "setup_failed", "unknown start '" & s("start") & "'"
	End Select
End Sub

Sub CTB_TickWaitDrain()
	CTB_Sample
	If Drain.BallCntOver = 1 Then
		If gametime - CTB_StateT >= CTB_C("drain_settle_ms", 600) Then
			CTB_Log "ball in the drain, trigger: " & CTB_Scn("trigger")
			CTB_T0 = gametime
			CTB_TrajN = 0
			If CTB_Scn("trigger") = "recovery" Then
				CaptiveRecoveryStart Null      ' the table's own attract-mode recovery
			ElseIf Not IsEmpty(CTB_Scn("drain_kick_force")) Then
				Drain.kick CTB_Scn("drain_kick_angle"), CTB_Scn("drain_kick_force")
			Else
				KickDrainToCaptivity           ' what ReturnCaptiveFromDrain calls
			End If
			CTB_SetState "run"
		End If
	ElseIf gametime - CTB_StateT > 3000 Then
		CTB_EndRun "setup_failed", "drain never caught the ball"
	End If
End Sub

' Same as DrainSubwayKickerEject (14_ZKIC), with the scenario's kick.
Sub CTB_DrainSubwayKickerEject(ball)
	If IsNull(ball) Then Exit Sub
	If Not IsObject(ball) Then Exit Sub
	SoundSaucerKick 1, s_DrainSubwayKicker
	s_DrainSubwayKicker.Kick CTB_Scn("subway_kick_angle"), CTB_Scn("subway_kick_force")
	s_CaptiveRampUpperKicker.Enabled = True
End Sub

Sub CTB_Sample()
	Dim b, t, sp
	Set b = CTB_Ball
	t = gametime - CTB_T0
	If CTB_TrajN > UBound(CTB_Traj) Then ReDim Preserve CTB_Traj(UBound(CTB_Traj) * 2)
	CTB_Traj(CTB_TrajN) = t & vbTab & Round(b.X, 2) & vbTab & Round(b.Y, 2) & vbTab & Round(b.Z, 2) & vbTab & _
		Round(b.VelX, 3) & vbTab & Round(b.VelY, 3) & vbTab & Round(b.VelZ, 3) & vbTab & CTB_Phase & vbTab & CTB_State
	CTB_TrajN = CTB_TrajN + 1
End Sub

Function CTB_InSubwayZone(x, y)
	' The hairpin and the left leg (above the captive ramp kicker), and the right leg.
	' Nothing on the route home is above playfield level here.
	CTB_InSubwayZone = (y < CTB_C("zone_left_leg_max_y", 440) And x > CTB_C("zone_min_x", 660)) Or _
		(x > CTB_C("zone_right_leg_min_x", 845) And y < CTB_C("zone_right_leg_max_y", 2040))
End Function

Sub CTB_TickRun()
	Dim b, t, sp, x, y, z
	Set b = CTB_Ball
	t = gametime - CTB_T0
	CTB_Sample
	x = b.X : y = b.Y : z = b.Z

	' dense sampling just after the subway kick (the hairpin)
	If Not IsEmpty(CTB_TSubwayEject) And IsEmpty(CTB_TRampKicker) Then
		If t >= CTB_TSubwayEject + CTB_C("dense_from_ms", 150) And t <= CTB_TSubwayEject + CTB_C("dense_to_ms", 700) Then
			CTB_SetTickMs CTB_C("dense_tick_ms", 1)
		Else
			CTB_SetTickMs CTB_C("tick_ms", 10)
		End If
	End If

	If CTB_Phase = "subway" Then
		If IsEmpty(CTB_TSubwayEject) Then
			If CTB_Dist2(x, y, s_DrainSubwayKicker.X, s_DrainSubwayKicker.Y) > 30 Then CTB_TSubwayEject = t
		End If
		If z > CTB_MaxZ And Not IsEmpty(CTB_TSubwayEject) Then
			CTB_MaxZ = z : CTB_MaxZX = x : CTB_MaxZY = y : CTB_MaxZT = t
		End If
	End If
	If z < CTB_MinZ Then CTB_MinZ = z

	If CTB_Outcome <> "" Then CTB_EndRun CTB_Outcome, CTB_Detail : Exit Sub

	If CTB_ReturnDone Then
		If CTB_Dist2(x, y, CTB_HomeX, CTB_HomeY) <= CTB_C("home_radius", 40) Then
			CTB_EndRun "home", ""
		Else
			CTB_EndRun "home_left", "ball at " & Round(x) & "," & Round(y) & "," & Round(z)
		End If
		Exit Sub
	End If
	If z < CTB_C("fall_z", -250) Then CTB_EndRun "fell", "" : Exit Sub
	If x < -50 Or x > 1002 Or y < -50 Or y > 2212 Or z > 500 Then CTB_EndRun "out_of_bounds", "" : Exit Sub
	If CTB_Phase = "subway" And Not IsEmpty(CTB_TSubwayEject) Then
		If z > CTB_C("escape_z", -25) And CTB_InSubwayZone(x, y) Then
			CTB_EndRun "escaped_up", "center z " & Round(z, 1) & " at " & Round(x) & "," & Round(y)
			Exit Sub
		End If
	End If

	sp = Abs(b.VelX) + Abs(b.VelY) + Abs(b.VelZ)
	If sp < CTB_C("stall_speed", 0.3) And CTB_Phase <> "home" Then
		If IsEmpty(CTB_SlowSince) Then CTB_SlowSince = t
		If t - CTB_SlowSince > CTB_C("stall_ms", 4000) Then
			CTB_EndRun "stalled", "at " & Round(x) & "," & Round(y) & "," & Round(z) & " phase " & CTB_Phase
			Exit Sub
		End If
	Else
		CTB_SlowSince = Empty
	End If
	If t > CTB_Scn("timeout_ms") Then CTB_EndRun "timeout", "phase " & CTB_Phase : Exit Sub
End Sub

'----- GLF events during a run -----
Sub CTB_OnSwitch(args)
	Dim sw, t
	sw = args(0)
	If CTB_State <> "run" And CTB_State <> "wait_drain" Then Exit Sub
	t = gametime - CTB_T0
	CTB_Switches = CTB_Switches & sw & "@" & t & ";"
	CTB_SwCount(sw) = CTB_SwCount(sw) + 1
	CTB_Log "  " & t & " ms: " & sw & CTB_IIf(CTB_SwCount(sw) > 1, " (x" & CTB_SwCount(sw) & ")", "") & _
		" at " & Round(CTB_Ball.X) & "," & Round(CTB_Ball.Y) & "," & Round(CTB_Ball.Z)
	' A kicker that keeps getting the ball back (e.g. the upper kicker's kick bouncing off
	' a raised drop target) never stalls: end the run.
	If CTB_SwCount(sw) > CTB_C("max_switch_repeats", 4) And CTB_Outcome = "" Then
		CTB_Outcome = "loop:" & sw
		CTB_Detail = CTB_SwCount(sw) & " hits, phase " & CTB_Phase
	End If
	Select Case sw
		Case "s_DrainSubwayKicker"
			If IsEmpty(CTB_TSubwayHit) Then CTB_TSubwayHit = t
			If CTB_Phase = "drain" Then CTB_Phase = "subway"
		Case "s_CaptiveRampKicker"
			If IsEmpty(CTB_TRampKicker) Then CTB_TRampKicker = t
			CTB_Phase = "ramp"
		Case "s_CaptiveRampUpperKicker"
			If IsEmpty(CTB_TUpperKicker) Then CTB_TUpperKicker = t
			CTB_Phase = "upper"
		Case "s_captive_ball"
			CTB_Phase = "home"
		Case Else
			If Not CTB_InList(sw, CTB_C("allowed_switches", Array())) And CTB_Outcome = "" Then
				CTB_Outcome = "switch:" & sw
				CTB_Detail = "phase " & CTB_Phase & " at " & Round(CTB_Ball.X) & "," & Round(CTB_Ball.Y) & "," & Round(CTB_Ball.Z)
			End If
	End Select
End Sub

Sub CTB_OnHome(args)
	If CTB_State = "run" And IsEmpty(CTB_THome) Then CTB_THome = gametime - CTB_T0
End Sub

Sub CTB_OnReturnDone(args)
	If CTB_State <> "run" Then Exit Sub
	CTB_TDone = gametime - CTB_T0
	CTB_ReturnDone = True
End Sub

'----- ending a run -----
Sub CTB_EndRun(outcome, detail)
	Dim s, tf, f, i, line
	Set s = CTB_Scn
	tf = "traj/" & s("name") & "_" & Right("000" & (CTB_RunIdx + 1), 3) & ".tsv"
	On Error Resume Next
	Set f = CTB_fso.OpenTextFile(CTB_Path(tf), 2, True)
	f.WriteLine "t" & vbTab & "x" & vbTab & "y" & vbTab & "z" & vbTab & "vx" & vbTab & "vy" & vbTab & "vz" & vbTab & "phase" & vbTab & "state"
	For i = 0 To CTB_TrajN - 1
		f.WriteLine CTB_Traj(i)
	Next
	f.Close
	Err.Clear
	On Error GoTo 0

	line = Join(Array(s("name"), CTB_RunIdx + 1, outcome, detail, gametime - CTB_T0, _
		s("start"), s("trigger"), CTB_Num(s("drain_kick_angle")), CTB_Num(s("drain_kick_force")), _
		CTB_Num(s("subway_kick_angle")), CTB_Num(s("subway_kick_force")), CTB_Num(s("ball_mass")), CTB_Num(s("ball_radius")), _
		CTB_Num(CTB_TSubwayHit), CTB_Num(CTB_TSubwayEject), CTB_Num(CTB_TRampKicker), CTB_Num(CTB_TUpperKicker), CTB_Num(CTB_THome), CTB_Num(CTB_TDone), _
		CTB_IIf(CTB_MaxZ > -1E+29, Round(CTB_MaxZ, 2), ""), CTB_Num(CTB_MaxZX), CTB_Num(CTB_MaxZY), CTB_Num(CTB_MaxZT), Round(CTB_MinZ, 2), _
		Round(CTB_Ball.X, 1), Round(CTB_Ball.Y, 1), Round(CTB_Ball.Z, 1), CTB_Switches, tf), vbTab)
	CTB_Append "results.tsv", line & vbLf
	CTB_Log "  -> " & outcome & CTB_IIf(detail <> "", " (" & detail & ")", "")

	CTB_RunIdx = CTB_RunIdx + 1
	If outcome <> "home" Then
		CTB_Recover
	Else
		CTB_RestoreRunSettings
		CTB_SetState "settle"
	End If
End Sub

Sub CTB_SetCollidable(names, v)
	Dim n
	For Each n In names
		On Error Resume Next
		Eval(n).Collidable = v
		If Err.Number <> 0 Then CTB_Log "  could not set " & n & ".Collidable: " & Err.Description
		Err.Clear
		On Error GoTo 0
	Next
End Sub

Sub CTB_RestoreRunSettings()
	CTB_SetCollidable CTB_Scn("disable_parts"), True
	On Error Resume Next
	glf_ball_devices("drain_subway_kicker").EjectCallback = "DrainSubwayKickerEject"
	CTB_Ball.Mass = CTB_OrigMass
	CTB_Ball.Radius = CTB_OrigRadius
	Err.Clear
	On Error GoTo 0
	CTB_SetTickMs CTB_C("tick_ms", 10)
End Sub

' Put LoganBall back at the captive spot and GLF's captive state back to "home".
' A kicker only forgets a ball when physics sees the ball leave its circle: moving the
' ball away (or switching the kicker off first) leaves BallCntOver at 1 for good. So a
' held ball is kicked out sideways, with the kicker still on, and only moved home once
' the kicker has let it go (VPX fires UnHit, GLF sees an ordinary eject).
Dim CTB_RecoverTries, CTB_RecoverKickT

Sub CTB_Recover()
	CTB_RestoreRunSettings
	CTB_RecoverTries = 0
	CTB_RecoverKickT = -100000
	CTB_SetState "recover"
End Sub

' The direction each kicker normally ejects in, so the release kick has room to go.
Function CTB_ReleaseAngle(name)
	Select Case name
		Case "s_CaptiveRampUpperKicker" : CTB_ReleaseAngle = -160
		Case "s_CaptiveRampKicker" : CTB_ReleaseAngle = -167
		Case "s_DrainSubwayKicker" : CTB_ReleaseAngle = 8
		Case "s_HiddenUpperRightKicker" : CTB_ReleaseAngle = 160
		Case "s_DropTargetKicker" : CTB_ReleaseAngle = -110
		Case "s_VUK1" : CTB_ReleaseAngle = -19
		Case "Drain" : CTB_ReleaseAngle = 93
		Case Else : CTB_ReleaseAngle = 0
	End Select
End Function

Function CTB_HoldingKicker()
	Dim n, k
	CTB_HoldingKicker = ""
	For Each n In CTB_Kickers
		On Error Resume Next
		Set k = Eval(n)
		If Err.Number = 0 Then
			If k.BallCntOver > 0 Then
				If CTB_Dist2(CTB_Ball.X, CTB_Ball.Y, k.X, k.Y) < k.Radius + 10 Then CTB_HoldingKicker = n
			End If
		End If
		Err.Clear
		On Error GoTo 0
		If CTB_HoldingKicker <> "" Then Exit Function
	Next
End Function

Sub CTB_TickRecover()
	Dim n, k
	n = CTB_HoldingKicker()
	If n <> "" Then
		If gametime - CTB_RecoverKickT < 400 Then Exit Sub   ' give the last kick time to clear the kicker
		If CTB_RecoverTries >= 8 Then
			CTB_Log "  recover: " & n & " won't let the ball go"
			CTB_RecoverHome
			Exit Sub
		End If
		Set k = Eval(n)
		k.Enabled = True
		k.Kick CTB_ReleaseAngle(n) + 90 * CTB_RecoverTries, 12
		CTB_Log "  recover: kicking the ball out of " & n & CTB_IIf(CTB_RecoverTries > 0, " (try " & (CTB_RecoverTries + 1) & ")", "")
		CTB_RecoverTries = CTB_RecoverTries + 1
		CTB_RecoverKickT = gametime
		Exit Sub
	End If
	' Not in a kicker (any more): wait a moment after a release kick so the kicker's
	' UnHit is through, then put the ball home.
	If gametime - CTB_RecoverKickT < 100 Then Exit Sub
	CTB_RecoverHome
End Sub

Sub CTB_RecoverHome()
	CTB_Place CTB_Ball, CTB_HomeX, CTB_HomeY, CTB_HomeZ, 0, 0, 0
	s_CaptiveRampUpperKicker.Enabled = False
	RemoveDelay "captive_recovery"
	CTB_SetMachineVar "captive_ball_captive", 1
	CTB_SetMachineVar "captive_returning", 0
	CTB_SetMachineVar "captive_capture_pending", 0
	CTB_SetState "settle"
End Sub
'***** end of captive test bed *****
