'*******************************************
'   ZKIC: Kickers, Saucers
'*******************************************
' Kicker1 was deleted from this table long ago - its handlers are gone.
' s_VUK1's 1500ms VPX TimerInterval hold is replaced by the GLF ball device's
' EjectTimeout / eject_vuk1 event. Do not re-add a s_VUK1_Timer.

' GLF calls EjectCallback with a REAL ball on eject, but ALSO with Null
' from two other paths:
'   GlfBallDevice.EjectEnableComplete -> GetRef(m_eject_callback)(Null)
'   GlfBallDevice.BallSearch          -> can pass a Null m_balls(0)
' So every eject callback must tolerate Null or it throws "Object required"
' on a loop.
'
' Use the KICKER'S OWN .Kick(angle, force) method, exactly like the
' original working table did (VUK1.Kick -19, 50). This table's earlier
' migration used the generic KickBall() helper (manual ball.velx/vely
' assignment) instead, copied from the GLF example's ZSOL pattern for a
' plain Wall/Trigger-style device. For a real VPX Kicker object that is
' wrong: a Kicker can still consider the ball "captured" and override a
' manually-set velocity on the next physics tick, so the ball just sits
' there - no error, no kick, which matched exactly what was seen.
' The scoop kicks in two directions. GLF has one eject callback per device, so the
' callback picks the direction itself, from machine.captive_capture_pending. That
' variable is 1 from the moment a ball in the scoop is chosen to become the captive
' ball until a ball arrives at the captive spot (captive_ball_is_home), so a kick
' that has to be repeated still goes the right way.
' scoopKickToPlay overrides that for one kick: a different ball reached the scoop while
' the captured ball was on its way up (see CaptureCaptiveBall).
Dim scoopKickToPlay : scoopKickToPlay = False
' When the scoop last kicked a ball up to the captive spot, and whether that ball has
' since reached the captive ramp kicker (CaptiveCaptureReachedRamp).
Dim captiveKickUpTime : captiveKickUpTime = -100000
Dim captiveCaptureOnRamp : captiveCaptureOnRamp = False
' A kick up that works reaches the captive ramp kicker about 0.14 s later, setting
' captiveCaptureOnRamp; one that fails has come back to the scoop in as little as
' about 1.07 s. This only has to cover the first gap, with room to spare from the second.
Const CaptiveKickReturnMinMs = 500

Sub ScoopEjectCallback(ball)
	If IsNull(ball) Then Exit Sub
	If Not IsObject(ball) Then Exit Sub
	SoundSaucerKick 1, s_VUK1
	If glf_machine_vars("captive_capture_pending").GetValue() = 1 And Not scoopKickToPlay Then
		captiveKickUpTime = GameTime
		s_VUK1.Kick 85, 100		' up to the captive ball spot
	Else
		scoopKickToPlay = False
		s_VUK1.Kick -19, 50		' back into play
	End If
End Sub

' The captured ball got past the captive diverter: from here it cannot fall back into
' the scoop, so any ball that reaches the scoop now is a different one.
Sub CaptiveCaptureReachedRamp(args)
	If glf_machine_vars("captive_capture_pending").GetValue() = 1 Then captiveCaptureOnRamp = True
End Sub

Sub DropTargetKickerEjectCallback(ball)
	If IsNull(ball) Then Exit Sub
	If Not IsObject(ball) Then Exit Sub
	dim angle
	angle = -110
	If glf_modes("fd_punch").GetValue("active") = True Then
		If GetPlayerState("fd_punch_left_redirect") = 1 Then
			angle = 180
		End If
	End If
	SoundSaucerKick 1, s_DropTargetKicker
	s_DropTargetKicker.Kick angle, 10
	' KickBall ball, -19, 50, 5, 25
End Sub

Sub HiddenUpperRightKickerEjectCallback(ball)
	If IsNull(ball) Then Exit Sub
	If Not IsObject(ball) Then Exit Sub
	SoundSaucerKick 1, s_HiddenUpperRightKicker
	s_HiddenUpperRightKicker.Kick 160, 15
	' KickBall ball, -19, 50, 5, 25
End Sub

' Runs after GLF has counted the drain. One ball left in play means the ball now in
' the drain is the one that goes back to the captive spot.
'
' The drain kicker holds one ball. A second ball that drains at the same moment rests
' against it, and GLF has not counted it yet (Drain_Hit only fires once the drain is
' empty again). Kicking towards the subway then sweeps that ball along too: two balls
' head for the captive spot while GLF still counts one in play. So with another ball
' at the drain, this ball goes to the trough as usual (UpdateTroughDebounced kicks it),
' the other one drops into the drain and is counted, the ball ends, and the captive
' recovery sends the ball left in the drain home once the trough is full.
Sub ReturnCaptiveFromDrain(ball)
	If glf_BIP <> 1 Then Exit Sub
	If DrainHasCompany() Then Exit Sub
	KickDrainToCaptivity
End Sub

' True if a ball other than the one held in the drain is resting against it or about
' to roll in: centre within 70 of the drain's (two ball radii plus a margin).
Function DrainHasCompany()
	Dim b, n
	n = 0
	On Error Resume Next
	For Each b In GetBalls
		If (b.x - Drain.x) ^ 2 + (b.y - Drain.y) ^ 2 < 70 ^ 2 And b.z < 60 Then n = n + 1
	Next
	Err.Clear
	On Error GoTo 0
	DrainHasCompany = (n >= 2)
End Function

Sub KickDrainToCaptivity()
	If Drain.BallCntOver = 1 Then glf_ball_audit_extra_balls = 0
	glf_machine_vars("captive_drain_return_pending").Value = 1
	OpenDrainSubwayGate
	SubwayTraceStart
	Drain.kick 93, 10
End Sub

' --- Captive ball recovery ---
' ReturnCaptiveFromDrain only acts on a drain that leaves one ball in play. A tilt or
' a cancelled game never produces one, so the captive spot would stay empty. Whenever
' no ball is in play and the captive ball is not home, this waits for every ball to
' come back: five in the trough and a sixth left in the drain. The sixth goes home.
Sub CaptiveRecoveryStart(args)
	SetDelay "captive_recovery", "CaptiveRecoveryCheck", Null, 300
End Sub

' reset_complete is a queue event. GLF expects a listener on a queue event to be a
' Function that hands back the event's arguments, so this cannot be a plain Sub.
Function CaptiveRecoveryOnReset(args)
	CaptiveRecoveryStart Null
	If IsObject(args(1)) Then
		Set CaptiveRecoveryOnReset = args(1)
	Else
		CaptiveRecoveryOnReset = args(1)
	End If
End Function

Sub CaptiveRecoveryCheck(args)
	If glf_machine_vars("captive_ball_captive").GetValue() <> 0 Then Exit Sub
	If glf_BIP > 0 Then Exit Sub
	' Switch events are not posted during a tilt, so the ball's arrival would go
	' unnoticed. CaptiveRecoveryAfterTilt handles that case once the tilt clears.
	If Not glf_gameTilted Then
		If Drain.BallCntOver = 1 And TroughIsFull() Then KickDrainToCaptivity
	End If
	SetDelay "captive_recovery", "CaptiveRecoveryCheck", Null, 300
End Sub

' The tilt has just cleared, so every ball has drained and the next ball is a second
' away. Check now, and keep checking in case the trough is still settling.
Sub CaptiveRecoveryAfterTilt(args)
	If glf_machine_vars("captive_ball_captive").GetValue() <> 0 Then Exit Sub
	If Drain.BallCntOver = 1 And TroughIsFull() Then KickDrainToCaptivity
	CaptiveRecoveryStart Null
End Sub

' --- Drain subway gate ---
' The hole down into the drain subway sits just right of the drain, and the floor between
' them runs downhill to it. A second ball resting beside a full drain crept into the hole
' (or was knocked in by the drain's kick) and went to the captive spot without GLF ever
' counting it as drained. DrainSubwayGate is an invisible wall that fills the notch cut
' into Wall78 for the hole: the trough's lower wall runs on to the drain as it does on a
' standard table (32 from the drain's centre), closing off the hole. It only stands aside
' while the drain kicks a ball to the subway, and closes once that ball reaches the
' subway kicker (or after 2 s).
Sub OpenDrainSubwayGate()
	DrainSubwayGate.Collidable = False
	SetDelay "drain_subway_gate", "CloseDrainSubwayGate", Null, 2000
End Sub

Sub CloseDrainSubwayGate(args)
	RemoveDelay "drain_subway_gate"
	DrainSubwayGate.Collidable = True
End Sub

Function TroughIsFull()
	TroughIsFull = (swTrough1.BallCntOver + swTrough2.BallCntOver + swTrough3.BallCntOver + swTrough4.BallCntOver + swTrough5.BallCntOver = 5)
End Function

Sub DrainSubwayKickerEject(ball)
	If IsNull(ball) Then Exit Sub
	If Not IsObject(ball) Then Exit Sub
	SoundSaucerKick 1, s_DrainSubwayKicker
	SubwayTraceArrived
	CloseDrainSubwayGate Null
	' 100 and 90 were too hot: the ball flew over s_CaptiveRampKicker and could stall
	' in the dip short of s_CaptiveRampUpperKicker. At 85 it drops into the kicker.
	s_DrainSubwayKicker.Kick 8, 85
	' Catch-all: if the ball still skips s_CaptiveRampKicker it rolls down
	' CaptiveRampHigh anyway, so have the upper kicker ready to send it home.
	' captive_ball_is_home disables it again.
	s_CaptiveRampUpperKicker.Enabled = True
End Sub

' The ball in the scoop becomes the captive ball. It stops counting as in play when it
' is chosen, not when it arrives, so the ball can still end normally if the other
' balls drain while it is on its way. If the kick fails and the ball drops back into
' the scoop, the scoop device kicks it again by itself, in the same direction.
' machine.llmb_running: see _configuration. Conditions that keep the scoop from
' starting minigames or multiball awards during Logan multiball read this, not
' modes.ll_multiball.active, which GLF clears as soon as the mode starts stopping.
Sub LlmbRunningOn(args)
	glf_machine_vars("llmb_running").Value = 1
End Sub

Sub LlmbRunningOff(args)
	glf_machine_vars("llmb_running").Value = 0
End Sub

Sub CaptureCaptiveBall(ball)
	If Not glf_ball_devices("scoop").HasBall() Then Exit Sub
	' The captive ball is already home. Capturing another ball would set
	' captive_capture_pending with nothing to clear it (only captive_ball_is_home does),
	' and the scoop would keep kicking up to the closed captive diverter, the ball
	' dropping straight back in each time.
	If glf_machine_vars("captive_ball_captive").GetValue() = 1 Then
		glf_ball_holds("scoop_hold").ReleaseAll()
		Exit Sub
	End If
	' A drained ball is already on its way to the captive spot (KickDrainToCaptivity),
	' and GLF has stopped counting it. The ball in the scoop is the last one in play:
	' taking it out as well left two balls heading for the captive spot and none in
	' play, with nothing to drain and end the ball. It goes back into play.
	If glf_machine_vars("captive_drain_return_pending").GetValue() = 1 Then
		glf_ball_holds("scoop_hold").ReleaseAll()
		Exit Sub
	End If
	If glf_machine_vars("captive_capture_pending").GetValue() = 0 Then
		glf_machine_vars("captive_capture_pending").Value = 1
		captiveCaptureOnRamp = False
		glf_BIP = glf_BIP - 1
		glf_ball_audit_extra_balls = 0
	ElseIf captiveCaptureOnRamp Or GameTime - captiveKickUpTime < CaptiveKickReturnMinMs Then
		' A capture is already on its way: the captured ball is past the diverter, or was
		' kicked up too recently (CaptiveKickReturnMinMs) to have come back. This is another ball in play, so it
		' goes back into play and stays counted. Without this it was sent up as well, and
		' two balls ended up at the captive spot.
		scoopKickToPlay = True
	End If
	glf_ball_holds("scoop_hold").ReleaseAll()
End Sub

' The captive ramp kicker also kicks in two directions: up to the captive ball spot
' (the default) or out to the left scoop, which puts the captive ball into play.
' captiveFreePending is True from the request to free the ball until GLF confirms
' the eject, so a kick that fails is repeated in the same direction.
Dim captiveFreePending : captiveFreePending = False
Dim captiveFreeTries : captiveFreeTries = 0
Const CaptiveFreeMaxTries = 3

Sub SetCaptiveBallFreeListener(ball)
	If Not glf_ball_devices("captive_ramp_kicker").HasBall() Then Exit Sub
	captiveFreePending = True
	captiveFreeTries = 1
	glf_BIP = glf_BIP + 1
	glf_ball_audit_extra_balls = 1
	glf_ball_holds("captive_ramp_kicker_hold").ReleaseAll()
End Sub

' GLF saw the ball leave and it did not come back.
Sub CaptiveFreeConfirmed(args)
	captiveFreePending = False
End Sub

' The ball dropped back into the kicker. The device kicks it again by itself half a
' second later, in whichever direction captiveFreePending says. After
' CaptiveFreeMaxTries that is back up to the captive spot, and the ball is taken out
' of play, which also ends the multiball mode. (ReleaseAll covers a ball the hold
' caught again because it came back after the eject had been confirmed.)
Sub CaptiveFreeFailed(args)
	If Not captiveFreePending Then Exit Sub
	captiveFreeTries = captiveFreeTries + 1
	If captiveFreeTries > CaptiveFreeMaxTries Then
		captiveFreePending = False
		glf_BIP = glf_BIP - 1
		glf_ball_audit_extra_balls = 0
	End If
	glf_ball_holds("captive_ramp_kicker_hold").ReleaseAll()
End Sub

Sub CaptiveRampKickerEjectCallback(ball)
	If IsNull(ball) Then Exit Sub
	If Not IsObject(ball) Then Exit Sub
	SoundSaucerKick 1, s_CaptiveRampKicker
	If captiveFreePending Then
		s_CaptiveRampKicker.Kick -90, 70 ' Kick towards left scoop
	Else
		s_CaptiveRampKicker.Kick -167, 22 'Kick back up to captive ball area
		s_CaptiveRampUpperKicker.Enabled = True
	End If
End Sub

Sub CaptiveRampUpperKickerEjectCallback(ball)
	If IsNull(ball) Then Exit Sub
	If Not IsObject(ball) Then Exit Sub
	' This kick only ever sends the captive ball home, and dt2 stands across the way
	' there: if it is up (the ball was knocked back up the lane after dt2 came back up),
	' the ball bounces off it back into this kicker, round and round. Drop it and hold
	' the ball until it is all the way down; captive_return_resume puts the return back
	' on, so dt2 goes back up (dt2_enable_keepup) once the ball has settled at home.
	' Straight to the ZRDT target, not dt2_knockdown: GLF ignores that while it counts
	' the target as down, and keep-up (on since dt2 last went up) turns a ball hitting
	' the dropping target back into a hit that keeps it up.
	If Not DTDropped(2) Then
		DTDisableKeepup 2
		DTDrop 2
		DispatchPinEvent "captive_return_resume", Null
		CaptiveUpperKickWaits = 0
		SetDelay "captive_upper_kick", "CaptiveRampUpperKickWhenClear", Null, 50
		Exit Sub
	End If
	CaptiveRampUpperKick
End Sub

Dim CaptiveUpperKickWaits : CaptiveUpperKickWaits = 0

' Kick once dt2 is down (or after a second, whatever it is doing).
Sub CaptiveRampUpperKickWhenClear(args)
	CaptiveUpperKickWaits = CaptiveUpperKickWaits + 1
	If Not DTDropped(2) And CaptiveUpperKickWaits < 20 Then
		SetDelay "captive_upper_kick", "CaptiveRampUpperKickWhenClear", Null, 50
		Exit Sub
	End If
	CaptiveRampUpperKick
End Sub

Sub CaptiveRampUpperKick()
	SoundSaucerKick 1, s_CaptiveRampUpperKicker
	s_CaptiveRampUpperKicker.Kick -160, 45
	' s_CaptiveRampUpperKicker.Enabled = False ' Probably we want to put a trigger to know when the ball is back in captivity to disable it
End Sub

Sub DisableCaptiveRampUpperKicker(ball)
	s_CaptiveRampUpperKicker.Enabled = False
End Sub

Sub PlungerEjectCallback(ball)
	If IsNull(ball) Then Exit Sub
	KickBall ball, 0, 45, 0, 0
	SoundPlungerPull
	SoundPlungerReleaseBall()
End Sub

' Generic helper used by the eject callbacks above.
Sub KickBall(kball, kangle, kvel, kvelz, kzlift)
	If IsNull(kball) Then Exit Sub
	If Not IsObject(kball) Then Exit Sub
	Dim rangle
	rangle = PI * (kangle - 90) / 180
	kball.z    = kball.z + kzlift
	kball.velz = kvelz
	kball.velx = Cos(rangle) * kvel
	kball.vely = Sin(rangle) * kvel
End Sub

' A lock kicker is only switched off once it is empty. A kicker that is switched off
' while its ball is still leaving never reports the ball gone: the lock device then
' keeps counting a ball it no longer has, and num_balls_locked stays one too high.
' lock_unlit arrives in the same moment as the kick when Logan multiball clears the
' locks and when Jess/Dean multiball starts, so the switch-off waits for the ball.
Dim lockKickerDisablePending : lockKickerDisablePending = False

Sub DisableMultiballLock(ball)
	lockKickerDisablePending = True
	DisableEmptyLockKickers
End Sub

Sub DisableEmptyLockKickers()
	If Not lockKickerDisablePending Then Exit Sub
	If s_Lock1.BallCntOver = 0 Then s_Lock1.Enabled = False
	If s_Lock2.BallCntOver = 0 Then s_Lock2.Enabled = False
End Sub

' balldevice_lock1_ball_exiting / balldevice_lock2_ball_exiting
Sub LockKickerBallLeft(args)
	DisableEmptyLockKickers
End Sub

Sub EnableInitialMultiballLock(ball)
	lockKickerDisablePending = False
	s_Lock1.Enabled = True
	s_Lock2.Enabled = False
End Sub

Sub EnableSecondMultiballLock(ball)
	If lockKickerDisablePending Then Exit Sub
	s_Lock1.Enabled = True
	s_Lock2.Enabled = True
End Sub

Sub EnableThirdMultiballLock(ball)
	If lockKickerDisablePending Then Exit Sub
	s_Lock1.Enabled = True
	s_Lock2.Enabled = True
End Sub

' --- Clearing the locks ---
' The locks kick in two directions: toward the scoop (multiball start) or down the
' subway (clearing). lockClearPending is True from the moment clearing starts until
' every lock ball has come back through the drain, or LockClearTimeoutMs has passed.
' While it is True:
'   - both lock kickers kick down the subway, including any repeat kick
'   - the multiball lock is off, so a ball that drops back into a lock kicker is not
'     counted as a new lock. The lock device ejects it again by itself.
'   - a ball that drops back in reopens the subway diverter for the repeat kick
Dim lockClearPending : lockClearPending = False
Const LockClearTimeoutMs = 8000
Const LockClearRetryDiverterMs = 2000

Sub ClearMultiballLocksListener(ball)
	lockClearPending = True
	SetDelay "lock_clear_timeout", "LockClearDone", Null, LockClearTimeoutMs
	' lock_lit turns the multiball lock back on at the start of the next ball
	If glf_multiball_locks.Exists("multiball_lock") Then glf_multiball_locks("multiball_lock").Disable

    if glf_ball_devices("lock1").HasBall() Then
		glf_ball_devices("lock1").EjectAll()
    End If
    if glf_ball_devices("lock2").HasBall() Then
		glf_ball_devices("lock2").EjectAll()
    End If
End Sub

' all_balls_returned, the timeout, or a new game
Sub LockClearDone(args)
	lockClearPending = False
	RemoveDelay "lock_clear_timeout"
End Sub

' A ball is back in a lock kicker while the locks are being cleared
Sub LockClearRetry(args)
	If Not lockClearPending Then Exit Sub
	DispatchPinEvent "lock_clear_retry", Null
	SetDelay "lock_clear_retry_done", "LockClearRetryDone", Null, LockClearRetryDiverterMs
End Sub

Sub LockClearRetryDone(args)
	DispatchPinEvent "lock_clear_retry_done", Null
End Sub

Sub Lock1EjectCallback(ball)
	If lockClearPending Then
		s_Lock1.Kick 173, 10		' down the subway
	Else
		s_Lock1.Kick 262.5, 50		' toward the scoop
	End If
End Sub

Sub Lock2EjectCallback(ball)
	If lockClearPending Then
		s_Lock2.Kick 173, 10		' down the subway
	Else
		s_Lock2.Kick 262.5, 50		' toward lock 1 and the scoop
	End If
End Sub

Sub SubwayTroughEjectCallback(ball)
	Dim ang, vel
	ang = 128
	vel = 30
	' KickBall ball, ang, vel, 0, 0
	s_subway_trough_kicker.Kick ang, vel
End Sub

' --- Drain subway tracer ---
' A ball kicked from the drain to the subway was once heard on the subway and never
' reached s_DrainSubwayKicker (debug log 2026-12-16; docs/captive-return-debugging.md).
' The test bed never lost one, so this follows the real thing: from the drain kick,
' the ball's position and velocity every SubwayTraceStepMs, with DrainSubwayGate's
' state, until it reaches the subway kicker (normally ~0.2 s). If it hasn't after
' SubwayTraceLostMs, a "LOST" line gives every ball on the table. Writes to the GLF
' debug log ("subway_trace") only at glf_debug_level "Debug", like the rest of it.
Const SubwayTraceStepMs = 50
Const SubwayTraceLostMs = 5000
Dim subwayTraceBall : Set subwayTraceBall = Nothing
Dim subwayTraceT0 : subwayTraceT0 = 0

Sub SubwayTraceStart()
	Dim b, d, best
	If glf_debug_level <> "Debug" Then Exit Sub
	Set subwayTraceBall = Nothing
	best = 50 ^ 2
	On Error Resume Next
	For Each b In GetBalls
		d = (b.x - Drain.x) ^ 2 + (b.y - Drain.y) ^ 2
		If d < best Then best = d : Set subwayTraceBall = b
	Next
	Err.Clear
	On Error GoTo 0
	subwayTraceT0 = gametime
	Glf_WriteDebugLog "subway_trace", "start: drain kick, BIP " & glf_BIP & ", drain " & Drain.BallCntOver & _
		", ball " & SubwayTraceWhere(subwayTraceBall) & " | all:" & SubwayTraceAll()
	SetDelay "subway_trace", "SubwayTraceTick", Null, SubwayTraceStepMs
End Sub

Sub SubwayTraceTick(args)
	Dim t : t = gametime - subwayTraceT0
	If subwayTraceBall Is Nothing Then Exit Sub
	Glf_WriteDebugLog "subway_trace", "t=" & t & " " & SubwayTraceWhere(subwayTraceBall) & " gate " & SubwayTraceGateState()
	If t >= SubwayTraceLostMs Then
		Glf_WriteDebugLog "subway_trace", "LOST: not at s_DrainSubwayKicker " & t & " ms after the drain kick; BIP " & glf_BIP & _
			", drain " & Drain.BallCntOver & ", captive " & glf_machine_vars("captive_ball_captive").GetValue() & " | all:" & SubwayTraceAll()
		Set subwayTraceBall = Nothing
		Exit Sub
	End If
	SetDelay "subway_trace", "SubwayTraceTick", Null, SubwayTraceStepMs
End Sub

Sub SubwayTraceArrived()
	If subwayTraceBall Is Nothing Then Exit Sub
	RemoveDelay "subway_trace"
	Glf_WriteDebugLog "subway_trace", "arrived at s_DrainSubwayKicker after " & (gametime - subwayTraceT0) & " ms"
	Set subwayTraceBall = Nothing
End Sub

Function SubwayTraceGateState()
	SubwayTraceGateState = "?"
	On Error Resume Next
	SubwayTraceGateState = CStr(DrainSubwayGate.Collidable)
	Err.Clear
	On Error GoTo 0
End Function

Function SubwayTraceWhere(b)
	SubwayTraceWhere = "none"
	If b Is Nothing Then Exit Function
	On Error Resume Next
	SubwayTraceWhere = "x=" & Round(b.x, 1) & " y=" & Round(b.y, 1) & " z=" & Round(b.z, 1) & _
		" vx=" & Round(b.velx, 2) & " vy=" & Round(b.vely, 2) & " vz=" & Round(b.velz, 2)
	If Err.Number <> 0 Then SubwayTraceWhere = "ball gone (" & Err.Description & ")"
	Err.Clear
	On Error GoTo 0
End Function

Function SubwayTraceAll()
	Dim b, m : m = ""
	On Error Resume Next
	For Each b In GetBalls
		m = m & " [" & Round(b.x) & "," & Round(b.y) & "," & Round(b.z) & "]"
	Next
	Err.Clear
	On Error GoTo 0
	SubwayTraceAll = m
End Function
