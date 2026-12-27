
'*******************************************
'  ZVLM: VPX Light Mapper runtime (appended by scripts/vlm/vlm_derive.py)
'*******************************************
' Not part of scripts/src: this file only goes into the VLM build.
'
' VLM_Sync is filled by vlm_finish.py after a bake: one VLM_Add line per light,
' appended after VLM's generated arrays. Each entry: Array(light, lightmapArray, mode)
'   mode 0: lightmap colour = grey level of the light colour (keeps baked colour)
'   mode 1: lightmap colour = light colour (light baked white, "RGB Led")
'   mode 1 < m <= 2: as 1, moved (m - 1) of the way toward white at the same brightness
'     (flashers: coloured dome over a white bulb throws less saturated light)
' GLF drives lights by COLOUR (State is pinned on), and VLM's native LMAP
' binding only follows intensity/state, so dimming and colour changes need this.
Dim VLM_Sync : VLM_Sync = Array()
Dim VLM_LastColor()
Dim VLM_Ready : VLM_Ready = False
Dim VLM_GlfReleased : VLM_GlfReleased = False

' Movables: vlm_finish.py writes one VLM_Mv_<part> sub per baked moving part,
' called from the VPX object's _Animate event (flippers, gates, spinners,
' rollovers, bumper rings), plus VLM_MvPollSub for primitives the script moves
' itself (Roth targets, sling arms: TransY copied every frame), and rewrites
' "<rubber>.Visible = v" as "VLM_SetVis BP_<part>, v" for the sling rubber
' states (the hidden VPX rubber must stay hidden).
Dim VLM_MvPoll : Set VLM_MvPoll = Nothing

Sub VLM_SetVis(parts, v)
	Dim x
	For Each x In parts : x.Visible = v : Next
End Sub

Sub VLM_Add(lgt, lightmaps, mode)
	ReDim Preserve VLM_Sync(UBound(VLM_Sync) + 1)
	VLM_Sync(UBound(VLM_Sync)) = Array(lgt, lightmaps, mode)
End Sub

' GLF also colours lightmaps itself: Glf_RegisterLights lists every primitive with "_<light>_" in its name,
' VLM's included, and Glf_SetLight writes the light's raw colour to them on every call. When a show or mode
' ends and the light goes back to the colour it already had, that replaced the corrected colour (modes 0 and
' 1 < m <= 2) and VLM_Update, which only acts on a change, left it wrong. So take VLM's lightmaps, and only
' those, out of GLF's lists, once GLF has filled them.
Sub VLM_ReleaseFromGlf()
	Dim i, e, x, own, keep
	If glf_lightMaps.Count = 0 Then Exit Sub
	For i = 0 To UBound(VLM_Sync)
		e = VLM_Sync(i)
		If glf_lightMaps.Exists(e(0).Name) Then
			Set own = CreateObject("Scripting.Dictionary")
			For Each x In e(1) : own(LCase(x.Name)) = True : Next
			Set keep = CreateObject("Scripting.Dictionary")
			For Each x In glf_lightMaps(e(0).Name)
				If Not own.Exists(LCase(x.Name)) Then keep.Add keep.Count, x
			Next
			glf_lightMaps(e(0).Name) = keep.Items()
		End If
		VLM_LastColor(i) = -1	' write the corrected colour again
	Next
	VLM_GlfReleased = True
End Sub

Sub VLM_Update()
	Dim i, e, c, k, m, r, g, b, x
	If Not VLM_MvPoll Is Nothing Then Call VLM_MvPoll()
	If UBound(VLM_Sync) < 0 Then Exit Sub
	If Not VLM_Ready Then
		ReDim VLM_LastColor(UBound(VLM_Sync))
		For i = 0 To UBound(VLM_Sync) : VLM_LastColor(i) = -1 : Next
		VLM_Ready = True
	End If
	If Not VLM_GlfReleased Then VLM_ReleaseFromGlf
	For i = 0 To UBound(VLM_Sync)
		e = VLM_Sync(i)
		c = CLng(e(0).Color)
		If c <> VLM_LastColor(i) Then
			VLM_LastColor(i) = c
			If e(2) = 0 Then
				r = c And 255 : g = (c \ 256) And 255 : b = (c \ 65536) And 255
				m = r : If g > m Then m = g
				If b > m Then m = b
				k = RGB(m, m, m)
			ElseIf e(2) > 1 Then
				r = c And 255 : g = (c \ 256) And 255 : b = (c \ 65536) And 255
				m = r : If g > m Then m = g
				If b > m Then m = b
				k = RGB(Int(r + (m - r) * (e(2) - 1)), Int(g + (m - g) * (e(2) - 1)), Int(b + (m - b) * (e(2) - 1)))
			Else
				k = c
			End If
			For Each x In e(1) : x.Color = k : Next
		End If
	Next
End Sub

' Room brightness: baked parts ignore VPX's room light (VLM sets
' DisableLighting), so day/night scales the bake materials' base colour.
' Called from Table1_OptionEvent. Base colours are captured on first call
' (GetMaterial fails at global scope). Silently does nothing before a bake
' (the VLM materials don't exist yet).
' VLM.ClearRamp: the clear ramp's own material (spec finish.materials); keep it last.
Dim VLM_RoomMtls : VLM_RoomMtls = Array("VLM.Bake.Solid", "VLM.Bake.Active", "VLM.ClearRamp")
Dim VLM_RoomBase(2)
Dim VLM_RoomSaved : VLM_RoomSaved = False
Const VLM_RoomMin = 0.15   ' darkest night level, so the table never goes fully black

Sub SetRoomBrightness(lvl)
	Dim i, wl, ro, gil, th, ed, ea, op, base, gl, cc, mt, oa, el, ef, fr, sc, f, r, g, b
	On Error Resume Next
	If Not VLM_RoomSaved Then
		For i = 0 To UBound(VLM_RoomMtls)
			GetMaterial VLM_RoomMtls(i), wl, ro, gil, th, ed, ea, op, base, gl, cc, mt, oa, el, ef, fr, sc
			If Err.Number <> 0 Then Err.Clear : Exit Sub
			VLM_RoomBase(i) = base
		Next
		VLM_RoomSaved = True
	End If
	f = VLM_RoomMin + (1 - VLM_RoomMin) * lvl
	For i = 0 To UBound(VLM_RoomMtls)
		GetMaterial VLM_RoomMtls(i), wl, ro, gil, th, ed, ea, op, base, gl, cc, mt, oa, el, ef, fr, sc
		r = Int((VLM_RoomBase(i) And 255) * f)
		g = Int(((VLM_RoomBase(i) \ 256) And 255) * f)
		b = Int(((VLM_RoomBase(i) \ 65536) And 255) * f)
		UpdateMaterial VLM_RoomMtls(i), wl, ro, gil, th, ed, ea, op, RGB(r, g, b), gl, cc, mt, oa, el, ef, fr, sc
	Next
	Err.Clear
	On Error Goto 0
End Sub
