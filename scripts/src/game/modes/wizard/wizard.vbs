Sub CreateWizardMode()
    With CreateGlfMode("wizard", 1500)
        .StartEvents = Array("start_wizard")
        .StopEvents = Array("stop_wizard")

        With .EventPlayer()
            .Add "mode_wizard_started", Array("gi_lights_off", "kill_flippers", "magnet_enable")
        End With
    End With
End Sub