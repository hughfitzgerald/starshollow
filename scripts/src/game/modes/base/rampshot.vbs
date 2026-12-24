

' Ramp Shot Mode
'
'  - When a ball hits ramp, and the ramp shot light gets lit.
'  - If the ramp is made again points and bonus are awarded, and the ramp shot timer resets
'  - If the ramp is hit three times in a row then the EB light is lit.
'  - This mode is disabled during multiball since it might conflict with the jackpot shot


Const RampShotTime = 4   'seconds

Sub CreateRampshotsMode()
    Dim x
    With CreateGlfMode("rampshot", 660)

        'Define the events that start and stop this mode
        .StartEvents = Array("ball_started{machine.game_modes_enabled == 1}", "mode_jd_multiball_stopped", "start_rampshot")
        .StopEvents = Array("mode_base_stopping", "mode_jd_multiball_started", "stop_rampshot", "mode_wizard_started")


        'The event player will respond to events during this mode
        With .EventPlayer()

            'Handle successful ramp hits
            .Add "s_complete_right_ramp_active", Array("light_ramp")

            'The lit ramp's points. The shot profile's transitions post this rather than
            'the score event, which carries kwargs that a transition can't (_scores.vbs).
            .Add "rampshot_lit_ramp_award", Array(ScoreEvent(LitRampScore, WithMultiplier))
            ' .Add "s_complete_right_ramp_active{current_player.shot_ramp == 1}", Array(ScoreEvent(LitRampScore, WithMultiplier),"add_bonus","play_sfx_alert1")

        End With


        ' 'Play sounds specific to this mode
        ' With .SoundPlayer()
        '     With .EventName("play_sfx_alert1")
        '         .Key = "key_sfx_alert1"
        '         .Sound = "sfx_alert1"
        '     End With
        ' End With


        With .Shots("ramp")
            .Profile = "ramp_profile"   'defined below
            With .ControlEvents()
                .Events = Array("timer_ramp_complete","mode_rampshot_started")
                .State = 0
            End With
            With .ControlEvents()
                .Events = Array("light_ramp")
                .State = 1
            End With
        End With


        With .ShotProfiles("ramp_profile")
            With .States("unlit")
                .Key = "key_ramp_unlit"
                .Show = "off"
                With .Tokens()
                    .Add "lights", "l55"
                End With
            End With
            With .States("lit")
                .Key = "key_ramp_lit"
                .Show = "flash_color"
                .Speed = 15
                .Priority = 1000
                With .Tokens()
                    .Add "lights", "l55"
                    .Add "color", JackpotColor
                End With
            End With
        End With


        'Shot timers
        With .Timers("ramp")
            .TickInterval = 1000
            .StartValue = 0
            .EndValue = RampShotTime
            With .ControlEvents()
                .EventName = "light_ramp"
                .Action = "restart"
            End With
        End With

        ' Count three consecutive ramp shots, light EB, then award EB (see targetbank.vbs in example table)
        With .StateMachines("ramp")
            .PersistState = true   'state persists across balls
            .StartingState = "shot1"
            
            'States
            For x = 1 to 3
                With .States("shot"&x)
                    .Label = "Ramp Shot "&x
                    .EventsWhenStarted = Array("light_ramp") 
                End With
            Next
            With .States("completed")
                .Label = "Ramp Shots Completed"
                .EventsWhenStarted = Array("eb_now_lit", "jackpot_sweep")
            End With

            'Transitions
            For x = 1 to 2
                With .Transitions() 
                    .Source = Array("shot"&x)
                    .Target = "shot"&(x+1)
                    .Events = Array("s_complete_right_ramp_active{current_player.shot_ramp == 1}")   'ramp shot made and is lit
                    .EventsWhenTransitioning = Array("rampshot_lit_ramp_award","add_bonus","play_sfx_alert1")
                End With
            Next
            With .Transitions()
                .Source = Array("shot3")
                .Target = "completed"
                .Events = Array("s_complete_right_ramp_active{current_player.shot_ramp == 1}")   'ramp shot made and is lit
                .EventsWhenTransitioning = Array("eb_now_lit","rampshot_lit_ramp_award","add_bonus","play_sfx_alert1")
            End With
            With .Transitions()
                .Source = Array("completed")
                .Target = "shot1"
                .Events = Array("eb_achieved")   'eb achieved, so reset the ramp shots
                .EventsWhenTransitioning = Array("reset_ramp_shots")  'resets shot lights
            End With
        End With


    End With

End Sub