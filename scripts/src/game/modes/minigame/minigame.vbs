' Flipper presses in the plunger lane change the lit minigame. A pick takes several queued
' GLF events, so a second select_minigame posted before the first pick's shot is lit finds
' nothing to clear, and ForceDifferent then lights a second minigame. A VBScript listener runs
' in order, so a flipper press is checked here before it becomes select_minigame:
'  - it needs a minigame already lit, so it can't race the automatic pick at mode start (or
'    the one after a mode or multiball ends);
'  - the gametime debounce drops the second of two presses while the old minigame is still lit.
Dim Minigame_LastFlipperSelect : Minigame_LastFlipperSelect = -100000
Const MINIGAME_FLIPPER_SELECT_DEBOUNCE_MS = 250

Function Minigame_AnyLit()
    Dim minigame
    Minigame_AnyLit = False
    For Each minigame In minigames
        If GetPlayerState("shot_" & minigame.ModeName & "_minigame") = 1 Then
            Minigame_AnyLit = True
            Exit Function
        End If
    Next
End Function

Sub Minigame_OnFlipperSelect(args)
    If gametime - Minigame_LastFlipperSelect < MINIGAME_FLIPPER_SELECT_DEBOUNCE_MS Then Exit Sub
    If Not Minigame_AnyLit() Then Exit Sub
    Minigame_LastFlipperSelect = gametime
    DispatchPinEvent "select_minigame", Null
End Sub

Sub CreateMiniGameMode
    Dim x, minigame

    AddPinEventListener "flipper_select_minigame", "minigame_flipper_select_debounce", "Minigame_OnFlipperSelect", 500, Null

    ' build a string of the form: "current_player.shot_" & minigame.ModeName & "_minigame != 1 and"
    ' where you have a single string that includes all the conditions for checking if a minigame is not active.
    ' obviously it should not end with "and"
    Dim minigame_conditions
    minigame_conditions = ""
    For Each minigame In minigames
        minigame_conditions = minigame_conditions & "current_player.shot_" & minigame.ModeName & "_minigame != 1 and "
    Next
    ' remove the trailing " and "
    If Len(minigame_conditions) > 0 Then
        minigame_conditions = Left(minigame_conditions, Len(minigame_conditions) - 5)
    End If

    With CreateGlfMode("minigame", 500)
        .StartEvents = Array("mode_base_started{machine.game_modes_enabled == 1}")
        .StopEvents = Array("mode_base_stopping", "mode_wizard_started")
        With .EventPlayer()
            .Add "logan_qualify_complete", Array("clear_selected_minigame")
            .Add "bonus_start", Array("clear_selected_minigame")
            .Add "mode_minigame_started", Array("select_minigame")
            .Add "select_minigame", Array("clear_selected_minigame", "check_choose_new_minigame")

            .Add "check_choose_new_minigame{modes.bonus.active == False and current_player.shot_logan_light == 0 and modes.jd_multiball.active == False}", Array("choose_new_minigame", "light_scoop_minigame")

            ' Logan stays lit through Jess/Dean MB (its qualify mode is stopped, not reset), so
            ' don't stack Logan MB on top of it: the scoop just ejects, and Logan is still lit
            ' for the scoop once Jess/Dean ends.
            .Add "check_minigame{current_player.shot_logan_light == 1 and modes.jd_multiball.active == False}", Array("start_ll_multiball")

            .Add "check_minigame{" & minigame_conditions & " and current_player.shot_logan_light != 1}", Array("release_scoop_hold")

            .Add "timer_minigame_select_delay_complete", Array("select_minigame")

            .Add "mode_ll_multiball_stopped", Array("minigame_select_delay")

            ' Jess/Dean MB: the scoop can't start a mode, so stop flashing the lit minigame
            ' insert and the Start Mode light, and pick a new one once it ends (B3)
            .Add "mode_jd_multiball_started", Array("clear_selected_minigame", "unlight_scoop_minigame")
            .Add "mode_jd_multiball_stopped", Array("minigame_select_delay")

            ' Each check_minigame handler also requires every earlier minigame to be unlit, so one
            ' scoop can start at most one minigame even if two inserts somehow end up lit at once.
            ' Every handler on one check_minigame sees the same shot state, so without this each lit one starts.
            Dim earlier_not_lit : earlier_not_lit = ""
            For Each minigame In minigames
                .Add "check_minigame{" & earlier_not_lit & "current_player.shot_" & minigame.ModeName & "_minigame == 1 and current_player.shot_logan_light == 0 and machine.llmb_running == 0 and modes.jd_multiball.active == False}", Array("start_" & minigame.ModeName, "stop_rampshot")
                earlier_not_lit = earlier_not_lit & "current_player.shot_" & minigame.ModeName & "_minigame != 1 and "
                .Add "mode_" & minigame.ModeName & "_stopped", Array("minigame_select_delay", "start_rampshot")
                .Add "clear_selected_minigame{current_player.shot_" & minigame.ModeName & "_minigame == 1}", Array(minigame.ModeName & "_minigame_unlit")
            Next
        End With

        With .ShowPlayer()
            With .EventName("light_scoop_minigame")
                .Key = "key_scoop_minigame"
                .Show = "flash_color_with_fade"
                .Speed = 2
                .SyncMs = 1000
                With .Tokens()
                    .Add "lights", "l59"
                    .Add "color", ModeLitColor
                    .Add "fade", 500
                End With
            End With
            With .EventName("unlight_scoop_minigame")
                .Key = "key_scoop_minigame"
                .Show = "off"
                With .Tokens()
                    .Add "lights", "l59"
                End With
            End With
        End With

        With .Timers("minigame_select_delay")
            .StartRunning = False
            .Direction = "down"
            .StartValue = 2
            .EndValue = 0
            .TickInterval = 1000
            With .ControlEvents
                .EventName = "minigame_select_delay"
                .Action = "start"
            End With
            With .ControlEvents
                .EventName = "timer_minigame_select_delay_complete"
                .Action = "reset"
            End With
        End With

        'Skip the bonus tally animations
        With .ComboSwitches("intro_skip")
            .Switch1 = "s_left_flipper"
            .Switch2 = "s_right_flipper"
            .EventsWhenBoth = Array("skip_minigame_intro")
            '.HoldTime = 200
        End With

        With .RandomEventPlayer()
            ' Logan lit owns the scoop until Logan multiball is played (or the ball ends), so
            ' don't light a minigame over it. Qualify can complete during the skill shot, a
            ' moment before mode_skillshots_stopped picks the ball's first minigame.
            With .EventName("choose_new_minigame")
                For Each minigame In minigames
                    .Add minigame.ModeName & "_minigame_lit{current_player.shot_" & minigame.ModeName & "_minigame == 0}", 1
                Next
                .ForceAll = True
                .ForceDifferent = True
            End With
        End With

        For Each minigame In minigames
            With .Shots(minigame.ModeName & "_minigame")
                .Persist = True
                .Profile = "minigame"
                With .Tokens()
                    .Add "lights", minigame.Light
                End With
                With .ControlEvents()
                    .Events = Array(minigame.ModeName & "_minigame_unlit")
                    .State = 0
                End With
                With .ControlEvents()
                    .Events = Array(minigame.ModeName & "_minigame_lit")
                    .State = 1
                End With
                With .ControlEvents()
                    .Events = Array("start_" & minigame.ModeName)
                    .State = 2
                End With
                With .ControlEvents()
                    .Events = Array("mode_" & minigame.ModeName & "_stopping")
                    .State = 3
                End With
            End With
        Next

        With .Shots("jdmb_minigame")
            .Persist = True
            .Profile = "minigame"
            With .Tokens()
                .Add "lights", "l23"
            End With
            With .ControlEvents()
                .Events = Array("mode_jd_multiball_started")
                .State = 2
            End With
            With .ControlEvents()
                .Events = Array("mode_jd_multiball_stopped")
                .State = 3
            End With
        End With

        With .Shots("llmb_minigame")
            .Profile = "minigame"
            With .Tokens()
                .Add "lights", "l22"
            End With
            With .ControlEvents()
                .Events = Array("mode_base_stopping{current_player.shot_llmb_minigame == 1}")
                .State = 0
            End With
            With .ControlEvents()
                .Events = Array("logan_qualify_complete")
                .State = 1
            End With
            With .ControlEvents()
                .Events = Array("start_ll_multiball")
                .State = 2
            End With
            With .ControlEvents()
                .Events = Array("mode_ll_multiball_stopping")
                .State = 3
            End With
        End With

        With .ShotProfiles("minigame")
            With .States("unlit")
                .Show = "off"
            End With
            With .States("lit")
                .Show = "fade_color_on_off_on"
                .Speed = 4
                With .Tokens()
                    .Add "color", PscColor("l21")
                End With
            End With
            With .States("active")
                .Show = "flicker_color_on"
                With .Tokens()
                    .Add "color", ModeLitColor
                End With
            End With
            With .States("complete")
                .Show = "flicker_color_on"
                .Speed = 4
                With .Tokens()
                    .Add "color", PscColor("l21")
                End With
            End With
        End With
    End With
End Sub