'*******************************************
'  ZSCL: Score Log (balance logging)
'*******************************************
' Writes every scoring event to its own tab-separated file, so a log across many
' games shows which features are out of balance. Separate from GLF's debug log
' (glf_logs\), and independent of its level.
'
' Turned on and off with the "Score Log" table option (02_ZOPT). It is off by
' default; dev and VLM builds (npm run build-dev, build-vlm) ship an ini that turns it
' on.
'
' File: score_logs\<cGameName>_<yyyy-mm-dd_hh_mm_ss>_scores.tsv, one per
' session (VPX run), next to glf_logs\. Lines are buffered and written at the
' end of each ball, at game end and when the table exits, so a crash loses at
' most the ball in play.
'
' Columns:
'   build   the build this table came from: ScoreLog_Build, below
'   time    gametime in ms
'   game    game number in this session
'   player  1-4
'   ball    ball number
'   kind    what the line records, below
'   source  the event that caused it (for score and deferred lines)
'   detail  what was awarded: the score event, bonus entry, mystery award...
'   base    points before the playfield multiplier (bonus: the hit count)
'   mult    playfield multiplier applied (1 for _flat awards)
'   points  points added to the score
'   score   the player's score after this line (blank where it isn't known)
'
' Kinds:
'   game_start  detail = wall-clock date and time; source = the .vpx file name
'               (Table1.FileName, no extension), blank on a VPX without it
'   score       an award through the score mode (modes/base/score.vbs)
'   deferred    timed-mode points held for the end-of-ball bonus (DeferModeScoring)
'   mystery     the mystery award picked; detail = its short name and text
'   mode_total  at ball end, each mode_<name>_score that isn't zero
'   bonus       each end-of-ball bonus line GLF counts; detail = the entry
'   ball_end    score at the end of the ball
'   game_end    one per player, final score
'
' How "source" is found: ScoreEvent() and friends (_scores.vbs) add a src kwarg
' holding glf_lastPinEvent. GLF evaluates an event player's kwargs when it posts
' the event, while the handlers for the event that triggered it are running, so
' that is the triggering event (s_LeftSlingShot_active, bumper_score,
' timer_mystery_delay_complete, ...). It is the name GLF dispatched, so a
' condition in the .Add key ({current_player...}) isn't part of it.

Dim ScoreLog_Enabled : ScoreLog_Enabled = False
Dim ScoreLog_Buffer : ScoreLog_Buffer = ""
Dim ScoreLog_File : ScoreLog_File = ""
Dim ScoreLog_GameNumber : ScoreLog_GameNumber = 0
Dim ScoreLog_Players : ScoreLog_Players = 0

Const ScoreLog_Folder = "score_logs"
' Stamped by the builds: dev-<commit count>-<sha>[-dirty] by build-dev.js (as in
' the zip's name), ci-<commit count>-<sha> or <tag>-<count>-<sha> by CI. "local" when played from the source.
' Keep this line exactly as it is: both builds find and replace it whole.
Const ScoreLog_Build = "local"
Dim ScoreLog_Header : ScoreLog_Header = Join(Array("build", "time", "game", "player", "ball", "kind", "source", "detail", "base", "mult", "points", "score"), vbTab)

' From Table1_OptionEvent. Turning it off writes what is buffered.
Sub ScoreLog_SetEnabled(enabled)
    If ScoreLog_Enabled And Not enabled Then ScoreLog_Flush
    ScoreLog_Enabled = enabled
End Sub

' Registers the listeners. Called from CreateScoreMode, once ScoreValues is
' complete. They are global (not mode listeners), so they stay registered.
Sub ScoreLog_Init()
    Dim x
    For Each x In ScoreValues.Items
        AddPinEventListener ScoreEventName(x, WithMultiplier), "score_log", "ScoreLog_OnScore", 1, Array(x, True)
        AddPinEventListener ScoreEventName(x, NoMultiplier), "score_log", "ScoreLog_OnScore", 1, Array(x, False)
    Next
    AddPinEventListener "score_dynamic", "score_log", "ScoreLog_OnScore", 1, Array(Empty, True)
    AddPinEventListener "score_dynamic_flat", "score_log", "ScoreLog_OnScore", 1, Array(Empty, False)
    AddPinEventListener "mode_score_deferred", "score_log", "ScoreLog_OnDeferred", 1, Null
    AddPinEventListener "timer_mystery_delay_complete", "score_log", "ScoreLog_OnMystery", 1, Null
    AddPinEventListener "bonus_entry", "score_log", "ScoreLog_OnBonus", 1, Null
    AddPinEventListener GLF_GAME_STARTED, "score_log", "ScoreLog_OnGameStarted", 1, Null
    AddPinEventListener GLF_BALL_STARTED, "score_log", "ScoreLog_OnBallStarted", 1, Null
    AddPinEventListener GLF_BALL_WILL_END, "score_log", "ScoreLog_OnBallWillEnd", 1, Null
    AddPinEventListener GLF_BALL_ENDED, "score_log", "ScoreLog_OnBallEnded", 1, Null
    AddPinEventListener "game_ended", "score_log", "ScoreLog_OnGameEnded", 1, Null
End Sub

'*********** Writing ***********

Function ScoreLog_LZ(number, places)
    ScoreLog_LZ = Right(String(places, "0") & CStr(number), places)
End Function

' Adds one line. player and ball come from the current player when Empty.
Sub ScoreLog_Write(kind, source, detail, base, mult, points, score)
    If Not ScoreLog_Enabled Then Exit Sub
    Dim player, ball
    player = "" : ball = ""
    If Not IsNull(glf_currentPlayer) And Not IsEmpty(glf_currentPlayer) Then
        player = Getglf_currentPlayerNumber() + 1
        ball = GetPlayerState(GLF_CURRENT_BALL)
    End If
    ScoreLog_WriteFor player, ball, kind, source, detail, base, mult, points, score
End Sub

Sub ScoreLog_WriteFor(player, ball, kind, source, detail, base, mult, points, score)
    If Not ScoreLog_Enabled Then Exit Sub
    ScoreLog_Buffer = ScoreLog_Buffer & ScoreLog_Build & vbTab & gametime & vbTab & ScoreLog_GameNumber & vbTab & player & vbTab & ball & vbTab & _
        kind & vbTab & source & vbTab & detail & vbTab & base & vbTab & mult & vbTab & points & vbTab & score & vbCrLf
End Sub

' Appends the buffer to this session's file, creating it (with the header) the
' first time.
Sub ScoreLog_Flush()
    If ScoreLog_Buffer = "" Then Exit Sub
    On Error Resume Next
    Dim fso, stream, isNew
    Set fso = CreateObject("Scripting.FileSystemObject")
    If Not fso.FolderExists(ScoreLog_Folder) Then fso.CreateFolder ScoreLog_Folder
    If ScoreLog_File = "" Then
        Dim t : t = Now()
        ScoreLog_File = ScoreLog_Folder & "\" & cGameName & "_" & Year(t) & "-" & ScoreLog_LZ(Month(t), 2) & "-" & ScoreLog_LZ(Day(t), 2) & _
            "_" & ScoreLog_LZ(Hour(t), 2) & "_" & ScoreLog_LZ(Minute(t), 2) & "_" & ScoreLog_LZ(Second(t), 2) & "_scores.tsv"
    End If
    isNew = Not fso.FileExists(ScoreLog_File)
    Set stream = fso.OpenTextFile(ScoreLog_File, 8, True)
    If isNew Then stream.WriteLine ScoreLog_Header
    stream.Write ScoreLog_Buffer
    stream.Close
    If Err.Number = 0 Then ScoreLog_Buffer = ""
    Err.Clear
    On Error Goto 0
End Sub

'*********** Handlers ***********
' Each returns its kwargs unchanged, so it is safe on queue and relay events too.

Function ScoreLog_Kwarg(kwargs, key)
    ScoreLog_Kwarg = ""
    If IsObject(kwargs) Then
        If kwargs.Exists(key) Then ScoreLog_Kwarg = kwargs(key)
    End If
End Function

' ownProps: Array(points or Empty for score_dynamic, applies the multiplier)
Function ScoreLog_OnScore(args)
    If IsObject(args(1)) Then Set ScoreLog_OnScore = args(1) Else ScoreLog_OnScore = args(1)
    If Not ScoreLog_Enabled Then Exit Function
    Dim props : props = args(0)
    Dim base, mult
    If IsEmpty(props(0)) Then base = ScoreLog_Kwarg(args(1), "points") Else base = props(0)
    If props(1) Then mult = GetPlayerState("scoring_multiplier") Else mult = 1
    If VarType(mult) = vbBoolean Or Not IsNumeric(mult) Then mult = 1   ' GetPlayerState gives False if unset
    Dim points : points = ""
    If IsNumeric(base) Then points = base * mult
    ' Runs after the score mode (priority 2000), so the score already includes it.
    ScoreLog_Write "score", ScoreLog_Kwarg(args(1), "src"), args(2), base, mult, points, GetPlayerState(GLF_SCORE)
End Function

Function ScoreLog_OnDeferred(args)
    If IsObject(args(1)) Then Set ScoreLog_OnDeferred = args(1) Else ScoreLog_OnDeferred = args(1)
    If Not ScoreLog_Enabled Then Exit Function
    Dim points : points = ScoreLog_Kwarg(args(1), "points")
    ScoreLog_Write "deferred", ScoreLog_Kwarg(args(1), "src"), "mode_score_deferred", points, 1, points, ""
End Function

Function ScoreLog_OnMystery(args)
    If IsObject(args(1)) Then Set ScoreLog_OnMystery = args(1) Else ScoreLog_OnMystery = args(1)
    If Not ScoreLog_Enabled Then Exit Function
    Dim i : i = GetPlayerState("mystery_award")
    Dim detail : detail = i
    If IsNumeric(i) Then
        If i >= 0 And i <= UBound(mysteryAwards) Then detail = mysteryAwards(i).Short & " (" & mysteryAwards(i).Text & ")"
    End If
    ScoreLog_Write "mystery", "", detail, "", "", "", ""
End Function

Function ScoreLog_OnBonus(args)
    If IsObject(args(1)) Then Set ScoreLog_OnBonus = args(1) Else ScoreLog_OnBonus = args(1)
    If Not ScoreLog_Enabled Then Exit Function
    ScoreLog_Write "bonus", "", ScoreLog_Kwarg(args(1), "entry"), ScoreLog_Kwarg(args(1), "hits"), "", ScoreLog_Kwarg(args(1), "score"), ""
End Function

' The .vpx file's name without its extension, which the builds name after the
' build. Only newer VPX versions have Table1.FileName: "" where it's missing.
' A renamed file says so here, while ScoreLog_Build keeps the real build.
Function ScoreLog_TableFileName()
    ScoreLog_TableFileName = ""
    On Error Resume Next
    ScoreLog_TableFileName = Table1.FileName
    Err.Clear
    On Error Goto 0
End Function

Function ScoreLog_OnGameStarted(args)
    If IsObject(args(1)) Then Set ScoreLog_OnGameStarted = args(1) Else ScoreLog_OnGameStarted = args(1)
    ScoreLog_GameNumber = ScoreLog_GameNumber + 1
    ScoreLog_Players = 0
    If Not ScoreLog_Enabled Then Exit Function
    ScoreLog_WriteFor "", "", "game_start", ScoreLog_TableFileName(), FormatDateTime(Now(), vbGeneralDate), "", "", "", ""
End Function

Function ScoreLog_OnBallStarted(args)
    If IsObject(args(1)) Then Set ScoreLog_OnBallStarted = args(1) Else ScoreLog_OnBallStarted = args(1)
    If IsNull(glf_currentPlayer) Or IsEmpty(glf_currentPlayer) Then Exit Function
    If Getglf_currentPlayerNumber() + 1 > ScoreLog_Players Then ScoreLog_Players = Getglf_currentPlayerNumber() + 1
End Function

' Mode totals: read before the bonus counts (and, for the timed modes, resets) them.
Function ScoreLog_OnBallWillEnd(args)
    If IsObject(args(1)) Then Set ScoreLog_OnBallWillEnd = args(1) Else ScoreLog_OnBallWillEnd = args(1)
    If Not ScoreLog_Enabled Then Exit Function
    Dim vars : vars = Array("mode_llmb_score", "mode_jdmb_score")
    Dim modes : modes = EobBonusTimedModes()
    Dim x, v
    For x = 0 To UBound(modes)
        ReDim Preserve vars(UBound(vars) + 1)
        vars(UBound(vars)) = modes(x)(1)
    Next
    For Each x In vars
        v = GetPlayerState(x)
        If IsNumeric(v) Then
            If v <> 0 Then ScoreLog_Write "mode_total", "", x, "", "", v, ""
        End If
    Next
End Function

Function ScoreLog_OnBallEnded(args)
    If IsObject(args(1)) Then Set ScoreLog_OnBallEnded = args(1) Else ScoreLog_OnBallEnded = args(1)
    If Not ScoreLog_Enabled Then Exit Function
    ScoreLog_Write "ball_end", "", "", "", "", "", GetPlayerState(GLF_SCORE)
    ScoreLog_Flush
End Function

' GLF has cleared the player state by now; the final scores are machine vars.
Function ScoreLog_OnGameEnded(args)
    If IsObject(args(1)) Then Set ScoreLog_OnGameEnded = args(1) Else ScoreLog_OnGameEnded = args(1)
    If Not ScoreLog_Enabled Then Exit Function
    Dim p
    For p = 1 To ScoreLog_Players
        ScoreLog_WriteFor p, "", "game_end", "", "", "", "", "", glf_machine_vars("player" & p & "_score").GetValue()
    Next
    ScoreLog_Flush
End Function
