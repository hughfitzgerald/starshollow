'*******************************************
'  CTB: Captive return test bed
'*******************************************
' NOT part of the table. scripts/captive-testbed.js appends this file (and a
' generated CTB_LoadConfig sub) to a staged copy of the table script, then
' plays that staged pack. See docs/captive-return-debugging.md, "Test bed".
'
' The table runs as usual, in attract mode (no game), except for game_drain
' scenarios, which play a real game (see CTB_TickGame). For each run of each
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
'   not_sent        game_drain: no drained ball reached the subway kicker
'   fell / out_of_bounds  game_drain: also for a ball that was lost before it reached
'                   the subway kicker; the detail names the ball and where it went
'   early_done      knockback: captive_return_done before the ball was home again
'   dt2_down        knockback: home again and settled, but dt2 stayed down
' llmb_scoop scenarios (a second ball in the scoop after Logan is locked away, see
' CTB_TickScoopRun) end "ok" or with the first problem found, all of them in the detail.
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
Dim CTB_KnockedBack, CTB_TKnock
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
Dim CTB_Kicks, CTB_TBallStarted, CTB_SentIdx, CTB_LeftHome, CTB_WasHome, CTB_SecondSent
Dim CTB_UMaxZ, CTB_UMaxZX, CTB_UMaxZY, CTB_UMaxZT

'----- config helpers, called from the generated CTB_LoadConfig -----
Function CTB_NewScenario(name)
	Dim s : Set s = CreateObject("Scripting.Dictionary")
	s("name") = name
	s("base") = name
	s("start") = "drain"          ' drain | subway_kicker | position | game_drain
	s("trigger") = "kick"         ' drain start only: kick | recovery
	s("repeat") = 10
	s("timeout_ms") = 15000
	s("subway_kick_angle") = Empty ' Empty = the table's own DrainSubwayKickerEject
	s("subway_kick_force") = Empty
	s("drain_kick_angle") = Empty  ' Empty = the table's own KickDrainToCaptivity
	s("drain_kick_force") = Empty
	s("ramp_kick_angle") = Empty   ' Empty = CaptiveRampKickerEjectCallback's -167, 22
	s("ramp_kick_force") = Empty
	s("upper_kick_angle") = Empty  ' Empty = CaptiveRampUpperKickerEjectCallback's -160, 45
	s("upper_kick_force") = Empty
	s("kick_force_jitter") = Empty ' +/- random change to every route kick (Empty = settings, default 0)
	s("kick_angle_jitter") = Empty
	s("balls") = 2                 ' game_drain: balls in play when they start draining (2 or 3)
	s("drains") = Empty            ' game_drain: how many of them drain in the run (Empty = 2)
	s("drain_gap_ms") = 300        ' game_drain: time between two drains
	s("ball_mass") = Empty
	s("ball_radius") = Empty
	s("disable_parts") = Array()    ' parts whose Collidable is off for the run (e.g. DrainSubwayLid)
	s("dt2") = Empty                ' down | up | as_is (Empty = settings "dt2", default down)
	s("raise_dt2_on_arrival") = False ' post dt2_enable_keepup on captive_ball_is_home, as the table did before 899beee
	s("second_after") = Empty      ' llmb_scoop: when the second ball goes into the scoop: home | capture | drain (Empty = no second ball)
	s("second_ms") = 0             ' llmb_scoop: ms after captive_ball_is_home (home), logan_ball_captured (capture) or ball 3's drain with lost (drain: while that ball is on its way home)
	s("minigame") = Empty          ' llmb_scoop: light this minigame (e.g. town_meeting) when the second ball goes in
	s("mystery") = False           ' llmb_scoop: mystery lit (shot_mystery_ready 1) when the second ball goes in
	s("lost") = False              ' llmb_scoop: lose the multiball instead: balls 1 and 3 drain, so the last drain goes home through the subway; B is the ball left
	s("lost_gap_ms") = 1500        ' llmb_scoop with lost: ms between ball 1 and ball 3 going into the drain
	s("drop_speed") = Empty        ' game_drain / llmb_scoop: a drained ball comes down the funnel at this speed (VPX units per 10 ms) instead of dropping in at drop_vy (Empty = settings)
	s("knockback_ms") = Empty     ' ms after the ball reaches the captive spot: put it back in the captive ramp kicker, as if the live ball knocked it up the lane before it settled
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
	If CTB_Booted Then
		CTB_HoldParked
		If CTB_State = "run" Or CTB_State = "game_cleanup" Then CTB_WatchDrain
	End If
	Select Case CTB_State
		Case "boot" : CTB_TickBoot
		Case "next" : CTB_TickNext
		Case "wait_drain" : CTB_TickWaitDrain
		Case "run" : If CTB_Scn("start") = "llmb_scoop" Then CTB_TickScoopRun Else CTB_TickRun
		Case "recover" : CTB_TickRecover
		Case "game" : CTB_TickGame
		Case "game_cleanup" : CTB_TickGameCleanup
		Case "endgame" : CTB_TickEndgame
		Case "await_home" : CTB_TickAwaitHome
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
	CTB_Log "parts: " & CTB_PartInfo("InvisibleCaptiveBallCeiling")
	CTB_Log "parts: " & CTB_PartInfo("DrainSubwayGate")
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
	AddPinEventListener "ball_started", "ctb_ball_started", "CTB_OnBallStarted", 1, Null
	' game_drain: what the game does with each drain, before and after GLF's own handlers
	AddPinEventListener "ball_drain", "ctb_drain_pre", "CTB_OnBallDrainPre", 100000, Null
	AddPinEventListener "ball_drain", "ctb_drain_post", "CTB_OnBallDrainPost", -100000, Null
	AddPinEventListener "return_captive_from_drain", "ctb_return_from_drain", "CTB_OnGameEvent", 1, "return_captive_from_drain"
	AddPinEventListener "ball_will_end", "ctb_ball_will_end", "CTB_OnGameEvent", 1, "ball_will_end"
	AddPinEventListener "captive_ball_is_home", "ctb_is_home_log", "CTB_OnGameEvent", 1, "captive_ball_is_home"
	CTB_ScoopListen
	' No high score entry at game end: every game_drain / llmb_scoop game beats the high
	' score table (the Logan jackpot alone is 7.5M), and initials entry waits 45 s for its
	' timeout. GLF's high_scores mode starts on game_ending, the table's high_score mode
	' on game_end_pause_done; without both start listeners the game ends straight away
	' and nothing is written to the high score table.
	If CTB_C("disable_high_scores", True) Then
		RemovePinEventListener "game_ending", "mode_high_scores_start"
		RemovePinEventListener "game_end_pause_done", "mode_high_score_start"
		CTB_Log "high score entry disabled (settings: disable_high_scores)"
	End If

	If IsEmpty(CTB_C("seed", Empty)) Then
		Randomize
	Else
		Rnd -1
		Randomize CTB_C("seed", 1)
	End If

	CTB_Append "results.tsv", Join(Array("scenario", "run", "outcome", "detail", "t_end", _
		"start", "trigger", "drain_kick_angle", "drain_kick_force", "subway_kick_angle", "subway_kick_force", "ball_mass", "ball_radius", _
		"ramp_kick_angle", "ramp_kick_force", "upper_kick_angle", "upper_kick_force", "kick_force_jitter", "kick_angle_jitter", _
		"base", "balls", "drains", "drain_gap_ms", "sent_ball", "t_ball_started", "kicks", _
		"t_subway_hit", "t_subway_eject", "t_ramp_kicker", "t_upper_kicker", "t_home", "t_return_done", _
		"subway_max_z", "subway_max_z_x", "subway_max_z_y", "subway_max_z_t", "min_z", _
		"upper_max_z", "upper_max_z_x", "upper_max_z_y", "upper_max_z_t", _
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
' A game_drain run may start with a game already running (the ball before ended and
' the next one is in the plunger lane); every other run needs attract mode.
Function CTB_CleanState(inGame)
	Dim m : m = ""
	If CTB_Dist2(CTB_Ball.X, CTB_Ball.Y, CTB_HomeX, CTB_HomeY) > 40 Then m = m & " ball not home"
	If Abs(CTB_Ball.VelX) + Abs(CTB_Ball.VelY) + Abs(CTB_Ball.VelZ) > 1 Then m = m & " ball moving"
	If Drain.BallCntOver <> 0 Then m = m & " drain not empty"
	If s_DrainSubwayKicker.BallCntOver <> 0 Then m = m & " subway kicker not empty"
	If s_CaptiveRampKicker.BallCntOver <> 0 Then m = m & " ramp kicker not empty"
	If s_CaptiveRampUpperKicker.BallCntOver <> 0 Then m = m & " upper kicker not empty"
	If CTB_ParkedCount() > 0 Then m = m & " balls still parked"
	If glf_gameStarted Then
		If Not inGame Then m = m & " a game is running"
		If inGame And Not PlungerHasBall Then m = m & " no ball in the plunger lane"
	Else
		If Not TroughIsFull() Then m = m & " trough not full"
	End If
	CTB_CleanState = Trim(m)
End Function

Function CTB_IsGame(s)
	CTB_IsGame = (s("start") = "game_drain" Or s("start") = "llmb_scoop")
End Function

Sub CTB_TickNext()
	Dim dirty
	CTB_SetTickMs CTB_C("tick_ms", 10)
	If CTB_ScnIdx > UBound(CTB_ScnKeys) Then
		If glf_gameStarted Then
			CTB_Log "all scenarios done; draining the game that is still running"
			CTB_StartEndgame
			Exit Sub
		End If
		CTB_Finish "all scenarios done"
		Exit Sub
	End If
	Set CTB_Scn = CTB_Scns(CTB_ScnKeys(CTB_ScnIdx))
	If CTB_RunIdx >= CTB_Scn("repeat") Then
		CTB_ScnIdx = CTB_ScnIdx + 1
		CTB_RunIdx = 0
		Exit Sub
	End If
	' Leaving the game scenarios: play the game out first.
	If glf_gameStarted And Not CTB_IsGame(CTB_Scn) Then
		CTB_Log "a game is still running: draining it before " & CTB_Scn("name")
		CTB_StartEndgame
		Exit Sub
	End If
	dirty = CTB_CleanState(CTB_IsGame(CTB_Scn))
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
	CTB_KnockedBack = False : CTB_TKnock = Empty
	CTB_SwCount.RemoveAll
	CTB_Kicks = "" : CTB_TBallStarted = Empty : CTB_SentIdx = Empty : CTB_LeftHome = "" : CTB_WasHome = False : CTB_SecondSent = ""
	CTB_UMaxZ = -1E+30 : CTB_UMaxZX = Empty : CTB_UMaxZY = Empty : CTB_UMaxZT = Empty
	CTB_T0 = gametime

	CTB_Log "run " & CTB_RunNo & ": " & s("name") & " #" & (CTB_RunIdx + 1) & " of " & s("repeat") & " (start " & s("start") & ")" & _
		CTB_IIf(UBound(s("disable_parts")) >= 0, " without " & Join(s("disable_parts"), ", "), "")

	On Error Resume Next
	If Not IsEmpty(s("ball_mass")) Then CTB_Ball.Mass = s("ball_mass")
	If Not IsEmpty(s("ball_radius")) Then CTB_Ball.Radius = s("ball_radius")
	Err.Clear
	On Error GoTo 0

	CTB_SetCollidable s("disable_parts"), False

	If CTB_Overrides("subway") Then glf_ball_devices("drain_subway_kicker").EjectCallback = "CTB_DrainSubwayKickerEject"
	If CTB_Overrides("ramp") Then glf_ball_devices("captive_ramp_kicker").EjectCallback = "CTB_CaptiveRampKickerEject"
	If CTB_Overrides("upper") Then glf_ball_devices("captive_ramp_upper_kicker").EjectCallback = "CTB_CaptiveRampUpperKickerEject"

	If CTB_IsGame(s) Then
		' A real game: the game sets the scene up itself (see CTB_TickGame).
		CTB_Phase = "game"
		CTB_GStep = "start"
		CTB_GThird = False
		CTB_GBallN = 0
		CTB_SetState "game"
		Exit Sub
	End If

	' Stop the basement mode's settle, so a ball put home by the last run's clean-up
	' doesn't end it in this run and put dt2 back up behind CTB_ApplyDt2.
	DispatchPinEvent "captive_return_away", Null
	CTB_FreeCaptive
	CTB_ApplyDt2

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

' What the game has done by the time the last ball of a Logan multiball drains:
' the captive ball is out of captivity, and the captive ramp kicker hold is off.
Sub CTB_FreeCaptive()
	CTB_SetMachineVar "captive_ball_captive", 0
	CTB_SetMachineVar "captive_returning", 0
	CTB_SetMachineVar "captive_capture_pending", 0
	DispatchPinEvent "disable_captive_ramp_kicker_hold", Null
End Sub

' Drop target 2 stands between the upper kicker and the captive spot. Attract mode
' raises it (reset_complete); Logan qualify knocks it down and it stays down until
' the next ball starts or another mode resets it.
Sub CTB_ApplyDt2()
	Dim dt2 : dt2 = CTB_Scn("dt2")
	If IsEmpty(dt2) Then dt2 = CTB_C("dt2", "down")
	If dt2 = "down" Then DispatchPinEvent "dt2_knockdown", Null
	If dt2 = "up" Then DispatchPinEvent "dt2_reset", Null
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
				OpenDrainSubwayGate            ' as KickDrainToCaptivity does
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

' ----- kick overrides -----
' The three kicks on the route home. A scenario changes one by giving its angle or
' force, or all of them by giving a jitter (a random change on every kick, so that
' repeated runs are not all the same run). The table's own values are the defaults.
Function CTB_Jitter(key)
	CTB_Jitter = CTB_Scn(key)
	If IsEmpty(CTB_Jitter) Then CTB_Jitter = CTB_C(key, 0)
End Function

Function CTB_Overrides(which)
	CTB_Overrides = Not IsEmpty(CTB_Scn(which & "_kick_force")) Or Not IsEmpty(CTB_Scn(which & "_kick_angle")) Or _
		CTB_Jitter("kick_force_jitter") > 0 Or CTB_Jitter("kick_angle_jitter") > 0
End Function

' Array(angle, force) for this kick, and a note of it in the run's "kicks" column.
Function CTB_KickFor(which, defAngle, defForce)
	Dim a, f
	a = CTB_Scn(which & "_kick_angle") : If IsEmpty(a) Then a = defAngle
	f = CTB_Scn(which & "_kick_force") : If IsEmpty(f) Then f = defForce
	a = a + (Rnd * 2 - 1) * CTB_Jitter("kick_angle_jitter")
	f = f + (Rnd * 2 - 1) * CTB_Jitter("kick_force_jitter")
	If f < 0 Then f = 0
	CTB_Kicks = CTB_Kicks & which & ":" & Round(a, 2) & "/" & Round(f, 2) & ";"
	CTB_KickFor = Array(a, f)
End Function

' Same as DrainSubwayKickerEject (14_ZKIC), with the scenario's kick.
Sub CTB_DrainSubwayKickerEject(ball)
	Dim k
	If IsNull(ball) Then Exit Sub
	If Not IsObject(ball) Then Exit Sub
	SoundSaucerKick 1, s_DrainSubwayKicker
	k = CTB_KickFor("subway", 8, 85)
	s_DrainSubwayKicker.Kick k(0), k(1)
	s_CaptiveRampUpperKicker.Enabled = True
End Sub

' Same as CaptiveRampKickerEjectCallback, with the scenario's kick home. A kick out to
' the left scoop (freeing the captive ball) is left to the table.
Sub CTB_CaptiveRampKickerEject(ball)
	Dim k
	If IsNull(ball) Then Exit Sub
	If Not IsObject(ball) Then Exit Sub
	If captiveFreePending Then
		CaptiveRampKickerEjectCallback ball
		Exit Sub
	End If
	SoundSaucerKick 1, s_CaptiveRampKicker
	k = CTB_KickFor("ramp", -167, 22)
	s_CaptiveRampKicker.Kick k(0), k(1)
	s_CaptiveRampUpperKicker.Enabled = True
End Sub

' Same as CaptiveRampUpperKickerEjectCallback, with the scenario's kick.
Sub CTB_CaptiveRampUpperKickerEject(ball)
	Dim k
	If IsNull(ball) Then Exit Sub
	If Not IsObject(ball) Then Exit Sub
	SoundSaucerKick 1, s_CaptiveRampUpperKicker
	k = CTB_KickFor("upper", -160, 45)
	s_CaptiveRampUpperKicker.Kick k(0), k(1)
End Sub

Sub CTB_Sample()
	Dim b, t, sp
	Set b = CTB_Ball
	t = gametime - CTB_T0
	If CTB_TrajN > UBound(CTB_Traj) Then ReDim Preserve CTB_Traj(UBound(CTB_Traj) * 2)
	CTB_Traj(CTB_TrajN) = t & vbTab & Round(b.X, 2) & vbTab & Round(b.Y, 2) & vbTab & Round(b.Z, 2) & vbTab & _
		Round(b.VelX, 3) & vbTab & Round(b.VelY, 3) & vbTab & Round(b.VelZ, 3) & vbTab & CTB_Phase & vbTab & CTB_State & vbTab & _
		CTB_IIf(CTB_IsGame(CTB_Scn), "BIP " & glf_BIP & " drain " & Drain.BallCntOver & CTB_GameBalls(), "")
	CTB_TrajN = CTB_TrajN + 1
End Sub

Function CTB_InSubwayZone(x, y)
	' The hairpin and the left leg (above the captive ramp kicker), and the right leg.
	' Nothing on the route home is above playfield level here.
	CTB_InSubwayZone = (y < CTB_C("zone_left_leg_max_y", 440) And x > CTB_C("zone_min_x", 660)) Or _
		(x > CTB_C("zone_right_leg_min_x", 845) And y < CTB_C("zone_right_leg_max_y", 2040))
End Function

Sub CTB_TickRun()
	Dim b, t, sp, x, y, z, i
	Set b = CTB_Ball
	t = gametime - CTB_T0
	CTB_Sample
	x = b.X : y = b.Y : z = b.Z

	' after the upper kicker: the highest point on the way into the captive lane, and
	' dense sampling for the first 1.2 s
	If Not IsEmpty(CTB_TUpperKicker) And CTB_LeftHome = "" Then
		If t > CTB_TUpperKicker + 20 And z > CTB_UMaxZ Then
			CTB_UMaxZ = z : CTB_UMaxZX = x : CTB_UMaxZY = y : CTB_UMaxZT = t
		End If
		If t <= CTB_TUpperKicker + CTB_C("dense_upper_ms", 1200) Then
			CTB_SetTickMs CTB_C("dense_tick_ms", 1)
		Else
			CTB_SetTickMs CTB_C("tick_ms", 10)
		End If
	End If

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

	' knockback: once home, the ball goes back into the captive ramp kicker before it has
	' settled. The run then ends home only when it is back and settled again.
	If Not IsEmpty(CTB_Scn("knockback_ms")) And Not CTB_KnockedBack And Not IsEmpty(CTB_THome) Then
		If t >= CTB_THome + CTB_Scn("knockback_ms") Then
			CTB_KnockedBack = True
			CTB_TKnock = t
			CTB_ReturnDone = False
			CTB_WasHome = False : CTB_LeftHome = ""
			CTB_Phase = "ramp"
			CTB_Log "  " & t & " ms: knocked back into s_CaptiveRampKicker (dt2 " & CTB_IIf(DTDropped(2), "down", "up") & _
				", captive_returning " & CTB_MachineVar("captive_returning") & ")"
			CTB_Place b, s_CaptiveRampKicker.X, s_CaptiveRampKicker.Y, CTB_C("ramp_kicker_z", -87), 0, 0, 0
			Exit Sub
		End If
	End If

	' Where and how fast the ball left the captive spot, if it does after reaching it.
	If CTB_Phase = "home" And Not CTB_WasHome Then
		If CTB_Dist2(x, y, CTB_HomeX, CTB_HomeY) <= CTB_C("home_radius", 40) Then CTB_WasHome = True
	End If
	If CTB_WasHome And CTB_LeftHome = "" Then
		If CTB_Dist2(x, y, CTB_HomeX, CTB_HomeY) > CTB_C("left_home_radius", 70) Then
			CTB_LeftHome = "left home at " & t & " ms, " & Round(x) & "," & Round(y) & "," & Round(z) & _
				" v " & Round(b.VelX, 1) & "," & Round(b.VelY, 1) & "," & Round(b.VelZ, 1)
			CTB_Log "  " & CTB_LeftHome
		End If
	End If

	' game_drain: the balls drain one after the other; until one of them reaches the
	' subway kicker there is nothing to check but the time.
	If CTB_IsGame(CTB_Scn) Then
		CTB_GameDrops t
		If IsEmpty(CTB_TSubwayHit) Then
			' A ball lost on the way (dropped out of the subway before its kicker, say).
			' The run follows it from here, so the recovery puts it back at the captive spot.
			i = CTB_LostGameBall()
			If i > 0 Then
				Set CTB_Ball = CTB_GBalls(i - 1)
				CTB_EndRun CTB_IIf(CTB_Ball.Z < CTB_C("fall_z", -250), "fell", "out_of_bounds"), _
					"ball " & i & " before the subway kicker, at " & CTB_BallWhere(CTB_Ball) & "; BIP " & glf_BIP & ", captive " & CTB_MachineVar("captive_ball_captive")
				Exit Sub
			End If
			If t > CTB_GDropsEndT() + CTB_C("game_send_wait_ms", 5000) Then
				CTB_EndRun "not_sent", "no ball reached the subway kicker; BIP " & glf_BIP & ", drain " & Drain.BallCntOver & _
					", captive " & CTB_MachineVar("captive_ball_captive")
			End If
			Exit Sub
		End If
	End If

	If CTB_ReturnDone And Not (Not IsEmpty(CTB_Scn("knockback_ms")) And Not CTB_KnockedBack) Then
		If CTB_Dist2(x, y, CTB_HomeX, CTB_HomeY) <= CTB_C("home_radius", 40) Then
			' dt2 goes up behind captive_return_done (dt2_enable_keepup): give it time.
			If CTB_KnockedBack And t < CTB_TDone + CTB_C("dt2_up_wait_ms", 500) Then Exit Sub
			If CTB_KnockedBack And DTDropped(2) Then
				CTB_EndRun "dt2_down", "home again, but dt2 stayed down"
			ElseIf CTB_KnockedBack Then
				CTB_EndRun "home", "knocked back at " & CTB_TKnock & " ms; home again, dt2 up"
			Else
				CTB_EndRun "home", ""
			End If
		Else
			CTB_EndRun "home_left", "ball at " & Round(x) & "," & Round(y) & "," & Round(z) & CTB_IIf(CTB_LeftHome <> "", "; " & CTB_LeftHome, "")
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
	If CTB_Scn("start") = "llmb_scoop" Then
		CTB_ScoopSwitch sw, t
		Exit Sub
	End If
	If CTB_IsGame(CTB_Scn) Then
		' The ball that goes home is the one GLF sends to the subway: follow it.
		If sw = "s_DrainSubwayKicker" And IsEmpty(CTB_TSubwayHit) Then
			If IsObject(args(1)) Then
				Set CTB_Ball = args(1)
				CTB_SentIdx = CTB_GIndexOf(CTB_Ball)
				CTB_Log "  ball " & CTB_IIf(IsEmpty(CTB_SentIdx), "?", CTB_SentIdx) & " (in drain order) went to the subway"
			End If
		End If
		' Another ball on the route home: note it, and keep its switches out of this run's.
		If IsObject(args(1)) And Not IsEmpty(CTB_TSubwayHit) Then
			If Not (args(1) Is CTB_Ball) And CTB_InList(sw, CTB_RouteSwitches) Then
				If sw = "s_DrainSubwayKicker" And CTB_SecondSent = "" Then
					CTB_SecondSent = "ball " & CTB_IIf(IsEmpty(CTB_GIndexOf(args(1))), "?", CTB_GIndexOf(args(1))) & _
						" also went to the subway at " & t & " ms (BIP " & glf_BIP & ")"
					CTB_Log "  " & CTB_SecondSent
				End If
				CTB_Switches = CTB_Switches & "other:" & sw & "@" & t & ";"
				CTB_Log "  " & t & " ms: " & sw & " (the other ball)"
				Exit Sub
			End If
		End If
		' Trough and plunger lane switches are the game going on as usual.
		If CTB_StartsWithAny(sw, CTB_C("game_ignore_switches", Array("swTrough", "s_Trigger1"))) Then
			CTB_Switches = CTB_Switches & sw & "@" & t & ";"
			Exit Sub
		End If
	End If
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

Function CTB_StartsWithAny(v, prefixes)
	Dim p
	CTB_StartsWithAny = False
	For Each p In prefixes
		If Left(v, Len(p)) = p Then CTB_StartsWithAny = True : Exit Function
	Next
End Function

Sub CTB_OnBallStarted(args)
	If CTB_State = "run" And IsEmpty(CTB_TBallStarted) Then CTB_TBallStarted = gametime - CTB_T0
End Sub

' ----- game_drain logging -----
Dim CTB_LastDrainCnt : CTB_LastDrainCnt = 0

Function CTB_GameBalls()
	Dim i, m : m = ""
	For i = 0 To CTB_GBallN - 1
		m = m & " b" & (i + 1) & "=" & Round(CTB_GBalls(i).X) & "," & Round(CTB_GBalls(i).Y) & "," & Round(CTB_GBalls(i).Z) & _
			CTB_IIf(CTB_GParked(i), "(parked)", "") & CTB_IIf(CTB_GBalls(i) Is CTB_Ball, "*", "")
	Next
	CTB_GameBalls = m
End Function

Sub CTB_GameLog(msg)
	If Not IsObject(CTB_Scn) Then Exit Sub
	If Not CTB_IsGame(CTB_Scn) Then Exit Sub
	If CTB_State <> "run" And CTB_State <> "game_cleanup" Then Exit Sub
	CTB_Log "  " & (gametime - CTB_T0) & " ms: " & msg & " | BIP " & glf_BIP & ", drain " & Drain.BallCntOver & _
		", captive " & CTB_MachineVar("captive_ball_captive") & " |" & CTB_GameBalls()
End Sub

Function CTB_OnBallDrainPre(args)
	CTB_GameLog "ball_drain (before GLF), unclaimed " & args(1)
	If IsObject(args(1)) Then Set CTB_OnBallDrainPre = args(1) Else CTB_OnBallDrainPre = args(1)
End Function

Function CTB_OnBallDrainPost(args)
	CTB_GameLog "ball_drain (after GLF), unclaimed " & args(1)
	If IsObject(args(1)) Then Set CTB_OnBallDrainPost = args(1) Else CTB_OnBallDrainPost = args(1)
End Function

Sub CTB_OnGameEvent(args)
	CTB_GameLog args(0)
End Sub

' Each tick in a game run: note the drain's count when it changes.
Sub CTB_WatchDrain()
	If Drain.BallCntOver <> CTB_LastDrainCnt Then
		CTB_GameLog "drain count " & CTB_LastDrainCnt & " -> " & Drain.BallCntOver
		CTB_LastDrainCnt = Drain.BallCntOver
	End If
End Sub

Sub CTB_OnHome(args)
	If CTB_State = "run" And IsEmpty(CTB_THome) Then
		CTB_THome = gametime - CTB_T0
		If CTB_Scn("raise_dt2_on_arrival") Then DispatchPinEvent "dt2_enable_keepup", Null
	End If
End Sub

Sub CTB_OnReturnDone(args)
	If CTB_State <> "run" Then Exit Sub
	' A ball put home by the last run's clean-up starts the basement mode's 1.5 s settle,
	' and its captive_return_done can land in this run: only count one that follows
	' this run's ball reaching the captive spot.
	If IsEmpty(CTB_THome) And CTB_Phase <> "home" Then
		CTB_Log "  " & (gametime - CTB_T0) & " ms: captive_return_done from before this run, ignored"
		Exit Sub
	End If
	CTB_TDone = gametime - CTB_T0
	If CTB_KnockedBack And CTB_Phase <> "home" And CTB_Outcome = "" Then
		CTB_Outcome = "early_done"
		CTB_Detail = "captive_return_done at " & CTB_TDone & " ms, ball not home again (phase " & CTB_Phase & ")"
		Exit Sub
	End If
	CTB_ReturnDone = True
End Sub

'----- ending a run -----
Sub CTB_EndRun(outcome, detail)
	Dim s, tf, f, i, line, hb
	Set s = CTB_Scn
	If CTB_SecondSent <> "" Then
		detail = outcome & CTB_IIf(detail <> "", " (" & detail & ")", "") & "; " & CTB_SecondSent
		outcome = "two_sent"
	End If
	tf = "traj/" & s("name") & "_" & Right("000" & (CTB_RunIdx + 1), 3) & ".tsv"
	On Error Resume Next
	Set f = CTB_fso.OpenTextFile(CTB_Path(tf), 2, True)
	f.WriteLine "t" & vbTab & "x" & vbTab & "y" & vbTab & "z" & vbTab & "vx" & vbTab & "vy" & vbTab & "vz" & vbTab & "phase" & vbTab & "state" & vbTab & "game"
	For i = 0 To CTB_TrajN - 1
		f.WriteLine CTB_Traj(i)
	Next
	f.Close
	Err.Clear
	On Error GoTo 0

	line = Join(Array(s("name"), CTB_RunIdx + 1, outcome, detail, gametime - CTB_T0, _
		s("start"), s("trigger"), CTB_Num(s("drain_kick_angle")), CTB_Num(s("drain_kick_force")), _
		CTB_Num(s("subway_kick_angle")), CTB_Num(s("subway_kick_force")), CTB_Num(s("ball_mass")), CTB_Num(s("ball_radius")), _
		CTB_Num(s("ramp_kick_angle")), CTB_Num(s("ramp_kick_force")), CTB_Num(s("upper_kick_angle")), CTB_Num(s("upper_kick_force")), _
		CTB_Num(CTB_Jitter("kick_force_jitter")), CTB_Num(CTB_Jitter("kick_angle_jitter")), _
		s("base"), CTB_IIf(CTB_IsGame(s), s("balls"), ""), CTB_IIf(CTB_IsGame(s), CTB_GDrains(), ""), CTB_IIf(CTB_IsGame(s), s("drain_gap_ms"), ""), _
		CTB_Num(CTB_SentIdx), CTB_Num(CTB_TBallStarted), CTB_Kicks, _
		CTB_Num(CTB_TSubwayHit), CTB_Num(CTB_TSubwayEject), CTB_Num(CTB_TRampKicker), CTB_Num(CTB_TUpperKicker), CTB_Num(CTB_THome), CTB_Num(CTB_TDone), _
		CTB_IIf(CTB_MaxZ > -1E+29, Round(CTB_MaxZ, 2), ""), CTB_Num(CTB_MaxZX), CTB_Num(CTB_MaxZY), CTB_Num(CTB_MaxZT), Round(CTB_MinZ, 2), _
		CTB_IIf(CTB_UMaxZ > -1E+29, Round(CTB_UMaxZ, 2), ""), CTB_Num(CTB_UMaxZX), CTB_Num(CTB_UMaxZY), CTB_Num(CTB_UMaxZT), _
		Round(CTB_Ball.X, 1), Round(CTB_Ball.Y, 1), Round(CTB_Ball.Z, 1), CTB_Switches, tf), vbTab)
	CTB_Append "results.tsv", line & vbLf
	CTB_Log "  -> " & outcome & CTB_IIf(detail <> "", " (" & detail & ")", "")

	CTB_RunIdx = CTB_RunIdx + 1
	If outcome = "two_sent" And CTB_C("stop_on_two_sent", True) Then
		' Two balls on their way to the captive spot: the clean-up can't sort that out.
		CTB_RestoreRunSettings
		CTB_Finish "stopped: two balls went up the drain subway in run " & CTB_RunNo & " (" & s("name") & "); " & CTB_SecondSent
		Exit Sub
	End If
	If s("start") = "llmb_scoop" Then
		CTB_RestoreRunSettings
		CTB_GBallN = 0
		Set hb = CTB_NearestBall(CTB_HomeX, CTB_HomeY, CTB_C("home_radius", 40))
		If Not hb Is Nothing Then Set CTB_Ball = hb
		' Break a scoop loop (the scoop aims its kick from captive_capture_pending), so the
		' ball goes back into play and the game can be played out.
		If CTB_MachineVar("captive_capture_pending") = 1 And Not IsEmpty(CTB_THome) Then
			CTB_Log "  clean-up: captive_capture_pending 1 with the captive ball home; setting it to 0 to break the scoop loop"
			CTB_SetMachineVar "captive_capture_pending", 0
		End If
		' Every run starts from a new game: without the fix, captive_capture_pending can stay
		' at 1 until the game ends (ResetBallHandlingState), and would carry into the next run.
		CTB_StartEndgame
		Exit Sub
	End If
	If CTB_IsGame(s) And (outcome = "not_sent" Or outcome = "setup_failed") Then
		' No ball (or not the right one) is on the route home: let the game finish,
		' then the table's own attract-mode recovery brings a ball home.
		CTB_RestoreRunSettings
		CTB_StartEndgame
	ElseIf outcome <> "home" Then
		CTB_Recover
	ElseIf CTB_IsGame(s) Then
		CTB_RestoreRunSettings
		CTB_SetState "game_cleanup"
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
	glf_ball_devices("captive_ramp_kicker").EjectCallback = "CaptiveRampKickerEjectCallback"
	glf_ball_devices("captive_ramp_upper_kicker").EjectCallback = "CaptiveRampUpperKickerEjectCallback"
	CTB_Ball.Mass = CTB_OrigMass
	CTB_Ball.Radius = CTB_OrigRadius
	Err.Clear
	On Error GoTo 0
	CTB_SetTickMs CTB_C("tick_ms", 10)
End Sub

'----- game_drain: a real game, several balls draining -----
' The scene is set up through the game itself:
'   1. free play on, start a game (s_start), wait for the ball in the plunger lane
'   2. launch it (auto_launch_plunger, as the table's own launch does), and once it
'      is up the shooter lane, park it: hold it still above the playfield
'   3. for balls = 3, add a ball as a multiball does (BIP + 1, Glf_ReleaseBall),
'      launch and park it too
'   4. free the captive ball as SetCaptiveBallFreeListener does (BIP + 1) and park it
'   5. drop the balls into the drain, drain_gap_ms apart: GLF counts each drain, and
'      the basement mode sends the one that leaves one ball in play to the subway
' The run follows whichever ball reaches s_DrainSubwayKicker. A ball still parked at
' the end of the run is dropped into the drain afterwards, which ends the ball in
' play; the next run starts from the next ball (or from a new game).
' current_player.ball_just_started is cleared before each launch, so the new-ball
' ball save never starts and a drain is a drain.
Dim CTB_GStep, CTB_GStepT, CTB_GThird, CTB_FreePlayOn : CTB_FreePlayOn = False
Dim CTB_GBalls(9), CTB_GParked(9), CTB_GBallN : CTB_GBallN = 0
Dim CTB_GLaunched, CTB_GDropT0, CTB_GNextDrop
Dim CTB_EGBall, CTB_EGT, CTB_EGStartT

Sub CTB_GSetStep(st)
	CTB_GStep = st
	CTB_GStepT = gametime
End Sub

Function CTB_GDrains()
	CTB_GDrains = CTB_Scn("drains")
	If IsEmpty(CTB_GDrains) Then CTB_GDrains = 2
	If CTB_GDrains > CTB_Scn("balls") Then CTB_GDrains = CTB_Scn("balls")
End Function

Function CTB_GDropsEndT()
	CTB_GDropsEndT = (CTB_GDrains() - 1) * CTB_Scn("drain_gap_ms")
End Function

Function CTB_GIndexOf(b)
	Dim i
	CTB_GIndexOf = Empty
	For i = 0 To CTB_GBallN - 1
		If CTB_GBalls(i) Is b Then CTB_GIndexOf = i + 1 : Exit Function
	Next
End Function

Function CTB_ParkedCount()
	Dim i : CTB_ParkedCount = 0
	For i = 0 To CTB_GBallN - 1
		If CTB_GParked(i) Then CTB_ParkedCount = CTB_ParkedCount + 1
	Next
End Function

' Parked balls hang still above the upper left playfield, out of every route.
Sub CTB_HoldParked()
	Dim i
	For i = 0 To CTB_GBallN - 1
		If CTB_GParked(i) Then
			CTB_Place CTB_GBalls(i), CTB_C("park_x", 150) + 60 * i, CTB_C("park_y", 600), CTB_C("park_z", 150), 0, 0, 0
		End If
	Next
End Sub

Sub CTB_Park(b)
	CTB_GBallN = CTB_GBallN + 1
	Set CTB_GBalls(CTB_GBallN - 1) = b
	CTB_GParked(CTB_GBallN - 1) = True
	CTB_HoldParked
End Sub

' Into the drain, the way a ball comes down between the flippers.
' xoff spreads balls that drain together, so two balls are never put in the same place
' (overlapping balls are pushed apart violently).
' Where the next ball drains: behind every ball already at the drain or queued in its lane.
Function CTB_DropSlot()
	Dim i, n
	n = 0
	For i = 0 To CTB_GNextDrop - 1
		If CTB_Dist2(CTB_GBalls(i).X, CTB_GBalls(i).Y, Drain.X, Drain.Y) < CTB_C("drain_queue_radius", 150) And CTB_GBalls(i).Z > 0 Then n = n + 1
	Next
	CTB_DropSlot = n
End Function

' slot 0: just above the drain, rolling in. Slot k > 0: k ball-spacings back up the
' funnel above the drain (between the left wall and the tip of Wall001, one ball wide),
' the way a ball waits on top of a full drain on a real table.
Sub CTB_DropIntoDrain(b, slot)
	If slot = 0 Then
		CTB_Place b, Drain.X + CTB_C("drop_dx", 0), Drain.Y + CTB_C("drop_dy", -40), CTB_C("drop_z", 25), _
			0, CTB_C("drop_vy", 3), 0
	Else
		Dim k : k = slot * CTB_C("queue_spacing", 55)
		CTB_Place b, Drain.X + k * CTB_C("queue_dx", -0.454), Drain.Y + k * CTB_C("queue_dy", -0.891), CTB_C("drop_z", 25), 0, 0, 0
	End If
End Sub

' A ball draining in a run. With drop_speed it comes down the funnel above the drain
' (from queue_dx/queue_dy, drop_back units out) at that speed, the way a ball off the
' flippers or an outlane arrives, instead of dropping in gently. A ball that has to
' wait behind another (slot > 0) is queued as usual.
Sub CTB_DropIntoDrainRun(b, slot)
	Dim sp, d
	sp = CTB_Scn("drop_speed")
	If slot > 0 Or IsEmpty(sp) Then CTB_DropIntoDrain b, slot : Exit Sub
	d = CTB_C("drop_back", 40)
	CTB_Place b, Drain.X + d * CTB_C("queue_dx", -0.454), Drain.Y + d * CTB_C("queue_dy", -0.891), CTB_C("drop_z", 25), _
		-sp * CTB_C("queue_dx", -0.454), -sp * CTB_C("queue_dy", -0.891), 0
End Sub

' Index (from 1) of a run's ball that has fallen out of the table or left its box, or 0.
Function CTB_LostGameBall()
	Dim i, b
	CTB_LostGameBall = 0
	For i = 0 To CTB_GBallN - 1
		Set b = CTB_GBalls(i)
		If b.Z < CTB_C("fall_z", -250) Or b.X < -50 Or b.X > 1002 Or b.Y < -50 Or b.Y > 2212 Or b.Z > 500 Then
			CTB_LostGameBall = i + 1 : Exit Function
		End If
	Next
End Function

Function CTB_BallWhere(b)
	CTB_BallWhere = Round(b.X) & "," & Round(b.Y) & "," & Round(b.Z) & " v " & Round(b.VelX, 1) & "," & Round(b.VelY, 1) & "," & Round(b.VelZ, 1)
End Function

Function CTB_NearestBall(x, y, maxd)
	Dim b, d, best
	Set CTB_NearestBall = Nothing
	best = maxd
	For Each b In GetBalls
		d = CTB_Dist2(b.X, b.Y, x, y)
		If d <= best Then best = d : Set CTB_NearestBall = b
	Next
End Function

Function CTB_PlungerBall()
	Set CTB_PlungerBall = CTB_NearestBall(s_Trigger1.X, s_Trigger1.Y, CTB_C("plunger_ball_radius", 60))
End Function

Function CTB_LaneDone(b)
	CTB_LaneDone = (b.Y < s_Trigger1.Y - CTB_C("lane_park_dy", 200))
End Function

Sub CTB_Launch()
	SetPlayerState "ball_just_started", 0
	DispatchPinEvent "auto_launch_plunger", Null
End Sub

Sub CTB_GameFail(why)
	CTB_Log "  game setup: " & why
	CTB_TrajN = 0
	CTB_T0 = gametime
	CTB_EndRun "setup_failed", why
End Sub

Sub CTB_TickGame()
	Dim b, i, tmp
	Select Case CTB_GStep
		Case "start"
			If Not glf_gameStarted And Not CTB_FreePlayOn Then
				DispatchPinEvent "enable_free_play", Null
				CTB_FreePlayOn = True
			End If
			CTB_GSetStep "press_start"
		Case "press_start"
			If gametime - CTB_GStepT < 300 Then Exit Sub
			If Not glf_gameStarted Then
				' What Glf_KeyUp does for the start key.
				CTB_Log "  starting a game"
				DispatchRelayPinEvent "request_to_start_game", True
				DispatchPinEvent "s_start_inactive", True
			End If
			CTB_GSetStep "wait_plunger"
		Case "wait_plunger"
			If glf_gameStarted And PlungerHasBall Then
				If gametime - CTB_GStepT > 300 Then
					Set CTB_GLaunched = CTB_PlungerBall()
					If CTB_GLaunched Is Nothing Then CTB_GameFail "PlungerHasBall but no ball at s_Trigger1" : Exit Sub
					CTB_Launch
					CTB_GSetStep "launching"
				End If
			ElseIf gametime - CTB_GStepT > CTB_C("game_start_wait_ms", 20000) Then
				CTB_GameFail CTB_IIf(glf_gameStarted, "no ball came to the plunger lane", "the game did not start")
			End If
		Case "launching"
			If CTB_LaneDone(CTB_GLaunched) Then
				CTB_Park CTB_GLaunched
				If CTB_Scn("balls") >= 3 And Not CTB_GThird Then
					CTB_GThird = True
					glf_BIP = glf_BIP + 1
					Glf_ReleaseBall Null
					CTB_GSetStep "wait_plunger"
				Else
					CTB_GSetStep "free"
				End If
			ElseIf gametime - CTB_GStepT > 5000 Then
				CTB_GameFail "the launched ball did not go up the shooter lane"
			End If
		Case "free"
			' As SetCaptiveBallFreeListener: the captive ball is now a ball in play.
			Set b = CTB_NearestBall(CTB_HomeX, CTB_HomeY, CTB_C("home_radius", 40))
			If b Is Nothing Then CTB_GameFail "no captive ball at the captive spot" : Exit Sub
			glf_BIP = glf_BIP + 1
			glf_ball_audit_extra_balls = 1
			CTB_FreeCaptive
			CTB_Park b
			CTB_ApplyDt2
			If CTB_Scn("start") = "llmb_scoop" Then CTB_GSetStep "llmb_start" Else CTB_GSetStep "settle"
		Case "llmb_start", "llmb_wait_init", "llmb_balls", "llmb_lit"
			CTB_TickLlmbSetup
		Case "settle"
			If gametime - CTB_GStepT > CTB_C("game_settle_ms", 1000) Then
				CTB_Log "  " & CTB_GBallN & " balls in play (BIP " & glf_BIP & "), " & CTB_GDrains() & " draining " & CTB_Scn("drain_gap_ms") & " ms apart"
				' The captive ball drains first; it does not matter which, they are all alike.
				Set tmp = CTB_GBalls(CTB_GBallN - 1)
				For i = CTB_GBallN - 1 To 1 Step -1
					Set CTB_GBalls(i) = CTB_GBalls(i - 1)
				Next
				Set CTB_GBalls(0) = tmp
				Set CTB_Ball = CTB_GBalls(0)
				CTB_Phase = "drain"
				CTB_T0 = gametime
				CTB_TrajN = 0
				CTB_GNextDrop = 0
				CTB_LastDrainCnt = Drain.BallCntOver
				CTB_SetState "run"
				CTB_GameDrops 0
			End If
	End Select
End Sub

Sub CTB_GameDrops(t)
	Do While CTB_GNextDrop < CTB_GDrains()
		If t < CTB_GNextDrop * CTB_Scn("drain_gap_ms") Then Exit Sub
		CTB_GParked(CTB_GNextDrop) = False
		CTB_DropIntoDrainRun CTB_GBalls(CTB_GNextDrop), CTB_DropSlot()
		CTB_Log "  " & t & " ms: ball " & (CTB_GNextDrop + 1) & " into the drain (BIP " & glf_BIP & ")"
		CTB_GNextDrop = CTB_GNextDrop + 1
	Loop
End Sub

' Release the next parked ball into the drain, one per second. True when none is left.
Function CTB_DropParkedStep()
	Dim i
	CTB_DropParkedStep = True
	For i = 0 To CTB_GBallN - 1
		If CTB_GParked(i) Then
			CTB_DropParkedStep = False
			If gametime - CTB_EGT > 1000 Then
				CTB_GParked(i) = False
				CTB_DropIntoDrain CTB_GBalls(i), 0
				CTB_EGT = gametime
				CTB_Log "  draining parked ball " & (i + 1)
			End If
			Exit Function
		End If
	Next
End Function

' After a game_drain run: the balls left in play drain; the run after starts from
' the next ball in the plunger lane, or from a new game.
Sub CTB_TickGameCleanup()
	If Not CTB_DropParkedStep() Then Exit Sub
	If gametime - CTB_EGT < 1000 Then Exit Sub
	If Not glf_gameStarted Then
		CTB_GBallN = 0
		CTB_StartAwaitHome
	ElseIf PlungerHasBall And glf_BIP <= 1 And Drain.BallCntOver = 0 Then
		CTB_GBallN = 0
		CTB_SetState "settle"
	ElseIf glf_BIP >= 1 And gametime - CTB_StateT > 3000 And Not PlungerHasBall Then
		' A ball still in play that is not parked (e.g. it came out of the subway onto
		' the playfield and was put home by the recovery, or one GLF still counts).
		CTB_Log "  cleanup: BIP " & glf_BIP & " with nothing parked; ending the game"
		CTB_GBallN = 0
		CTB_StartEndgame
	ElseIf gametime - CTB_StateT > 30000 Then
		CTB_Finish "aborted: the game did not get to the next ball (BIP " & glf_BIP & ")"
	End If
End Sub

' Play the running game out: launch every ball and drop it straight into the drain.
Sub CTB_StartEndgame()
	Set CTB_EGBall = Nothing
	CTB_EGT = gametime
	CTB_EGStartT = gametime
	CTB_SetState "endgame"
End Sub

Sub CTB_TickEndgame()
	If gametime - CTB_EGStartT > CTB_C("endgame_ms", 180000) Then CTB_Finish "aborted: could not end the game" : Exit Sub
	If Not CTB_DropParkedStep() Then Exit Sub
	CTB_GBallN = 0
	If Not glf_gameStarted Then CTB_StartAwaitHome : Exit Sub
	If Not CTB_EGBall Is Nothing Then
		If CTB_LaneDone(CTB_EGBall) Then
			CTB_DropIntoDrain CTB_EGBall, 0
			Set CTB_EGBall = Nothing
			CTB_EGT = gametime
		ElseIf gametime - CTB_EGT > 5000 Then
			Set CTB_EGBall = Nothing
		End If
		Exit Sub
	End If
	If PlungerHasBall And gametime - CTB_EGT > 1500 Then
		Set CTB_EGBall = CTB_PlungerBall()
		If Not CTB_EGBall Is Nothing Then
			CTB_Launch
			CTB_EGT = gametime
		End If
	End If
End Sub

' No game: wait for a ball at the captive spot, with the table's own recovery running
' (it sends the ball left in the drain home once the trough is full).
Sub CTB_StartAwaitHome()
	If CTB_MachineVar("captive_ball_captive") = 0 Then CaptiveRecoveryStart Null
	CTB_SetState "await_home"
End Sub

Sub CTB_TickAwaitHome()
	Dim b
	Set b = CTB_NearestBall(CTB_HomeX, CTB_HomeY, CTB_C("home_radius", 40))
	If Not b Is Nothing Then
		If Abs(b.VelX) + Abs(b.VelY) + Abs(b.VelZ) < 0.3 And Drain.BallCntOver = 0 And TroughIsFull() Then
			Set CTB_Ball = b
			CTB_SetState "settle"
			Exit Sub
		End If
	End If
	If gametime - CTB_StateT > 30000 Then
		CTB_Finish "aborted: no ball came back to the captive spot after the game"
	End If
End Sub

' Put LoganBall back at the captive spot and GLF's captive state back to "home".
' A kicker only forgets a ball when physics sees the ball leave its circle: moving the
' ball away (or switching the kicker off first) leaves BallCntOver at 1 for good. So a
' held ball is kicked out sideways, with the kicker still on, and only moved home once
' the kicker has let it go (VPX fires UnHit, GLF sees an ordinary eject).
Dim CTB_RecoverTries, CTB_RecoverKickT

Dim CTB_RecoverKicker

Sub CTB_Recover()
	CTB_RestoreRunSettings
	CTB_RecoverTries = 0
	CTB_RecoverKickT = -100000
	CTB_RecoverKicker = ""
	CTB_SetState "recover"
End Sub

' Each kicker's own eject (the table's angle and force), so the release kick is one
' the kicker is known to get a ball out with.
Function CTB_ReleaseKick(name)
	Select Case name
		Case "s_CaptiveRampUpperKicker" : CTB_ReleaseKick = Array(-160, 45)
		Case "s_CaptiveRampKicker" : CTB_ReleaseKick = Array(-167, 22)
		Case "s_DrainSubwayKicker" : CTB_ReleaseKick = Array(8, 85)
		Case "s_HiddenUpperRightKicker" : CTB_ReleaseKick = Array(160, 20)
		Case "s_DropTargetKicker" : CTB_ReleaseKick = Array(-110, 20)
		Case "s_VUK1" : CTB_ReleaseKick = Array(-19, 20)
		Case "Drain" : CTB_ReleaseKick = Array(93, 10)
		Case Else : CTB_ReleaseKick = Array(0, 20)
	End Select
End Function

' A kicker that counts a ball and has the ball (near) its center. VPX only lets go of
' a ball once it is out past the kicker's radius plus the ball's, so "near" is generous.
Function CTB_HoldingKicker()
	Dim n, k
	CTB_HoldingKicker = ""
	For Each n In CTB_Kickers
		On Error Resume Next
		Set k = Eval(n)
		If Err.Number = 0 Then
			If k.BallCntOver > 0 Then
				If CTB_Dist2(CTB_Ball.X, CTB_Ball.Y, k.X, k.Y) < k.Radius + 60 Then CTB_HoldingKicker = n
			End If
		End If
		Err.Clear
		On Error GoTo 0
		If CTB_HoldingKicker <> "" Then Exit Function
	Next
End Function

' Kick the ball out of the kicker that holds it, and wait until that kicker no longer
' counts it (VPX saw it leave, UnHit fired) before moving it home. A ball moved away
' while still counted stays counted for good. If it falls back in, kick again, turning
' a little each time.
Sub CTB_TickRecover()
	Dim k, kk
	If CTB_RecoverKicker = "" Then
		CTB_RecoverKicker = CTB_HoldingKicker()
		If CTB_RecoverKicker = "" Then CTB_RecoverHome : Exit Sub
		CTB_RecoverKickT = -100000
	End If
	Set k = Eval(CTB_RecoverKicker)
	If k.BallCntOver = 0 Then
		' Released. Let it get clear, then look again (it may be in another kicker now).
		If gametime - CTB_RecoverKickT < 150 Then Exit Sub
		CTB_Log "  recover: " & CTB_RecoverKicker & " let the ball go"
		CTB_RecoverKicker = ""
		Exit Sub
	End If
	If gametime - CTB_RecoverKickT < 800 Then Exit Sub
	If CTB_RecoverTries >= 8 Then
		CTB_Log "  recover: " & CTB_RecoverKicker & " still counts a ball after 8 kicks (ball at " & _
			Round(CTB_Ball.X) & "," & Round(CTB_Ball.Y) & "," & Round(CTB_Ball.Z) & ")"
		CTB_RecoverKicker = ""
		CTB_RecoverHome
		Exit Sub
	End If
	kk = CTB_ReleaseKick(CTB_RecoverKicker)
	k.Enabled = True
	k.Kick kk(0) + 30 * CTB_RecoverTries, kk(1)
	CTB_Log "  recover: kicking the ball out of " & CTB_RecoverKicker & CTB_IIf(CTB_RecoverTries > 0, " (try " & (CTB_RecoverTries + 1) & ")", "")
	CTB_RecoverTries = CTB_RecoverTries + 1
	CTB_RecoverKickT = gametime
End Sub

Sub CTB_RecoverHome()
	CTB_Place CTB_Ball, CTB_HomeX, CTB_HomeY, CTB_HomeZ, 0, 0, 0
	s_CaptiveRampUpperKicker.Enabled = False
	RemoveDelay "captive_recovery"
	CTB_SetMachineVar "captive_ball_captive", 1
	CTB_SetMachineVar "captive_returning", 0
	CTB_SetMachineVar "captive_capture_pending", 0
	' Cleared by captive_ball_is_home, which this bypasses (KickDrainToCaptivity sets it).
	CTB_SetMachineVar "captive_drain_return_pending", 0
	If CTB_IsGame(CTB_Scn) Then
		CTB_SetState "game_cleanup"
	Else
		CTB_SetState "settle"
	End If
End Sub
'***** end of captive test bed *****


'----- llmb_scoop: a second ball in the scoop after Logan is locked away -----
' A real game, set up through the game itself where it can be:
'   1. as game_drain: start a game, launch the ball and park it; free the captive ball
'      (BIP + 1) and park it
'   2. start_ll_multiball (stop_skillshots first: no parked ball ever hits a switch, so
'      skillshots would still be running and take the scoop ball). Its intro posts
'      initiate_ll_multiball, which opens the captive diverter, clears the locks and
'      frees the captive ball; llmb_ready then adds a ball: it is launched and parked.
'   3. wait out the multiball's ball save (llmb_wait_ms), post logan_totally_bashed: the
'      win light is lit
'   4. the run: ball A (parked) into the scoop. The table captures it (logan_ball_captured,
'      CaptureCaptiveBall) and kicks it up to the captive spot (captive_ball_is_home,
'      ll_multiball stops after its end callout, up to 10 s).
'   5. second_after/second_ms: ball B (parked) into the scoop, home + ms or capture + ms;
'      with mystery, shot_mystery_ready is set to 1 just before
'   6. observe_ms later, check: one capture only, B not held or looping in the scoop,
'      BIP the same as just before B, captive_capture_pending back to 0
'   7. every ball still in play drops into the drain, one a second; the ball ends. A few
'      seconds after the next ball starts: captive ball home, nothing pending, scoop
'      empty, no minigame running
Dim CTB_SPhase, CTB_SEv, CTB_SEvT, CTB_SEvB, CTB_STB, CTB_STPlace, CTB_SProblems, CTB_SInfo
Dim CTB_SLostT, CTB_SLock3B, CTB_SBipB, CTB_SScoopHitsB, CTB_SDropped(9), CTB_SDropT, CTB_SEndT, CTB_STNext, CTB_SBallEnd
Dim CTB_SLastScoopT, CTB_SBLooping, CTB_SScoopHitsEnd, CTB_SHoldWait
Dim CTB_SFell : CTB_SFell = 0
Set CTB_SEv = CreateObject("Scripting.Dictionary")
Set CTB_SEvT = CreateObject("Scripting.Dictionary")
Set CTB_SEvB = CreateObject("Scripting.Dictionary")
Dim CTB_Minigames : CTB_Minigames = Array("dance_marathon", "town_meeting", "dinner", "fd_punch", "kims_antiques", "lbtb", "jd_multiball", "ll_multiball")

Function CTB_PS(key)
	On Error Resume Next
	CTB_PS = GetPlayerState(key)
	If Err.Number <> 0 Then CTB_PS = "?"
	Err.Clear
	On Error GoTo 0
End Function

Function CTB_ScoopState()
	CTB_ScoopState = "BIP " & glf_BIP & ", scoop " & s_VUK1.BallCntOver & ", pending " & CTB_MachineVar("captive_capture_pending") & _
		", captive " & CTB_MachineVar("captive_ball_captive") & ", won " & CTB_PS("llmb_won") & ", win light " & CTB_PS("shot_win_logan_light") & _
		", mystery " & CTB_PS("shot_mystery_ready") & ", llmb " & CTB_ModeActive("ll_multiball")
End Function

Function CTB_ModeActive(name)
	On Error Resume Next
	CTB_ModeActive = False
	CTB_ModeActive = (glf_modes(name).GetValue("active") = True)
	Err.Clear
	On Error GoTo 0
End Function

Function CTB_AnyMinigameActive()
	Dim b
	CTB_AnyMinigameActive = False
	For Each b In CTB_Minigames
		If b <> "ll_multiball" And CTB_ModeActive(b) Then CTB_AnyMinigameActive = True
	Next
End Function

' Events the scoop and Logan multiball post. A Function, for relay events.
Function CTB_OnScoopEvt(args)
	Dim name, i
	name = args(0)
	If IsObject(args(1)) Then Set CTB_OnScoopEvt = args(1) Else CTB_OnScoopEvt = args(1)
	If Not IsObject(CTB_Scn) Then Exit Function
	If CTB_Scn("start") <> "llmb_scoop" Then Exit Function
	If CTB_State <> "run" And CTB_State <> "game" Then Exit Function
	CTB_SEv(name) = CTB_SEv(name) + 1
	If Not CTB_SEvT.Exists(name) Then CTB_SEvT(name) = gametime - CTB_T0
	If Not IsEmpty(CTB_STB) Then CTB_SEvB(name) = CTB_SEvB(name) + 1
	If CTB_State = "run" Then CTB_Log "  " & (gametime - CTB_T0) & " ms: " & name & " | " & CTB_ScoopState()
	' A ball that drained by itself (no flippers) is not dropped again later.
	If name = "ball_drain" And CTB_State = "run" Then
		For i = 0 To CTB_GBallN - 1
			If CTB_Dist2(CTB_GBalls(i).X, CTB_GBalls(i).Y, Drain.X, Drain.Y) < 50 Then CTB_SDropped(i) = True
		Next
	End If
End Function

Sub CTB_ScoopListen()
	Dim e
	For Each e In Array("logan_ball_captured", "capture_captive_ball", "release_scoop_hold", "balldevice_scoop_ball_entered", _
			"initiate_ll_multiball", "llmb_ready", "logan_totally_bashed", "mode_ll_multiball_stopping", "mode_ll_multiball_stopped", _
			"ll_multiball_end_callout_done", "select_random_mystery", "scoop_safety_release", "ball_will_end", "ball_ending", "ball_started", _
			"check_minigame", "captive_ball_is_home", "ball_drain", "restart_qualify_mystery", "add_a_ball")
		AddPinEventListener e, "ctb_scoop_" & e, "CTB_OnScoopEvt", -1000, e
	Next
End Sub

Sub CTB_ScoopSwitch(sw, t)
	CTB_Switches = CTB_Switches & sw & "@" & t & ";"
	CTB_SwCount(sw) = CTB_SwCount(sw) + 1
	If sw = "s_VUK1" Then CTB_SLastScoopT = t
	If sw = "s_VUK1" Or sw = "s_lock3_trigger" Or sw = "s_captive_ball" Or CTB_InList(sw, CTB_RouteSwitches) Then
		CTB_Log "  " & t & " ms: " & sw & CTB_IIf(CTB_SwCount(sw) > 1, " (x" & CTB_SwCount(sw) & ")", "") & " | " & CTB_ScoopState()
	End If
End Sub

Sub CTB_IntoScoop(b)
	CTB_Place b, s_VUK1.X, s_VUK1.Y, CTB_C("scoop_z", -57), 0, 0, 0
End Sub

' Steps 2 and 3, from CTB_TickGame.
Sub CTB_TickLlmbSetup()
	Select Case CTB_GStep
		Case "llmb_start"
			CTB_SEv.RemoveAll : CTB_SEvT.RemoveAll : CTB_SEvB.RemoveAll
			CTB_STB = Empty
			CTB_T0 = gametime
			Set CTB_GLaunched = Nothing
			SetPlayerState "shot_mystery_ready", 0
			DispatchPinEvent "stop_skillshots", Null
			CTB_Log "  starting Logan multiball (" & CTB_ScoopState() & ")"
			DispatchPinEvent "start_ll_multiball", Null
			CTB_GSetStep "llmb_wait_init"
		Case "llmb_wait_init"
			CTB_LlmbLaunchAndPark
			If CTB_SEvT.Exists("initiate_ll_multiball") Then
				CTB_Log "  initiate_ll_multiball after " & (gametime - CTB_GStepT) & " ms"
				CTB_GSetStep "llmb_balls"
			ElseIf gametime - CTB_GStepT > CTB_C("llmb_init_wait_ms", 20000) Then
				CTB_GameFail "Logan multiball did not get to initiate_ll_multiball (" & CTB_ScoopState() & ")"
			End If
		Case "llmb_balls"
			' The multiball adds a ball and saves balls for a while: launch and park, and
			' wait the ball save out. The save (the multiball's ShootAgain 15 s + GracePeriod
			' 2 s) runs from llmb_ready, which comes well after initiate_ll_multiball: timed
			' from initiate alone, the first drain of a lost run was still given back, a ball
			' the test bed doesn't track came out in its place, and the multiball wasn't lost.
			CTB_LlmbLaunchAndPark
			If gametime - CTB_GStepT > CTB_C("llmb_wait_ms", 17000) And CTB_GLaunched Is Nothing And Not PlungerHasBall _
				And CTB_LlmbSaveOver() Then
				CTB_Log "  llmb_ready " & CTB_IIf(CTB_SEvT.Exists("llmb_ready"), "posted", "NOT posted") & "; " & CTB_GBallN & " balls parked; lighting the win (" & CTB_ScoopState() & ")"
				DispatchPinEvent "logan_totally_bashed", Null
				CTB_GSetStep "llmb_lit"
			End If
		Case "llmb_lit"
			If gametime - CTB_GStepT < 500 Then Exit Sub
			If CStr(CTB_PS("shot_win_logan_light")) <> "1" Then CTB_GameFail "win light not lit after logan_totally_bashed (" & CTB_ScoopState() & ")" : Exit Sub
			If CTB_GBallN < 2 Then CTB_GameFail "fewer than 2 balls parked" : Exit Sub
			CTB_StartScoopRun
	End Select
End Sub

Function CTB_LlmbSaveOver()
	CTB_LlmbSaveOver = True
	If Not CTB_SEvT.Exists("llmb_ready") Then Exit Function
	CTB_LlmbSaveOver = (gametime - CTB_T0 - CTB_SEvT("llmb_ready") > CTB_C("llmb_save_ms", 18000))
End Function

Sub CTB_LlmbLaunchAndPark()
	If CTB_GLaunched Is Nothing Then
		If PlungerHasBall Then
			Set CTB_GLaunched = CTB_PlungerBall()
			If Not CTB_GLaunched Is Nothing Then CTB_Launch : CTB_EGT = gametime
		End If
	ElseIf CTB_LaneDone(CTB_GLaunched) Then
		CTB_Park CTB_GLaunched
		Set CTB_GLaunched = Nothing
	ElseIf gametime - CTB_EGT > 5000 Then
		Set CTB_GLaunched = Nothing
	End If
End Sub

Sub CTB_StartScoopRun()
	Dim i
	CTB_SEv.RemoveAll : CTB_SEvT.RemoveAll : CTB_SEvB.RemoveAll
	CTB_SwCount.RemoveAll
	CTB_STB = Empty : CTB_STPlace = Empty : CTB_SBallEnd = Empty
	CTB_SProblems = "" : CTB_SInfo = "" : CTB_SLostT = 0 : CTB_SFell = 0
	CTB_SLastScoopT = Empty : CTB_SBLooping = False : CTB_SScoopHitsEnd = Empty : CTB_SHoldWait = False
	CTB_THome = Empty : CTB_TBallStarted = Empty
	For i = 0 To 9 : CTB_SDropped(i) = False : Next
	Set CTB_Ball = CTB_GBalls(0)
	CTB_GParked(0) = False
	CTB_T0 = gametime
	CTB_TrajN = 0
	CTB_Phase = "scoop"
	CTB_SPhase = "a"
	If CTB_Scn("lost") Then
		CTB_Log "  " & CTB_GBallN & " balls in play; losing the multiball once its shoot-again is off | " & CTB_ScoopState()
	Else
		CTB_Log "  " & CTB_GBallN & " balls in play; ball A into the scoop | " & CTB_ScoopState()
		CTB_IntoScoop CTB_Ball
	End If
	CTB_SetState "run"
End Sub

' GLF's ball audit (the "Ball Audit: MISMATCH" debug log lines): balls in play by the
' trough's count against glf_BIP.
Sub CTB_AuditCheck(label)
	Dim exp
	On Error Resume Next
	Glf_BallAuditSnapshot
	exp = glf_ball_audit_expected
	If Err.Number <> 0 Then exp = Empty
	Err.Clear
	On Error GoTo 0
	If IsEmpty(exp) Then Exit Sub
	If exp <> glf_BIP Then CTB_SProblem "audit", label & ": ball audit expects " & exp & " in play, BIP " & glf_BIP
End Sub

Sub CTB_SProblem(key, msg)
	If CTB_SProblems = "" Then CTB_Outcome = key
	CTB_SProblems = CTB_SProblems & key & ": " & msg & "; "
	CTB_Log "  PROBLEM " & key & ": " & msg
End Sub

Sub CTB_TickScoopRun()
	Dim t, i, b, hb, m
	t = gametime - CTB_T0
	CTB_Sample
	' A ball lost out of the table: note it, and put it where it was going (the captive
	' spot, if empty) so the run and the game can be played out.
	If CTB_SFell = 0 Then
		i = CTB_LostGameBall()
		If i > 0 Then
			CTB_SFell = i
			Set b = CTB_GBalls(i - 1)
			CTB_SProblem CTB_IIf(b.Z < CTB_C("fall_z", -250), "fell", "out_of_bounds"), "ball " & i & " at " & t & " ms, at " & CTB_BallWhere(b) & " | " & CTB_ScoopState()
			If CTB_MachineVar("captive_ball_captive") = 0 Then
				CTB_Place b, CTB_HomeX, CTB_HomeY, CTB_HomeZ, 0, 0, 0
				s_CaptiveRampUpperKicker.Enabled = False
				CTB_SetMachineVar "captive_ball_captive", 1
				CTB_SetMachineVar "captive_returning", 0
				CTB_SetMachineVar "captive_capture_pending", 0
				CTB_SetMachineVar "captive_drain_return_pending", 0
				CTB_Log "  clean-up: ball " & i & " put at the captive spot"
			Else
				CTB_DropIntoDrain b, 0
				CTB_Log "  clean-up: ball " & i & " put back into the drain"
			End If
		End If
	End If
	Select Case CTB_SPhase
		Case "a"
			' Losing the multiball: the second drain leaves one ball (B) in play, and the
			' table sends that drained ball home through the subway.
			' A drain while the multiball's shoot-again is on is given back, so wait it out.
			If CTB_Scn("lost") And Not CTB_SDropped(0) Then
				If GetPlayerState("llmb_shoot_again_active") = 1 And t < 20000 Then Exit Sub
				If CTB_GBallN < 3 Then
					CTB_SProblem "setup", "lost needs 3 balls in play, " & CTB_GBallN & " here"
					CTB_SPhase = "drain_start" : Exit Sub
				End If
				CTB_GParked(0) = False
				CTB_DropIntoDrainRun CTB_Ball, 0
				CTB_SDropped(0) = True : CTB_SLostT = t
				CTB_Log "  " & t & " ms: ball 1 into the drain | " & CTB_ScoopState()
			End If
			If CTB_Scn("lost") And Not CTB_SDropped(2) And t >= CTB_SLostT + CTB_Scn("lost_gap_ms") Then
				CTB_GParked(2) = False
				CTB_DropIntoDrainRun CTB_GBalls(2), 0
				CTB_SDropped(2) = True
				CTB_Log "  " & t & " ms: ball 3 into the drain | " & CTB_ScoopState()
				' B into the scoop while ball 3 is on its way home through the subway.
				If CTB_Scn("second_after") = "drain" Then
					CTB_STPlace = t + CTB_Scn("second_ms") : CTB_SPhase = "b_wait"
					Exit Sub
				End If
			End If
			' Ball A captured and home; when does B go in?
			If Not IsEmpty(CTB_THome) Then
				CTB_SInfo = "A home at " & CTB_THome & " ms"
				If IsEmpty(CTB_Scn("second_after")) Then
					CTB_STB = t : CTB_SPhase = "observe"
				ElseIf CTB_Scn("second_after") = "home" Then
					CTB_STPlace = CTB_THome + CTB_Scn("second_ms") : CTB_SPhase = "b_wait"
				End If
			End If
			If CTB_Scn("second_after") = "capture" And CTB_SEvT.Exists("logan_ball_captured") And IsEmpty(CTB_STPlace) Then
				CTB_STPlace = CTB_SEvT("logan_ball_captured") + CTB_Scn("second_ms") : CTB_SPhase = "b_wait"
			End If
			If t > CTB_C("capture_wait_ms", 15000) + CTB_IIf(CTB_Scn("lost"), 25000, 0) And CTB_SPhase = "a" Then
				CTB_SProblem "a_not_home", "ball A never reached the captive spot (" & CTB_ScoopState() & ")"
				CTB_SPhase = "drain_start"
			End If
		Case "b_wait"
			If t >= CTB_STPlace And s_VUK1.BallCntOver = 0 Then
				' A lost run needs the multiball really lost when B goes in: one ball in play.
				' If a drain was given back, the test's premise is gone; say so plainly.
				If CTB_Scn("lost") And glf_BIP <> 1 Then CTB_SProblem "not_lost", "BIP " & glf_BIP & " when B went in: a drain was given back, so the multiball was not lost"
				If CTB_Scn("mystery") Then SetPlayerState "shot_mystery_ready", 1
				If Not IsEmpty(CTB_Scn("minigame")) Then SetPlayerState "shot_" & CTB_Scn("minigame") & "_minigame", 1
				CTB_SBipB = glf_BIP
				CTB_STB = t
				CTB_SEvB.RemoveAll
				CTB_SScoopHitsB = CTB_SwCount("s_VUK1")
				CTB_SLock3B = CTB_SwCount("s_lock3_trigger")
				CTB_GParked(1) = False
				CTB_Log "  " & t & " ms: ball B into the scoop (" & CTB_Scn("second_after") & " + " & CTB_Scn("second_ms") & " ms; llmb " & _
					CTB_IIf(CTB_ModeActive("ll_multiball"), "still running", "stopped") & ") | " & CTB_ScoopState()
				CTB_IntoScoop CTB_GBalls(1)
				CTB_SPhase = "observe"
			ElseIf t > CTB_STPlace + 5000 Then
				CTB_SProblem "scoop_busy", "the scoop still held a ball 5 s after B was due (" & CTB_ScoopState() & ")"
				CTB_SPhase = "drain_start"
			End If
		Case "observe"
			If t < CTB_STB + CTB_C("observe_ms", 6000) Then Exit Sub
			' second_after drain: B went in before ball 3 was home, so check it got there.
			If CTB_Scn("second_after") = "drain" And IsEmpty(CTB_THome) And CTB_SFell = 0 Then
				CTB_SProblem "not_home", "ball 3 not at the captive spot " & (t - CTB_SLostT - CTB_Scn("lost_gap_ms")) & " ms after its drain (at " & CTB_BallWhere(CTB_GBalls(2)) & ")"
			End If
			m = "captured " & CTB_SEv("logan_ball_captured") & ", llmb " & CTB_IIf(CTB_ModeActive("ll_multiball"), "running", "stopped")
			If Not IsEmpty(CTB_Scn("second_after")) Then
				m = m & ", after B: scoop hits " & (CTB_SwCount("s_VUK1") - CTB_SScoopHitsB) & ", entered " & CTB_SEvB("balldevice_scoop_ball_entered") & _
					", released " & CTB_SEvB("release_scoop_hold") & ", capture_captive_ball " & CTB_SEvB("capture_captive_ball") & _
					", BIP " & CTB_SBipB & " -> " & glf_BIP & ", drained " & CTB_SEvB("ball_drain")
			End If
			CTB_SInfo = CTB_SInfo & "; " & m & " | " & CTB_ScoopState()
			If CTB_Scn("lost") Then
				If CTB_SEv("logan_ball_captured") > 0 Then CTB_SProblem "bogus_jackpot", "logan_ball_captured " & CTB_SEv("logan_ball_captured") & " times after the multiball was lost"
			Else
				If CTB_SEv("logan_ball_captured") > 1 Then CTB_SProblem "double_capture", "logan_ball_captured " & CTB_SEv("logan_ball_captured") & " times"
				If CTB_SEv("logan_ball_captured") = 0 Then CTB_SProblem "no_capture", "logan_ball_captured never posted"
			End If
			If Not IsEmpty(CTB_Scn("second_after")) Then
				' Mystery's award show and a minigame's intro both hold the scoop ball on purpose:
				' give those up to hold_ms to let it go before calling it stuck.
				If s_VUK1.BallCntOver > 0 Then
					If CTB_SEvB("select_random_mystery") > 0 Or CTB_AnyMinigameActive() Then
						CTB_SHoldWait = True
					Else
						CTB_SProblem "stuck_in_scoop", "ball B still in the scoop " & CTB_C("observe_ms", 6000) & " ms later"
					End If
				End If
				If CTB_SwCount("s_VUK1") - CTB_SScoopHitsB >= 3 Then CTB_SProblem "scoop_loop", (CTB_SwCount("s_VUK1") - CTB_SScoopHitsB) & " scoop hits after B"
				' A ball that drained by itself in the meantime is out of play, as it should be.
				' A mystery award can be add-a-ball: that ball is in play as it should be.
				If CTB_SEvB("add_a_ball") > 0 Then CTB_SInfo = CTB_SInfo & "; add_a_ball x" & CTB_SEvB("add_a_ball")
				If glf_BIP <> CTB_SBipB - CTB_SEvB("ball_drain") + CTB_SEvB("add_a_ball") Then CTB_SProblem "bip", "BIP " & CTB_SBipB & " before B, " & glf_BIP & " after, " & CTB_SEvB("ball_drain") & " drained, " & CTB_SEvB("add_a_ball") & " added"
				' capture_captive_ball is posted for B either way; the in-flight guard then kicks it
				' into play. B was sent up only if a kick after it went past s_lock3_trigger.
				If CTB_SwCount("s_lock3_trigger") - CTB_SLock3B > 0 Then
					CTB_SProblem "b_captured", "B sent up to the captive spot (s_lock3_trigger x" & (CTB_SwCount("s_lock3_trigger") - CTB_SLock3B) & " after B)"
				ElseIf CTB_SEvB("capture_captive_ball") > 0 Then
					CTB_SInfo = CTB_SInfo & "; capture_captive_ball for B, kicked into play"
				End If
			End If
			If CTB_MachineVar("captive_capture_pending") <> 0 Then CTB_SProblem "pending_stuck", "captive_capture_pending still 1"
			CTB_AuditCheck "after B"
			' ll_multiball counts as inactive from the moment it starts stopping, so the base
			' game's scoop handling (mystery, minigames) runs alongside its own handlers.
			' Only a problem while ll_multiball is still running or stopping: once it has stopped,
			' the base game starting a lit minigame is normal play.
			For Each b In CTB_Minigames
				If b <> "ll_multiball" And CTB_ModeActive(b) Then
					If CTB_SEvT.Exists("mode_ll_multiball_stopped") And Not IsEmpty(CTB_STB) Then
						If CTB_SEvT("mode_ll_multiball_stopped") < CTB_STB Then
							CTB_SInfo = CTB_SInfo & "; " & b & " started after ll_multiball stopped"
						Else
							CTB_SProblem "minigame_started", b & " started by the second scoop ball, with " & glf_BIP & " balls in play"
						End If
					Else
						CTB_SProblem "minigame_started", b & " started by the second scoop ball, with " & glf_BIP & " balls in play"
					End If
				End If
			Next
			If CTB_SEvB("select_random_mystery") > 0 Then CTB_SInfo = CTB_SInfo & "; mystery collected B"
			If CTB_SEvT.Exists("ball_will_end") And CTB_Scn("lost") And CTB_SEvB("release_scoop_hold") > 0 And CTB_SEvB("ball_drain") > 0 Then
				CTB_SInfo = CTB_SInfo & "; B (the last ball) released and drained by itself"
			ElseIf CTB_SEvT.Exists("ball_will_end") Then
				CTB_SProblem "ball_ended_early", "ball_will_end at " & CTB_SEvT("ball_will_end") & " ms, before the test drained the balls"
			End If
			If CTB_SHoldWait Then
				CTB_Log "  " & t & " ms: scoop held by mystery or a minigame; waiting for it to let B go"
				CTB_SPhase = "hold_wait"
			Else
				CTB_SPhase = "drain_start"
			End If
		Case "hold_wait"
			If s_VUK1.BallCntOver = 0 Then
				CTB_SInfo = CTB_SInfo & "; scoop let B go " & (t - CTB_STB) & " ms after it went in"
				CTB_Log "  " & t & " ms: scoop let B go by itself"
				CTB_SPhase = "drain_start"
			ElseIf t > CTB_STB + CTB_C("hold_ms", 20000) Then
				CTB_SProblem "stuck_in_scoop", "ball B still in the scoop " & CTB_C("hold_ms", 20000) & " ms later, with mystery or a minigame holding it"
				CTB_SPhase = "drain_start"
			End If
		Case "drain_start"
			If s_VUK1.BallCntOver > 0 Then
				CTB_Log "  " & t & " ms: releasing the scoop (scoop_safety_release)"
				DispatchPinEvent "scoop_safety_release", Null
			End If
			CTB_SDropT = t : CTB_SPhase = "drain"
		Case "drain"
			' One ball a second into the drain; the ball at the captive spot stays.
			If t < CTB_SDropT + 1000 Then Exit Sub
			' Ball B still going round between the scoop and the closed captive diverter
			' (scoop hit in the last 2 s): leave it, so the ball ends with it looping, as in a game.
			If Not CTB_SDropped(1) And Not IsEmpty(CTB_Scn("second_after")) And Not IsEmpty(CTB_SLastScoopT) Then
				If t - CTB_SLastScoopT < 2000 Then
					CTB_SDropped(1) = True : CTB_SBLooping = True
					CTB_Log "  " & t & " ms: ball B is looping in the scoop; leaving it | " & CTB_ScoopState()
				End If
			End If
			Set hb = CTB_NearestBall(CTB_HomeX, CTB_HomeY, CTB_C("home_radius", 40))
			For i = 0 To CTB_GBallN - 1
				If Not CTB_SDropped(i) Then
					Set b = CTB_GBalls(i)
					If Not hb Is Nothing Then
						If b Is hb Then CTB_SDropped(i) = True
					End If
					If Not CTB_SDropped(i) Then
						If CTB_Dist2(b.X, b.Y, s_VUK1.X, s_VUK1.Y) < 30 And b.Z < 0 And t < CTB_SDropT + 4000 Then Exit Sub ' still being kicked out
						CTB_GParked(i) = False
						CTB_DropIntoDrain b, 0
						CTB_SDropped(i) = True
						CTB_SDropT = t
						CTB_Log "  " & t & " ms: ball " & (i + 1) & " into the drain | " & CTB_ScoopState()
						Exit Sub
					End If
				End If
			Next
			CTB_SEndT = t : CTB_SPhase = "end_wait"
		Case "end_wait"
			If IsEmpty(CTB_SBallEnd) Then
				If CTB_SEvT.Exists("ball_started") Then CTB_SBallEnd = t : CTB_SScoopHitsEnd = CTB_SwCount("s_VUK1")
				If Not glf_gameStarted Then CTB_SBallEnd = t
				If IsEmpty(CTB_SBallEnd) And t > CTB_SEndT + CTB_C("ball_end_wait_ms", 30000) Then
					CTB_SProblem "ball_not_ended", "no next ball " & CTB_C("ball_end_wait_ms", 30000) & " ms after the balls drained | " & CTB_ScoopState()
					CTB_ScoopEnd
				End If
				Exit Sub
			End If
			If t < CTB_SBallEnd + CTB_C("after_ball_ms", 3000) Then Exit Sub
			' The next ball (or attract mode, if the game ended)
			If CTB_MachineVar("captive_ball_captive") <> 1 Then CTB_SProblem "captive_not_home", "captive_ball_captive " & CTB_MachineVar("captive_ball_captive") & " at the next ball"
			If CTB_MachineVar("captive_capture_pending") <> 0 Then CTB_SProblem "pending_next_ball", "captive_capture_pending still 1 at the next ball"
			If s_VUK1.BallCntOver > 0 Then CTB_SProblem "scoop_full_next_ball", "a ball in the scoop at the next ball"
			Set hb = CTB_NearestBall(CTB_HomeX, CTB_HomeY, CTB_C("home_radius", 40))
			If hb Is Nothing Then CTB_SProblem "no_ball_home", "no ball at the captive spot at the next ball"
			For Each m In CTB_Minigames
				If CTB_ModeActive(m) Then CTB_SProblem "mode_running", m & " running at the next ball"
			Next
			If CTB_SBLooping Then CTB_SProblem "ball_ended_with_b_looping", "the ball ended with B still looping in the scoop; " & _
				(CTB_SwCount("s_VUK1") - CTB_SScoopHitsEnd) & " scoop hits in the " & CTB_C("after_ball_ms", 3000) & " ms after the next ball started"
			If glf_gameStarted Then CTB_AuditCheck "next ball"
			If glf_gameStarted And glf_BIP <> 1 Then CTB_SProblem "bip_next_ball", "BIP " & glf_BIP & " at the next ball"
			CTB_ScoopEnd
	End Select
End Sub

Sub CTB_ScoopEnd()
	Dim outc
	If CTB_SProblems = "" Then outc = "ok" Else outc = CTB_Outcome
	CTB_Outcome = ""
	CTB_EndRun outc, Trim(CTB_SProblems & CTB_SInfo)
End Sub
