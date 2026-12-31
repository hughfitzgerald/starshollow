' Founder's Day Punch Mode

Const FdPunchTime = 60   'seconds
Const FdPunchRoamSeconds = 4   'the roaming jackpot moves to another shot this often

Sub CreateFdPunchMode()
    Dim fd_punch_shots, jackpot_spots, jackpot_lights2, shot, x
    ' The two scoring shots are the kickers. The orbit redirects stop the ball
    ' going round, so each orbit arrow leads to a kicker: l51 (left orbit) and
    ' l60 both mean Luke's, l52 (right orbit) and l61 both mean the Mansion
    ' (per Stephen, Dec 7).
    fd_punch_shots = Array( _
        NewShot("fd_punch_orbit_left",  "s_DropTargetKicker_active",       "l51", "fd_punch_lukes_group"), _
        NewShot("fd_punch_lukes",       "s_DropTargetKicker_active",       "l60", "fd_punch_lukes_group"), _
        NewShot("fd_punch_orbit_right", "s_HiddenUpperRightKicker_active", "l52", "fd_punch_mansion_group"), _
        NewShot("fd_punch_mansion",     "s_HiddenUpperRightKicker_active", "l61", "fd_punch_mansion_group") _
    )
    ' Where the roaming jackpot can sit. Luke's and the Mansion light both of
    ' their arrows (jackpot_lights2); the others light one insert.
    jackpot_spots = Array( _
        NewShot("fd_punch_jp_left_ramp",  "s_complete_left_ramp_active",     "l53", ""), _
        NewShot("fd_punch_jp_right_ramp", "s_complete_right_ramp_active",    "l55", ""), _
        NewShot("fd_punch_jp_scoop",      "s_VUK1_active",                   "l59", ""), _
        NewShot("fd_punch_jp_lukes",      "s_DropTargetKicker_active",       "l60", ""), _
        NewShot("fd_punch_jp_mansion",    "s_HiddenUpperRightKicker_active", "l61", ""), _
        NewShot("fd_punch_jp_captive",    "s_captive_ball_active",           "l57", "") _
    )
    jackpot_lights2 = Array("", "", "", "l51", "l52", "")
    With CreateGlfMode("fd_punch", 700)

        'Define the events that start and stop this mode
        .StartEvents = Array("start_fd_punch")
        .StopEvents = Array("mode_base_stopping", "bonus_start", "timer_fd_punch_post_mode_complete")

        With .EventPlayer()
            'Scoring
            .Add "fd_punch_shot_hit", Array(ModeScoreEvent(FdPunchShotScore))

            .Add "mode_fd_punch_started", Array(ModeScoreEvent(ModeStartScore), "base_music_stop", "open_left_orbit_diverter", "open_right_orbit_diverter", "dt1_knockdown", ModeSlideEvent("play_fd_punch_mode_slide", "FOUNDER'S DAY PUNCH", "SHOOT LUKE'S OR MANSION TO SCORE"))
            .Add "mode_fd_punch_stopping", Array("fd_punch_shots_off", "close_left_orbit_diverter", "close_right_orbit_diverter", "stop_fd_punch_music")
            .Add "fd_punch_post_mode", Array("fd_punch_shots_off", "close_left_orbit_diverter", "close_right_orbit_diverter", "stop_fd_punch_music", "play_fd_punch_post_mode", "fd_punch_jackpot_off")
            .Add "timer_fd_punch_post_mode_complete", Array("base_music_start")
            'Lasted the full timer without draining
            .Add "timer_fd_punch_mode_complete" & ModeOutroCondition(), Array("fd_punch_post_mode")
            '...and the completion award, only if the mode scored a shot (see ModeScoredCondition)
            .Add "timer_fd_punch_mode_complete" & ModeScoredCondition("mode_fd_punch_score"), Array(ModeScoreEvent(ModeCompleteScore))

            .Add "s_complete_left_ramp_active", Array("fd_punch_right_redirect")
            
            .Add "fd_punch_right_redirect", Array("close_right_orbit_diverter")
            .Add "timer_fd_punch_right_redirect_complete", Array("open_right_orbit_diverter")

            

            .Add "timer_fd_punch_intro_delay_complete", Array("release_scoop_hold","start_fd_punch_music", "fd_punch_jackpot_move")

            ' For Each shot In fd_punch_shots
            '     .Add shot.Name & "_hit", Array("fd_punch_shot_hit")
            ' Next

            ' Luke's and the Mansion are the mode's shots, and also two of the roaming
            ' jackpot's spots (3 and 4 in jackpot_spots below). With the jackpot on one,
            ' a hit there pays the jackpot only, not the shot as well. Neither scores in the
            ' outro (see ModeOutroCondition); the roaming jackpot is off by then anyway.
            .Add "s_HiddenUpperRightKicker_active{current_player.fd_punch_jackpot_shot != 4 and current_player.timed_mode_outro == 0}", Array("fd_punch_shot_hit")
            .Add "s_DropTargetKicker_active{current_player.fd_punch_jackpot_shot != 3 and current_player.timed_mode_outro == 0}", Array("fd_punch_shot_hit")

            ' Cross-table super jackpot (T12): Luke's then Mansion within 2 s (base's
            ' lukes_mansion sequence shot). Base skips its own smaller award in this mode.
            .Add "lukes_mansion_hit" & ModeOutroCondition(), Array("fd_punch_super_jackpot", ModeScoreEvent(FdPunchSuperJackpotScore))

            ' Roaming jackpot (T12, reworked D80): one of six spots (both ramps, the
            ' scoop, Luke's, the Mansion, the captive ball) is lit in JackpotColor,
            ' and it moves to another every FdPunchRoamSeconds, or when it's collected
            .Add "timer_fd_punch_roaming_jackpot_complete", Array("fd_punch_jackpot_move")
            .Add "fd_punch_roaming_jackpot_hit", Array(ModeScoreEvent(FdPunchRoamingJackpotScore), "fd_punch_jackpot_move", "jackpot_sweep")
            For x = 0 To UBound(jackpot_spots)
                .Add jackpot_spots(x).HitEvent & "{current_player.fd_punch_jackpot_shot == " & x & "}", Array("fd_punch_roaming_jackpot_hit")
            Next
        End With

        With .RandomEventPlayer()
            With .EventName("fd_punch_jackpot_move")
                For x = 0 To UBound(jackpot_spots)
                    .Add "fd_punch_jackpot_to_" & x, 1
                Next
                .ForceDifferent = True
                .ForceAll = False
            End With
        End With

        With .Timers("fd_punch_roaming_jackpot")
            .StartRunning = False
            .Direction = "down"
            .StartValue = FdPunchRoamSeconds
            .EndValue = 0
            .TickInterval = 1000
            With .ControlEvents
                .EventName = "fd_punch_jackpot_move"
                .Action = "restart"
            End With
            With .ControlEvents
                .EventName = "fd_punch_jackpot_off"
                .Action = "stop"
            End With
            ' Hold the jackpot where it is while the scoop has the ball
            With .ControlEvents
                .EventName = "balldevice_scoop_ball_entered"
                .Action = "pause"
            End With
            With .ControlEvents
                .EventName = "scoop_eject_show_complete{current_player.fd_punch_jackpot_shot >= 0}"
                .Action = "start"
            End With
        End With

        With .ShowPlayer()
            For x = 0 To UBound(jackpot_spots)
                With .EventName("fd_punch_jackpot_to_" & x)
                    .Key = "key_fd_punch_roaming_jackpot"
                    If jackpot_lights2(x) = "" Then
                        .Show = "flash_color_with_fade"
                    Else
                        .Show = "flash_color_with_fade_pair"
                    End If
                    .Speed = 5
                    .Priority = 5   ' above the mode's own shot lights
                    With .Tokens()
                        .Add "lights", jackpot_spots(x).Light
                        If jackpot_lights2(x) <> "" Then .Add "lights2", jackpot_lights2(x)
                        .Add "fade", 100
                        .Add "color", JackpotColor
                    End With
                End With
            Next
            With .EventName("fd_punch_jackpot_off")
                .Key = "key_fd_punch_roaming_jackpot"
                .Show = "off"
                .Action = "stop"
            End With

            ' After Luke's, both Mansion arrows flash fast for the super jackpot (not in the outro)
            With .EventName("s_DropTargetKicker_active" & ModeOutroCondition())
                .Key = "key_fd_punch_super_jackpot"
                .Show = "flash_color_with_fade_pair"
                .Speed = 20
                .Priority = 6
                With .Tokens()
                    .Add "lights", "l61"
                    .Add "lights2", "l52"
                    .Add "fade", 50
                    .Add "color", JackpotColor
                End With
            End With
            With .EventName("lukes_mansion_hit")
                .Key = "key_fd_punch_super_jackpot"
                .Show = "off"
                .Action = "stop"
            End With
            With .EventName("sequence_shot_lukes_mansion_timeout")
                .Key = "key_fd_punch_super_jackpot"
                .Show = "off"
                .Action = "stop"
            End With
        End With

        With .Timers("fd_punch_post_mode")
            .StartRunning = False
            .Direction = "down"
            .StartValue = 5
            .EndValue = 0
            .TickInterval = 1000
            With .ControlEvents()
                .EventName = "fd_punch_post_mode"
                .Action = "start"
            End With
        End With

        With .Timers("fd_punch_intro_delay")
            .StartRunning = True
            .Direction = "down"
            .StartValue = 5
            .EndValue = 0
            .TickInterval = 1000    ' Tick every 1 second (1000 ms)
            With .ControlEvents
                .EventName = "skip_minigame_intro{device.timers.fd_punch_intro_delay.ticks > 0}"
                .Action = "jump"
                .Value = 0
            End With
        End With

        With .Timers("fd_punch_right_redirect")
            .StartRunning = False
            .Direction = "down"
            .StartValue = 1
            .EndValue = 0
            .TickInterval = 1000
            With .ControlEvents
                .EventName = "fd_punch_right_redirect"
                .Action = "restart"
            End With 
            With .ControlEvents
                .EventName = "mode_fd_punch_stopping"
                .Action = "stop"
            End With
        End With

        With .SoundPlayer()
            With .EventName("mode_fd_punch_started")
                .Key = "key_voc_fd_punch_intro"
                .Sound = "voc_fd_punch_intro"
                .Priority = 100
            End With
            With .EventName("play_fd_punch_post_mode")
                .Key = "key_voc_fd_punch_idontfeelgood"
                .Sound = "voc_fd_punch_idontfeelgood"
                .Priority = 100
            End With
            With .EventName("start_fd_punch_music")
                .Key = "key_mus_fd_punch"
                .Sound = "mus_fd_punch"
            End With
            With .EventName("stop_fd_punch_music")
                .Key = "key_mus_fd_punch"
                .Sound = "mus_fd_punch"
                .Action = "stop"
            End With
            With .EventName("fd_punch_voc_1")
                .Key = "key_voc_fd_punch_bathroom"
                .Sound = "voc_fd_punch_bathroom"
            End With
            With .EventName("fd_punch_voc_2")
                .Key = "key_voc_fd_punch_fallinahole"
                .Sound = "voc_fd_punch_fallinahole"
            End With
            With .EventName("fd_punch_voc_3")
                .Key = "key_voc_fd_punch_ifwegetmarried"
                .Sound = "voc_fd_punch_ifwegetmarried"
            End With
            With .EventName("fd_punch_voc_4")
                .Key = "key_voc_fd_punch_keepwalking"
                .Sound = "voc_fd_punch_keepwalking"
            End With
            With .EventName("fd_punch_voc_5")
                .Key = "key_voc_fd_punch_myface"
                .Sound = "voc_fd_punch_myface"
            End With
            With .EventName("fd_punch_voc_6")
                .Key = "key_voc_fd_punch_pattys_punch"
                .Sound = "voc_fd_punch_pattys_punch"
            End With
            With .EventName("fd_punch_voc_7")
                .Key = "key_voc_fd_punch_spank"
                .Sound = "voc_fd_punch_spank"
            End With
            With .EventName("fd_punch_voc_8")
                .Key = "key_voc_fd_punch_spreaditaround"
                .Sound = "voc_fd_punch_spreaditaround"
            End With
            With .EventName("fd_punch_voc_9")
                .Key = "key_voc_fd_punch_takemyshoes"
                .Sound = "voc_fd_punch_takemyshoes"
            End With
            With .EventName("fd_punch_voc_10")
                .Key = "key_voc_fd_punch_tasty"
                .Sound = "voc_fd_punch_tasty"
            End With
            With .EventName("fd_punch_voc_11")
                .Key = "key_voc_fd_punch_thirsty"
                .Sound = "voc_fd_punch_thirsty"
            End With
            With .EventName("fd_punch_voc_12")
                .Key = "key_voc_fd_punch_touchingmystuff"
                .Sound = "voc_fd_punch_touchingmystuff"
            End With
            With .EventName("fd_punch_voc_13")
                .Key = "key_voc_fd_punch_twoplustwo"
                .Sound = "voc_fd_punch_twoplustwo"
            End With
            With .EventName("fd_punch_voc_14")
                .Key = "key_voc_fd_punch_wherehewasgoing"
                .Sound = "voc_fd_punch_wherehewasgoing"
            End With
            With .EventName("fd_punch_voc_15")
                .Key = "key_voc_fd_punch_atmisspattys"
                .Sound = "voc_fd_punch_atmisspattys"
            End With
        End With

        With .SlidePlayer()
            With .EventName("play_fd_punch_mode_slide")
                .Slide = "mode"
                .Action = "play"
                .Priority = 1000
            End With
            With .EventName("mode_fd_punch_stopping")
                .Slide = "mode"
                .Action = "remove"
            End With
        End With

        With .VariablePlayer()
            'The outro: nothing scores and the mode's timers can't complete again (ModeOutroCondition)
            With .EventName("fd_punch_post_mode")
                With .Variable("timed_mode_outro")
                    .Action = "set"
                    .Int = 1
                End With
            End With
            With .EventName("mode_fd_punch_stopping")
                With .Variable("timed_mode_outro")
                    .Action = "set"
                    .Int = 0
                End With
            End With

            'Mode complete: the post-mode outro follows
            With .EventName("timer_fd_punch_mode_complete" & ModeScoredCondition("mode_fd_punch_score"))
                With .Variable("mode_fd_punch_score")
                    .Action = "add"
                    .Int = ModeCompleteScore
                End With
                With .Variable("mode_display_score")
                    .Action = "add"
                    .Int = ModeCompleteScore
                End With
            End With

            With .EventName("fd_punch_left_redirect")
                With .Variable("fd_punch_left_redirect")
                    .Action = "set"
                    .Int = 1
                End With
            End With
            With .EventName("fd_punch_no_left_redirect")
                With .Variable("fd_punch_left_redirect")
                    .Action = "set"
                    .Int = 0
                End With
            End With

            With .EventName("mode_fd_punch_started")
                'See ModeOutroCondition
                With .Variable("timed_mode_outro")
                    .Action = "set"
                    .Int = 0
                End With
                'Roaming jackpot not lit until the intro is over
                With .Variable("fd_punch_jackpot_shot")
                    .Action = "set"
                    .Int = -1
                End With
                'Start award, before mode_display_score is copied from it below
                With .Variable("mode_fd_punch_score")
                    .Action = "add"
                    .Int = ModeStartScore
                End With
                'What the mode has scored so far, so completion can tell if it scored a shot
                With .Variable("timed_mode_score_at_start")
                    .Action = "set"
                    .Int = "{current_player.mode_fd_punch_score}"
                End With
                With .Variable("mode_display_score")
                    .Action = "set"
                    .Int = "{current_player.mode_fd_punch_score}"
                End With
                'Show the full time now, not the last mode's leftover value (B15)
                With .Variable("mode_display_timer")
                    .Action = "set"
                    .String = ModeTimeExpr(FdPunchTime)
                End With
            End With

            With .EventName("timer_fd_punch_mode_tick")
                With .Variable("mode_display_timer")
                    .Action = "set"
                    .String = "kwargs.ticks_remaining"
                End With
            End With

            With .EventName("fd_punch_shot_hit")
                With .Variable("mode_display_score")
                    .Action = "add"
                    .Int = FdPunchShotScore
                End With
                With .Variable("mode_fd_punch_score")
                    .Action = "add"
                    .Int = FdPunchShotScore
                End With
            End With

            With .EventName("fd_punch_super_jackpot")
                With .Variable("mode_display_score")
                    .Action = "add"
                    .Int = FdPunchSuperJackpotScore
                End With
                With .Variable("mode_fd_punch_score")
                    .Action = "add"
                    .Int = FdPunchSuperJackpotScore
                End With
            End With

            With .EventName("fd_punch_roaming_jackpot_hit")
                With .Variable("mode_display_score")
                    .Action = "add"
                    .Int = FdPunchRoamingJackpotScore
                End With
                With .Variable("mode_fd_punch_score")
                    .Action = "add"
                    .Int = FdPunchRoamingJackpotScore
                End With
            End With

            For x = 0 To UBound(jackpot_spots)
                With .EventName("fd_punch_jackpot_to_" & x)
                    With .Variable("fd_punch_jackpot_shot")
                        .Action = "set"
                        .Int = x
                    End With
                End With
            Next
            With .EventName("fd_punch_jackpot_off")
                With .Variable("fd_punch_jackpot_shot")
                    .Action = "set"
                    .Int = -1
                End With
            End With
        End With

        With .Timers("fd_punch_mode")
            .StartRunning = False
            .Direction = "down"      ' Count down
            .StartValue = ModeTimeExpr(FdPunchTime)
            .EndValue = 0            ' End at 0
            .TickInterval = 1000     ' Tick every 1 second (1000 ms)
            With .ControlEvents
                .EventName = "timer_fd_punch_intro_delay_complete"
                .Action = "start"
            End With
            With .ControlEvents
                .EventName = "balldevice_scoop_ball_entered"
                .Action = "pause"
            End With
            With .ControlEvents
                .EventName = "scoop_eject_show_complete"
                .Action = "start"
            End With
            With .ControlEvents
                .EventName = "start_hurryup_timer"
                .Action = "pause"
            End With
            With .ControlEvents
                .EventName = "hurryup_is_over"
                .Action = "start"
            End With
        End With

        With .RandomEventPlayer()
            With .EventName("s_DropTargetKicker_active")
                .Add "fd_punch_left_redirect", 1
                .Add "fd_punch_no_left_redirect", 1
                .ForceAll = False
                .ForceDifferent = False
            End With
            With .EventName("s_HiddenUpperRightKicker_active")
                .Add "fd_punch_right_redirect", 1
                .Add "fd_punch_no_redirect", 1
                .ForceAll = False
                .ForceDifferent = False
            End With
            With .EventName("fd_punch_shot_hit")
                .Add "fd_punch_voc_1", 1
                .Add "fd_punch_voc_2", 1
                .Add "fd_punch_voc_3", 1
                .Add "fd_punch_voc_4", 1
                .Add "fd_punch_voc_5", 1
                .Add "fd_punch_voc_6", 1
                .Add "fd_punch_voc_7", 1
                .Add "fd_punch_voc_8", 1
                .Add "fd_punch_voc_9", 1
                .Add "fd_punch_voc_10", 1
                .Add "fd_punch_voc_11", 1
                .Add "fd_punch_voc_12", 1
                .Add "fd_punch_voc_13", 1
                .Add "fd_punch_voc_14", 1
                .Add "fd_punch_voc_15", 1
                .ForceAll = True
                .ForceDifferent = True
            End With
        End With

        For Each shot In fd_punch_shots
            With .Shots(shot.Name)
                .HitEvents = Array(shot.HitEvent)
                .Profile = "mode_shot_flash"
                With .Tokens()
                    .Add "lights", shot.Light
                    .Add "color", BasicShotColor
                End With
                With .ControlEvents()
                    .Events = Array("mode_fd_punch_started")
                    .State = 1
                End With
                With .ControlEvents()
                    .Events = Array("mode_fd_punch_stopping", "fd_punch_post_mode")
                    .State = 0
                End With
            End With
        Next
    End With
End Sub