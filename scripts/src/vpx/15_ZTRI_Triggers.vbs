'*******************************************
'   ZTRI: Triggers
'*******************************************
' The _Hit subs are in game/switches.vbs. The speed limits below are called by RulesBallAt.

' Inlane switch speedlimit code
'
' b is the ball that rolls over the switch.

Sub leftInlaneSpeedLimit(b)
	'Wylte's implementation
'    debug.print "Spin in: "& b.AngMomZ
'    debug.print "Speed in: "& b.vely
	if b.vely < 0 then exit sub 							'don't affect upwards movement
    b.AngMomZ = -abs(b.AngMomZ) * RndNum(3,6)
    If abs(b.AngMomZ) > 60 Then b.AngMomZ = 0.8 * b.AngMomZ
    If abs(b.AngMomZ) > 80 Then b.AngMomZ = 0.8 * b.AngMomZ
    If b.AngMomZ > 100 Then b.AngMomZ = RndNum(80,100)
    If b.AngMomZ < -100 Then b.AngMomZ = RndNum(-80,-100)

    if abs(b.vely) > 5 then b.vely = 0.8 * b.vely
    if abs(b.vely) > 10 then b.vely = 0.8 * b.vely
    if abs(b.vely) > 15 then b.vely = 0.8 * b.vely
    if b.vely > 16 then b.vely = RndNum(14,16)
    if b.vely < -16 then b.vely = RndNum(-14,-16)
'    debug.print "Spin out: "& b.AngMomZ
'    debug.print "Speed out: "& b.vely
End Sub


Sub rightInlaneSpeedLimit(b)
	'Wylte's implementation
'    debug.print "Spin in: "& b.AngMomZ
'    debug.print "Speed in: "& b.vely
	if b.vely < 0 then exit sub 							'don't affect upwards movement
    b.AngMomZ = abs(b.AngMomZ) * RndNum(2,4)
    If abs(b.AngMomZ) > 60 Then b.AngMomZ = 0.8 * b.AngMomZ
    If abs(b.AngMomZ) > 80 Then b.AngMomZ = 0.8 * b.AngMomZ
    If b.AngMomZ > 100 Then b.AngMomZ = RndNum(80,100)
    If b.AngMomZ < -100 Then b.AngMomZ = RndNum(-80,-100)

	if abs(b.vely) > 5 then b.vely = 0.8 * b.vely
    if abs(b.vely) > 10 then b.vely = 0.8 * b.vely
    if abs(b.vely) > 15 then b.vely = 0.8 * b.vely
    if b.vely > 16 then b.vely = RndNum(14,16)
    if b.vely < -16 then b.vely = RndNum(-14,-16)
'    debug.print "Spin out: "& b.AngMomZ
'    debug.print "Speed out: "& b.vely
End Sub



'*******************************************
