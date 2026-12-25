

Sub CreateMysteryMode()
    Dim x

    With CreateGlfMode("mystery", 1200)
        .StartEvents = Array("mode_base_started{machine.game_modes_enabled == 1}")
        .StopEvents = Array("mode_base_stopping", "mode_wizard_started")

        With .EventPlayer()
            .Add "mode_mystery_started", Array("light_inlanes")
            .Add "qualify_multiplier_group_on_complete", Array("light_inlanes")

            .Add "balldevice_scoop_ball_entered{modes.skillshots.active==False}", Array("check_mystery", "unlight_scoop_minigame")

            ' In a multiball the multiball mode ejects the scoop itself when mystery isn't lit,
            ' so the minigame check (which would post a second release_scoop_hold) is skipped.
            ' machine.llmb_running stays 1 while Logan multiball plays its end callout; GLF already
            ' reports the mode inactive then, and a minigame started with its balls still in play.
            .Add "check_mystery{current_player.shot_mystery_ready==0 and modes.jd_multiball.active==False and machine.llmb_running==0}", Array("check_minigame")
            ' Mystery is collected in Jess/Dean and Logan multiball too: the scoop holds the ball
            ' for the award, and those modes keep running (nothing in them pauses). The one
            ' exception is Logan's win light, when the scoop is the lock-away shot instead.
            .Add "check_mystery{current_player.shot_mystery_ready==1 and (modes.ll_multiball.active==False or current_player.shot_win_logan_light!=1)}", Array("select_random_mystery")

            .Add "timer_mystery_show_tick{devices.timers.mystery_show.ticks == 1}", Array("award_mystery")
            .Add "timer_mystery_show_complete", Array("restart_qualify_mystery", "remove_mystery_show")

            ' In a multiball the scoop can't start a minigame or Logan multiball, so just kick the ball out.
            .Add "restart_qualify_mystery{modes.jd_multiball.active==False and machine.llmb_running==0}", Array("check_minigame")
            ' Until the Jess/Dean intro is over, that mode keeps the ball and releases it when its
            ' multiball (and ball save) starts.
            .Add "restart_qualify_mystery{(modes.jd_multiball.active==True and current_player.jdmb_intro==0) or machine.llmb_running==1}", Array("release_scoop_hold")

            .Add "inlane_1_lit_hit", Array("mystery_is_ready")
            .Add "inlane_2_lit_hit", Array("mystery_is_ready")

            For x = 0 to UBound(mysteryAwards)
                .Add "timer_mystery_delay_complete{current_player.mystery_award == " & x & "}", Array(mysteryAwards(x).EventName)
            Next
        End With

        With .Multiballs("add_a_ball")
            .StartEvents = Array("add_a_ball")
            .BallCount = 1
            .BallCountType = "add"
            .ShootAgain = 0
        End With

        With .Timers("mystery_show")
            .StartRunning = False
            .Direction = "down"      ' Count down
            .StartValue = 6
            .EndValue = 0            ' End at 0
            .TickInterval = 1000     ' Tick every 1 second (1000 ms)
            With .ControlEvents
                .EventName = "select_random_mystery"
                .Action = "restart"
            End With
        End With

        With .Timers("mystery_delay")
            .StartRunning = False
            .Direction = "down"      ' Count down
            .StartValue = 4
            .EndValue = 0            ' End at 0
            .TickInterval = 1000     ' Tick every 1 second (1000 ms)
            With .ControlEvents
                .EventName = "select_random_mystery"
                .Action = "restart"
            End With
        End With

        With .VariablePlayer()
            ' mystery_running is 1 while the scoop holds the ball for the award
            With .EventName("mode_mystery_started")
                With .Variable("mystery_running")
                    .Action = "set"
                    .Int = 0
                End With
            End With
            With .EventName("select_random_mystery")
                With .Variable("mystery_running")
                    .Action = "set"
                    .Int = 1
                End With
            End With
            With .EventName("timer_mystery_show_complete")
                With .Variable("mystery_running")
                    .Action = "set"
                    .Int = 0
                End With
            End With
            For x = 0 to UBound(mysteryAwards)
                With .EventName("mystery_" & mysteryAwards(x).Short)
                    With .Variable("mystery_award")
                        .Action = "set"
                        .Int = x
                    End With
                End With
            Next
        End With

        With .ShowPlayer()
            With .EventName("select_random_mystery")
                .Key = "key_select_random_mystery"
                .Show = "psc_mystery"
            End With
            With .EventName("remove_mystery_show")
                .Key = "key_select_random_mystery"
                .Show = "psc_mystery"
                .Action = "stop"
            End With
        End With

        With .SlidePlayer()
            For x = 0 to UBound(mysteryAwards)
                With .EventName("mystery_" & mysteryAwards(x).Short)
                    .Slide = "mystery_" & mysteryAwards(x).Short
                    .Action = "play"
                    .Expire = 6
                    .Priority = 1200
                End With
            Next
        End With

        With .RandomEventPlayer()
            '.
            With .EventName("select_random_mystery")
                For x = 0 to UBound(mysteryAwards)
                    If mysteryAwards(x).Condition = "" Then
                        .Add "mystery_" & mysteryAwards(x).Short, mysteryAwards(x).Probability
                    Else
                        .Add "mystery_" & mysteryAwards(x).Short & "{" & mysteryAwards(x).Condition & "}", mysteryAwards(x).Probability
                    End If
                Next

                ' .Add "mystery_full_health{current_player.shot_health9_light == 0}", 1
                ' .Add "mystery_full_protons{current_player.shot_proton_round6 == 0}", 0.7
                ' .Add "mystery_added_cluster{current_player.shot_cluster_bomb2 == 0}", 0.8
                ' .Add "mystery_added_saver{current_player.shot_ship_charge3 != 2}", 1
                ' .Add "mystery_added_shields{current_player.shot_shield_left == 0}", 1
                ' .Add "mystery_moon_ready{current_player.shot_moon_missile2 == 0 and device.state_machines.moon_mb.state!=""locking""}", 1
                ' '.Add "mystery_trainer_ready{current_player.shot_training_ready == 0 and current_player.training_total_achieved < 6}", 1
                ' .Add "mystery_double_scoring{current_player.scoring_multiplier == 1}", 0.5
                ' .Add "mystery_super_spinner{current_player.spin_multiplier == 1}", 0.5
                ' .Add "mystery_super_pops{current_player.pop_multiplier == 1}", 0.5 
                ' .Add "mystery_double_bonus{current_player.bonus_x == 1}", 0.5  
                ' .Add "mystery_relaxed_combos{current_player.combos_relaxed == 0}", 0.5
                ' .Add "activate_nuke{current_player.nuke_acquired == 0}", 0.5
                '.Add "mystery_eb_is_lit{current_player.eb_ready == 0}", 0.1
                .ForceAll = False
                .ForceDifferent = True
            End With
        End With

        With .Shots("mystery_ready")
            .Profile = "qualified_shot"
            With .Tokens()
                .Add "lights", "l58"
                .Add "color", PscColor("l58")
            End With
            With .ControlEvents()
                .Events = Array("mystery_is_ready")
                .State = 1
            End With
            .RestartEvents = Array("select_random_mystery")
        End With

        With .Shots("inlane_1")
            .Profile = "inlane"
            .Switches = Array("s_LeftInlane")
            .RestartEvents = Array("mystery_is_ready")
            With .Tokens()
                .Add "lights", "l63"
            End With
            With .ControlEvents()
                .Events = Array("light_inlanes")
                .State = 1
            End With
        End With

        With .Shots("inlane_2")
            .Profile = "inlane"
            .Switches = Array("s_RightInlane")
            .RestartEvents = Array("mystery_is_ready")
            With .Tokens()
                .Add "lights", "l64"
            End With
            With .ControlEvents()
                .Events = Array("light_inlanes")
                .State = 1
            End With
        End With

        With .ShotProfiles("inlane")
            .AdvanceOnHit = False
            With .States("unlit")
                .Key = "key_inlane_unlit"
                .Show = "off"
            End With
            With .States("lit")
                .Show = "flicker_color_on"
                .Speed = 4
                With .Tokens()
                    .Add "color", PscColor("l63")   ' inlanes l63, l64
                End With
            End With
        End With

        With .SoundPlayer()
            With .EventName("select_random_mystery")
                .Key = "key_voc_mystery"
                .Sound = "voc_mystery"
            End With
        End With
    End With
End Sub
