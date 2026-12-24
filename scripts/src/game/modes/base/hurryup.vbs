Const hurryUpDuration = 20 ' Duration in seconds
Const hurryUpTickMs = 100 ' How often the value updates, in milliseconds
Dim hurryUpSteps, hurryUpPointsPerStep

' GlfTimer ticks move by 1, so the timer counts steps and each step is worth hurryUpPointsPerStep.
' Current value = HurryUpStartScore + ticks * hurryUpPointsPerStep
' (HurryUpStartScore and HurryUpEndScore are in _scores.vbs)

Sub CreateHurryupMode()
    Dim x, hurryUpValue
    hurryUpSteps = (hurryUpDuration * 1000) / hurryUpTickMs
    hurryUpPointsPerStep = (HurryUpEndScore - HurryUpStartScore) / hurryUpSteps
    With CreateGlfMode("hurryup", 1100)
        .StartEvents = Array("mode_base_started")
        .StopEvents = Array("mode_base_stopping", "bonus_start", "mode_wizard_started")
        With .EventPlayer()
            ' Shortcut to finish hurryup mode for testing purposes only
            ' .Add "mode_hurryup_started", Array("s_slim_target_ramp2_active", "s_slim_target_ramp3_active", "s_slim_target_ramp4_active", "s_slim_target_hidden1_active", "s_slim_target_hidden2_active")
            
            .Add "star_light_group_on_complete", Array("start_hurryup_timer")
            .Add "start_hurryup_timer", Array("play_hurryup_slide:{points:" & HurryUpStartScore & "}")

            'Each star target scores only when hit unlit
            For x = 1 To 6
                .Add "star_light_" & x & "_unlit_hit", Array(ScoreEvent(StarTargetScore, WithMultiplier))
            Next

            hurryUpValue = HurryUpStartScore & " + device.timers.hurryup.ticks * " & hurryUpPointsPerStep
            ' Carries the current value to the hurryup slide every tick - see the SlidePlayer below
            .Add "timer_hurryup_tick", Array("hurryup_value_updated:{points:" & hurryUpValue & "}")
            .Add "s_DropTargetKicker_active{device.timers.hurryup.ticks != 0}", Array(ScoreEventExpr(hurryUpValue, NoMultiplier), "hurryup_achieved:{points:" & hurryUpValue & "}")

            .Add "timer_hurryup_complete", Array("hurryup_is_over")
            .Add "hurryup_achieved", Array("hurryup_is_over", "jackpot_sweep")
        End With

        With .Timers("hurryup")
            .StartValue = 0
            .EndValue = hurryUpSteps
            .TickInterval = hurryUpTickMs
            .Direction = "up"
            With .ControlEvents()
                .EventName = "start_hurryup_timer"
                .Action = "start"
            End With
            With .ControlEvents()
                .EventName = "hurryup_achieved"
                .Action = "stop"
            End With
            With .ControlEvents()
                .EventName = "hurryup_is_over"
                .Action = "reset"
            End With
        End With

        With .SlidePlayer()
            With .EventName("play_hurryup_slide")
                .Slide = "hurryup"
                .Action = "play"
                .Priority = 1000
            End With
            ' Hands the slide the new (points) kwarg without replaying it
            With .EventName("hurryup_value_updated")
                .Slide = "hurryup"
                .Action = "update"
            End With
            With .EventName("hurryup_is_over")
                .Slide = "hurryup"
                .Action = "remove"
            End With
            With .EventName("hurryup_achieved")
                .Slide = "hurryup_achieved"
                .Action = "play"
            End With
        End With

        ' Luke's (l60) collects the hurry-up: flash it in JackpotColor while it counts (T34)
        With .ShowPlayer()
            With .EventName("start_hurryup_timer")
                .Key = "key_hurryup_lukes"
                .Show = "flash_color_with_fade"
                .Speed = 5
                With .Tokens()
                    .Add "lights", "l60"
                    .Add "fade", 100
                    .Add "color", JackpotColor
                End With
            End With
            With .EventName("hurryup_is_over")
                .Key = "key_hurryup_lukes"
                .Show = "off"
                .Action = "stop"
            End With
        End With

        With .ShotGroups("star_light_group")
            .Shots = Array("star_light_1", "star_light_2", "star_light_3", "star_light_4", "star_light_5", "star_light_6")
            .RestartEvents = Array("star_light_group_on_complete")
        End With

        For x = 1 To 4
            With .Shots("star_light_" & x)
                .Profile = "star_lights"
                With .Tokens()
                    .Add "lights", "l" & (x + 65)
                End With
                .Switch = "s_slim_target_ramp" & x
            End With
        Next
        For x = 1 To 2
            With .Shots("star_light_" & (x + 4))
                .Profile = "star_lights"
                With .Tokens()
                    .Add "lights", "l" & (x + 69)
                End With
                .Switch = "s_slim_target_hidden" & x
            End With
        Next
        
        With .ShotProfiles("star_lights")
            With .States("unlit")
                .Show = "off"
            End With
            With .States("on")
                .Show = "flicker_color_on"
                .Speed = 4
                .Priority = 100
                With .Tokens()
                    .Add "color", StarLightColor
                End With
            End With
        End With

        With .RandomEventPlayer()
            With .EventName("star_target_hit")
                .Add "stars_callout", 1.1
                .Add "hollow_callout", 1
            End With
        End With

        With .SoundPlayer()
            With .EventName("start_hurryup_timer")
                .Key = "key_voc_justhurry"
                .Sound = "voc_justhurry"
            End With
            With .EventName("hurryup_achieved")
                .Key = "key_voc_shocksme"
                .Sound = "voc_shocksme"
            End With
        End With
    End With
End Sub