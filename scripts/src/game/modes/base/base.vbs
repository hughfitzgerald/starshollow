
'*******************************************
'  Base Mode
'*******************************************
' Priority 110 - above attract (10), below any feature mode you add later
' (use 700+ for those) and below score (2000, when you write it).
'
' Runs for the whole of every ball. Owns anything that isn't specific to a
' feature mode: ball save, GI, the insert lights, tilt handling.
'
' Scoring for the playfield switches goes on the SAME events already listed
' below, e.g.
'     .Add "s_ST11_active", Array(ScoreEvent(JessDeanTargetScore, WithMultiplier))
'
' NOTE on how the inserts reset: GlfLightPlayer.Deactivate() calls PlayOff
' for every event it registered, so when this mode stops on ball_ended the
' inserts it lit go dark automatically. You don't need an explicit reset.

Sub CreateBaseMode()

    Dim x, giName, baseMusicStopEvents, bm, timedMode, jdBank

    ' programmatically build the Array of base music stop events
    baseMusicStopEvents = Array()
    For Each bm In baseMusicArray
        ReDim Preserve baseMusicStopEvents(UBound(baseMusicStopEvents) + 1)
        baseMusicStopEvents(UBound(baseMusicStopEvents)) = bm.Name & "_stop"
    Next

    With CreateGlfMode("base", 110)

        .StartEvents = Array("ball_started")
        .StopEvents  = Array("ball_ended", "tilt")


        '--- Event routing -------------------------------------------------
        With .EventPlayer()
            ' .Add "check_start_wizard", Array("start_wizard")

            .Add "mode_base_started", Array("new_ball_started", "base_music_start", "backglass_on", "open_orbit_gate2", "close_orbit_gate")
            .Add "mode_base_stopping", Array("base_music_stop", "backglass_off")

            .Add "new_ball_started{current_player.ball == 3}", Array("replay_slide")

            .Add "s_RightOutlane_active", Array("outlane_drain", "total_switches_hit_increment", ScoreEvent(OutlaneScore, WithMultiplier))
            .Add "s_LeftOutlane_active", Array("outlane_drain", "total_switches_hit_increment", ScoreEvent(OutlaneScore, WithMultiplier))

            ' Debounced in minigame.vbs (Minigame_OnFlipperSelect) before it becomes select_minigame
            .Add "s_right_flipper_active{machine.plunger_has_ball == 1 and modes.skillshots.active == True}", Array("flipper_select_minigame")
            .Add "s_left_flipper_active{machine.plunger_has_ball == 1 and modes.skillshots.active == True}", Array("flipper_select_minigame")

            'Inlanes and top (bonus) lanes
            .Add "s_LeftInlane_active", Array(ScoreEvent(InlaneScore, WithMultiplier))
            .Add "s_RightInlane_active", Array(ScoreEvent(InlaneScore, WithMultiplier))
            .Add "s_sw7_active", Array(ScoreEvent(TopLaneScore, WithMultiplier))
            .Add "s_sw8_active", Array(ScoreEvent(TopLaneScore, WithMultiplier))
            .Add "s_sw9_active", Array(ScoreEvent(TopLaneScore, WithMultiplier))

            ' The ball leaving the plunger lane for the first time is what
            ' actually starts play - this is what arms the ball save.
            .Add "s_Trigger1_inactive{current_player.ball_just_started == 1}", Array("new_ball_active")

            ' Once play is live, clear the just-started flag
            .Add "new_ball_active", Array("clear_ball_just_started", "coffee_callout")

            'Drop target guarding Luke's kicker. Founder's Day Punch knocks it
            'down itself, so that knockdown doesn't score.
            .Add "drop_target_drop1_down{modes.fd_punch.active==False}", Array(ScoreEvent(DinerDropTargetScore, WithMultiplier))

            'Kickers
            .Add "s_DropTargetKicker_active", Array("check_start_wizard", "diner_callout", "diner_count_increment", "total_switches_hit_increment", ScoreEvent(DinerKickerScore, WithMultiplier), "welcome_to_lukes")
            .Add "s_HiddenUpperRightKicker_active", Array("grandparents_callout", "grandparents_count_increment", "total_switches_hit_increment", ScoreEvent(GrandparentsScore, WithMultiplier), "jackpot_sweep", "welcome_to_gilmore_mansion")

            'Bumpers
            .Add "s_Bumper1_active", Array("bumper_score", "play_bumper1_show", "bumper_count_increment", "total_switches_hit_increment", "backglass_flash1", "any_bumper_hit")
            ' .Add "s_Bumper3_active", Array(ScoreEvent(BumperScore, WithMultiplier), "play_bumper3_show", "bumper_count_increment", "total_switches_hit_increment")
            .Add "s_Bumper5_active", Array("bumper_score", "play_bumper5_show", "bumper_count_increment", "total_switches_hit_increment", "backglass_flash3", "any_bumper_hit")
            ' The top sling sits in the bumper area and counts as a bumper (T39): it scores
            ' like one (super bumpers once Kirk is done), counts for Kirk and the coffee
            ' bonus, and flashes FL3 (the flasher the old bumper 3 used).
            .Add "s_TopSlingShot_active", Array("bumper_score", "play_top_sling_show", "bumper_count_increment", "total_switches_hit_increment", "any_bumper_hit")
            .Add "bumper_score{current_player.kirk_super_bumpers == 0}", Array(ScoreEvent(BumperScore, WithMultiplier))
            .Add "bumper_score{current_player.kirk_super_bumpers == 1}", Array(ScoreEvent(SuperBumperScore, WithMultiplier))

            'Slingshots
            .Add "s_LeftSlingShot_active", Array(ScoreEvent(SlingScore, WithMultiplier), "total_switches_hit_increment", "backglass_flash2", "any_sling_hit")
            .Add "s_RightSlingShot_active", Array(ScoreEvent(SlingScore, WithMultiplier), "total_switches_hit_increment", "backglass_flash4", "any_sling_hit")

            'Spinners
            .Add "s_left_spinner_active", Array(ScoreEvent(SpinnerScore, WithMultiplier), "play_spin1_show", "spinner_count_increment", "total_switches_hit_increment", "any_spinner_hit")
            .Add "s_right_spinner_active", Array(ScoreEvent(SpinnerScore, WithMultiplier), "play_spin2_show", "spinner_count_increment", "total_switches_hit_increment", "any_spinner_hit")
            ' .Add "s_left_spinner_active{device.timers.left_spinner.ticks == 0}", Array("coffee_callout")

            'Ramps
            .Add "s_complete_left_ramp_active", Array(ScoreEvent(UnlitRampScore, WithMultiplier), "total_switches_hit_increment", "any_ramp_hit")
            .Add "s_complete_right_ramp_active", Array(ScoreEvent(UnlitRampScore, WithMultiplier), "total_switches_hit_increment", "any_ramp_hit")
            .Add "s_left_ramp_gate_active", Array("ramp_sfx")
            .Add "s_right_ramp_gate_active", Array("ramp_sfx")

            'Star Targets. They score from their shots in hurryup.vbs, only when hit unlit.
            .Add "s_slim_target_ramp1_active", Array("star_target_hit", "total_switches_hit_increment")
            .Add "s_slim_target_ramp2_active", Array("star_target_hit", "total_switches_hit_increment")
            .Add "s_slim_target_ramp3_active", Array("star_target_hit", "total_switches_hit_increment")
            .Add "s_slim_target_ramp4_active", Array("star_target_hit", "total_switches_hit_increment")
            .Add "s_slim_target_hidden1_active", Array("star_target_hit", "total_switches_hit_increment")
            .Add "s_slim_target_hidden2_active", Array("star_target_hit", "total_switches_hit_increment")

            .Add "s_ST11_active", Array("play_jess_letter_show")
            .Add "s_ST12_active", Array("play_jess_letter_show")
            .Add "s_ST13_active", Array("play_jess_letter_show")
            .Add "s_ST14_active", Array("play_jess_letter_show")
            .Add "s_ST15_active", Array("play_dean_letter_show")
            .Add "s_ST16_active", Array("play_dean_letter_show")
            .Add "s_ST17_active", Array("play_dean_letter_show")
            .Add "s_ST18_active", Array("play_dean_letter_show")
            'Each standup scores only when hit unlit (shots defined below)
            For x = 11 To 14
                .Add "jd_target_" & x & "_unlit_hit", Array("jess_target_unlit_hit")
            Next
            For x = 15 To 18
                .Add "jd_target_" & x & "_unlit_hit", Array("dean_target_unlit_hit")
            Next
            .Add "jess_target_unlit_hit", Array(ScoreEvent(JessDeanTargetScore, WithMultiplier))
            .Add "dean_target_unlit_hit", Array(ScoreEvent(JessDeanTargetScore, WithMultiplier))
            .Add "jess_targets_lit_complete", Array(ScoreEvent(JessDeanBankScore, WithMultiplier), "jackpot_sweep")
            .Add "dean_targets_lit_complete", Array(ScoreEvent(JessDeanBankScore, WithMultiplier), "jackpot_sweep")

            ' .Add "s_ST11_active", Array("lock_qualified") ' TEMP: when you hit the J in "JESS" we get lock lit
            .Add "jess_and_dean_targets_lit_complete", Array("lock_qualified")

            'TODO: Add ramp rollovers, ANY OTHERS?

            .Add "bonus_start", Array("base_music_stop")
            .Add "base_music_stop", baseMusicStopEvents

            .Add "release_scoop_hold", Array("play_scoop_eject_show")

            ' When a sub-mode has its own music, we don't want a new song start based on the timer!!!
            .Add "timer_base_music_complete{modes.bonus.active == False and modes.dance_marathon.active == False and modes.town_meeting.active == False and modes.dinner.active == False and modes.fd_punch.active == False and modes.kims_antiques.active == False and modes.lbtb.active == False}", Array("base_music_stop","start_new_song")
            .Add "start_new_song", Array("base_music_start")

            ' FD Punch and Dinner score their own, bigger Luke's -> Mansion super jackpot (T12);
            ' Dinner only while its Mansion jackpot is lit, so otherwise this pays as usual.
            ' Never multiplied, so it can't outpay a mode's own jackpot under Kim's 3x.
            .Add "lukes_mansion_hit{modes.fd_punch.active == False and (modes.dinner.active == False or current_player.shot_dinner_jackpot == 0)}", Array(ScoreEvent(LukesMansionHitScore, NoMultiplier))

            .Add "scoop_eject_show_complete{current_player.add_a_ball == 1}", Array("add_a_ball")

            For Each bm in baseMusicArray
                .Add bm.Name & "_start", Array("base_music_start_at_new_duration")
            Next
        End With

        With .SequenceShots("left_orbit_sequence")
            .EventSequence = Array("s_left_orbit_active", "s_left_orbit_high_active")
            .SequenceTimeout = 2000
        End With
        With .SequenceShots("right_orbit_sequence")
            .EventSequence = Array("s_right_orbit_active", "s_right_orbit_high_active")
            .SequenceTimeout = 2000
        End With
        With .SequenceShots("lukes_mansion")
            .EventSequence = Array("s_DropTargetKicker_active", "s_HiddenUpperRightKicker_active")
            .SequenceTimeout = 2000
        End With


        With .Timers("base_music")
            .TickInterval = 1000
            .StartValue = 200
            .EndValue = 0
            .Direction = "down"
            With .ControlEvents()
                .EventName = "base_music_stop"
                .Action = "stop"
            End With
            With .ControlEvents()
                .EventName = "mode_base_started"
                .Action = "start"
            End With
            With .ControlEvents()
                .EventName = "timer_base_music_complete"
                .Action = "restart"
            End With
            With .ControlEvents()
                .EventName = "base_music_start_at_new_duration"
                .Action = "start"
            End With
            For Each bm in baseMusicArray
                With .ControlEvents()
                    .EventName = bm.Name & "_start"
                    .Action = "jump"
                    .Value = bm.Duration
                End With
            Next
        End With

        With .Multiballs("add_a_ball")
            .StartEvents = Array("add_a_ball")
            .BallCount = 1
            .BallCountType = "add"
            .ShootAgain = 8000
            .HurryUp = 3000
            .GracePeriod = 2000
        End With

        With .Shots("add_a_ball_shoot_again")
            .Profile = "shoot_again"
            With .Tokens()
                .Add "color", ShootAgainColor
            End With
            With .ControlEvents()
                .Events = Array("multiball_add_a_ball_started")
                .State = 1
            End With
            With .ControlEvents()
                .Events = Array("multiball_add_a_ball_hurry_up")
                .State = 2
            End With
            .RestartEvents = Array("multiball_add_a_ball_shoot_again_ended")
        End With

        '--- Player variables ----------------------------------------------
        With .VariablePlayer()
            With .EventName("mode_base_started")
                With .Variable("ball_just_started")
                    .Action = "set"
                    .Int = 1
                End With
                'Safety net: modes that raise the playfield multiplier set it back when they
                'stop, but never carry one into a new ball
                With .Variable("scoring_multiplier")
                    .Action = "set"
                    .Int = 1
                End With
                With .Variable("total_switches_hit")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("bumper_count")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("spinner_count")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("diner_count")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("grandparents_count")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("bonus_total")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("mode_llmb_score")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("mode_jdmb_score")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("mode_fd_punch_score")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("mode_dance_marathon_score")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("mode_town_meeting_score")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("mode_dinner_score")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("mode_kims_antiques_score")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("mode_lbtb_score")
                    .Action = "set"
                    .Int = 0
                End With
                With .Variable("add_a_ball")
                    .Action = "set"
                    .Int = 0
                End With
            End With
            With .EventName("queue_add_a_ball")
                With .Variable("add_a_ball")
                    .Action = "set"
                    .Int = 1
                End With
            End With
            With .EventName("add_a_ball")
                With .Variable("add_a_ball")
                    .Action = "set"
                    .Int = 0
                End With
            End With
            With .EventName("clear_ball_just_started")
                With .Variable("ball_just_started")
                    .Action = "set"
                    .Int = 0
                End With
            End With
            With .EventName("total_switches_hit_increment")
                With .Variable("total_switches_hit")
                    .Action = "add"
                    .Int = 1
                End With
            End With
            With .EventName("bumper_count_increment")
                With .Variable("bumper_count")
                    .Action = "add"
                    .Int = 1
                End With
            End With
            With .EventName("spinner_count_increment")
                With .Variable("spinner_count")
                    .Action = "add"
                    .Int = 1
                End With
            End With
            With .EventName("diner_count_increment")
                With .Variable("diner_count")
                    .Action = "add"
                    .Int = 1
                End With
            End With
            With .EventName("grandparents_count_increment")
                With .Variable("grandparents_count")
                    .Action = "add"
                    .Int = 1
                End With
            End With
            With .EventName("lock_qualified")
                With .Variable("is_lock_qualified")
                    .Action = "set"
                    .Int = 1
                End With
            End With
            With .EventName("lock_unqualified")
                With .Variable("is_lock_qualified")
                    .Action = "set"
                    .Int = 0
                End With
            End With
        End With

        '--- Sound ---------------------------------------------------------
        With .RandomEventPlayer()
            With .EventName("base_music_start")
                For Each bm in baseMusicArray
                    .Add bm.Name & "_start", 1
                Next
                .ForceAll = True
                .ForceDifferent = True
            End With
            With .EventName("outlane_drain")
                .Add "poodles1_callout", 1
                .Add "poodles2_callout", 1
                .Add "poodles3_callout", 1
                .ForceAll = True
                .ForceDifferent = True
            End With
            With .EventName("ramp_sfx")
                .Add "play_whoosh1", 1
                .Add "play_whoosh2", 1
            End With
            With .EventName("grandparents_callout{modes.fd_punch.active==False and modes.dinner.active==False}")
                .Add "mansion1_callout", 1
                .Add "mansion2_callout", 1
                .Add "mansion3_callout", 1
                .Add "mansion4_callout", 1
                .ForceAll = True
                .ForceDifferent = True
            End With
            With .EventName("jess_target_unlit_hit")
                .Add "jess_target_callout1", 1
                .Add "jess_target_callout2", 1
                .Add "jess_target_callout3", 1
                .Add "jess_target_callout4", 1
                .Add "jess_target_callout5", 1
                .Add "jess_target_callout6", 1
                .Add "jess_target_callout7", 1
                .Add "jess_target_callout8", 1
                .Add "jess_target_callout9", 1
                .Add "jess_target_callout10", 1
                .Add "jess_target_callout11", 1
                .Add "jess_target_callout12", 1
                .ForceAll = True
                .ForceDifferent = True
            End With
            With .EventName("dean_target_unlit_hit")
                .Add "dean_target_callout1", 1
                .Add "dean_target_callout2", 1
                .Add "dean_target_callout3", 1
                .Add "dean_target_callout4", 1
                .Add "dean_target_callout5", 1
                .Add "dean_target_callout6", 1
                .Add "dean_target_callout7", 1
                .Add "dean_target_callout8", 1
                .Add "dean_target_callout9", 1
                .Add "dean_target_callout10", 1
                .Add "dean_target_callout11", 1
                .Add "dean_target_callout12", 1
                .ForceAll = True
                .ForceDifferent = True
            End With
            With .EventName("jess_targets_lit_complete")
                .Add "jess_targets_complete_callout1", 1
                .Add "jess_targets_complete_callout2", 1
                .Add "jess_targets_complete_callout3", 1
                .ForceAll = True
                .ForceDifferent = True
            End With
            With .EventName("dean_targets_lit_complete")
                .Add "dean_targets_complete_callout1", 1
                .Add "dean_targets_complete_callout2", 1
                .Add "dean_targets_complete_callout3", 1
                .ForceAll = True
                .ForceDifferent = True
            End With
            With .EventName("secret_skillshot_callout")
                .Add "secret_skillshot_callout_1", 1
                .Add "secret_skillshot_callout_2", 1
                .ForceAll = True
                .ForceDifferent = True
            End With
        End With

        With .SoundPlayer()
            For Each bm in baseMusicArray
                With .EventName(bm.Name & "_start")
                    .Key = "key_" & bm.Name
                    .Sound = bm.Name
                End With
                With .EventName(bm.Name & "_stop")
                    .Key = "key_" & bm.Name
                    .Sound = bm.Name
                    .Action = "stop"
                End With
            Next
            With .EventName("outlane_drain")
                .Key = "key_sfx_lowtrill"
                .Sound = "sfx_lowtrill"
            End With
            With .EventName("play_whoosh1")
                .Key = "key_sfx_whoosh1"
                .Sound = "sfx_whoosh1"
            End With
            With .EventName("play_whoosh2")
                .Key = "key_sfx_whoosh2"
                .Sound = "sfx_whoosh2"
            End With
            With .EventName("poodles1_callout")
                .Key = "key_voc_poodles1"
                .Sound = "voc_poodles1"
            End With
            With .EventName("poodles2_callout")
                .Key = "key_voc_poodles2"
                .Sound = "voc_poodles2"
            End With
            With .EventName("poodles3_callout")
                .Key = "key_voc_poodles3"
                .Sound = "voc_poodles3"
            End With
            With .EventName("coffee_callout")
                .Key = "key_voc_coffeecoffeecoffee"
                .Sound = "voc_coffeecoffeecoffee"
            End With
            With .EventName("drop_target_drop1_down{modes.fd_punch.active==False}")
                .Key = "key_voc_hollow"
                .Sound = "voc_wereclosed"
            End With
            With .EventName("diner_callout{modes.fd_punch.active==False}")
                .Key = "key_sfx_dinerdoor"
                .Sound = "sfx_dinerdoor"
            End With
            With .EventName("mansion1_callout")
                .Key = "key_voc_mansion_richardtheyrehere"
                .Sound = "voc_mansion_richardtheyrehere"
                .Priority = 1
            End With
            With .EventName("mansion2_callout")
                .Key = "key_voc_mansion_banks"
                .Sound = "voc_mansion_banks"
                .Priority = 1
            End With
            With .EventName("mansion3_callout")
                .Key = "key_voc_mansion_rightontime"
                .Sound = "voc_mansion_rightontime"
                .Priority = 1
            End With
            With .EventName("mansion4_callout")
                .Key = "key_voc_mansion_treat"
                .Sound = "voc_mansion_treat"
                .Priority = 1
            End With
            With .EventName("jess_target_callout1")
                .Key = "key_voc_jess_dayofsurprises"
                .Sound = "voc_jess_dayofsurprises"
            End With
            With .EventName("jess_target_callout2")
                .Key = "key_voc_jess_hihilater"
                .Sound = "voc_jess_hihilater"
            End With
            With .EventName("jess_target_callout3")
                .Key = "key_voc_jess_howyadoin"
                .Sound = "voc_jess_howyadoin"
            End With
            With .EventName("jess_target_callout4")
                .Key = "key_voc_jess_iwannabegood"
                .Sound = "voc_jess_iwannabegood"
            End With
            With .EventName("jess_target_callout5")
                .Key = "key_voc_jess_jeez"
                .Sound = "voc_jess_jeez"
            End With
            With .EventName("jess_target_callout6")
                .Key = "key_voc_jess_jeezman"
                .Sound = "voc_jess_jeezman"
            End With
            With .EventName("jess_target_callout7")
                .Key = "key_voc_jess_rory"
                .Sound = "voc_jess_rory"
            End With
            With .EventName("jess_target_callout8")
                .Key = "key_voc_jess_rorywhatdoyouwant"
                .Sound = "voc_jess_rorywhatdoyouwant"
            End With
            With .EventName("jess_target_callout9")
                .Key = "key_voc_jess_shetriedtokissme"
                .Sound = "voc_jess_shetriedtokissme"
            End With
            With .EventName("jess_target_callout10")
                .Key = "key_voc_jess_youlookgood"
                .Sound = "voc_jess_youlookgood"
            End With
            With .EventName("jess_target_callout11")
                .Key = "key_voc_jess_youlooknice"
                .Sound = "voc_jess_youlooknice"
            End With
            With .EventName("jess_target_callout12")
                .Key = "key_voc_jess_notesinthemargins"
                .Sound = "voc_jess_notesinthemargins"
            End With
            With .EventName("jess_targets_complete_callout1")
                .Key = "key_voc_jess_iloveyou"
                .Sound = "voc_jess_iloveyou"
                .Priority = 1
            End With
            With .EventName("jess_targets_complete_callout2")
                .Key = "key_voc_jess_seeyoucomewithme"
                .Sound = "voc_jess_seeyoucomewithme"
                .Priority = 1
            End With
            With .EventName("jess_targets_complete_callout3")
                .Key = "key_voc_jess_whataboutdean"
                .Sound = "voc_jess_whataboutdean"
                .Priority = 1
            End With
            With .EventName("dean_target_callout1")
                .Key = "key_voc_dean_roryiloveyou"
                .Sound = "voc_dean_roryiloveyou"
            End With
            With .EventName("dean_target_callout2")
                .Key = "key_voc_dean_rory"
                .Sound = "voc_dean_rory"
            End With
            With .EventName("dean_target_callout3")
                .Key = "key_voc_dean_nicetomeetyou"
                .Sound = "voc_dean_nicetomeetyou"
            End With
            With .EventName("dean_target_callout4")
                .Key = "key_voc_dean_rosemarysbaby"
                .Sound = "voc_dean_rosemarysbaby"
            End With
            With .EventName("dean_target_callout5")
                .Key = "key_voc_dean_thatsagreatmovie"
                .Sound = "voc_dean_thatsagreatmovie"
            End With
            With .EventName("dean_target_callout6")
                .Key = "key_voc_dean_yougotgoodtaste"
                .Sound = "voc_dean_yougotgoodtaste"
            End With
            With .EventName("dean_target_callout7")
                .Key = "key_voc_dean_imdean"
                .Sound = "voc_dean_imdean"
            End With
            With .EventName("dean_target_callout8")
                .Key = "key_voc_dean_rory2"
                .Sound = "voc_dean_rory2"
            End With
            With .EventName("dean_target_callout9")
                .Key = "key_voc_dean_inoticedyou"
                .Sound = "voc_dean_inoticedyou"
            End With
            With .EventName("dean_target_callout10")
                .Key = "key_voc_dean_niceapron"
                .Sound = "voc_dean_niceapron"
            End With
            With .EventName("dean_target_callout11")
                .Key = "key_voc_dean_nicechicken"
                .Sound = "voc_dean_nicechicken"
            End With
            With .EventName("dean_target_callout12")
                .Key = "key_voc_dean_ilikeyourhair"
                .Sound = "voc_dean_ilikeyourhair"
            End With
            With .EventName("dean_targets_complete_callout1")
                .Key = "key_voc_dean_igotkissed"
                .Sound = "voc_dean_igotkissed"
                .Priority = 1
            End With
            With .EventName("dean_targets_complete_callout2")
                .Key = "key_voc_dean_nicetolookat"
                .Sound = "voc_dean_nicetolookat"
                .Priority = 1
            End With
            With .EventName("dean_targets_complete_callout3")
                .Key = "key_voc_dean_agoodaisle"
                .Sound = "voc_dean_agoodaisle"
                .Priority = 1
            End With
            With .EventName("auto_fire_coil_bumper1_activate{modes.ll_multiball.active==False}")
                .Key = "key_sfx_bumper1"
                .Sound = "sfx_bumper1"
            End With
            With .EventName("auto_fire_coil_bumper5_activate{modes.ll_multiball.active==False}")
                .Key = "key_sfx_bumper2"
                .Sound = "sfx_bumper2"
            End With
            With .EventName("auto_fire_coil_top_sling_activate{modes.ll_multiball.active==False}")
                .Key = "key_sfx_bumper3"
                .Sound = "sfx_bumper3"
            End With
            ' With .EventName("auto_fire_coil_bumper3_activate{modes.ll_multiball.active==False}")
            '     .Key = "key_sfx_bumper3"
            '     .Sound = "sfx_bumper3"
            ' End With
            With .EventName("auto_fire_coil_right_sling_activate{modes.lbtb.active==False}")
                .Key = "key_sfx_copperboom1"
                .Sound = "sfx_copperboom1"
            End With
            With .EventName("auto_fire_coil_left_sling_activate{modes.lbtb.active==False}")
                .Key = "key_sfx_copperboom2"
                .Sound = "sfx_copperboom2"
            End With
            With .EventName("ball_save_new_ball_saving_ball")
                .Key = "key_voc_yousavedme"
                .Sound = "voc_yousavedme"
            End With
            With .EventName("skillshot_callout")
                .Key = "key_voc_pureskill"
                .Sound = "voc_pureskill"
                .Action = "play"
                .Priority = 5
            End With
            With .EventName("secret_skillshot_callout_1")
                .Key = "key_secret_skillshot_callout_1"
                .Sound = "voc_babette_meteorologists"
                .Priority = 6
            End With
            With .EventName("secret_skillshot_callout_2")
                .Key = "key_secret_skillshot_callout_2"
                .Sound = "voc_tom_suitguy"
                .Priority = 6
            End With
            With .EventName("stars_callout")
                .Key = "key_voc_stars"
                .Sound = "voc_stars"
                .Priority = -1
            End With
            With .EventName("hollow_callout")
                .Key = "key_voc_hollow"
                .Sound = "voc_hollow"
                .Priority = -1
            End With
        End With

        With .ShowPlayer()
            With .EventName("jackpot_sweep")
                .Key = "key_show_jackpot_sweep"
                .Show = "psc_jackpot_sweep"
                .Loops = 0
                .Priority = 2000
            End With
            With .EventName("s_DropTargetKicker_active")
                .Key = "key_show_lukes_mansion"
                .Show = "flash_color_with_fade"
                .Speed = 10
                With .Tokens()
                    .Add "lights", "l61"
                    .Add "fade", 500
                    .Add "color", JackpotColor
                End With
            End With
            With .EventName("lukes_mansion_hit")
                .Key = "key_show_lukes_mansion"
                .Show = "flash_color_with_fade"
                .Action = "stop"
            End With
            With .EventName("sequence_shot_lukes_mansion_timeout")
                .Key = "key_show_lukes_mansion"
                .Show = "off"
                .Action = "stop"
            End With
            With .EventName("gi_lights_on")
                .Key = "key_show_gi_lights_on"
                .Show = "on_color"
                With .Tokens()
                    .Add "lights", "GI"
                    .Add "color", GIColor2700k
                End With
            End With
            With .EventName("gi_lights_off")
                .Key = "key_show_gi_lights_off"
                .Show = "off"
                With .Tokens()
                    .Add "lights", "GI"
                End With
            End With
        End With


        '--- Lights --------------------------------------------------------
        With .LightPlayer()

            ' GI full brightness for the duration of the ball.
            ' Addressed by name - see the note in _configuration.vbs.
            With .EventName("mode_base_started")
                With .Lights("GI")
                    .Color = GIColor2700k
                    .Fade  = 300
                End With
                ' With .Lights("slim_inserts")
                '     .Color = GIColor2700k
                ' End With
            End With
        End With

        With .ShowPlayer()
            With .EventName("play_spin1_show") 
                .Key = "key_spin1_show"
                .Show = "flash_color_with_fade"    'defined in CreateGeneralShows()
                .Speed = 10
                .Loops = 0
                With .Tokens()
                    .Add "lights", "FL1"
                    .Add "fade", 500
                    .Add "color", PscColor("FL1")
                End With
            End With
            With .EventName("play_spin2_show") 
                .Key = "key_spin2_show"
                .Show = "flash_color_with_fade"    'defined in CreateGeneralShows()
                .Speed = 10
                .Loops = 0
                With .Tokens()
                    .Add "lights", "FL2"
                    .Add "fade", 500
                    .Add "color", PscColor("FL2")
                End With
            End With
            With .EventName("play_jess_letter_show")
                .Key = "key_jess_letter_show"
                .Show = "flash_color_with_fade"    'defined in CreateGeneralShows()
                .Speed = 10
                .Loops = 0
                With .Tokens()
                    .Add "lights", "FL1"
                    .Add "fade", 500
                    .Add "color", PscColor("FL1")
                End With
            End With
            With .EventName("play_dean_letter_show")
                .Key = "key_dean_letter_show"
                .Show = "flash_color_with_fade"    'defined in CreateGeneralShows()
                .Speed = 10
                .Loops = 0
                With .Tokens()
                    .Add "lights", "FL2"
                    .Add "fade", 500
                    .Add "color", PscColor("FL2")
                End With
            End With
            With .EventName("play_bumper1_show") 
                .Key = "key_bumper1_show"
                .Show = "flash_color_with_fade"    'defined in CreateGeneralShows()
                .Speed = 10
                .Loops = 0
                With .Tokens()
                    .Add "lights", "FL1"
                    .Add "fade", 500
                    .Add "color", PscColor("FL1")
                End With
            End With
            With .EventName("play_bumper5_show") 
                .Key = "key_bumper5_show"
                .Show = "flash_color_with_fade"    'defined in CreateGeneralShows()
                .Speed = 10
                .Loops = 0
                With .Tokens()
                    .Add "lights", "FL4"
                    .Add "fade", 500
                    .Add "color", PscColor("FL4")
                End With
            End With
            With .EventName("play_top_sling_show")
                .Key = "key_top_sling_show"
                .Show = "flash_color_with_fade"    'defined in CreateGeneralShows()
                .Speed = 10
                .Loops = 0
                With .Tokens()
                    .Add "lights", "FL3"
                    .Add "fade", 500
                    .Add "color", PscColor("FL3")
                End With
            End With
            With .EventName("play_scoop_eject_show")
                .Key = "key_scoop_eject_show"
                .Show = "flash_color"
                .Speed = 20
                .Loops = 5
                .EventsWhenCompleted = Array("scoop_eject_show_complete")
                With .Tokens()
                    .Add "lights", "FL5"
                    .Add "color", PscColor("FL5")
                End With
            End With
        End With

        ' With .Timers("scoop_eject_show")
        '     .StartRunning = False
        '     .Direction = "down"      ' Count down
        '     .StartValue = 3
        '     .EndValue = 0            ' End at 0
        '     .TickInterval = 1000     ' Tick every 1 second (1000 ms)
        '     With .ControlEvents
        '         .EventName = "play_scoop_eject_show"
        '         .Action = "start"
        '     End With
        ' End With

        With .DOFPlayer()
            With .EventName("s_Trigger1_active")
                .Action = "DOF_ON"
                .DOFEvent = 101
            End With
            With .EventName("s_Trigger1_inactive")
                .Action = "DOF_OFF"
                .DOFEvent = 101
            End With
            With .EventName("play_bumper1_show")
                .Action = "DOF_PULSE"
                .DOFEvent = 108
            End With
            With .EventName("play_bumper5_show")
                .Action = "DOF_PULSE"
                .DOFEvent = 109
            End With
            ' The top sling counts as a bumper and flashes FL3 (T41). E110 is wired in
            ' the DOF config to the toy FL3's show pulses (E128) already use.
            With .EventName("play_top_sling_show")
                .Action = "DOF_PULSE"
                .DOFEvent = 110
            End With
            With .EventName("play_spin1_show")
                .Action = "DOF_PULSE"
                .DOFEvent = 120
            End With
            With .EventName("play_spin2_show")
                .Action = "DOF_PULSE"
                .DOFEvent = 121
            End With
            With .EventName("play_jess_letter_show")
                .Action = "DOF_PULSE"
                .DOFEvent = 120
            End With
            With .EventName("play_dean_letter_show")
                .Action = "DOF_PULSE"
                .DOFEvent = 121
            End With
            With .EventName("play_scoop_eject_show")
                .Action = "DOF_PULSE"
                .DOFEvent = 124
            End With
            With .EventName("s_LeftOutlane_active")
                .Action = "DOF_PULSE"
                .DOFEvent = 130
            End With
            With .EventName("s_RightOutlane_active")
                .Action = "DOF_PULSE"
                .DOFEvent = 131
            End With
            With .EventName(GLF_BALL_DRAIN)
                .Action = "DOF_PULSE"
                .DOFEvent = 132
            End With
        End With


        ' Backglass lights
        ' With .DOFPlayer()
        '     With .EventName("mode_base_started")
        '         .Action = "DOF_OFF"
        '         .DOFEvent = 1
        '     End With
        '     With .EventName("play_bumper1_show")
        '         .Action = "DOF_ON"
        '         .DOFEvent = 3
        '     End With
        '     With .EventName("play_bumper5_show")
        '         .Action = "DOF_ON"
        '         .DOFEvent = 5
        '     End With
        ' End With

        '--- DMD -----------------------------------------------------------
        ' These go through the slide/widget player exactly as they would
        ' with a Godot media controller. What is behind them here is
        ' GlfFlexDmdBcpController (ZFBC), which turns the names below into
        ' FlexDMD calls locally. Slide and widget names are mapped in
        ' FlexDmd_ShowSlide / FlexDmd_ShowWidget.
        With .SlidePlayer()
            ' The scoreboard, for the whole ball. Cleared from the slide
            ' stack when base mode stops - the scene itself stays up.
            With .EventName("mode_base_started")
                .Slide  = "score"
                .Action = "play"
            End With
            With .EventName("replay_slide")
                .Slide = "replay_attract"
                .Action = "play"
                .Expire = 2
            End With
            With .EventName("skillshot_callout")
                ' .Widget = "skillshot"
                .Slide = "skillshot"
                .Action = "play"
                ' Lift it above the character slides (characters mode, 230) (B22)
                .Priority = 201
                ' .Expire = 1.3
            End With
            With .EventName("secret_skillshot_callout_1")
                .Slide = "secret_skillshot_babette"
                .Action = "play"
                .Priority = 201
            End With
            With .EventName("secret_skillshot_callout_2")
                .Slide = "secret_skillshot_tom"
                .Action = "play"
                .Priority = 201
            End With
            With .EventName("welcome_to_gilmore_mansion")
                .Slide = "welcome_to_gilmore_mansion"
                .Action = "play"
                .Priority = 200
            End With
            With .EventName("welcome_to_lukes")
                .Slide = "welcome_to_lukes"
                .Action = "play"
            End With
        End With

        With .WidgetPlayer()
            ' Only once there's more than one player to tell apart
            For x = 1 To 4
                With .EventName("mode_base_started{game.num_players > 1 and current_player.number == " & x & "}")
                    .Widget = "player_" & x & "_up"
                    .Action = "play"
                    .Expire = 2
                End With
            Next
            With .EventName("balldevice_plunger_ball_exiting")
                .Widget = "launch"
                .Action = "play"
                .Expire = 1.3
            End With
            With .EventName("ball_save_new_ball_saving_ball")
                .Widget = "ball_save"
                .Action = "play"
                .Expire = 1.3
            End With
        End With


        '--- Ball save -----------------------------------------------------
        ' AutoLaunch is False on purpose: this table has a mechanical
        ' plunger and no autoplunger coil. GLF will kick a fresh ball to the
        ' plunger lane and you plunge it yourself. Setting AutoLaunch = True
        ' would call glf_plunger.Eject on a MechanicalEject device, which
        ' has nothing to fire.
        With .BallSaves("new_ball")
            .ActiveTime   = 15000
            .HurryUpTime  = 5000
            .GracePeriod  = 3000
            .BallsToSave  = 1
            .AutoLaunch   = True
            .EnableEvents = Array("new_ball_active")
            .TimerStartEvents = Array("balldevice_plunger_ball_eject_success")
            .EarlyBallSaveEvents = Array("outlane_drain")
        End With

        'Shot created for the ball save light. 
        With .Shots("base_shoot_again")
            .Profile = "shoot_again"  'This is a shared shot profile created in CreateSharedShotProfiles()
            With .Tokens()
                .Add "color", ShootAgainColor
            End With
            With .ControlEvents()
                .Events = Array("ball_save_new_ball_enabled")
                .State = 1
            End With
            With .ControlEvents()
                .Events = Array("ball_save_new_ball_hurry_up")
                .State = 2
            End With
            .RestartEvents = Array("ball_save_new_ball_grace_period","ball_save_new_ball_saving_ball")
        End With


        '--- JESS / DEAN standups -------------------------------------------
        ' Each standup latches its own insert (s_ST11 -> l11 ... s_ST18 -> l18).
        ' Completing all four of a bank scores it and resets that bank.
        ' NOTE: the profile must be defined before the shot groups - see the
        ' note in bonus-lanes.vbs.
        ' One profile per bank: Jess (l11..l14) lights red, Dean (l15..l18) green.
        For Each jdBank In Array(Array("jd_target_jess", JessStandupColor), Array("jd_target_dean", DeanStandupColor))
            With .ShotProfiles(jdBank(0))
                With .States("unlit")
                    .Show = "off"
                End With
                With .States("lit")
                    .Show = "on_color"
                    With .Tokens()
                        .Add "color", jdBank(1)
                    End With
                End With
            End With
        Next

        For x = 11 To 18
            With .Shots("jd_target_" & x)
                .Switch = "s_ST" & x
                If x <= 14 Then .Profile = "jd_target_jess" Else .Profile = "jd_target_dean"
                With .Tokens()
                    .Add "lights", "l" & x
                End With
            End With
        Next

        With .ShotGroups("jess_targets")
            .Shots = Array("jd_target_11", "jd_target_12", "jd_target_13", "jd_target_14")
            .RestartEvents = Array("mode_jd_multiball_started")
        End With
        With .ShotGroups("dean_targets")
            .Shots = Array("jd_target_15", "jd_target_16", "jd_target_17", "jd_target_18")
            .RestartEvents = Array("mode_jd_multiball_started")
        End With

        With .ShotGroups("jess_and_dean_targets")
            .Shots = Array("jd_target_11", "jd_target_12", "jd_target_13", "jd_target_14", "jd_target_15", "jd_target_16", "jd_target_17", "jd_target_18")
        End With


        '--- Hold start for 2s to abandon the game -------------------------
        With .TimedSwitches("cancel_game")
            .Switches         = Array("s_start")
            .Time             = 2000
            .EventsWhenActive = Array("glf_game_cancel")
        End With

        With .TimedSwitches("status_report")
            .Switches         = Array("s_left_flipper", "s_right_flipper")
            .Time             = 2000
            .EventsWhenActive = Array("start_status_report")
            .EventsWhenReleased = Array("stop_status_report")
        End With

    End With

End Sub
