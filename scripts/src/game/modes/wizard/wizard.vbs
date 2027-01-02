Sub CreateWizardMode()
    With CreateGlfMode("wizard", 1500)
        .StartEvents = Array("start_wizard")
        .StopEvents = Array("stop_wizard")

        With .EventPlayer()
            .Add "mode_wizard_started", Array("gi_lights_off", "kill_flippers", "enable_magnet")

            .Add "ball_save_wizard_phase_1_saving_ball", Array("kill_flippers")
            .Add "magnet_mag1_grabbing_ball", Array("enable_flippers")

            .Add "balldevice_scoop_ball_entered", Array("release_scoop_hold")
        End With

        ' PHASE 1:
        ' - use a timer to make this timed from the first ball save for Y seconds (60 seconds?)
        ' - disable flippers on start
        ' - enable flippers every time a ball hits the magnet
        ' - magnet flings you after X seconds
        ' - disable flippers on every ball save
        With .BallSaves("wizard_phase_1")
            ' .ActiveTime = 60000
            ' .BallsToSave = 1
            .AutoLaunch = True
            .EnableEvents = Array("mode_wizard_started", "ball_save_wizard_phase_1_saving_ball")
            .TimerStartEvents = Array("mode_wizard_started")
            .OnlyLastBall = True
        End With

        With .Multiballs("wizard_add")
            .StartEvents = Array("mode_wizard_started")
            .AddABallEvents = Array("s_HiddenUpperRightKicker_active")
            .BallCount = 1
            .BallCountType = "total"
        End With
    End With
End Sub