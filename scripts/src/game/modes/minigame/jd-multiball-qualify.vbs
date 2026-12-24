
' Multiball Mode
'
' To start the multiball:
'  - TODO: write this...
'
' TODO: Add state machine to handle locks, activating kickers, etc.


Sub CreateJDMultiballQualifyMode()
    Dim x

    With CreateGlfMode("jd_multiball_qualify", 200)
        
        'Define the events that start and stop this mode
        .StartEvents = Array("mode_skillshots_stopped{machine.game_modes_enabled == 1}", "mode_jd_multiball_stopped", "mode_ll_multiball_stopped", "mode_dance_marathon_stopped", "mode_town_meeting_stopped", "mode_dinner_stopped", "mode_fd_punch_stopped", "mode_kims_antiques_stopped", "mode_lbtb_stopped")
        .StopEvents = Array("mode_base_stopping", "mode_jd_multiball_started", "mode_ll_multiball_started", "mode_dance_marathon_started", "mode_town_meeting_started", "mode_dinner_started", "mode_fd_punch_started", "mode_kims_antiques_started", "mode_lbtb_started")


        'The event player will respond to events during this mode
        With .EventPlayer()
            .Add "mode_jd_multiball_qualify_started{current_player.is_lock_qualified == 0}", Array("lock_unlit")
            .Add "mode_jd_multiball_qualify_started{current_player.is_lock_qualified == 1}", Array("lock_lit")
            .Add "lock_qualified", Array("lock_lit")
            
            .Add "start_jd_multiball", Array("lock_unqualified", "close_ramp_diverter")
            .Add "lock_unqualified", Array("lock_unlit")
            .Add "mode_jd_multiball_qualify_stopping", Array("lock_unlit", "close_ramp_diverter")

            .Add "lock_lit", Array("open_ramp_diverter")
            .Add "lock_unlit", Array("close_ramp_diverter")

            .Add "s_lock3_trigger_active{current_player.multiball_lock_locked_balls == 2}", Array("start_jd_multiball")

            .Add "multiball_lock_multiball_lock_locked_ball", Array(ScoreEvent(BallLockScore, WithMultiplier))

            ' Not "ball_locked": basement posts that from the lock devices and counts it into
            ' num_balls_locked, so posting it here too counted every locked ball twice.
            .Add "multiball_lock_multiball_lock_locked_ball{kwargs.total_balls_locked == 1}", Array("ball_1_locked", "jd_ball_locked")
            .Add "multiball_lock_multiball_lock_locked_ball{kwargs.total_balls_locked == 2}", Array("ball_2_locked", "jd_ball_locked")
        End With

        With .MultiballLocks("multiball_lock")
            .LockDevices = Array("lock1", "lock2")   ' Ball device that acts as the lock
            .LockedBallCountingStrategy = "virtual_only"
            .BallsToLock = 2
            .BallsToReplace = 2
            .EnableEvents = Array("lock_lit")
            .DisableEvents = Array("lock_unlit")
            ' Starting the multiball uses up the player's locked balls, so the next one has
            ' to be earned again. This has to be start_jd_multiball: the lock is already
            ' disabled by the time multiball_jdmb_started is posted, and a disabled lock
            ' does not listen for its reset events.
            .ResetEvents = Array("start_jd_multiball")
        End With

        With .WidgetPlayer()
            With .EventName("ball_1_locked")
                .Widget = "ball_1_locked"
                .Action = "play"
                .Expire = 1.3
            End With
            With .EventName("ball_2_locked")
                .Widget = "ball_2_locked"
                .Action = "play"
                .Expire = 1.3
            End With
        End With

        With .RandomEventPlayer()
            With .EventName("jd_ball_locked")
                .Add "ball_locked_callout1", 1
                .Add "ball_locked_callout2", 1
                .Add "ball_locked_callout3", 1
                .ForceAll = True
                .ForceDifferent = True
            End With
        End With

        With .SoundPlayer()
            With .EventName("ball_locked_callout1")
                .Key = "key_voc_jess_notgonnafightyadean"
                .Sound = "voc_jess_notgonnafightyadean"
            End With
            With .EventName("ball_locked_callout2")
                .Key = "key_voc_dean_imnotfightingyou"
                .Sound = "voc_dean_imnotfightingyou"
            End With
            With .EventName("ball_locked_callout3")
                .Key = "key_voc_lane_jessanddean"
                .Sound = "voc_lane_jessanddean"
            End With
        End With


        'SHOTS

        With .Shots("ramp_lock_light")
            .Profile = "lock"   'defined below
            With .ControlEvents()
                .Events = Array("lock_lit")
                .State = 1
            End With
            .RestartEvents = Array("lock_unlit")
        End With

        'Define shot profile with two states (0 = unlit, 1 = ready)
        With .ShotProfiles("lock")
            With .States("unlit")
                .Key = "key_lock_unlit"
                .Show = "off"
                With .Tokens()
                    .Add "lights", "l54"
                End With
            End With
            With .States("ready")
                .Key = "key_lock_ready"
                .Show = "flash_color_with_fade"    'defined in CreateGeneralShows()
                .Speed = 5
                With .Tokens()
                    .Add "fade", 200
                    .Add "color", PscColor("l54")
                    .Add "lights", "l54"
                End With
            End With
        End With

    End With
End Sub