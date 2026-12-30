Class Character
    Public Name
    Public Lights
    Public Color
    Public HitEvent
    Public Count
    Public Callouts
End Class

Function NewCharacter(name, lights, color, hitEvent, count, callouts)
    Dim c
    Set c = New Character
    c.Name = name
    c.Lights = lights
    c.Color = color
    c.HitEvent = hitEvent
    c.Count = count
    c.Callouts = callouts
    Set NewCharacter = c
End Function

Dim sookie, kirk, lane, paris
Set sookie = NewCharacter("sookie", Array("Light001", "Light002", "Light003"), SookieColor(), "any_spinner_hit", 50, Array("voc_sookie1", "voc_sookie2", "voc_sookie3", "voc_sookie4"))
Set kirk = NewCharacter("kirk", Array("Light004", "Light005", "Light006"), KirkColor(), "any_bumper_hit", 10, Array("voc_kirk_15000jobs", "voc_kirk_animal", "voc_kirk_crazy", "voc_kirk_dadsuit", "voc_kirk_makinglove", "voc_kirk_naked", "voc_kirk_pants", "voc_kirk_townsashmaker"))
Set lane = NewCharacter("lane", Array("Light007", "Light008", "Light009"), LaneColor(), "any_sling_hit", 10, Array("voc_lane_damnation", "voc_lane_musicstore", "voc_lane_stereos", "voc_lane_thelord", "voc_lane_writingasong"))
Set paris = NewCharacter("paris", Array("Light010", "Light011", "Light012"), ParisColor(), "any_ramp_hit", 5, Array("voc_paris_marx", "voc_paris_monkey", "voc_paris_nothing", "voc_paris_patient"))

Dim characters
characters = Array(sookie, kirk, lane, paris)

' Character rewards (T38). Completing a character readies its reward; Luke's arrow l60
' flashes in that character's colour and the next Luke's shot (s_DropTargetKicker)
' collects it. With several ready, they're collected one per shot in the order of
' the characters array, and l60 shows the next one's colour.
'   kirk   - super bumpers for the rest of the game (kirk_super_bumpers)
'   paris  - ParisPlayfieldX playfield for the rest of the ball (paris_2x_active)
'   sookie, lane - no reward defined yet (T4): <name>_reward_collected is the hook
' The ready flags are player variables, so an uncollected reward carries over to
' the next ball.
Const LukesRewardLight = "l60"

' A GLF condition that is true when the reward for characters(index) is the next
' one to collect: it's ready and no earlier character's is.
Function CharacterRewardIsNext(index)
    Dim i, cond
    cond = "current_player." & characters(index).Name & "_reward_ready == 1"
    For i = 0 To index - 1
        cond = cond & " and current_player." & characters(i).Name & "_reward_ready == 0"
    Next
    CharacterRewardIsNext = cond
End Function

Function NoCharacterRewardReady()
    Dim i, cond
    cond = ""
    For i = 0 To UBound(characters)
        If i > 0 Then cond = cond & " and "
        cond = cond & "current_player." & characters(i).Name & "_reward_ready == 0"
    Next
    NoCharacterRewardReady = cond
End Function

Sub CreateCharactersMode()
    Dim x, y
    With CreateGlfMode("characters", 230)
        .StartEvents = Array("mode_base_started")
        .StopEvents = Array("mode_base_stopped", "mode_wizard_started")
        With .EventPlayer()
            For x = 0 To UBound(characters)
                For y = 0 To UBound(characters(x).Lights)
                    .Add characters(x).Name & "_" & (y+1) & "_lit", Array(characters(x).Name & "_lit:{light:" & (y+1) & "}")
                Next
                .Add characters(x).Name & "_lit{kwargs.light == 1}", Array(ScoreEvent(CharacterLevel1Score, NoMultiplier), "jackpot_sweep")
                .Add characters(x).Name & "_lit{kwargs.light == 2}", Array(ScoreEvent(CharacterLevel2Score, NoMultiplier), "jackpot_sweep")
                .Add characters(x).Name & "_lit{kwargs.light == 3}", Array(characters(x).Name & "_complete", ScoreEvent(CharacterLevel3Score, NoMultiplier), "jackpot_sweep")

                ' Rewards: complete -> ready (variable player below) -> collect at Luke's
                .Add characters(x).Name & "_complete", Array("character_reward_update")
                .Add "s_DropTargetKicker_active{" & CharacterRewardIsNext(x) & "}", Array(characters(x).Name & "_reward_collected")
                .Add characters(x).Name & "_reward_collected", Array("character_reward_update", "character_reward_collected", "jackpot_sweep")
            Next
            .Add "mode_characters_started", Array("character_reward_update")
            ' Add a cool sound effect when you earn each one
            ' ALONG WITH a funny callout for each one
            ' When you actually COMPLETE one, do a quick fun lightshow, too
            ' AND I still like the idea of a 3d mesh for each character: spoon in bowl for Sookie, snare drum (or kick drum) for lane, something for Paris, "Kirk's" sign for Kirk
        End With
        With .VariablePlayer()
            For x = 0 To UBound(characters)
                ' <name>_level: how many of the character's lights are lit (status-report.vbs)
                For y = 0 To UBound(characters(x).Lights)
                    With .EventName(characters(x).Name & "_" & (y+1) & "_lit")
                        With .Variable(characters(x).Name & "_level")
                            .Action = "set"
                            .Int = y + 1
                        End With
                    End With
                Next
                With .EventName(characters(x).Name & "_complete")
                    With .Variable(characters(x).Name & "_reward_ready")
                        .Action = "set"
                        .Int = 1
                    End With
                End With
                With .EventName(characters(x).Name & "_reward_collected")
                    With .Variable(characters(x).Name & "_reward_ready")
                        .Action = "set"
                        .Int = 0
                    End With
                    Select Case characters(x).Name
                        Case "sookie"
                            ' Bonus held for the next ball
                            With .Variable("sookie_bonus_held")
                                .Action = "set"
                                .Int = 1
                            End With
                        Case "kirk"
                            ' Super bumpers for the rest of the game (base.vbs, ll-multiball.vbs)
                            With .Variable("kirk_super_bumpers")
                                .Action = "set"
                                .Int = 1
                            End With
                        Case "lane"
                            ' Extra mode time for the rest of the game
                            With .Variable("lane_extra_mode_time")
                                .Action = "set"
                                .Int = 10
                            End With
                        Case "paris"
                            ' 2X playfield for the rest of the ball. Kim's Antiques sets its own
                            ' multiplier while it runs and puts Paris's back when it stops.
                            With .Variable("paris_2x_active")
                                .Action = "set"
                                .Int = 1
                            End With
                        ' Sookie and Lane: no reward yet (T4)
                    End Select
                End With
            Next

            With .EventName("paris_reward_collected{modes.kims_antiques.active == False}")
                With .Variable("scoring_multiplier")
                    .Action = "set"
                    .Int = ParisPlayfieldX
                End With
            End With

            ' Paris's 2X lasts the ball; base sets scoring_multiplier back to 1 at ball start
            With .EventName("mode_characters_started")
                With .Variable("paris_2x_active")
                    .Action = "set"
                    .Int = 0
                End With
            End With
        End With
        With .SlidePlayer()
            For x = 0 To UBound(characters)
                With .EventName(characters(x).Name & "_lit{kwargs.light == " & UBound(characters(x).Lights) + 1 & "}")
                    .Slide = characters(x).Name & "_complete"
                    .Action = "play"
                    .Priority = 2
                End With
                With .EventName(characters(x).Name & "_lit{kwargs.light < " & UBound(characters(x).Lights) + 1 & "}")
                    .Slide = characters(x).Name & "_advance"
                    .Action = "play"
                    .Priority = 1
                End With
                With .EventName(characters(x).Name & "_hit")
                    .Slide = characters(x).Name
                    .Action = "play"
                    .Priority = 0
                End With
                With .EventName(characters(x).Name & "_reward_collected")
                    .Slide = characters(x).Name & "_reward"
                    .Action = "play"
                    .Priority = 3
                End With
            Next
        End With
        With .RandomEventPlayer()
            For x = 0 To UBound(characters)
                With .EventName(characters(x).Name & "_lit")
                    For y = 0 To UBound(characters(x).Callouts)
                        .Add characters(x).Name & "_callout_" & (y+1), 1
                    Next
                End With
            Next
        End With
        With .SoundPlayer()
            For x = 0 To UBound(characters)
                For y = 0 To UBound(characters(x).Callouts)
                    With .EventName(characters(x).Name & "_callout_" & (y+1))
                        .Key = "key_" & characters(x).Name & "_callout_" & (y+1)
                        .Sound = characters(x).Callouts(y)
                    End With
                Next
            Next
        End With
        ' Luke's arrow while a reward is ready: one state per character, in that
        ' character's colour. No switch: character_reward_update sets the state from
        ' the ready flags, and the event player above does the collecting.
        With .ShotProfiles("character_reward")
            With .States("unlit")
                .Show = "off"
                .Key = "key_character_reward_unlit"
            End With
            For x = 0 To UBound(characters)
                With .States(characters(x).Name)
                    .Show = "flash_color_with_fade"   'defined in CreateGeneralShows()
                    .Key = "key_character_reward_" & characters(x).Name
                    .Speed = 2
                    .SyncMs = 1000
                    With .Tokens()
                        .Add "color", characters(x).Color
                        .Add "fade", 500
                    End With
                End With
            Next
        End With
        With .Shots("lukes_character_reward")
            .Profile = "character_reward"
            With .Tokens()
                .Add "lights", LukesRewardLight
            End With
            With .ControlEvents()
                .Events = Array("character_reward_update{" & NoCharacterRewardReady() & "}")
                .State = 0
            End With
            For x = 0 To UBound(characters)
                With .ControlEvents()
                    .Events = Array("character_reward_update{" & CharacterRewardIsNext(x) & "}")
                    .State = x + 1
                End With
            Next
        End With
        With .ShowPlayer()
            For x = 0 To UBound(characters)
                With .EventName("character_reward_update{current_player." & characters(x).Name & "_reward_ready == 1}")
                    .Key = "key_show_" & characters(x).Name & "_reward_ready"
                    .Show = "flash_color_with_fade_triple"
                    .Speed = 2
                    .SyncMs = 1000
                    .Priority = 100
                    With .Tokens()
                        .Add "color", characters(x).Color
                        .Add "fade", 500
                        .Add "lights", characters(x).Lights(0)
                        .Add "lights2", characters(x).Lights(1)
                        .Add "lights3", characters(x).Lights(2)
                    End With
                End With
                With .EventName(characters(x).Name & "_reward_collected")
                    .Key = "key_show_" & characters(x).Name & "_reward_ready"
                    .Show = "flash_color_with_fade_triple"
                    .Action = "stop"
                End With
            Next
        End With

        For x = 0 To UBound(characters)
            For y = 0 To UBound(characters(x).Lights)
                With .Shots(characters(x).Name & "_" & (y+1))
                    .Profile = "flicker_on"
                    .Persist = True
                    With .Tokens()
                        .Add "lights", characters(x).Lights(y)
                        .Add "color", characters(x).Color
                    End With
                    With .ControlEvents()
                        .Events = Array(characters(x).Name & "_lit{kwargs.light == " & (y+1) & "}")
                        .State = 1
                    End With
                End With
            Next
            With .Counters(characters(x).Name & "_hit_events")
                .CountEvents = Array(characters(x).HitEvent)
                .CountCompleteValue = characters(x).Count
                .EventsWhenHit = Array(characters(x).Name & "_hit")
                .EventsWhenComplete = Array(characters(x).Name & "_counter_complete")
                .RestartEvents = Array(characters(x).Name & "_lit{kwargs.light < " & (UBound(characters(x).Lights) + 1) & "}")
                .DisableOnComplete = True
                .PersistState = True
            End With
            With .StateMachines(characters(x).Name + "_state")
                .StartingState = "light_0"
                .PersistState = True
                For y = 0 To UBound(characters(x).Lights) + 1
                    With .States("light_" & y)
                        .Label = "Light " & y
                        .EventsWhenStarted = Array(characters(x).Name & "_" & y & "_lit")
                    End With
                    If y < UBound(characters(x).Lights) + 1 Then
                        With .Transitions()
                            .Source = Array("light_" & y)
                            .Target = "light_" & (y+1)
                            .Events = Array(characters(x).Name & "_counter_complete")
                        End With
                    End If
                Next
            End With
        Next
    End With
End Sub