'*******************************************
'   ZKIC: Kickers, Saucers
'*******************************************
' Which way a kicker kicks, and when, is decided by the rules: RulesCoil (game/rules.vbs) does what their
' coils say. The captive ball and the locks are in mpf/modes/basement.

Dim PlungerHasBall : PlungerHasBall = False

' For a ball in the plunger lane, which has no kicker of its own.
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

' True if a ball other than the one held in the drain is resting against it or about to roll in: centre
' within 70 of the drain's (two ball radii plus a margin). The drain kicker holds one ball. Kicking it
' towards the subway would sweep the other one along, so with company the rules send it to the trough.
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
