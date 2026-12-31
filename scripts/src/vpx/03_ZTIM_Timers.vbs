
'*******************************************
'  ZTIM: Timers
'*******************************************
' RulesTimer (interval -1, once per frame) is a VPX Timer object too; its sub is in game/rules.vbs.

Dim FrameTime, InitFrameTime
InitFrameTime = 0


FrameTimer.Interval = -1
Sub FrameTimer_Timer()
	FrameTime = GameTime - InitFrameTime
	InitFrameTime = GameTime
	RollingUpdate
	DoSTAnim
	DoDTAnim
	Cor.Update         ' rubber dampener incoming-velocity tracking (was CorTimer)
	UpdateInserts   ' insert primitives follow their light's colour
	UpdateSignBulbs   ' sign bulb overlays follow their light's colour
	PscBackglassMirror ' backglass bulbs follow their PSC proxy lights
	VLM_Update        ' baked lightmaps follow their light colour (30_ZVLM_Baked_Lighting.vbs)

End Sub

' Cor.Update used to run in a dedicated 10ms CorTimer (VPW default). A timer
' faster than the frame rate breaks VPX frame pacing (table audit warning),
' so it now runs once per frame in FrameTimer above. The CorTimer object is
' kept in the editor but disabled.
