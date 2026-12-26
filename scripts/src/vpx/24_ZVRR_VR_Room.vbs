
'*******************************************
'   ZVRR: VR Room / VR Cabinet
'*******************************************
' VRRoom is VRRoomChoice (ZOPT) when VPX renders in VR, else 0 - see ZCON.
' To see it without a headset, make VPX report VR to the script: turn on
' "Force VR Rendering Mode" in the mobile app, or on desktop put this in
' starshollow.ini next to the table (macOS/Linux builds only):
'
'     [Standalone]
'     RenderingModeOverride = 2
'
' The backbox shows two live things in VR:
'   DMDbackbox           flasher in DMD mode; VPX draws the default DMD
'                        on it, which is FlexDMD (see ShowScene, ZDMD).
'   PinCab_Backglass001  flasher in "external render" mode; VPX draws the
'                        B2S backglass on it. It replaces PinCab_Backglass
'                        (VPW's static example art), which is still in the
'                        VR_Cab collection, so it is hidden here again.

Dim VRThings
Sub InitVR()
	For Each VRThings In VR_Cab
		VRThings.visible = (VRRoom = 1)
	Next
	PinCab_Backglass.visible = False
	' The board on the right wall. A plain white rectangle until it is given
	' an image, so it only shows once it has one.
	If VR_Logo.ImageA = "" Then VR_Logo.visible = False

	' The DMD: on the backbox in VR, on the playfield if FlexONPlayfield
	' asks for it, otherwise only in the DMD window.
	DMDbackbox.visible = (UseFlexDMD = 1 And VRRoom > 0)
	DMDPlayfield.visible = (UseFlexDMD = 1 And VRRoom = 0 And FlexONPlayfield)

	' The VR cabinet always has its rails, whatever the Side Rails option
	' says (that one is for real cabinets).
	If VRRoom = 1 Then PinCab_Rails.visible = True
End Sub
