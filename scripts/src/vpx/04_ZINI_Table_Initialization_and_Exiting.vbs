
'*******************************************
'  ZINI: Table Initialization and Exiting
'*******************************************
' Deleted vs. the original:
'   ETBall1..5 creation  - Glf_Init calls DestroyBall and makes its own
'   vpmMapLights AllLamps - ROM lamp mapping, meaningless with no ROM
'   For Each xx In GI     - GI is now a glf_lights show
'   PlayerScore/BonusX    - GLF player vars
'   Flex_Init / ShowScene - FlexDMD removed
'   queue.QueueEmpty      - ZQUE removed
'   ShadowDT loop         - no drop targets on this table

Sub LoadCoreFiles
	On Error Resume Next
	ExecuteGlobal GetTextFile("core.vbs")   'still needed for vpmTimer, DOF consts, cvpmMagnet
	If Err Then MsgBox "Can\'t open core.vbs"
	On Error GoTo 0
End Sub

Dim LoganBall
Sub Table1_Init
	LoadCoreFiles
	LoadEM

    Set GrabMag = New cvpmMagnet
    With GrabMag
        .InitMagnet GrabMagnet, 14
        ' .GrabCenter = False

		' MAGNET TESTING: M1 and M4 are the best --- M4 is consistent but doesn't look as good as M1, which has a high fail rate
		' Using M4 for testing until we can figure out how best to approach this.

		' M0. This actually works
		' .GrabCenter = False
		' .Size = 225
		' .Strength = 35
		' .X = 136.9622344970703
		' .Y = 1037.2049560546875

		' M1. This is sort of perfect? But a little finnicky. 
		' Use GrabCenter = True for testing and then come back to this for
		' better aesthetics.
        ' .GrabCenter = False
		' .Size = 50
		' .Strength = 60
		' .X = 136.9622344970703
		' .Y = 1037.2049560546875

        ' M2. These are great settings when you drop the ball from just above the magnet
		' The shot has a pretty high percentage of hitting the mansion
		' But they don't work as well if it's a plunger auto-fire (maybe they're landing too low?)
		' .GrabCenter = True
		' .Size = 50
		' .Strength = 60
		' .X = 140
		' .Y = 1035

		' M3. if this is a good spot, draw a line along (144.17743, 1048.12720) through (111.05627, 944.28845)
		' y = mx + b
		' 1035 = 140m + b
		' 1048.12720 = 144.17743m + b
		' 140m - 1035 = 144.17743m - 1048.12720
		' m = 13.12720/4.17743 = 3.14241053
		' b = 1035 - 140*3.14241053
		' b = 1035 - 439.9374742 = 595.0625258

		' M4. Here's another try a bit higher along that line.
		' WHOA! That's the most consistent yet!!
		.GrabCenter = True
		.Size = 50
		.Strength = 60
		.X = 130
		.Y = 1003.5758946999999

        .CreateEvents "GrabMag"
    End With

	' GLF - ConfigureGlfDevices must run first; Glf_Init consumes it
	ConfigureGlfDevices()
	Glf_Init(Table1)

	Set LoganBall = LoganBallKicker.CreateBall
	LoganBallKicker.Kick 0, 0
	' GLF filled gBOT with the five trough balls in Glf_Init and never resets it. Put
	' LoganBall on the end so the gBOT loops (rolling/drop sounds, flipper nudge and
	' cradle fix, drop-target pop) cover it too, e.g. when Logan MB frees it. tnob
	' stays 5 because GLF counts the trough against it.
	Dim gbIdx, gbAll
	ReDim gbAll(UBound(gBOT) + 1)
	For gbIdx = 0 To UBound(gBOT)
		Set gbAll(gbIdx) = gBOT(gbIdx)
	Next
	Set gbAll(UBound(gbAll)) = LoganBall
	gBOT = gbAll
	LoganBallKicker.Enabled = False

	' Turn off the Flupper bumper lights
	FlBumperFadeTarget(1) = 0
	FlBumperFadeTarget(2) = 0
	FlBumperFadeTarget(3) = 0
	FlBumperFadeTarget(4) = 0
	FlBumperFadeTarget(5) = 0

	' VPW physics init - unchanged
	InitRolling()
	InitPolarity()
	InitSlingCorrection()

	InitVR()
	Flex_Init()
	' FlexDmd_ShowSlide "welcome", Null
	LoadB2S()

	' GLF slide/widget player -> FlexDMD, in place of a Godot media
	' controller over BCP. Must come after Flex_Init (the scenes have to
	' exist before a slide can render) and after Glf_Init (Glf_Options
	' clears bcpController on its way through). See ZFBC.
	FlexBcp_Attach()
End Sub


Sub Table1_Exit
	ScoreLog_Flush()
	Glf_Exit()
	If B2SOn Then
		Controller.Pause = False
		Controller.Stop
	End If
	'Close flexDMD
	If UseFlexDMD = 0 Then Exit Sub
	If Not FlexDMD Is Nothing Or VRRoom = 0 Then
		FlexDMD.Show = False
		FlexDMD.Run = False
		FlexDMD = Null
	End If
    ' If Not B2SController Is Nothing Then
    '     B2SController.Stop
    '     Set B2SController = Nothing
    ' End If
End Sub

Sub Table1_Paused
End Sub

Sub Table1_UnPaused
End Sub
