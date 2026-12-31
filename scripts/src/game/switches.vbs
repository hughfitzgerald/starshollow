'*******************************************
'  Switches and cabinet effects
'*******************************************
' One _Hit sub for every switch of mpf/config/hardware.yaml that is a part of the table. The keys, the trough and the
' drain are in rules.vbs. `npm run check-rules` says if one is missing.

Sub BallOn(name)		' a ball rests on it or rolls over it, until BallOff
	SwSet name, True : RulesBallAt name, ActiveBall
End Sub
Sub BallOff(name)
	SwSet name, False : RulesBallLeaves name
End Sub
Sub BallHits(name)		' closed for a moment only
	SwPulse name : RulesBallAt name, ActiveBall
End Sub

'********************* Rollovers, kickers *********************
Sub s_VUK1_Hit() : BallOn "s_VUK1" : End Sub
Sub s_VUK1_UnHit() : BallOff "s_VUK1" : End Sub
Sub s_LeftInlane_Hit() : BallOn "s_LeftInlane" : End Sub
Sub s_LeftInlane_UnHit() : BallOff "s_LeftInlane" : End Sub
Sub s_RightInlane_Hit() : BallOn "s_RightInlane" : End Sub
Sub s_RightInlane_UnHit() : BallOff "s_RightInlane" : End Sub
Sub s_sw8_Hit() : BallOn "s_sw8" : End Sub
Sub s_sw8_UnHit() : BallOff "s_sw8" : End Sub
Sub s_sw9_Hit() : BallOn "s_sw9" : End Sub
Sub s_sw9_UnHit() : BallOff "s_sw9" : End Sub
Sub s_Trigger1_Hit() : BallOn "s_Trigger1" : End Sub
Sub s_Trigger1_UnHit() : BallOff "s_Trigger1" : End Sub
Sub s_Lock1_Hit() : BallOn "s_Lock1" : End Sub
Sub s_Lock1_UnHit() : BallOff "s_Lock1" : End Sub
Sub s_Lock2_Hit() : BallOn "s_Lock2" : End Sub
Sub s_Lock2_UnHit() : BallOff "s_Lock2" : End Sub
Sub s_enter_right_ramp_Hit() : BallOn "s_enter_right_ramp" : End Sub
Sub s_enter_right_ramp_UnHit() : BallOff "s_enter_right_ramp" : End Sub
Sub s_enter_left_ramp_Hit() : BallOn "s_enter_left_ramp" : End Sub
Sub s_enter_left_ramp_UnHit() : BallOff "s_enter_left_ramp" : End Sub
Sub s_complete_left_ramp_Hit() : BallOn "s_complete_left_ramp" : End Sub
Sub s_complete_left_ramp_UnHit() : BallOff "s_complete_left_ramp" : End Sub
Sub s_complete_right_ramp_Hit() : BallOn "s_complete_right_ramp" : End Sub
Sub s_complete_right_ramp_UnHit() : BallOff "s_complete_right_ramp" : End Sub
Sub s_left_orbit_Hit() : BallOn "s_left_orbit" : End Sub
Sub s_left_orbit_UnHit() : BallOff "s_left_orbit" : End Sub
Sub s_TriggerLF2_Hit() : BallOn "s_TriggerLF2" : End Sub
Sub s_TriggerLF2_UnHit() : BallOff "s_TriggerLF2" : End Sub
Sub s_right_orbit_Hit() : BallOn "s_right_orbit" : End Sub
Sub s_right_orbit_UnHit() : BallOff "s_right_orbit" : End Sub
Sub s_skillshot_Hit() : BallOn "s_skillshot" : End Sub
Sub s_skillshot_UnHit() : BallOff "s_skillshot" : End Sub
Sub s_subway_trough_kicker_Hit() : BallOn "s_subway_trough_kicker" : End Sub
Sub s_subway_trough_kicker_UnHit() : BallOff "s_subway_trough_kicker" : End Sub
Sub s_sw7_Hit() : BallOn "s_sw7" : End Sub
Sub s_sw7_UnHit() : BallOff "s_sw7" : End Sub
Sub s_DropTargetKicker_Hit() : BallOn "s_DropTargetKicker" : End Sub
Sub s_DropTargetKicker_UnHit() : BallOff "s_DropTargetKicker" : End Sub
Sub s_HiddenUpperRightKicker_Hit() : BallOn "s_HiddenUpperRightKicker" : End Sub
Sub s_HiddenUpperRightKicker_UnHit() : BallOff "s_HiddenUpperRightKicker" : End Sub
Sub s_RightOutlane_Hit() : BallOn "s_RightOutlane" : End Sub
Sub s_RightOutlane_UnHit() : BallOff "s_RightOutlane" : End Sub
Sub s_LeftOutlane_Hit() : BallOn "s_LeftOutlane" : End Sub
Sub s_LeftOutlane_UnHit() : BallOff "s_LeftOutlane" : End Sub
Sub s_captive_ball_Hit() : BallOn "s_captive_ball" : End Sub
Sub s_captive_ball_UnHit() : BallOff "s_captive_ball" : End Sub
Sub s_lock3_trigger_Hit() : BallOn "s_lock3_trigger" : End Sub
Sub s_lock3_trigger_UnHit() : BallOff "s_lock3_trigger" : End Sub
Sub s_CaptiveRampKicker_Hit() : BallOn "s_CaptiveRampKicker" : End Sub
Sub s_CaptiveRampKicker_UnHit() : BallOff "s_CaptiveRampKicker" : End Sub
Sub s_CaptiveRampUpperKicker_Hit() : BallOn "s_CaptiveRampUpperKicker" : End Sub
Sub s_CaptiveRampUpperKicker_UnHit() : BallOff "s_CaptiveRampUpperKicker" : End Sub
Sub s_DrainSubwayKicker_Hit() : BallOn "s_DrainSubwayKicker" : End Sub
Sub s_DrainSubwayKicker_UnHit() : BallOff "s_DrainSubwayKicker" : End Sub
Sub s_left_orbit_high_Hit() : BallOn "s_left_orbit_high" : End Sub
Sub s_left_orbit_high_UnHit() : BallOff "s_left_orbit_high" : End Sub
Sub s_right_orbit_high_Hit() : BallOn "s_right_orbit_high" : End Sub
Sub s_right_orbit_high_UnHit() : BallOff "s_right_orbit_high" : End Sub

'********************* Bumpers, slings, spinners, gates *********************
Sub s_Bumper1_Hit() : BallHits "s_Bumper1" : End Sub
Sub s_Bumper5_Hit() : BallHits "s_Bumper5" : End Sub
Sub OrbitGate_Hit() : BallHits "OrbitGate" : End Sub
Sub s_left_ramp_gate_Hit() : BallHits "s_left_ramp_gate" : End Sub
Sub s_right_ramp_gate_Hit() : BallHits "s_right_ramp_gate" : End Sub
Sub s_left_spinner_Spin() : BallHits "s_left_spinner" : End Sub
Sub s_right_spinner_Spin() : BallHits "s_right_spinner" : End Sub
Sub s_LeftSlingShot_Slingshot() : BallHits "s_LeftSlingShot" : End Sub
Sub s_RightSlingShot_Slingshot() : BallHits "s_RightSlingShot" : End Sub
Sub s_TopSlingShot_Slingshot() : BallHits "s_TopSlingShot" : End Sub

'********************* Targets *********************
' Roth's code (ZRST, ZRDT) works out whether the ball really hit it, and then closes the switch itself.
Sub s_ST11_Hit() : If Not RulesTilted Then STHit 11
End Sub
Sub s_ST12_Hit() : If Not RulesTilted Then STHit 12
End Sub
Sub s_ST13_Hit() : If Not RulesTilted Then STHit 13
End Sub
Sub s_ST14_Hit() : If Not RulesTilted Then STHit 14
End Sub
Sub s_ST15_Hit() : If Not RulesTilted Then STHit 15
End Sub
Sub s_ST16_Hit() : If Not RulesTilted Then STHit 16
End Sub
Sub s_ST17_Hit() : If Not RulesTilted Then STHit 17
End Sub
Sub s_ST18_Hit() : If Not RulesTilted Then STHit 18
End Sub
Sub s_slim_target_ramp1_Hit() : If Not RulesTilted Then STHit 66
End Sub
Sub s_slim_target_ramp2_Hit() : If Not RulesTilted Then STHit 67
End Sub
Sub s_slim_target_ramp3_Hit() : If Not RulesTilted Then STHit 68
End Sub
Sub s_slim_target_ramp4_Hit() : If Not RulesTilted Then STHit 69
End Sub
Sub s_slim_target_hidden1_Hit() : If Not RulesTilted Then STHit 70
End Sub
Sub s_slim_target_hidden2_Hit() : If Not RulesTilted Then STHit 71
End Sub
Sub s_DT1_Hit() : If Not RulesTilted Then DTHit 1
End Sub
Sub s_DT2_Hit() : If Not RulesTilted Then DTHit 2
End Sub
Sub s_DT3_Hit() : If Not RulesTilted Then DTHit 3
End Sub
Sub s_DT4_Hit() : If Not RulesTilted Then DTHit 4
End Sub
Sub s_DT5_Hit() : If Not RulesTilted Then DTHit 5
End Sub
Sub s_DT6_Hit() : If Not RulesTilted Then DTHit 6
End Sub
Sub s_DT7_Hit() : If Not RulesTilted Then DTHit 7
End Sub
Sub s_DT8_Hit() : If Not RulesTilted Then DTHit 8
End Sub

'********************* Cabinet effects *********************
' What DOF does, by the event it happens on: one the rules post (`hears` in mpf/config/media.yaml), or a ball on a switch
' while a game is on. dof_pulse_* come from light shows (dof_pulses in scripts/src/psc/hardware.yaml).
Sub RulesDof(evt)
	Select Case evt
		Case "s_Trigger1_active" : DOF 101, 1
		Case "s_Trigger1_inactive" : DOF 101, 0
		Case "play_bumper1_show" : DOF 108, DOFPulse
		Case "play_bumper5_show" : DOF 109, DOFPulse
		Case "play_top_sling_show" : DOF 110, DOFPulse
		Case "play_spin1_show" : DOF 120, DOFPulse
		Case "play_spin2_show" : DOF 121, DOFPulse
		Case "play_jess_letter_show" : DOF 120, DOFPulse
		Case "play_dean_letter_show" : DOF 121, DOFPulse
		Case "play_scoop_eject_show" : DOF 124, DOFPulse
		Case "s_LeftOutlane_active" : DOF 130, DOFPulse
		Case "s_RightOutlane_active" : DOF 131, DOFPulse
		Case "ball_drain" : DOF 132, DOFPulse
		Case "select_letter_button_available" : DOF 102, 1
		Case "select_letter_button_unavailable" : DOF 102, 0
		Case "start_button_available" : DOF 102, 1
		Case "start_button_unavailable" : DOF 102, 0
		Case "dof_pulse_125" : DOF 125, DOFPulse
		Case "dof_pulse_126" : DOF 126, DOFPulse
		Case "dof_pulse_127" : DOF 127, DOFPulse
		Case "dof_pulse_128" : DOF 128, DOFPulse
		Case "dof_pulse_129" : DOF 129, DOFPulse
	End Select
End Sub
