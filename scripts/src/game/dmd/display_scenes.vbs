'*******************************************
'  DMD scenes - the ones that are real code
'*******************************************
'
' Everything the DMD can show is listed in display_config.vbs. Most
' entries are a GIF or a line of text and need nothing more than that
' one line. The ones below are not: they build a stage full of labels
' and then push live data into it every frame, so they name a Builder
' and a Ticker from the config and the actual code lives here.
'
' A Builder runs once, from Flex_Init, and hands its scene back through
' the entry:
'
'     Sub DmdBuild_Thing(entry)
'         Dim g : Set g = FlexDMD.NewGroup("Thing")
'         ' ...
'         entry.SetScene g
'     End Sub
'
' A Ticker runs on every DMD frame (17ms) while its scene is on the DMD,
' from inside FlexDMD's render lock - DMDTimer_Timer takes the lock,
' calls FlexDmd_Tick, and releases it. So a ticker must not lock the
' render thread itself, must not play or remove a slide (that would take
' the lock again), and must not do anything slow.
'
' Both take a single argument - the GlfDmdEntry they belong to, matching
' the GetRef(name)(args) callback convention GLF uses everywhere. Every
' ticker reaches its actors through entry.Scene(), never FlexDMD.Stage:
' during a transition two scenes are on the stage at once, and a Stage
' lookup can find the other one's label of the same name.
'
' A ticker can read the kwargs of the event that played its slide off
' that entry, just as a .Text token does:
'
'     value = FlexDmd_Kwarg(entry.Kwargs(), "value", 0)
'
' entry.Kwargs() is Null - and FlexDmd_Kwarg returns the fallback - when
' the entry was played from a show step or the widget player, or is only
' up as some other entry's .Over backdrop. A builder never has any: it
' runs before the first event.
'
' Leave the scene group's own position alone once it is built (move the
' actors inside it instead). A transition carries the group in a parent
' of its own and puts it back where it was, so a builder may place it -
' Mystery sits at 0,2 - but a ticker moving the group itself would fight
' the transition.
'
' FULL-SCREEN SCENES AND LAYERS
'
' A scene with no .Over replaces what is on the DMD. A scene WITH an
' .Over is a layer: its group is added on top of the scene named there
' and removed again when it leaves the stack, so the backdrop keeps
' ticking underneath. The mechanism is in ZFBC - see the LAYERS note at
' the top of 28_ZFBC_FlexDMD_Bcp_Controller.vbs.


Sub DmdTick_Static(entry)
End Sub

'*******************************************
'  score - the scoreboard
'*******************************************
' Four player scores down the left, a scrolling title and the current
' player's score in a clipped panel on the right, ball number along the
' bottom. This is also the only scene that draws DMDBigText, which is
' what makes widgets an overlay on the scoreboard and nothing else.

Sub DmdBuild_Score(entry)
    Dim scene
    Set scene = FlexDMD.NewGroup("Score")
    scene.SetSize 128, 32

    Dim frame
    Set frame = FlexDMD.NewFrame("Border")
    frame.SetBounds 0, 0, 128, 32
    frame.Thickness = 1
    frame.BorderColor = RGB(152, 152, 152)
    scene.AddActor frame

    Dim scoreDisplay
    Set scoreDisplay = FlexDMD.NewGroup("ScoreDisplay")
    scoreDisplay.SetBounds 1, 1, 127, 23
    scene.AddActor scoreDisplay

    Dim activeLeftScore
    Set activeLeftScore = FlexDMD.NewGroup("ActiveLeftScore")
    activeLeftScore.SetBounds 1, 1, 76, 23
    scene.AddActor activeLeftScore

    Dim inactiveLeftScore
    Set inactiveLeftScore = FlexDMD.NewGroup("InactiveLeftScore")
    inactiveLeftScore.SetBounds 1, 1, 54, 23
    scene.AddActor inactiveLeftScore

    Dim p1Score
    Set p1Score = FlexDMD.NewLabel("P1", mediumFont, "")
    p1Score.AutoPack = False
    p1Score.FillParent = True
    p1Score.Alignment = FlexDMD_Align_TopRight
    inactiveLeftScore.AddActor p1Score

    Dim p2Score
    Set p2Score = FlexDMD.NewLabel("P2", mediumFont, "")
    p2Score.AutoPack = False
    p2Score.FillParent = True
    p2Score.Alignment = FlexDMD_Align_TopRight
    scoreDisplay.AddActor p2Score

    Dim p3Score
    Set p3Score = FlexDMD.NewLabel("P3", mediumFont, "")
    p3Score.AutoPack = False
    p3Score.FillParent = True
    p3Score.Alignment = FlexDMD_Align_BottomRight
    inactiveLeftScore.AddActor p3Score

    Dim p4Score
    Set p4Score = FlexDMD.NewLabel("P4", mediumFont, "")
    p4Score.AutoPack = False
    p4Score.FillParent = True
    p4Score.Alignment = FlexDMD_Align_BottomRight
    scoreDisplay.AddActor p4Score

    Dim ball
    Set ball = FlexDMD.NewLabel("BallCredits", smallFont, "")
    ball.SetAlignedPosition 64, 29, 4
    scene.AddActor ball

    entry.SetScene scene
End Sub

Sub DmdTick_Score(entry)
  Dim scene, scoreDisplay, activeLeftScore, inactiveLeftScore, scoreLabel, scoreValue
  Set scene = entry.Scene()
  Set scoreDisplay = scene.GetGroup("ScoreDisplay")
  Set activeLeftScore = scene.GetGroup("ActiveLeftScore")
  Set inactiveLeftScore = scene.GetGroup("InactiveLeftScore")

  ' No players means no game is running: we're in attract, so show the
  ' last game's scores (from machine vars) and skip the ball number.
  Dim gameActive, numPlayers
  gameActive = glf_playerState.Count > 0
  If gameActive Then
    numPlayers = glf_playerState.Count
    scene.GetLabel("BallCredits").Text = "BALL " & GetPlayerState("ball") & "   " & glf_machine_vars("credits_string").GetValue()
    scene.GetLabel("BallCredits").SetAlignedPosition 64, 29, 4
  Else
    numPlayers = glf_machine_vars("last_game_players").GetValue()
    scene.GetLabel("BallCredits").Text = glf_machine_vars("credits_string").GetValue()
    scene.GetLabel("BallCredits").SetAlignedPosition 64, 29, 4
  End If

  scene.GetLabel("P1").Alignment = FlexDMD_Align_TopRight
  scene.GetLabel("P2").Visible = False
  scene.GetLabel("P3").Visible = False
  scene.GetLabel("P4").Visible = False
  Dim x
  For x = 1 To numPlayers
    If gameActive Then
      scoreValue = GetPlayerStateForPlayer(x - 1, "score")
    Else
      scoreValue = Score2Num(glf_machine_vars("player" & x & "_score").GetValue())
    End If
    Set scoreLabel = scene.GetLabel("P" & x)
    scoreLabel.Visible = True
    If scoreValue = 0 Then
      scoreLabel.Text = "00"
    Else
        scoreLabel.Text = FormatNumber(scoreValue, 0, -2, -2, -1)
    End If
    If Not gameActive Then
      If x = 1 or x = 3 Then
        scene.RemoveActor scoreLabel
        inactiveLeftScore.addActor scoreLabel
      End If
      If scoreValue > 9999999 Then
        scoreLabel.Font = smallFontDim
      Else
        scoreLabel.Font = mediumFontDim
      End If
    ElseIf glf_playerState.Count > 1 Then
      If Getglf_currentPlayerNumber() = x - 1 Then
        If x = 1 or x = 3 Then
          scene.RemoveActor scoreLabel
          activeLeftScore.addActor scoreLabel
        End If
        If scoreValue > 999999999 Then
          scoreLabel.Font = mediumFont
        ElseIf scoreValue > 99999999 Then
          scoreLabel.Font = largeFont
        Else
          scoreLabel.Font = bigFont
        End If
      Else
        If x = 1 or x = 3 Then
          scene.RemoveActor scoreLabel
          inactiveLeftScore.addActor scoreLabel
        End If
        If scoreValue > 9999999 Then
          scoreLabel.Font = smallFontDim
        Else
          scoreLabel.Font = mediumFontDim
        End If
      End If
    Else
      scoreDisplay.AddActor scoreLabel
      scoreLabel.Alignment = FlexDMD_Align_Center
      scoreLabel.Font = bigFont
    End If
  Next
End Sub

'*******************************************
'  title1 - the attract intro
'*******************************************
' The logo slides in and then blinks, all with FlexDMD actions built
' here - the ticker has nothing to do. FlexDMD runs an actor's actions
' only while it is on the stage, so the slide-in starts when the scene
' first goes on the DMD (at the start of its fade-in transition) and
' does not restart on a later replay.

Sub DmdBuild_Title1(entry)
    ' Dim g : Set g = FlexDMD.NewGroup("Title1")
    ' With g
    '     .AddActor FlexDMD.NewImage("logo","gilmore_girls_logo_128x32.png")
    '     .Getimage("logo").visible = False
    ' End With
    ' entry.SetScene g
    Dim scene, img, base, af, bf, seq, bseq, blink, mv, moveTime

    moveTime = 3                                     ' seconds for the slide

    Set scene = FlexDMD.NewGroup("TownScene")
    scene.SetSize FlexDMD.Width, FlexDMD.Height
    scene.ClearBackground = True

    ' Words-free version sits underneath at the final position, hidden until the move finishes
    Set base = FlexDMD.NewImage("TownBase", "stars_hollow_town_dark_long_logo_nowords.png")
    base.SetPosition -23, 0
    base.Visible = False
    scene.AddActor base

    ' Full logo (with words) on top: slides in, then blinks forever
    Set img = FlexDMD.NewImage("Town", "stars_hollow_town_dark_long_logo.png")   ' packs to 228x32
    img.SetPosition -100, 0
    scene.AddActor img

    ' Reveal the base image the moment the move completes
    Set bf = base.ActionFactory
    Set bseq = bf.Sequence()
    bseq.Add bf.Wait(moveTime)
    bseq.Add bf.Show(True)
    base.AddAction bseq

    Set af = img.ActionFactory
    Set seq = af.Sequence()

    Set mv = af.MoveTo(-23, 0, moveTime)             ' x, y, seconds
    mv.Ease = 16                                     ' SineIn; use 0 for Linear
    seq.Add mv

    ' After the move, toggle the top image on/off forever.
    ' Toggle first, then wait, so the first blink starts as soon as the move ends.
    Set blink = af.Sequence()
    blink.Add af.Show(False)                         ' reveals the no-words image
    blink.Add af.Wait(0.4)                           ' words hidden
    blink.Add af.Show(True)
    blink.Add af.Wait(0.5)                           ' words visible
    seq.Add af.Repeat(blink, -1)


    img.AddAction seq

    entry.SetScene scene
End Sub

'*******************************************
'  luke_and_lorelei - a LAYER over the mode panel
'*******************************************
' Its config entry sets .Over = "mode", so this group is added on top of
' the mode scene rather than replacing it, and taken back off when the
' slide that played it leaves the stack. Two rules for a layer builder:
'
'   - build a group of your own and hand it back with entry.SetScene,
'     exactly like a full-screen scene. Do NOT reach into FlexDMD.Stage
'     here - at build time the stage is empty, and at run time the stage
'     belongs to whatever scene is underneath.
'   - leave ClearBackground alone (False). A layer that clears its
'     background paints over the scene it is supposed to sit on.
'
' The slide-in is an ActionFactory sequence rather than ticker code.
' FlexDMD advances an actor's actions only while it is on the stage, so
' the sequence starts when the layer is attached and pauses if it is
' detached - which is what you want, but it also means it does not
' restart on a replay. Animation that has to restart belongs in the
' ticker, keyed on entry.AttachedAtFrame; the bob below is an example.

Sub DmdBuild_LukeAndLorelei(entry)
    Dim g, lorelei, luke, af, seq

    Set g = FlexDMD.NewGroup("LukeAndLorelei")
    g.SetSize FlexDMD.Width, FlexDMD.Height

    ' Lorelei slides in from off the left edge...
    Set lorelei = FlexDMD.NewImage("Lorelei", "lorelei.png")           ' 32x32
    lorelei.SetPosition -32, 0
    g.AddActor lorelei

    Set af = lorelei.ActionFactory
    Set seq = af.Sequence()
    seq.Add af.MoveTo(0, 0, 0.35)
    lorelei.AddAction seq

    ' ...and Luke in from off the right. luke.png is a pre-flipped copy,
    ' so the two of them face each other across the panel.
    Set luke = FlexDMD.NewImage("Luke", "luke_flipped.png")                    ' 32x32
    luke.SetPosition FlexDMD.Width, 0
    g.AddActor luke

    Set af = luke.ActionFactory
    Set seq = af.Sequence()
    seq.Add af.MoveTo(FlexDMD.Width - 32, 0, 0.35)
    luke.AddAction seq

    entry.SetScene g
End Sub


' A layer's ticker is handed its own entry, not Null - so it reaches its
' actors through entry.Scene() rather than FlexDMD.Stage, which would
' search the scene underneath as well and can find an actor of the same
' name there.
'
' entry.AttachedAtFrame is the FlexFrame this layer went on, so an
' animation counts from zero however many times the layer is replayed.
Sub DmdTick_LukeAndLorelei(entry)
    Dim g, frames, bob
    Set g = entry.Scene()
    If g Is Nothing Then Exit Sub

    frames = FlexFrame - entry.AttachedAtFrame

    ' Once the slide-in has finished (0.35s ~ 21 frames), a slow
    ' one-pixel bob, the two of them out of phase.
    If frames > 21 Then
        bob = (frames \ 15) Mod 2
        g.GetImage("Lorelei").SetPosition 0, bob
        g.GetImage("Luke").SetPosition FlexDMD.Width - 32, 1 - bob
    End If
End Sub


Sub DmdBuild_HighScore(entry)
    Dim text, initials, time
    Dim g : Set g = FlexDMD.NewGroup("HighScore")
    With g
        ' one spot with the text "P1 INITIALS" or "P2 INITIALS" etc
        Set text = FlexDMD.NewLabel("high_score_text", bigFont, "P1 INITIALS")
        text.SetAlignedPosition 64, 8, FlexDMD_Align_Center
        .AddActor text

        ' one spot with the letters for the initials
        Set initials = FlexDMD.NewLabel("high_score_initials", bigFont, "")
        initials.SetAlignedPosition 32, 16, FlexDMD_Align_Center
        .AddActor initials
        
        ' ' one spot for the time left before timeout
        ' Set time = FlexDMD.NewLabel("high_score_time", bigFont, "")
        ' time.SetAlignedPosition 64, 24, FlexDMD_Align_Center
        ' .AddActor time
    End With
    entry.SetScene g
End Sub

Sub DmdTick_HighScore(entry)
    Dim text, initials, time, scene
    Set scene = entry.Scene()
    Set text = scene.GetLabel("high_score_text")
    text.Text = "P" & glf_machine_vars("high_score_player_num").GetValue() & " INITIALS"
    Set initials = scene.GetLabel("high_score_initials")
    initials.Text = glf_machine_vars("high_score_initials").GetValue() & AZLookup(glf_machine_vars("high_score_initials_index").GetValue())
    ' Set time = scene.GetLabel("high_score_time")
    ' time.Text = "00:00"
End Sub

Sub DmdBuild_Award(entry)
  Dim scene
  Set scene = FlexDMD.NewGroup("High Score Award")
  scene.SetBounds 0, 1, 128, 28

  Dim player
  Set player = FlexDMD.NewLabel("Player", largeFont, "Player 1")
  player.FillParent = True
  player.Alignment = FlexDMD_Align_Top
  scene.AddActor player

  Dim category
  Set category = FlexDMD.NewLabel("Category", bigFont, "Grand Champion")
  category.FillParent = True
  category.Alignment = FlexDMD_Align_Bottom
  scene.AddActor category
  entry.SetScene scene
End Sub

Sub DmdTick_Award(entry)
  If Not entry.HasKwargs() Then Exit Sub
  Dim scene
  Set scene = entry.Scene()

  Dim player
  Set player = scene.GetLabel("Player")
  player.Text = "Player " & FlexDmd_Kwarg(entry.Kwargs(), "player_num", 0) & ": " & FlexDmd_Kwarg(entry.Kwargs(), "player_name", 0)

  Dim category
  Set category = scene.GetLabel("Category")
  category.Text = FlexDmd_Kwarg(entry.Kwargs(), "label", 0)
End Sub

Sub DmdBuild_Initials(entry)
  Dim scene
  Set scene = FlexDMD.NewGroup("Initials Entry")
  scene.SetSize 128, 32

  Dim letters
  Set letters = FlexDMD.NewGroup("Letters")
  letters.setPosition -1, 24
  Dim offset
  offset = 0
  Dim i, letter
  For i = 0 to 16
    Set letter = FlexDMD.NewLabel("letter" & i, smallFont, "")
    letter.SetPosition offset, 0
    offset = offset + 8
    letters.AddActor letter
  Next

  Dim upperFrame
  Set upperFrame = FlexDMD.NewGroup("Initials Upper Group")
  upperFrame.SetSize 120, 20
  upperFrame.SetAlignedPosition FlexDMD.Width / 2, 2, FlexDMD_Align_Top
  scene.AddActor upperFrame

  Dim initialsFrame
  Set initialsFrame = FlexDMD.NewGroup("Initials Group")
  initialsFrame.SetSize ((upperFrame.Width \ 2) - 8), upperFrame.Height
  initialsFrame.SetAlignedPosition upperFrame.Width, 0, FlexDMD_Align_TopRight
  upperFrame.AddActor initialsFrame

  Dim initials
  Set initials = FlexDMD.NewLabel("Initials", bigFont, "")
  initials.FillParent = True
  initials.Alignment = FlexDMD_Align_Center
  initialsFrame.AddActor initials

  Dim playerFrame
  Set playerFrame = FlexDMD.NewGroup("Player High Score Group")
  playerFrame.SetSize ((upperFrame.Width \ 2) + 8), upperFrame.Height
  upperFrame.AddActor playerFrame

  Dim player
  Set player = FlexDMD.NewLabel("Initials Player", smallFont, "Player 1" & vbCrLf & "Grand Champion")
  player.FillParent = True
  player.Alignment = FlexDMD_Align_Top
  playerFrame.AddActor player

  Dim playerScore
  Set playerScore = FlexDMD.NewLabel("Initials Player Score", mediumFont, "5,678,432")
  playerScore.FillParent = True
  playerScore.Alignment = FlexDMD_Align_Bottom
  playerFrame.AddActor playerScore

  Dim frame
  Set frame = FlexDMD.NewFrame("Letter Border")
  frame.SetBounds 22, -2, 8, 9
  frame.Thickness = 1
  frame.BorderColor = RGB(152, 152, 152)
  letters.AddActor frame

  scene.AddActor letters

  entry.SetScene scene
End Sub

Sub DmdTick_Initials(entry)
  Dim scene
  Set scene = entry.Scene()

  Dim player
  Set player = scene.GetLabel("Initials Player")
  player.Text = "Player " & FlexDmd_Kwarg(entry.Kwargs(), "player_num", 0) & vbCrLf & FlexDmd_Kwarg(entry.Kwargs(), "label", 0)

  Dim playerScore
  Set playerScore = scene.GetLabel("Initials Player Score")
  playerScore.Text = FormatNumber(FlexDmd_Kwarg(entry.Kwargs(), "value", 0), 0)

  Dim idx
  idx = glf_machine_vars("high_score_initials_index").GetValue()

  Dim InitialValues
  InitialValues = Array("A","B","C","D","E","F","G","H","I","J","K","L","M","N","O","P","Q","R","S","T","U","V","W","X","Y","Z","0","1","2","3","4","5","6","7","8","9","_")
  Dim Count : Count = UBound(InitialValues) + 1
  ' Calculate the starting index, handling negative and out-of-bounds numbers
  Dim WrappedIndex : WrappedIndex = ((idx Mod Count) + Count) Mod Count
  Dim Shift : Shift = (WrappedIndex + Count - 3) Mod Count

  Dim i, letter
  For i = 0 to 16
    Set letter = scene.GetLabel("letter" & i)
    letter.Text = InitialValues((i + Shift) Mod Count)
  Next

  Dim initials
  Set initials = scene.GetLabel("Initials")
  Dim highScoreInitials
  highScoreInitials = glf_machine_vars("high_score_initials").GetValue()
  
  If Len(highScoreInitials) > 2 Then
    initials.Text = highScoreInitials
  Else
    initials.Text = highScoreInitials & AZLookup(idx)
  End If
End Sub

Sub DmdBuild_Bonus(entry)
    Dim text, score
    Dim g : Set g = FlexDMD.NewGroup("Bonus")
    With g
        ' one spot with bonus text
        Set text = FlexDMD.NewLabel("bonus_text", tinyFontDim, "")
        .AddActor text

        ' one spot with bonus score
        Set score = FlexDMD.NewLabel("bonus_score", bigFont, "")
        .AddActor score
    End With
    entry.SetScene g
End Sub

Sub DmdTick_Bonus(entry)
    Dim text, score, scene, scoreValue
    Set scene = entry.Scene()
    Set text = scene.GetLabel("bonus_text")
    text.Text = FlexDmd_Kwarg(entry.Kwargs(), "text", "")
    text.SetBounds 0, 2, 128, 8
    text.Alignment = FlexDMD_Align_Center
    Set score = scene.GetLabel("bonus_score")
    scoreValue = FlexDmd_Kwarg(entry.Kwargs(), "score", "")
    If IsNumeric(scoreValue) Then scoreValue = FormatNumber(scoreValue, 0)
    score.Text = scoreValue
    score.SetBounds 0, 13, 128, 16
    score.Alignment = FlexDMD_Align_Center
End Sub

Sub DmdBuild_Mode(entry)
    Dim text, score, instructions, timer
    Dim g : Set g = FlexDMD.NewGroup("Mode")
    With g
        ' one spot with mode text
        Set text = FlexDMD.NewLabel("mode_text", tinyFontDim, "")
        .AddActor text

        ' one spot with mode score
        Set score = FlexDMD.NewLabel("mode_score", bigFont, "")
        .AddActor score

        ' one spot with mode instructions
        Set instructions = FlexDMD.NewLabel("mode_instructions", tinyFontDim, "")
        .AddActor instructions

        ' one spot with mode timer
        Set timer = FlexDMD.NewLabel("mode_timer", tinyFontDim, "")
        .AddActor timer
    End With
    entry.SetScene g
End Sub

Sub DmdTick_Mode(entry)
    Dim text, score, instructions, timer, scene
    
    Set scene = entry.Scene()
    Set text = scene.GetLabel("mode_text")
    text.Text = FlexDmd_Kwarg(entry.Kwargs(), "text", "")
    text.SetBounds 0, 2, 128, 8
    text.Alignment = FlexDMD_Align_Center

    Set score = scene.GetLabel("mode_score")
    score.Text = FormatNumber(GetPlayerState("mode_display_score"), 0)
    score.SetBounds 0, 9, 128, 14
    score.Alignment = FlexDMD_Align_Center

    Set instructions = scene.GetLabel("mode_instructions")
    instructions.Text = FlexDmd_Kwarg(entry.Kwargs(), "instructions", "")
    instructions.SetBounds 0, 25, 128, 8
    instructions.Alignment = FlexDMD_Align_Center

    Set timer = scene.GetLabel("mode_timer")
    timer.Text = GetPlayerState("mode_display_timer")
    timer.SetBounds 0, 1, 128, 8
    timer.Alignment = FlexDMD_Align_Right
End Sub

'*******************************************
'  hurryup - the mode panel's layout, for the hurry-up
'*******************************************
' Same spots as the mode panel, but nothing comes from player variables:
' the title and instructions are fixed, and the score is the (points)
' kwarg of whatever event last played or updated the slide (hurryup.vbs
' updates it on every timer tick).

Sub DmdBuild_Hurryup(entry)
    Dim text, score, instructions
    Dim g : Set g = FlexDMD.NewGroup("Hurryup")
    With g
        Set text = FlexDMD.NewLabel("hurryup_text", tinyFontDim, "HURRY-UP")
        text.SetBounds 0, 1, 128, 8
        text.Alignment = FlexDMD_Align_Center
        .AddActor text

        Set score = FlexDMD.NewLabel("hurryup_score", bigFont, "")
        .AddActor score

        Set instructions = FlexDMD.NewLabel("hurryup_instructions", tinyFontDim, "SHOOT LUKE'S TO COLLECT JACKPOT")
        instructions.SetBounds 0, 24, 128, 8
        instructions.Alignment = FlexDMD_Align_Center
        .AddActor instructions
    End With
    entry.SetScene g
End Sub

Sub DmdTick_Hurryup(entry)
    Dim score, points
    points = FlexDmd_Kwarg(entry.Kwargs(), "points", 0)
    If Not IsNumeric(points) Then points = 0

    Set score = entry.Scene().GetLabel("hurryup_score")
    score.Text = FormatNumber(points, 0)
    score.SetBounds 0, 9, 128, 14
    score.Alignment = FlexDMD_Align_Center
End Sub

'*******************************************
'  game_over - final scores
'*******************************************
' Reads the player1_score..player4_score machine vars, which GLF fills in
' Glf_EndGame just before game_ended (player state is gone by then).
' One player gets the big font; two or more share a 2x2 grid.

Sub DmdBuild_GameOver(entry)
    Dim i

    Dim g : Set g = FlexDMD.NewGroup("GameOver")
    With g
        .AddActor FlexDMD.NewLabel("go_title", tinyFontDim, "GAME OVER")
        .AddActor FlexDMD.NewLabel("go_big", bigFont, "")
        For i = 1 To 4
            .AddActor FlexDMD.NewLabel("go_p" & i, tinyFontDim, "")
        Next
    End With
    entry.SetScene g
End Sub

Sub DmdTick_GameOver(entry)
    Dim i, label, numPlayers, score, scene

    Set scene = entry.Scene()
    Set label = scene.GetLabel("go_title")
    label.SetBounds 0, 2, 128, 8
    label.Alignment = FlexDMD_Align_Center

    numPlayers = glf_machine_vars("last_game_players").GetValue()

    Set label = scene.GetLabel("go_big")
    If numPlayers <= 1 Then
        label.Text = FormatNumber(Score2Num(glf_machine_vars("player1_score").GetValue()), 0)
    Else
        label.Text = ""
    End If
    label.SetBounds 0, 10, 128, 14
    label.Alignment = FlexDMD_Align_Center

    For i = 1 To 4
        Set label = scene.GetLabel("go_p" & i)
        If numPlayers > 1 And i <= numPlayers Then
            score = Score2Num(glf_machine_vars("player" & i & "_score").GetValue())
            label.Text = "P" & i & " " & FormatNumber(score, 0)
        Else
            label.Text = ""
        End If
        label.SetBounds ((i - 1) Mod 2) * 64, 13 + ((i - 1) \ 2) * 10, 64, 8
        label.Alignment = FlexDMD_Align_Center
    Next
End Sub


Sub DmdBuild_MysteryShared(entry)
  Dim scene
  Set scene = FlexDMD.NewGroup("Mystery")
  scene.SetSize 128, 30
  scene.SetPosition 0, 2
  
  Dim woman
  Set woman = FlexDMD.NewLabel("woman", smallFont, "Woman of Mystery")
  woman.AutoPack = False
  woman.FillParent = True
  woman.Alignment = FlexDMD_Align_Top
  scene.AddActor woman
  
  Dim words
  words = Array("Lite Extra Ball", "Add-a-Ball", "Big Score", "Increase Bonus")
  
  Dim alignment
  alignment = Array(FlexDMD_Align_TopLeft, FlexDMD_Align_TopRight, FlexDMD_Align_BottomLeft, FlexDMD_Align_BottomRight)
  
  Dim wordGroup
  Set wordGroup = FlexDMD.NewGroup("wordGroup")
  wordGroup.SetBounds 10, 10, 108, 18
  scene.AddActor wordGroup
  
  Dim i, word
  For i = 0 to 3
    Set word = FlexDMD.NewLabel("dim_word" & i, tinyFontDim, words(i))
    word.AutoPack = False
    word.FillParent = True
    word.Alignment = alignment(i)
    wordGroup.AddActor(word)
    
    Set word = FlexDMD.NewLabel("word" & i, tinyFont, words(i))
    word.AutoPack = False
    word.FillParent = True
    word.Alignment = alignment(i)
    word.Visible = False
    wordGroup.AddActor(word)
  Next

  entry.SetScene scene
End Sub

' The index in mysteryAwards of the award a mystery_<short> slide is for.
Function DmdMystery_Choice(entry)
  Dim i
  DmdMystery_Choice = -1
  For i = 0 to UBound(mysteryAwards)
    If "mystery_" & mysteryAwards(i).Short = entry.Name Then DmdMystery_Choice = i
  Next
End Function

' Builds the actors only. The shuffle-and-blink is added by
' DmdStart_Mystery every time the slide goes on screen - an action added
' here would play the first time this award came up and never again.
Sub DmdBuild_Mystery(entry)
  Dim choice : choice = DmdMystery_Choice(entry)

  Dim scene
  Set scene = FlexDMD.NewGroup("Mystery" & choice)
  scene.SetSize 128, 30
  scene.SetPosition 0, 2

  Dim woman
  Set woman = FlexDMD.NewLabel("woman" & choice, smallFont, "Woman of Mystery")
  woman.AutoPack = False
  woman.FillParent = True
  woman.Alignment = FlexDMD_Align_Top
  scene.AddActor woman

  Dim words, i, groupNumber
  ' For i = 0 to Int(UBound(mysteryAwards) / 4)
  For i = 0 to 10
    If i * 4 + (choice Mod 4) = choice Then groupNumber = i
  Next
  words = Array(mysteryAwards(groupNumber * 4 + 0).Text, mysteryAwards(groupNumber * 4 + 1).Text, mysteryAwards(groupNumber * 4 + 2).Text, mysteryAwards(groupNumber * 4 + 3).Text)

  Dim alignment
  alignment = Array(FlexDMD_Align_TopLeft, FlexDMD_Align_TopRight, FlexDMD_Align_BottomLeft, FlexDMD_Align_BottomRight)

  Dim wordGroup
  Set wordGroup = FlexDMD.NewGroup("wordGroup" & choice)
  wordGroup.SetBounds 10, 10, 108, 18
  scene.AddActor wordGroup

  Dim word
  For i = 0 to 3
    Set word = FlexDMD.NewLabel("dim_word" & choice & i, tinyFontDim, words(i))
    word.AutoPack = False
    word.FillParent = True
    word.Alignment = alignment(i)
    wordGroup.AddActor(word)

    Set word = FlexDMD.NewLabel("word" & choice & i, tinyFont, words(i))
    word.AutoPack = False
    word.FillParent = True
    word.Alignment = alignment(i)
    word.Visible = False
    wordGroup.AddActor(word)
  Next

  entry.SetScene scene
End Sub

' .OnShow - runs each time a mystery slide goes on screen. Puts the words
' back to all-dim and starts a fresh shuffle (a new random order each
' time), ending on the award blinking.
Sub DmdStart_Mystery(entry)
  Dim choice : choice = DmdMystery_Choice(entry)

  Dim scene, wordGroup, i
  Set scene = entry.Scene()
  Set wordGroup = scene.GetGroup("wordGroup" & choice)

  ' Whatever is left of the last run - its blink may still be going if
  ' the same award is replayed before it finished.
  scene.ClearActions
  For i = 0 to 3
    wordGroup.GetLabel("word" & choice & i).ClearActions
    wordGroup.GetLabel("word" & choice & i).Visible = False
  Next

  Dim mysteryRandomStepSecs, steps, af, seq, idx, prev, mysteryDuration, mysteryShowDuration, mysterySelectedDuration, mysterySelectedBlinkSecs, mysterySelectedSteps
  mysteryDuration = 6.0
  mysteryRandomStepSecs = 0.10
  mysterySelectedBlinkSecs = 0.8

  mysteryShowDuration = mysteryDuration / 2.0
  mysterySelectedDuration = mysteryDuration / 2.0
  steps = mysteryShowDuration / mysteryRandomStepSecs
  prev = -1
  Set af = scene.ActionFactory
  Set seq = af.Sequence()
  For i = 1 To steps
    Do : idx = Int(Rnd * 4) : Loop While idx = prev
    seq.Add wordGroup.GetLabel("word" & choice & idx).ActionFactory.Show(True)
    seq.Add af.Wait(mysteryRandomStepSecs)
    seq.Add wordGroup.GetLabel("word" & choice & idx).ActionFactory.Show(False)
    prev = idx
  Next

  mysterySelectedSteps = mysterySelectedDuration / mysterySelectedBlinkSecs
  seq.Add wordGroup.GetLabel("word" & choice & (choice Mod 4)).ActionFactory.Blink(mysterySelectedBlinkSecs/2.0, mysterySelectedBlinkSecs/2.0, mysterySelectedSteps)

  scene.AddAction seq
End Sub

Sub DmdBuild_InsertCoins(entry)
    Dim scene, freePlay, coinGroup

    Set scene = FlexDMD.NewGroup("Insert")
    scene.SetSize FlexDMD.Width, FlexDMD.Height

    Set freePlay = NewTwoLineGroup("FreePlay", "FREE PLAY", largeFont, "", largeFont)
    freePlay.Visible = False
    scene.AddActor freePlay

    Set coinGroup = NewTwoLineGroup("CoinGroup", "2 CREDITS", largeFont, "INSERT COINS", largeFont)
    coinGroup.Visible = False
    scene.AddActor coinGroup

    With coinGroup.GetLabel("Line2")
        .AddAction .ActionFactory.Blink(0.3, 0.2, -1)
    End With

    entry.SetScene scene
End Sub

Sub DmdTick_InsertCoins(entry)
    Dim freePlay, coinGroup
    Set freePlay  = entry.Scene.GetGroup("FreePlay")
    Set coinGroup = entry.Scene.GetGroup("CoinGroup")

    freePlay.Visible  = glf_machine_vars("free_play").GetValue()
    coinGroup.Visible = Not freePlay.Visible
    If freePlay.Visible Then Exit Sub

    coinGroup.GetLabel("Line1").Text = glf_machine_vars("credits_string").GetValue()
    If glf_machine_vars("credits_whole_num").GetValue() = 0 Then
        coinGroup.GetLabel("Line2").Text = "INSERT COINS"
    Else
        coinGroup.GetLabel("Line2").Text = "PRESS START"
    End If

    LayoutTwoLine coinGroup
End Sub

Const SLIDE_GAP = 2   ' pixels between the two lines

' Builds a full-screen group holding Line1/Line2, already laid out
Function NewTwoLineGroup(name, text1, font1, text2, font2)
    Dim grp
    Set grp = FlexDMD.NewGroup(name)
    grp.SetSize FlexDMD.Width, FlexDMD.Height
    grp.AddActor FlexDMD.NewLabel("Line1", font1, text1)
    grp.AddActor FlexDMD.NewLabel("Line2", font2, text2)
    LayoutTwoLine grp
    Set NewTwoLineGroup = grp
End Function

Sub LayoutTwoLine(grp)
    Dim line1, line2, totalH, topY, cx
    Set line1 = grp.GetLabel("Line1")
    Set line2 = grp.GetLabel("Line2")
    line1.Pack
    line2.Pack
    cx = grp.Width / 2

    If line2.Text = "" Then
        line1.SetAlignedPosition cx, grp.Height / 2, FlexDMD_Align_Center
    Else
        totalH = line1.Height + SLIDE_GAP + line2.Height
        topY   = Int((grp.Height - totalH) / 2)
        line1.SetAlignedPosition cx, topY, FlexDMD_Align_Top
        line2.SetAlignedPosition cx, topY + line1.Height + SLIDE_GAP, FlexDMD_Align_Top
    End If
End Sub

' Static slides
Sub DmdBuild_TwoLine(entry, text1, font1, text2, font2, withBorder)
    Dim scene, border
    Set scene = FlexDMD.NewGroup("Slide")
    scene.SetSize FlexDMD.Width, FlexDMD.Height

    If withBorder Then
        Set border = FlexDMD.NewFrame("Border")
        border.Thickness = 1
        border.SetBounds 0, 0, scene.Width, scene.Height
        scene.AddActor border
    End If

    scene.AddActor NewTwoLineGroup("Text", text1, font1, text2, font2)
    entry.SetScene scene
End Sub

Sub DmdBuild_Replay(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "REPLAY AT", mediumFont, FormatNumber(ReplayScore, 0), largeFont, border
End Sub

' Pushes new text into a DmdBuild_TwoLine scene and re-centres it - but
' only when something actually changed, so a ticker can call it every
' frame for free.
Sub DmdTick_TwoLine(entry, text1, text2)
    Dim grp, line1, line2
    Set grp   = entry.Scene().GetGroup("Text")
    Set line1 = grp.GetLabel("Line1")
    Set line2 = grp.GetLabel("Line2")
    If line1.Text = text1 And line2.Text = text2 Then Exit Sub
    line1.Text = text1
    line2.Text = text2
    LayoutTwoLine grp
End Sub

' One "N)NAME SCORE" line of the high score table, from machine var score_<slot>
Function HighScoreLine(rank, slot)
    HighScoreLine = rank & ")" & glf_machine_vars("score_" & slot & "_name").GetValue() & " " & _
                    FormatNumber(glf_machine_vars("score_" & slot & "_value").GetValue(), 0)
End Function

' The high score slides read their machine vars every frame, so a score
' set mid-session (or a reset) shows up the next time they're on the DMD.
' Each builder lays out an empty two-line scene and runs its ticker once
' so it is never shown blank.

Sub DmdBuild_GrandChampion(entry)
    DmdBuild_TwoLine entry, "", mediumFont, "", largeFont, False
    DmdTick_GrandChampion entry
End Sub

Sub DmdTick_GrandChampion(entry)
    DmdTick_TwoLine entry, _
        glf_machine_vars("score_1_label").GetValue(), _
        glf_machine_vars("score_1_name").GetValue() & "  " & FormatNumber(glf_machine_vars("score_1_value").GetValue(), 0)
End Sub

Sub DmdBuild_HighScores1(entry)
    DmdBuild_TwoLine entry, "", largeFont, "", largeFont, False
    DmdTick_HighScores1 entry
End Sub

Sub DmdTick_HighScores1(entry)
    DmdTick_TwoLine entry, HighScoreLine(1, 2), HighScoreLine(2, 3)
End Sub

Sub DmdBuild_HighScores2(entry)
    DmdBuild_TwoLine entry, "", largeFont, "", largeFont, False
    DmdTick_HighScores2 entry
End Sub

Sub DmdTick_HighScores2(entry)
    DmdTick_TwoLine entry, HighScoreLine(3, 4), HighScoreLine(4, 5)
End Sub


Sub DmdBuild_Match(entry)
    Dim scene, frame, scores, label, i, aligns
    Set scene = FlexDMD.NewGroup("Match")
    scene.SetSize 128, 32

    Set frame = FlexDMD.NewFrame("Border")
    frame.SetBounds 0, 0, 128, 32
    frame.Thickness = 1
    frame.BorderColor = RGB(152, 152, 152)
    scene.AddActor frame

    ' One group inset from the border; each score label fills it and is
    ' pinned to its own corner, so nothing ever needs to be moved.
    Set scores = FlexDMD.NewGroup("MatchScores")
    scores.SetBounds 2, 1, 124, 30
    scene.AddActor scores

    aligns = Array(FlexDMD_Align_TopLeft, FlexDMD_Align_TopRight, _
                   FlexDMD_Align_BottomLeft, FlexDMD_Align_BottomRight)
    For i = 1 To 4
        Set label = FlexDMD.NewLabel("P" & i, mediumFontDim, "")
        label.AutoPack = False
        label.FillParent = True
        label.Alignment = aligns(i - 1)
        scores.AddActor label
    Next

    Set label = FlexDMD.NewLabel("MatchValue", bigFont, "00")
    label.SetAlignedPosition 64, 16, FlexDMD_Align_Center
    scene.AddActor label

    entry.SetScene scene
End Sub

Sub DmdTick_Match(entry)
    Dim scene, inGame, numPlayers, x, scoreValue, scoreLabel
    Set scene = entry.Scene()

    ' Match usually runs while the game is ending, so player state may still
    ' exist; fall back to the saved last-game scores if it doesn't.
    inGame = glf_playerState.Count > 0
    If inGame Then
        numPlayers = glf_playerState.Count
    Else
        numPlayers = glf_machine_vars("last_game_players").GetValue()
    End If

    For x = 1 To 4
        Set scoreLabel = scene.GetLabel("P" & x)
        scoreLabel.Visible = (x <= numPlayers)
        If x <= numPlayers Then
            If inGame Then
                scoreValue = GetPlayerStateForPlayer(x - 1, "score")
            Else
                scoreValue = Score2Num(glf_machine_vars("player" & x & "_score").GetValue())
            End If

            If scoreValue = 0 Then
                scoreLabel.Text = "00"
            Else
                scoreLabel.Text = FormatNumber(scoreValue, 0, -2, -2, -1)
            End If

            If scoreValue > 9999999 Then
                scoreLabel.Font = smallFontDim
            Else
                scoreLabel.Font = mediumFontDim
            End If
        End If
    Next

    With scene.GetLabel("MatchValue")
        .Text = Right("0" & glf_machine_vars("match_number").GetValue(), 2)
        .SetAlignedPosition 64, 16, FlexDMD_Align_Center
    End With
End Sub

Sub DmdBuild_StatusReport(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "Stars Hollow Showdown", smallFont, "STATUS REPORT", largeFont, border
End Sub

Sub DmdBuild_JessDeanSuperJackpot(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "JESS/DEAN MB S. JACKPOT", smallFont, FormatNumber(JDSuperJackpotScore, 0), largeFont, border
End Sub

Sub DmdBuild_JessDeanComplete(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "JESS/DEAN MB COMPLETE", smallFont, FormatNumber(JDWinScore, 0), largeFont, border
End Sub

Sub DmdBuild_LoganTotallyBashed(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "LOGAN TOTALLY BASHED", smallFont, FormatNumber(LoganTotallyBashedScore, 0), largeFont, border
End Sub

Sub DmdBuild_LoganLockedAway(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "LOGAN LOCKED AWAY", smallFont, FormatNumber(LoganLockedAwayScore, 0), largeFont, border
End Sub

Sub DmdBuild_BonusStatus(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "BONUS STATUS", smallFont, "", largeFont, border
End Sub

Sub DmdTick_BonusStatus(entry)
    DmdTick_TwoLine entry, FlexDmd_Kwarg(entry.Kwargs(), "bonus_multiplier", 0) & "x BONUS", FormatNumber(FlexDmd_Kwarg(entry.Kwargs(), "bonus_total", 0), 0)
End Sub

Sub DmdBuild_ShootScoop(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "SHOOT SCOOP", mediumFont, "TO START MODES", mediumFont, border
End Sub

Sub DmdBuild_LoopRightRamp(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "LOOP RIGHT RAMP 4X", mediumFont, "LITES EXTRA BALL", mediumFont, border
End Sub

Sub DmdBuild_LitReturnLanes(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "LIT RETURN LANES", mediumFont, "LITE MYSTERY", mediumFont, border
End Sub

Sub DmdBuild_CompleteStarTargets(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "COMPLETE STAR TARGETS", mediumFont, "FOR HURRY-UP", mediumFont, border
End Sub

' N more captive ball shots / lite multiball

Sub DmdBuild_CaptiveBallShots(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "", mediumFont, "", mediumFont, border
End Sub

Sub DmdTick_CaptiveBallShots(entry)
    Dim shots_remaining
    shots_remaining = FlexDmd_Kwarg(entry.Kwargs(), "shots_remaining", 0)
    DmdTick_TwoLine entry, shots_remaining & " MORE LOGAN HITS", "TO LITE MULTIBALL"
End Sub

Sub DmdBuild_SookieStatus(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "", mediumFont, "", mediumFont, border
End Sub

Sub DmdTick_SookieStatus(entry)
    Dim level
    level = FlexDmd_Kwarg(entry.Kwargs(), "level", 0)
    if level = 3 then
        DmdTick_TwoLine entry, "SOOKIE COMPLETE", ""
    else
        DmdTick_TwoLine entry, "SOOKIE LEVEL " & FlexDmd_Kwarg(entry.Kwargs(), "level", 0), FlexDmd_Kwarg(entry.Kwargs(), "to_advance", 0) & " SPINNERS ADVANCE"
    end if
End Sub

Sub DmdBuild_KirkStatus(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "", mediumFont, "", mediumFont, border
End Sub

Sub DmdTick_KirkStatus(entry)
    Dim level
    level = FlexDmd_Kwarg(entry.Kwargs(), "level", 0)
    if level = 3 then
        DmdTick_TwoLine entry, "KIRK COMPLETE", ""
    else
        DmdTick_TwoLine entry, "KIRK LEVEL " & FlexDmd_Kwarg(entry.Kwargs(), "level", 0), FlexDmd_Kwarg(entry.Kwargs(), "to_advance", 0) & " BUMPERS ADVANCE"
    end if
End Sub

Sub DmdBuild_LaneStatus(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "", mediumFont, "", mediumFont, border
End Sub

Sub DmdTick_LaneStatus(entry)
    Dim level
    level = FlexDmd_Kwarg(entry.Kwargs(), "level", 0)
    if level = 3 then
        DmdTick_TwoLine entry, "LANE COMPLETE", ""
    else
        DmdTick_TwoLine entry, "LANE LEVEL " & FlexDmd_Kwarg(entry.Kwargs(), "level", 0), FlexDmd_Kwarg(entry.Kwargs(), "to_advance", 0) & " SLINGS ADVANCE"
    end if
End Sub

Sub DmdBuild_ParisStatus(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "", mediumFont, "", mediumFont, border
End Sub

Sub DmdTick_ParisStatus(entry)
    Dim level
    level = FlexDmd_Kwarg(entry.Kwargs(), "level", 0)
    if level = 3 then
        DmdTick_TwoLine entry, "PARIS COMPLETE", ""
    else
        DmdTick_TwoLine entry, "PARIS LEVEL " & FlexDmd_Kwarg(entry.Kwargs(), "level", 0), FlexDmd_Kwarg(entry.Kwargs(), "to_advance", 0) & " RAMPS ADVANCE"
    end if
End Sub

Sub DmdBuild_StatusCreditsBall(entry)
    Dim border
    border = True
    DmdBuild_TwoLine entry, "", mediumFont, "", mediumFont, border
End Sub

Sub DmdTick_StatusCreditsBall(entry)
    Dim credits
    credits = FlexDmd_Kwarg(entry.Kwargs(), "credits", 0)
    DmdTick_TwoLine entry, "BALL " & GetPlayerState("ball"), glf_machine_vars("credits_string").GetValue()
End Sub