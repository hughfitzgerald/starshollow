Sub CreateStatusReportMode()
    With CreateGlfMode("status_report", 999)
        .StartEvents = Array("start_status_report")
        .StopEvents = Array("stop_status_report")

        With .EventPlayer()
            .Add "status_report_bonus_status_highlighted", Array("show_bonus_status_slide:{bonus_multiplier:current_player.bonus_x,bonus_total:" & EobBonusExpr() & "}")
            .Add "status_report_captive_ball_shots_highlighted", Array("show_captive_ball_shots_slide:{shots_remaining:3 - current_player.shot_logan_qualify}")
            .Add "status_report_sookie_status_highlighted", Array("show_sookie_status_slide:{level:current_player.sookie_level,to_advance:" & sookie.Count & " - device.counters.sookie_hit_events.value}")
            .Add "status_report_kirk_status_highlighted", Array("show_kirk_status_slide:{level:current_player.kirk_level,to_advance:" & kirk.Count & " - device.counters.kirk_hit_events.value}")
            .Add "status_report_lane_status_highlighted", Array("show_lane_status_slide:{level:current_player.lane_level,to_advance:" & lane.Count & " - device.counters.lane_hit_events.value}")
            .Add "status_report_paris_status_highlighted", Array("show_paris_status_slide:{level:current_player.paris_level,to_advance:" & paris.Count & " - device.counters.paris_hit_events.value}")
        End With

        With .Carousel()
            .SelectableItems = Array("status_report", "replay", "jd_super_jackpot", "jd_complete", "logan_totally_bashed", "bonus_status", "shoot_scoop", "loop_right_ramp", "lit_return_lanes", "complete_star_targets", "captive_ball_shots", "sookie_status", "kirk_status", "lane_status", "paris_status", "status_credits_ball", "grand_champion", "high_scores_1", "high_scores_2")
            .NextItemEvents = Array("timer_status_report_complete")
        End With

        With .Timers("status_report")
            .StartValue = 0
            .EndValue = 2
            .RestartOnComplete = True
            .StartRunning = True
        End With

        With .SlidePlayer()
            With .EventName("status_report_status_report_highlighted")
                .Slide = "status_report"
                .Action = "play"
            End With
            With .EventName("status_report_replay_highlighted")
                .Slide = "replay_attract"
                .Action = "play"
            End With
            With .EventName("status_report_jd_super_jackpot_highlighted")
                .Slide = "jess_dean_super_jackpot"
                .Action = "play"
            End With
            With .EventName("status_report_jd_complete_highlighted")
                .Slide = "jess_dean_complete"
                .Action = "play"
            End With
            With .EventName("status_report_logan_totally_bashed_highlighted")
                .Slide = "logan_totally_bashed"
                .Action = "play"
            End With
            With .EventName("show_bonus_status_slide")
                .Slide = "bonus_status"
                .Action = "play"
            End With
            With .EventName("status_report_shoot_scoop_highlighted")
                .Slide = "shoot_scoop"
                .Action = "play"
            End With
            With .EventName("status_report_loop_right_ramp_highlighted")
                .Slide = "loop_right_ramp"
                .Action = "play"
            End With
            With .EventName("status_report_lit_return_lanes_highlighted")
                .Slide = "lit_return_lanes"
                .Action = "play"
            End With
            With .EventName("status_report_complete_star_targets_highlighted")
                .Slide = "complete_star_targets"
                .Action = "play"
            End With
            With .EventName("show_captive_ball_shots_slide")
                .Slide = "captive_ball_shots"
                .Action = "play"
            End With
            With .EventName("show_sookie_status_slide")
                .Slide = "sookie_status"
                .Action = "play"
            End With
            With .EventName("show_kirk_status_slide")
                .Slide = "kirk_status"
                .Action = "play"
            End With
            With .EventName("show_lane_status_slide")
                .Slide = "lane_status"
                .Action = "play"
            End With
            With .EventName("show_paris_status_slide")
                .Slide = "paris_status"
                .Action = "play"
            End With
            With .EventName("status_report_status_credits_ball_highlighted")
                .Slide = "status_credits_ball"
                .Action = "play"
            End With
            With .EventName("status_report_grand_champion_highlighted")
                .Slide  = "grand_champion"
                .Action = "play"
            End With
            With .EventName("status_report_high_scores_1_highlighted")
                .Slide  = "high_scores_1"
                .Action = "play"
            End With
            With .EventName("status_report_high_scores_2_highlighted")
                .Slide  = "high_scores_2"
                .Action = "play"
            End With
        End With
    End With
End Sub