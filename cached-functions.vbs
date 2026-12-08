Function Glf_0(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "action",  "left"
	Set Glf_0 = kwargs
	If Err Then Glf_0 = Null
End Function
Function Glf_1(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "action",  "right"
	Set Glf_1 = kwargs
	If Err Then Glf_1 = Null
End Function
Function Glf_2(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "action",  "select"
	Set Glf_2 = kwargs
	If Err Then Glf_2 = Null
End Function
Function Glf_3(args)
	Glf_3 = 4000
End Function
Function Glf_4(args)
	Glf_4 = 20000
End Function
Function Glf_5(args)
	Glf_5 = 45000
End Function
Function Glf_6(args)
	Glf_6 = 6000
End Function
Function Glf_7(args)
	On Error Resume Next
	    Glf_7 = glf_modes("attract").GetValue("active")=False
	If Err Then Glf_7 = False
End Function
Function Glf_8(args)
	On Error Resume Next
	    Glf_8 = glf_modes("attract").GetValue("active")=False
	If Err Then Glf_8 = False
End Function
Function Glf_9(args)
	On Error Resume Next
	    Glf_9 = glf_modes("post_game").GetValue("active") = False
	If Err Then Glf_9 = False
End Function
Function Glf_10(args)
	On Error Resume Next
	    Glf_10 = devices.timers.attract_pulse.ticks = 1
	If Err Then Glf_10 = False
End Function
Function Glf_11(args)
	On Error Resume Next
	    Glf_11 = devices.timers.attract_pulse.ticks = 3
	If Err Then Glf_11 = False
End Function
Function Glf_12(args)
	On Error Resume Next
	    Glf_12 = glf_timers("attract_insert_coins").GetValue("ticks") = 4
	If Err Then Glf_12 = False
End Function
Function Glf_13(args)
	On Error Resume Next
	    Glf_13 = glf_timers("attract_insert_coins").GetValue("ticks") = 4
	If Err Then Glf_13 = False
End Function
Function Glf_14(args)
	On Error Resume Next
	    Glf_14 = glf_timers("attract_insert_coins").GetValue("ticks") = 4
	If Err Then Glf_14 = False
End Function
Function Glf_15(args)
	Glf_15 = 0
End Function
Function Glf_16(args)
	Glf_16 = -1
End Function
Function Glf_17(args)
	Glf_17 = 6
End Function
Function Glf_18(args)
	Glf_18 = 3
End Function
Function Glf_19(args)
	Glf_19 = 4
End Function
Function Glf_20(args)
	On Error Resume Next
	    Glf_20 = (glf_machine_vars("credits_whole_num").GetValue() >= 1 or glf_machine_vars("free_play").GetValue() = 1) and (Glf_GameVariable("num_players") = 0 or (Glf_GameVariable("num_players") < Glf_GameVariable("max_players") and GetPlayerState("ball") = 1))
	If Err Then Glf_20 = False
End Function
Function Glf_21(args)
	On Error Resume Next
	    Glf_21 = (glf_machine_vars("credits_whole_num").GetValue() < 1 and glf_machine_vars("free_play").GetValue() = 0) or (Glf_GameVariable("num_players") > 0 and (Glf_GameVariable("num_players") >= Glf_GameVariable("max_players") or GetPlayerState("ball") > 1))
	If Err Then Glf_21 = False
End Function
Function Glf_22(args)
	On Error Resume Next
	    Glf_22 = Glf_GameVariable("tilted") = True
	If Err Then Glf_22 = False
End Function
Function Glf_23(args)
	On Error Resume Next
	    Glf_23 = glf_machine_vars("captive_ball_captive").GetValue() = 0
	If Err Then Glf_23 = False
End Function
Function Glf_24(args)
	On Error Resume Next
	    Glf_24 = glf_machine_vars("captive_returning").GetValue() = 1
	If Err Then Glf_24 = False
End Function
Function Glf_25(args)
	On Error Resume Next
	    Glf_25 = GetPlayerState("shot_logan_qualify") = 2
	If Err Then Glf_25 = False
End Function
Function Glf_26(args)
	On Error Resume Next
	    Glf_26 = GetPlayerState("shot_logan_qualify") = 2
	If Err Then Glf_26 = False
End Function
Function Glf_27(args)
	On Error Resume Next
	    Glf_27 = GetPlayerState("shot_logan_qualify") = 2
	If Err Then Glf_27 = False
End Function
Function Glf_28(args)
	On Error Resume Next
	    Glf_28 = GetPlayerState("shot_logan_qualify") = 2
	If Err Then Glf_28 = False
End Function
Function Glf_29(args)
	On Error Resume Next
	    Glf_29 = GetPlayerState("shot_logan_qualify") = 2
	If Err Then Glf_29 = False
End Function
Function Glf_30(args)
	On Error Resume Next
	    Glf_30 = GetPlayerState("shot_logan_qualify") = 2
	If Err Then Glf_30 = False
End Function
Function Glf_31(args)
	On Error Resume Next
	    Glf_31 = GetPlayerState("shot_logan_qualify") = 2
	If Err Then Glf_31 = False
End Function
Function Glf_32(args)
	On Error Resume Next
	    Glf_32 = glf_machine_vars("captive_ball_captive").GetValue() = 0 and GetPlayerState("llmb_shoot_again_active") = 0
	If Err Then Glf_32 = False
End Function
Function Glf_33(args)
	On Error Resume Next
	    Glf_33 = glf_modes("base").GetValue("active") = False
	If Err Then Glf_33 = False
End Function
Function Glf_34(args)
	On Error Resume Next
	    Glf_34 = glf_machine_vars("captive_returning").GetValue() = 1 or glf_machine_vars("captive_ball_captive").GetValue() = 0
	If Err Then Glf_34 = False
End Function
Function Glf_35(args)
	Glf_35 = 12
End Function
Function Glf_36(args)
	Glf_36 = 1
End Function
Function Glf_37(args)
	On Error Resume Next
	    Glf_37 = glf_dispatch_current_kwargs("num") > 1
	If Err Then Glf_37 = False
End Function
Function Glf_38(args)
	On Error Resume Next
	    Glf_38 = glf_dispatch_current_kwargs("num") = 2
	If Err Then Glf_38 = False
End Function
Function Glf_39(args)
	On Error Resume Next
	    Glf_39 = glf_dispatch_current_kwargs("num") = 3
	If Err Then Glf_39 = False
End Function
Function Glf_40(args)
	On Error Resume Next
	    Glf_40 = glf_dispatch_current_kwargs("num") = 4
	If Err Then Glf_40 = False
End Function
Function Glf_41(args)
	Glf_41 = 10
End Function
Function Glf_42(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_42 = kwargs
	If Err Then Glf_42 = Null
End Function
Function Glf_43(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_43 = kwargs
	If Err Then Glf_43 = Null
End Function
Function Glf_44(args)
	On Error Resume Next
	    Glf_44 = glf_machine_vars("plunger_has_ball").GetValue() = 1
	If Err Then Glf_44 = False
End Function
Function Glf_45(args)
	On Error Resume Next
	    Glf_45 = glf_machine_vars("plunger_has_ball").GetValue() = 1
	If Err Then Glf_45 = False
End Function
Function Glf_46(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_46 = kwargs
	If Err Then Glf_46 = Null
End Function
Function Glf_47(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_47 = kwargs
	If Err Then Glf_47 = Null
End Function
Function Glf_48(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_48 = kwargs
	If Err Then Glf_48 = Null
End Function
Function Glf_49(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_49 = kwargs
	If Err Then Glf_49 = Null
End Function
Function Glf_50(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_50 = kwargs
	If Err Then Glf_50 = Null
End Function
Function Glf_51(args)
	On Error Resume Next
	    Glf_51 = GetPlayerState("ball_just_started") = 1
	If Err Then Glf_51 = False
End Function
Function Glf_52(args)
	On Error Resume Next
	    Glf_52 = glf_modes("fd_punch").GetValue("active")=False
	If Err Then Glf_52 = False
End Function
Function Glf_53(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_53 = kwargs
	If Err Then Glf_53 = Null
End Function
Function Glf_54(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_54 = kwargs
	If Err Then Glf_54 = Null
End Function
Function Glf_55(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_55 = kwargs
	If Err Then Glf_55 = Null
End Function
Function Glf_56(args)
	On Error Resume Next
	    Glf_56 = GetPlayerState("kirk_super_bumpers") = 0
	If Err Then Glf_56 = False
End Function
Function Glf_57(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_57 = kwargs
	If Err Then Glf_57 = Null
End Function
Function Glf_58(args)
	On Error Resume Next
	    Glf_58 = GetPlayerState("kirk_super_bumpers") = 1
	If Err Then Glf_58 = False
End Function
Function Glf_59(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_59 = kwargs
	If Err Then Glf_59 = Null
End Function
Function Glf_60(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_60 = kwargs
	If Err Then Glf_60 = Null
End Function
Function Glf_61(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_61 = kwargs
	If Err Then Glf_61 = Null
End Function
Function Glf_62(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_62 = kwargs
	If Err Then Glf_62 = Null
End Function
Function Glf_63(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_63 = kwargs
	If Err Then Glf_63 = Null
End Function
Function Glf_64(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_64 = kwargs
	If Err Then Glf_64 = Null
End Function
Function Glf_65(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_65 = kwargs
	If Err Then Glf_65 = Null
End Function
Function Glf_66(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_66 = kwargs
	If Err Then Glf_66 = Null
End Function
Function Glf_67(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_67 = kwargs
	If Err Then Glf_67 = Null
End Function
Function Glf_68(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_68 = kwargs
	If Err Then Glf_68 = Null
End Function
Function Glf_69(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_69 = kwargs
	If Err Then Glf_69 = Null
End Function
Function Glf_70(args)
	On Error Resume Next
	    Glf_70 = glf_modes("bonus").GetValue("active") = False and glf_modes("dance_marathon").GetValue("active") = False and glf_modes("town_meeting").GetValue("active") = False and glf_modes("dinner").GetValue("active") = False and glf_modes("fd_punch").GetValue("active") = False and glf_modes("kims_antiques").GetValue("active") = False and glf_modes("lbtb").GetValue("active") = False
	If Err Then Glf_70 = False
End Function
Function Glf_71(args)
	On Error Resume Next
	    Glf_71 = glf_modes("fd_punch").GetValue("active") = False and glf_modes("dinner").GetValue("active") = False
	If Err Then Glf_71 = False
End Function
Function Glf_72(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_72 = kwargs
	If Err Then Glf_72 = Null
End Function
Function Glf_73(args)
	Glf_73 = 2000
End Function
Function Glf_74(args)
	Glf_74 = 200
End Function
Function Glf_75(args)
	Glf_75 = 244.8
End Function
Function Glf_76(args)
	Glf_76 = 51.293333
End Function
Function Glf_77(args)
	Glf_77 = 36.506667
End Function
Function Glf_78(args)
	Glf_78 = 188.866667
End Function
Function Glf_79(args)
	Glf_79 = 53.04
End Function
Function Glf_80(args)
	Glf_80 = 234.826667
End Function
Function Glf_81(args)
	Glf_81 = 332.76
End Function
Function Glf_82(args)
	On Error Resume Next
	    Glf_82 = glf_modes("fd_punch").GetValue("active")=False and glf_modes("dinner").GetValue("active")=False
	If Err Then Glf_82 = False
End Function
Function Glf_83(args)
	On Error Resume Next
	    Glf_83 = glf_modes("fd_punch").GetValue("active")=False
	If Err Then Glf_83 = False
End Function
Function Glf_84(args)
	On Error Resume Next
	    Glf_84 = glf_modes("ll_multiball").GetValue("active")=False
	If Err Then Glf_84 = False
End Function
Function Glf_85(args)
	On Error Resume Next
	    Glf_85 = glf_modes("ll_multiball").GetValue("active")=False
	If Err Then Glf_85 = False
End Function
Function Glf_86(args)
	On Error Resume Next
	    Glf_86 = glf_modes("ll_multiball").GetValue("active")=False
	If Err Then Glf_86 = False
End Function
Function Glf_87(args)
	On Error Resume Next
	    Glf_87 = glf_modes("lbtb").GetValue("active")=False
	If Err Then Glf_87 = False
End Function
Function Glf_88(args)
	On Error Resume Next
	    Glf_88 = glf_modes("lbtb").GetValue("active")=False
	If Err Then Glf_88 = False
End Function
Function Glf_89(args)
	On Error Resume Next
	    Glf_89 = Glf_GameVariable("num_players") > 1 and GetPlayerState("number") = 1
	If Err Then Glf_89 = False
End Function
Function Glf_90(args)
	On Error Resume Next
	    Glf_90 = Glf_GameVariable("num_players") > 1 and GetPlayerState("number") = 2
	If Err Then Glf_90 = False
End Function
Function Glf_91(args)
	On Error Resume Next
	    Glf_91 = Glf_GameVariable("num_players") > 1 and GetPlayerState("number") = 3
	If Err Then Glf_91 = False
End Function
Function Glf_92(args)
	On Error Resume Next
	    Glf_92 = Glf_GameVariable("num_players") > 1 and GetPlayerState("number") = 4
	If Err Then Glf_92 = False
End Function
Function Glf_93(args)
	Glf_93 = 15000
End Function
Function Glf_94(args)
	Glf_94 = 5000
End Function
Function Glf_95(args)
	Glf_95 = 3000
End Function
Function Glf_96(args)
	On Error Resume Next
	    Glf_96 = glf_machine_vars("game_modes_enabled").GetValue() = 1
	If Err Then Glf_96 = False
End Function
Function Glf_97(args)
	On Error Resume Next
	    Glf_97 = GetPlayerState("hs_input_ready") = 1
	If Err Then Glf_97 = False
End Function
Function Glf_98(args)
	On Error Resume Next
	    Glf_98 = GetPlayerState("hs_input_ready") = 1
	If Err Then Glf_98 = False
End Function
Function Glf_99(args)
	On Error Resume Next
	    Glf_99 = GetPlayerState("hs_input_ready") = 1
	If Err Then Glf_99 = False
End Function
Function Glf_100(args)
	On Error Resume Next
	    Glf_100 = GetPlayerState("hs_input_ready") = 1
	If Err Then Glf_100 = False
End Function
Function Glf_101(args)
	On Error Resume Next
	    Glf_101 = glf_machine_vars("high_score_initials_chars").GetValue() = 3
	If Err Then Glf_101 = False
End Function
Function Glf_102(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text",  glf_machine_vars("high_score_initials").GetValue()
	Set Glf_102 = kwargs
	If Err Then Glf_102 = Null
End Function
Function Glf_103(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text",  glf_machine_vars("high_score_initials").GetValue()
	Set Glf_103 = kwargs
	If Err Then Glf_103 = Null
End Function
Function Glf_104(args)
	On Error Resume Next
	    Glf_104 = glf_machine_vars("high_score_music_started").GetValue() = 0
	If Err Then Glf_104 = False
End Function
Function Glf_105(args)
	On Error Resume Next
	    Glf_105 = glf_machine_vars("high_score_initials_chars").GetValue() < 3
	If Err Then Glf_105 = False
End Function
Function Glf_106(args)
	Glf_106 = GetPlayerStateForPlayer(0, "score")
End Function
Function Glf_107(args)
	On Error Resume Next
	    Glf_107 = GetPlayerState("hs_input_ready") = 1
	If Err Then Glf_107 = False
End Function
Function Glf_108(args)
	On Error Resume Next
	    Glf_108 = GetPlayerState("hs_input_ready") = 1
	If Err Then Glf_108 = False
End Function
Function Glf_109(args)
	On Error Resume Next
	    Glf_109 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 0
	If Err Then Glf_109 = False
End Function
Function Glf_110(args)
	Glf_110 = glf_machine_vars("high_score_initials").GetValue() & "A"
End Function
Function Glf_111(args)
	On Error Resume Next
	    Glf_111 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 1
	If Err Then Glf_111 = False
End Function
Function Glf_112(args)
	Glf_112 = glf_machine_vars("high_score_initials").GetValue() & "B"
End Function
Function Glf_113(args)
	On Error Resume Next
	    Glf_113 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 2
	If Err Then Glf_113 = False
End Function
Function Glf_114(args)
	Glf_114 = glf_machine_vars("high_score_initials").GetValue() & "C"
End Function
Function Glf_115(args)
	On Error Resume Next
	    Glf_115 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 3
	If Err Then Glf_115 = False
End Function
Function Glf_116(args)
	Glf_116 = glf_machine_vars("high_score_initials").GetValue() & "D"
End Function
Function Glf_117(args)
	On Error Resume Next
	    Glf_117 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 4
	If Err Then Glf_117 = False
End Function
Function Glf_118(args)
	Glf_118 = glf_machine_vars("high_score_initials").GetValue() & "E"
End Function
Function Glf_119(args)
	On Error Resume Next
	    Glf_119 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 5
	If Err Then Glf_119 = False
End Function
Function Glf_120(args)
	Glf_120 = glf_machine_vars("high_score_initials").GetValue() & "F"
End Function
Function Glf_121(args)
	On Error Resume Next
	    Glf_121 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 6
	If Err Then Glf_121 = False
End Function
Function Glf_122(args)
	Glf_122 = glf_machine_vars("high_score_initials").GetValue() & "G"
End Function
Function Glf_123(args)
	On Error Resume Next
	    Glf_123 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 7
	If Err Then Glf_123 = False
End Function
Function Glf_124(args)
	Glf_124 = glf_machine_vars("high_score_initials").GetValue() & "H"
End Function
Function Glf_125(args)
	On Error Resume Next
	    Glf_125 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 8
	If Err Then Glf_125 = False
End Function
Function Glf_126(args)
	Glf_126 = glf_machine_vars("high_score_initials").GetValue() & "I"
End Function
Function Glf_127(args)
	On Error Resume Next
	    Glf_127 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 9
	If Err Then Glf_127 = False
End Function
Function Glf_128(args)
	Glf_128 = glf_machine_vars("high_score_initials").GetValue() & "J"
End Function
Function Glf_129(args)
	On Error Resume Next
	    Glf_129 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 10
	If Err Then Glf_129 = False
End Function
Function Glf_130(args)
	Glf_130 = glf_machine_vars("high_score_initials").GetValue() & "K"
End Function
Function Glf_131(args)
	On Error Resume Next
	    Glf_131 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 11
	If Err Then Glf_131 = False
End Function
Function Glf_132(args)
	Glf_132 = glf_machine_vars("high_score_initials").GetValue() & "L"
End Function
Function Glf_133(args)
	On Error Resume Next
	    Glf_133 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 12
	If Err Then Glf_133 = False
End Function
Function Glf_134(args)
	Glf_134 = glf_machine_vars("high_score_initials").GetValue() & "M"
End Function
Function Glf_135(args)
	On Error Resume Next
	    Glf_135 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 13
	If Err Then Glf_135 = False
End Function
Function Glf_136(args)
	Glf_136 = glf_machine_vars("high_score_initials").GetValue() & "N"
End Function
Function Glf_137(args)
	On Error Resume Next
	    Glf_137 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 14
	If Err Then Glf_137 = False
End Function
Function Glf_138(args)
	Glf_138 = glf_machine_vars("high_score_initials").GetValue() & "O"
End Function
Function Glf_139(args)
	On Error Resume Next
	    Glf_139 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 15
	If Err Then Glf_139 = False
End Function
Function Glf_140(args)
	Glf_140 = glf_machine_vars("high_score_initials").GetValue() & "P"
End Function
Function Glf_141(args)
	On Error Resume Next
	    Glf_141 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 16
	If Err Then Glf_141 = False
End Function
Function Glf_142(args)
	Glf_142 = glf_machine_vars("high_score_initials").GetValue() & "Q"
End Function
Function Glf_143(args)
	On Error Resume Next
	    Glf_143 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 17
	If Err Then Glf_143 = False
End Function
Function Glf_144(args)
	Glf_144 = glf_machine_vars("high_score_initials").GetValue() & "R"
End Function
Function Glf_145(args)
	On Error Resume Next
	    Glf_145 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 18
	If Err Then Glf_145 = False
End Function
Function Glf_146(args)
	Glf_146 = glf_machine_vars("high_score_initials").GetValue() & "S"
End Function
Function Glf_147(args)
	On Error Resume Next
	    Glf_147 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 19
	If Err Then Glf_147 = False
End Function
Function Glf_148(args)
	Glf_148 = glf_machine_vars("high_score_initials").GetValue() & "T"
End Function
Function Glf_149(args)
	On Error Resume Next
	    Glf_149 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 20
	If Err Then Glf_149 = False
End Function
Function Glf_150(args)
	Glf_150 = glf_machine_vars("high_score_initials").GetValue() & "U"
End Function
Function Glf_151(args)
	On Error Resume Next
	    Glf_151 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 21
	If Err Then Glf_151 = False
End Function
Function Glf_152(args)
	Glf_152 = glf_machine_vars("high_score_initials").GetValue() & "V"
End Function
Function Glf_153(args)
	On Error Resume Next
	    Glf_153 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 22
	If Err Then Glf_153 = False
End Function
Function Glf_154(args)
	Glf_154 = glf_machine_vars("high_score_initials").GetValue() & "W"
End Function
Function Glf_155(args)
	On Error Resume Next
	    Glf_155 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 23
	If Err Then Glf_155 = False
End Function
Function Glf_156(args)
	Glf_156 = glf_machine_vars("high_score_initials").GetValue() & "X"
End Function
Function Glf_157(args)
	On Error Resume Next
	    Glf_157 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 24
	If Err Then Glf_157 = False
End Function
Function Glf_158(args)
	Glf_158 = glf_machine_vars("high_score_initials").GetValue() & "Y"
End Function
Function Glf_159(args)
	On Error Resume Next
	    Glf_159 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 25
	If Err Then Glf_159 = False
End Function
Function Glf_160(args)
	Glf_160 = glf_machine_vars("high_score_initials").GetValue() & "Z"
End Function
Function Glf_161(args)
	On Error Resume Next
	    Glf_161 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 26
	If Err Then Glf_161 = False
End Function
Function Glf_162(args)
	Glf_162 = glf_machine_vars("high_score_initials").GetValue() & "0"
End Function
Function Glf_163(args)
	On Error Resume Next
	    Glf_163 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 27
	If Err Then Glf_163 = False
End Function
Function Glf_164(args)
	Glf_164 = glf_machine_vars("high_score_initials").GetValue() & "1"
End Function
Function Glf_165(args)
	On Error Resume Next
	    Glf_165 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 28
	If Err Then Glf_165 = False
End Function
Function Glf_166(args)
	Glf_166 = glf_machine_vars("high_score_initials").GetValue() & "2"
End Function
Function Glf_167(args)
	On Error Resume Next
	    Glf_167 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 29
	If Err Then Glf_167 = False
End Function
Function Glf_168(args)
	Glf_168 = glf_machine_vars("high_score_initials").GetValue() & "3"
End Function
Function Glf_169(args)
	On Error Resume Next
	    Glf_169 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 30
	If Err Then Glf_169 = False
End Function
Function Glf_170(args)
	Glf_170 = glf_machine_vars("high_score_initials").GetValue() & "4"
End Function
Function Glf_171(args)
	On Error Resume Next
	    Glf_171 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 31
	If Err Then Glf_171 = False
End Function
Function Glf_172(args)
	Glf_172 = glf_machine_vars("high_score_initials").GetValue() & "5"
End Function
Function Glf_173(args)
	On Error Resume Next
	    Glf_173 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 32
	If Err Then Glf_173 = False
End Function
Function Glf_174(args)
	Glf_174 = glf_machine_vars("high_score_initials").GetValue() & "6"
End Function
Function Glf_175(args)
	On Error Resume Next
	    Glf_175 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 33
	If Err Then Glf_175 = False
End Function
Function Glf_176(args)
	Glf_176 = glf_machine_vars("high_score_initials").GetValue() & "7"
End Function
Function Glf_177(args)
	On Error Resume Next
	    Glf_177 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 34
	If Err Then Glf_177 = False
End Function
Function Glf_178(args)
	Glf_178 = glf_machine_vars("high_score_initials").GetValue() & "8"
End Function
Function Glf_179(args)
	On Error Resume Next
	    Glf_179 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 35
	If Err Then Glf_179 = False
End Function
Function Glf_180(args)
	Glf_180 = glf_machine_vars("high_score_initials").GetValue() & "9"
End Function
Function Glf_181(args)
	On Error Resume Next
	    Glf_181 = (((glf_machine_vars("high_score_initials_index").GetValue() Mod 37) + 37) Mod 37) = 36
	If Err Then Glf_181 = False
End Function
Function Glf_182(args)
	Glf_182 = glf_machine_vars("high_score_initials").GetValue() & "_"
End Function
Function Glf_183(args)
	Glf_183 = ""
End Function
Function Glf_184(args)
	Glf_184 = glf_dispatch_current_kwargs("player_num")
End Function
Function Glf_185(args)
	Glf_185 = 60
End Function
Function Glf_186(args)
	Glf_186 = 5
End Function
Function Glf_187(args)
	Glf_187 = GetPlayerState("bonus_x") * 1000
End Function
Function Glf_188(args)
	Glf_188 = 7500
End Function
Function Glf_189(args)
	Glf_189 = 1000
End Function
Function Glf_190(args)
	On Error Resume Next
	    Glf_190 = glf_dispatch_current_kwargs("entry") = "switches"
	If Err Then Glf_190 = False
End Function
Function Glf_191(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "BONUS " & GetPlayerState("bonus_x") & "x"
	kwargs.Add "score", GetPlayerState("bonus_x") * BonusMultiplierFactor * GetPlayerState("total_switches_hit")
	Set Glf_191 = kwargs
	If Err Then Glf_191 = Null
End Function
Function Glf_192(args)
	On Error Resume Next
	    Glf_192 = glf_dispatch_current_kwargs("entry") = "coffee"
	If Err Then Glf_192 = False
End Function
Function Glf_193(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "COFFEE COFFEE COFFEE"
	kwargs.Add "score", GetPlayerState("bumper_count") & " CUPS x " & BonusBumperFactor
	Set Glf_193 = kwargs
	If Err Then Glf_193 = Null
End Function
Function Glf_194(args)
	On Error Resume Next
	    Glf_194 = glf_dispatch_current_kwargs("entry") = "diners"
	If Err Then Glf_194 = False
End Function
Function Glf_195(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "LUKE'S DINER"
	kwargs.Add "score", GetPlayerState("diner_count") & " MEALS x " & BonusDinerFactor
	Set Glf_195 = kwargs
	If Err Then Glf_195 = Null
End Function
Function Glf_196(args)
	On Error Resume Next
	    Glf_196 = glf_dispatch_current_kwargs("entry") = "grandparents"
	If Err Then Glf_196 = False
End Function
Function Glf_197(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "GRANDPARENTS"
	kwargs.Add "score", GetPlayerState("grandparents_count") & " VISITS x " & BonusGrandparentsFactor
	Set Glf_197 = kwargs
	If Err Then Glf_197 = Null
End Function
Function Glf_198(args)
	On Error Resume Next
	    Glf_198 = glf_dispatch_current_kwargs("entry") = "talking"
	If Err Then Glf_198 = False
End Function
Function Glf_199(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "FAST TALKING"
	kwargs.Add "score", GetPlayerState("spinner_count") & " QUIPS x " & BonusSpinnerFactor
	Set Glf_199 = kwargs
	If Err Then Glf_199 = Null
End Function
Function Glf_200(args)
	On Error Resume Next
	    Glf_200 = glf_dispatch_current_kwargs("entry") = "held"
	If Err Then Glf_200 = False
End Function
Function Glf_201(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "BONUS HELD"
	kwargs.Add "score", GetPlayerState("bonus_x") * BonusMultiplierFactor * GetPlayerState("bonus_held_total")
	Set Glf_201 = kwargs
	If Err Then Glf_201 = Null
End Function
Function Glf_202(args)
	On Error Resume Next
	    Glf_202 = glf_dispatch_current_kwargs("entry") = "dm"
	If Err Then Glf_202 = False
End Function
Function Glf_203(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "DANCE MARATHON"
	kwargs.Add "score", GetPlayerState("mode_dance_marathon_score")
	Set Glf_203 = kwargs
	If Err Then Glf_203 = Null
End Function
Function Glf_204(args)
	On Error Resume Next
	    Glf_204 = glf_dispatch_current_kwargs("entry") = "tm"
	If Err Then Glf_204 = False
End Function
Function Glf_205(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "TOWN MEETING"
	kwargs.Add "score", GetPlayerState("mode_town_meeting_score")
	Set Glf_205 = kwargs
	If Err Then Glf_205 = Null
End Function
Function Glf_206(args)
	On Error Resume Next
	    Glf_206 = glf_dispatch_current_kwargs("entry") = "lbtb"
	If Err Then Glf_206 = False
End Function
Function Glf_207(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "LUKE BREAKS THE BELLS"
	kwargs.Add "score", GetPlayerState("mode_lbtb_score")
	Set Glf_207 = kwargs
	If Err Then Glf_207 = Null
End Function
Function Glf_208(args)
	On Error Resume Next
	    Glf_208 = glf_dispatch_current_kwargs("entry") = "kims_antiques"
	If Err Then Glf_208 = False
End Function
Function Glf_209(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "KIM'S ANTIQUES"
	kwargs.Add "score", GetPlayerState("mode_kims_antiques_score")
	Set Glf_209 = kwargs
	If Err Then Glf_209 = Null
End Function
Function Glf_210(args)
	On Error Resume Next
	    Glf_210 = glf_dispatch_current_kwargs("entry") = "dinner"
	If Err Then Glf_210 = False
End Function
Function Glf_211(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "FRIDAY NIGHT DINNER"
	kwargs.Add "score", GetPlayerState("mode_dinner_score")
	Set Glf_211 = kwargs
	If Err Then Glf_211 = Null
End Function
Function Glf_212(args)
	On Error Resume Next
	    Glf_212 = glf_dispatch_current_kwargs("entry") = "fd_punch"
	If Err Then Glf_212 = False
End Function
Function Glf_213(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "FOUNDER'S DAY PUNCH"
	kwargs.Add "score", GetPlayerState("mode_fd_punch_score")
	Set Glf_213 = kwargs
	If Err Then Glf_213 = Null
End Function
Function Glf_214(args)
	On Error Resume Next
	    Glf_214 = glf_dispatch_current_kwargs("entry") = "total" And GetPlayerState("bonus_skip") = 0
	If Err Then Glf_214 = False
End Function
Function Glf_215(args)
	On Error Resume Next
	    Glf_215 = glf_dispatch_current_kwargs("entry") = "total" And GetPlayerState("bonus_skip") = 1
	If Err Then Glf_215 = False
End Function
Function Glf_216(args)
	On Error Resume Next
	    Glf_216 = GetPlayerState("mode_llmb_score") > 0 And GetPlayerState("bonus_skip") = 0
	If Err Then Glf_216 = False
End Function
Function Glf_217(args)
	On Error Resume Next
	    Glf_217 = GetPlayerState("mode_llmb_score") = 0 And GetPlayerState("bonus_skip") = 0
	If Err Then Glf_217 = False
End Function
Function Glf_218(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "LOCK-AWAY LOGAN"
	kwargs.Add "score", GetPlayerState("mode_llmb_score")
	Set Glf_218 = kwargs
	If Err Then Glf_218 = Null
End Function
Function Glf_219(args)
	On Error Resume Next
	    Glf_219 = GetPlayerState("mode_jdmb_score") > 0 And GetPlayerState("bonus_skip") = 0
	If Err Then Glf_219 = False
End Function
Function Glf_220(args)
	On Error Resume Next
	    Glf_220 = GetPlayerState("mode_jdmb_score") = 0 And GetPlayerState("bonus_skip") = 0
	If Err Then Glf_220 = False
End Function
Function Glf_221(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "JESS & DEAN" & Chr(58) & " TO THE DEATH"
	kwargs.Add "score", GetPlayerState("mode_jdmb_score")
	Set Glf_221 = kwargs
	If Err Then Glf_221 = Null
End Function
Function Glf_222(args)
	On Error Resume Next
	    Glf_222 = GetPlayerState("bonus_total") > 0 And GetPlayerState("bonus_skip") = 0
	If Err Then Glf_222 = False
End Function
Function Glf_223(args)
	On Error Resume Next
	    Glf_223 = GetPlayerState("bonus_total") = 0 And GetPlayerState("bonus_skip") = 0
	If Err Then Glf_223 = False
End Function
Function Glf_224(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "TOTAL BONUS"
	kwargs.Add "score", GetPlayerState("bonus_total")
	Set Glf_224 = kwargs
	If Err Then Glf_224 = Null
End Function
Function Glf_225(args)
	On Error Resume Next
	    Glf_225 = GetPlayerState("bonus_counted") = 1
	If Err Then Glf_225 = False
End Function
Function Glf_226(args)
	On Error Resume Next
	    Glf_226 = glf_dispatch_current_kwargs("entry") = "total"
	If Err Then Glf_226 = False
End Function
Function Glf_227(args)
	Glf_227 = glf_dispatch_current_kwargs("score")
End Function
Function Glf_228(args)
	On Error Resume Next
	    Glf_228 = GetPlayerState("sookie_bonus_held") = 0
	If Err Then Glf_228 = False
End Function
Function Glf_229(args)
	On Error Resume Next
	    Glf_229 = GetPlayerState("sookie_bonus_held") = 1
	If Err Then Glf_229 = False
End Function
Function Glf_230(args)
	Glf_230 = GetPlayerState("total_switches_hit")
End Function
Function Glf_231(args)
	On Error Resume Next
	    Glf_231 = glf_machine_vars("game_modes_enabled").GetValue() = 1
	If Err Then Glf_231 = False
End Function
Function Glf_232(args)
	On Error Resume Next
	    Glf_232 = GetPlayerState("is_lock_qualified") = 0
	If Err Then Glf_232 = False
End Function
Function Glf_233(args)
	On Error Resume Next
	    Glf_233 = GetPlayerState("is_lock_qualified") = 1
	If Err Then Glf_233 = False
End Function
Function Glf_234(args)
	On Error Resume Next
	    Glf_234 = GetPlayerState("multiball_lock_locked_balls") = 2
	If Err Then Glf_234 = False
End Function
Function Glf_235(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_235 = kwargs
	If Err Then Glf_235 = Null
End Function
Function Glf_236(args)
	On Error Resume Next
	    Glf_236 = glf_dispatch_current_kwargs("total_balls_locked") = 1
	If Err Then Glf_236 = False
End Function
Function Glf_237(args)
	On Error Resume Next
	    Glf_237 = glf_dispatch_current_kwargs("total_balls_locked") = 2
	If Err Then Glf_237 = False
End Function
Function Glf_238(args)
	On Error Resume Next
	    Glf_238 = GetPlayerState("shot_bonus_lane_7") = 0
	If Err Then Glf_238 = False
End Function
Function Glf_239(args)
	On Error Resume Next
	    Glf_239 = GetPlayerState("shot_bonus_lane_7") = 1
	If Err Then Glf_239 = False
End Function
Function Glf_240(args)
	On Error Resume Next
	    Glf_240 = GetPlayerState("shot_bonus_lane_8") = 0
	If Err Then Glf_240 = False
End Function
Function Glf_241(args)
	On Error Resume Next
	    Glf_241 = GetPlayerState("shot_bonus_lane_8") = 1
	If Err Then Glf_241 = False
End Function
Function Glf_242(args)
	On Error Resume Next
	    Glf_242 = GetPlayerState("shot_bonus_lane_9") = 0
	If Err Then Glf_242 = False
End Function
Function Glf_243(args)
	On Error Resume Next
	    Glf_243 = GetPlayerState("shot_bonus_lane_9") = 1
	If Err Then Glf_243 = False
End Function
Function Glf_244(args)
	On Error Resume Next
	    Glf_244 = glf_machine_vars("game_modes_enabled").GetValue() = 1
	If Err Then Glf_244 = False
End Function
Function Glf_245(args)
	On Error Resume Next
	    Glf_245 = glf_machine_vars("captive_ball_captive").GetValue() = 1
	If Err Then Glf_245 = False
End Function
Function Glf_246(args)
	On Error Resume Next
	    Glf_246 = glf_machine_vars("captive_ball_captive").GetValue() = 0
	If Err Then Glf_246 = False
End Function
Function Glf_247(args)
	On Error Resume Next
	    Glf_247 = GetPlayerState("shot_logan_qualify") = 2
	If Err Then Glf_247 = False
End Function
Function Glf_248(args)
	On Error Resume Next
	    Glf_248 = GetPlayerState("shot_logan_qualify") = 3 and glf_ball_holds("captive_ramp_kicker_hold").GetValue("balls_held") = 0
	If Err Then Glf_248 = False
End Function
Function Glf_249(args)
	On Error Resume Next
	    Glf_249 = glf_ball_holds("captive_ramp_kicker_hold").GetValue("balls_held") = 1 and GetPlayerState("ball_just_started") = 0
	If Err Then Glf_249 = False
End Function
Function Glf_250(args)
	On Error Resume Next
	    Glf_250 = glf_ball_holds("captive_ramp_kicker_hold").GetValue("balls_held") = 1
	If Err Then Glf_250 = False
End Function
Function Glf_251(args)
	On Error Resume Next
	    Glf_251 = glf_machine_vars("captive_ball_captive").GetValue() = 1
	If Err Then Glf_251 = False
End Function
Function Glf_252(args)
	On Error Resume Next
	    Glf_252 = GetPlayerState("logan_cooldown_active") = 0 and GetPlayerState("ball_just_started") = 0 and glf_machine_vars("captive_ball_captive").GetValue() = 1 and glf_machine_vars("captive_returning").GetValue() = 0
	If Err Then Glf_252 = False
End Function
Function Glf_253(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_253 = kwargs
	If Err Then Glf_253 = Null
End Function
Function Glf_254(args)
	On Error Resume Next
	    Glf_254 = GetPlayerState("shot_logan_qualify") < 2
	If Err Then Glf_254 = False
End Function
Function Glf_255(args)
	On Error Resume Next
	    Glf_255 = GetPlayerState("shot_logan_qualify") = 0
	If Err Then Glf_255 = False
End Function
Function Glf_256(args)
	On Error Resume Next
	    Glf_256 = GetPlayerState("shot_logan_qualify") = 1
	If Err Then Glf_256 = False
End Function
Function Glf_257(args)
	Glf_257 = 2
End Function
Function Glf_258(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 1
	Set Glf_258 = kwargs
	If Err Then Glf_258 = Null
End Function
Function Glf_259(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 2
	Set Glf_259 = kwargs
	If Err Then Glf_259 = Null
End Function
Function Glf_260(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 3
	Set Glf_260 = kwargs
	If Err Then Glf_260 = Null
End Function
Function Glf_261(args)
	On Error Resume Next
	    Glf_261 = glf_dispatch_current_kwargs("light") = 3
	If Err Then Glf_261 = False
End Function
Function Glf_262(args)
	On Error Resume Next
	    Glf_262 = GetPlayerState("sookie_reward_ready") = 1
	If Err Then Glf_262 = False
End Function
Function Glf_263(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 1
	Set Glf_263 = kwargs
	If Err Then Glf_263 = Null
End Function
Function Glf_264(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 2
	Set Glf_264 = kwargs
	If Err Then Glf_264 = Null
End Function
Function Glf_265(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 3
	Set Glf_265 = kwargs
	If Err Then Glf_265 = Null
End Function
Function Glf_266(args)
	On Error Resume Next
	    Glf_266 = glf_dispatch_current_kwargs("light") = 3
	If Err Then Glf_266 = False
End Function
Function Glf_267(args)
	On Error Resume Next
	    Glf_267 = GetPlayerState("kirk_reward_ready") = 1 and GetPlayerState("sookie_reward_ready") = 0
	If Err Then Glf_267 = False
End Function
Function Glf_268(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 1
	Set Glf_268 = kwargs
	If Err Then Glf_268 = Null
End Function
Function Glf_269(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 2
	Set Glf_269 = kwargs
	If Err Then Glf_269 = Null
End Function
Function Glf_270(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 3
	Set Glf_270 = kwargs
	If Err Then Glf_270 = Null
End Function
Function Glf_271(args)
	On Error Resume Next
	    Glf_271 = glf_dispatch_current_kwargs("light") = 3
	If Err Then Glf_271 = False
End Function
Function Glf_272(args)
	On Error Resume Next
	    Glf_272 = GetPlayerState("lane_reward_ready") = 1 and GetPlayerState("sookie_reward_ready") = 0 and GetPlayerState("kirk_reward_ready") = 0
	If Err Then Glf_272 = False
End Function
Function Glf_273(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 1
	Set Glf_273 = kwargs
	If Err Then Glf_273 = Null
End Function
Function Glf_274(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 2
	Set Glf_274 = kwargs
	If Err Then Glf_274 = Null
End Function
Function Glf_275(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 3
	Set Glf_275 = kwargs
	If Err Then Glf_275 = Null
End Function
Function Glf_276(args)
	On Error Resume Next
	    Glf_276 = glf_dispatch_current_kwargs("light") = 3
	If Err Then Glf_276 = False
End Function
Function Glf_277(args)
	On Error Resume Next
	    Glf_277 = GetPlayerState("paris_reward_ready") = 1 and GetPlayerState("sookie_reward_ready") = 0 and GetPlayerState("kirk_reward_ready") = 0 and GetPlayerState("lane_reward_ready") = 0
	If Err Then Glf_277 = False
End Function
Function Glf_278(args)
	On Error Resume Next
	    Glf_278 = glf_modes("kims_antiques").GetValue("active") = False
	If Err Then Glf_278 = False
End Function
Function Glf_279(args)
	On Error Resume Next
	    Glf_279 = glf_dispatch_current_kwargs("light") < 3
	If Err Then Glf_279 = False
End Function
Function Glf_280(args)
	On Error Resume Next
	    Glf_280 = glf_dispatch_current_kwargs("light") < 3
	If Err Then Glf_280 = False
End Function
Function Glf_281(args)
	On Error Resume Next
	    Glf_281 = glf_dispatch_current_kwargs("light") < 3
	If Err Then Glf_281 = False
End Function
Function Glf_282(args)
	On Error Resume Next
	    Glf_282 = glf_dispatch_current_kwargs("light") < 3
	If Err Then Glf_282 = False
End Function
Function Glf_283(args)
	On Error Resume Next
	    Glf_283 = GetPlayerState("sookie_reward_ready") = 0 and GetPlayerState("kirk_reward_ready") = 0 and GetPlayerState("lane_reward_ready") = 0 and GetPlayerState("paris_reward_ready") = 0
	If Err Then Glf_283 = False
End Function
Function Glf_284(args)
	On Error Resume Next
	    Glf_284 = GetPlayerState("sookie_reward_ready") = 1
	If Err Then Glf_284 = False
End Function
Function Glf_285(args)
	On Error Resume Next
	    Glf_285 = GetPlayerState("kirk_reward_ready") = 1 and GetPlayerState("sookie_reward_ready") = 0
	If Err Then Glf_285 = False
End Function
Function Glf_286(args)
	On Error Resume Next
	    Glf_286 = GetPlayerState("lane_reward_ready") = 1 and GetPlayerState("sookie_reward_ready") = 0 and GetPlayerState("kirk_reward_ready") = 0
	If Err Then Glf_286 = False
End Function
Function Glf_287(args)
	On Error Resume Next
	    Glf_287 = GetPlayerState("paris_reward_ready") = 1 and GetPlayerState("sookie_reward_ready") = 0 and GetPlayerState("kirk_reward_ready") = 0 and GetPlayerState("lane_reward_ready") = 0
	If Err Then Glf_287 = False
End Function
Function Glf_288(args)
	On Error Resume Next
	    Glf_288 = glf_dispatch_current_kwargs("light") = 1
	If Err Then Glf_288 = False
End Function
Function Glf_289(args)
	On Error Resume Next
	    Glf_289 = glf_dispatch_current_kwargs("light") = 2
	If Err Then Glf_289 = False
End Function
Function Glf_290(args)
	Glf_290 = 50
End Function
Function Glf_291(args)
	On Error Resume Next
	    Glf_291 = glf_dispatch_current_kwargs("light") = 1
	If Err Then Glf_291 = False
End Function
Function Glf_292(args)
	On Error Resume Next
	    Glf_292 = glf_dispatch_current_kwargs("light") = 2
	If Err Then Glf_292 = False
End Function
Function Glf_293(args)
	On Error Resume Next
	    Glf_293 = glf_dispatch_current_kwargs("light") = 1
	If Err Then Glf_293 = False
End Function
Function Glf_294(args)
	On Error Resume Next
	    Glf_294 = glf_dispatch_current_kwargs("light") = 2
	If Err Then Glf_294 = False
End Function
Function Glf_295(args)
	On Error Resume Next
	    Glf_295 = glf_dispatch_current_kwargs("light") = 1
	If Err Then Glf_295 = False
End Function
Function Glf_296(args)
	On Error Resume Next
	    Glf_296 = glf_dispatch_current_kwargs("light") = 2
	If Err Then Glf_296 = False
End Function
Function Glf_297(args)
	On Error Resume Next
	    Glf_297 = glf_machine_vars("game_modes_enabled").GetValue() = 1
	If Err Then Glf_297 = False
End Function
Function Glf_298(args)
	On Error Resume Next
	    Glf_298 = GetPlayerState("ball_just_started") = 1
	If Err Then Glf_298 = False
End Function
Function Glf_299(args)
	On Error Resume Next
	    Glf_299 = GetPlayerState("ball_just_started") = 0
	If Err Then Glf_299 = False
End Function
Function Glf_300(args)
	On Error Resume Next
	    Glf_300 = GetPlayerState("ss1_started") = 1
	If Err Then Glf_300 = False
End Function
Function Glf_301(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 750000
	Set Glf_301 = kwargs
	If Err Then Glf_301 = Null
End Function
Function Glf_302(args)
	On Error Resume Next
	    Glf_302 = GetPlayerState("ss1_started") = 0
	If Err Then Glf_302 = False
End Function
Function Glf_303(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 200000
	Set Glf_303 = kwargs
	If Err Then Glf_303 = Null
End Function
Function Glf_304(args)
	On Error Resume Next
	    Glf_304 = GetPlayerState("shot_ss_bonus_lane_7") = 1
	If Err Then Glf_304 = False
End Function
Function Glf_305(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 400000
	Set Glf_305 = kwargs
	If Err Then Glf_305 = Null
End Function
Function Glf_306(args)
	On Error Resume Next
	    Glf_306 = GetPlayerState("shot_ss_bonus_lane_8") = 1
	If Err Then Glf_306 = False
End Function
Function Glf_307(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 400000
	Set Glf_307 = kwargs
	If Err Then Glf_307 = Null
End Function
Function Glf_308(args)
	On Error Resume Next
	    Glf_308 = GetPlayerState("shot_ss_bonus_lane_9") = 1
	If Err Then Glf_308 = False
End Function
Function Glf_309(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 400000
	Set Glf_309 = kwargs
	If Err Then Glf_309 = Null
End Function
Function Glf_310(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_310 = kwargs
	If Err Then Glf_310 = Null
End Function
Function Glf_311(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_311 = kwargs
	If Err Then Glf_311 = Null
End Function
Function Glf_312(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_312 = kwargs
	If Err Then Glf_312 = Null
End Function
Function Glf_313(args)
	On Error Resume Next
	    Glf_313 = GetPlayerState("shot_bonus_lane_7") = 0
	If Err Then Glf_313 = False
End Function
Function Glf_314(args)
	On Error Resume Next
	    Glf_314 = GetPlayerState("shot_bonus_lane_8") = 0
	If Err Then Glf_314 = False
End Function
Function Glf_315(args)
	On Error Resume Next
	    Glf_315 = GetPlayerState("shot_bonus_lane_9") = 0
	If Err Then Glf_315 = False
End Function
Function Glf_316(args)
	On Error Resume Next
	    Glf_316 = glf_modes("bonus").GetValue("active") = False and GetPlayerState("shot_logan_light") = 0 and glf_modes("jd_multiball").GetValue("active") = False
	If Err Then Glf_316 = False
End Function
Function Glf_317(args)
	On Error Resume Next
	    Glf_317 = GetPlayerState("shot_logan_light") = 1
	If Err Then Glf_317 = False
End Function
Function Glf_318(args)
	On Error Resume Next
	    Glf_318 = GetPlayerState("shot_dance_marathon_minigame") <> 1 and GetPlayerState("shot_town_meeting_minigame") <> 1 and GetPlayerState("shot_dinner_minigame") <> 1 and GetPlayerState("shot_kims_antiques_minigame") <> 1 and GetPlayerState("shot_lbtb_minigame") <> 1 and GetPlayerState("shot_fd_punch_minigame") <> 1 and GetPlayerState("shot_logan_light") <> 1
	If Err Then Glf_318 = False
End Function
Function Glf_319(args)
	On Error Resume Next
	    Glf_319 = GetPlayerState("shot_dance_marathon_minigame") = 1 and GetPlayerState("shot_logan_light") = 0 and glf_modes("ll_multiball").GetValue("active") = False and glf_modes("jd_multiball").GetValue("active") = False
	If Err Then Glf_319 = False
End Function
Function Glf_320(args)
	On Error Resume Next
	    Glf_320 = GetPlayerState("shot_dance_marathon_minigame") = 1
	If Err Then Glf_320 = False
End Function
Function Glf_321(args)
	On Error Resume Next
	    Glf_321 = GetPlayerState("shot_town_meeting_minigame") = 1 and GetPlayerState("shot_logan_light") = 0 and glf_modes("ll_multiball").GetValue("active") = False and glf_modes("jd_multiball").GetValue("active") = False
	If Err Then Glf_321 = False
End Function
Function Glf_322(args)
	On Error Resume Next
	    Glf_322 = GetPlayerState("shot_town_meeting_minigame") = 1
	If Err Then Glf_322 = False
End Function
Function Glf_323(args)
	On Error Resume Next
	    Glf_323 = GetPlayerState("shot_dinner_minigame") = 1 and GetPlayerState("shot_logan_light") = 0 and glf_modes("ll_multiball").GetValue("active") = False and glf_modes("jd_multiball").GetValue("active") = False
	If Err Then Glf_323 = False
End Function
Function Glf_324(args)
	On Error Resume Next
	    Glf_324 = GetPlayerState("shot_dinner_minigame") = 1
	If Err Then Glf_324 = False
End Function
Function Glf_325(args)
	On Error Resume Next
	    Glf_325 = GetPlayerState("shot_kims_antiques_minigame") = 1 and GetPlayerState("shot_logan_light") = 0 and glf_modes("ll_multiball").GetValue("active") = False and glf_modes("jd_multiball").GetValue("active") = False
	If Err Then Glf_325 = False
End Function
Function Glf_326(args)
	On Error Resume Next
	    Glf_326 = GetPlayerState("shot_kims_antiques_minigame") = 1
	If Err Then Glf_326 = False
End Function
Function Glf_327(args)
	On Error Resume Next
	    Glf_327 = GetPlayerState("shot_lbtb_minigame") = 1 and GetPlayerState("shot_logan_light") = 0 and glf_modes("ll_multiball").GetValue("active") = False and glf_modes("jd_multiball").GetValue("active") = False
	If Err Then Glf_327 = False
End Function
Function Glf_328(args)
	On Error Resume Next
	    Glf_328 = GetPlayerState("shot_lbtb_minigame") = 1
	If Err Then Glf_328 = False
End Function
Function Glf_329(args)
	On Error Resume Next
	    Glf_329 = GetPlayerState("shot_fd_punch_minigame") = 1 and GetPlayerState("shot_logan_light") = 0 and glf_modes("ll_multiball").GetValue("active") = False and glf_modes("jd_multiball").GetValue("active") = False
	If Err Then Glf_329 = False
End Function
Function Glf_330(args)
	On Error Resume Next
	    Glf_330 = GetPlayerState("shot_fd_punch_minigame") = 1
	If Err Then Glf_330 = False
End Function
Function Glf_331(args)
	On Error Resume Next
	    Glf_331 = GetPlayerState("shot_dance_marathon_minigame") = 0
	If Err Then Glf_331 = False
End Function
Function Glf_332(args)
	On Error Resume Next
	    Glf_332 = GetPlayerState("shot_town_meeting_minigame") = 0
	If Err Then Glf_332 = False
End Function
Function Glf_333(args)
	On Error Resume Next
	    Glf_333 = GetPlayerState("shot_dinner_minigame") = 0
	If Err Then Glf_333 = False
End Function
Function Glf_334(args)
	On Error Resume Next
	    Glf_334 = GetPlayerState("shot_kims_antiques_minigame") = 0
	If Err Then Glf_334 = False
End Function
Function Glf_335(args)
	On Error Resume Next
	    Glf_335 = GetPlayerState("shot_lbtb_minigame") = 0
	If Err Then Glf_335 = False
End Function
Function Glf_336(args)
	On Error Resume Next
	    Glf_336 = GetPlayerState("shot_fd_punch_minigame") = 0
	If Err Then Glf_336 = False
End Function
Function Glf_337(args)
	On Error Resume Next
	    Glf_337 = GetPlayerState("shot_llmb_minigame") = 1
	If Err Then Glf_337 = False
End Function
Function Glf_338(args)
	On Error Resume Next
	    Glf_338 = GetPlayerState("extra_balls") = 0
	If Err Then Glf_338 = False
End Function
Function Glf_339(args)
	On Error Resume Next
	    Glf_339 = GetPlayerState("extra_balls") > 0
	If Err Then Glf_339 = False
End Function
Function Glf_340(args)
	On Error Resume Next
	    Glf_340 = GetPlayerState("shot_eb_ready") = 1
	If Err Then Glf_340 = False
End Function
Function Glf_341(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_341 = kwargs
	If Err Then Glf_341 = Null
End Function
Function Glf_342(args)
	On Error Resume Next
	    Glf_342 = GetPlayerState("extra_ball_eb_awarded") < 3
	If Err Then Glf_342 = False
End Function
Function Glf_343(args)
	On Error Resume Next
	    Glf_343 = glf_machine_vars("game_modes_enabled").GetValue() = 1
	If Err Then Glf_343 = False
End Function
Function Glf_344(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_344 = kwargs
	If Err Then Glf_344 = Null
End Function
Function Glf_345(args)
	On Error Resume Next
	    Glf_345 = GetPlayerState("shot_ramp") = 1
	If Err Then Glf_345 = False
End Function
Function Glf_346(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 250000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_346 = kwargs
	If Err Then Glf_346 = Null
End Function
Function Glf_347(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 1250000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_347 = kwargs
	If Err Then Glf_347 = Null
End Function
Function Glf_348(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 100000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_348 = kwargs
	If Err Then Glf_348 = Null
End Function
Function Glf_349(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 500000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_349 = kwargs
	If Err Then Glf_349 = Null
End Function
Function Glf_350(args)
	On Error Resume Next
	    Glf_350 = glf_timers("dm_intro_delay").GetValue("ticks") = 27
	If Err Then Glf_350 = False
End Function
Function Glf_351(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "DANCE MARATHON"
	kwargs.Add "instructions", "HIT FLASHING SHOTS TO SCORE"
	Set Glf_351 = kwargs
	If Err Then Glf_351 = Null
End Function
Function Glf_352(args)
	Glf_352 = 500000
End Function
Function Glf_353(args)
	Glf_353 = 100000
End Function
Function Glf_354(args)
	Glf_354 = GetPlayerState("mode_dance_marathon_score")
End Function
Function Glf_355(args)
	Glf_355 = 60 + GetPlayerState("lane_extra_mode_time")
End Function
Function Glf_356(args)
	Glf_356 = glf_dispatch_current_kwargs("ticks_remaining")
End Function
Function Glf_357(args)
	Glf_357 = 250000
End Function
Function Glf_358(args)
	Glf_358 = 1250000
End Function
Function Glf_359(args)
	Glf_359 = 28
End Function
Function Glf_360(args)
	On Error Resume Next
	    Glf_360 = glf_timers("dm_intro_delay").GetValue("ticks") > 0
	If Err Then Glf_360 = False
End Function
Function Glf_361(args)
	Glf_361 = 15
End Function
Function Glf_362(args)
	On Error Resume Next
	    Glf_362 = GetPlayerState("shot_dm_captive") = 1
	If Err Then Glf_362 = False
End Function
Function Glf_363(args)
	On Error Resume Next
	    Glf_363 = GetPlayerState("shot_dm_right_spinner") = 1
	If Err Then Glf_363 = False
End Function
Function Glf_364(args)
	On Error Resume Next
	    Glf_364 = GetPlayerState("shot_dm_hidden_kicker") = 1
	If Err Then Glf_364 = False
End Function
Function Glf_365(args)
	On Error Resume Next
	    Glf_365 = GetPlayerState("shot_dm_drop_target_kicker") = 1
	If Err Then Glf_365 = False
End Function
Function Glf_366(args)
	On Error Resume Next
	    Glf_366 = GetPlayerState("shot_dm_left_orbit") = 1
	If Err Then Glf_366 = False
End Function
Function Glf_367(args)
	On Error Resume Next
	    Glf_367 = GetPlayerState("shot_dm_right_orbit") = 1
	If Err Then Glf_367 = False
End Function
Function Glf_368(args)
	On Error Resume Next
	    Glf_368 = GetPlayerState("shot_dm_right_ramp") = 1
	If Err Then Glf_368 = False
End Function
Function Glf_369(args)
	On Error Resume Next
	    Glf_369 = GetPlayerState("shot_dm_left_ramp") = 1
	If Err Then Glf_369 = False
End Function
Function Glf_370(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 250000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_370 = kwargs
	If Err Then Glf_370 = Null
End Function
Function Glf_371(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 100000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_371 = kwargs
	If Err Then Glf_371 = Null
End Function
Function Glf_372(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "TOWN MEETING"
	kwargs.Add "instructions", "HIT FLASHING SHOTS TO SCORE"
	Set Glf_372 = kwargs
	If Err Then Glf_372 = Null
End Function
Function Glf_373(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 500000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_373 = kwargs
	If Err Then Glf_373 = Null
End Function
Function Glf_374(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 750000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_374 = kwargs
	If Err Then Glf_374 = Null
End Function
Function Glf_375(args)
	On Error Resume Next
	    Glf_375 = glf_timers("town_meeting_intro_delay").GetValue("ticks") > 0
	If Err Then Glf_375 = False
End Function
Function Glf_376(args)
	Glf_376 = 7
End Function
Function Glf_377(args)
	Glf_377 = 20
End Function
Function Glf_378(args)
	Glf_378 = GetPlayerState("mode_town_meeting_score")
End Function
Function Glf_379(args)
	Glf_379 = 750000
End Function
Function Glf_380(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 250000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_380 = kwargs
	If Err Then Glf_380 = Null
End Function
Function Glf_381(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 1000000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_381 = kwargs
	If Err Then Glf_381 = Null
End Function
Function Glf_382(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 1500000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_382 = kwargs
	If Err Then Glf_382 = Null
End Function
Function Glf_383(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 100000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_383 = kwargs
	If Err Then Glf_383 = Null
End Function
Function Glf_384(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "FRIDAY NIGHT DINNER"
	kwargs.Add "instructions", "SHOOT ORBITS TO SCORE"
	Set Glf_384 = kwargs
	If Err Then Glf_384 = Null
End Function
Function Glf_385(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 500000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_385 = kwargs
	If Err Then Glf_385 = Null
End Function
Function Glf_386(args)
	Glf_386 = 9
End Function
Function Glf_387(args)
	On Error Resume Next
	    Glf_387 = glf_timers("dinner_intro_delay").GetValue("ticks") > 0
	If Err Then Glf_387 = False
End Function
Function Glf_388(args)
	Glf_388 = GetPlayerState("mode_dinner_score")
End Function
Function Glf_389(args)
	Glf_389 = 1000000
End Function
Function Glf_390(args)
	Glf_390 = 1500000
End Function
Function Glf_391(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 250000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_391 = kwargs
	If Err Then Glf_391 = Null
End Function
Function Glf_392(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 100000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_392 = kwargs
	If Err Then Glf_392 = Null
End Function
Function Glf_393(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "FOUNDER'S DAY PUNCH"
	kwargs.Add "instructions", "SHOOT LUKE'S OR MANSION TO SCORE"
	Set Glf_393 = kwargs
	If Err Then Glf_393 = Null
End Function
Function Glf_394(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 500000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_394 = kwargs
	If Err Then Glf_394 = Null
End Function
Function Glf_395(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 1500000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_395 = kwargs
	If Err Then Glf_395 = Null
End Function
Function Glf_396(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 750000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_396 = kwargs
	If Err Then Glf_396 = Null
End Function
Function Glf_397(args)
	On Error Resume Next
	    Glf_397 = GetPlayerState("fd_punch_jackpot_shot") = 0
	If Err Then Glf_397 = False
End Function
Function Glf_398(args)
	On Error Resume Next
	    Glf_398 = GetPlayerState("fd_punch_jackpot_shot") = 1
	If Err Then Glf_398 = False
End Function
Function Glf_399(args)
	On Error Resume Next
	    Glf_399 = GetPlayerState("fd_punch_jackpot_shot") = 2
	If Err Then Glf_399 = False
End Function
Function Glf_400(args)
	On Error Resume Next
	    Glf_400 = GetPlayerState("fd_punch_jackpot_shot") = 3
	If Err Then Glf_400 = False
End Function
Function Glf_401(args)
	On Error Resume Next
	    Glf_401 = GetPlayerState("fd_punch_jackpot_shot") = 4
	If Err Then Glf_401 = False
End Function
Function Glf_402(args)
	On Error Resume Next
	    Glf_402 = GetPlayerState("fd_punch_jackpot_shot") = 5
	If Err Then Glf_402 = False
End Function
Function Glf_403(args)
	On Error Resume Next
	    Glf_403 = GetPlayerState("fd_punch_jackpot_shot") >= 0
	If Err Then Glf_403 = False
End Function
Function Glf_404(args)
	On Error Resume Next
	    Glf_404 = glf_timers("fd_punch_intro_delay").GetValue("ticks") > 0
	If Err Then Glf_404 = False
End Function
Function Glf_405(args)
	Glf_405 = GetPlayerState("mode_fd_punch_score")
End Function
Function Glf_406(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 100000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_406 = kwargs
	If Err Then Glf_406 = Null
End Function
Function Glf_407(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 500000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_407 = kwargs
	If Err Then Glf_407 = Null
End Function
Function Glf_408(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 100000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_408 = kwargs
	If Err Then Glf_408 = Null
End Function
Function Glf_409(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "AVOID MS. KIM"
	kwargs.Add "instructions", "3X SCORING - RIGHT RAMP JACKPOT"
	Set Glf_409 = kwargs
	If Err Then Glf_409 = Null
End Function
Function Glf_410(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 1000000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_410 = kwargs
	If Err Then Glf_410 = Null
End Function
Function Glf_411(args)
	On Error Resume Next
	    Glf_411 = glf_dispatch_current_kwargs("ticks") = 1 And GetPlayerState("kims_warning_active") = 0
	If Err Then Glf_411 = False
End Function
Function Glf_412(args)
	On Error Resume Next
	    Glf_412 = GetPlayerState("shot_kims_jackpot") = 1
	If Err Then Glf_412 = False
End Function
Function Glf_413(args)
	On Error Resume Next
	    Glf_413 = GetPlayerState("shot_kims_jackpot") = 1
	If Err Then Glf_413 = False
End Function
Function Glf_414(args)
	On Error Resume Next
	    Glf_414 = glf_timers("kims_antiques_intro_delay").GetValue("ticks") > 0
	If Err Then Glf_414 = False
End Function
Function Glf_415(args)
	Glf_415 = GetPlayerState("mode_kims_antiques_score")
End Function
Function Glf_416(args)
	On Error Resume Next
	    Glf_416 = GetPlayerState("paris_2x_active") = 0
	If Err Then Glf_416 = False
End Function
Function Glf_417(args)
	On Error Resume Next
	    Glf_417 = GetPlayerState("paris_2x_active") = 1
	If Err Then Glf_417 = False
End Function
Function Glf_418(args)
	On Error Resume Next
	    Glf_418 = GetPlayerState("shot_kims_antiques_left_ramp") <> 2
	If Err Then Glf_418 = False
End Function
Function Glf_419(args)
	On Error Resume Next
	    Glf_419 = GetPlayerState("shot_kims_antiques_right_ramp") <> 2
	If Err Then Glf_419 = False
End Function
Function Glf_420(args)
	On Error Resume Next
	    Glf_420 = GetPlayerState("shot_kims_antiques_captive") <> 2
	If Err Then Glf_420 = False
End Function
Function Glf_421(args)
	On Error Resume Next
	    Glf_421 = GetPlayerState("shot_kims_antiques_scoop") <> 2
	If Err Then Glf_421 = False
End Function
Function Glf_422(args)
	On Error Resume Next
	    Glf_422 = GetPlayerState("shot_kims_antiques_orbit_left") <> 2
	If Err Then Glf_422 = False
End Function
Function Glf_423(args)
	On Error Resume Next
	    Glf_423 = GetPlayerState("shot_kims_antiques_orbit_right") <> 2
	If Err Then Glf_423 = False
End Function
Function Glf_424(args)
	On Error Resume Next
	    Glf_424 = GetPlayerState("shot_kims_antiques_left_ramp") = 1
	If Err Then Glf_424 = False
End Function
Function Glf_425(args)
	On Error Resume Next
	    Glf_425 = GetPlayerState("shot_kims_antiques_left_ramp") = 2
	If Err Then Glf_425 = False
End Function
Function Glf_426(args)
	On Error Resume Next
	    Glf_426 = GetPlayerState("shot_kims_antiques_right_ramp") = 1
	If Err Then Glf_426 = False
End Function
Function Glf_427(args)
	On Error Resume Next
	    Glf_427 = GetPlayerState("shot_kims_antiques_right_ramp") = 2
	If Err Then Glf_427 = False
End Function
Function Glf_428(args)
	On Error Resume Next
	    Glf_428 = GetPlayerState("shot_kims_antiques_captive") = 1
	If Err Then Glf_428 = False
End Function
Function Glf_429(args)
	On Error Resume Next
	    Glf_429 = GetPlayerState("shot_kims_antiques_captive") = 2
	If Err Then Glf_429 = False
End Function
Function Glf_430(args)
	On Error Resume Next
	    Glf_430 = GetPlayerState("shot_kims_antiques_scoop") = 1
	If Err Then Glf_430 = False
End Function
Function Glf_431(args)
	On Error Resume Next
	    Glf_431 = GetPlayerState("shot_kims_antiques_scoop") = 2
	If Err Then Glf_431 = False
End Function
Function Glf_432(args)
	On Error Resume Next
	    Glf_432 = GetPlayerState("shot_kims_antiques_orbit_left") = 1
	If Err Then Glf_432 = False
End Function
Function Glf_433(args)
	On Error Resume Next
	    Glf_433 = GetPlayerState("shot_kims_antiques_orbit_left") = 2
	If Err Then Glf_433 = False
End Function
Function Glf_434(args)
	On Error Resume Next
	    Glf_434 = GetPlayerState("shot_kims_antiques_orbit_right") = 1
	If Err Then Glf_434 = False
End Function
Function Glf_435(args)
	On Error Resume Next
	    Glf_435 = GetPlayerState("shot_kims_antiques_orbit_right") = 2
	If Err Then Glf_435 = False
End Function
Function Glf_436(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 100000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_436 = kwargs
	If Err Then Glf_436 = Null
End Function
Function Glf_437(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "LUKE BREAKS THE BELLS!"
	kwargs.Add "instructions", "BREAK BELLS TO SCORE"
	Set Glf_437 = kwargs
	If Err Then Glf_437 = Null
End Function
Function Glf_438(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 500000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_438 = kwargs
	If Err Then Glf_438 = Null
End Function
Function Glf_439(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 250000
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_439 = kwargs
	If Err Then Glf_439 = Null
End Function
Function Glf_440(args)
	On Error Resume Next
	    Glf_440 = GetPlayerState("bells_not_hit") = 0
	If Err Then Glf_440 = False
End Function
Function Glf_441(args)
	On Error Resume Next
	    Glf_441 = GetPlayerState("bells_not_hit") = 0
	If Err Then Glf_441 = False
End Function
Function Glf_442(args)
	On Error Resume Next
	    Glf_442 = GetPlayerState("bells_not_hit") = 0
	If Err Then Glf_442 = False
End Function
Function Glf_443(args)
	On Error Resume Next
	    Glf_443 = GetPlayerState("bells_not_hit") = 0
	If Err Then Glf_443 = False
End Function
Function Glf_444(args)
	On Error Resume Next
	    Glf_444 = GetPlayerState("bells_not_hit") = 0
	If Err Then Glf_444 = False
End Function
Function Glf_445(args)
	On Error Resume Next
	    Glf_445 = GetPlayerState("bells_not_hit") = 0
	If Err Then Glf_445 = False
End Function
Function Glf_446(args)
	Glf_446 = 11.5
End Function
Function Glf_447(args)
	On Error Resume Next
	    Glf_447 = glf_timers("lbtb_intro_delay").GetValue("ticks") > 0
	If Err Then Glf_447 = False
End Function
Function Glf_448(args)
	On Error Resume Next
	    Glf_448 = glf_drop_targets("drop3").GetValue("state") = 1
	If Err Then Glf_448 = False
End Function
Function Glf_449(args)
	On Error Resume Next
	    Glf_449 = glf_drop_targets("drop4").GetValue("state") = 1
	If Err Then Glf_449 = False
End Function
Function Glf_450(args)
	On Error Resume Next
	    Glf_450 = glf_drop_targets("drop5").GetValue("state") = 1
	If Err Then Glf_450 = False
End Function
Function Glf_451(args)
	On Error Resume Next
	    Glf_451 = glf_drop_targets("drop6").GetValue("state") = 1
	If Err Then Glf_451 = False
End Function
Function Glf_452(args)
	On Error Resume Next
	    Glf_452 = glf_drop_targets("drop7").GetValue("state") = 1
	If Err Then Glf_452 = False
End Function
Function Glf_453(args)
	On Error Resume Next
	    Glf_453 = glf_drop_targets("drop8").GetValue("state") = 1
	If Err Then Glf_453 = False
End Function
Function Glf_454(args)
	Glf_454 = GetPlayerState("mode_lbtb_score")
End Function
Function Glf_455(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "LOCK-AWAY LOGAN"
	kwargs.Add "instructions", "HIT BUMPERS TO BASH LOGAN"
	Set Glf_455 = kwargs
	If Err Then Glf_455 = Null
End Function
Function Glf_456(args)
	On Error Resume Next
	    Glf_456 = GetPlayerState("kirk_super_bumpers") = 0
	If Err Then Glf_456 = False
End Function
Function Glf_457(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_457 = kwargs
	If Err Then Glf_457 = Null
End Function
Function Glf_458(args)
	On Error Resume Next
	    Glf_458 = GetPlayerState("kirk_super_bumpers") = 1
	If Err Then Glf_458 = False
End Function
Function Glf_459(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_459 = kwargs
	If Err Then Glf_459 = Null
End Function
Function Glf_460(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_460 = kwargs
	If Err Then Glf_460 = Null
End Function
Function Glf_461(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "LOCK-AWAY LOGAN"
	kwargs.Add "instructions", "LOCK-AWAY LOGAN IN THE SCOOP"
	Set Glf_461 = kwargs
	If Err Then Glf_461 = Null
End Function
Function Glf_462(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_462 = kwargs
	If Err Then Glf_462 = Null
End Function
Function Glf_463(args)
	On Error Resume Next
	    Glf_463 = GetPlayerState("shot_win_logan_light")=0
	If Err Then Glf_463 = False
End Function
Function Glf_464(args)
	On Error Resume Next
	    Glf_464 = GetPlayerState("shot_win_logan_light")=0
	If Err Then Glf_464 = False
End Function
Function Glf_465(args)
	On Error Resume Next
	    Glf_465 = GetPlayerState("shot_win_logan_light")=0
	If Err Then Glf_465 = False
End Function
Function Glf_466(args)
	On Error Resume Next
	    Glf_466 = GetPlayerState("mode_llmb_score")>=2500000
	If Err Then Glf_466 = False
End Function
Function Glf_467(args)
	On Error Resume Next
	    Glf_467 = GetPlayerState("shot_win_logan_light")=0
	If Err Then Glf_467 = False
End Function
Function Glf_468(args)
	On Error Resume Next
	    Glf_468 = GetPlayerState("shot_win_logan_light")=1 and glf_machine_vars("captive_capture_pending").GetValue()=0
	If Err Then Glf_468 = False
End Function
Function Glf_469(args)
	On Error Resume Next
	    Glf_469 = GetPlayerState("shot_win_logan_light")=1 and glf_machine_vars("captive_capture_pending").GetValue()=1
	If Err Then Glf_469 = False
End Function
Function Glf_470(args)
	On Error Resume Next
	    Glf_470 = GetPlayerState("llmb_won") = 0
	If Err Then Glf_470 = False
End Function
Function Glf_471(args)
	On Error Resume Next
	    Glf_471 = GetPlayerState("llmb_won") = 1
	If Err Then Glf_471 = False
End Function
Function Glf_472(args)
	Glf_472 = GetPlayerState("mode_llmb_score")
End Function
Function Glf_473(args)
	Glf_473 = 7500000
End Function
Function Glf_474(args)
	Glf_474 = 50000
End Function
Function Glf_475(args)
	Glf_475 = 150000
End Function
Function Glf_476(args)
	Glf_476 = 10000
End Function
Function Glf_477(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "text", "JESS VS. DEAN" & Chr(58) & " TO THE DEATH"
	kwargs.Add "instructions", "SHOOT RAMPS TO SCORE"
	Set Glf_477 = kwargs
	If Err Then Glf_477 = Null
End Function
Function Glf_478(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_478 = kwargs
	If Err Then Glf_478 = Null
End Function
Function Glf_479(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 1
	Set Glf_479 = kwargs
	If Err Then Glf_479 = Null
End Function
Function Glf_480(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_480 = kwargs
	If Err Then Glf_480 = Null
End Function
Function Glf_481(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 1
	Set Glf_481 = kwargs
	If Err Then Glf_481 = Null
End Function
Function Glf_482(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_482 = kwargs
	If Err Then Glf_482 = Null
End Function
Function Glf_483(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 2
	Set Glf_483 = kwargs
	If Err Then Glf_483 = Null
End Function
Function Glf_484(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_484 = kwargs
	If Err Then Glf_484 = Null
End Function
Function Glf_485(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 2
	Set Glf_485 = kwargs
	If Err Then Glf_485 = Null
End Function
Function Glf_486(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_486 = kwargs
	If Err Then Glf_486 = Null
End Function
Function Glf_487(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 3
	Set Glf_487 = kwargs
	If Err Then Glf_487 = Null
End Function
Function Glf_488(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_488 = kwargs
	If Err Then Glf_488 = Null
End Function
Function Glf_489(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 3
	Set Glf_489 = kwargs
	If Err Then Glf_489 = Null
End Function
Function Glf_490(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_490 = kwargs
	If Err Then Glf_490 = Null
End Function
Function Glf_491(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_491 = kwargs
	If Err Then Glf_491 = Null
End Function
Function Glf_492(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 4
	Set Glf_492 = kwargs
	If Err Then Glf_492 = Null
End Function
Function Glf_493(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_493 = kwargs
	If Err Then Glf_493 = Null
End Function
Function Glf_494(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_494 = kwargs
	If Err Then Glf_494 = Null
End Function
Function Glf_495(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "light", 4
	Set Glf_495 = kwargs
	If Err Then Glf_495 = Null
End Function
Function Glf_496(args)
	On Error Resume Next
	    Glf_496 = GetPlayerState("jd_winner") = 1
	If Err Then Glf_496 = False
End Function
Function Glf_497(args)
	On Error Resume Next
	    Glf_497 = GetPlayerState("jd_winner") = 2
	If Err Then Glf_497 = False
End Function
Function Glf_498(args)
	On Error Resume Next
	    Glf_498 = GetPlayerState("jd_winner") = 0
	If Err Then Glf_498 = False
End Function
Function Glf_499(args)
	Glf_499 = GetPlayerState("mode_jdmb_score")
End Function
Function Glf_500(args)
	Glf_500 = 4000000
End Function
Function Glf_501(args)
	On Error Resume Next
	    Glf_501 = glf_dispatch_current_kwargs("light") = 0
	If Err Then Glf_501 = False
End Function
Function Glf_502(args)
	On Error Resume Next
	    Glf_502 = glf_dispatch_current_kwargs("light") = 1
	If Err Then Glf_502 = False
End Function
Function Glf_503(args)
	On Error Resume Next
	    Glf_503 = glf_dispatch_current_kwargs("light") = 2
	If Err Then Glf_503 = False
End Function
Function Glf_504(args)
	On Error Resume Next
	    Glf_504 = glf_dispatch_current_kwargs("light") = 3
	If Err Then Glf_504 = False
End Function
Function Glf_505(args)
	On Error Resume Next
	    Glf_505 = glf_dispatch_current_kwargs("light") = 4
	If Err Then Glf_505 = False
End Function
Function Glf_506(args)
	On Error Resume Next
	    Glf_506 = glf_dispatch_current_kwargs("light") = 0
	If Err Then Glf_506 = False
End Function
Function Glf_507(args)
	On Error Resume Next
	    Glf_507 = glf_dispatch_current_kwargs("light") = 1
	If Err Then Glf_507 = False
End Function
Function Glf_508(args)
	On Error Resume Next
	    Glf_508 = glf_dispatch_current_kwargs("light") = 2
	If Err Then Glf_508 = False
End Function
Function Glf_509(args)
	On Error Resume Next
	    Glf_509 = glf_dispatch_current_kwargs("light") = 3
	If Err Then Glf_509 = False
End Function
Function Glf_510(args)
	On Error Resume Next
	    Glf_510 = glf_dispatch_current_kwargs("light") = 4
	If Err Then Glf_510 = False
End Function
Function Glf_511(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 500000
	Set Glf_511 = kwargs
	If Err Then Glf_511 = Null
End Function
Function Glf_512(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_512 = kwargs
	If Err Then Glf_512 = Null
End Function
Function Glf_513(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_513 = kwargs
	If Err Then Glf_513 = Null
End Function
Function Glf_514(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_514 = kwargs
	If Err Then Glf_514 = Null
End Function
Function Glf_515(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_515 = kwargs
	If Err Then Glf_515 = Null
End Function
Function Glf_516(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_516 = kwargs
	If Err Then Glf_516 = Null
End Function
Function Glf_517(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_517 = kwargs
	If Err Then Glf_517 = Null
End Function
Function Glf_518(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 500000 + glf_timers("hurryup").GetValue("ticks") * 7500
	Set Glf_518 = kwargs
	If Err Then Glf_518 = Null
End Function
Function Glf_519(args)
	On Error Resume Next
	    Glf_519 = glf_timers("hurryup").GetValue("ticks") <> 0
	If Err Then Glf_519 = False
End Function
Function Glf_520(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 500000 + glf_timers("hurryup").GetValue("ticks") * 7500
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_520 = kwargs
	If Err Then Glf_520 = Null
End Function
Function Glf_521(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "points", 500000 + glf_timers("hurryup").GetValue("ticks") * 7500
	Set Glf_521 = kwargs
	If Err Then Glf_521 = Null
End Function
Function Glf_522(args)
	On Error Resume Next
	    Glf_522 = glf_modes("skillshots").GetValue("active")=False
	If Err Then Glf_522 = False
End Function
Function Glf_523(args)
	On Error Resume Next
	    Glf_523 = GetPlayerState("shot_mystery_ready")=0
	If Err Then Glf_523 = False
End Function
Function Glf_524(args)
	On Error Resume Next
	    Glf_524 = GetPlayerState("shot_mystery_ready")=1 and glf_modes("jd_multiball").GetValue("active")=False and glf_modes("ll_multiball").GetValue("active")=False
	If Err Then Glf_524 = False
End Function
Function Glf_525(args)
	On Error Resume Next
	    Glf_525 = devices.timers.mystery_show.ticks = 1
	If Err Then Glf_525 = False
End Function
Function Glf_526(args)
	On Error Resume Next
	    Glf_526 = GetPlayerState("mystery_award") = 0
	If Err Then Glf_526 = False
End Function
Function Glf_527(args)
	On Error Resume Next
	    Glf_527 = GetPlayerState("mystery_award") = 1
	If Err Then Glf_527 = False
End Function
Function Glf_528(args)
	On Error Resume Next
	    Glf_528 = GetPlayerState("mystery_award") = 2
	If Err Then Glf_528 = False
End Function
Function Glf_529(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_529 = kwargs
	If Err Then Glf_529 = Null
End Function
Function Glf_530(args)
	On Error Resume Next
	    Glf_530 = GetPlayerState("mystery_award") = 3
	If Err Then Glf_530 = False
End Function
Function Glf_531(args)
	On Error Resume Next
	    Glf_531 = GetPlayerState("mystery_award") = 4
	If Err Then Glf_531 = False
End Function
Function Glf_532(args)
	On Error Resume Next
	    Glf_532 = GetPlayerState("mystery_award") = 5
	If Err Then Glf_532 = False
End Function
Function Glf_533(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_533 = kwargs
	If Err Then Glf_533 = Null
End Function
Function Glf_534(args)
	On Error Resume Next
	    Glf_534 = GetPlayerState("mystery_award") = 6
	If Err Then Glf_534 = False
End Function
Function Glf_535(args)
	On Error Resume Next
	    Glf_535 = GetPlayerState("mystery_award") = 7
	If Err Then Glf_535 = False
End Function
Function Glf_536(args)
	On Error Resume Next
		Dim kwargs : Set kwargs = GlfKwargs()
	kwargs.Add "src", glf_lastPinEvent
	Set Glf_536 = kwargs
	If Err Then Glf_536 = Null
End Function
Function Glf_537(args)
	On Error Resume Next
	    Glf_537 = GetPlayerState("shot_eb_ready") < 1
	If Err Then Glf_537 = False
End Function
Function Glf_538(args)
	On Error Resume Next
	    Glf_538 = glf_modes("jd_multiball").GetValue("active")=False and glf_modes("ll_multiball").GetValue("active")=False
	If Err Then Glf_538 = False
End Function
Function Glf_539(args)
	On Error Resume Next
	    Glf_539 = GetPlayerState("bonus_x") < 8
	If Err Then Glf_539 = False
End Function
Function Glf_540(args)
	On Error Resume Next
	    Glf_540 = glf_modes("jd_multiball").GetValue("active")=False and glf_modes("ll_multiball").GetValue("active")=False and glf_modes("dance_marathon").GetValue("active")=False and glf_modes("town_meeting").GetValue("active")=False and glf_modes("dinner").GetValue("active")=False and glf_modes("kims_antiques").GetValue("active")=False and glf_modes("lbtb").GetValue("active")=False and glf_modes("fd_punch").GetValue("active")=False
	If Err Then Glf_540 = False
End Function
Function Glf_541(args)
	On Error Resume Next
	    Glf_541 = GetPlayerState("shot_logan_qualify") <= 1
	If Err Then Glf_541 = False
End Function
Function Glf_542(args)
	Glf_542 = 1010 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_543(args)
	Glf_543 = 1010
End Function
Function Glf_544(args)
	Glf_544 = 2510 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_545(args)
	Glf_545 = 2510
End Function
Function Glf_546(args)
	Glf_546 = 5010 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_547(args)
	Glf_547 = 5010
End Function
Function Glf_548(args)
	Glf_548 = 1510 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_549(args)
	Glf_549 = 1510
End Function
Function Glf_550(args)
	Glf_550 = 15010 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_551(args)
	Glf_551 = 15010
End Function
Function Glf_552(args)
	Glf_552 = 25000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_553(args)
	Glf_553 = 25000
End Function
Function Glf_554(args)
	Glf_554 = 12500 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_555(args)
	Glf_555 = 12500
End Function
Function Glf_556(args)
	Glf_556 = 20000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_557(args)
	Glf_557 = 10010 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_558(args)
	Glf_558 = 10010
End Function
Function Glf_559(args)
	Glf_559 = 50000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_560(args)
	Glf_560 = 150000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_561(args)
	Glf_561 = 100000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_562(args)
	Glf_562 = 250000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_563(args)
	Glf_563 = 200000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_564(args)
	Glf_564 = 200000
End Function
Function Glf_565(args)
	Glf_565 = 750000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_566(args)
	Glf_566 = 400000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_567(args)
	Glf_567 = 400000
End Function
Function Glf_568(args)
	Glf_568 = 1000000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_569(args)
	Glf_569 = 2500000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_570(args)
	Glf_570 = 2500000
End Function
Function Glf_571(args)
	Glf_571 = 500000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_572(args)
	Glf_572 = 2000000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_573(args)
	Glf_573 = 2000000
End Function
Function Glf_574(args)
	Glf_574 = 1500000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_575(args)
	Glf_575 = 1250000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_576(args)
	Glf_576 = 4000000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_577(args)
	Glf_577 = 7500000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_578(args)
	Glf_578 = 5000000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_579(args)
	Glf_579 = 5000000
End Function
Function Glf_580(args)
	Glf_580 = 100000000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_581(args)
	Glf_581 = 100000000
End Function
Function Glf_582(args)
	Glf_582 = 1000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_583(args)
	Glf_583 = 2000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_584(args)
	Glf_584 = 5000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_585(args)
	Glf_585 = 7500 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_586(args)
	Glf_586 = 15000000 * GetPlayerState("scoring_multiplier")
End Function
Function Glf_587(args)
	Glf_587 = 15000000
End Function
Function Glf_588(args)
	Glf_588 = glf_dispatch_current_kwargs("points") * GetPlayerState("scoring_multiplier")
End Function
Function Glf_589(args)
	Glf_589 = glf_dispatch_current_kwargs("points")
End Function
Function Glf_590(args)
	Glf_590 = 8
End Function
Function Glf_591(args)
	Glf_591 = 250
End Function
Function Glf_592(args)
	Glf_592 = 1500
End Function
Function Glf_593(args)
	Glf_593 = 500
End Function
Dim glf_gi006_lmarr : glf_gi006_lmarr = Array(lm_gi006_plastics)
glf_lightMaps.Add "gi006", glf_gi006_lmarr
Dim glf_gi007_lmarr : glf_gi007_lmarr = Array(lm_gi007_plastics)
glf_lightMaps.Add "gi007", glf_gi007_lmarr
Dim glf_gi008_lmarr : glf_gi008_lmarr = Array()
glf_lightMaps.Add "gi008", glf_gi008_lmarr
Dim glf_gi009_lmarr : glf_gi009_lmarr = Array()
glf_lightMaps.Add "gi009", glf_gi009_lmarr
Dim glf_gi010_lmarr : glf_gi010_lmarr = Array(lm_gi010_plastics)
glf_lightMaps.Add "gi010", glf_gi010_lmarr
Dim glf_gi011_lmarr : glf_gi011_lmarr = Array(lm_gi011_plastics)
glf_lightMaps.Add "gi011", glf_gi011_lmarr
Dim glf_gi012_lmarr : glf_gi012_lmarr = Array(lm_gi012_plastics)
glf_lightMaps.Add "gi012", glf_gi012_lmarr
Dim glf_gi013_lmarr : glf_gi013_lmarr = Array(lm_gi013_plastics)
glf_lightMaps.Add "gi013", glf_gi013_lmarr
Dim glf_gi014_lmarr : glf_gi014_lmarr = Array(lm_gi014_plastics)
glf_lightMaps.Add "gi014", glf_gi014_lmarr
Dim glf_gi015_lmarr : glf_gi015_lmarr = Array(lm_gi015_plastics)
glf_lightMaps.Add "gi015", glf_gi015_lmarr
Dim glf_gi016_lmarr : glf_gi016_lmarr = Array(lm_gi016_plastics)
glf_lightMaps.Add "gi016", glf_gi016_lmarr
Dim glf_gi017_lmarr : glf_gi017_lmarr = Array(lm_gi017_plastics)
glf_lightMaps.Add "gi017", glf_gi017_lmarr
Dim glf_gi018_lmarr : glf_gi018_lmarr = Array(lm_gi018_plastics)
glf_lightMaps.Add "gi018", glf_gi018_lmarr
Dim glf_gi019_lmarr : glf_gi019_lmarr = Array(lm_gi019_plastics)
glf_lightMaps.Add "gi019", glf_gi019_lmarr
Dim glf_gi020_lmarr : glf_gi020_lmarr = Array(lm_gi020_plastics)
glf_lightMaps.Add "gi020", glf_gi020_lmarr
Dim glf_gi021_lmarr : glf_gi021_lmarr = Array(lm_gi021_plastics)
glf_lightMaps.Add "gi021", glf_gi021_lmarr
Dim glf_gi022_lmarr : glf_gi022_lmarr = Array(lm_gi022_plastics)
glf_lightMaps.Add "gi022", glf_gi022_lmarr
Dim glf_gi023_lmarr : glf_gi023_lmarr = Array(lm_gi023_plastics)
glf_lightMaps.Add "gi023", glf_gi023_lmarr
Dim glf_gi024_lmarr : glf_gi024_lmarr = Array(lm_gi024_plastics)
glf_lightMaps.Add "gi024", glf_gi024_lmarr
Dim glf_gi050_lmarr : glf_gi050_lmarr = Array(lm_gi050_plastics)
glf_lightMaps.Add "gi050", glf_gi050_lmarr
Dim glf_l1_lmarr : glf_l1_lmarr = Array()
glf_lightMaps.Add "l1", glf_l1_lmarr
Dim glf_l11_lmarr : glf_l11_lmarr = Array()
glf_lightMaps.Add "l11", glf_l11_lmarr
Dim glf_l12_lmarr : glf_l12_lmarr = Array()
glf_lightMaps.Add "l12", glf_l12_lmarr
Dim glf_l13_lmarr : glf_l13_lmarr = Array()
glf_lightMaps.Add "l13", glf_l13_lmarr
Dim glf_l14_lmarr : glf_l14_lmarr = Array()
glf_lightMaps.Add "l14", glf_l14_lmarr
Dim glf_l15_lmarr : glf_l15_lmarr = Array()
glf_lightMaps.Add "l15", glf_l15_lmarr
Dim glf_l16_lmarr : glf_l16_lmarr = Array()
glf_lightMaps.Add "l16", glf_l16_lmarr
Dim glf_l17_lmarr : glf_l17_lmarr = Array()
glf_lightMaps.Add "l17", glf_l17_lmarr
Dim glf_l18_lmarr : glf_l18_lmarr = Array()
glf_lightMaps.Add "l18", glf_l18_lmarr
Dim glf_l8_lmarr : glf_l8_lmarr = Array()
glf_lightMaps.Add "l8", glf_l8_lmarr
Dim glf_l9_lmarr : glf_l9_lmarr = Array()
glf_lightMaps.Add "l9", glf_l9_lmarr
Dim glf_l51_lmarr : glf_l51_lmarr = Array()
glf_lightMaps.Add "l51", glf_l51_lmarr
Dim glf_l52_lmarr : glf_l52_lmarr = Array()
glf_lightMaps.Add "l52", glf_l52_lmarr
Dim glf_l53_lmarr : glf_l53_lmarr = Array()
glf_lightMaps.Add "l53", glf_l53_lmarr
Dim glf_l54_lmarr : glf_l54_lmarr = Array()
glf_lightMaps.Add "l54", glf_l54_lmarr
Dim glf_l55_lmarr : glf_l55_lmarr = Array()
glf_lightMaps.Add "l55", glf_l55_lmarr
Dim glf_l56_lmarr : glf_l56_lmarr = Array()
glf_lightMaps.Add "l56", glf_l56_lmarr
Dim glf_l21_lmarr : glf_l21_lmarr = Array()
glf_lightMaps.Add "l21", glf_l21_lmarr
Dim glf_l22_lmarr : glf_l22_lmarr = Array()
glf_lightMaps.Add "l22", glf_l22_lmarr
Dim glf_l23_lmarr : glf_l23_lmarr = Array()
glf_lightMaps.Add "l23", glf_l23_lmarr
Dim glf_l24_lmarr : glf_l24_lmarr = Array()
glf_lightMaps.Add "l24", glf_l24_lmarr
Dim glf_l25_lmarr : glf_l25_lmarr = Array()
glf_lightMaps.Add "l25", glf_l25_lmarr
Dim glf_l27_lmarr : glf_l27_lmarr = Array()
glf_lightMaps.Add "l27", glf_l27_lmarr
Dim glf_l31_lmarr : glf_l31_lmarr = Array()
glf_lightMaps.Add "l31", glf_l31_lmarr
Dim glf_l32_lmarr : glf_l32_lmarr = Array()
glf_lightMaps.Add "l32", glf_l32_lmarr
Dim glf_l33_lmarr : glf_l33_lmarr = Array()
glf_lightMaps.Add "l33", glf_l33_lmarr
Dim glf_l34_lmarr : glf_l34_lmarr = Array()
glf_lightMaps.Add "l34", glf_l34_lmarr
Dim glf_l26_lmarr : glf_l26_lmarr = Array()
glf_lightMaps.Add "l26", glf_l26_lmarr
Dim glf_l7_lmarr : glf_l7_lmarr = Array()
glf_lightMaps.Add "l7", glf_l7_lmarr
Dim glf_l57_lmarr : glf_l57_lmarr = Array()
glf_lightMaps.Add "l57", glf_l57_lmarr
Dim glf_gi026_lmarr : glf_gi026_lmarr = Array(lm_gi026_plastics)
glf_lightMaps.Add "gi026", glf_gi026_lmarr
Dim glf_l58_lmarr : glf_l58_lmarr = Array()
glf_lightMaps.Add "l58", glf_l58_lmarr
Dim glf_l60_lmarr : glf_l60_lmarr = Array()
glf_lightMaps.Add "l60", glf_l60_lmarr
Dim glf_l59_lmarr : glf_l59_lmarr = Array()
glf_lightMaps.Add "l59", glf_l59_lmarr
Dim glf_l61_lmarr : glf_l61_lmarr = Array()
glf_lightMaps.Add "l61", glf_l61_lmarr
Dim glf_l62_lmarr : glf_l62_lmarr = Array()
glf_lightMaps.Add "l62", glf_l62_lmarr
Dim glf_l63_lmarr : glf_l63_lmarr = Array()
glf_lightMaps.Add "l63", glf_l63_lmarr
Dim glf_l64_lmarr : glf_l64_lmarr = Array()
glf_lightMaps.Add "l64", glf_l64_lmarr
Dim glf_l65_lmarr : glf_l65_lmarr = Array()
glf_lightMaps.Add "l65", glf_l65_lmarr
Dim glf_l66_lmarr : glf_l66_lmarr = Array()
glf_lightMaps.Add "l66", glf_l66_lmarr
Dim glf_l67_lmarr : glf_l67_lmarr = Array()
glf_lightMaps.Add "l67", glf_l67_lmarr
Dim glf_l68_lmarr : glf_l68_lmarr = Array()
glf_lightMaps.Add "l68", glf_l68_lmarr
Dim glf_l69_lmarr : glf_l69_lmarr = Array()
glf_lightMaps.Add "l69", glf_l69_lmarr
Dim glf_l70_lmarr : glf_l70_lmarr = Array()
glf_lightMaps.Add "l70", glf_l70_lmarr
Dim glf_l71_lmarr : glf_l71_lmarr = Array()
glf_lightMaps.Add "l71", glf_l71_lmarr
Dim glf_FL1_lmarr : glf_FL1_lmarr = Array(f_fl1_,p_fl1_)
glf_lightMaps.Add "FL1", glf_FL1_lmarr
Dim glf_FL2_lmarr : glf_FL2_lmarr = Array(f_fl2_,p_fl2_)
glf_lightMaps.Add "FL2", glf_FL2_lmarr
Dim glf_FL3_lmarr : glf_FL3_lmarr = Array(f_fl3_,p_fl3_)
glf_lightMaps.Add "FL3", glf_FL3_lmarr
Dim glf_FL4_lmarr : glf_FL4_lmarr = Array(f_fl4_,p_fl4_)
glf_lightMaps.Add "FL4", glf_FL4_lmarr
Dim glf_FL5_lmarr : glf_FL5_lmarr = Array(f_fl5_,p_fl5_)
glf_lightMaps.Add "FL5", glf_FL5_lmarr
Dim glf_SkillshotLight_lmarr : glf_SkillshotLight_lmarr = Array()
glf_lightMaps.Add "SkillshotLight", glf_SkillshotLight_lmarr
Dim glf_DeanLight1_lmarr : glf_DeanLight1_lmarr = Array()
glf_lightMaps.Add "DeanLight1", glf_DeanLight1_lmarr
Dim glf_DeanLight2_lmarr : glf_DeanLight2_lmarr = Array()
glf_lightMaps.Add "DeanLight2", glf_DeanLight2_lmarr
Dim glf_DeanLight3_lmarr : glf_DeanLight3_lmarr = Array()
glf_lightMaps.Add "DeanLight3", glf_DeanLight3_lmarr
Dim glf_DeanLight4_lmarr : glf_DeanLight4_lmarr = Array()
glf_lightMaps.Add "DeanLight4", glf_DeanLight4_lmarr
Dim glf_JessLight1_lmarr : glf_JessLight1_lmarr = Array()
glf_lightMaps.Add "JessLight1", glf_JessLight1_lmarr
Dim glf_JessLight2_lmarr : glf_JessLight2_lmarr = Array()
glf_lightMaps.Add "JessLight2", glf_JessLight2_lmarr
Dim glf_JessLight3_lmarr : glf_JessLight3_lmarr = Array()
glf_lightMaps.Add "JessLight3", glf_JessLight3_lmarr
Dim glf_JessLight4_lmarr : glf_JessLight4_lmarr = Array()
glf_lightMaps.Add "JessLight4", glf_JessLight4_lmarr
Dim glf_l72_lmarr : glf_l72_lmarr = Array()
glf_lightMaps.Add "l72", glf_l72_lmarr
Dim glf_l28_lmarr : glf_l28_lmarr = Array()
glf_lightMaps.Add "l28", glf_l28_lmarr
Dim glf_bg_logo_lmarr : glf_bg_logo_lmarr = Array()
glf_lightMaps.Add "bg_logo", glf_bg_logo_lmarr
Dim glf_bg_flash_lower_left_lmarr : glf_bg_flash_lower_left_lmarr = Array()
glf_lightMaps.Add "bg_flash_lower_left", glf_bg_flash_lower_left_lmarr
Dim glf_bg_flash_upper_left_lmarr : glf_bg_flash_upper_left_lmarr = Array()
glf_lightMaps.Add "bg_flash_upper_left", glf_bg_flash_upper_left_lmarr
Dim glf_bg_flash_upper_right_lmarr : glf_bg_flash_upper_right_lmarr = Array()
glf_lightMaps.Add "bg_flash_upper_right", glf_bg_flash_upper_right_lmarr
Dim glf_bg_flash_lower_right_lmarr : glf_bg_flash_lower_right_lmarr = Array()
glf_lightMaps.Add "bg_flash_lower_right", glf_bg_flash_lower_right_lmarr
Dim glf_gi025_lmarr : glf_gi025_lmarr = Array(lm_gi025_plastics)
glf_lightMaps.Add "gi025", glf_gi025_lmarr
Dim glf_gi027_lmarr : glf_gi027_lmarr = Array(lm_gi027_plastics)
glf_lightMaps.Add "gi027", glf_gi027_lmarr
Dim glf_Light001_lmarr : glf_Light001_lmarr = Array(lm_light001_backwall)
glf_lightMaps.Add "Light001", glf_Light001_lmarr
Dim glf_Light002_lmarr : glf_Light002_lmarr = Array(lm_light002_backwall)
glf_lightMaps.Add "Light002", glf_Light002_lmarr
Dim glf_Light003_lmarr : glf_Light003_lmarr = Array(lm_light003_backwall)
glf_lightMaps.Add "Light003", glf_Light003_lmarr
Dim glf_Light004_lmarr : glf_Light004_lmarr = Array(lm_light004_backwall)
glf_lightMaps.Add "Light004", glf_Light004_lmarr
Dim glf_Light005_lmarr : glf_Light005_lmarr = Array(lm_light005_backwall)
glf_lightMaps.Add "Light005", glf_Light005_lmarr
Dim glf_Light006_lmarr : glf_Light006_lmarr = Array(lm_light006_backwall)
glf_lightMaps.Add "Light006", glf_Light006_lmarr
Dim glf_Light007_lmarr : glf_Light007_lmarr = Array(lm_light007_backwall)
glf_lightMaps.Add "Light007", glf_Light007_lmarr
Dim glf_Light008_lmarr : glf_Light008_lmarr = Array(lm_light008_backwall)
glf_lightMaps.Add "Light008", glf_Light008_lmarr
Dim glf_Light009_lmarr : glf_Light009_lmarr = Array(lm_light009_backwall)
glf_lightMaps.Add "Light009", glf_Light009_lmarr
Dim glf_Light010_lmarr : glf_Light010_lmarr = Array(lm_light010_backwall)
glf_lightMaps.Add "Light010", glf_Light010_lmarr
Dim glf_Light011_lmarr : glf_Light011_lmarr = Array(lm_light011_backwall)
glf_lightMaps.Add "Light011", glf_Light011_lmarr
Dim glf_Light012_lmarr : glf_Light012_lmarr = Array(lm_light012_backwall)
glf_lightMaps.Add "Light012", glf_Light012_lmarr
Dim glf_gi053_lmarr : glf_gi053_lmarr = Array()
glf_lightMaps.Add "gi053", glf_gi053_lmarr
Dim glf_gi054_lmarr : glf_gi054_lmarr = Array()
glf_lightMaps.Add "gi054", glf_gi054_lmarr
Dim glf_gi055_lmarr : glf_gi055_lmarr = Array()
glf_lightMaps.Add "gi055", glf_gi055_lmarr
Dim glf_gi056_lmarr : glf_gi056_lmarr = Array()
glf_lightMaps.Add "gi056", glf_gi056_lmarr
Dim glf_gi057_lmarr : glf_gi057_lmarr = Array()
glf_lightMaps.Add "gi057", glf_gi057_lmarr
Dim glf_gi058_lmarr : glf_gi058_lmarr = Array()
glf_lightMaps.Add "gi058", glf_gi058_lmarr

glf_funcRefMap.Add "text_input: {action: ""left""}", "Glf_0"
glf_funcRefMap.Add "text_input: {action: ""right""}", "Glf_1"
glf_funcRefMap.Add "text_input: {action: ""select""}", "Glf_2"
glf_funcRefMap.Add "4000", "Glf_3"
glf_funcRefMap.Add "20000", "Glf_4"
glf_funcRefMap.Add "45000", "Glf_5"
glf_funcRefMap.Add "6000", "Glf_6"
glf_funcRefMap.Add "reset_complete{modes.attract.active==False}", "Glf_7"
glf_funcRefMap.Add "game_ended{modes.attract.active==False}", "Glf_8"
glf_funcRefMap.Add "mode_attract_started{modes.post_game.active == False}", "Glf_9"
glf_funcRefMap.Add "timer_attract_pulse_tick{devices.timers.attract_pulse.ticks == 1}", "Glf_10"
glf_funcRefMap.Add "timer_attract_pulse_tick{devices.timers.attract_pulse.ticks == 3}", "Glf_11"
glf_funcRefMap.Add "credits_added{device.timers.attract_insert_coins.ticks == 4}", "Glf_12"
glf_funcRefMap.Add "not_enough_credits{device.timers.attract_insert_coins.ticks == 4}", "Glf_13"
glf_funcRefMap.Add "s_right_flipper_active{device.timers.attract_insert_coins.ticks == 4}", "Glf_14"
glf_funcRefMap.Add "0", "Glf_15"
glf_funcRefMap.Add "-1", "Glf_16"
glf_funcRefMap.Add "6", "Glf_17"
glf_funcRefMap.Add "3", "Glf_18"
glf_funcRefMap.Add "4", "Glf_19"
glf_funcRefMap.Add "check_start_button{(machine.credits_whole_num >= 1 or machine.free_play == 1) and (game.num_players == 0 or (game.num_players < game.max_players and current_player.ball == 1))}", "Glf_20"
glf_funcRefMap.Add "check_start_button{(machine.credits_whole_num < 1 and machine.free_play == 0) or (game.num_players > 0 and (game.num_players >= game.max_players or current_player.ball > 1))}", "Glf_21"
glf_funcRefMap.Add "ball_ending{game.tilted == True}", "Glf_22"
glf_funcRefMap.Add "s_captive_ball_active{machine.captive_ball_captive == 0}", "Glf_23"
glf_funcRefMap.Add "s_captive_ball_active{machine.captive_returning == 1}", "Glf_24"
glf_funcRefMap.Add "mode_jd_multiball_started{current_player.shot_logan_qualify == 2}", "Glf_25"
glf_funcRefMap.Add "mode_dance_marathon_started{current_player.shot_logan_qualify == 2}", "Glf_26"
glf_funcRefMap.Add "mode_town_meeting_started{current_player.shot_logan_qualify == 2}", "Glf_27"
glf_funcRefMap.Add "mode_dinner_started{current_player.shot_logan_qualify == 2}", "Glf_28"
glf_funcRefMap.Add "mode_fd_punch_started{current_player.shot_logan_qualify == 2}", "Glf_29"
glf_funcRefMap.Add "mode_kims_antiques_started{current_player.shot_logan_qualify == 2}", "Glf_30"
glf_funcRefMap.Add "mode_lbtb_started{current_player.shot_logan_qualify == 2}", "Glf_31"
glf_funcRefMap.Add "ball_drain{machine.captive_ball_captive == 0 and current_player.llmb_shoot_again_active == 0}", "Glf_32"
glf_funcRefMap.Add "balldevice_scoop_ball_entered{modes.base.active == False}", "Glf_33"
glf_funcRefMap.Add "ball_starting{machine.captive_returning == 1 or machine.captive_ball_captive == 0}", "Glf_34"
glf_funcRefMap.Add "12", "Glf_35"
glf_funcRefMap.Add "1", "Glf_36"
glf_funcRefMap.Add "player_added{kwargs.num > 1}", "Glf_37"
glf_funcRefMap.Add "player_added{kwargs.num == 2}", "Glf_38"
glf_funcRefMap.Add "player_added{kwargs.num == 3}", "Glf_39"
glf_funcRefMap.Add "player_added{kwargs.num == 4}", "Glf_40"
glf_funcRefMap.Add "10", "Glf_41"
glf_funcRefMap.Add "score_5010:{src:glf_lastPinEvent}", "Glf_42"
glf_funcRefMap.Add "s_right_flipper_active{machine.plunger_has_ball == 1}", "Glf_44"
glf_funcRefMap.Add "s_left_flipper_active{machine.plunger_has_ball == 1}", "Glf_45"
glf_funcRefMap.Add "score_1010:{src:glf_lastPinEvent}", "Glf_46"
glf_funcRefMap.Add "score_2510:{src:glf_lastPinEvent}", "Glf_48"
glf_funcRefMap.Add "s_Trigger1_inactive{current_player.ball_just_started == 1}", "Glf_51"
glf_funcRefMap.Add "drop_target_drop1_down{modes.fd_punch.active==False}", "Glf_52"
glf_funcRefMap.Add "score_12500:{src:glf_lastPinEvent}", "Glf_53"
glf_funcRefMap.Add "score_20000:{src:glf_lastPinEvent}", "Glf_54"
glf_funcRefMap.Add "score_25000:{src:glf_lastPinEvent}", "Glf_55"
glf_funcRefMap.Add "bumper_score{current_player.kirk_super_bumpers == 0}", "Glf_56"
glf_funcRefMap.Add "bumper_score{current_player.kirk_super_bumpers == 1}", "Glf_58"
glf_funcRefMap.Add "score_15010:{src:glf_lastPinEvent}", "Glf_59"
glf_funcRefMap.Add "score_1510:{src:glf_lastPinEvent}", "Glf_62"
glf_funcRefMap.Add "score_10010:{src:glf_lastPinEvent}", "Glf_66"
glf_funcRefMap.Add "score_50000:{src:glf_lastPinEvent}", "Glf_68"
glf_funcRefMap.Add "timer_base_music_complete{modes.bonus.active == False and modes.dance_marathon.active == False and modes.town_meeting.active == False and modes.dinner.active == False and modes.fd_punch.active == False and modes.kims_antiques.active == False and modes.lbtb.active == False}", "Glf_70"
glf_funcRefMap.Add "lukes_mansion_hit{modes.fd_punch.active == False and modes.dinner.active == False}", "Glf_71"
glf_funcRefMap.Add "score_200000:{src:glf_lastPinEvent}", "Glf_72"
glf_funcRefMap.Add "2000", "Glf_73"
glf_funcRefMap.Add "200", "Glf_74"
glf_funcRefMap.Add "244.8", "Glf_75"
glf_funcRefMap.Add "51.293333", "Glf_76"
glf_funcRefMap.Add "36.506667", "Glf_77"
glf_funcRefMap.Add "188.866667", "Glf_78"
glf_funcRefMap.Add "53.04", "Glf_79"
glf_funcRefMap.Add "234.826667", "Glf_80"
glf_funcRefMap.Add "332.76", "Glf_81"
glf_funcRefMap.Add "grandparents_callout{modes.fd_punch.active==False and modes.dinner.active==False}", "Glf_82"
glf_funcRefMap.Add "diner_callout{modes.fd_punch.active==False}", "Glf_83"
glf_funcRefMap.Add "auto_fire_coil_bumper1_activate{modes.ll_multiball.active==False}", "Glf_84"
glf_funcRefMap.Add "auto_fire_coil_bumper5_activate{modes.ll_multiball.active==False}", "Glf_85"
glf_funcRefMap.Add "auto_fire_coil_top_sling_activate{modes.ll_multiball.active==False}", "Glf_86"
glf_funcRefMap.Add "auto_fire_coil_right_sling_activate{modes.lbtb.active==False}", "Glf_87"
glf_funcRefMap.Add "auto_fire_coil_left_sling_activate{modes.lbtb.active==False}", "Glf_88"
glf_funcRefMap.Add "mode_base_started{game.num_players > 1 and current_player.number == 1}", "Glf_89"
glf_funcRefMap.Add "mode_base_started{game.num_players > 1 and current_player.number == 2}", "Glf_90"
glf_funcRefMap.Add "mode_base_started{game.num_players > 1 and current_player.number == 3}", "Glf_91"
glf_funcRefMap.Add "mode_base_started{game.num_players > 1 and current_player.number == 4}", "Glf_92"
glf_funcRefMap.Add "15000", "Glf_93"
glf_funcRefMap.Add "5000", "Glf_94"
glf_funcRefMap.Add "3000", "Glf_95"
glf_funcRefMap.Add "game_end_pause_done{machine.game_modes_enabled == 1}", "Glf_96"
glf_funcRefMap.Add "s_right_magna_key_active{current_player.hs_input_ready == 1}", "Glf_97"
glf_funcRefMap.Add "s_plunger_key_active{current_player.hs_input_ready == 1}", "Glf_98"
glf_funcRefMap.Add "s_lockbar_key_active{current_player.hs_input_ready == 1}", "Glf_99"
glf_funcRefMap.Add "s_start_active{current_player.hs_input_ready == 1}", "Glf_100"
glf_funcRefMap.Add "text_inputted.1{machine.high_score_initials_chars == 3}", "Glf_101"
glf_funcRefMap.Add "text_input_high_score_complete:{text: machine.high_score_initials}", "Glf_102"
glf_funcRefMap.Add "high_score_enter_initials{machine.high_score_music_started == 0}", "Glf_104"
glf_funcRefMap.Add "text_inputted{machine.high_score_initials_chars < 3}", "Glf_105"
glf_funcRefMap.Add "players[0].score", "Glf_106"
glf_funcRefMap.Add "s_left_flipper_active.2{current_player.hs_input_ready == 1}", "Glf_107"
glf_funcRefMap.Add "s_right_flipper_active.2{current_player.hs_input_ready == 1}", "Glf_108"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 0}", "Glf_109"
glf_funcRefMap.Add "machine.high_score_initials & ""A""", "Glf_110"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 1}", "Glf_111"
glf_funcRefMap.Add "machine.high_score_initials & ""B""", "Glf_112"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 2}", "Glf_113"
glf_funcRefMap.Add "machine.high_score_initials & ""C""", "Glf_114"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 3}", "Glf_115"
glf_funcRefMap.Add "machine.high_score_initials & ""D""", "Glf_116"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 4}", "Glf_117"
glf_funcRefMap.Add "machine.high_score_initials & ""E""", "Glf_118"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 5}", "Glf_119"
glf_funcRefMap.Add "machine.high_score_initials & ""F""", "Glf_120"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 6}", "Glf_121"
glf_funcRefMap.Add "machine.high_score_initials & ""G""", "Glf_122"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 7}", "Glf_123"
glf_funcRefMap.Add "machine.high_score_initials & ""H""", "Glf_124"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 8}", "Glf_125"
glf_funcRefMap.Add "machine.high_score_initials & ""I""", "Glf_126"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 9}", "Glf_127"
glf_funcRefMap.Add "machine.high_score_initials & ""J""", "Glf_128"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 10}", "Glf_129"
glf_funcRefMap.Add "machine.high_score_initials & ""K""", "Glf_130"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 11}", "Glf_131"
glf_funcRefMap.Add "machine.high_score_initials & ""L""", "Glf_132"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 12}", "Glf_133"
glf_funcRefMap.Add "machine.high_score_initials & ""M""", "Glf_134"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 13}", "Glf_135"
glf_funcRefMap.Add "machine.high_score_initials & ""N""", "Glf_136"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 14}", "Glf_137"
glf_funcRefMap.Add "machine.high_score_initials & ""O""", "Glf_138"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 15}", "Glf_139"
glf_funcRefMap.Add "machine.high_score_initials & ""P""", "Glf_140"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 16}", "Glf_141"
glf_funcRefMap.Add "machine.high_score_initials & ""Q""", "Glf_142"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 17}", "Glf_143"
glf_funcRefMap.Add "machine.high_score_initials & ""R""", "Glf_144"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 18}", "Glf_145"
glf_funcRefMap.Add "machine.high_score_initials & ""S""", "Glf_146"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 19}", "Glf_147"
glf_funcRefMap.Add "machine.high_score_initials & ""T""", "Glf_148"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 20}", "Glf_149"
glf_funcRefMap.Add "machine.high_score_initials & ""U""", "Glf_150"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 21}", "Glf_151"
glf_funcRefMap.Add "machine.high_score_initials & ""V""", "Glf_152"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 22}", "Glf_153"
glf_funcRefMap.Add "machine.high_score_initials & ""W""", "Glf_154"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 23}", "Glf_155"
glf_funcRefMap.Add "machine.high_score_initials & ""X""", "Glf_156"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 24}", "Glf_157"
glf_funcRefMap.Add "machine.high_score_initials & ""Y""", "Glf_158"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 25}", "Glf_159"
glf_funcRefMap.Add "machine.high_score_initials & ""Z""", "Glf_160"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 26}", "Glf_161"
glf_funcRefMap.Add "machine.high_score_initials & ""0""", "Glf_162"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 27}", "Glf_163"
glf_funcRefMap.Add "machine.high_score_initials & ""1""", "Glf_164"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 28}", "Glf_165"
glf_funcRefMap.Add "machine.high_score_initials & ""2""", "Glf_166"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 29}", "Glf_167"
glf_funcRefMap.Add "machine.high_score_initials & ""3""", "Glf_168"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 30}", "Glf_169"
glf_funcRefMap.Add "machine.high_score_initials & ""4""", "Glf_170"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 31}", "Glf_171"
glf_funcRefMap.Add "machine.high_score_initials & ""5""", "Glf_172"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 32}", "Glf_173"
glf_funcRefMap.Add "machine.high_score_initials & ""6""", "Glf_174"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 33}", "Glf_175"
glf_funcRefMap.Add "machine.high_score_initials & ""7""", "Glf_176"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 34}", "Glf_177"
glf_funcRefMap.Add "machine.high_score_initials & ""8""", "Glf_178"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 35}", "Glf_179"
glf_funcRefMap.Add "machine.high_score_initials & ""9""", "Glf_180"
glf_funcRefMap.Add "text_inputted.3{(((machine.high_score_initials_index Mod 37) + 37) Mod 37) == 36}", "Glf_181"
glf_funcRefMap.Add "machine.high_score_initials & ""_""", "Glf_182"
glf_funcRefMap.Add """""", "Glf_183"
glf_funcRefMap.Add "{kwargs.player_num}", "Glf_184"
glf_funcRefMap.Add "60", "Glf_185"
glf_funcRefMap.Add "5", "Glf_186"
glf_funcRefMap.Add "current_player.bonus_x * 1000", "Glf_187"
glf_funcRefMap.Add "7500", "Glf_188"
glf_funcRefMap.Add "1000", "Glf_189"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""switches""}", "Glf_190"
glf_funcRefMap.Add "show_bonus_slide:{text:""BONUS "" & current_player.bonus_x & ""x"",score:current_player.bonus_x * BonusMultiplierFactor * current_player.total_switches_hit}", "Glf_191"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""coffee""}", "Glf_192"
glf_funcRefMap.Add "show_bonus_slide:{text:""COFFEE COFFEE COFFEE"",score:current_player.bumper_count & "" CUPS x "" & BonusBumperFactor}", "Glf_193"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""diners""}", "Glf_194"
glf_funcRefMap.Add "show_bonus_slide:{text:""LUKE'S DINER"",score:current_player.diner_count & "" MEALS x "" & BonusDinerFactor}", "Glf_195"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""grandparents""}", "Glf_196"
glf_funcRefMap.Add "show_bonus_slide:{text:""GRANDPARENTS"",score:current_player.grandparents_count & "" VISITS x "" & BonusGrandparentsFactor}", "Glf_197"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""talking""}", "Glf_198"
glf_funcRefMap.Add "show_bonus_slide:{text:""FAST TALKING"",score:current_player.spinner_count & "" QUIPS x "" & BonusSpinnerFactor}", "Glf_199"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""held""}", "Glf_200"
glf_funcRefMap.Add "show_bonus_slide:{text:""BONUS HELD"",score:current_player.bonus_x * BonusMultiplierFactor * current_player.bonus_held_total}", "Glf_201"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""dm""}", "Glf_202"
glf_funcRefMap.Add "show_bonus_slide:{text:""DANCE MARATHON"",score:current_player.mode_dance_marathon_score}", "Glf_203"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""tm""}", "Glf_204"
glf_funcRefMap.Add "show_bonus_slide:{text:""TOWN MEETING"",score:current_player.mode_town_meeting_score}", "Glf_205"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""lbtb""}", "Glf_206"
glf_funcRefMap.Add "show_bonus_slide:{text:""LUKE BREAKS THE BELLS"",score:current_player.mode_lbtb_score}", "Glf_207"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""kims_antiques""}", "Glf_208"
glf_funcRefMap.Add "show_bonus_slide:{text:""KIM'S ANTIQUES"",score:current_player.mode_kims_antiques_score}", "Glf_209"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""dinner""}", "Glf_210"
glf_funcRefMap.Add "show_bonus_slide:{text:""FRIDAY NIGHT DINNER"",score:current_player.mode_dinner_score}", "Glf_211"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""fd_punch""}", "Glf_212"
glf_funcRefMap.Add "show_bonus_slide:{text:""FOUNDER'S DAY PUNCH"",score:current_player.mode_fd_punch_score}", "Glf_213"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""total"" && current_player.bonus_skip == 0}", "Glf_214"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""total"" && current_player.bonus_skip == 1}", "Glf_215"
glf_funcRefMap.Add "play_bonus_show1{current_player.mode_llmb_score > 0 && current_player.bonus_skip == 0}", "Glf_216"
glf_funcRefMap.Add "play_bonus_show1{current_player.mode_llmb_score == 0 && current_player.bonus_skip == 0}", "Glf_217"
glf_funcRefMap.Add "show_bonus_slide:{text:""LOCK-AWAY LOGAN"",score:current_player.mode_llmb_score}", "Glf_218"
glf_funcRefMap.Add "play_bonus_show2{current_player.mode_jdmb_score > 0 && current_player.bonus_skip == 0}", "Glf_219"
glf_funcRefMap.Add "play_bonus_show2{current_player.mode_jdmb_score == 0 && current_player.bonus_skip == 0}", "Glf_220"
glf_funcRefMap.Add "show_bonus_slide:{text:""JESS & DEAN"" & Chr(58) & "" TO THE DEATH"",score:current_player.mode_jdmb_score}", "Glf_221"
glf_funcRefMap.Add "play_bonus_show3{current_player.bonus_total > 0 && current_player.bonus_skip == 0}", "Glf_222"
glf_funcRefMap.Add "play_bonus_show3{current_player.bonus_total == 0 && current_player.bonus_skip == 0}", "Glf_223"
glf_funcRefMap.Add "show_bonus_slide:{text:""TOTAL BONUS"",score:current_player.bonus_total}", "Glf_224"
glf_funcRefMap.Add "timer_bonus_skip_complete{current_player.bonus_counted == 1}", "Glf_225"
glf_funcRefMap.Add "bonus_entry{kwargs.entry == ""total""}", "Glf_226"
glf_funcRefMap.Add "kwargs.score", "Glf_227"
glf_funcRefMap.Add "mode_bonus_stopping{current_player.sookie_bonus_held == 0}", "Glf_228"
glf_funcRefMap.Add "mode_bonus_stopping{current_player.sookie_bonus_held == 1}", "Glf_229"
glf_funcRefMap.Add "current_player.total_switches_hit", "Glf_230"
glf_funcRefMap.Add "mode_skillshots_stopped{machine.game_modes_enabled == 1}", "Glf_231"
glf_funcRefMap.Add "mode_jd_multiball_qualify_started{current_player.is_lock_qualified == 0}", "Glf_232"
glf_funcRefMap.Add "mode_jd_multiball_qualify_started{current_player.is_lock_qualified == 1}", "Glf_233"
glf_funcRefMap.Add "s_lock3_trigger_active{current_player.multiball_lock_locked_balls == 2}", "Glf_234"
glf_funcRefMap.Add "score_250000:{src:glf_lastPinEvent}", "Glf_235"
glf_funcRefMap.Add "multiball_lock_multiball_lock_locked_ball{kwargs.total_balls_locked == 1}", "Glf_236"
glf_funcRefMap.Add "multiball_lock_multiball_lock_locked_ball{kwargs.total_balls_locked == 2}", "Glf_237"
glf_funcRefMap.Add "s_sw7_active{current_player.shot_bonus_lane_7 == 0}", "Glf_238"
glf_funcRefMap.Add "s_sw7_active{current_player.shot_bonus_lane_7 == 1}", "Glf_239"
glf_funcRefMap.Add "s_sw8_active{current_player.shot_bonus_lane_8 == 0}", "Glf_240"
glf_funcRefMap.Add "s_sw8_active{current_player.shot_bonus_lane_8 == 1}", "Glf_241"
glf_funcRefMap.Add "s_sw9_active{current_player.shot_bonus_lane_9 == 0}", "Glf_242"
glf_funcRefMap.Add "s_sw9_active{current_player.shot_bonus_lane_9 == 1}", "Glf_243"
glf_funcRefMap.Add "mode_base_started{machine.game_modes_enabled == 1}", "Glf_244"
glf_funcRefMap.Add "mode_ll_multiball_qualify_started{machine.captive_ball_captive == 1}", "Glf_245"
glf_funcRefMap.Add "mode_ll_multiball_qualify_started{machine.captive_ball_captive == 0}", "Glf_246"
glf_funcRefMap.Add "mode_ll_multiball_qualify_started{current_player.shot_logan_qualify == 2}", "Glf_247"
glf_funcRefMap.Add "mode_ll_multiball_qualify_started{current_player.shot_logan_qualify == 3 and device.ball_holds.captive_ramp_kicker_hold.balls_held == 0}", "Glf_248"
glf_funcRefMap.Add "mode_ll_multiball_qualify_started{device.ball_holds.captive_ramp_kicker_hold.balls_held == 1 and current_player.ball_just_started == 0}", "Glf_249"
glf_funcRefMap.Add "mode_base_stopping{device.ball_holds.captive_ramp_kicker_hold.balls_held == 1}", "Glf_250"
glf_funcRefMap.Add "s_CaptiveRampKicker_active{machine.captive_ball_captive == 1}", "Glf_251"
glf_funcRefMap.Add "s_captive_ball_active{current_player.logan_cooldown_active == 0 and current_player.ball_just_started == 0 and machine.captive_ball_captive == 1 and machine.captive_returning == 0}", "Glf_252"
glf_funcRefMap.Add "logan_captive_ball_hit{current_player.shot_logan_qualify < 2}", "Glf_254"
glf_funcRefMap.Add "logan_captive_ball_hit{current_player.shot_logan_qualify == 0}", "Glf_255"
glf_funcRefMap.Add "logan_captive_ball_hit{current_player.shot_logan_qualify == 1}", "Glf_256"
glf_funcRefMap.Add "2", "Glf_257"
glf_funcRefMap.Add "sookie_lit:{light:1}", "Glf_258"
glf_funcRefMap.Add "sookie_lit:{light:2}", "Glf_259"
glf_funcRefMap.Add "sookie_lit:{light:3}", "Glf_260"
glf_funcRefMap.Add "sookie_lit{kwargs.light == 3}", "Glf_261"
glf_funcRefMap.Add "s_DropTargetKicker_active{current_player.sookie_reward_ready == 1}", "Glf_262"
glf_funcRefMap.Add "kirk_lit:{light:1}", "Glf_263"
glf_funcRefMap.Add "kirk_lit:{light:2}", "Glf_264"
glf_funcRefMap.Add "kirk_lit:{light:3}", "Glf_265"
glf_funcRefMap.Add "kirk_lit{kwargs.light == 3}", "Glf_266"
glf_funcRefMap.Add "s_DropTargetKicker_active{current_player.kirk_reward_ready == 1 and current_player.sookie_reward_ready == 0}", "Glf_267"
glf_funcRefMap.Add "lane_lit:{light:1}", "Glf_268"
glf_funcRefMap.Add "lane_lit:{light:2}", "Glf_269"
glf_funcRefMap.Add "lane_lit:{light:3}", "Glf_270"
glf_funcRefMap.Add "lane_lit{kwargs.light == 3}", "Glf_271"
glf_funcRefMap.Add "s_DropTargetKicker_active{current_player.lane_reward_ready == 1 and current_player.sookie_reward_ready == 0 and current_player.kirk_reward_ready == 0}", "Glf_272"
glf_funcRefMap.Add "paris_lit:{light:1}", "Glf_273"
glf_funcRefMap.Add "paris_lit:{light:2}", "Glf_274"
glf_funcRefMap.Add "paris_lit:{light:3}", "Glf_275"
glf_funcRefMap.Add "paris_lit{kwargs.light == 3}", "Glf_276"
glf_funcRefMap.Add "s_DropTargetKicker_active{current_player.paris_reward_ready == 1 and current_player.sookie_reward_ready == 0 and current_player.kirk_reward_ready == 0 and current_player.lane_reward_ready == 0}", "Glf_277"
glf_funcRefMap.Add "paris_reward_collected{modes.kims_antiques.active == False}", "Glf_278"
glf_funcRefMap.Add "sookie_lit{kwargs.light < 3}", "Glf_279"
glf_funcRefMap.Add "kirk_lit{kwargs.light < 3}", "Glf_280"
glf_funcRefMap.Add "lane_lit{kwargs.light < 3}", "Glf_281"
glf_funcRefMap.Add "paris_lit{kwargs.light < 3}", "Glf_282"
glf_funcRefMap.Add "character_reward_update{current_player.sookie_reward_ready == 0 and current_player.kirk_reward_ready == 0 and current_player.lane_reward_ready == 0 and current_player.paris_reward_ready == 0}", "Glf_283"
glf_funcRefMap.Add "character_reward_update{current_player.sookie_reward_ready == 1}", "Glf_284"
glf_funcRefMap.Add "character_reward_update{current_player.kirk_reward_ready == 1 and current_player.sookie_reward_ready == 0}", "Glf_285"
glf_funcRefMap.Add "character_reward_update{current_player.lane_reward_ready == 1 and current_player.sookie_reward_ready == 0 and current_player.kirk_reward_ready == 0}", "Glf_286"
glf_funcRefMap.Add "character_reward_update{current_player.paris_reward_ready == 1 and current_player.sookie_reward_ready == 0 and current_player.kirk_reward_ready == 0 and current_player.lane_reward_ready == 0}", "Glf_287"
glf_funcRefMap.Add "sookie_lit{kwargs.light == 1}", "Glf_288"
glf_funcRefMap.Add "sookie_lit{kwargs.light == 2}", "Glf_289"
glf_funcRefMap.Add "50", "Glf_290"
glf_funcRefMap.Add "kirk_lit{kwargs.light == 1}", "Glf_291"
glf_funcRefMap.Add "kirk_lit{kwargs.light == 2}", "Glf_292"
glf_funcRefMap.Add "lane_lit{kwargs.light == 1}", "Glf_293"
glf_funcRefMap.Add "lane_lit{kwargs.light == 2}", "Glf_294"
glf_funcRefMap.Add "paris_lit{kwargs.light == 1}", "Glf_295"
glf_funcRefMap.Add "paris_lit{kwargs.light == 2}", "Glf_296"
glf_funcRefMap.Add "new_ball_started{machine.game_modes_enabled == 1}", "Glf_297"
glf_funcRefMap.Add "mode_skillshots_started{current_player.ball_just_started == 1}", "Glf_298"
glf_funcRefMap.Add "mode_skillshots_started{current_player.ball_just_started == 0}", "Glf_299"
glf_funcRefMap.Add "balldevice_scoop_ball_entered{current_player.ss1_started == 1}", "Glf_300"
glf_funcRefMap.Add "ss_achieved:{points:750000}", "Glf_301"
glf_funcRefMap.Add "balldevice_scoop_ball_entered{current_player.ss1_started == 0}", "Glf_302"
glf_funcRefMap.Add "ss_achieved:{points:200000}", "Glf_303"
glf_funcRefMap.Add "s_sw7_active{current_player.shot_ss_bonus_lane_7 == 1}", "Glf_304"
glf_funcRefMap.Add "ss_achieved:{points:400000}", "Glf_305"
glf_funcRefMap.Add "s_sw8_active{current_player.shot_ss_bonus_lane_8 == 1}", "Glf_306"
glf_funcRefMap.Add "s_sw9_active{current_player.shot_ss_bonus_lane_9 == 1}", "Glf_308"
glf_funcRefMap.Add "score_750000:{src:glf_lastPinEvent}", "Glf_310"
glf_funcRefMap.Add "score_400000:{src:glf_lastPinEvent}", "Glf_312"
glf_funcRefMap.Add "light_ss_bonus_lane_7{current_player.shot_bonus_lane_7 == 0}", "Glf_313"
glf_funcRefMap.Add "light_ss_bonus_lane_8{current_player.shot_bonus_lane_8 == 0}", "Glf_314"
glf_funcRefMap.Add "light_ss_bonus_lane_9{current_player.shot_bonus_lane_9 == 0}", "Glf_315"
glf_funcRefMap.Add "check_choose_new_minigame{modes.bonus.active == False and current_player.shot_logan_light == 0 and modes.jd_multiball.active == False}", "Glf_316"
glf_funcRefMap.Add "check_minigame{current_player.shot_logan_light == 1}", "Glf_317"
glf_funcRefMap.Add "check_minigame{current_player.shot_dance_marathon_minigame != 1 and current_player.shot_town_meeting_minigame != 1 and current_player.shot_dinner_minigame != 1 and current_player.shot_kims_antiques_minigame != 1 and current_player.shot_lbtb_minigame != 1 and current_player.shot_fd_punch_minigame != 1 and current_player.shot_logan_light != 1}", "Glf_318"
glf_funcRefMap.Add "check_minigame{current_player.shot_dance_marathon_minigame == 1 and current_player.shot_logan_light == 0 and modes.ll_multiball.active == False and modes.jd_multiball.active == False}", "Glf_319"
glf_funcRefMap.Add "clear_selected_minigame{current_player.shot_dance_marathon_minigame == 1}", "Glf_320"
glf_funcRefMap.Add "check_minigame{current_player.shot_town_meeting_minigame == 1 and current_player.shot_logan_light == 0 and modes.ll_multiball.active == False and modes.jd_multiball.active == False}", "Glf_321"
glf_funcRefMap.Add "clear_selected_minigame{current_player.shot_town_meeting_minigame == 1}", "Glf_322"
glf_funcRefMap.Add "check_minigame{current_player.shot_dinner_minigame == 1 and current_player.shot_logan_light == 0 and modes.ll_multiball.active == False and modes.jd_multiball.active == False}", "Glf_323"
glf_funcRefMap.Add "clear_selected_minigame{current_player.shot_dinner_minigame == 1}", "Glf_324"
glf_funcRefMap.Add "check_minigame{current_player.shot_kims_antiques_minigame == 1 and current_player.shot_logan_light == 0 and modes.ll_multiball.active == False and modes.jd_multiball.active == False}", "Glf_325"
glf_funcRefMap.Add "clear_selected_minigame{current_player.shot_kims_antiques_minigame == 1}", "Glf_326"
glf_funcRefMap.Add "check_minigame{current_player.shot_lbtb_minigame == 1 and current_player.shot_logan_light == 0 and modes.ll_multiball.active == False and modes.jd_multiball.active == False}", "Glf_327"
glf_funcRefMap.Add "clear_selected_minigame{current_player.shot_lbtb_minigame == 1}", "Glf_328"
glf_funcRefMap.Add "check_minigame{current_player.shot_fd_punch_minigame == 1 and current_player.shot_logan_light == 0 and modes.ll_multiball.active == False and modes.jd_multiball.active == False}", "Glf_329"
glf_funcRefMap.Add "clear_selected_minigame{current_player.shot_fd_punch_minigame == 1}", "Glf_330"
glf_funcRefMap.Add "dance_marathon_minigame_lit{current_player.shot_dance_marathon_minigame == 0}", "Glf_331"
glf_funcRefMap.Add "town_meeting_minigame_lit{current_player.shot_town_meeting_minigame == 0}", "Glf_332"
glf_funcRefMap.Add "dinner_minigame_lit{current_player.shot_dinner_minigame == 0}", "Glf_333"
glf_funcRefMap.Add "kims_antiques_minigame_lit{current_player.shot_kims_antiques_minigame == 0}", "Glf_334"
glf_funcRefMap.Add "lbtb_minigame_lit{current_player.shot_lbtb_minigame == 0}", "Glf_335"
glf_funcRefMap.Add "fd_punch_minigame_lit{current_player.shot_fd_punch_minigame == 0}", "Glf_336"
glf_funcRefMap.Add "mode_base_stopping{current_player.shot_llmb_minigame == 1}", "Glf_337"
glf_funcRefMap.Add "check_eb{current_player.extra_balls == 0}", "Glf_338"
glf_funcRefMap.Add "check_eb{current_player.extra_balls > 0}", "Glf_339"
glf_funcRefMap.Add "s_complete_right_ramp_active{current_player.shot_eb_ready == 1}", "Glf_340"
glf_funcRefMap.Add "score_100000:{src:glf_lastPinEvent}", "Glf_341"
glf_funcRefMap.Add "eb_now_lit{current_player.extra_ball_eb_awarded < 3}", "Glf_342"
glf_funcRefMap.Add "ball_started{machine.game_modes_enabled == 1}", "Glf_343"
glf_funcRefMap.Add "score_150000:{src:glf_lastPinEvent}", "Glf_344"
glf_funcRefMap.Add "s_complete_right_ramp_active{current_player.shot_ramp == 1}", "Glf_345"
glf_funcRefMap.Add "mode_score_deferred:{points:250000,src:glf_lastPinEvent}", "Glf_346"
glf_funcRefMap.Add "mode_score_deferred:{points:1250000,src:glf_lastPinEvent}", "Glf_347"
glf_funcRefMap.Add "mode_score_deferred:{points:100000,src:glf_lastPinEvent}", "Glf_348"
glf_funcRefMap.Add "mode_score_deferred:{points:500000,src:glf_lastPinEvent}", "Glf_349"
glf_funcRefMap.Add "timer_dm_intro_delay_tick{device.timers.dm_intro_delay.ticks == 27}", "Glf_350"
glf_funcRefMap.Add "play_dance_marathon_mode_slide:{text:""DANCE MARATHON"",instructions:""HIT FLASHING SHOTS TO SCORE""}", "Glf_351"
glf_funcRefMap.Add "500000", "Glf_352"
glf_funcRefMap.Add "100000", "Glf_353"
glf_funcRefMap.Add "{current_player.mode_dance_marathon_score}", "Glf_354"
glf_funcRefMap.Add "60 + current_player.lane_extra_mode_time", "Glf_355"
glf_funcRefMap.Add "kwargs.ticks_remaining", "Glf_356"
glf_funcRefMap.Add "250000", "Glf_357"
glf_funcRefMap.Add "1250000", "Glf_358"
glf_funcRefMap.Add "28", "Glf_359"
glf_funcRefMap.Add "skip_minigame_intro{device.timers.dm_intro_delay.ticks > 0}", "Glf_360"
glf_funcRefMap.Add "15", "Glf_361"
glf_funcRefMap.Add "dm_first_shot_hit{current_player.shot_dm_captive == 1}", "Glf_362"
glf_funcRefMap.Add "dm_first_shot_hit{current_player.shot_dm_right_spinner == 1}", "Glf_363"
glf_funcRefMap.Add "dm_first_shot_hit{current_player.shot_dm_hidden_kicker == 1}", "Glf_364"
glf_funcRefMap.Add "dm_first_shot_hit{current_player.shot_dm_drop_target_kicker == 1}", "Glf_365"
glf_funcRefMap.Add "dm_first_shot_hit{current_player.shot_dm_left_orbit == 1}", "Glf_366"
glf_funcRefMap.Add "dm_first_shot_hit{current_player.shot_dm_right_orbit == 1}", "Glf_367"
glf_funcRefMap.Add "dm_first_shot_hit{current_player.shot_dm_right_ramp == 1}", "Glf_368"
glf_funcRefMap.Add "dm_first_shot_hit{current_player.shot_dm_left_ramp == 1}", "Glf_369"
glf_funcRefMap.Add "play_town_meeting_mode_slide:{text:""TOWN MEETING"",instructions:""HIT FLASHING SHOTS TO SCORE""}", "Glf_372"
glf_funcRefMap.Add "mode_score_deferred:{points:750000,src:glf_lastPinEvent}", "Glf_374"
glf_funcRefMap.Add "skip_minigame_intro{device.timers.town_meeting_intro_delay.ticks > 0}", "Glf_375"
glf_funcRefMap.Add "7", "Glf_376"
glf_funcRefMap.Add "20", "Glf_377"
glf_funcRefMap.Add "{current_player.mode_town_meeting_score}", "Glf_378"
glf_funcRefMap.Add "750000", "Glf_379"
glf_funcRefMap.Add "mode_score_deferred:{points:1000000,src:glf_lastPinEvent}", "Glf_381"
glf_funcRefMap.Add "mode_score_deferred:{points:1500000,src:glf_lastPinEvent}", "Glf_382"
glf_funcRefMap.Add "play_dinner_mode_slide:{text:""FRIDAY NIGHT DINNER"",instructions:""SHOOT ORBITS TO SCORE""}", "Glf_384"
glf_funcRefMap.Add "9", "Glf_386"
glf_funcRefMap.Add "skip_minigame_intro{device.timers.dinner_intro_delay.ticks > 0}", "Glf_387"
glf_funcRefMap.Add "{current_player.mode_dinner_score}", "Glf_388"
glf_funcRefMap.Add "1000000", "Glf_389"
glf_funcRefMap.Add "1500000", "Glf_390"
glf_funcRefMap.Add "play_fd_punch_mode_slide:{text:""FOUNDER'S DAY PUNCH"",instructions:""SHOOT LUKE'S OR MANSION TO SCORE""}", "Glf_393"
glf_funcRefMap.Add "s_complete_left_ramp_active{current_player.fd_punch_jackpot_shot == 0}", "Glf_397"
glf_funcRefMap.Add "s_complete_right_ramp_active{current_player.fd_punch_jackpot_shot == 1}", "Glf_398"
glf_funcRefMap.Add "s_VUK1_active{current_player.fd_punch_jackpot_shot == 2}", "Glf_399"
glf_funcRefMap.Add "s_DropTargetKicker_active{current_player.fd_punch_jackpot_shot == 3}", "Glf_400"
glf_funcRefMap.Add "s_HiddenUpperRightKicker_active{current_player.fd_punch_jackpot_shot == 4}", "Glf_401"
glf_funcRefMap.Add "s_captive_ball_active{current_player.fd_punch_jackpot_shot == 5}", "Glf_402"
glf_funcRefMap.Add "scoop_eject_show_complete{current_player.fd_punch_jackpot_shot >= 0}", "Glf_403"
glf_funcRefMap.Add "skip_minigame_intro{device.timers.fd_punch_intro_delay.ticks > 0}", "Glf_404"
glf_funcRefMap.Add "{current_player.mode_fd_punch_score}", "Glf_405"
glf_funcRefMap.Add "play_kims_antiques_mode_slide:{text:""AVOID MS. KIM"",instructions:""3X SCORING - RIGHT RAMP JACKPOT""}", "Glf_409"
glf_funcRefMap.Add "timer_move_miss_kim_tick{kwargs.ticks == 1 && current_player.kims_warning_active == 0}", "Glf_411"
glf_funcRefMap.Add "kims_antiques_right_ramp_unlit_hit{current_player.shot_kims_jackpot == 1}", "Glf_412"
glf_funcRefMap.Add "kims_antiques_right_ramp_warning_hit{current_player.shot_kims_jackpot == 1}", "Glf_413"
glf_funcRefMap.Add "skip_minigame_intro{device.timers.kims_antiques_intro_delay.ticks > 0}", "Glf_414"
glf_funcRefMap.Add "{current_player.mode_kims_antiques_score}", "Glf_415"
glf_funcRefMap.Add "mode_kims_antiques_stopping{current_player.paris_2x_active == 0}", "Glf_416"
glf_funcRefMap.Add "mode_kims_antiques_stopping{current_player.paris_2x_active == 1}", "Glf_417"
glf_funcRefMap.Add "warn_kims_antiques_left_ramp{current_player.shot_kims_antiques_left_ramp != 2}", "Glf_418"
glf_funcRefMap.Add "warn_kims_antiques_right_ramp{current_player.shot_kims_antiques_right_ramp != 2}", "Glf_419"
glf_funcRefMap.Add "warn_kims_antiques_captive{current_player.shot_kims_antiques_captive != 2}", "Glf_420"
glf_funcRefMap.Add "warn_kims_antiques_scoop{current_player.shot_kims_antiques_scoop != 2}", "Glf_421"
glf_funcRefMap.Add "warn_kims_antiques_orbit_left{current_player.shot_kims_antiques_orbit_left != 2}", "Glf_422"
glf_funcRefMap.Add "warn_kims_antiques_orbit_right{current_player.shot_kims_antiques_orbit_right != 2}", "Glf_423"
glf_funcRefMap.Add "set_miss_kim{current_player.shot_kims_antiques_left_ramp == 1}", "Glf_424"
glf_funcRefMap.Add "clear_miss_kim{current_player.shot_kims_antiques_left_ramp == 2}", "Glf_425"
glf_funcRefMap.Add "set_miss_kim{current_player.shot_kims_antiques_right_ramp == 1}", "Glf_426"
glf_funcRefMap.Add "clear_miss_kim{current_player.shot_kims_antiques_right_ramp == 2}", "Glf_427"
glf_funcRefMap.Add "set_miss_kim{current_player.shot_kims_antiques_captive == 1}", "Glf_428"
glf_funcRefMap.Add "clear_miss_kim{current_player.shot_kims_antiques_captive == 2}", "Glf_429"
glf_funcRefMap.Add "set_miss_kim{current_player.shot_kims_antiques_scoop == 1}", "Glf_430"
glf_funcRefMap.Add "clear_miss_kim{current_player.shot_kims_antiques_scoop == 2}", "Glf_431"
glf_funcRefMap.Add "set_miss_kim{current_player.shot_kims_antiques_orbit_left == 1}", "Glf_432"
glf_funcRefMap.Add "clear_miss_kim{current_player.shot_kims_antiques_orbit_left == 2}", "Glf_433"
glf_funcRefMap.Add "set_miss_kim{current_player.shot_kims_antiques_orbit_right == 1}", "Glf_434"
glf_funcRefMap.Add "clear_miss_kim{current_player.shot_kims_antiques_orbit_right == 2}", "Glf_435"
glf_funcRefMap.Add "play_lbtb_mode_slide:{text:""LUKE BREAKS THE BELLS!"",instructions:""BREAK BELLS TO SCORE""}", "Glf_437"
glf_funcRefMap.Add "drop_target_drop3_down{current_player.bells_not_hit == 0}", "Glf_440"
glf_funcRefMap.Add "drop_target_drop4_down{current_player.bells_not_hit == 0}", "Glf_441"
glf_funcRefMap.Add "drop_target_drop5_down{current_player.bells_not_hit == 0}", "Glf_442"
glf_funcRefMap.Add "drop_target_drop6_down{current_player.bells_not_hit == 0}", "Glf_443"
glf_funcRefMap.Add "drop_target_drop7_down{current_player.bells_not_hit == 0}", "Glf_444"
glf_funcRefMap.Add "drop_target_drop8_down{current_player.bells_not_hit == 0}", "Glf_445"
glf_funcRefMap.Add "11.5", "Glf_446"
glf_funcRefMap.Add "skip_minigame_intro{device.timers.lbtb_intro_delay.ticks > 0}", "Glf_447"
glf_funcRefMap.Add "drop3_reset{device.drop_targets.drop3.state == 1}", "Glf_448"
glf_funcRefMap.Add "drop4_reset{device.drop_targets.drop4.state == 1}", "Glf_449"
glf_funcRefMap.Add "drop5_reset{device.drop_targets.drop5.state == 1}", "Glf_450"
glf_funcRefMap.Add "drop6_reset{device.drop_targets.drop6.state == 1}", "Glf_451"
glf_funcRefMap.Add "drop7_reset{device.drop_targets.drop7.state == 1}", "Glf_452"
glf_funcRefMap.Add "drop8_reset{device.drop_targets.drop8.state == 1}", "Glf_453"
glf_funcRefMap.Add "{current_player.mode_lbtb_score}", "Glf_454"
glf_funcRefMap.Add "play_llmb_mode_slide:{text:""LOCK-AWAY LOGAN"",instructions:""HIT BUMPERS TO BASH LOGAN""}", "Glf_455"
glf_funcRefMap.Add "logan_bumper_hit{current_player.kirk_super_bumpers == 0}", "Glf_456"
glf_funcRefMap.Add "score_50000_flat:{src:glf_lastPinEvent}", "Glf_457"
glf_funcRefMap.Add "logan_bumper_hit{current_player.kirk_super_bumpers == 1}", "Glf_458"
glf_funcRefMap.Add "score_150000_flat:{src:glf_lastPinEvent}", "Glf_459"
glf_funcRefMap.Add "score_7500000_flat:{src:glf_lastPinEvent}", "Glf_460"
glf_funcRefMap.Add "play_llmb_mode_slide:{text:""LOCK-AWAY LOGAN"",instructions:""LOCK-AWAY LOGAN IN THE SCOOP""}", "Glf_461"
glf_funcRefMap.Add "auto_fire_coil_bumper1_activate{current_player.shot_win_logan_light==0}", "Glf_463"
glf_funcRefMap.Add "auto_fire_coil_bumper5_activate{current_player.shot_win_logan_light==0}", "Glf_464"
glf_funcRefMap.Add "auto_fire_coil_top_sling_activate{current_player.shot_win_logan_light==0}", "Glf_465"
glf_funcRefMap.Add "logan_bumper_hit{current_player.mode_llmb_score>=2500000}", "Glf_466"
glf_funcRefMap.Add "balldevice_scoop_ball_entered{current_player.shot_win_logan_light==0}", "Glf_467"
glf_funcRefMap.Add "balldevice_scoop_ball_entered{current_player.shot_win_logan_light==1 and machine.captive_capture_pending==0}", "Glf_468"
glf_funcRefMap.Add "balldevice_scoop_ball_entered{current_player.shot_win_logan_light==1 and machine.captive_capture_pending==1}", "Glf_469"
glf_funcRefMap.Add "ll_multiball_end_callout{current_player.llmb_won == 0}", "Glf_470"
glf_funcRefMap.Add "ll_multiball_end_callout{current_player.llmb_won == 1}", "Glf_471"
glf_funcRefMap.Add "{current_player.mode_llmb_score}", "Glf_472"
glf_funcRefMap.Add "7500000", "Glf_473"
glf_funcRefMap.Add "50000", "Glf_474"
glf_funcRefMap.Add "150000", "Glf_475"
glf_funcRefMap.Add "10000", "Glf_476"
glf_funcRefMap.Add "play_jdmb_mode_slide:{text:""JESS VS. DEAN"" & Chr(58) & "" TO THE DEATH"",instructions:""SHOOT RAMPS TO SCORE""}", "Glf_477"
glf_funcRefMap.Add "score_1250000_flat:{src:glf_lastPinEvent}", "Glf_478"
glf_funcRefMap.Add "jess_lit:{light:1}", "Glf_479"
glf_funcRefMap.Add "dean_lit:{light:1}", "Glf_481"
glf_funcRefMap.Add "score_4000000_flat:{src:glf_lastPinEvent}", "Glf_482"
glf_funcRefMap.Add "jess_lit:{light:2}", "Glf_483"
glf_funcRefMap.Add "dean_lit:{light:2}", "Glf_485"
glf_funcRefMap.Add "jess_lit:{light:3}", "Glf_487"
glf_funcRefMap.Add "dean_lit:{light:3}", "Glf_489"
glf_funcRefMap.Add "jess_lit:{light:4}", "Glf_492"
glf_funcRefMap.Add "dean_lit:{light:4}", "Glf_495"
glf_funcRefMap.Add "jd_multiball_end_callout{current_player.jd_winner == 1}", "Glf_496"
glf_funcRefMap.Add "jd_multiball_end_callout{current_player.jd_winner == 2}", "Glf_497"
glf_funcRefMap.Add "jd_multiball_end_callout{current_player.jd_winner == 0}", "Glf_498"
glf_funcRefMap.Add "{current_player.mode_jdmb_score}", "Glf_499"
glf_funcRefMap.Add "4000000", "Glf_500"
glf_funcRefMap.Add "jess_lit{kwargs.light == 0}", "Glf_501"
glf_funcRefMap.Add "jess_lit{kwargs.light == 1}", "Glf_502"
glf_funcRefMap.Add "jess_lit{kwargs.light == 2}", "Glf_503"
glf_funcRefMap.Add "jess_lit{kwargs.light == 3}", "Glf_504"
glf_funcRefMap.Add "jess_lit{kwargs.light == 4}", "Glf_505"
glf_funcRefMap.Add "dean_lit{kwargs.light == 0}", "Glf_506"
glf_funcRefMap.Add "dean_lit{kwargs.light == 1}", "Glf_507"
glf_funcRefMap.Add "dean_lit{kwargs.light == 2}", "Glf_508"
glf_funcRefMap.Add "dean_lit{kwargs.light == 3}", "Glf_509"
glf_funcRefMap.Add "dean_lit{kwargs.light == 4}", "Glf_510"
glf_funcRefMap.Add "play_hurryup_slide:{points:500000}", "Glf_511"
glf_funcRefMap.Add "hurryup_value_updated:{points:500000 + device.timers.hurryup.ticks * 7500}", "Glf_518"
glf_funcRefMap.Add "s_DropTargetKicker_active{device.timers.hurryup.ticks != 0}", "Glf_519"
glf_funcRefMap.Add "score_dynamic_flat:{points:500000 + device.timers.hurryup.ticks * 7500,src:glf_lastPinEvent}", "Glf_520"
glf_funcRefMap.Add "hurryup_achieved:{points:500000 + device.timers.hurryup.ticks * 7500}", "Glf_521"
glf_funcRefMap.Add "balldevice_scoop_ball_entered{modes.skillshots.active==False}", "Glf_522"
glf_funcRefMap.Add "check_mystery{current_player.shot_mystery_ready==0}", "Glf_523"
glf_funcRefMap.Add "check_mystery{current_player.shot_mystery_ready==1 and modes.jd_multiball.active==False and modes.ll_multiball.active==False}", "Glf_524"
glf_funcRefMap.Add "timer_mystery_show_tick{devices.timers.mystery_show.ticks == 1}", "Glf_525"
glf_funcRefMap.Add "timer_mystery_delay_complete{current_player.mystery_award == 0}", "Glf_526"
glf_funcRefMap.Add "timer_mystery_delay_complete{current_player.mystery_award == 1}", "Glf_527"
glf_funcRefMap.Add "timer_mystery_delay_complete{current_player.mystery_award == 2}", "Glf_528"
glf_funcRefMap.Add "score_2500000:{src:glf_lastPinEvent}", "Glf_529"
glf_funcRefMap.Add "timer_mystery_delay_complete{current_player.mystery_award == 3}", "Glf_530"
glf_funcRefMap.Add "timer_mystery_delay_complete{current_player.mystery_award == 4}", "Glf_531"
glf_funcRefMap.Add "timer_mystery_delay_complete{current_player.mystery_award == 5}", "Glf_532"
glf_funcRefMap.Add "timer_mystery_delay_complete{current_player.mystery_award == 6}", "Glf_534"
glf_funcRefMap.Add "timer_mystery_delay_complete{current_player.mystery_award == 7}", "Glf_535"
glf_funcRefMap.Add "score_1000000:{src:glf_lastPinEvent}", "Glf_536"
glf_funcRefMap.Add "mystery_eb{current_player.shot_eb_ready < 1}", "Glf_537"
glf_funcRefMap.Add "mystery_ab{modes.jd_multiball.active==False and modes.ll_multiball.active==False}", "Glf_538"
glf_funcRefMap.Add "mystery_ib{current_player.bonus_x < 8}", "Glf_539"
glf_funcRefMap.Add "mystery_jd{modes.jd_multiball.active==False and modes.ll_multiball.active==False and modes.dance_marathon.active==False and modes.town_meeting.active==False and modes.dinner.active==False and modes.kims_antiques.active==False and modes.lbtb.active==False and modes.fd_punch.active==False}", "Glf_540"
glf_funcRefMap.Add "mystery_al{current_player.shot_logan_qualify <= 1}", "Glf_541"
glf_funcRefMap.Add "1010 * current_player.scoring_multiplier", "Glf_542"
glf_funcRefMap.Add "1010", "Glf_543"
glf_funcRefMap.Add "2510 * current_player.scoring_multiplier", "Glf_544"
glf_funcRefMap.Add "2510", "Glf_545"
glf_funcRefMap.Add "5010 * current_player.scoring_multiplier", "Glf_546"
glf_funcRefMap.Add "5010", "Glf_547"
glf_funcRefMap.Add "1510 * current_player.scoring_multiplier", "Glf_548"
glf_funcRefMap.Add "1510", "Glf_549"
glf_funcRefMap.Add "15010 * current_player.scoring_multiplier", "Glf_550"
glf_funcRefMap.Add "15010", "Glf_551"
glf_funcRefMap.Add "25000 * current_player.scoring_multiplier", "Glf_552"
glf_funcRefMap.Add "25000", "Glf_553"
glf_funcRefMap.Add "12500 * current_player.scoring_multiplier", "Glf_554"
glf_funcRefMap.Add "12500", "Glf_555"
glf_funcRefMap.Add "20000 * current_player.scoring_multiplier", "Glf_556"
glf_funcRefMap.Add "10010 * current_player.scoring_multiplier", "Glf_557"
glf_funcRefMap.Add "10010", "Glf_558"
glf_funcRefMap.Add "50000 * current_player.scoring_multiplier", "Glf_559"
glf_funcRefMap.Add "150000 * current_player.scoring_multiplier", "Glf_560"
glf_funcRefMap.Add "100000 * current_player.scoring_multiplier", "Glf_561"
glf_funcRefMap.Add "250000 * current_player.scoring_multiplier", "Glf_562"
glf_funcRefMap.Add "200000 * current_player.scoring_multiplier", "Glf_563"
glf_funcRefMap.Add "200000", "Glf_564"
glf_funcRefMap.Add "750000 * current_player.scoring_multiplier", "Glf_565"
glf_funcRefMap.Add "400000 * current_player.scoring_multiplier", "Glf_566"
glf_funcRefMap.Add "400000", "Glf_567"
glf_funcRefMap.Add "1000000 * current_player.scoring_multiplier", "Glf_568"
glf_funcRefMap.Add "2500000 * current_player.scoring_multiplier", "Glf_569"
glf_funcRefMap.Add "2500000", "Glf_570"
glf_funcRefMap.Add "500000 * current_player.scoring_multiplier", "Glf_571"
glf_funcRefMap.Add "2000000 * current_player.scoring_multiplier", "Glf_572"
glf_funcRefMap.Add "2000000", "Glf_573"
glf_funcRefMap.Add "1500000 * current_player.scoring_multiplier", "Glf_574"
glf_funcRefMap.Add "1250000 * current_player.scoring_multiplier", "Glf_575"
glf_funcRefMap.Add "4000000 * current_player.scoring_multiplier", "Glf_576"
glf_funcRefMap.Add "7500000 * current_player.scoring_multiplier", "Glf_577"
glf_funcRefMap.Add "5000000 * current_player.scoring_multiplier", "Glf_578"
glf_funcRefMap.Add "5000000", "Glf_579"
glf_funcRefMap.Add "100000000 * current_player.scoring_multiplier", "Glf_580"
glf_funcRefMap.Add "100000000", "Glf_581"
glf_funcRefMap.Add "1000 * current_player.scoring_multiplier", "Glf_582"
glf_funcRefMap.Add "2000 * current_player.scoring_multiplier", "Glf_583"
glf_funcRefMap.Add "5000 * current_player.scoring_multiplier", "Glf_584"
glf_funcRefMap.Add "7500 * current_player.scoring_multiplier", "Glf_585"
glf_funcRefMap.Add "15000000 * current_player.scoring_multiplier", "Glf_586"
glf_funcRefMap.Add "15000000", "Glf_587"
glf_funcRefMap.Add "kwargs.points * current_player.scoring_multiplier", "Glf_588"
glf_funcRefMap.Add "kwargs.points", "Glf_589"
glf_funcRefMap.Add "8", "Glf_590"
glf_funcRefMap.Add "250", "Glf_591"
glf_funcRefMap.Add "1500", "Glf_592"
glf_funcRefMap.Add "500", "Glf_593"

