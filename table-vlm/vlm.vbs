'*******************************************
'  Baked lighting: written by scripts/vlm/vlm_finish.py from the VLM bake, don't edit
'  Appended to the game script by vlm_assemble.py. See 30_ZVLM_Baked_Lighting.vbs.
'*******************************************
' VLM  Arrays - Start
' Arrays per baked part
Dim BP_ClearRamp: BP_ClearRamp=Array(BM_ClearRamp, LM_FL_bbl1_ClearRamp, LM_FL_bbl5_ClearRamp, LM_FL_bsl5_ClearRamp, LM_GI_gi006_ClearRamp, LM_GI_gi007_ClearRamp, LM_GI_gi008_ClearRamp, LM_GI_gi011_ClearRamp, LM_GI_gi012_ClearRamp, LM_GI_gi050_ClearRamp, LM_GI_gi053_ClearRamp, LM_GI_gi058_ClearRamp, LM_L_l61_ClearRamp, LM_L_l70_ClearRamp, LM_L_l71_ClearRamp)
Dim BP_DeanSign: BP_DeanSign=Array(BM_DeanSign, LM_FL_DeanLight1_DeanSign, LM_FL_DeanLight2_DeanSign, LM_FL_DeanLight3_DeanSign, LM_FL_DeanLight4_DeanSign, LM_FL_FL1_DeanSign, LM_FL_FL2_DeanSign, LM_FL_FL5_DeanSign, LM_FL_bbl1_DeanSign, LM_FL_bbl5_DeanSign, LM_GI_gi012_DeanSign, LM_GI_gi013_DeanSign, LM_GI_gi027_DeanSign, LM_GI_gi058_DeanSign)
Dim BP_FR_OrbitWall: BP_FR_OrbitWall=Array(BM_FR_OrbitWall, LM_FL_FL4_FR_OrbitWall, LM_FL_SSLight_FR_OrbitWall, LM_FL_bbl5_FR_OrbitWall, LM_GI_gi007_FR_OrbitWall, LM_GI_gi008_FR_OrbitWall, LM_GI_gi009_FR_OrbitWall, LM_GI_gi010_FR_OrbitWall, LM_GI_gi025_FR_OrbitWall, LM_GI_gi026_FR_OrbitWall, LM_GI_gi055_FR_OrbitWall, LM_GI_gi056_FR_OrbitWall, LM_GI_gi057_FR_OrbitWall, LM_L_l51_FR_OrbitWall, LM_L_l8_FR_OrbitWall, LM_L_l9_FR_OrbitWall)
Dim BP_FR_Wall012: BP_FR_Wall012=Array(BM_FR_Wall012, LM_FL_bbl1_FR_Wall012, LM_GI_gi013_FR_Wall012, LM_GI_gi014_FR_Wall012, LM_GI_gi027_FR_Wall012, LM_L_l52_FR_Wall012)
Dim BP_JessSign: BP_JessSign=Array(BM_JessSign, LM_FL_FL1_JessSign, LM_FL_FL2_JessSign, LM_FL_FL5_JessSign, LM_FL_JessLight1_JessSign, LM_FL_JessLight2_JessSign, LM_FL_JessLight3_JessSign, LM_FL_JessLight4_JessSign, LM_FL_bbl1_JessSign, LM_FL_bbl5_JessSign, LM_GI_gi012_JessSign, LM_GI_gi013_JessSign, LM_GI_gi026_JessSign, LM_GI_gi058_JessSign)
Dim BP_MV_ArmL: BP_MV_ArmL=Array(BM_MV_ArmL, LM_FL_FL2_MV_ArmL, LM_GI_gi019_MV_ArmL, LM_GI_gi020_MV_ArmL, LM_GI_gi021_MV_ArmL, LM_GI_gi022_MV_ArmL, LM_L_l31_MV_ArmL)
Dim BP_MV_ArmR: BP_MV_ArmR=Array(BM_MV_ArmR, LM_GI_gi015_MV_ArmR, LM_GI_gi016_MV_ArmR, LM_GI_gi017_MV_ArmR, LM_GI_gi018_MV_ArmR)
Dim BP_MV_ArmT: BP_MV_ArmT=Array(BM_MV_ArmT, LM_FL_FL5_MV_ArmT, LM_FL_bbl1_MV_ArmT, LM_FL_bbl5_MV_ArmT, LM_GI_gi058_MV_ArmT)
Dim BP_MV_DT1: BP_MV_DT1=Array(BM_MV_DT1, LM_FL_FL2_MV_DT1, LM_FL_FL4_MV_DT1, LM_FL_FL5_MV_DT1, LM_FL_bbl1_MV_DT1, LM_FL_bbl5_MV_DT1, LM_GI_gi008_MV_DT1, LM_GI_gi009_MV_DT1, LM_GI_gi010_MV_DT1, LM_GI_gi055_MV_DT1, LM_GI_gi056_MV_DT1, LM_GI_gi058_MV_DT1, LM_L_l60_MV_DT1)
Dim BP_MV_DT2: BP_MV_DT2=Array(BM_MV_DT2, LM_FL_FL1_MV_DT2, LM_FL_FL5_MV_DT2, LM_FL_bbl1_MV_DT2, LM_GI_gi012_MV_DT2, LM_GI_gi058_MV_DT2, LM_L_l57_MV_DT2)
Dim BP_MV_DT3: BP_MV_DT3=Array(BM_MV_DT3, LM_FL_FL1_MV_DT3, LM_FL_FL2_MV_DT3, LM_FL_FL5_MV_DT3, LM_FL_bbl1_MV_DT3, LM_FL_bbl5_MV_DT3, LM_GI_gi012_MV_DT3, LM_GI_gi013_MV_DT3, LM_GI_gi023_MV_DT3, LM_L_l58_MV_DT3, LM_L_l66_MV_DT3, LM_L_l67_MV_DT3, LM_L_l68_MV_DT3, LM_L_l69_MV_DT3, LM_L_l72_MV_DT3)
Dim BP_MV_DT4: BP_MV_DT4=Array(BM_MV_DT4, LM_FL_FL1_MV_DT4, LM_FL_FL2_MV_DT4, LM_FL_FL5_MV_DT4, LM_FL_bbl1_MV_DT4, LM_FL_bbl5_MV_DT4, LM_GI_gi022_MV_DT4, LM_GI_gi023_MV_DT4, LM_L_l21_MV_DT4, LM_L_l54_MV_DT4, LM_L_l58_MV_DT4, LM_L_l59_MV_DT4, LM_L_l72_MV_DT4)
Dim BP_MV_DT5: BP_MV_DT5=Array(BM_MV_DT5, LM_FL_FL1_MV_DT5, LM_FL_FL2_MV_DT5, LM_FL_FL5_MV_DT5, LM_FL_bbl1_MV_DT5, LM_FL_bbl5_MV_DT5, LM_GI_gi012_MV_DT5, LM_GI_gi022_MV_DT5, LM_GI_gi023_MV_DT5, LM_GI_gi058_MV_DT5, LM_L_l22_MV_DT5, LM_L_l58_MV_DT5, LM_L_l66_MV_DT5, LM_L_l72_MV_DT5)
Dim BP_MV_DT6: BP_MV_DT6=Array(BM_MV_DT6, LM_FL_FL2_MV_DT6, LM_FL_FL5_MV_DT6, LM_FL_bbl5_MV_DT6, LM_GI_gi012_MV_DT6, LM_GI_gi013_MV_DT6, LM_GI_gi015_MV_DT6, LM_GI_gi022_MV_DT6, LM_GI_gi027_MV_DT6, LM_GI_gi058_MV_DT6, LM_L_l23_MV_DT6, LM_L_l55_MV_DT6, LM_L_l56_MV_DT6, LM_L_l57_MV_DT6)
Dim BP_MV_DT7: BP_MV_DT7=Array(BM_MV_DT7, LM_FL_FL3_MV_DT7, LM_GI_gi013_MV_DT7, LM_GI_gi027_MV_DT7)
Dim BP_MV_DT8: BP_MV_DT8=Array(BM_MV_DT8, LM_FL_FL1_MV_DT8, LM_FL_FL4_MV_DT8, LM_GI_gi055_MV_DT8, LM_GI_gi056_MV_DT8, LM_GI_gi057_MV_DT8)
Dim BP_MV_DivOrbL: BP_MV_DivOrbL=Array(BM_MV_DivOrbL)
Dim BP_MV_DivOrbR: BP_MV_DivOrbR=Array(BM_MV_DivOrbR, LM_GI_gi050_MV_DivOrbR)
Dim BP_MV_DivRamp: BP_MV_DivRamp=Array(BM_MV_DivRamp, LM_FL_FL4_MV_DivRamp, LM_FL_bbl5_MV_DivRamp, LM_GI_gi055_MV_DivRamp)
Dim BP_MV_DivRamp2: BP_MV_DivRamp2=Array(BM_MV_DivRamp2, LM_FL_FL5_MV_DivRamp2, LM_FL_bbl1_MV_DivRamp2, LM_FL_bbl5_MV_DivRamp2, LM_GI_gi007_MV_DivRamp2, LM_GI_gi008_MV_DivRamp2, LM_GI_gi009_MV_DivRamp2, LM_GI_gi055_MV_DivRamp2, LM_GI_gi056_MV_DivRamp2, LM_L_l9_MV_DivRamp2)
Dim BP_MV_DivSkill: BP_MV_DivSkill=Array(BM_MV_DivSkill, LM_FL_Light007_MV_DivSkill, LM_FL_Light008_MV_DivSkill, LM_GI_gi054_MV_DivSkill, LM_GI_gi055_MV_DivSkill)
Dim BP_MV_GateLRamp: BP_MV_GateLRamp=Array(BM_MV_GateLRamp, LM_FL_FL1_MV_GateLRamp, LM_FL_FL5_MV_GateLRamp, LM_FL_JessLight1_MV_GateLRamp, LM_FL_JessLight2_MV_GateLRamp, LM_FL_JessLight3_MV_GateLRamp, LM_GI_gi026_MV_GateLRamp)
Dim BP_MV_GateOrb: BP_MV_GateOrb=Array(BM_MV_GateOrb, LM_GI_gi008_MV_GateOrb, LM_GI_gi009_MV_GateOrb)
Dim BP_MV_GateOrb2: BP_MV_GateOrb2=Array(BM_MV_GateOrb2, LM_FL_FL4_MV_GateOrb2, LM_FL_bbl5_MV_GateOrb2, LM_GI_gi007_MV_GateOrb2, LM_GI_gi008_MV_GateOrb2, LM_GI_gi009_MV_GateOrb2, LM_GI_gi050_MV_GateOrb2, LM_GI_gi055_MV_GateOrb2)
Dim BP_MV_GateRRamp: BP_MV_GateRRamp=Array(BM_MV_GateRRamp, LM_FL_bbl5_MV_GateRRamp, LM_GI_gi012_MV_GateRRamp, LM_GI_gi058_MV_GateRRamp)
Dim BP_MV_LFlip: BP_MV_LFlip=Array(BM_MV_LFlip, LM_GI_gi019_MV_LFlip, LM_GI_gi021_MV_LFlip)
Dim BP_MV_LFlip2: BP_MV_LFlip2=Array(BM_MV_LFlip2, LM_FL_FL1_MV_LFlip2, LM_FL_bbl5_MV_LFlip2, LM_GI_gi023_MV_LFlip2, LM_GI_gi024_MV_LFlip2, LM_GI_gi025_MV_LFlip2)
Dim BP_MV_RFlip: BP_MV_RFlip=Array(BM_MV_RFlip, LM_GI_gi016_MV_RFlip, LM_GI_gi018_MV_RFlip)
Dim BP_MV_Ring1: BP_MV_Ring1=Array(BM_MV_Ring1, LM_FL_FL5_MV_Ring1, LM_FL_bbl1_MV_Ring1, LM_FL_bbl5_MV_Ring1, LM_FL_bsl1_MV_Ring1, LM_GI_gi007_MV_Ring1, LM_GI_gi008_MV_Ring1, LM_GI_gi058_MV_Ring1)
Dim BP_MV_Ring5: BP_MV_Ring5=Array(BM_MV_Ring5, LM_FL_FL5_MV_Ring5, LM_FL_bbl1_MV_Ring5, LM_FL_bbl5_MV_Ring5, LM_FL_bsl5_MV_Ring5, LM_GI_gi006_MV_Ring5, LM_GI_gi007_MV_Ring5, LM_GI_gi008_MV_Ring5, LM_GI_gi011_MV_Ring5, LM_GI_gi053_MV_Ring5)
Dim BP_MV_Ro7: BP_MV_Ro7=Array(BM_MV_Ro7, LM_FL_FL4_MV_Ro7, LM_FL_bbl1_MV_Ro7, LM_FL_bsl5_MV_Ro7, LM_GI_gi006_MV_Ro7, LM_GI_gi007_MV_Ro7, LM_GI_gi008_MV_Ro7, LM_L_l7_MV_Ro7)
Dim BP_MV_Ro8: BP_MV_Ro8=Array(BM_MV_Ro8, LM_FL_FL4_MV_Ro8, LM_FL_bbl5_MV_Ro8, LM_GI_gi007_MV_Ro8, LM_GI_gi008_MV_Ro8, LM_GI_gi009_MV_Ro8)
Dim BP_MV_Ro9: BP_MV_Ro9=Array(BM_MV_Ro9, LM_FL_bbl5_MV_Ro9, LM_GI_gi008_MV_Ro9, LM_GI_gi009_MV_Ro9, LM_GI_gi055_MV_Ro9, LM_L_l9_MV_Ro9)
Dim BP_MV_RoLIn: BP_MV_RoLIn=Array(BM_MV_RoLIn, LM_GI_gi019_MV_RoLIn, LM_GI_gi020_MV_RoLIn, LM_GI_gi021_MV_RoLIn, LM_GI_gi022_MV_RoLIn, LM_L_l63_MV_RoLIn)
Dim BP_MV_RoLOrb: BP_MV_RoLOrb=Array(BM_MV_RoLOrb, LM_GI_gi057_MV_RoLOrb)
Dim BP_MV_RoLOrbHi: BP_MV_RoLOrbHi=Array(BM_MV_RoLOrbHi, LM_FL_FL4_MV_RoLOrbHi, LM_GI_gi055_MV_RoLOrbHi)
Dim BP_MV_RoLOut: BP_MV_RoLOut=Array(BM_MV_RoLOut, LM_FL_bbl5_MV_RoLOut, LM_GI_gi019_MV_RoLOut, LM_GI_gi020_MV_RoLOut, LM_GI_gi021_MV_RoLOut, LM_GI_gi022_MV_RoLOut, LM_L_l62_MV_RoLOut)
Dim BP_MV_RoRIn: BP_MV_RoRIn=Array(BM_MV_RoRIn, LM_FL_FL2_MV_RoRIn, LM_GI_gi014_MV_RoRIn, LM_GI_gi015_MV_RoRIn, LM_GI_gi016_MV_RoRIn, LM_GI_gi017_MV_RoRIn, LM_GI_gi018_MV_RoRIn, LM_L_l64_MV_RoRIn)
Dim BP_MV_RoROrb: BP_MV_RoROrb=Array(BM_MV_RoROrb, LM_GI_gi013_MV_RoROrb, LM_GI_gi027_MV_RoROrb)
Dim BP_MV_RoROrbHi: BP_MV_RoROrbHi=Array(BM_MV_RoROrbHi, LM_FL_SSLight_MV_RoROrbHi)
Dim BP_MV_RoROut: BP_MV_RoROut=Array(BM_MV_RoROut, LM_GI_gi015_MV_RoROut, LM_GI_gi016_MV_RoROut, LM_GI_gi017_MV_RoROut, LM_L_l65_MV_RoROut)
Dim BP_MV_RubL1: BP_MV_RubL1=Array(BM_MV_RubL1, LM_FL_FL2_MV_RubL1, LM_GI_gi019_MV_RubL1, LM_GI_gi020_MV_RubL1, LM_GI_gi021_MV_RubL1, LM_GI_gi022_MV_RubL1, LM_GI_gi023_MV_RubL1, LM_L_l31_MV_RubL1, LM_L_l63_MV_RubL1)
Dim BP_MV_RubL2: BP_MV_RubL2=Array(BM_MV_RubL2, LM_FL_FL2_MV_RubL2, LM_GI_gi016_MV_RubL2, LM_GI_gi019_MV_RubL2, LM_GI_gi020_MV_RubL2, LM_GI_gi021_MV_RubL2, LM_GI_gi022_MV_RubL2, LM_GI_gi023_MV_RubL2, LM_L_l31_MV_RubL2, LM_L_l63_MV_RubL2)
Dim BP_MV_RubR1: BP_MV_RubR1=Array(BM_MV_RubR1, LM_FL_FL2_MV_RubR1, LM_GI_gi015_MV_RubR1, LM_GI_gi016_MV_RubR1, LM_GI_gi017_MV_RubR1, LM_GI_gi018_MV_RubR1, LM_L_l27_MV_RubR1, LM_L_l34_MV_RubR1)
Dim BP_MV_RubR2: BP_MV_RubR2=Array(BM_MV_RubR2, LM_FL_FL2_MV_RubR2, LM_GI_gi015_MV_RubR2, LM_GI_gi016_MV_RubR2, LM_GI_gi017_MV_RubR2, LM_GI_gi018_MV_RubR2, LM_L_l34_MV_RubR2, LM_L_l64_MV_RubR2)
Dim BP_MV_RubT1: BP_MV_RubT1=Array(BM_MV_RubT1, LM_FL_FL1_MV_RubT1, LM_FL_FL5_MV_RubT1, LM_FL_bbl1_MV_RubT1, LM_FL_bbl5_MV_RubT1, LM_GI_gi006_MV_RubT1, LM_GI_gi012_MV_RubT1, LM_GI_gi058_MV_RubT1)
Dim BP_MV_RubT2: BP_MV_RubT2=Array(BM_MV_RubT2, LM_FL_FL1_MV_RubT2, LM_FL_FL5_MV_RubT2, LM_FL_bbl1_MV_RubT2, LM_FL_bbl5_MV_RubT2, LM_GI_gi006_MV_RubT2, LM_GI_gi012_MV_RubT2, LM_GI_gi058_MV_RubT2)
Dim BP_MV_SpinL: BP_MV_SpinL=Array(BM_MV_SpinL, LM_FL_FL1_MV_SpinL, LM_GI_gi010_MV_SpinL, LM_GI_gi026_MV_SpinL, LM_GI_gi057_MV_SpinL)
Dim BP_MV_SpinLB: BP_MV_SpinLB=Array(BM_MV_SpinLB, LM_FL_FL1_MV_SpinLB, LM_GI_gi057_MV_SpinLB)
Dim BP_MV_SpinR: BP_MV_SpinR=Array(BM_MV_SpinR, LM_FL_FL2_MV_SpinR, LM_FL_bbl1_MV_SpinR, LM_GI_gi012_MV_SpinR, LM_GI_gi013_MV_SpinR, LM_GI_gi014_MV_SpinR, LM_GI_gi027_MV_SpinR, LM_GI_gi058_MV_SpinR)
Dim BP_MV_SpinRB: BP_MV_SpinRB=Array(BM_MV_SpinRB, LM_FL_FL2_MV_SpinRB, LM_GI_gi012_MV_SpinRB, LM_GI_gi013_MV_SpinRB, LM_GI_gi014_MV_SpinRB, LM_GI_gi027_MV_SpinRB, LM_GI_gi058_MV_SpinRB)
Dim BP_MV_T11: BP_MV_T11=Array(BM_MV_T11, LM_FL_FL1_MV_T11, LM_FL_bbl5_MV_T11, LM_GI_gi023_MV_T11, LM_GI_gi024_MV_T11, LM_L_l11_MV_T11, LM_L_l12_MV_T11)
Dim BP_MV_T12: BP_MV_T12=Array(BM_MV_T12, LM_FL_FL1_MV_T12, LM_FL_bbl5_MV_T12, LM_GI_gi023_MV_T12, LM_GI_gi024_MV_T12, LM_L_l11_MV_T12, LM_L_l12_MV_T12, LM_L_l13_MV_T12)
Dim BP_MV_T13: BP_MV_T13=Array(BM_MV_T13, LM_FL_bbl5_MV_T13, LM_GI_gi023_MV_T13, LM_GI_gi024_MV_T13, LM_L_l12_MV_T13, LM_L_l13_MV_T13, LM_L_l14_MV_T13)
Dim BP_MV_T14: BP_MV_T14=Array(BM_MV_T14, LM_GI_gi021_MV_T14, LM_GI_gi022_MV_T14, LM_GI_gi023_MV_T14, LM_GI_gi024_MV_T14, LM_L_l13_MV_T14, LM_L_l14_MV_T14)
Dim BP_MV_T15: BP_MV_T15=Array(BM_MV_T15, LM_FL_FL1_MV_T15, LM_GI_gi013_MV_T15, LM_GI_gi014_MV_T15, LM_GI_gi015_MV_T15, LM_GI_gi027_MV_T15, LM_L_l15_MV_T15)
Dim BP_MV_T16: BP_MV_T16=Array(BM_MV_T16, LM_FL_FL1_MV_T16, LM_GI_gi013_MV_T16, LM_GI_gi014_MV_T16, LM_GI_gi015_MV_T16, LM_GI_gi027_MV_T16, LM_L_l16_MV_T16)
Dim BP_MV_T17: BP_MV_T17=Array(BM_MV_T17, LM_GI_gi013_MV_T17, LM_GI_gi014_MV_T17, LM_GI_gi015_MV_T17, LM_GI_gi027_MV_T17, LM_L_l17_MV_T17)
Dim BP_MV_T18: BP_MV_T18=Array(BM_MV_T18, LM_GI_gi013_MV_T18, LM_GI_gi014_MV_T18, LM_GI_gi015_MV_T18, LM_GI_gi027_MV_T18, LM_L_l18_MV_T18)
Dim BP_MV_THid1: BP_MV_THid1=Array(BM_MV_THid1, LM_FL_FL1_MV_THid1, LM_FL_FL5_MV_THid1, LM_FL_bbl1_MV_THid1, LM_FL_bbl5_MV_THid1, LM_FL_bsl5_MV_THid1, LM_GI_gi008_MV_THid1, LM_GI_gi009_MV_THid1, LM_GI_gi027_MV_THid1, LM_GI_gi058_MV_THid1, LM_L_l61_MV_THid1, LM_L_l70_MV_THid1, LM_L_l71_MV_THid1)
Dim BP_MV_THid2: BP_MV_THid2=Array(BM_MV_THid2, LM_FL_FL1_MV_THid2, LM_FL_FL5_MV_THid2, LM_FL_bbl1_MV_THid2, LM_FL_bbl5_MV_THid2, LM_FL_bsl5_MV_THid2, LM_GI_gi006_MV_THid2, LM_GI_gi008_MV_THid2, LM_GI_gi009_MV_THid2, LM_L_l61_MV_THid2, LM_L_l71_MV_THid2)
Dim BP_MV_TRamp1: BP_MV_TRamp1=Array(BM_MV_TRamp1, LM_FL_FL1_MV_TRamp1, LM_FL_FL2_MV_TRamp1, LM_FL_FL5_MV_TRamp1, LM_FL_bbl1_MV_TRamp1, LM_FL_bbl5_MV_TRamp1, LM_GI_gi012_MV_TRamp1, LM_GI_gi013_MV_TRamp1, LM_GI_gi023_MV_TRamp1, LM_GI_gi058_MV_TRamp1, LM_L_l55_MV_TRamp1, LM_L_l66_MV_TRamp1, LM_L_l67_MV_TRamp1, LM_L_l68_MV_TRamp1)
Dim BP_MV_TRamp2: BP_MV_TRamp2=Array(BM_MV_TRamp2, LM_FL_FL1_MV_TRamp2, LM_FL_FL2_MV_TRamp2, LM_FL_FL5_MV_TRamp2, LM_FL_bbl1_MV_TRamp2, LM_FL_bbl5_MV_TRamp2, LM_GI_gi012_MV_TRamp2, LM_GI_gi013_MV_TRamp2, LM_GI_gi023_MV_TRamp2, LM_GI_gi058_MV_TRamp2, LM_L_l66_MV_TRamp2, LM_L_l67_MV_TRamp2, LM_L_l68_MV_TRamp2, LM_L_l69_MV_TRamp2)
Dim BP_MV_TRamp3: BP_MV_TRamp3=Array(BM_MV_TRamp3, LM_FL_FL1_MV_TRamp3, LM_FL_FL2_MV_TRamp3, LM_FL_FL5_MV_TRamp3, LM_FL_bbl1_MV_TRamp3, LM_FL_bbl5_MV_TRamp3, LM_GI_gi012_MV_TRamp3, LM_GI_gi013_MV_TRamp3, LM_GI_gi058_MV_TRamp3, LM_L_l67_MV_TRamp3, LM_L_l68_MV_TRamp3, LM_L_l69_MV_TRamp3)
Dim BP_MV_TRamp4: BP_MV_TRamp4=Array(BM_MV_TRamp4, LM_FL_FL1_MV_TRamp4, LM_FL_FL2_MV_TRamp4, LM_FL_FL5_MV_TRamp4, LM_FL_bbl1_MV_TRamp4, LM_FL_bbl5_MV_TRamp4, LM_GI_gi012_MV_TRamp4, LM_GI_gi058_MV_TRamp4, LM_L_l67_MV_TRamp4, LM_L_l68_MV_TRamp4, LM_L_l69_MV_TRamp4)
Dim BP_Overlay: BP_Overlay=Array(BM_Overlay, LM_FL_FL1_Overlay, LM_FL_FL2_Overlay, LM_FL_FL3_Overlay, LM_FL_FL4_Overlay, LM_FL_FL5_Overlay, LM_FL_Light001_Overlay, LM_FL_Light002_Overlay, LM_FL_Light003_Overlay, LM_FL_Light004_Overlay, LM_FL_Light005_Overlay, LM_FL_Light006_Overlay, LM_FL_Light007_Overlay, LM_FL_Light008_Overlay, LM_FL_Light009_Overlay, LM_FL_Light010_Overlay, LM_FL_Light011_Overlay, LM_FL_Light012_Overlay, LM_FL_SSLight_Overlay, LM_FL_bbl1_Overlay, LM_FL_bbl5_Overlay, LM_FL_bsl5_Overlay, LM_GI_gi006_Overlay, LM_GI_gi007_Overlay, LM_GI_gi008_Overlay, LM_GI_gi009_Overlay, LM_GI_gi010_Overlay, LM_GI_gi011_Overlay, LM_GI_gi012_Overlay, LM_GI_gi013_Overlay, LM_GI_gi014_Overlay, LM_GI_gi015_Overlay, LM_GI_gi016_Overlay, LM_GI_gi017_Overlay, LM_GI_gi018_Overlay, LM_GI_gi019_Overlay, LM_GI_gi020_Overlay, LM_GI_gi021_Overlay, LM_GI_gi022_Overlay, LM_GI_gi023_Overlay, LM_GI_gi024_Overlay, LM_GI_gi025_Overlay, LM_GI_gi026_Overlay, LM_GI_gi027_Overlay, LM_GI_gi050_Overlay, LM_GI_gi053_Overlay, _
	LM_GI_gi054_Overlay, LM_GI_gi055_Overlay, LM_GI_gi056_Overlay, LM_GI_gi057_Overlay, LM_GI_gi058_Overlay, LM_L_l11_Overlay, LM_L_l51_Overlay, LM_L_l52_Overlay, LM_L_l7_Overlay)
Dim BP_Parts: BP_Parts=Array(BM_Parts, LM_FL_DeanLight1_Parts, LM_FL_DeanLight2_Parts, LM_FL_DeanLight3_Parts, LM_FL_DeanLight4_Parts, LM_FL_FL1_Parts, LM_FL_FL2_Parts, LM_FL_FL3_Parts, LM_FL_FL4_Parts, LM_FL_FL5_Parts, LM_FL_JessLight1_Parts, LM_FL_JessLight2_Parts, LM_FL_JessLight3_Parts, LM_FL_JessLight4_Parts, LM_FL_Light001_Parts, LM_FL_Light002_Parts, LM_FL_Light003_Parts, LM_FL_Light004_Parts, LM_FL_Light005_Parts, LM_FL_Light006_Parts, LM_FL_Light007_Parts, LM_FL_Light008_Parts, LM_FL_Light009_Parts, LM_FL_Light010_Parts, LM_FL_Light011_Parts, LM_FL_Light012_Parts, LM_FL_SSLight_Parts, LM_FL_bbl1_Parts, LM_FL_bbl5_Parts, LM_FL_bsl1_Parts, LM_FL_bsl5_Parts, LM_GI_gi006_Parts, LM_GI_gi007_Parts, LM_GI_gi008_Parts, LM_GI_gi009_Parts, LM_GI_gi010_Parts, LM_GI_gi011_Parts, LM_GI_gi012_Parts, LM_GI_gi013_Parts, LM_GI_gi014_Parts, LM_GI_gi015_Parts, LM_GI_gi016_Parts, LM_GI_gi017_Parts, LM_GI_gi018_Parts, LM_GI_gi019_Parts, LM_GI_gi020_Parts, LM_GI_gi021_Parts, LM_GI_gi022_Parts, LM_GI_gi023_Parts, _
	LM_GI_gi024_Parts, LM_GI_gi025_Parts, LM_GI_gi026_Parts, LM_GI_gi027_Parts, LM_GI_gi050_Parts, LM_GI_gi053_Parts, LM_GI_gi054_Parts, LM_GI_gi055_Parts, LM_GI_gi056_Parts, LM_GI_gi057_Parts, LM_GI_gi058_Parts, LM_L_l11_Parts, LM_L_l12_Parts, LM_L_l13_Parts, LM_L_l14_Parts, LM_L_l15_Parts, LM_L_l16_Parts, LM_L_l17_Parts, LM_L_l18_Parts, LM_L_l1_Parts, LM_L_l21_Parts, LM_L_l22_Parts, LM_L_l23_Parts, LM_L_l24_Parts, LM_L_l25_Parts, LM_L_l26_Parts, LM_L_l27_Parts, LM_L_l31_Parts, LM_L_l32_Parts, LM_L_l33_Parts, LM_L_l34_Parts, LM_L_l51_Parts, LM_L_l52_Parts, LM_L_l53_Parts, LM_L_l55_Parts, LM_L_l56_Parts, LM_L_l57_Parts, LM_L_l59_Parts, LM_L_l60_Parts, LM_L_l61_Parts, LM_L_l62_Parts, LM_L_l63_Parts, LM_L_l64_Parts, LM_L_l65_Parts, LM_L_l66_Parts, LM_L_l67_Parts, LM_L_l69_Parts, LM_L_l70_Parts, LM_L_l71_Parts, LM_L_l72_Parts, LM_L_l7_Parts, LM_L_l8_Parts, LM_L_l9_Parts)
Dim BP_PinkRamp: BP_PinkRamp=Array(BM_PinkRamp, LM_FL_FL1_PinkRamp, LM_FL_FL4_PinkRamp, LM_FL_FL5_PinkRamp, LM_FL_JessLight1_PinkRamp, LM_FL_JessLight2_PinkRamp, LM_FL_JessLight3_PinkRamp, LM_FL_JessLight4_PinkRamp, LM_FL_Light001_PinkRamp, LM_FL_Light002_PinkRamp, LM_FL_Light003_PinkRamp, LM_FL_Light004_PinkRamp, LM_FL_bbl1_PinkRamp, LM_FL_bbl5_PinkRamp, LM_GI_gi006_PinkRamp, LM_GI_gi007_PinkRamp, LM_GI_gi008_PinkRamp, LM_GI_gi009_PinkRamp, LM_GI_gi010_PinkRamp, LM_GI_gi012_PinkRamp, LM_GI_gi026_PinkRamp, LM_GI_gi050_PinkRamp, LM_GI_gi055_PinkRamp, LM_GI_gi056_PinkRamp, LM_GI_gi057_PinkRamp, LM_GI_gi058_PinkRamp, LM_L_l51_PinkRamp, LM_L_l53_PinkRamp, LM_L_l9_PinkRamp)
Dim BP_Playfield: BP_Playfield=Array(BM_Playfield, LM_FL_FL1_Playfield, LM_FL_FL2_Playfield, LM_FL_FL3_Playfield, LM_FL_FL4_Playfield, LM_FL_FL5_Playfield, LM_FL_Light001_Playfield, LM_FL_Light002_Playfield, LM_FL_Light003_Playfield, LM_FL_Light004_Playfield, LM_FL_Light005_Playfield, LM_FL_Light006_Playfield, LM_FL_Light007_Playfield, LM_FL_Light008_Playfield, LM_FL_Light009_Playfield, LM_FL_Light010_Playfield, LM_FL_Light011_Playfield, LM_FL_Light012_Playfield, LM_FL_SSLight_Playfield, LM_FL_bbl1_Playfield, LM_FL_bbl5_Playfield, LM_FL_bsl1_Playfield, LM_FL_bsl5_Playfield, LM_GI_gi006_Playfield, LM_GI_gi007_Playfield, LM_GI_gi008_Playfield, LM_GI_gi009_Playfield, LM_GI_gi010_Playfield, LM_GI_gi011_Playfield, LM_GI_gi012_Playfield, LM_GI_gi013_Playfield, LM_GI_gi014_Playfield, LM_GI_gi015_Playfield, LM_GI_gi016_Playfield, LM_GI_gi017_Playfield, LM_GI_gi018_Playfield, LM_GI_gi019_Playfield, LM_GI_gi020_Playfield, LM_GI_gi021_Playfield, LM_GI_gi022_Playfield, LM_GI_gi023_Playfield, LM_GI_gi024_Playfield, _
	LM_GI_gi025_Playfield, LM_GI_gi026_Playfield, LM_GI_gi027_Playfield, LM_GI_gi050_Playfield, LM_GI_gi053_Playfield, LM_GI_gi054_Playfield, LM_GI_gi055_Playfield, LM_GI_gi056_Playfield, LM_GI_gi057_Playfield, LM_GI_gi058_Playfield, LM_L_l11_Playfield, LM_L_l12_Playfield, LM_L_l13_Playfield, LM_L_l14_Playfield, LM_L_l15_Playfield, LM_L_l16_Playfield, LM_L_l17_Playfield, LM_L_l18_Playfield, LM_L_l1_Playfield, LM_L_l21_Playfield, LM_L_l22_Playfield, LM_L_l23_Playfield, LM_L_l24_Playfield, LM_L_l25_Playfield, LM_L_l26_Playfield, LM_L_l27_Playfield, LM_L_l28_Playfield, LM_L_l31_Playfield, LM_L_l32_Playfield, LM_L_l33_Playfield, LM_L_l34_Playfield, LM_L_l51_Playfield, LM_L_l52_Playfield, LM_L_l53_Playfield, LM_L_l54_Playfield, LM_L_l55_Playfield, LM_L_l56_Playfield, LM_L_l57_Playfield, LM_L_l58_Playfield, LM_L_l59_Playfield, LM_L_l60_Playfield, LM_L_l61_Playfield, LM_L_l62_Playfield, LM_L_l63_Playfield, LM_L_l64_Playfield, LM_L_l65_Playfield, LM_L_l66_Playfield, LM_L_l67_Playfield, LM_L_l68_Playfield, _
	LM_L_l69_Playfield, LM_L_l70_Playfield, LM_L_l71_Playfield, LM_L_l72_Playfield, LM_L_l7_Playfield, LM_L_l8_Playfield, LM_L_l9_Playfield)
Dim BP_Scoop: BP_Scoop=Array(BM_Scoop, LM_FL_FL5_Scoop, LM_GI_gi010_Scoop, LM_GI_gi026_Scoop, LM_GI_gi057_Scoop)
Dim BP_UnderPF: BP_UnderPF=Array(BM_UnderPF, LM_FL_DeanLight1_UnderPF, LM_FL_DeanLight2_UnderPF, LM_FL_FL1_UnderPF, LM_FL_FL2_UnderPF, LM_FL_FL4_UnderPF, LM_FL_FL5_UnderPF, LM_FL_bbl1_UnderPF, LM_FL_bbl5_UnderPF, LM_FL_bsl1_UnderPF, LM_FL_bsl5_UnderPF, LM_GI_gi006_UnderPF, LM_GI_gi007_UnderPF, LM_GI_gi008_UnderPF, LM_GI_gi009_UnderPF, LM_GI_gi010_UnderPF, LM_GI_gi012_UnderPF, LM_GI_gi013_UnderPF, LM_GI_gi014_UnderPF, LM_GI_gi015_UnderPF, LM_GI_gi016_UnderPF, LM_GI_gi017_UnderPF, LM_GI_gi018_UnderPF, LM_GI_gi019_UnderPF, LM_GI_gi020_UnderPF, LM_GI_gi021_UnderPF, LM_GI_gi022_UnderPF, LM_GI_gi023_UnderPF, LM_GI_gi024_UnderPF, LM_GI_gi026_UnderPF, LM_GI_gi027_UnderPF, LM_GI_gi050_UnderPF, LM_GI_gi055_UnderPF, LM_GI_gi056_UnderPF, LM_GI_gi057_UnderPF, LM_GI_gi058_UnderPF, LM_L_l11_UnderPF, LM_L_l12_UnderPF, LM_L_l13_UnderPF, LM_L_l14_UnderPF, LM_L_l15_UnderPF, LM_L_l16_UnderPF, LM_L_l17_UnderPF, LM_L_l18_UnderPF, LM_L_l1_UnderPF, LM_L_l21_UnderPF, LM_L_l22_UnderPF, LM_L_l23_UnderPF, LM_L_l24_UnderPF, _
	LM_L_l25_UnderPF, LM_L_l26_UnderPF, LM_L_l27_UnderPF, LM_L_l28_UnderPF, LM_L_l31_UnderPF, LM_L_l32_UnderPF, LM_L_l33_UnderPF, LM_L_l34_UnderPF, LM_L_l51_UnderPF, LM_L_l52_UnderPF, LM_L_l53_UnderPF, LM_L_l54_UnderPF, LM_L_l55_UnderPF, LM_L_l56_UnderPF, LM_L_l57_UnderPF, LM_L_l58_UnderPF, LM_L_l59_UnderPF, LM_L_l60_UnderPF, LM_L_l61_UnderPF, LM_L_l62_UnderPF, LM_L_l63_UnderPF, LM_L_l64_UnderPF, LM_L_l65_UnderPF, LM_L_l66_UnderPF, LM_L_l67_UnderPF, LM_L_l68_UnderPF, LM_L_l69_UnderPF, LM_L_l70_UnderPF, LM_L_l71_UnderPF, LM_L_l72_UnderPF, LM_L_l7_UnderPF, LM_L_l8_UnderPF, LM_L_l9_UnderPF)
' Arrays per lighting scenario
Dim BL_FL_DeanLight1: BL_FL_DeanLight1=Array(LM_FL_DeanLight1_DeanSign, LM_FL_DeanLight1_Parts, LM_FL_DeanLight1_UnderPF)
Dim BL_FL_DeanLight2: BL_FL_DeanLight2=Array(LM_FL_DeanLight2_DeanSign, LM_FL_DeanLight2_Parts, LM_FL_DeanLight2_UnderPF)
Dim BL_FL_DeanLight3: BL_FL_DeanLight3=Array(LM_FL_DeanLight3_DeanSign, LM_FL_DeanLight3_Parts)
Dim BL_FL_DeanLight4: BL_FL_DeanLight4=Array(LM_FL_DeanLight4_DeanSign, LM_FL_DeanLight4_Parts)
Dim BL_FL_FL1: BL_FL_FL1=Array(LM_FL_FL1_DeanSign, LM_FL_FL1_JessSign, LM_FL_FL1_MV_DT2, LM_FL_FL1_MV_DT3, LM_FL_FL1_MV_DT4, LM_FL_FL1_MV_DT5, LM_FL_FL1_MV_DT8, LM_FL_FL1_MV_GateLRamp, LM_FL_FL1_MV_LFlip2, LM_FL_FL1_MV_RubT1, LM_FL_FL1_MV_RubT2, LM_FL_FL1_MV_SpinL, LM_FL_FL1_MV_SpinLB, LM_FL_FL1_MV_T11, LM_FL_FL1_MV_T12, LM_FL_FL1_MV_T15, LM_FL_FL1_MV_T16, LM_FL_FL1_MV_THid1, LM_FL_FL1_MV_THid2, LM_FL_FL1_MV_TRamp1, LM_FL_FL1_MV_TRamp2, LM_FL_FL1_MV_TRamp3, LM_FL_FL1_MV_TRamp4, LM_FL_FL1_Overlay, LM_FL_FL1_Parts, LM_FL_FL1_PinkRamp, LM_FL_FL1_Playfield, LM_FL_FL1_UnderPF)
Dim BL_FL_FL2: BL_FL_FL2=Array(LM_FL_FL2_DeanSign, LM_FL_FL2_JessSign, LM_FL_FL2_MV_ArmL, LM_FL_FL2_MV_DT1, LM_FL_FL2_MV_DT3, LM_FL_FL2_MV_DT4, LM_FL_FL2_MV_DT5, LM_FL_FL2_MV_DT6, LM_FL_FL2_MV_RoRIn, LM_FL_FL2_MV_RubL1, LM_FL_FL2_MV_RubL2, LM_FL_FL2_MV_RubR1, LM_FL_FL2_MV_RubR2, LM_FL_FL2_MV_SpinR, LM_FL_FL2_MV_SpinRB, LM_FL_FL2_MV_TRamp1, LM_FL_FL2_MV_TRamp2, LM_FL_FL2_MV_TRamp3, LM_FL_FL2_MV_TRamp4, LM_FL_FL2_Overlay, LM_FL_FL2_Parts, LM_FL_FL2_Playfield, LM_FL_FL2_UnderPF)
Dim BL_FL_FL3: BL_FL_FL3=Array(LM_FL_FL3_MV_DT7, LM_FL_FL3_Overlay, LM_FL_FL3_Parts, LM_FL_FL3_Playfield)
Dim BL_FL_FL4: BL_FL_FL4=Array(LM_FL_FL4_FR_OrbitWall, LM_FL_FL4_MV_DT1, LM_FL_FL4_MV_DT8, LM_FL_FL4_MV_DivRamp, LM_FL_FL4_MV_GateOrb2, LM_FL_FL4_MV_Ro7, LM_FL_FL4_MV_Ro8, LM_FL_FL4_MV_RoLOrbHi, LM_FL_FL4_Overlay, LM_FL_FL4_Parts, LM_FL_FL4_PinkRamp, LM_FL_FL4_Playfield, LM_FL_FL4_UnderPF)
Dim BL_FL_FL5: BL_FL_FL5=Array(LM_FL_FL5_DeanSign, LM_FL_FL5_JessSign, LM_FL_FL5_MV_ArmT, LM_FL_FL5_MV_DT1, LM_FL_FL5_MV_DT2, LM_FL_FL5_MV_DT3, LM_FL_FL5_MV_DT4, LM_FL_FL5_MV_DT5, LM_FL_FL5_MV_DT6, LM_FL_FL5_MV_DivRamp2, LM_FL_FL5_MV_GateLRamp, LM_FL_FL5_MV_Ring1, LM_FL_FL5_MV_Ring5, LM_FL_FL5_MV_RubT1, LM_FL_FL5_MV_RubT2, LM_FL_FL5_MV_THid1, LM_FL_FL5_MV_THid2, LM_FL_FL5_MV_TRamp1, LM_FL_FL5_MV_TRamp2, LM_FL_FL5_MV_TRamp3, LM_FL_FL5_MV_TRamp4, LM_FL_FL5_Overlay, LM_FL_FL5_Parts, LM_FL_FL5_PinkRamp, LM_FL_FL5_Playfield, LM_FL_FL5_Scoop, LM_FL_FL5_UnderPF)
Dim BL_FL_JessLight1: BL_FL_JessLight1=Array(LM_FL_JessLight1_JessSign, LM_FL_JessLight1_MV_GateLRamp, LM_FL_JessLight1_Parts, LM_FL_JessLight1_PinkRamp)
Dim BL_FL_JessLight2: BL_FL_JessLight2=Array(LM_FL_JessLight2_JessSign, LM_FL_JessLight2_MV_GateLRamp, LM_FL_JessLight2_Parts, LM_FL_JessLight2_PinkRamp)
Dim BL_FL_JessLight3: BL_FL_JessLight3=Array(LM_FL_JessLight3_JessSign, LM_FL_JessLight3_MV_GateLRamp, LM_FL_JessLight3_Parts, LM_FL_JessLight3_PinkRamp)
Dim BL_FL_JessLight4: BL_FL_JessLight4=Array(LM_FL_JessLight4_JessSign, LM_FL_JessLight4_Parts, LM_FL_JessLight4_PinkRamp)
Dim BL_FL_Light001: BL_FL_Light001=Array(LM_FL_Light001_Overlay, LM_FL_Light001_Parts, LM_FL_Light001_PinkRamp, LM_FL_Light001_Playfield)
Dim BL_FL_Light002: BL_FL_Light002=Array(LM_FL_Light002_Overlay, LM_FL_Light002_Parts, LM_FL_Light002_PinkRamp, LM_FL_Light002_Playfield)
Dim BL_FL_Light003: BL_FL_Light003=Array(LM_FL_Light003_Overlay, LM_FL_Light003_Parts, LM_FL_Light003_PinkRamp, LM_FL_Light003_Playfield)
Dim BL_FL_Light004: BL_FL_Light004=Array(LM_FL_Light004_Overlay, LM_FL_Light004_Parts, LM_FL_Light004_PinkRamp, LM_FL_Light004_Playfield)
Dim BL_FL_Light005: BL_FL_Light005=Array(LM_FL_Light005_Overlay, LM_FL_Light005_Parts, LM_FL_Light005_Playfield)
Dim BL_FL_Light006: BL_FL_Light006=Array(LM_FL_Light006_Overlay, LM_FL_Light006_Parts, LM_FL_Light006_Playfield)
Dim BL_FL_Light007: BL_FL_Light007=Array(LM_FL_Light007_MV_DivSkill, LM_FL_Light007_Overlay, LM_FL_Light007_Parts, LM_FL_Light007_Playfield)
Dim BL_FL_Light008: BL_FL_Light008=Array(LM_FL_Light008_MV_DivSkill, LM_FL_Light008_Overlay, LM_FL_Light008_Parts, LM_FL_Light008_Playfield)
Dim BL_FL_Light009: BL_FL_Light009=Array(LM_FL_Light009_Overlay, LM_FL_Light009_Parts, LM_FL_Light009_Playfield)
Dim BL_FL_Light010: BL_FL_Light010=Array(LM_FL_Light010_Overlay, LM_FL_Light010_Parts, LM_FL_Light010_Playfield)
Dim BL_FL_Light011: BL_FL_Light011=Array(LM_FL_Light011_Overlay, LM_FL_Light011_Parts, LM_FL_Light011_Playfield)
Dim BL_FL_Light012: BL_FL_Light012=Array(LM_FL_Light012_Overlay, LM_FL_Light012_Parts, LM_FL_Light012_Playfield)
Dim BL_FL_SSLight: BL_FL_SSLight=Array(LM_FL_SSLight_FR_OrbitWall, LM_FL_SSLight_MV_RoROrbHi, LM_FL_SSLight_Overlay, LM_FL_SSLight_Parts, LM_FL_SSLight_Playfield)
Dim BL_FL_bbl1: BL_FL_bbl1=Array(LM_FL_bbl1_ClearRamp, LM_FL_bbl1_DeanSign, LM_FL_bbl1_FR_Wall012, LM_FL_bbl1_JessSign, LM_FL_bbl1_MV_ArmT, LM_FL_bbl1_MV_DT1, LM_FL_bbl1_MV_DT2, LM_FL_bbl1_MV_DT3, LM_FL_bbl1_MV_DT4, LM_FL_bbl1_MV_DT5, LM_FL_bbl1_MV_DivRamp2, LM_FL_bbl1_MV_Ring1, LM_FL_bbl1_MV_Ring5, LM_FL_bbl1_MV_Ro7, LM_FL_bbl1_MV_RubT1, LM_FL_bbl1_MV_RubT2, LM_FL_bbl1_MV_SpinR, LM_FL_bbl1_MV_THid1, LM_FL_bbl1_MV_THid2, LM_FL_bbl1_MV_TRamp1, LM_FL_bbl1_MV_TRamp2, LM_FL_bbl1_MV_TRamp3, LM_FL_bbl1_MV_TRamp4, LM_FL_bbl1_Overlay, LM_FL_bbl1_Parts, LM_FL_bbl1_PinkRamp, LM_FL_bbl1_Playfield, LM_FL_bbl1_UnderPF)
Dim BL_FL_bbl5: BL_FL_bbl5=Array(LM_FL_bbl5_ClearRamp, LM_FL_bbl5_DeanSign, LM_FL_bbl5_FR_OrbitWall, LM_FL_bbl5_JessSign, LM_FL_bbl5_MV_ArmT, LM_FL_bbl5_MV_DT1, LM_FL_bbl5_MV_DT3, LM_FL_bbl5_MV_DT4, LM_FL_bbl5_MV_DT5, LM_FL_bbl5_MV_DT6, LM_FL_bbl5_MV_DivRamp, LM_FL_bbl5_MV_DivRamp2, LM_FL_bbl5_MV_GateOrb2, LM_FL_bbl5_MV_GateRRamp, LM_FL_bbl5_MV_LFlip2, LM_FL_bbl5_MV_Ring1, LM_FL_bbl5_MV_Ring5, LM_FL_bbl5_MV_Ro8, LM_FL_bbl5_MV_Ro9, LM_FL_bbl5_MV_RoLOut, LM_FL_bbl5_MV_RubT1, LM_FL_bbl5_MV_RubT2, LM_FL_bbl5_MV_T11, LM_FL_bbl5_MV_T12, LM_FL_bbl5_MV_T13, LM_FL_bbl5_MV_THid1, LM_FL_bbl5_MV_THid2, LM_FL_bbl5_MV_TRamp1, LM_FL_bbl5_MV_TRamp2, LM_FL_bbl5_MV_TRamp3, LM_FL_bbl5_MV_TRamp4, LM_FL_bbl5_Overlay, LM_FL_bbl5_Parts, LM_FL_bbl5_PinkRamp, LM_FL_bbl5_Playfield, LM_FL_bbl5_UnderPF)
Dim BL_FL_bsl1: BL_FL_bsl1=Array(LM_FL_bsl1_MV_Ring1, LM_FL_bsl1_Parts, LM_FL_bsl1_Playfield, LM_FL_bsl1_UnderPF)
Dim BL_FL_bsl5: BL_FL_bsl5=Array(LM_FL_bsl5_ClearRamp, LM_FL_bsl5_MV_Ring5, LM_FL_bsl5_MV_Ro7, LM_FL_bsl5_MV_THid1, LM_FL_bsl5_MV_THid2, LM_FL_bsl5_Overlay, LM_FL_bsl5_Parts, LM_FL_bsl5_Playfield, LM_FL_bsl5_UnderPF)
Dim BL_GI_gi006: BL_GI_gi006=Array(LM_GI_gi006_ClearRamp, LM_GI_gi006_MV_Ring5, LM_GI_gi006_MV_Ro7, LM_GI_gi006_MV_RubT1, LM_GI_gi006_MV_RubT2, LM_GI_gi006_MV_THid2, LM_GI_gi006_Overlay, LM_GI_gi006_Parts, LM_GI_gi006_PinkRamp, LM_GI_gi006_Playfield, LM_GI_gi006_UnderPF)
Dim BL_GI_gi007: BL_GI_gi007=Array(LM_GI_gi007_ClearRamp, LM_GI_gi007_FR_OrbitWall, LM_GI_gi007_MV_DivRamp2, LM_GI_gi007_MV_GateOrb2, LM_GI_gi007_MV_Ring1, LM_GI_gi007_MV_Ring5, LM_GI_gi007_MV_Ro7, LM_GI_gi007_MV_Ro8, LM_GI_gi007_Overlay, LM_GI_gi007_Parts, LM_GI_gi007_PinkRamp, LM_GI_gi007_Playfield, LM_GI_gi007_UnderPF)
Dim BL_GI_gi008: BL_GI_gi008=Array(LM_GI_gi008_ClearRamp, LM_GI_gi008_FR_OrbitWall, LM_GI_gi008_MV_DT1, LM_GI_gi008_MV_DivRamp2, LM_GI_gi008_MV_GateOrb, LM_GI_gi008_MV_GateOrb2, LM_GI_gi008_MV_Ring1, LM_GI_gi008_MV_Ring5, LM_GI_gi008_MV_Ro7, LM_GI_gi008_MV_Ro8, LM_GI_gi008_MV_Ro9, LM_GI_gi008_MV_THid1, LM_GI_gi008_MV_THid2, LM_GI_gi008_Overlay, LM_GI_gi008_Parts, LM_GI_gi008_PinkRamp, LM_GI_gi008_Playfield, LM_GI_gi008_UnderPF)
Dim BL_GI_gi009: BL_GI_gi009=Array(LM_GI_gi009_FR_OrbitWall, LM_GI_gi009_MV_DT1, LM_GI_gi009_MV_DivRamp2, LM_GI_gi009_MV_GateOrb, LM_GI_gi009_MV_GateOrb2, LM_GI_gi009_MV_Ro8, LM_GI_gi009_MV_Ro9, LM_GI_gi009_MV_THid1, LM_GI_gi009_MV_THid2, LM_GI_gi009_Overlay, LM_GI_gi009_Parts, LM_GI_gi009_PinkRamp, LM_GI_gi009_Playfield, LM_GI_gi009_UnderPF)
Dim BL_GI_gi010: BL_GI_gi010=Array(LM_GI_gi010_FR_OrbitWall, LM_GI_gi010_MV_DT1, LM_GI_gi010_MV_SpinL, LM_GI_gi010_Overlay, LM_GI_gi010_Parts, LM_GI_gi010_PinkRamp, LM_GI_gi010_Playfield, LM_GI_gi010_Scoop, LM_GI_gi010_UnderPF)
Dim BL_GI_gi011: BL_GI_gi011=Array(LM_GI_gi011_ClearRamp, LM_GI_gi011_MV_Ring5, LM_GI_gi011_Overlay, LM_GI_gi011_Parts, LM_GI_gi011_Playfield)
Dim BL_GI_gi012: BL_GI_gi012=Array(LM_GI_gi012_ClearRamp, LM_GI_gi012_DeanSign, LM_GI_gi012_JessSign, LM_GI_gi012_MV_DT2, LM_GI_gi012_MV_DT3, LM_GI_gi012_MV_DT5, LM_GI_gi012_MV_DT6, LM_GI_gi012_MV_GateRRamp, LM_GI_gi012_MV_RubT1, LM_GI_gi012_MV_RubT2, LM_GI_gi012_MV_SpinR, LM_GI_gi012_MV_SpinRB, LM_GI_gi012_MV_TRamp1, LM_GI_gi012_MV_TRamp2, LM_GI_gi012_MV_TRamp3, LM_GI_gi012_MV_TRamp4, LM_GI_gi012_Overlay, LM_GI_gi012_Parts, LM_GI_gi012_PinkRamp, LM_GI_gi012_Playfield, LM_GI_gi012_UnderPF)
Dim BL_GI_gi013: BL_GI_gi013=Array(LM_GI_gi013_DeanSign, LM_GI_gi013_FR_Wall012, LM_GI_gi013_JessSign, LM_GI_gi013_MV_DT3, LM_GI_gi013_MV_DT6, LM_GI_gi013_MV_DT7, LM_GI_gi013_MV_RoROrb, LM_GI_gi013_MV_SpinR, LM_GI_gi013_MV_SpinRB, LM_GI_gi013_MV_T15, LM_GI_gi013_MV_T16, LM_GI_gi013_MV_T17, LM_GI_gi013_MV_T18, LM_GI_gi013_MV_TRamp1, LM_GI_gi013_MV_TRamp2, LM_GI_gi013_MV_TRamp3, LM_GI_gi013_Overlay, LM_GI_gi013_Parts, LM_GI_gi013_Playfield, LM_GI_gi013_UnderPF)
Dim BL_GI_gi014: BL_GI_gi014=Array(LM_GI_gi014_FR_Wall012, LM_GI_gi014_MV_RoRIn, LM_GI_gi014_MV_SpinR, LM_GI_gi014_MV_SpinRB, LM_GI_gi014_MV_T15, LM_GI_gi014_MV_T16, LM_GI_gi014_MV_T17, LM_GI_gi014_MV_T18, LM_GI_gi014_Overlay, LM_GI_gi014_Parts, LM_GI_gi014_Playfield, LM_GI_gi014_UnderPF)
Dim BL_GI_gi015: BL_GI_gi015=Array(LM_GI_gi015_MV_ArmR, LM_GI_gi015_MV_DT6, LM_GI_gi015_MV_RoRIn, LM_GI_gi015_MV_RoROut, LM_GI_gi015_MV_RubR1, LM_GI_gi015_MV_RubR2, LM_GI_gi015_MV_T15, LM_GI_gi015_MV_T16, LM_GI_gi015_MV_T17, LM_GI_gi015_MV_T18, LM_GI_gi015_Overlay, LM_GI_gi015_Parts, LM_GI_gi015_Playfield, LM_GI_gi015_UnderPF)
Dim BL_GI_gi016: BL_GI_gi016=Array(LM_GI_gi016_MV_ArmR, LM_GI_gi016_MV_RFlip, LM_GI_gi016_MV_RoRIn, LM_GI_gi016_MV_RoROut, LM_GI_gi016_MV_RubL2, LM_GI_gi016_MV_RubR1, LM_GI_gi016_MV_RubR2, LM_GI_gi016_Overlay, LM_GI_gi016_Parts, LM_GI_gi016_Playfield, LM_GI_gi016_UnderPF)
Dim BL_GI_gi017: BL_GI_gi017=Array(LM_GI_gi017_MV_ArmR, LM_GI_gi017_MV_RoRIn, LM_GI_gi017_MV_RoROut, LM_GI_gi017_MV_RubR1, LM_GI_gi017_MV_RubR2, LM_GI_gi017_Overlay, LM_GI_gi017_Parts, LM_GI_gi017_Playfield, LM_GI_gi017_UnderPF)
Dim BL_GI_gi018: BL_GI_gi018=Array(LM_GI_gi018_MV_ArmR, LM_GI_gi018_MV_RFlip, LM_GI_gi018_MV_RoRIn, LM_GI_gi018_MV_RubR1, LM_GI_gi018_MV_RubR2, LM_GI_gi018_Overlay, LM_GI_gi018_Parts, LM_GI_gi018_Playfield, LM_GI_gi018_UnderPF)
Dim BL_GI_gi019: BL_GI_gi019=Array(LM_GI_gi019_MV_ArmL, LM_GI_gi019_MV_LFlip, LM_GI_gi019_MV_RoLIn, LM_GI_gi019_MV_RoLOut, LM_GI_gi019_MV_RubL1, LM_GI_gi019_MV_RubL2, LM_GI_gi019_Overlay, LM_GI_gi019_Parts, LM_GI_gi019_Playfield, LM_GI_gi019_UnderPF)
Dim BL_GI_gi020: BL_GI_gi020=Array(LM_GI_gi020_MV_ArmL, LM_GI_gi020_MV_RoLIn, LM_GI_gi020_MV_RoLOut, LM_GI_gi020_MV_RubL1, LM_GI_gi020_MV_RubL2, LM_GI_gi020_Overlay, LM_GI_gi020_Parts, LM_GI_gi020_Playfield, LM_GI_gi020_UnderPF)
Dim BL_GI_gi021: BL_GI_gi021=Array(LM_GI_gi021_MV_ArmL, LM_GI_gi021_MV_LFlip, LM_GI_gi021_MV_RoLIn, LM_GI_gi021_MV_RoLOut, LM_GI_gi021_MV_RubL1, LM_GI_gi021_MV_RubL2, LM_GI_gi021_MV_T14, LM_GI_gi021_Overlay, LM_GI_gi021_Parts, LM_GI_gi021_Playfield, LM_GI_gi021_UnderPF)
Dim BL_GI_gi022: BL_GI_gi022=Array(LM_GI_gi022_MV_ArmL, LM_GI_gi022_MV_DT4, LM_GI_gi022_MV_DT5, LM_GI_gi022_MV_DT6, LM_GI_gi022_MV_RoLIn, LM_GI_gi022_MV_RoLOut, LM_GI_gi022_MV_RubL1, LM_GI_gi022_MV_RubL2, LM_GI_gi022_MV_T14, LM_GI_gi022_Overlay, LM_GI_gi022_Parts, LM_GI_gi022_Playfield, LM_GI_gi022_UnderPF)
Dim BL_GI_gi023: BL_GI_gi023=Array(LM_GI_gi023_MV_DT3, LM_GI_gi023_MV_DT4, LM_GI_gi023_MV_DT5, LM_GI_gi023_MV_LFlip2, LM_GI_gi023_MV_RubL1, LM_GI_gi023_MV_RubL2, LM_GI_gi023_MV_T11, LM_GI_gi023_MV_T12, LM_GI_gi023_MV_T13, LM_GI_gi023_MV_T14, LM_GI_gi023_MV_TRamp1, LM_GI_gi023_MV_TRamp2, LM_GI_gi023_Overlay, LM_GI_gi023_Parts, LM_GI_gi023_Playfield, LM_GI_gi023_UnderPF)
Dim BL_GI_gi024: BL_GI_gi024=Array(LM_GI_gi024_MV_LFlip2, LM_GI_gi024_MV_T11, LM_GI_gi024_MV_T12, LM_GI_gi024_MV_T13, LM_GI_gi024_MV_T14, LM_GI_gi024_Overlay, LM_GI_gi024_Parts, LM_GI_gi024_Playfield, LM_GI_gi024_UnderPF)
Dim BL_GI_gi025: BL_GI_gi025=Array(LM_GI_gi025_FR_OrbitWall, LM_GI_gi025_MV_LFlip2, LM_GI_gi025_Overlay, LM_GI_gi025_Parts, LM_GI_gi025_Playfield)
Dim BL_GI_gi026: BL_GI_gi026=Array(LM_GI_gi026_FR_OrbitWall, LM_GI_gi026_JessSign, LM_GI_gi026_MV_GateLRamp, LM_GI_gi026_MV_SpinL, LM_GI_gi026_Overlay, LM_GI_gi026_Parts, LM_GI_gi026_PinkRamp, LM_GI_gi026_Playfield, LM_GI_gi026_Scoop, LM_GI_gi026_UnderPF)
Dim BL_GI_gi027: BL_GI_gi027=Array(LM_GI_gi027_DeanSign, LM_GI_gi027_FR_Wall012, LM_GI_gi027_MV_DT6, LM_GI_gi027_MV_DT7, LM_GI_gi027_MV_RoROrb, LM_GI_gi027_MV_SpinR, LM_GI_gi027_MV_SpinRB, LM_GI_gi027_MV_T15, LM_GI_gi027_MV_T16, LM_GI_gi027_MV_T17, LM_GI_gi027_MV_T18, LM_GI_gi027_MV_THid1, LM_GI_gi027_Overlay, LM_GI_gi027_Parts, LM_GI_gi027_Playfield, LM_GI_gi027_UnderPF)
Dim BL_GI_gi050: BL_GI_gi050=Array(LM_GI_gi050_ClearRamp, LM_GI_gi050_MV_DivOrbR, LM_GI_gi050_MV_GateOrb2, LM_GI_gi050_Overlay, LM_GI_gi050_Parts, LM_GI_gi050_PinkRamp, LM_GI_gi050_Playfield, LM_GI_gi050_UnderPF)
Dim BL_GI_gi053: BL_GI_gi053=Array(LM_GI_gi053_ClearRamp, LM_GI_gi053_MV_Ring5, LM_GI_gi053_Overlay, LM_GI_gi053_Parts, LM_GI_gi053_Playfield)
Dim BL_GI_gi054: BL_GI_gi054=Array(LM_GI_gi054_MV_DivSkill, LM_GI_gi054_Overlay, LM_GI_gi054_Parts, LM_GI_gi054_Playfield)
Dim BL_GI_gi055: BL_GI_gi055=Array(LM_GI_gi055_FR_OrbitWall, LM_GI_gi055_MV_DT1, LM_GI_gi055_MV_DT8, LM_GI_gi055_MV_DivRamp, LM_GI_gi055_MV_DivRamp2, LM_GI_gi055_MV_DivSkill, LM_GI_gi055_MV_GateOrb2, LM_GI_gi055_MV_Ro9, LM_GI_gi055_MV_RoLOrbHi, LM_GI_gi055_Overlay, LM_GI_gi055_Parts, LM_GI_gi055_PinkRamp, LM_GI_gi055_Playfield, LM_GI_gi055_UnderPF)
Dim BL_GI_gi056: BL_GI_gi056=Array(LM_GI_gi056_FR_OrbitWall, LM_GI_gi056_MV_DT1, LM_GI_gi056_MV_DT8, LM_GI_gi056_MV_DivRamp2, LM_GI_gi056_Overlay, LM_GI_gi056_Parts, LM_GI_gi056_PinkRamp, LM_GI_gi056_Playfield, LM_GI_gi056_UnderPF)
Dim BL_GI_gi057: BL_GI_gi057=Array(LM_GI_gi057_FR_OrbitWall, LM_GI_gi057_MV_DT8, LM_GI_gi057_MV_RoLOrb, LM_GI_gi057_MV_SpinL, LM_GI_gi057_MV_SpinLB, LM_GI_gi057_Overlay, LM_GI_gi057_Parts, LM_GI_gi057_PinkRamp, LM_GI_gi057_Playfield, LM_GI_gi057_Scoop, LM_GI_gi057_UnderPF)
Dim BL_GI_gi058: BL_GI_gi058=Array(LM_GI_gi058_ClearRamp, LM_GI_gi058_DeanSign, LM_GI_gi058_JessSign, LM_GI_gi058_MV_ArmT, LM_GI_gi058_MV_DT1, LM_GI_gi058_MV_DT2, LM_GI_gi058_MV_DT5, LM_GI_gi058_MV_DT6, LM_GI_gi058_MV_GateRRamp, LM_GI_gi058_MV_Ring1, LM_GI_gi058_MV_RubT1, LM_GI_gi058_MV_RubT2, LM_GI_gi058_MV_SpinR, LM_GI_gi058_MV_SpinRB, LM_GI_gi058_MV_THid1, LM_GI_gi058_MV_TRamp1, LM_GI_gi058_MV_TRamp2, LM_GI_gi058_MV_TRamp3, LM_GI_gi058_MV_TRamp4, LM_GI_gi058_Overlay, LM_GI_gi058_Parts, LM_GI_gi058_PinkRamp, LM_GI_gi058_Playfield, LM_GI_gi058_UnderPF)
Dim BL_L_l1: BL_L_l1=Array(LM_L_l1_Parts, LM_L_l1_Playfield, LM_L_l1_UnderPF)
Dim BL_L_l11: BL_L_l11=Array(LM_L_l11_MV_T11, LM_L_l11_MV_T12, LM_L_l11_Overlay, LM_L_l11_Parts, LM_L_l11_Playfield, LM_L_l11_UnderPF)
Dim BL_L_l12: BL_L_l12=Array(LM_L_l12_MV_T11, LM_L_l12_MV_T12, LM_L_l12_MV_T13, LM_L_l12_Parts, LM_L_l12_Playfield, LM_L_l12_UnderPF)
Dim BL_L_l13: BL_L_l13=Array(LM_L_l13_MV_T12, LM_L_l13_MV_T13, LM_L_l13_MV_T14, LM_L_l13_Parts, LM_L_l13_Playfield, LM_L_l13_UnderPF)
Dim BL_L_l14: BL_L_l14=Array(LM_L_l14_MV_T13, LM_L_l14_MV_T14, LM_L_l14_Parts, LM_L_l14_Playfield, LM_L_l14_UnderPF)
Dim BL_L_l15: BL_L_l15=Array(LM_L_l15_MV_T15, LM_L_l15_Parts, LM_L_l15_Playfield, LM_L_l15_UnderPF)
Dim BL_L_l16: BL_L_l16=Array(LM_L_l16_MV_T16, LM_L_l16_Parts, LM_L_l16_Playfield, LM_L_l16_UnderPF)
Dim BL_L_l17: BL_L_l17=Array(LM_L_l17_MV_T17, LM_L_l17_Parts, LM_L_l17_Playfield, LM_L_l17_UnderPF)
Dim BL_L_l18: BL_L_l18=Array(LM_L_l18_MV_T18, LM_L_l18_Parts, LM_L_l18_Playfield, LM_L_l18_UnderPF)
Dim BL_L_l21: BL_L_l21=Array(LM_L_l21_MV_DT4, LM_L_l21_Parts, LM_L_l21_Playfield, LM_L_l21_UnderPF)
Dim BL_L_l22: BL_L_l22=Array(LM_L_l22_MV_DT5, LM_L_l22_Parts, LM_L_l22_Playfield, LM_L_l22_UnderPF)
Dim BL_L_l23: BL_L_l23=Array(LM_L_l23_MV_DT6, LM_L_l23_Parts, LM_L_l23_Playfield, LM_L_l23_UnderPF)
Dim BL_L_l24: BL_L_l24=Array(LM_L_l24_Parts, LM_L_l24_Playfield, LM_L_l24_UnderPF)
Dim BL_L_l25: BL_L_l25=Array(LM_L_l25_Parts, LM_L_l25_Playfield, LM_L_l25_UnderPF)
Dim BL_L_l26: BL_L_l26=Array(LM_L_l26_Parts, LM_L_l26_Playfield, LM_L_l26_UnderPF)
Dim BL_L_l27: BL_L_l27=Array(LM_L_l27_MV_RubR1, LM_L_l27_Parts, LM_L_l27_Playfield, LM_L_l27_UnderPF)
Dim BL_L_l28: BL_L_l28=Array(LM_L_l28_Playfield, LM_L_l28_UnderPF)
Dim BL_L_l31: BL_L_l31=Array(LM_L_l31_MV_ArmL, LM_L_l31_MV_RubL1, LM_L_l31_MV_RubL2, LM_L_l31_Parts, LM_L_l31_Playfield, LM_L_l31_UnderPF)
Dim BL_L_l32: BL_L_l32=Array(LM_L_l32_Parts, LM_L_l32_Playfield, LM_L_l32_UnderPF)
Dim BL_L_l33: BL_L_l33=Array(LM_L_l33_Parts, LM_L_l33_Playfield, LM_L_l33_UnderPF)
Dim BL_L_l34: BL_L_l34=Array(LM_L_l34_MV_RubR1, LM_L_l34_MV_RubR2, LM_L_l34_Parts, LM_L_l34_Playfield, LM_L_l34_UnderPF)
Dim BL_L_l51: BL_L_l51=Array(LM_L_l51_FR_OrbitWall, LM_L_l51_Overlay, LM_L_l51_Parts, LM_L_l51_PinkRamp, LM_L_l51_Playfield, LM_L_l51_UnderPF)
Dim BL_L_l52: BL_L_l52=Array(LM_L_l52_FR_Wall012, LM_L_l52_Overlay, LM_L_l52_Parts, LM_L_l52_Playfield, LM_L_l52_UnderPF)
Dim BL_L_l53: BL_L_l53=Array(LM_L_l53_Parts, LM_L_l53_PinkRamp, LM_L_l53_Playfield, LM_L_l53_UnderPF)
Dim BL_L_l54: BL_L_l54=Array(LM_L_l54_MV_DT4, LM_L_l54_Playfield, LM_L_l54_UnderPF)
Dim BL_L_l55: BL_L_l55=Array(LM_L_l55_MV_DT6, LM_L_l55_MV_TRamp1, LM_L_l55_Parts, LM_L_l55_Playfield, LM_L_l55_UnderPF)
Dim BL_L_l56: BL_L_l56=Array(LM_L_l56_MV_DT6, LM_L_l56_Parts, LM_L_l56_Playfield, LM_L_l56_UnderPF)
Dim BL_L_l57: BL_L_l57=Array(LM_L_l57_MV_DT2, LM_L_l57_MV_DT6, LM_L_l57_Parts, LM_L_l57_Playfield, LM_L_l57_UnderPF)
Dim BL_L_l58: BL_L_l58=Array(LM_L_l58_MV_DT3, LM_L_l58_MV_DT4, LM_L_l58_MV_DT5, LM_L_l58_Playfield, LM_L_l58_UnderPF)
Dim BL_L_l59: BL_L_l59=Array(LM_L_l59_MV_DT4, LM_L_l59_Parts, LM_L_l59_Playfield, LM_L_l59_UnderPF)
Dim BL_L_l60: BL_L_l60=Array(LM_L_l60_MV_DT1, LM_L_l60_Parts, LM_L_l60_Playfield, LM_L_l60_UnderPF)
Dim BL_L_l61: BL_L_l61=Array(LM_L_l61_ClearRamp, LM_L_l61_MV_THid1, LM_L_l61_MV_THid2, LM_L_l61_Parts, LM_L_l61_Playfield, LM_L_l61_UnderPF)
Dim BL_L_l62: BL_L_l62=Array(LM_L_l62_MV_RoLOut, LM_L_l62_Parts, LM_L_l62_Playfield, LM_L_l62_UnderPF)
Dim BL_L_l63: BL_L_l63=Array(LM_L_l63_MV_RoLIn, LM_L_l63_MV_RubL1, LM_L_l63_MV_RubL2, LM_L_l63_Parts, LM_L_l63_Playfield, LM_L_l63_UnderPF)
Dim BL_L_l64: BL_L_l64=Array(LM_L_l64_MV_RoRIn, LM_L_l64_MV_RubR2, LM_L_l64_Parts, LM_L_l64_Playfield, LM_L_l64_UnderPF)
Dim BL_L_l65: BL_L_l65=Array(LM_L_l65_MV_RoROut, LM_L_l65_Parts, LM_L_l65_Playfield, LM_L_l65_UnderPF)
Dim BL_L_l66: BL_L_l66=Array(LM_L_l66_MV_DT3, LM_L_l66_MV_DT5, LM_L_l66_MV_TRamp1, LM_L_l66_MV_TRamp2, LM_L_l66_Parts, LM_L_l66_Playfield, LM_L_l66_UnderPF)
Dim BL_L_l67: BL_L_l67=Array(LM_L_l67_MV_DT3, LM_L_l67_MV_TRamp1, LM_L_l67_MV_TRamp2, LM_L_l67_MV_TRamp3, LM_L_l67_MV_TRamp4, LM_L_l67_Parts, LM_L_l67_Playfield, LM_L_l67_UnderPF)
Dim BL_L_l68: BL_L_l68=Array(LM_L_l68_MV_DT3, LM_L_l68_MV_TRamp1, LM_L_l68_MV_TRamp2, LM_L_l68_MV_TRamp3, LM_L_l68_MV_TRamp4, LM_L_l68_Playfield, LM_L_l68_UnderPF)
Dim BL_L_l69: BL_L_l69=Array(LM_L_l69_MV_DT3, LM_L_l69_MV_TRamp2, LM_L_l69_MV_TRamp3, LM_L_l69_MV_TRamp4, LM_L_l69_Parts, LM_L_l69_Playfield, LM_L_l69_UnderPF)
Dim BL_L_l7: BL_L_l7=Array(LM_L_l7_MV_Ro7, LM_L_l7_Overlay, LM_L_l7_Parts, LM_L_l7_Playfield, LM_L_l7_UnderPF)
Dim BL_L_l70: BL_L_l70=Array(LM_L_l70_ClearRamp, LM_L_l70_MV_THid1, LM_L_l70_Parts, LM_L_l70_Playfield, LM_L_l70_UnderPF)
Dim BL_L_l71: BL_L_l71=Array(LM_L_l71_ClearRamp, LM_L_l71_MV_THid1, LM_L_l71_MV_THid2, LM_L_l71_Parts, LM_L_l71_Playfield, LM_L_l71_UnderPF)
Dim BL_L_l72: BL_L_l72=Array(LM_L_l72_MV_DT3, LM_L_l72_MV_DT4, LM_L_l72_MV_DT5, LM_L_l72_Parts, LM_L_l72_Playfield, LM_L_l72_UnderPF)
Dim BL_L_l8: BL_L_l8=Array(LM_L_l8_FR_OrbitWall, LM_L_l8_Parts, LM_L_l8_Playfield, LM_L_l8_UnderPF)
Dim BL_L_l9: BL_L_l9=Array(LM_L_l9_FR_OrbitWall, LM_L_l9_MV_DivRamp2, LM_L_l9_MV_Ro9, LM_L_l9_Parts, LM_L_l9_PinkRamp, LM_L_l9_Playfield, LM_L_l9_UnderPF)
Dim BL_World: BL_World=Array(BM_ClearRamp, BM_DeanSign, BM_FR_OrbitWall, BM_FR_Wall012, BM_JessSign, BM_MV_ArmL, BM_MV_ArmR, BM_MV_ArmT, BM_MV_DT1, BM_MV_DT2, BM_MV_DT3, BM_MV_DT4, BM_MV_DT5, BM_MV_DT6, BM_MV_DT7, BM_MV_DT8, BM_MV_DivOrbL, BM_MV_DivOrbR, BM_MV_DivRamp, BM_MV_DivRamp2, BM_MV_DivSkill, BM_MV_GateLRamp, BM_MV_GateOrb, BM_MV_GateOrb2, BM_MV_GateRRamp, BM_MV_LFlip, BM_MV_LFlip2, BM_MV_RFlip, BM_MV_Ring1, BM_MV_Ring5, BM_MV_Ro7, BM_MV_Ro8, BM_MV_Ro9, BM_MV_RoLIn, BM_MV_RoLOrb, BM_MV_RoLOrbHi, BM_MV_RoLOut, BM_MV_RoRIn, BM_MV_RoROrb, BM_MV_RoROrbHi, BM_MV_RoROut, BM_MV_RubL1, BM_MV_RubL2, BM_MV_RubR1, BM_MV_RubR2, BM_MV_RubT1, BM_MV_RubT2, BM_MV_SpinL, BM_MV_SpinLB, BM_MV_SpinR, BM_MV_SpinRB, BM_MV_T11, BM_MV_T12, BM_MV_T13, BM_MV_T14, BM_MV_T15, BM_MV_T16, BM_MV_T17, BM_MV_T18, BM_MV_THid1, BM_MV_THid2, BM_MV_TRamp1, BM_MV_TRamp2, BM_MV_TRamp3, BM_MV_TRamp4, BM_Overlay, BM_Parts, BM_PinkRamp, BM_Playfield, BM_Scoop, BM_UnderPF)
' Global arrays
Dim BG_Bakemap: BG_Bakemap=Array(BM_ClearRamp, BM_DeanSign, BM_FR_OrbitWall, BM_FR_Wall012, BM_JessSign, BM_MV_ArmL, BM_MV_ArmR, BM_MV_ArmT, BM_MV_DT1, BM_MV_DT2, BM_MV_DT3, BM_MV_DT4, BM_MV_DT5, BM_MV_DT6, BM_MV_DT7, BM_MV_DT8, BM_MV_DivOrbL, BM_MV_DivOrbR, BM_MV_DivRamp, BM_MV_DivRamp2, BM_MV_DivSkill, BM_MV_GateLRamp, BM_MV_GateOrb, BM_MV_GateOrb2, BM_MV_GateRRamp, BM_MV_LFlip, BM_MV_LFlip2, BM_MV_RFlip, BM_MV_Ring1, BM_MV_Ring5, BM_MV_Ro7, BM_MV_Ro8, BM_MV_Ro9, BM_MV_RoLIn, BM_MV_RoLOrb, BM_MV_RoLOrbHi, BM_MV_RoLOut, BM_MV_RoRIn, BM_MV_RoROrb, BM_MV_RoROrbHi, BM_MV_RoROut, BM_MV_RubL1, BM_MV_RubL2, BM_MV_RubR1, BM_MV_RubR2, BM_MV_RubT1, BM_MV_RubT2, BM_MV_SpinL, BM_MV_SpinLB, BM_MV_SpinR, BM_MV_SpinRB, BM_MV_T11, BM_MV_T12, BM_MV_T13, BM_MV_T14, BM_MV_T15, BM_MV_T16, BM_MV_T17, BM_MV_T18, BM_MV_THid1, BM_MV_THid2, BM_MV_TRamp1, BM_MV_TRamp2, BM_MV_TRamp3, BM_MV_TRamp4, BM_Overlay, BM_Parts, BM_PinkRamp, BM_Playfield, BM_Scoop, BM_UnderPF)
Dim BG_Lightmap: BG_Lightmap=Array(LM_FL_DeanLight1_DeanSign, LM_FL_DeanLight1_Parts, LM_FL_DeanLight1_UnderPF, LM_FL_DeanLight2_DeanSign, LM_FL_DeanLight2_Parts, LM_FL_DeanLight2_UnderPF, LM_FL_DeanLight3_DeanSign, LM_FL_DeanLight3_Parts, LM_FL_DeanLight4_DeanSign, LM_FL_DeanLight4_Parts, LM_FL_FL1_DeanSign, LM_FL_FL1_JessSign, LM_FL_FL1_MV_DT2, LM_FL_FL1_MV_DT3, LM_FL_FL1_MV_DT4, LM_FL_FL1_MV_DT5, LM_FL_FL1_MV_DT8, LM_FL_FL1_MV_GateLRamp, LM_FL_FL1_MV_LFlip2, LM_FL_FL1_MV_RubT1, LM_FL_FL1_MV_RubT2, LM_FL_FL1_MV_SpinL, LM_FL_FL1_MV_SpinLB, LM_FL_FL1_MV_T11, LM_FL_FL1_MV_T12, LM_FL_FL1_MV_T15, LM_FL_FL1_MV_T16, LM_FL_FL1_MV_THid1, LM_FL_FL1_MV_THid2, LM_FL_FL1_MV_TRamp1, LM_FL_FL1_MV_TRamp2, LM_FL_FL1_MV_TRamp3, LM_FL_FL1_MV_TRamp4, LM_FL_FL1_Overlay, LM_FL_FL1_Parts, LM_FL_FL1_PinkRamp, LM_FL_FL1_Playfield, LM_FL_FL1_UnderPF, LM_FL_FL2_DeanSign, LM_FL_FL2_JessSign, LM_FL_FL2_MV_ArmL, LM_FL_FL2_MV_DT1, LM_FL_FL2_MV_DT3, LM_FL_FL2_MV_DT4, LM_FL_FL2_MV_DT5, LM_FL_FL2_MV_DT6, LM_FL_FL2_MV_RoRIn, _
	LM_FL_FL2_MV_RubL1, LM_FL_FL2_MV_RubL2, LM_FL_FL2_MV_RubR1, LM_FL_FL2_MV_RubR2, LM_FL_FL2_MV_SpinR, LM_FL_FL2_MV_SpinRB, LM_FL_FL2_MV_TRamp1, LM_FL_FL2_MV_TRamp2, LM_FL_FL2_MV_TRamp3, LM_FL_FL2_MV_TRamp4, LM_FL_FL2_Overlay, LM_FL_FL2_Parts, LM_FL_FL2_Playfield, LM_FL_FL2_UnderPF, LM_FL_FL3_MV_DT7, LM_FL_FL3_Overlay, LM_FL_FL3_Parts, LM_FL_FL3_Playfield, LM_FL_FL4_FR_OrbitWall, LM_FL_FL4_MV_DT1, LM_FL_FL4_MV_DT8, LM_FL_FL4_MV_DivRamp, LM_FL_FL4_MV_GateOrb2, LM_FL_FL4_MV_Ro7, LM_FL_FL4_MV_Ro8, LM_FL_FL4_MV_RoLOrbHi, LM_FL_FL4_Overlay, LM_FL_FL4_Parts, LM_FL_FL4_PinkRamp, LM_FL_FL4_Playfield, LM_FL_FL4_UnderPF, LM_FL_FL5_DeanSign, LM_FL_FL5_JessSign, LM_FL_FL5_MV_ArmT, LM_FL_FL5_MV_DT1, LM_FL_FL5_MV_DT2, LM_FL_FL5_MV_DT3, LM_FL_FL5_MV_DT4, LM_FL_FL5_MV_DT5, LM_FL_FL5_MV_DT6, LM_FL_FL5_MV_DivRamp2, LM_FL_FL5_MV_GateLRamp, LM_FL_FL5_MV_Ring1, LM_FL_FL5_MV_Ring5, LM_FL_FL5_MV_RubT1, LM_FL_FL5_MV_RubT2, LM_FL_FL5_MV_THid1, LM_FL_FL5_MV_THid2, LM_FL_FL5_MV_TRamp1, LM_FL_FL5_MV_TRamp2, LM_FL_FL5_MV_TRamp3, _
	LM_FL_FL5_MV_TRamp4, LM_FL_FL5_Overlay, LM_FL_FL5_Parts, LM_FL_FL5_PinkRamp, LM_FL_FL5_Playfield, LM_FL_FL5_Scoop, LM_FL_FL5_UnderPF, LM_FL_JessLight1_JessSign, LM_FL_JessLight1_MV_GateLRamp, LM_FL_JessLight1_Parts, LM_FL_JessLight1_PinkRamp, LM_FL_JessLight2_JessSign, LM_FL_JessLight2_MV_GateLRamp, LM_FL_JessLight2_Parts, LM_FL_JessLight2_PinkRamp, LM_FL_JessLight3_JessSign, LM_FL_JessLight3_MV_GateLRamp, LM_FL_JessLight3_Parts, LM_FL_JessLight3_PinkRamp, LM_FL_JessLight4_JessSign, LM_FL_JessLight4_Parts, LM_FL_JessLight4_PinkRamp, LM_FL_Light001_Overlay, LM_FL_Light001_Parts, LM_FL_Light001_PinkRamp, LM_FL_Light001_Playfield, LM_FL_Light002_Overlay, LM_FL_Light002_Parts, LM_FL_Light002_PinkRamp, LM_FL_Light002_Playfield, LM_FL_Light003_Overlay, LM_FL_Light003_Parts, LM_FL_Light003_PinkRamp, LM_FL_Light003_Playfield, LM_FL_Light004_Overlay, LM_FL_Light004_Parts, LM_FL_Light004_PinkRamp, LM_FL_Light004_Playfield, LM_FL_Light005_Overlay, LM_FL_Light005_Parts, LM_FL_Light005_Playfield, LM_FL_Light006_Overlay, _
	LM_FL_Light006_Parts, LM_FL_Light006_Playfield, LM_FL_Light007_MV_DivSkill, LM_FL_Light007_Overlay, LM_FL_Light007_Parts, LM_FL_Light007_Playfield, LM_FL_Light008_MV_DivSkill, LM_FL_Light008_Overlay, LM_FL_Light008_Parts, LM_FL_Light008_Playfield, LM_FL_Light009_Overlay, LM_FL_Light009_Parts, LM_FL_Light009_Playfield, LM_FL_Light010_Overlay, LM_FL_Light010_Parts, LM_FL_Light010_Playfield, LM_FL_Light011_Overlay, LM_FL_Light011_Parts, LM_FL_Light011_Playfield, LM_FL_Light012_Overlay, LM_FL_Light012_Parts, LM_FL_Light012_Playfield, LM_FL_SSLight_FR_OrbitWall, LM_FL_SSLight_MV_RoROrbHi, LM_FL_SSLight_Overlay, LM_FL_SSLight_Parts, LM_FL_SSLight_Playfield, LM_FL_bbl1_ClearRamp, LM_FL_bbl1_DeanSign, LM_FL_bbl1_FR_Wall012, LM_FL_bbl1_JessSign, LM_FL_bbl1_MV_ArmT, LM_FL_bbl1_MV_DT1, LM_FL_bbl1_MV_DT2, LM_FL_bbl1_MV_DT3, LM_FL_bbl1_MV_DT4, LM_FL_bbl1_MV_DT5, LM_FL_bbl1_MV_DivRamp2, LM_FL_bbl1_MV_Ring1, LM_FL_bbl1_MV_Ring5, LM_FL_bbl1_MV_Ro7, LM_FL_bbl1_MV_RubT1, LM_FL_bbl1_MV_RubT2, LM_FL_bbl1_MV_SpinR, _
	LM_FL_bbl1_MV_THid1, LM_FL_bbl1_MV_THid2, LM_FL_bbl1_MV_TRamp1, LM_FL_bbl1_MV_TRamp2, LM_FL_bbl1_MV_TRamp3, LM_FL_bbl1_MV_TRamp4, LM_FL_bbl1_Overlay, LM_FL_bbl1_Parts, LM_FL_bbl1_PinkRamp, LM_FL_bbl1_Playfield, LM_FL_bbl1_UnderPF, LM_FL_bbl5_ClearRamp, LM_FL_bbl5_DeanSign, LM_FL_bbl5_FR_OrbitWall, LM_FL_bbl5_JessSign, LM_FL_bbl5_MV_ArmT, LM_FL_bbl5_MV_DT1, LM_FL_bbl5_MV_DT3, LM_FL_bbl5_MV_DT4, LM_FL_bbl5_MV_DT5, LM_FL_bbl5_MV_DT6, LM_FL_bbl5_MV_DivRamp, LM_FL_bbl5_MV_DivRamp2, LM_FL_bbl5_MV_GateOrb2, LM_FL_bbl5_MV_GateRRamp, LM_FL_bbl5_MV_LFlip2, LM_FL_bbl5_MV_Ring1, LM_FL_bbl5_MV_Ring5, LM_FL_bbl5_MV_Ro8, LM_FL_bbl5_MV_Ro9, LM_FL_bbl5_MV_RoLOut, LM_FL_bbl5_MV_RubT1, LM_FL_bbl5_MV_RubT2, LM_FL_bbl5_MV_T11, LM_FL_bbl5_MV_T12, LM_FL_bbl5_MV_T13, LM_FL_bbl5_MV_THid1, LM_FL_bbl5_MV_THid2, LM_FL_bbl5_MV_TRamp1, LM_FL_bbl5_MV_TRamp2, LM_FL_bbl5_MV_TRamp3, LM_FL_bbl5_MV_TRamp4, LM_FL_bbl5_Overlay, LM_FL_bbl5_Parts, LM_FL_bbl5_PinkRamp, LM_FL_bbl5_Playfield, LM_FL_bbl5_UnderPF, LM_FL_bsl1_MV_Ring1, LM_FL_bsl1_Parts, _
	LM_FL_bsl1_Playfield, LM_FL_bsl1_UnderPF, LM_FL_bsl5_ClearRamp, LM_FL_bsl5_MV_Ring5, LM_FL_bsl5_MV_Ro7, LM_FL_bsl5_MV_THid1, LM_FL_bsl5_MV_THid2, LM_FL_bsl5_Overlay, LM_FL_bsl5_Parts, LM_FL_bsl5_Playfield, LM_FL_bsl5_UnderPF, LM_GI_gi006_ClearRamp, LM_GI_gi006_MV_Ring5, LM_GI_gi006_MV_Ro7, LM_GI_gi006_MV_RubT1, LM_GI_gi006_MV_RubT2, LM_GI_gi006_MV_THid2, LM_GI_gi006_Overlay, LM_GI_gi006_Parts, LM_GI_gi006_PinkRamp, LM_GI_gi006_Playfield, LM_GI_gi006_UnderPF, LM_GI_gi007_ClearRamp, LM_GI_gi007_FR_OrbitWall, LM_GI_gi007_MV_DivRamp2, LM_GI_gi007_MV_GateOrb2, LM_GI_gi007_MV_Ring1, LM_GI_gi007_MV_Ring5, LM_GI_gi007_MV_Ro7, LM_GI_gi007_MV_Ro8, LM_GI_gi007_Overlay, LM_GI_gi007_Parts, LM_GI_gi007_PinkRamp, LM_GI_gi007_Playfield, LM_GI_gi007_UnderPF, LM_GI_gi008_ClearRamp, LM_GI_gi008_FR_OrbitWall, LM_GI_gi008_MV_DT1, LM_GI_gi008_MV_DivRamp2, LM_GI_gi008_MV_GateOrb, LM_GI_gi008_MV_GateOrb2, LM_GI_gi008_MV_Ring1, LM_GI_gi008_MV_Ring5, LM_GI_gi008_MV_Ro7, LM_GI_gi008_MV_Ro8, LM_GI_gi008_MV_Ro9, LM_GI_gi008_MV_THid1, _
	LM_GI_gi008_MV_THid2, LM_GI_gi008_Overlay, LM_GI_gi008_Parts, LM_GI_gi008_PinkRamp, LM_GI_gi008_Playfield, LM_GI_gi008_UnderPF, LM_GI_gi009_FR_OrbitWall, LM_GI_gi009_MV_DT1, LM_GI_gi009_MV_DivRamp2, LM_GI_gi009_MV_GateOrb, LM_GI_gi009_MV_GateOrb2, LM_GI_gi009_MV_Ro8, LM_GI_gi009_MV_Ro9, LM_GI_gi009_MV_THid1, LM_GI_gi009_MV_THid2, LM_GI_gi009_Overlay, LM_GI_gi009_Parts, LM_GI_gi009_PinkRamp, LM_GI_gi009_Playfield, LM_GI_gi009_UnderPF, LM_GI_gi010_FR_OrbitWall, LM_GI_gi010_MV_DT1, LM_GI_gi010_MV_SpinL, LM_GI_gi010_Overlay, LM_GI_gi010_Parts, LM_GI_gi010_PinkRamp, LM_GI_gi010_Playfield, LM_GI_gi010_Scoop, LM_GI_gi010_UnderPF, LM_GI_gi011_ClearRamp, LM_GI_gi011_MV_Ring5, LM_GI_gi011_Overlay, LM_GI_gi011_Parts, LM_GI_gi011_Playfield, LM_GI_gi012_ClearRamp, LM_GI_gi012_DeanSign, LM_GI_gi012_JessSign, LM_GI_gi012_MV_DT2, LM_GI_gi012_MV_DT3, LM_GI_gi012_MV_DT5, LM_GI_gi012_MV_DT6, LM_GI_gi012_MV_GateRRamp, LM_GI_gi012_MV_RubT1, LM_GI_gi012_MV_RubT2, LM_GI_gi012_MV_SpinR, LM_GI_gi012_MV_SpinRB, LM_GI_gi012_MV_TRamp1, _
	LM_GI_gi012_MV_TRamp2, LM_GI_gi012_MV_TRamp3, LM_GI_gi012_MV_TRamp4, LM_GI_gi012_Overlay, LM_GI_gi012_Parts, LM_GI_gi012_PinkRamp, LM_GI_gi012_Playfield, LM_GI_gi012_UnderPF, LM_GI_gi013_DeanSign, LM_GI_gi013_FR_Wall012, LM_GI_gi013_JessSign, LM_GI_gi013_MV_DT3, LM_GI_gi013_MV_DT6, LM_GI_gi013_MV_DT7, LM_GI_gi013_MV_RoROrb, LM_GI_gi013_MV_SpinR, LM_GI_gi013_MV_SpinRB, LM_GI_gi013_MV_T15, LM_GI_gi013_MV_T16, LM_GI_gi013_MV_T17, LM_GI_gi013_MV_T18, LM_GI_gi013_MV_TRamp1, LM_GI_gi013_MV_TRamp2, LM_GI_gi013_MV_TRamp3, LM_GI_gi013_Overlay, LM_GI_gi013_Parts, LM_GI_gi013_Playfield, LM_GI_gi013_UnderPF, LM_GI_gi014_FR_Wall012, LM_GI_gi014_MV_RoRIn, LM_GI_gi014_MV_SpinR, LM_GI_gi014_MV_SpinRB, LM_GI_gi014_MV_T15, LM_GI_gi014_MV_T16, LM_GI_gi014_MV_T17, LM_GI_gi014_MV_T18, LM_GI_gi014_Overlay, LM_GI_gi014_Parts, LM_GI_gi014_Playfield, LM_GI_gi014_UnderPF, LM_GI_gi015_MV_ArmR, LM_GI_gi015_MV_DT6, LM_GI_gi015_MV_RoRIn, LM_GI_gi015_MV_RoROut, LM_GI_gi015_MV_RubR1, LM_GI_gi015_MV_RubR2, LM_GI_gi015_MV_T15, _
	LM_GI_gi015_MV_T16, LM_GI_gi015_MV_T17, LM_GI_gi015_MV_T18, LM_GI_gi015_Overlay, LM_GI_gi015_Parts, LM_GI_gi015_Playfield, LM_GI_gi015_UnderPF, LM_GI_gi016_MV_ArmR, LM_GI_gi016_MV_RFlip, LM_GI_gi016_MV_RoRIn, LM_GI_gi016_MV_RoROut, LM_GI_gi016_MV_RubL2, LM_GI_gi016_MV_RubR1, LM_GI_gi016_MV_RubR2, LM_GI_gi016_Overlay, LM_GI_gi016_Parts, LM_GI_gi016_Playfield, LM_GI_gi016_UnderPF, LM_GI_gi017_MV_ArmR, LM_GI_gi017_MV_RoRIn, LM_GI_gi017_MV_RoROut, LM_GI_gi017_MV_RubR1, LM_GI_gi017_MV_RubR2, LM_GI_gi017_Overlay, LM_GI_gi017_Parts, LM_GI_gi017_Playfield, LM_GI_gi017_UnderPF, LM_GI_gi018_MV_ArmR, LM_GI_gi018_MV_RFlip, LM_GI_gi018_MV_RoRIn, LM_GI_gi018_MV_RubR1, LM_GI_gi018_MV_RubR2, LM_GI_gi018_Overlay, LM_GI_gi018_Parts, LM_GI_gi018_Playfield, LM_GI_gi018_UnderPF, LM_GI_gi019_MV_ArmL, LM_GI_gi019_MV_LFlip, LM_GI_gi019_MV_RoLIn, LM_GI_gi019_MV_RoLOut, LM_GI_gi019_MV_RubL1, LM_GI_gi019_MV_RubL2, LM_GI_gi019_Overlay, LM_GI_gi019_Parts, LM_GI_gi019_Playfield, LM_GI_gi019_UnderPF, LM_GI_gi020_MV_ArmL, _
	LM_GI_gi020_MV_RoLIn, LM_GI_gi020_MV_RoLOut, LM_GI_gi020_MV_RubL1, LM_GI_gi020_MV_RubL2, LM_GI_gi020_Overlay, LM_GI_gi020_Parts, LM_GI_gi020_Playfield, LM_GI_gi020_UnderPF, LM_GI_gi021_MV_ArmL, LM_GI_gi021_MV_LFlip, LM_GI_gi021_MV_RoLIn, LM_GI_gi021_MV_RoLOut, LM_GI_gi021_MV_RubL1, LM_GI_gi021_MV_RubL2, LM_GI_gi021_MV_T14, LM_GI_gi021_Overlay, LM_GI_gi021_Parts, LM_GI_gi021_Playfield, LM_GI_gi021_UnderPF, LM_GI_gi022_MV_ArmL, LM_GI_gi022_MV_DT4, LM_GI_gi022_MV_DT5, LM_GI_gi022_MV_DT6, LM_GI_gi022_MV_RoLIn, LM_GI_gi022_MV_RoLOut, LM_GI_gi022_MV_RubL1, LM_GI_gi022_MV_RubL2, LM_GI_gi022_MV_T14, LM_GI_gi022_Overlay, LM_GI_gi022_Parts, LM_GI_gi022_Playfield, LM_GI_gi022_UnderPF, LM_GI_gi023_MV_DT3, LM_GI_gi023_MV_DT4, LM_GI_gi023_MV_DT5, LM_GI_gi023_MV_LFlip2, LM_GI_gi023_MV_RubL1, LM_GI_gi023_MV_RubL2, LM_GI_gi023_MV_T11, LM_GI_gi023_MV_T12, LM_GI_gi023_MV_T13, LM_GI_gi023_MV_T14, LM_GI_gi023_MV_TRamp1, LM_GI_gi023_MV_TRamp2, LM_GI_gi023_Overlay, LM_GI_gi023_Parts, LM_GI_gi023_Playfield, LM_GI_gi023_UnderPF, _
	LM_GI_gi024_MV_LFlip2, LM_GI_gi024_MV_T11, LM_GI_gi024_MV_T12, LM_GI_gi024_MV_T13, LM_GI_gi024_MV_T14, LM_GI_gi024_Overlay, LM_GI_gi024_Parts, LM_GI_gi024_Playfield, LM_GI_gi024_UnderPF, LM_GI_gi025_FR_OrbitWall, LM_GI_gi025_MV_LFlip2, LM_GI_gi025_Overlay, LM_GI_gi025_Parts, LM_GI_gi025_Playfield, LM_GI_gi026_FR_OrbitWall, LM_GI_gi026_JessSign, LM_GI_gi026_MV_GateLRamp, LM_GI_gi026_MV_SpinL, LM_GI_gi026_Overlay, LM_GI_gi026_Parts, LM_GI_gi026_PinkRamp, LM_GI_gi026_Playfield, LM_GI_gi026_Scoop, LM_GI_gi026_UnderPF, LM_GI_gi027_DeanSign, LM_GI_gi027_FR_Wall012, LM_GI_gi027_MV_DT6, LM_GI_gi027_MV_DT7, LM_GI_gi027_MV_RoROrb, LM_GI_gi027_MV_SpinR, LM_GI_gi027_MV_SpinRB, LM_GI_gi027_MV_T15, LM_GI_gi027_MV_T16, LM_GI_gi027_MV_T17, LM_GI_gi027_MV_T18, LM_GI_gi027_MV_THid1, LM_GI_gi027_Overlay, LM_GI_gi027_Parts, LM_GI_gi027_Playfield, LM_GI_gi027_UnderPF, LM_GI_gi050_ClearRamp, LM_GI_gi050_MV_DivOrbR, LM_GI_gi050_MV_GateOrb2, LM_GI_gi050_Overlay, LM_GI_gi050_Parts, LM_GI_gi050_PinkRamp, LM_GI_gi050_Playfield, _
	LM_GI_gi050_UnderPF, LM_GI_gi053_ClearRamp, LM_GI_gi053_MV_Ring5, LM_GI_gi053_Overlay, LM_GI_gi053_Parts, LM_GI_gi053_Playfield, LM_GI_gi054_MV_DivSkill, LM_GI_gi054_Overlay, LM_GI_gi054_Parts, LM_GI_gi054_Playfield, LM_GI_gi055_FR_OrbitWall, LM_GI_gi055_MV_DT1, LM_GI_gi055_MV_DT8, LM_GI_gi055_MV_DivRamp, LM_GI_gi055_MV_DivRamp2, LM_GI_gi055_MV_DivSkill, LM_GI_gi055_MV_GateOrb2, LM_GI_gi055_MV_Ro9, LM_GI_gi055_MV_RoLOrbHi, LM_GI_gi055_Overlay, LM_GI_gi055_Parts, LM_GI_gi055_PinkRamp, LM_GI_gi055_Playfield, LM_GI_gi055_UnderPF, LM_GI_gi056_FR_OrbitWall, LM_GI_gi056_MV_DT1, LM_GI_gi056_MV_DT8, LM_GI_gi056_MV_DivRamp2, LM_GI_gi056_Overlay, LM_GI_gi056_Parts, LM_GI_gi056_PinkRamp, LM_GI_gi056_Playfield, LM_GI_gi056_UnderPF, LM_GI_gi057_FR_OrbitWall, LM_GI_gi057_MV_DT8, LM_GI_gi057_MV_RoLOrb, LM_GI_gi057_MV_SpinL, LM_GI_gi057_MV_SpinLB, LM_GI_gi057_Overlay, LM_GI_gi057_Parts, LM_GI_gi057_PinkRamp, LM_GI_gi057_Playfield, LM_GI_gi057_Scoop, LM_GI_gi057_UnderPF, LM_GI_gi058_ClearRamp, LM_GI_gi058_DeanSign, _
	LM_GI_gi058_JessSign, LM_GI_gi058_MV_ArmT, LM_GI_gi058_MV_DT1, LM_GI_gi058_MV_DT2, LM_GI_gi058_MV_DT5, LM_GI_gi058_MV_DT6, LM_GI_gi058_MV_GateRRamp, LM_GI_gi058_MV_Ring1, LM_GI_gi058_MV_RubT1, LM_GI_gi058_MV_RubT2, LM_GI_gi058_MV_SpinR, LM_GI_gi058_MV_SpinRB, LM_GI_gi058_MV_THid1, LM_GI_gi058_MV_TRamp1, LM_GI_gi058_MV_TRamp2, LM_GI_gi058_MV_TRamp3, LM_GI_gi058_MV_TRamp4, LM_GI_gi058_Overlay, LM_GI_gi058_Parts, LM_GI_gi058_PinkRamp, LM_GI_gi058_Playfield, LM_GI_gi058_UnderPF, LM_L_l1_Parts, LM_L_l1_Playfield, LM_L_l1_UnderPF, LM_L_l11_MV_T11, LM_L_l11_MV_T12, LM_L_l11_Overlay, LM_L_l11_Parts, LM_L_l11_Playfield, LM_L_l11_UnderPF, LM_L_l12_MV_T11, LM_L_l12_MV_T12, LM_L_l12_MV_T13, LM_L_l12_Parts, LM_L_l12_Playfield, LM_L_l12_UnderPF, LM_L_l13_MV_T12, LM_L_l13_MV_T13, LM_L_l13_MV_T14, LM_L_l13_Parts, LM_L_l13_Playfield, LM_L_l13_UnderPF, LM_L_l14_MV_T13, LM_L_l14_MV_T14, LM_L_l14_Parts, LM_L_l14_Playfield, LM_L_l14_UnderPF, LM_L_l15_MV_T15, LM_L_l15_Parts, LM_L_l15_Playfield, LM_L_l15_UnderPF, LM_L_l16_MV_T16, _
	LM_L_l16_Parts, LM_L_l16_Playfield, LM_L_l16_UnderPF, LM_L_l17_MV_T17, LM_L_l17_Parts, LM_L_l17_Playfield, LM_L_l17_UnderPF, LM_L_l18_MV_T18, LM_L_l18_Parts, LM_L_l18_Playfield, LM_L_l18_UnderPF, LM_L_l21_MV_DT4, LM_L_l21_Parts, LM_L_l21_Playfield, LM_L_l21_UnderPF, LM_L_l22_MV_DT5, LM_L_l22_Parts, LM_L_l22_Playfield, LM_L_l22_UnderPF, LM_L_l23_MV_DT6, LM_L_l23_Parts, LM_L_l23_Playfield, LM_L_l23_UnderPF, LM_L_l24_Parts, LM_L_l24_Playfield, LM_L_l24_UnderPF, LM_L_l25_Parts, LM_L_l25_Playfield, LM_L_l25_UnderPF, LM_L_l26_Parts, LM_L_l26_Playfield, LM_L_l26_UnderPF, LM_L_l27_MV_RubR1, LM_L_l27_Parts, LM_L_l27_Playfield, LM_L_l27_UnderPF, LM_L_l28_Playfield, LM_L_l28_UnderPF, LM_L_l31_MV_ArmL, LM_L_l31_MV_RubL1, LM_L_l31_MV_RubL2, LM_L_l31_Parts, LM_L_l31_Playfield, LM_L_l31_UnderPF, LM_L_l32_Parts, LM_L_l32_Playfield, LM_L_l32_UnderPF, LM_L_l33_Parts, LM_L_l33_Playfield, LM_L_l33_UnderPF, LM_L_l34_MV_RubR1, LM_L_l34_MV_RubR2, LM_L_l34_Parts, LM_L_l34_Playfield, LM_L_l34_UnderPF, LM_L_l51_FR_OrbitWall, _
	LM_L_l51_Overlay, LM_L_l51_Parts, LM_L_l51_PinkRamp, LM_L_l51_Playfield, LM_L_l51_UnderPF, LM_L_l52_FR_Wall012, LM_L_l52_Overlay, LM_L_l52_Parts, LM_L_l52_Playfield, LM_L_l52_UnderPF, LM_L_l53_Parts, LM_L_l53_PinkRamp, LM_L_l53_Playfield, LM_L_l53_UnderPF, LM_L_l54_MV_DT4, LM_L_l54_Playfield, LM_L_l54_UnderPF, LM_L_l55_MV_DT6, LM_L_l55_MV_TRamp1, LM_L_l55_Parts, LM_L_l55_Playfield, LM_L_l55_UnderPF, LM_L_l56_MV_DT6, LM_L_l56_Parts, LM_L_l56_Playfield, LM_L_l56_UnderPF, LM_L_l57_MV_DT2, LM_L_l57_MV_DT6, LM_L_l57_Parts, LM_L_l57_Playfield, LM_L_l57_UnderPF, LM_L_l58_MV_DT3, LM_L_l58_MV_DT4, LM_L_l58_MV_DT5, LM_L_l58_Playfield, LM_L_l58_UnderPF, LM_L_l59_MV_DT4, LM_L_l59_Parts, LM_L_l59_Playfield, LM_L_l59_UnderPF, LM_L_l60_MV_DT1, LM_L_l60_Parts, LM_L_l60_Playfield, LM_L_l60_UnderPF, LM_L_l61_ClearRamp, LM_L_l61_MV_THid1, LM_L_l61_MV_THid2, LM_L_l61_Parts, LM_L_l61_Playfield, LM_L_l61_UnderPF, LM_L_l62_MV_RoLOut, LM_L_l62_Parts, LM_L_l62_Playfield, LM_L_l62_UnderPF, LM_L_l63_MV_RoLIn, LM_L_l63_MV_RubL1, _
	LM_L_l63_MV_RubL2, LM_L_l63_Parts, LM_L_l63_Playfield, LM_L_l63_UnderPF, LM_L_l64_MV_RoRIn, LM_L_l64_MV_RubR2, LM_L_l64_Parts, LM_L_l64_Playfield, LM_L_l64_UnderPF, LM_L_l65_MV_RoROut, LM_L_l65_Parts, LM_L_l65_Playfield, LM_L_l65_UnderPF, LM_L_l66_MV_DT3, LM_L_l66_MV_DT5, LM_L_l66_MV_TRamp1, LM_L_l66_MV_TRamp2, LM_L_l66_Parts, LM_L_l66_Playfield, LM_L_l66_UnderPF, LM_L_l67_MV_DT3, LM_L_l67_MV_TRamp1, LM_L_l67_MV_TRamp2, LM_L_l67_MV_TRamp3, LM_L_l67_MV_TRamp4, LM_L_l67_Parts, LM_L_l67_Playfield, LM_L_l67_UnderPF, LM_L_l68_MV_DT3, LM_L_l68_MV_TRamp1, LM_L_l68_MV_TRamp2, LM_L_l68_MV_TRamp3, LM_L_l68_MV_TRamp4, LM_L_l68_Playfield, LM_L_l68_UnderPF, LM_L_l69_MV_DT3, LM_L_l69_MV_TRamp2, LM_L_l69_MV_TRamp3, LM_L_l69_MV_TRamp4, LM_L_l69_Parts, LM_L_l69_Playfield, LM_L_l69_UnderPF, LM_L_l7_MV_Ro7, LM_L_l7_Overlay, LM_L_l7_Parts, LM_L_l7_Playfield, LM_L_l7_UnderPF, LM_L_l70_ClearRamp, LM_L_l70_MV_THid1, LM_L_l70_Parts, LM_L_l70_Playfield, LM_L_l70_UnderPF, LM_L_l71_ClearRamp, LM_L_l71_MV_THid1, LM_L_l71_MV_THid2, _
	LM_L_l71_Parts, LM_L_l71_Playfield, LM_L_l71_UnderPF, LM_L_l72_MV_DT3, LM_L_l72_MV_DT4, LM_L_l72_MV_DT5, LM_L_l72_Parts, LM_L_l72_Playfield, LM_L_l72_UnderPF, LM_L_l8_FR_OrbitWall, LM_L_l8_Parts, LM_L_l8_Playfield, LM_L_l8_UnderPF, LM_L_l9_FR_OrbitWall, LM_L_l9_MV_DivRamp2, LM_L_l9_MV_Ro9, LM_L_l9_Parts, LM_L_l9_PinkRamp, LM_L_l9_Playfield, LM_L_l9_UnderPF)
Dim BG_All: BG_All=Array(BM_ClearRamp, BM_DeanSign, BM_FR_OrbitWall, BM_FR_Wall012, BM_JessSign, BM_MV_ArmL, BM_MV_ArmR, BM_MV_ArmT, BM_MV_DT1, BM_MV_DT2, BM_MV_DT3, BM_MV_DT4, BM_MV_DT5, BM_MV_DT6, BM_MV_DT7, BM_MV_DT8, BM_MV_DivOrbL, BM_MV_DivOrbR, BM_MV_DivRamp, BM_MV_DivRamp2, BM_MV_DivSkill, BM_MV_GateLRamp, BM_MV_GateOrb, BM_MV_GateOrb2, BM_MV_GateRRamp, BM_MV_LFlip, BM_MV_LFlip2, BM_MV_RFlip, BM_MV_Ring1, BM_MV_Ring5, BM_MV_Ro7, BM_MV_Ro8, BM_MV_Ro9, BM_MV_RoLIn, BM_MV_RoLOrb, BM_MV_RoLOrbHi, BM_MV_RoLOut, BM_MV_RoRIn, BM_MV_RoROrb, BM_MV_RoROrbHi, BM_MV_RoROut, BM_MV_RubL1, BM_MV_RubL2, BM_MV_RubR1, BM_MV_RubR2, BM_MV_RubT1, BM_MV_RubT2, BM_MV_SpinL, BM_MV_SpinLB, BM_MV_SpinR, BM_MV_SpinRB, BM_MV_T11, BM_MV_T12, BM_MV_T13, BM_MV_T14, BM_MV_T15, BM_MV_T16, BM_MV_T17, BM_MV_T18, BM_MV_THid1, BM_MV_THid2, BM_MV_TRamp1, BM_MV_TRamp2, BM_MV_TRamp3, BM_MV_TRamp4, BM_Overlay, BM_Parts, BM_PinkRamp, BM_Playfield, BM_Scoop, BM_UnderPF, LM_FL_DeanLight1_DeanSign, LM_FL_DeanLight1_Parts, _
	LM_FL_DeanLight1_UnderPF, LM_FL_DeanLight2_DeanSign, LM_FL_DeanLight2_Parts, LM_FL_DeanLight2_UnderPF, LM_FL_DeanLight3_DeanSign, LM_FL_DeanLight3_Parts, LM_FL_DeanLight4_DeanSign, LM_FL_DeanLight4_Parts, LM_FL_FL1_DeanSign, LM_FL_FL1_JessSign, LM_FL_FL1_MV_DT2, LM_FL_FL1_MV_DT3, LM_FL_FL1_MV_DT4, LM_FL_FL1_MV_DT5, LM_FL_FL1_MV_DT8, LM_FL_FL1_MV_GateLRamp, LM_FL_FL1_MV_LFlip2, LM_FL_FL1_MV_RubT1, LM_FL_FL1_MV_RubT2, LM_FL_FL1_MV_SpinL, LM_FL_FL1_MV_SpinLB, LM_FL_FL1_MV_T11, LM_FL_FL1_MV_T12, LM_FL_FL1_MV_T15, LM_FL_FL1_MV_T16, LM_FL_FL1_MV_THid1, LM_FL_FL1_MV_THid2, LM_FL_FL1_MV_TRamp1, LM_FL_FL1_MV_TRamp2, LM_FL_FL1_MV_TRamp3, LM_FL_FL1_MV_TRamp4, LM_FL_FL1_Overlay, LM_FL_FL1_Parts, LM_FL_FL1_PinkRamp, LM_FL_FL1_Playfield, LM_FL_FL1_UnderPF, LM_FL_FL2_DeanSign, LM_FL_FL2_JessSign, LM_FL_FL2_MV_ArmL, LM_FL_FL2_MV_DT1, LM_FL_FL2_MV_DT3, LM_FL_FL2_MV_DT4, LM_FL_FL2_MV_DT5, LM_FL_FL2_MV_DT6, LM_FL_FL2_MV_RoRIn, LM_FL_FL2_MV_RubL1, LM_FL_FL2_MV_RubL2, LM_FL_FL2_MV_RubR1, LM_FL_FL2_MV_RubR2, LM_FL_FL2_MV_SpinR, _
	LM_FL_FL2_MV_SpinRB, LM_FL_FL2_MV_TRamp1, LM_FL_FL2_MV_TRamp2, LM_FL_FL2_MV_TRamp3, LM_FL_FL2_MV_TRamp4, LM_FL_FL2_Overlay, LM_FL_FL2_Parts, LM_FL_FL2_Playfield, LM_FL_FL2_UnderPF, LM_FL_FL3_MV_DT7, LM_FL_FL3_Overlay, LM_FL_FL3_Parts, LM_FL_FL3_Playfield, LM_FL_FL4_FR_OrbitWall, LM_FL_FL4_MV_DT1, LM_FL_FL4_MV_DT8, LM_FL_FL4_MV_DivRamp, LM_FL_FL4_MV_GateOrb2, LM_FL_FL4_MV_Ro7, LM_FL_FL4_MV_Ro8, LM_FL_FL4_MV_RoLOrbHi, LM_FL_FL4_Overlay, LM_FL_FL4_Parts, LM_FL_FL4_PinkRamp, LM_FL_FL4_Playfield, LM_FL_FL4_UnderPF, LM_FL_FL5_DeanSign, LM_FL_FL5_JessSign, LM_FL_FL5_MV_ArmT, LM_FL_FL5_MV_DT1, LM_FL_FL5_MV_DT2, LM_FL_FL5_MV_DT3, LM_FL_FL5_MV_DT4, LM_FL_FL5_MV_DT5, LM_FL_FL5_MV_DT6, LM_FL_FL5_MV_DivRamp2, LM_FL_FL5_MV_GateLRamp, LM_FL_FL5_MV_Ring1, LM_FL_FL5_MV_Ring5, LM_FL_FL5_MV_RubT1, LM_FL_FL5_MV_RubT2, LM_FL_FL5_MV_THid1, LM_FL_FL5_MV_THid2, LM_FL_FL5_MV_TRamp1, LM_FL_FL5_MV_TRamp2, LM_FL_FL5_MV_TRamp3, LM_FL_FL5_MV_TRamp4, LM_FL_FL5_Overlay, LM_FL_FL5_Parts, LM_FL_FL5_PinkRamp, LM_FL_FL5_Playfield, _
	LM_FL_FL5_Scoop, LM_FL_FL5_UnderPF, LM_FL_JessLight1_JessSign, LM_FL_JessLight1_MV_GateLRamp, LM_FL_JessLight1_Parts, LM_FL_JessLight1_PinkRamp, LM_FL_JessLight2_JessSign, LM_FL_JessLight2_MV_GateLRamp, LM_FL_JessLight2_Parts, LM_FL_JessLight2_PinkRamp, LM_FL_JessLight3_JessSign, LM_FL_JessLight3_MV_GateLRamp, LM_FL_JessLight3_Parts, LM_FL_JessLight3_PinkRamp, LM_FL_JessLight4_JessSign, LM_FL_JessLight4_Parts, LM_FL_JessLight4_PinkRamp, LM_FL_Light001_Overlay, LM_FL_Light001_Parts, LM_FL_Light001_PinkRamp, LM_FL_Light001_Playfield, LM_FL_Light002_Overlay, LM_FL_Light002_Parts, LM_FL_Light002_PinkRamp, LM_FL_Light002_Playfield, LM_FL_Light003_Overlay, LM_FL_Light003_Parts, LM_FL_Light003_PinkRamp, LM_FL_Light003_Playfield, LM_FL_Light004_Overlay, LM_FL_Light004_Parts, LM_FL_Light004_PinkRamp, LM_FL_Light004_Playfield, LM_FL_Light005_Overlay, LM_FL_Light005_Parts, LM_FL_Light005_Playfield, LM_FL_Light006_Overlay, LM_FL_Light006_Parts, LM_FL_Light006_Playfield, LM_FL_Light007_MV_DivSkill, LM_FL_Light007_Overlay, _
	LM_FL_Light007_Parts, LM_FL_Light007_Playfield, LM_FL_Light008_MV_DivSkill, LM_FL_Light008_Overlay, LM_FL_Light008_Parts, LM_FL_Light008_Playfield, LM_FL_Light009_Overlay, LM_FL_Light009_Parts, LM_FL_Light009_Playfield, LM_FL_Light010_Overlay, LM_FL_Light010_Parts, LM_FL_Light010_Playfield, LM_FL_Light011_Overlay, LM_FL_Light011_Parts, LM_FL_Light011_Playfield, LM_FL_Light012_Overlay, LM_FL_Light012_Parts, LM_FL_Light012_Playfield, LM_FL_SSLight_FR_OrbitWall, LM_FL_SSLight_MV_RoROrbHi, LM_FL_SSLight_Overlay, LM_FL_SSLight_Parts, LM_FL_SSLight_Playfield, LM_FL_bbl1_ClearRamp, LM_FL_bbl1_DeanSign, LM_FL_bbl1_FR_Wall012, LM_FL_bbl1_JessSign, LM_FL_bbl1_MV_ArmT, LM_FL_bbl1_MV_DT1, LM_FL_bbl1_MV_DT2, LM_FL_bbl1_MV_DT3, LM_FL_bbl1_MV_DT4, LM_FL_bbl1_MV_DT5, LM_FL_bbl1_MV_DivRamp2, LM_FL_bbl1_MV_Ring1, LM_FL_bbl1_MV_Ring5, LM_FL_bbl1_MV_Ro7, LM_FL_bbl1_MV_RubT1, LM_FL_bbl1_MV_RubT2, LM_FL_bbl1_MV_SpinR, LM_FL_bbl1_MV_THid1, LM_FL_bbl1_MV_THid2, LM_FL_bbl1_MV_TRamp1, LM_FL_bbl1_MV_TRamp2, LM_FL_bbl1_MV_TRamp3, _
	LM_FL_bbl1_MV_TRamp4, LM_FL_bbl1_Overlay, LM_FL_bbl1_Parts, LM_FL_bbl1_PinkRamp, LM_FL_bbl1_Playfield, LM_FL_bbl1_UnderPF, LM_FL_bbl5_ClearRamp, LM_FL_bbl5_DeanSign, LM_FL_bbl5_FR_OrbitWall, LM_FL_bbl5_JessSign, LM_FL_bbl5_MV_ArmT, LM_FL_bbl5_MV_DT1, LM_FL_bbl5_MV_DT3, LM_FL_bbl5_MV_DT4, LM_FL_bbl5_MV_DT5, LM_FL_bbl5_MV_DT6, LM_FL_bbl5_MV_DivRamp, LM_FL_bbl5_MV_DivRamp2, LM_FL_bbl5_MV_GateOrb2, LM_FL_bbl5_MV_GateRRamp, LM_FL_bbl5_MV_LFlip2, LM_FL_bbl5_MV_Ring1, LM_FL_bbl5_MV_Ring5, LM_FL_bbl5_MV_Ro8, LM_FL_bbl5_MV_Ro9, LM_FL_bbl5_MV_RoLOut, LM_FL_bbl5_MV_RubT1, LM_FL_bbl5_MV_RubT2, LM_FL_bbl5_MV_T11, LM_FL_bbl5_MV_T12, LM_FL_bbl5_MV_T13, LM_FL_bbl5_MV_THid1, LM_FL_bbl5_MV_THid2, LM_FL_bbl5_MV_TRamp1, LM_FL_bbl5_MV_TRamp2, LM_FL_bbl5_MV_TRamp3, LM_FL_bbl5_MV_TRamp4, LM_FL_bbl5_Overlay, LM_FL_bbl5_Parts, LM_FL_bbl5_PinkRamp, LM_FL_bbl5_Playfield, LM_FL_bbl5_UnderPF, LM_FL_bsl1_MV_Ring1, LM_FL_bsl1_Parts, LM_FL_bsl1_Playfield, LM_FL_bsl1_UnderPF, LM_FL_bsl5_ClearRamp, LM_FL_bsl5_MV_Ring5, LM_FL_bsl5_MV_Ro7, _
	LM_FL_bsl5_MV_THid1, LM_FL_bsl5_MV_THid2, LM_FL_bsl5_Overlay, LM_FL_bsl5_Parts, LM_FL_bsl5_Playfield, LM_FL_bsl5_UnderPF, LM_GI_gi006_ClearRamp, LM_GI_gi006_MV_Ring5, LM_GI_gi006_MV_Ro7, LM_GI_gi006_MV_RubT1, LM_GI_gi006_MV_RubT2, LM_GI_gi006_MV_THid2, LM_GI_gi006_Overlay, LM_GI_gi006_Parts, LM_GI_gi006_PinkRamp, LM_GI_gi006_Playfield, LM_GI_gi006_UnderPF, LM_GI_gi007_ClearRamp, LM_GI_gi007_FR_OrbitWall, LM_GI_gi007_MV_DivRamp2, LM_GI_gi007_MV_GateOrb2, LM_GI_gi007_MV_Ring1, LM_GI_gi007_MV_Ring5, LM_GI_gi007_MV_Ro7, LM_GI_gi007_MV_Ro8, LM_GI_gi007_Overlay, LM_GI_gi007_Parts, LM_GI_gi007_PinkRamp, LM_GI_gi007_Playfield, LM_GI_gi007_UnderPF, LM_GI_gi008_ClearRamp, LM_GI_gi008_FR_OrbitWall, LM_GI_gi008_MV_DT1, LM_GI_gi008_MV_DivRamp2, LM_GI_gi008_MV_GateOrb, LM_GI_gi008_MV_GateOrb2, LM_GI_gi008_MV_Ring1, LM_GI_gi008_MV_Ring5, LM_GI_gi008_MV_Ro7, LM_GI_gi008_MV_Ro8, LM_GI_gi008_MV_Ro9, LM_GI_gi008_MV_THid1, LM_GI_gi008_MV_THid2, LM_GI_gi008_Overlay, LM_GI_gi008_Parts, LM_GI_gi008_PinkRamp, LM_GI_gi008_Playfield, _
	LM_GI_gi008_UnderPF, LM_GI_gi009_FR_OrbitWall, LM_GI_gi009_MV_DT1, LM_GI_gi009_MV_DivRamp2, LM_GI_gi009_MV_GateOrb, LM_GI_gi009_MV_GateOrb2, LM_GI_gi009_MV_Ro8, LM_GI_gi009_MV_Ro9, LM_GI_gi009_MV_THid1, LM_GI_gi009_MV_THid2, LM_GI_gi009_Overlay, LM_GI_gi009_Parts, LM_GI_gi009_PinkRamp, LM_GI_gi009_Playfield, LM_GI_gi009_UnderPF, LM_GI_gi010_FR_OrbitWall, LM_GI_gi010_MV_DT1, LM_GI_gi010_MV_SpinL, LM_GI_gi010_Overlay, LM_GI_gi010_Parts, LM_GI_gi010_PinkRamp, LM_GI_gi010_Playfield, LM_GI_gi010_Scoop, LM_GI_gi010_UnderPF, LM_GI_gi011_ClearRamp, LM_GI_gi011_MV_Ring5, LM_GI_gi011_Overlay, LM_GI_gi011_Parts, LM_GI_gi011_Playfield, LM_GI_gi012_ClearRamp, LM_GI_gi012_DeanSign, LM_GI_gi012_JessSign, LM_GI_gi012_MV_DT2, LM_GI_gi012_MV_DT3, LM_GI_gi012_MV_DT5, LM_GI_gi012_MV_DT6, LM_GI_gi012_MV_GateRRamp, LM_GI_gi012_MV_RubT1, LM_GI_gi012_MV_RubT2, LM_GI_gi012_MV_SpinR, LM_GI_gi012_MV_SpinRB, LM_GI_gi012_MV_TRamp1, LM_GI_gi012_MV_TRamp2, LM_GI_gi012_MV_TRamp3, LM_GI_gi012_MV_TRamp4, LM_GI_gi012_Overlay, _
	LM_GI_gi012_Parts, LM_GI_gi012_PinkRamp, LM_GI_gi012_Playfield, LM_GI_gi012_UnderPF, LM_GI_gi013_DeanSign, LM_GI_gi013_FR_Wall012, LM_GI_gi013_JessSign, LM_GI_gi013_MV_DT3, LM_GI_gi013_MV_DT6, LM_GI_gi013_MV_DT7, LM_GI_gi013_MV_RoROrb, LM_GI_gi013_MV_SpinR, LM_GI_gi013_MV_SpinRB, LM_GI_gi013_MV_T15, LM_GI_gi013_MV_T16, LM_GI_gi013_MV_T17, LM_GI_gi013_MV_T18, LM_GI_gi013_MV_TRamp1, LM_GI_gi013_MV_TRamp2, LM_GI_gi013_MV_TRamp3, LM_GI_gi013_Overlay, LM_GI_gi013_Parts, LM_GI_gi013_Playfield, LM_GI_gi013_UnderPF, LM_GI_gi014_FR_Wall012, LM_GI_gi014_MV_RoRIn, LM_GI_gi014_MV_SpinR, LM_GI_gi014_MV_SpinRB, LM_GI_gi014_MV_T15, LM_GI_gi014_MV_T16, LM_GI_gi014_MV_T17, LM_GI_gi014_MV_T18, LM_GI_gi014_Overlay, LM_GI_gi014_Parts, LM_GI_gi014_Playfield, LM_GI_gi014_UnderPF, LM_GI_gi015_MV_ArmR, LM_GI_gi015_MV_DT6, LM_GI_gi015_MV_RoRIn, LM_GI_gi015_MV_RoROut, LM_GI_gi015_MV_RubR1, LM_GI_gi015_MV_RubR2, LM_GI_gi015_MV_T15, LM_GI_gi015_MV_T16, LM_GI_gi015_MV_T17, LM_GI_gi015_MV_T18, LM_GI_gi015_Overlay, LM_GI_gi015_Parts, _
	LM_GI_gi015_Playfield, LM_GI_gi015_UnderPF, LM_GI_gi016_MV_ArmR, LM_GI_gi016_MV_RFlip, LM_GI_gi016_MV_RoRIn, LM_GI_gi016_MV_RoROut, LM_GI_gi016_MV_RubL2, LM_GI_gi016_MV_RubR1, LM_GI_gi016_MV_RubR2, LM_GI_gi016_Overlay, LM_GI_gi016_Parts, LM_GI_gi016_Playfield, LM_GI_gi016_UnderPF, LM_GI_gi017_MV_ArmR, LM_GI_gi017_MV_RoRIn, LM_GI_gi017_MV_RoROut, LM_GI_gi017_MV_RubR1, LM_GI_gi017_MV_RubR2, LM_GI_gi017_Overlay, LM_GI_gi017_Parts, LM_GI_gi017_Playfield, LM_GI_gi017_UnderPF, LM_GI_gi018_MV_ArmR, LM_GI_gi018_MV_RFlip, LM_GI_gi018_MV_RoRIn, LM_GI_gi018_MV_RubR1, LM_GI_gi018_MV_RubR2, LM_GI_gi018_Overlay, LM_GI_gi018_Parts, LM_GI_gi018_Playfield, LM_GI_gi018_UnderPF, LM_GI_gi019_MV_ArmL, LM_GI_gi019_MV_LFlip, LM_GI_gi019_MV_RoLIn, LM_GI_gi019_MV_RoLOut, LM_GI_gi019_MV_RubL1, LM_GI_gi019_MV_RubL2, LM_GI_gi019_Overlay, LM_GI_gi019_Parts, LM_GI_gi019_Playfield, LM_GI_gi019_UnderPF, LM_GI_gi020_MV_ArmL, LM_GI_gi020_MV_RoLIn, LM_GI_gi020_MV_RoLOut, LM_GI_gi020_MV_RubL1, LM_GI_gi020_MV_RubL2, LM_GI_gi020_Overlay, _
	LM_GI_gi020_Parts, LM_GI_gi020_Playfield, LM_GI_gi020_UnderPF, LM_GI_gi021_MV_ArmL, LM_GI_gi021_MV_LFlip, LM_GI_gi021_MV_RoLIn, LM_GI_gi021_MV_RoLOut, LM_GI_gi021_MV_RubL1, LM_GI_gi021_MV_RubL2, LM_GI_gi021_MV_T14, LM_GI_gi021_Overlay, LM_GI_gi021_Parts, LM_GI_gi021_Playfield, LM_GI_gi021_UnderPF, LM_GI_gi022_MV_ArmL, LM_GI_gi022_MV_DT4, LM_GI_gi022_MV_DT5, LM_GI_gi022_MV_DT6, LM_GI_gi022_MV_RoLIn, LM_GI_gi022_MV_RoLOut, LM_GI_gi022_MV_RubL1, LM_GI_gi022_MV_RubL2, LM_GI_gi022_MV_T14, LM_GI_gi022_Overlay, LM_GI_gi022_Parts, LM_GI_gi022_Playfield, LM_GI_gi022_UnderPF, LM_GI_gi023_MV_DT3, LM_GI_gi023_MV_DT4, LM_GI_gi023_MV_DT5, LM_GI_gi023_MV_LFlip2, LM_GI_gi023_MV_RubL1, LM_GI_gi023_MV_RubL2, LM_GI_gi023_MV_T11, LM_GI_gi023_MV_T12, LM_GI_gi023_MV_T13, LM_GI_gi023_MV_T14, LM_GI_gi023_MV_TRamp1, LM_GI_gi023_MV_TRamp2, LM_GI_gi023_Overlay, LM_GI_gi023_Parts, LM_GI_gi023_Playfield, LM_GI_gi023_UnderPF, LM_GI_gi024_MV_LFlip2, LM_GI_gi024_MV_T11, LM_GI_gi024_MV_T12, LM_GI_gi024_MV_T13, LM_GI_gi024_MV_T14, _
	LM_GI_gi024_Overlay, LM_GI_gi024_Parts, LM_GI_gi024_Playfield, LM_GI_gi024_UnderPF, LM_GI_gi025_FR_OrbitWall, LM_GI_gi025_MV_LFlip2, LM_GI_gi025_Overlay, LM_GI_gi025_Parts, LM_GI_gi025_Playfield, LM_GI_gi026_FR_OrbitWall, LM_GI_gi026_JessSign, LM_GI_gi026_MV_GateLRamp, LM_GI_gi026_MV_SpinL, LM_GI_gi026_Overlay, LM_GI_gi026_Parts, LM_GI_gi026_PinkRamp, LM_GI_gi026_Playfield, LM_GI_gi026_Scoop, LM_GI_gi026_UnderPF, LM_GI_gi027_DeanSign, LM_GI_gi027_FR_Wall012, LM_GI_gi027_MV_DT6, LM_GI_gi027_MV_DT7, LM_GI_gi027_MV_RoROrb, LM_GI_gi027_MV_SpinR, LM_GI_gi027_MV_SpinRB, LM_GI_gi027_MV_T15, LM_GI_gi027_MV_T16, LM_GI_gi027_MV_T17, LM_GI_gi027_MV_T18, LM_GI_gi027_MV_THid1, LM_GI_gi027_Overlay, LM_GI_gi027_Parts, LM_GI_gi027_Playfield, LM_GI_gi027_UnderPF, LM_GI_gi050_ClearRamp, LM_GI_gi050_MV_DivOrbR, LM_GI_gi050_MV_GateOrb2, LM_GI_gi050_Overlay, LM_GI_gi050_Parts, LM_GI_gi050_PinkRamp, LM_GI_gi050_Playfield, LM_GI_gi050_UnderPF, LM_GI_gi053_ClearRamp, LM_GI_gi053_MV_Ring5, LM_GI_gi053_Overlay, LM_GI_gi053_Parts, _
	LM_GI_gi053_Playfield, LM_GI_gi054_MV_DivSkill, LM_GI_gi054_Overlay, LM_GI_gi054_Parts, LM_GI_gi054_Playfield, LM_GI_gi055_FR_OrbitWall, LM_GI_gi055_MV_DT1, LM_GI_gi055_MV_DT8, LM_GI_gi055_MV_DivRamp, LM_GI_gi055_MV_DivRamp2, LM_GI_gi055_MV_DivSkill, LM_GI_gi055_MV_GateOrb2, LM_GI_gi055_MV_Ro9, LM_GI_gi055_MV_RoLOrbHi, LM_GI_gi055_Overlay, LM_GI_gi055_Parts, LM_GI_gi055_PinkRamp, LM_GI_gi055_Playfield, LM_GI_gi055_UnderPF, LM_GI_gi056_FR_OrbitWall, LM_GI_gi056_MV_DT1, LM_GI_gi056_MV_DT8, LM_GI_gi056_MV_DivRamp2, LM_GI_gi056_Overlay, LM_GI_gi056_Parts, LM_GI_gi056_PinkRamp, LM_GI_gi056_Playfield, LM_GI_gi056_UnderPF, LM_GI_gi057_FR_OrbitWall, LM_GI_gi057_MV_DT8, LM_GI_gi057_MV_RoLOrb, LM_GI_gi057_MV_SpinL, LM_GI_gi057_MV_SpinLB, LM_GI_gi057_Overlay, LM_GI_gi057_Parts, LM_GI_gi057_PinkRamp, LM_GI_gi057_Playfield, LM_GI_gi057_Scoop, LM_GI_gi057_UnderPF, LM_GI_gi058_ClearRamp, LM_GI_gi058_DeanSign, LM_GI_gi058_JessSign, LM_GI_gi058_MV_ArmT, LM_GI_gi058_MV_DT1, LM_GI_gi058_MV_DT2, LM_GI_gi058_MV_DT5, _
	LM_GI_gi058_MV_DT6, LM_GI_gi058_MV_GateRRamp, LM_GI_gi058_MV_Ring1, LM_GI_gi058_MV_RubT1, LM_GI_gi058_MV_RubT2, LM_GI_gi058_MV_SpinR, LM_GI_gi058_MV_SpinRB, LM_GI_gi058_MV_THid1, LM_GI_gi058_MV_TRamp1, LM_GI_gi058_MV_TRamp2, LM_GI_gi058_MV_TRamp3, LM_GI_gi058_MV_TRamp4, LM_GI_gi058_Overlay, LM_GI_gi058_Parts, LM_GI_gi058_PinkRamp, LM_GI_gi058_Playfield, LM_GI_gi058_UnderPF, LM_L_l1_Parts, LM_L_l1_Playfield, LM_L_l1_UnderPF, LM_L_l11_MV_T11, LM_L_l11_MV_T12, LM_L_l11_Overlay, LM_L_l11_Parts, LM_L_l11_Playfield, LM_L_l11_UnderPF, LM_L_l12_MV_T11, LM_L_l12_MV_T12, LM_L_l12_MV_T13, LM_L_l12_Parts, LM_L_l12_Playfield, LM_L_l12_UnderPF, LM_L_l13_MV_T12, LM_L_l13_MV_T13, LM_L_l13_MV_T14, LM_L_l13_Parts, LM_L_l13_Playfield, LM_L_l13_UnderPF, LM_L_l14_MV_T13, LM_L_l14_MV_T14, LM_L_l14_Parts, LM_L_l14_Playfield, LM_L_l14_UnderPF, LM_L_l15_MV_T15, LM_L_l15_Parts, LM_L_l15_Playfield, LM_L_l15_UnderPF, LM_L_l16_MV_T16, LM_L_l16_Parts, LM_L_l16_Playfield, LM_L_l16_UnderPF, LM_L_l17_MV_T17, LM_L_l17_Parts, _
	LM_L_l17_Playfield, LM_L_l17_UnderPF, LM_L_l18_MV_T18, LM_L_l18_Parts, LM_L_l18_Playfield, LM_L_l18_UnderPF, LM_L_l21_MV_DT4, LM_L_l21_Parts, LM_L_l21_Playfield, LM_L_l21_UnderPF, LM_L_l22_MV_DT5, LM_L_l22_Parts, LM_L_l22_Playfield, LM_L_l22_UnderPF, LM_L_l23_MV_DT6, LM_L_l23_Parts, LM_L_l23_Playfield, LM_L_l23_UnderPF, LM_L_l24_Parts, LM_L_l24_Playfield, LM_L_l24_UnderPF, LM_L_l25_Parts, LM_L_l25_Playfield, LM_L_l25_UnderPF, LM_L_l26_Parts, LM_L_l26_Playfield, LM_L_l26_UnderPF, LM_L_l27_MV_RubR1, LM_L_l27_Parts, LM_L_l27_Playfield, LM_L_l27_UnderPF, LM_L_l28_Playfield, LM_L_l28_UnderPF, LM_L_l31_MV_ArmL, LM_L_l31_MV_RubL1, LM_L_l31_MV_RubL2, LM_L_l31_Parts, LM_L_l31_Playfield, LM_L_l31_UnderPF, LM_L_l32_Parts, LM_L_l32_Playfield, LM_L_l32_UnderPF, LM_L_l33_Parts, LM_L_l33_Playfield, LM_L_l33_UnderPF, LM_L_l34_MV_RubR1, LM_L_l34_MV_RubR2, LM_L_l34_Parts, LM_L_l34_Playfield, LM_L_l34_UnderPF, LM_L_l51_FR_OrbitWall, LM_L_l51_Overlay, LM_L_l51_Parts, LM_L_l51_PinkRamp, LM_L_l51_Playfield, LM_L_l51_UnderPF, _
	LM_L_l52_FR_Wall012, LM_L_l52_Overlay, LM_L_l52_Parts, LM_L_l52_Playfield, LM_L_l52_UnderPF, LM_L_l53_Parts, LM_L_l53_PinkRamp, LM_L_l53_Playfield, LM_L_l53_UnderPF, LM_L_l54_MV_DT4, LM_L_l54_Playfield, LM_L_l54_UnderPF, LM_L_l55_MV_DT6, LM_L_l55_MV_TRamp1, LM_L_l55_Parts, LM_L_l55_Playfield, LM_L_l55_UnderPF, LM_L_l56_MV_DT6, LM_L_l56_Parts, LM_L_l56_Playfield, LM_L_l56_UnderPF, LM_L_l57_MV_DT2, LM_L_l57_MV_DT6, LM_L_l57_Parts, LM_L_l57_Playfield, LM_L_l57_UnderPF, LM_L_l58_MV_DT3, LM_L_l58_MV_DT4, LM_L_l58_MV_DT5, LM_L_l58_Playfield, LM_L_l58_UnderPF, LM_L_l59_MV_DT4, LM_L_l59_Parts, LM_L_l59_Playfield, LM_L_l59_UnderPF, LM_L_l60_MV_DT1, LM_L_l60_Parts, LM_L_l60_Playfield, LM_L_l60_UnderPF, LM_L_l61_ClearRamp, LM_L_l61_MV_THid1, LM_L_l61_MV_THid2, LM_L_l61_Parts, LM_L_l61_Playfield, LM_L_l61_UnderPF, LM_L_l62_MV_RoLOut, LM_L_l62_Parts, LM_L_l62_Playfield, LM_L_l62_UnderPF, LM_L_l63_MV_RoLIn, LM_L_l63_MV_RubL1, LM_L_l63_MV_RubL2, LM_L_l63_Parts, LM_L_l63_Playfield, LM_L_l63_UnderPF, LM_L_l64_MV_RoRIn, _
	LM_L_l64_MV_RubR2, LM_L_l64_Parts, LM_L_l64_Playfield, LM_L_l64_UnderPF, LM_L_l65_MV_RoROut, LM_L_l65_Parts, LM_L_l65_Playfield, LM_L_l65_UnderPF, LM_L_l66_MV_DT3, LM_L_l66_MV_DT5, LM_L_l66_MV_TRamp1, LM_L_l66_MV_TRamp2, LM_L_l66_Parts, LM_L_l66_Playfield, LM_L_l66_UnderPF, LM_L_l67_MV_DT3, LM_L_l67_MV_TRamp1, LM_L_l67_MV_TRamp2, LM_L_l67_MV_TRamp3, LM_L_l67_MV_TRamp4, LM_L_l67_Parts, LM_L_l67_Playfield, LM_L_l67_UnderPF, LM_L_l68_MV_DT3, LM_L_l68_MV_TRamp1, LM_L_l68_MV_TRamp2, LM_L_l68_MV_TRamp3, LM_L_l68_MV_TRamp4, LM_L_l68_Playfield, LM_L_l68_UnderPF, LM_L_l69_MV_DT3, LM_L_l69_MV_TRamp2, LM_L_l69_MV_TRamp3, LM_L_l69_MV_TRamp4, LM_L_l69_Parts, LM_L_l69_Playfield, LM_L_l69_UnderPF, LM_L_l7_MV_Ro7, LM_L_l7_Overlay, LM_L_l7_Parts, LM_L_l7_Playfield, LM_L_l7_UnderPF, LM_L_l70_ClearRamp, LM_L_l70_MV_THid1, LM_L_l70_Parts, LM_L_l70_Playfield, LM_L_l70_UnderPF, LM_L_l71_ClearRamp, LM_L_l71_MV_THid1, LM_L_l71_MV_THid2, LM_L_l71_Parts, LM_L_l71_Playfield, LM_L_l71_UnderPF, LM_L_l72_MV_DT3, LM_L_l72_MV_DT4, _
	LM_L_l72_MV_DT5, LM_L_l72_Parts, LM_L_l72_Playfield, LM_L_l72_UnderPF, LM_L_l8_FR_OrbitWall, LM_L_l8_Parts, LM_L_l8_Playfield, LM_L_l8_UnderPF, LM_L_l9_FR_OrbitWall, LM_L_l9_MV_DivRamp2, LM_L_l9_MV_Ro9, LM_L_l9_Parts, LM_L_l9_PinkRamp, LM_L_l9_Playfield, LM_L_l9_UnderPF)
' VLM  Arrays - End

' VLM sync table: which lightmaps follow which light
VLM_Add DeanLight1, BL_FL_DeanLight1, 0
VLM_Add DeanLight2, BL_FL_DeanLight2, 0
VLM_Add DeanLight3, BL_FL_DeanLight3, 0
VLM_Add DeanLight4, BL_FL_DeanLight4, 0
VLM_Add FL1, BL_FL_FL1, 1.65
VLM_Add FL2, BL_FL_FL2, 1.65
VLM_Add FL3, BL_FL_FL3, 1.65
VLM_Add FL4, BL_FL_FL4, 1.65
VLM_Add FL5, BL_FL_FL5, 1.65
VLM_Add JessLight1, BL_FL_JessLight1, 0
VLM_Add JessLight2, BL_FL_JessLight2, 0
VLM_Add JessLight3, BL_FL_JessLight3, 0
VLM_Add JessLight4, BL_FL_JessLight4, 0
VLM_Add Light001, BL_FL_Light001, 0
VLM_Add Light002, BL_FL_Light002, 0
VLM_Add Light003, BL_FL_Light003, 0
VLM_Add Light004, BL_FL_Light004, 0
VLM_Add Light005, BL_FL_Light005, 0
VLM_Add Light006, BL_FL_Light006, 0
VLM_Add Light007, BL_FL_Light007, 0
VLM_Add Light008, BL_FL_Light008, 0
VLM_Add Light009, BL_FL_Light009, 0
VLM_Add Light010, BL_FL_Light010, 0
VLM_Add Light011, BL_FL_Light011, 0
VLM_Add Light012, BL_FL_Light012, 0
VLM_Add SSLight, BL_FL_SSLight, 0
VLM_Add bbl1, BL_FL_bbl1, 1
VLM_Add bbl5, BL_FL_bbl5, 1
VLM_Add bsl1, BL_FL_bsl1, 1
VLM_Add bsl5, BL_FL_bsl5, 1
VLM_Add gi006, BL_GI_gi006, 1
VLM_Add gi007, BL_GI_gi007, 1
VLM_Add gi008, BL_GI_gi008, 1
VLM_Add gi009, BL_GI_gi009, 1
VLM_Add gi010, BL_GI_gi010, 1
VLM_Add gi011, BL_GI_gi011, 1
VLM_Add gi012, BL_GI_gi012, 1
VLM_Add gi013, BL_GI_gi013, 1
VLM_Add gi014, BL_GI_gi014, 1
VLM_Add gi015, BL_GI_gi015, 1
VLM_Add gi016, BL_GI_gi016, 1
VLM_Add gi017, BL_GI_gi017, 1
VLM_Add gi018, BL_GI_gi018, 1
VLM_Add gi019, BL_GI_gi019, 1
VLM_Add gi020, BL_GI_gi020, 1
VLM_Add gi021, BL_GI_gi021, 1
VLM_Add gi022, BL_GI_gi022, 1
VLM_Add gi023, BL_GI_gi023, 1
VLM_Add gi024, BL_GI_gi024, 1
VLM_Add gi025, BL_GI_gi025, 1
VLM_Add gi026, BL_GI_gi026, 1
VLM_Add gi027, BL_GI_gi027, 1
VLM_Add gi050, BL_GI_gi050, 1
VLM_Add gi053, BL_GI_gi053, 1
VLM_Add gi054, BL_GI_gi054, 1
VLM_Add gi055, BL_GI_gi055, 1
VLM_Add gi056, BL_GI_gi056, 1
VLM_Add gi057, BL_GI_gi057, 1
VLM_Add gi058, BL_GI_gi058, 1
VLM_Add l1, BL_L_l1, 1
VLM_Add l11, BL_L_l11, 0
VLM_Add l12, BL_L_l12, 0
VLM_Add l13, BL_L_l13, 0
VLM_Add l14, BL_L_l14, 0
VLM_Add l15, BL_L_l15, 0
VLM_Add l16, BL_L_l16, 0
VLM_Add l17, BL_L_l17, 0
VLM_Add l18, BL_L_l18, 0
VLM_Add l21, BL_L_l21, 1
VLM_Add l22, BL_L_l22, 1
VLM_Add l23, BL_L_l23, 1
VLM_Add l24, BL_L_l24, 1
VLM_Add l25, BL_L_l25, 1
VLM_Add l26, BL_L_l26, 1
VLM_Add l27, BL_L_l27, 1
VLM_Add l28, BL_L_l28, 1
VLM_Add l31, BL_L_l31, 1
VLM_Add l32, BL_L_l32, 1
VLM_Add l33, BL_L_l33, 1
VLM_Add l34, BL_L_l34, 1
VLM_Add l51, BL_L_l51, 1
VLM_Add l52, BL_L_l52, 1
VLM_Add l53, BL_L_l53, 1
VLM_Add l54, BL_L_l54, 1
VLM_Add l55, BL_L_l55, 1
VLM_Add l56, BL_L_l56, 1
VLM_Add l57, BL_L_l57, 1
VLM_Add l58, BL_L_l58, 1
VLM_Add l59, BL_L_l59, 1
VLM_Add l60, BL_L_l60, 1
VLM_Add l61, BL_L_l61, 1
VLM_Add l62, BL_L_l62, 1
VLM_Add l63, BL_L_l63, 1
VLM_Add l64, BL_L_l64, 1
VLM_Add l65, BL_L_l65, 1
VLM_Add l66, BL_L_l66, 1
VLM_Add l67, BL_L_l67, 1
VLM_Add l68, BL_L_l68, 1
VLM_Add l69, BL_L_l69, 1
VLM_Add l7, BL_L_l7, 1
VLM_Add l70, BL_L_l70, 1
VLM_Add l71, BL_L_l71, 1
VLM_Add l72, BL_L_l72, 1
VLM_Add l8, BL_L_l8, 1
VLM_Add l9, BL_L_l9, 1

' Movables: baked moving parts follow their VPX objects
Sub VLM_Mv_MV_LFlip
	Dim v, x : v = LeftFlipper.CurrentAngle
	For Each x In BP_MV_LFlip : x.RotZ = v : Next
End Sub
Sub VLM_Mv_MV_RFlip
	Dim v, x : v = RightFlipper.CurrentAngle
	For Each x In BP_MV_RFlip : x.RotZ = v : Next
End Sub
Sub VLM_Mv_MV_LFlip2
	Dim v, x : v = LeftFlipper2.CurrentAngle
	For Each x In BP_MV_LFlip2 : x.RotZ = v : Next
End Sub
Sub LeftFlipper2_Animate : VLM_Mv_MV_LFlip2 : End Sub
Sub VLM_Mv_MV_DivOrbL
	Dim v, x : v = LeftOrbitDiverter.CurrentAngle
	For Each x In BP_MV_DivOrbL : x.RotZ = v : Next
End Sub
Sub LeftOrbitDiverter_Animate : VLM_Mv_MV_DivOrbL : End Sub
Sub VLM_Mv_MV_DivOrbR
	Dim v, x : v = RightOrbitDiverter.CurrentAngle
	For Each x In BP_MV_DivOrbR : x.RotZ = v : Next
End Sub
Sub RightOrbitDiverter_Animate : VLM_Mv_MV_DivOrbR : End Sub
Sub VLM_Mv_MV_DivSkill
	Dim v, x : v = SkillshotDiverter.CurrentAngle
	For Each x In BP_MV_DivSkill : x.RotZ = v : Next
End Sub
Sub SkillshotDiverter_Animate : VLM_Mv_MV_DivSkill : End Sub
Sub VLM_Mv_MV_DivRamp
	Dim v, x : v = RampDiverter.CurrentAngle
	For Each x In BP_MV_DivRamp : x.RotZ = v : Next
End Sub
Sub RampDiverter_Animate : VLM_Mv_MV_DivRamp : End Sub
Sub VLM_Mv_MV_DivRamp2
	Dim v, x : v = RampDiverter2.CurrentAngle
	For Each x In BP_MV_DivRamp2 : x.RotZ = v : Next
End Sub
Sub RampDiverter2_Animate : VLM_Mv_MV_DivRamp2 : End Sub
Sub VLM_Mv_MV_GateLRamp
	Dim v, x : v = s_left_ramp_gate.CurrentAngle
	For Each x In BP_MV_GateLRamp : x.RotX = v : Next
End Sub
Sub s_left_ramp_gate_Animate : VLM_Mv_MV_GateLRamp : End Sub
Sub VLM_Mv_MV_GateRRamp
	Dim v, x : v = s_right_ramp_gate.CurrentAngle
	For Each x In BP_MV_GateRRamp : x.RotX = v : Next
End Sub
Sub s_right_ramp_gate_Animate : VLM_Mv_MV_GateRRamp : End Sub
Sub VLM_Mv_MV_GateOrb
	Dim v, x : v = -OrbitGate.CurrentAngle
	For Each x In BP_MV_GateOrb : x.RotX = v : Next
End Sub
Sub OrbitGate_Animate : VLM_Mv_MV_GateOrb : End Sub
Sub VLM_Mv_MV_GateOrb2
	Dim v, x : v = -OrbitGate2.CurrentAngle
	For Each x In BP_MV_GateOrb2 : x.RotX = v : Next
End Sub
Sub OrbitGate2_Animate : VLM_Mv_MV_GateOrb2 : End Sub
Sub VLM_Mv_MV_SpinL
	Dim v, x : v = -s_left_spinner.CurrentAngle
	For Each x In BP_MV_SpinL : x.RotX = v : Next
	For Each x In BP_MV_SpinLB : x.RotX = 180 + v : Next
End Sub
Sub s_left_spinner_Animate : VLM_Mv_MV_SpinL : End Sub
Sub VLM_Mv_MV_SpinR
	Dim v, x : v = -s_right_spinner.CurrentAngle
	For Each x In BP_MV_SpinR : x.RotX = v : Next
	For Each x In BP_MV_SpinRB : x.RotX = 180 + v : Next
End Sub
Sub s_right_spinner_Animate : VLM_Mv_MV_SpinR : End Sub
Sub VLM_Mv_MV_RoLIn
	Dim v, x : v = s_LeftInlane.CurrentAnimOffset
	For Each x In BP_MV_RoLIn : x.TransZ = v : Next
End Sub
Sub s_LeftInlane_Animate : VLM_Mv_MV_RoLIn : End Sub
Sub VLM_Mv_MV_RoLOut
	Dim v, x : v = s_LeftOutlane.CurrentAnimOffset
	For Each x In BP_MV_RoLOut : x.TransZ = v : Next
End Sub
Sub s_LeftOutlane_Animate : VLM_Mv_MV_RoLOut : End Sub
Sub VLM_Mv_MV_RoRIn
	Dim v, x : v = s_RightInlane.CurrentAnimOffset
	For Each x In BP_MV_RoRIn : x.TransZ = v : Next
End Sub
Sub s_RightInlane_Animate : VLM_Mv_MV_RoRIn : End Sub
Sub VLM_Mv_MV_RoROut
	Dim v, x : v = s_RightOutlane.CurrentAnimOffset
	For Each x In BP_MV_RoROut : x.TransZ = v : Next
End Sub
Sub s_RightOutlane_Animate : VLM_Mv_MV_RoROut : End Sub
Sub VLM_Mv_MV_RoLOrb
	Dim v, x : v = s_left_orbit.CurrentAnimOffset
	For Each x In BP_MV_RoLOrb : x.TransZ = v : Next
End Sub
Sub s_left_orbit_Animate : VLM_Mv_MV_RoLOrb : End Sub
Sub VLM_Mv_MV_RoLOrbHi
	Dim v, x : v = s_left_orbit_high.CurrentAnimOffset
	For Each x In BP_MV_RoLOrbHi : x.TransZ = v : Next
End Sub
Sub s_left_orbit_high_Animate : VLM_Mv_MV_RoLOrbHi : End Sub
Sub VLM_Mv_MV_RoROrb
	Dim v, x : v = s_right_orbit.CurrentAnimOffset
	For Each x In BP_MV_RoROrb : x.TransZ = v : Next
End Sub
Sub s_right_orbit_Animate : VLM_Mv_MV_RoROrb : End Sub
Sub VLM_Mv_MV_RoROrbHi
	Dim v, x : v = s_right_orbit_high.CurrentAnimOffset
	For Each x In BP_MV_RoROrbHi : x.TransZ = v : Next
End Sub
Sub s_right_orbit_high_Animate : VLM_Mv_MV_RoROrbHi : End Sub
Sub VLM_Mv_MV_Ro7
	Dim v, x : v = s_sw7.CurrentAnimOffset
	For Each x In BP_MV_Ro7 : x.TransZ = v : Next
End Sub
Sub s_sw7_Animate : VLM_Mv_MV_Ro7 : End Sub
Sub VLM_Mv_MV_Ro8
	Dim v, x : v = s_sw8.CurrentAnimOffset
	For Each x In BP_MV_Ro8 : x.TransZ = v : Next
End Sub
Sub s_sw8_Animate : VLM_Mv_MV_Ro8 : End Sub
Sub VLM_Mv_MV_Ro9
	Dim v, x : v = s_sw9.CurrentAnimOffset
	For Each x In BP_MV_Ro9 : x.TransZ = v : Next
End Sub
Sub s_sw9_Animate : VLM_Mv_MV_Ro9 : End Sub
Sub VLM_Mv_MV_Ring1
	Dim v, x : v = s_Bumper1.CurrentRingOffset * 0.2749
	For Each x In BP_MV_Ring1 : x.TransZ = v : Next
End Sub
Sub s_Bumper1_Animate : VLM_Mv_MV_Ring1 : End Sub
Sub VLM_Mv_MV_Ring5
	Dim v, x : v = s_Bumper5.CurrentRingOffset * 0.2749
	For Each x In BP_MV_Ring5 : x.TransZ = v : Next
End Sub
Sub s_Bumper5_Animate : VLM_Mv_MV_Ring5 : End Sub
Dim VLM_MvLast(40)
Sub VLM_MvPollSub
	Dim v, x
	v = psw11.TransY
	If v <> VLM_MvLast(0) Then
		VLM_MvLast(0) = v
		For Each x In BP_MV_T11 : x.TransY = v : Next
	End If
	v = psw12.TransY
	If v <> VLM_MvLast(1) Then
		VLM_MvLast(1) = v
		For Each x In BP_MV_T12 : x.TransY = v : Next
	End If
	v = psw13.TransY
	If v <> VLM_MvLast(2) Then
		VLM_MvLast(2) = v
		For Each x In BP_MV_T13 : x.TransY = v : Next
	End If
	v = psw14.TransY
	If v <> VLM_MvLast(3) Then
		VLM_MvLast(3) = v
		For Each x In BP_MV_T14 : x.TransY = v : Next
	End If
	v = psw15.TransY
	If v <> VLM_MvLast(4) Then
		VLM_MvLast(4) = v
		For Each x In BP_MV_T15 : x.TransY = v : Next
	End If
	v = psw16.TransY
	If v <> VLM_MvLast(5) Then
		VLM_MvLast(5) = v
		For Each x In BP_MV_T16 : x.TransY = v : Next
	End If
	v = psw17.TransY
	If v <> VLM_MvLast(6) Then
		VLM_MvLast(6) = v
		For Each x In BP_MV_T17 : x.TransY = v : Next
	End If
	v = psw18.TransY
	If v <> VLM_MvLast(7) Then
		VLM_MvLast(7) = v
		For Each x In BP_MV_T18 : x.TransY = v : Next
	End If
	v = psw_ramp1.TransY
	If v <> VLM_MvLast(8) Then
		VLM_MvLast(8) = v
		For Each x In BP_MV_TRamp1 : x.TransY = v : Next
	End If
	v = psw_ramp2.TransY
	If v <> VLM_MvLast(9) Then
		VLM_MvLast(9) = v
		For Each x In BP_MV_TRamp2 : x.TransY = v : Next
	End If
	v = psw_ramp3.TransY
	If v <> VLM_MvLast(10) Then
		VLM_MvLast(10) = v
		For Each x In BP_MV_TRamp3 : x.TransY = v : Next
	End If
	v = psw_ramp4.TransY
	If v <> VLM_MvLast(11) Then
		VLM_MvLast(11) = v
		For Each x In BP_MV_TRamp4 : x.TransY = v : Next
	End If
	v = psw_hidden1.TransY
	If v <> VLM_MvLast(12) Then
		VLM_MvLast(12) = v
		For Each x In BP_MV_THid1 : x.TransY = v : Next
	End If
	v = psw_hidden2.TransY
	If v <> VLM_MvLast(13) Then
		VLM_MvLast(13) = v
		For Each x In BP_MV_THid2 : x.TransY = v : Next
	End If
	v = Sling1.TransY
	If v <> VLM_MvLast(14) Then
		VLM_MvLast(14) = v
		For Each x In BP_MV_ArmR : x.TransY = v : Next
	End If
	v = Sling2.TransY
	If v <> VLM_MvLast(15) Then
		VLM_MvLast(15) = v
		For Each x In BP_MV_ArmL : x.TransY = v : Next
	End If
	v = Sling3.TransY
	If v <> VLM_MvLast(16) Then
		VLM_MvLast(16) = v
		For Each x In BP_MV_ArmT : x.TransY = v : Next
	End If
	v = pDT1.TransZ
	If v <> VLM_MvLast(17) Then
		VLM_MvLast(17) = v
		For Each x In BP_MV_DT1 : x.TransZ = v : Next
	End If
	v = pDT1.RotX
	If v <> VLM_MvLast(18) Then
		VLM_MvLast(18) = v
		For Each x In BP_MV_DT1 : x.RotX = v : Next
	End If
	v = pDT1.RotY
	If v <> VLM_MvLast(19) Then
		VLM_MvLast(19) = v
		For Each x In BP_MV_DT1 : x.RotY = v : Next
	End If
	v = pDT2.TransZ
	If v <> VLM_MvLast(20) Then
		VLM_MvLast(20) = v
		For Each x In BP_MV_DT2 : x.TransZ = v : Next
	End If
	v = pDT2.RotX
	If v <> VLM_MvLast(21) Then
		VLM_MvLast(21) = v
		For Each x In BP_MV_DT2 : x.RotX = v : Next
	End If
	v = pDT2.RotY
	If v <> VLM_MvLast(22) Then
		VLM_MvLast(22) = v
		For Each x In BP_MV_DT2 : x.RotY = v : Next
	End If
	v = pDT3.TransZ
	If v <> VLM_MvLast(23) Then
		VLM_MvLast(23) = v
		For Each x In BP_MV_DT3 : x.TransZ = v : Next
	End If
	v = pDT3.RotX
	If v <> VLM_MvLast(24) Then
		VLM_MvLast(24) = v
		For Each x In BP_MV_DT3 : x.RotX = v : Next
	End If
	v = pDT3.RotY
	If v <> VLM_MvLast(25) Then
		VLM_MvLast(25) = v
		For Each x In BP_MV_DT3 : x.RotY = v : Next
	End If
	v = pDT4.TransZ
	If v <> VLM_MvLast(26) Then
		VLM_MvLast(26) = v
		For Each x In BP_MV_DT4 : x.TransZ = v : Next
	End If
	v = pDT4.RotX
	If v <> VLM_MvLast(27) Then
		VLM_MvLast(27) = v
		For Each x In BP_MV_DT4 : x.RotX = v : Next
	End If
	v = pDT4.RotY
	If v <> VLM_MvLast(28) Then
		VLM_MvLast(28) = v
		For Each x In BP_MV_DT4 : x.RotY = v : Next
	End If
	v = pDT5.TransZ
	If v <> VLM_MvLast(29) Then
		VLM_MvLast(29) = v
		For Each x In BP_MV_DT5 : x.TransZ = v : Next
	End If
	v = pDT5.RotX
	If v <> VLM_MvLast(30) Then
		VLM_MvLast(30) = v
		For Each x In BP_MV_DT5 : x.RotX = v : Next
	End If
	v = pDT5.RotY
	If v <> VLM_MvLast(31) Then
		VLM_MvLast(31) = v
		For Each x In BP_MV_DT5 : x.RotY = v : Next
	End If
	v = pDT6.TransZ
	If v <> VLM_MvLast(32) Then
		VLM_MvLast(32) = v
		For Each x In BP_MV_DT6 : x.TransZ = v : Next
	End If
	v = pDT6.RotX
	If v <> VLM_MvLast(33) Then
		VLM_MvLast(33) = v
		For Each x In BP_MV_DT6 : x.RotX = v : Next
	End If
	v = pDT6.RotY
	If v <> VLM_MvLast(34) Then
		VLM_MvLast(34) = v
		For Each x In BP_MV_DT6 : x.RotY = v : Next
	End If
	v = pDT7.TransZ
	If v <> VLM_MvLast(35) Then
		VLM_MvLast(35) = v
		For Each x In BP_MV_DT7 : x.TransZ = v : Next
	End If
	v = pDT7.RotX
	If v <> VLM_MvLast(36) Then
		VLM_MvLast(36) = v
		For Each x In BP_MV_DT7 : x.RotX = v : Next
	End If
	v = pDT7.RotY
	If v <> VLM_MvLast(37) Then
		VLM_MvLast(37) = v
		For Each x In BP_MV_DT7 : x.RotY = v : Next
	End If
	v = pDT8.TransZ
	If v <> VLM_MvLast(38) Then
		VLM_MvLast(38) = v
		For Each x In BP_MV_DT8 : x.TransZ = v : Next
	End If
	v = pDT8.RotX
	If v <> VLM_MvLast(39) Then
		VLM_MvLast(39) = v
		For Each x In BP_MV_DT8 : x.RotX = v : Next
	End If
	v = pDT8.RotY
	If v <> VLM_MvLast(40) Then
		VLM_MvLast(40) = v
		For Each x In BP_MV_DT8 : x.RotY = v : Next
	End If
End Sub
Set VLM_MvPoll = GetRef("VLM_MvPollSub")
Set VLM_On_LeftFlipper = GetRef("VLM_Mv_MV_LFlip")
Set VLM_On_RightFlipper = GetRef("VLM_Mv_MV_RFlip")
VLM_BakedAs.Add "rsling1", BP_MV_RubR1
VLM_BakedAs.Add "rsling2", BP_MV_RubR2
VLM_BakedAs.Add "lsling1", BP_MV_RubL1
VLM_BakedAs.Add "lsling2", BP_MV_RubL2
VLM_BakedAs.Add "tsling1", BP_MV_RubT1
VLM_BakedAs.Add "tsling2", BP_MV_RubT2

' Hidden after the table's own init (finish.script_hide_parts)
f_FL1_.Visible = 0
f_FL2_.Visible = 0
f_FL3_.Visible = 0
f_FL4_.Visible = 0
f_FL5_.Visible = 0
p_FL1_.Visible = 0
p_FL2_.Visible = 0
p_FL3_.Visible = 0
p_FL4_.Visible = 0
p_FL5_.Visible = 0
