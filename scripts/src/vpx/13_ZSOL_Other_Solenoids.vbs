
'*******************************************
'   ZSOL: Other Solenoids
'*******************************************

' Knocker - requires a primitive named KnockerPosition
Sub SolKnocker(Enabled)
	If Enabled Then
		KnockerSolenoid
	End If
End Sub

Sub RampDiverterAction(Enabled)
	If Enabled Then
		RampDiverter.RotateToEnd
		RampDiverter2.RotateToEnd
	Else
		RampDiverter.RotateToStart
		RampDiverter2.RotateToStart
	End If
End Sub

Sub SubwayDiverterAction(Enabled)
	If Enabled Then
		SubwayDiverter.RotateToEnd
	Else
		SubwayDiverter.RotateToStart
	End If
End Sub

Sub CaptiveDiverterAction(Enabled)
	If Enabled Then
		CaptiveDiverter.RotateToEnd
	Else
		CaptiveDiverter.RotateToStart
	End If
End Sub

Sub LeftOrbitDiverterAction(Enabled)
	If Enabled Then
		LeftOrbitDiverter.RotateToEnd
	Else
		LeftOrbitDiverter.RotateToStart
	End If
End Sub

Sub RightOrbitDiverterAction(Enabled)
	If Enabled Then
		RightOrbitDiverter.RotateToEnd
		ROrbitDiverterWallOpen.Collidable = True
		ROrbitDiverterWallClosed.Collidable = False
	Else
		RightOrbitDiverter.RotateToStart
		ROrbitDiverterWallOpen.Collidable = False
		ROrbitDiverterWallClosed.Collidable = True
	End If
End Sub

Sub SkillshotDiverterAction(Enabled)
	If Enabled Then
		SkillshotDiverter.RotateToEnd
	Else
		SkillshotDiverter.RotateToStart
	End If
End Sub

Sub OrbitGateAction(Enabled)
	If Enabled Then
		OrbitGate.Open = True
	Else
		OrbitGate.Open = False
	End If
End Sub

Sub OrbitGate2Action(Enabled)
	If Enabled Then
		OrbitGate2.Open = True
	Else
		OrbitGate2.Open = False
	End If
End Sub

'  Grab Magnet
'******************************************* 

Sub GrabMagnetAction(Enabled)
	GrabMag.MagnetOn = Enabled
end sub
