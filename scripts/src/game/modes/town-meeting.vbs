
' Town Meeting Mode

Const TownMeetingTime = 60   'seconds
Const TownMeetingLukesTime = 20   'seconds

Sub CreateTownMeetingMode()
    Dim tm_shots, shot, shotNames

    tm_shots = Array( _
        NewShot("tm_left_ramp", "s_complete_left_ramp_active", "l53", "tm_ramps"), _
        NewShot("tm_right_ramp", "s_complete_right_ramp_active", "l55", "tm_ramps"), _
        NewShot("tm_captive", "s_captive_ball_active", "l57", "tm_captives"), _
        NewShot("tm_left_orbit", "left_orbit_sequence_hit", "l51", "tm_orbits"), _
        NewShot("tm_right_orbit", "right_orbit_sequence_hit", "l52", "tm_orbits") _
    )
    shotNames = Array("tm_left_ramp", "tm_right_ramp", "tm_captive", "tm_left_orbit", "tm_right_orbit")

    With CreateGlfMode("town_meeting", 680)

        'Define the events that start and stop this mode
        .StartEvents = Array("start_town_meeting")
        .StopEvents = Array("mode_base_stopping", "bonus_start", "timer_town_meeting_post_mode_complete")

        With .EventPlayer()
            'Scoring
            .Add "tm_shot_hit", Array(ModeScoreEvent(TownMeetingShotScore))

            .Add "mode_town_meeting_started", Array(ModeScoreEvent(ModeStartScore), "base_music_stop", ModeSlideEvent("play_town_meeting_mode_slide", "TOWN MEETING", "HIT FLASHING SHOTS TO SCORE"))
            .Add "mode_town_meeting_stopping", Array("tm_shots_off")
            'Lasted the full timer without draining
            .Add "timer_tm_mode_complete" & ModeOutroCondition(), Array("town_meeting_post_mode")
            '...and the completion award, only if the mode scored a shot (see ModeScoredCondition)
            .Add "timer_tm_mode_complete" & ModeScoredCondition("mode_town_meeting_score"), Array(ModeScoreEvent(ModeCompleteScore))

            .Add "town_meeting_post_mode", Array("tm_shots_off", "stop_tm_music", "play_town_meeting_post_mode")
            .Add "timer_town_meeting_post_mode_complete", Array("base_music_start")
            .Add "timer_town_meeting_intro_delay_complete", Array("start_tm_music")
            .Add "timer_onestepbeyond_complete", Array("release_scoop_hold", "tm_start_shots")

            .Add "tm_lukes_lit_hit" & ModeOutroCondition(), Array("tm_start_shots", ModeScoreEvent(TownMeetingLukesShotScore))

            ' .Add "tm_shot_group_unlit_complete", Array("light_lukes")
            ' Not in the outro: the tm_lukes timer isn't stopped there, and the scoop or the
            ' hurry-up can resume it, so this would relight Luke's (see ModeOutroCondition)
            .Add "timer_tm_lukes_complete" & ModeOutroCondition(), Array("tm_shots_off", "light_lukes", "play_tm_coffee", "jackpot_sweep")

            .Add "skip_minigame_intro{device.timers.town_meeting_intro_delay.ticks > 0}", Array("skip_town_meeting_intro", "stop_town_meeting_intro1", "stop_town_meeting_intro2")

            ' The shots are off in the outro already; this is belt and braces
            For Each shot In tm_shots
                .Add shot.Name & "_lit_hit" & ModeOutroCondition(), Array("tm_shot_hit")
            Next

            .Add "tm_reset_shots", Array("tm_shots_off","tm_start_shots")
        End With

        With .Timers("onestepbeyond")
            .StartRunning = False
            .Direction = "down"
            .StartValue = 3
            .EndValue = 0
            .TickInterval = 1000
            With .ControlEvents()
                .EventName = "start_tm_music"
                .Action = "start"
            End With
        End With

        With .Timers("town_meeting_post_mode")
            .StartRunning = False
            .Direction = "down"
            .StartValue = 6
            .EndValue = 0
            .TickInterval = 1000
            With .ControlEvents()
                .EventName = "town_meeting_post_mode"
                .Action = "start"
            End With
        End With

        With .Timers("town_meeting_intro_delay")
            .StartRunning = True
            .Direction = "down"
            .StartValue = 5
            .EndValue = 0
            .TickInterval = 1000    ' Tick every 1 second (1000 ms)
            With .ControlEvents()
                .EventName = "play_voc_tm_punctuality_dirty"
                .Action = "jump"
                .Value = 4
            End With
            With .ControlEvents()
                .EventName = "play_voc_tm_gavelx3"
                .Action = "jump"
                .Value = 7
            End With
            With .ControlEvents
                .EventName = "skip_town_meeting_intro"
                .Action = "jump"
                .Value = 0
            End With
        End With

        With .Timers("tm_lukes")
            .StartRunning = False
            .Direction = "down"
            .StartValue = TownMeetingLukesTime
            .EndValue = 0
            .TickInterval = 1000
            With .ControlEvents
                .EventName = "tm_start_shots"
                .Action = "restart"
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
            With .EventName("mode_town_meeting_started")
                .Add "play_voc_tm_punctuality_dirty", 1
                .Add "play_voc_tm_gavelx3", 1
            End With
        End With

        With .SoundPlayer()
            With .EventName("start_tm_music")
                .Key = "key_mus_tm"
                .Sound = "mus_tm"
            End With
            With .EventName("stop_tm_music")
                .Key = "key_mus_tm"
                .Sound = "mus_tm"
                .Action = "stop"
            End With
            With .EventName("play_voc_tm_punctuality_dirty")
                .Key = "key_voc_tm_punctuality_dirty"
                .Sound = "voc_tm_punctuality_dirty"
            End With
            With .EventName("stop_town_meeting_intro1")
                .Key = "key_voc_tm_punctuality_dirty"
                .Sound = "voc_tm_punctuality_dirty"
                .Action = "stop"
            End With
            With .EventName("play_voc_tm_gavelx3")
                .Key = "key_voc_tm_gavelx3"
                .Sound = "voc_tm_gavelx3"
            End With
            With .EventName("stop_town_meeting_intro2")
                .Key = "key_voc_tm_gavelx3"
                .Sound = "voc_tm_gavelx3"
                .Action = "stop"
            End With
            With .EventName("tm_start_shots")
                .Key = "key_sfx_tm_gavel"
                .Sound = "sfx_tm_gavel"
            End With
            With .EventName("play_tm_coffee")
                .Key = "key_voc_tm_coffee_in_an_iv"
                .Sound = "voc_tm_coffee_in_an_iv"
                .Priority = 50
            End With
            With .EventName("play_town_meeting_post_mode")
                .Key = "key_voc_tm_meetingadjourned"
                .Sound = "voc_tm_meetingadjourned"
                .Priority = 100
            End With
        End With

        With .SlidePlayer()
            With .EventName("play_town_meeting_mode_slide")
                .Slide = "mode"
                .Action = "play"
                .Priority = 1000
            End With
            With .EventName("mode_town_meeting_stopping")
                .Slide = "mode"
                .Action = "remove"
            End With
        End With

        With .VariablePlayer()
            'The outro: nothing scores and the mode's timers can't complete again (ModeOutroCondition)
            With .EventName("town_meeting_post_mode")
                With .Variable("timed_mode_outro")
                    .Action = "set"
                    .Int = 1
                End With
            End With
            With .EventName("mode_town_meeting_stopping")
                With .Variable("timed_mode_outro")
                    .Action = "set"
                    .Int = 0
                End With
            End With

            'Mode complete: the post-mode outro follows
            With .EventName("timer_tm_mode_complete" & ModeScoredCondition("mode_town_meeting_score"))
                With .Variable("mode_town_meeting_score")
                    .Action = "add"
                    .Int = ModeCompleteScore
                End With
                With .Variable("mode_display_score")
                    .Action = "add"
                    .Int = ModeCompleteScore
                End With
            End With

            With .EventName("mode_town_meeting_started")
                'See ModeOutroCondition
                With .Variable("timed_mode_outro")
                    .Action = "set"
                    .Int = 0
                End With
                'Start award, before mode_display_score is copied from it below
                With .Variable("mode_town_meeting_score")
                    .Action = "add"
                    .Int = ModeStartScore
                End With
                'What the mode has scored so far, so completion can tell if it scored a shot
                With .Variable("timed_mode_score_at_start")
                    .Action = "set"
                    .Int = "{current_player.mode_town_meeting_score}"
                End With
                With .Variable("mode_display_score")
                    .Action = "set"
                    .Int = "{current_player.mode_town_meeting_score}"
                End With
                'Show the full time now, not the last mode's leftover value (B15)
                With .Variable("mode_display_timer")
                    .Action = "set"
                    .String = ModeTimeExpr(TownMeetingTime)
                End With
            End With

            With .EventName("timer_tm_mode_tick")
                With .Variable("mode_display_timer")
                    .Action = "set"
                    .String = "kwargs.ticks_remaining"
                End With
            End With

            With .EventName("tm_shot_hit")
                With .Variable("mode_display_score")
                    .Action = "add"
                    .Int = TownMeetingShotScore
                End With
                With .Variable("mode_town_meeting_score")
                    .Action = "add"
                    .Int = TownMeetingShotScore
                End With
            End With

            With .EventName("tm_lukes_lit_hit")
                With .Variable("mode_display_score")
                    .Action = "add"
                    .Int = TownMeetingLukesShotScore
                End With
                With .Variable("mode_town_meeting_score")
                    .Action = "add"
                    .Int = TownMeetingLukesShotScore
                End With
            End With
        End With

        With .Timers("tm_mode")
            .StartRunning = False
            .Direction = "down"      ' Count down
            .StartValue = ModeTimeExpr(TownMeetingTime)
            .EndValue = 0            ' End at 0
            .TickInterval = 1000     ' Tick every 1 second (1000 ms)
            With .ControlEvents
                .EventName = "timer_onestepbeyond_complete"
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
            With .EventName("tm_start_shots")
                .Add "town_meeting_deer_start", 1
                .Add "town_meeting_cartkiosk_start", 1
            End With
        End With

        With .Shots("tm_lukes")
            .Profile = "tm_profile"   'defined below
            .Switch = "s_DropTargetKicker"
            'Luke's is the big shot (TownMeetingLukesShotScore): JackpotColor, not
            'tm_profile's BasicShotColor (shot tokens win over the profile's)
            With .Tokens()
                .Add "lights", "l60"
                .Add "color", JackpotColor
            End With
            With .ControlEvents()
                .Events = Array("tm_lukes_lit_hit", "tm_shots_off")
                .State = 0
            End With
            With .ControlEvents()
                .Events = Array("light_lukes")
                .State = 1
            End With
        End With

        With .ShotGroups("tm_shot_group")
            .Shots = shotNames
        End With

        For Each shot In tm_shots
            With .Shots(shot.Name)
                .Profile = "tm_profile"   'defined below
                .HitEvents = Array(shot.HitEvent)
                With .Tokens()
                    .Add "lights", shot.Light
                End With
                With .ControlEvents()
                    .Events = Array(shot.Name & "_lit_hit", "tm_shots_off")
                    .State = 0
                End With
                With .ControlEvents()
                    .Events = Array("tm_start_shots")
                    .State = 1
                End With
            End With
        Next

        With .ShotProfiles("tm_profile")
            .AdvanceOnHit = False
            With .States("unlit")
                .Key = "key_tm_unlit"
                .Show = "off"
            End With
            With .States("lit")
                .Key = "key_tm_lit"
                .Show = "flash_color"
                .Speed = 15
                .Priority = 1000
                With .Tokens()
                    .Add "color", BasicShotColor
                End With
            End With
        End With
    End With
End Sub