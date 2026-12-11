' Dinner Mode

Const DinnerTime = 60   'seconds

Sub CreateDinnerMode()
    Dim dinner_shots, shot
    dinner_shots = Array( _
        NewShot("dinner_orbit_left",  "left_orbit_sequence_hit",  "l51", "dinner_orbits"), _
        NewShot("dinner_orbit_right", "right_orbit_sequence_hit", "l52", "dinner_orbits") _
    )
    With CreateGlfMode("dinner", 690)

        'Define the events that start and stop this mode
        .StartEvents = Array("start_dinner")
        .StopEvents = Array("timer_dinner_post_mode_complete", "mode_base_stopping", "bonus_start")

        With .EventPlayer()
            'Scoring
            .Add "dinner_shot_hit", Array(ModeScoreEvent(DinnerShotScore))

            ' The Mansion is a jackpot while it's lit (the dinner_jackpot shot below).
            ' Collecting it unlights it; an orbit (a dinner_shot_hit) relights it.
            .Add "s_HiddenUpperRightKicker_active{current_player.shot_dinner_jackpot == 1}", Array("dinner_jackpot_hit")
            .Add "dinner_jackpot_hit", Array(ModeScoreEvent(DinnerJackpotScore), "dinner_jackpot_unlight", "jackpot_sweep")

            ' Luke's -> Mansion within 2 s (base's lukes_mansion sequence shot): a super
            ' jackpot on top of the Mansion jackpot (T12), so only while it's lit. Base
            ' pays its usual combo instead when it isn't. lukes_mansion_hit comes straight
            ' from the Mansion switch, and dinner_jackpot_unlight a step later, so the
            ' jackpot this combo collects is still lit when this is checked.
            .Add "lukes_mansion_hit{current_player.shot_dinner_jackpot == 1}", Array("dinner_super_jackpot", ModeScoreEvent(DinnerSuperJackpotScore))

            .Add "mode_dinner_started", Array(ModeScoreEvent(ModeStartScore), "base_music_stop", ModeSlideEvent("play_dinner_mode_slide", "FRIDAY NIGHT DINNER", "ORBITS RELIGHT THE MANSION JACKPOT"))
            'Lasted the full timer without draining
            .Add "timer_dinner_mode_complete" & ModeOutroCondition(), Array("dinner_post_mode")
            '...and the completion award, only if the mode scored a shot (see ModeScoredCondition)
            .Add "timer_dinner_mode_complete" & ModeScoredCondition("mode_dinner_score"), Array(ModeScoreEvent(ModeCompleteScore))
            .Add "dinner_post_mode", Array("dinner_shots_off", "stop_dinner_music", "play_dinner_post_mode")
            .Add "timer_dinner_post_mode_complete", Array("base_music_start")

            .Add "timer_dinner_intro_delay_complete", Array("release_scoop_hold","start_dinner_music")

            ' Orbits score until the outro (ModeOutroCondition)
            For Each shot In dinner_shots
                .Add shot.Name & "_hit" & ModeOutroCondition(), Array("dinner_shot_hit")
            Next
        End With

        With .Timers("dinner_post_mode")
            .StartRunning = False
            .Direction = "down"
            .StartValue = 6
            .EndValue = 0
            .TickInterval = 1000
            With .ControlEvents()
                .EventName = "dinner_post_mode"
                .Action = "start"
            End With
        End With

        With .Timers("dinner_intro_delay")
            .StartRunning = True
            .Direction = "down"
            .StartValue = 9
            .EndValue = 0
            .TickInterval = 1000    ' Tick every 1 second (1000 ms)
            With .ControlEvents
                .EventName = "skip_minigame_intro{device.timers.dinner_intro_delay.ticks > 0}"
                .Action = "jump"
                .Value = 0
            End With
        End With

        With .SoundPlayer()
            With .EventName("mode_dinner_started")
                .Key = "key_voc_dinner_lastchancetorun"
                .Sound = "voc_dinner_lastchancetorun"
                .Priority = 100
            End With
            With .EventName("start_dinner_music")
                .Key = "key_mus_dinner"
                .Sound = "mus_dinner"
            End With
            With .EventName("stop_dinner_music")
                .Key = "key_mus_dinner"
                .Sound = "mus_dinner"
                .Action = "stop"
            End With
            With .EventName("dinner_voc_1")
                .Key = "key_voc_dinner_menken"
                .Sound = "voc_dinner_menken"
            End With
            With .EventName("dinner_voc_2")
                .Key = "key_voc_dinner_reno"
                .Sound = "voc_dinner_reno"
            End With
            With .EventName("dinner_voc_3")
                .Key = "key_voc_dinner_ruthless"
                .Sound = "voc_dinner_ruthless"
            End With
            With .EventName("dinner_voc_4")
                .Key = "key_voc_dinner_sorbet"
                .Sound = "voc_dinner_sorbet"
            End With
            With .EventName("dinner_voc_5")
                .Key = "key_voc_dinner_spaghetti"
                .Sound = "voc_dinner_spaghetti"
            End With
            With .EventName("dinner_voc_6")
                .Key = "key_voc_dinner_uglymen"
                .Sound = "voc_dinner_uglymen"
            End With
            With .EventName("dinner_voc_7")
                .Key = "key_voc_dinner_cahoots"
                .Sound = "voc_dinner_cahoots"
            End With
            With .EventName("dinner_voc_8")
                .Key = "key_voc_dinner_deepdown"
                .Sound = "voc_dinner_deepdown"
            End With
            With .EventName("dinner_voc_9")
                .Key = "key_voc_dinner_dirtylibrarian"
                .Sound = "voc_dinner_dirtylibrarian"
            End With
            With .EventName("dinner_voc_10")
                .Key = "key_voc_dinner_heartfelt"
                .Sound = "voc_dinner_heartfelt"
            End With
            With .EventName("dinner_jackpot_voc_1")
                .Key = "key_voc_emily_spasareexploding"
                .Sound = "voc_emily_spasareexploding"
            End With
            With .EventName("dinner_jackpot_voc_2")
                .Key = "key_voc_trix_imnotabee"
                .Sound = "voc_trix_imnotabee"
            End With
            With .EventName("dinner_jackpot_voc_3")
                .Key = "key_voc_richard_twoglassesofwine"
                .Sound = "voc_richard_twoglassesofwine"
            End With
            With .EventName("play_dinner_post_mode")
                .Key = "key_voc_dinner_outro"
                .Sound = "voc_dinner_outro"
                .Priority = 100
            End With
        End With

        With .SlidePlayer()
            With .EventName("play_dinner_mode_slide")
                .Slide = "mode"
                .Action = "play"
                .Priority = 1000
            End With
            With .EventName("mode_dinner_stopping")
                .Slide = "mode"
                .Action = "remove"
            End With
        End With

        With .VariablePlayer()
            'The outro: nothing scores and the mode's timers can't complete again (ModeOutroCondition)
            With .EventName("dinner_post_mode")
                With .Variable("timed_mode_outro")
                    .Action = "set"
                    .Int = 1
                End With
            End With
            With .EventName("mode_dinner_stopping")
                With .Variable("timed_mode_outro")
                    .Action = "set"
                    .Int = 0
                End With
            End With

            'Mode complete: this is also the event the mode stops on
            With .EventName("timer_dinner_mode_complete" & ModeScoredCondition("mode_dinner_score"))
                With .Variable("mode_dinner_score")
                    .Action = "add"
                    .Int = ModeCompleteScore
                End With
                With .Variable("mode_display_score")
                    .Action = "add"
                    .Int = ModeCompleteScore
                End With
            End With

            With .EventName("mode_dinner_started")
                'See ModeOutroCondition
                With .Variable("timed_mode_outro")
                    .Action = "set"
                    .Int = 0
                End With
                'Start award, before mode_display_score is copied from it below
                With .Variable("mode_dinner_score")
                    .Action = "add"
                    .Int = ModeStartScore
                End With
                'What the mode has scored so far, so completion can tell if it scored a shot
                With .Variable("timed_mode_score_at_start")
                    .Action = "set"
                    .Int = "{current_player.mode_dinner_score}"
                End With
                With .Variable("mode_display_score")
                    .Action = "set"
                    .Int = "{current_player.mode_dinner_score}"
                End With
                'Show the full time now, not the last mode's leftover value (B15)
                With .Variable("mode_display_timer")
                    .Action = "set"
                    .String = ModeTimeExpr(DinnerTime)
                End With
            End With

            With .EventName("timer_dinner_mode_tick")
                With .Variable("mode_display_timer")
                    .Action = "set"
                    .String = "kwargs.ticks_remaining"
                End With
            End With

            With .EventName("dinner_shot_hit")
                With .Variable("mode_display_score")
                    .Action = "add"
                    .Int = DinnerShotScore
                End With
                With .Variable("mode_dinner_score")
                    .Action = "add"
                    .Int = DinnerShotScore
                End With
            End With

            With .EventName("dinner_jackpot_hit")
                With .Variable("mode_display_score")
                    .Action = "add"
                    .Int = DinnerJackpotScore
                End With
                With .Variable("mode_dinner_score")
                    .Action = "add"
                    .Int = DinnerJackpotScore
                End With
            End With

            With .EventName("dinner_super_jackpot")
                With .Variable("mode_display_score")
                    .Action = "add"
                    .Int = DinnerSuperJackpotScore
                End With
                With .Variable("mode_dinner_score")
                    .Action = "add"
                    .Int = DinnerSuperJackpotScore
                End With
            End With
        End With

        With .Timers("dinner_mode")
            .StartRunning = False
            .Direction = "down"      ' Count down
            .StartValue = ModeTimeExpr(DinnerTime)
            .EndValue = 0            ' End at 0
            .TickInterval = 1000     ' Tick every 1 second (1000 ms)
            With .ControlEvents
                .EventName = "timer_dinner_intro_delay_complete"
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
            With .EventName("dinner_shot_hit")
                .Add "dinner_voc_1", 1
                .Add "dinner_voc_2", 1
                .Add "dinner_voc_3", 1
                .Add "dinner_voc_4", 1
                .Add "dinner_voc_5", 1
                .Add "dinner_voc_6", 1
                .Add "dinner_voc_7", 1
                .Add "dinner_voc_8", 1
                .Add "dinner_voc_9", 1
                .Add "dinner_voc_10", 1
                .ForceAll = True
                .ForceDifferent = True
            End With
            With .EventName("dinner_jackpot_hit")
                .Add "dinner_jackpot_voc_1", 1
                .Add "dinner_jackpot_voc_2", 1
                .Add "dinner_jackpot_voc_3", 1
                .ForceAll = True
                .ForceDifferent = True
            End With
        End With

        ' The Mansion jackpot, lit in JackpotColor (T35): lit at the start, out once
        ' collected, relit by an orbit. Scoring is in the event player above, so this
        ' shot has no hit events; its state (shot_dinner_jackpot) is the "lit" flag.
        With .Shots("dinner_jackpot")
            .Profile = "mode_shot_flash"
            With .Tokens()
                .Add "lights", "l61"
                .Add "color", JackpotColor
            End With
            With .ControlEvents()
                .Events = Array("mode_dinner_started", "dinner_shot_hit")
                .State = 1
            End With
            With .ControlEvents()
                .Events = Array("mode_dinner_stopping", "dinner_post_mode", "dinner_jackpot_unlight")
                .State = 0
            End With
        End With

        ' After Luke's, the Mansion arrow flashes fast for the super jackpot (when it's lit)
        With .ShowPlayer()
            With .EventName("s_DropTargetKicker_active{current_player.shot_dinner_jackpot == 1}")
                .Key = "key_dinner_super_jackpot"
                .Show = "flash_color_with_fade"
                .Speed = 20
                .Priority = 6   ' above the jackpot shot light
                With .Tokens()
                    .Add "lights", "l61"
                    .Add "fade", 50
                    .Add "color", JackpotColor
                End With
            End With
            With .EventName("lukes_mansion_hit")
                .Key = "key_dinner_super_jackpot"
                .Show = "off"
                .Action = "stop"
            End With
            With .EventName("sequence_shot_lukes_mansion_timeout")
                .Key = "key_dinner_super_jackpot"
                .Show = "off"
                .Action = "stop"
            End With
            With .EventName("dinner_post_mode")
                .Key = "key_dinner_super_jackpot"
                .Show = "off"
                .Action = "stop"
            End With
        End With

        For Each shot In dinner_shots
            With .Shots(shot.Name)
                .HitEvents = Array(shot.HitEvent)
                .Profile = "mode_shot_flash"
                With .Tokens()
                    .Add "lights", shot.Light
                    .Add "color", BasicShotColor
                End With
                With .ControlEvents()
                    .Events = Array("mode_dinner_started")
                    .State = 1
                End With
                With .ControlEvents()
                    .Events = Array("mode_dinner_stopping", "dinner_post_mode")
                    .State = 0
                End With
            End With
        Next
    End With
End Sub