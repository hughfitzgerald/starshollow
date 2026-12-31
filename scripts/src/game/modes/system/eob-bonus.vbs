' Bonus Mode.
'
' GLF's built-in bonus mode (EnableGlfBonus) does the counting: it starts on
' ball_ending, holds the end of the ball, walks through the counted lines below,
' adds the total to the score and posts bonus_entry for every line it counts.
' This file gives it the lines and adds the table's presentation.
'
' The tally has two parts, shown in this order:
'
' 1. Counted lines - GLF bonus entries. Each is worth score x count:
'     Array(name, count, score, title, shown)
'   name   bonus entry name - GLF posts bonus_entry with kwargs.entry set to it
'   count  player variable with the number of hits; the line is skipped when it is 0
'   score  value of one hit - a number, or a GLF expression
'   title  VBScript expression for the slide's text - wrap fixed text in KwargText
'   shown  VBScript expression for what the slide shows as the score
'   With DeferModeScoring (_scores.vbs) these include the timed-mode totals: each
'   timed mode records its points in mode_<name>_score and they're paid here, at
'   score 1 x the total, Indiana Jones style. A tilt skips the bonus, so the mode
'   points are lost.
'
' 2. Recap lines - shown only, not counted: what each multiball scored this ball
'    (already in the score; multiballs always score live), then the bonus total.
'    Without DeferModeScoring the timed modes are recapped here too, not counted.
'     Array(name, count, title, score)
'   score  "" for current_player.<count>
'
' Timing: GLF moves from one counted line to the next every DisplayDelayMs, set to
' the length of the sweep light show. On the total it hands over to the recap lines,
' where each line's light show starts the next one when it completes, and the last
' one posts bonus_finished, which ends the bonus.
'
' Both flippers skip: the counted lines are hurried through, the recap is dropped.
'
' Bonus X: the player variable is bonus_x, and it multiplies the switch line only.
' It is not called bonus_multiplier because GLF's bonus mode (like MPF's) multiplies
' the whole bonus by a variable of that name.

' The timed modes, in recap order: Array(name, mode score variable, title)
Function EobBonusTimedModes()
    EobBonusTimedModes = Array( _
        Array("dm",             "mode_dance_marathon_score", KwargText("DANCE MARATHON")), _
        Array("tm",             "mode_town_meeting_score",   KwargText("TOWN MEETING")), _
        Array("lbtb",           "mode_lbtb_score",           KwargText("LUKE BREAKS THE BELLS")), _
        Array("kims_antiques",  "mode_kims_antiques_score",  KwargText("KIM'S ANTIQUES")), _
        Array("dinner",         "mode_dinner_score",         KwargText("FRIDAY NIGHT DINNER")), _
        Array("fd_punch",       "mode_fd_punch_score",       KwargText("FOUNDER'S DAY PUNCH")) _
    )
End Function

Function EobBonusCountedLines()
    Dim lines : lines = Array( _
        Array("switches",     "total_switches_hit", "current_player.bonus_x * " & BonusMultiplierFactor, """BONUS "" & current_player.bonus_x & ""x""", "current_player.bonus_x * BonusMultiplierFactor * current_player.total_switches_hit"), _
        Array("coffee",       "bumper_count",       BonusBumperFactor,       KwargText("COFFEE COFFEE COFFEE"), "current_player.bumper_count & "" CUPS x "" & BonusBumperFactor"), _
        Array("diners",       "diner_count",        BonusDinerFactor,        KwargText("LUKE'S DINER"),         "current_player.diner_count & "" MEALS x "" & BonusDinerFactor"), _
        Array("grandparents", "grandparents_count", BonusGrandparentsFactor, KwargText("GRANDPARENTS"),         "current_player.grandparents_count & "" VISITS x "" & BonusGrandparentsFactor"), _
        Array("talking",      "spinner_count",      BonusSpinnerFactor,      KwargText("FAST TALKING"),         "current_player.spinner_count & "" QUIPS x "" & BonusSpinnerFactor"), _
        Array("held",         "bonus_held_total", "current_player.bonus_x * " & BonusMultiplierFactor, KwargText("BONUS HELD"), "current_player.bonus_x * BonusMultiplierFactor * current_player.bonus_held_total") _
    )
    If DeferModeScoring Then
        Dim modes : modes = EobBonusTimedModes()
        Dim base : base = UBound(lines)
        Dim x
        ReDim Preserve lines(base + UBound(modes) + 1)
        For x = 0 To UBound(modes)
            lines(base + 1 + x) = Array(modes(x)(0), modes(x)(1), 1, modes(x)(2), "current_player." & modes(x)(1))
        Next
    End If
    EobBonusCountedLines = lines
End Function

' GLF expression for what the bonus would pay if the ball ended now: score x count
' for every counted line. Only builds text at config time; GLF/MPF evaluates it.
Function EobBonusExpr()
    Dim row, expr : expr = ""
    For Each row In EobBonusCountedLines()
        If expr <> "" Then expr = expr & " + "
        expr = expr & row(2) & " * current_player." & row(1)
    Next
    EobBonusExpr = expr
End Function

Function EobBonusRecapLines()
    Dim lines(), x, n
    Dim modes : modes = EobBonusTimedModes()
    ReDim lines(2 + UBound(modes) + 1)
    lines(0) = Array("llmb", "mode_llmb_score", KwargText("LOCK-AWAY LOGAN"), "")
    lines(1) = Array("jdmb", "mode_jdmb_score", KwargText("JESS & DEAN: TO THE DEATH"), "")
    n = 2
    If Not DeferModeScoring Then
        For x = 0 To UBound(modes)
            lines(n) = Array(modes(x)(0), modes(x)(1), modes(x)(2), "")
            n = n + 1
        Next
    End If
    lines(n) = Array("total", "bonus_total", KwargText("TOTAL BONUS"), "")
    ReDim Preserve lines(n)
    EobBonusRecapLines = lines
End Function

Sub CreateBonusMode
    Dim x, row, score
    Dim countedLines : countedLines = EobBonusCountedLines()
    Dim bonusLines : bonusLines = EobBonusRecapLines()
    Dim bonusShows : bonusShows = UBound(bonusLines) + 1
    Dim bonus : Set bonus = EnableGlfBonus()

    With bonus
        .DisplayDelayMs = 1300                  'one psc_eob_sweep
        .HurryUpDelayMs = 150
        .HurryUpEvent = "skip_bonus_tally"
        .EndBonusEvent = "bonus_finished"       'posted by the last recap line, below
        For x = 0 To UBound(countedLines)
            row = countedLines(x)
            With .Entries(row(0))
                .Score = row(2)
                .PlayerScoreEntry = row(1)
            End With
        Next
    End With

    ' bonus_start is posted when the count really begins. The mode itself also starts,
    ' and stops at once, on a tilted ball - so nothing here hangs off mode_bonus_started.
    With bonus.Mode
        With .EventPlayer()
            .Add "bonus_start", Array("gi_lights_off", "show_bonus_text")

            'Counted lines: GLF sets the pace and posts bonus_entry for each one
            For x = 0 To UBound(countedLines)
                row = countedLines(x)
                .Add "bonus_entry{kwargs.entry == """ & row(0) & """}", Array("bonus_count" & (x + 1) & "_show", "do_sfx_bonus", "show_bonus_slide:{text:" & row(3) & ",score:" & row(4) & "}")
            Next

            'GLF's last bonus_entry is the total: the bonus is in the score now (the
            'VariablePlayer below keeps it for the TOTAL BONUS line). Start the recap,
            'or end the bonus if it was skipped.
            .Add "bonus_entry{kwargs.entry == ""total"" && current_player.bonus_skip == 0}", Array("play_bonus_show1")
            .Add "bonus_entry{kwargs.entry == ""total"" && current_player.bonus_skip == 1}", Array("bonus_finished")

            'Recap lines. Show each in turn,
            'skipping those with nothing to show. Each one plays the eob_bonus slide
            'with its text and score as kwargs, and the light show it starts moves on
            'to the next line when it completes.
            For x = 1 To bonusShows
                row = bonusLines(x - 1)
                score = row(3)
                If score = "" Then score = "current_player." & row(1)
                .Add "play_bonus_show" & x & "{current_player." & row(1) & " > 0 && current_player.bonus_skip == 0}", Array("bonus_light" & x & "_show", "do_sfx_bonus", "show_bonus_" & row(0))
                .Add "play_bonus_show" & x & "{current_player." & row(1) & " == 0 && current_player.bonus_skip == 0}", Array("play_bonus_show" & (x + 1))
                .Add "show_bonus_" & row(0), Array("show_bonus_slide:{text:" & row(2) & ",score:" & score & "}")
            Next
            .Add "play_bonus_show" & (bonusShows + 1), Array("bonus_finished")
            'A skip during the recap ends the bonus. During the count it only hurries
            'GLF along - ending before the total would lose the bonus - and the
            'total ends it when it arrives (above).
            .Add "timer_bonus_skip_complete{current_player.bonus_counted == 1}", Array("bonus_finished")

            .Add "do_sfx_bonus", Array("stop_sfx_eob_bonus") 'first stop the sfx if it is already playing
            .Add "stop_sfx_eob_bonus", Array("play_sfx_eob_bonus") 'then play the sfx
        End With

        With .SoundPlayer()
            With .EventName("play_sfx_eob_bonus")
                .Key = "key_sfx_eob_bonus"
                .Sound = "sfx_eob_bonus"
            End With
            With .EventName("stop_sfx_eob_bonus")
                .Key = "key_sfx_eob_bonus"
                .Sound = "sfx_eob_bonus"
                .Action = "stop"
            End With
            With .EventName("show_bonus_total")
                .Key = "key_show_bonus_total"
                .Sound = "voc_isthatgood"
            End With
            With .EventName("bonus_start")
                .Key = "key_mus_shoo"
                .Sound = "mus_shoo"
            End With
            With .EventName("mode_bonus_stopped")
                .Key = "key_mus_shoo"
                .Sound = "mus_shoo"
                .Action = "stop"
            End With
        End With

        'Skip the bonus tally animations
        With .ComboSwitches("bonus_skip")
            .Switch1 = "s_left_flipper"
            .Switch2 = "s_right_flipper"
            .EventsWhenBoth = Array("skip_bonus_tally")
            '.HoldTime = 200
        End With
        
        With .Timers("bonus_skip")
            .TickInterval = 1200
            .StartValue = 0
            .EndValue = 1
            With .ControlEvents()
                .EventName = "skip_bonus_tally"
                .Action = "restart"
            End With
        End With

        With .ShowPlayer()
            For x = 1 To UBound(countedLines) + 1
                With .EventName("bonus_count"&x&"_show")
                    .Key = "key_bonus_count"&x&"_show"
                    .Show = "psc_eob_sweep"
                    .Loops = 0
                    .Priority = 2000
                    With .Tokens()
                        .Add "lights", "GI"
                        .Add "color", GIColorAttract
                    End With
                End With
            Next
            For x = 1 To bonusShows - 1
                With .EventName("bonus_light"&x&"_show")
                    .Key = "key_bonus_light"&x&"_show"
                    .Show = "psc_eob_sweep"
                    .Loops = 0
                    .Priority = 2000
                    'When the show ends, move to the next one
                    .EventsWhenCompleted = Array("play_bonus_show"&(x+1))
                    With .Tokens()
                        .Add "lights", "GI"
                        .Add "color", GIColorAttract
                    End With
                End With
            Next
            With .EventName("bonus_light"&bonusShows&"_show")
                .Key = "key_bonus_light"&bonusShows&"_show"
                .Show = "psc_eob_sweep_up_and_down"
                .Loops = 0
                .Priority = 2000
                .EventsWhenCompleted = Array("play_bonus_show"&(bonusShows+1))
                With .Tokens()
                    .Add "lights", "GI"
                    .Add "color", GIColorAttract
                End With
            End With
        End With

        With .VariablePlayer()
            With .EventName("bonus_start")
				With .Variable("bonus_skip")
                    .Action = "set"
					.Int = 0
				End With
				With .Variable("bonus_counted")
                    .Action = "set"
					.Int = 0
				End With
            End With
            With .EventName("bonus_entry{kwargs.entry == ""total""}")
				With .Variable("bonus_total")
                    .Action = "set"
					.Int = "kwargs.score"
				End With
				With .Variable("bonus_counted")
                    .Action = "set"
					.Int = 1
				End With
            End With
            With .EventName("skip_bonus_tally")
                'Skip the bonus tally
				With .Variable("bonus_skip")
                    .Action = "set"
					.Int = 1
				End With
            End With
            With .EventName("mode_bonus_stopping{current_player.sookie_bonus_held == 0}")
                With .Variable("bonus_held_total")
                    .Action = "set"
                    .Int = 0
                End With
            End With
            With .EventName("mode_bonus_stopping{current_player.sookie_bonus_held == 1}")
                With .Variable("bonus_held_total")
                    .Action = "set"
                    .Int = "current_player.total_switches_hit"
                End With
                With .Variable("sookie_bonus_held")
                    .Action = "set"
                    .Int = 0
                End With
            End With
        End With

        With .SlidePlayer()
            With .EventName("show_bonus_text")
                .Slide = "bonus_text"
                .Action = "play"
            End With
            With .EventName("show_bonus_slide")
                .Slide = "eob_bonus"
                .Action = "play"
            End With
        End With
    End With
End Sub