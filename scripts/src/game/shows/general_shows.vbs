
Sub CreateGeneralShows()

    With CreateGlfShow("fade_color_on_off_on")
        With .AddStep(Null, Null, .02)
            .Lights = Array("(lights)|100|(color)")
        End With
        With .AddStep(Null, Null, .5)
            .Lights = Array("(lights)|100|000000|800")
        End With
        With .AddStep(Null, Null, .5)
            .Lights = Array("(lights)|100|(color)|800")
        End With
    End With

    With CreateGlfShow("flicker_color")
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|37|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|100|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|24|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|100|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|70|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|100|(color)")
        End With
    End With


    With CreateGlfShow("flicker2_color")
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|20|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|50|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|24|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|80|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|10|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|45|(color)")
        End With
    End With


    With CreateGlfShow("flicker_color_on")
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|37|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|100|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|24|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|100|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|70|(color)")
        End With
        With .AddStep(Null, Null, -1)
            .Lights = Array("(lights)|100|(color)")
        End With
    End With

    With CreateGlfShow("flicker_color_on_intensity")
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|37|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|100|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|24|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|100|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|70|(color)")
        End With
        With .AddStep(Null, Null, -1)
            .Lights = Array("(lights)|(intensity)|(color)")
        End With
    End With


    With CreateGlfShow("flicker2_color_on_intensity")
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|15|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|80|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|20|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|70|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|5|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|90|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|35|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|80|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|15|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|65|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|15|(color)")
        End With
        With .AddStep(Null, Null, -1)
            .Lights = Array("(lights)|(intensity)|(color)")
        End With
    End With


    With CreateGlfShow("flicker_color_off")
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|37|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|100|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|24|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|100|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|70|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|100|(color)")
        End With
        With .AddStep(Null, Null, .16)
            .Lights = Array("(lights)|37|(color)")
        End With
        With .AddStep(Null, Null, -1)
            .Lights = Array("(lights)|0|(color)")
        End With
    End With
    

    With CreateGlfShow("flash_color_with_fade")
      With .AddStep(Null, Null, 1)
          .Lights = Array("(lights)|100|(color)|(fade)")
      End With
      With .AddStep(Null, Null, 1)
          .Lights = Array("(lights)|100|000000|(fade)")
      End With
    End With


    ' Same as flash_color_with_fade, for two lights at once: (lights) and (lights2)
    With CreateGlfShow("flash_color_with_fade_pair")
      With .AddStep(Null, Null, 1)
          .Lights = Array("(lights)|100|(color)|(fade)", "(lights2)|100|(color)|(fade)")
      End With
      With .AddStep(Null, Null, 1)
          .Lights = Array("(lights)|100|000000|(fade)", "(lights2)|100|000000|(fade)")
      End With
    End With


    ' Same as flash_color_with_fade, for three lights at once: (lights), (lights2), (lights3)
    With CreateGlfShow("flash_color_with_fade_triple")
      With .AddStep(Null, Null, 1)
          .Lights = Array("(lights)|100|(color)|(fade)", "(lights2)|100|(color)|(fade)", "(lights3)|100|(color)|(fade)")
      End With
      With .AddStep(Null, Null, 1)
          .Lights = Array("(lights)|100|000000|(fade)", "(lights2)|100|000000|(fade)", "(lights3)|100|000000|(fade)")
      End With
    End With


    With CreateGlfShow("flash_color_fadeout")
        With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|50|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|100|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|95|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|90|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|85|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|80|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|75|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|70|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|65|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|60|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|55|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|50|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|45|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|40|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|35|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|30|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|25|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|20|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|15|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|10|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|5|(color)")
      End With
      With .AddStep(Null, Null, 0.16)
          .Lights = Array("(lights)|0|(color)")
      End With
    End With


    With CreateGlfShow("rainbow")
        With .AddStep(Null, Null, 1)
            .Lights = Array("(lights)|100|e81416|1000")
        End With
        With .AddStep(Null, Null, 1)
            .Lights = Array("(lights)|100|ffa500|1000")
        End With
        With .AddStep(Null, Null, 1)
            .Lights = Array("(lights)|100|faeb36|1000")
        End With
        With .AddStep(Null, Null, 1)
            .Lights = Array("(lights)|100|79c314|1000")
        End With
        With .AddStep(Null, Null, 1)
            .Lights = Array("(lights)|100|487de7|1000")
        End With
        With .AddStep(Null, Null, 1)
            .Lights = Array("(lights)|100|4b369d|1000")
        End With
        With .AddStep(Null, Null, 1)
            .Lights = Array("(lights)|100|70369d|1000")
        End With
    End With

    ' One lit light walking up the Dean sign on the right ramp (Kim's Antiques jackpot)
    With CreateGlfShow("dean_sign_chase")
        With .AddStep(Null, Null, 0.15)
            .Lights = Array("DeanLight1|100|(color)", "DeanLight2|100|000000", "DeanLight3|100|000000", "DeanLight4|100|000000")
        End With
        With .AddStep(Null, Null, 0.15)
            .Lights = Array("DeanLight1|100|000000", "DeanLight2|100|(color)", "DeanLight3|100|000000", "DeanLight4|100|000000")
        End With
        With .AddStep(Null, Null, 0.15)
            .Lights = Array("DeanLight1|100|000000", "DeanLight2|100|000000", "DeanLight3|100|(color)", "DeanLight4|100|000000")
        End With
        With .AddStep(Null, Null, 0.15)
            .Lights = Array("DeanLight1|100|000000", "DeanLight2|100|000000", "DeanLight3|100|000000", "DeanLight4|100|(color)")
        End With
    End With

    With CreateGlfShow("dean_sign_off")
        With .AddStep(Null, Null, -1)
            .Lights = Array("DeanLight1|100|000000", "DeanLight2|100|000000", "DeanLight3|100|000000", "DeanLight4|100|000000")
        End With
    End With

    With CreateGlfShow("on_color")
        With .AddStep(Null, Null, -1)
            .Lights = Array("(lights)|100|(color)")
        End With
    End With
End Sub
