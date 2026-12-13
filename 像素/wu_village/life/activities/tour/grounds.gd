extends RefCounted
## 固定陈设同时写入人行碰撞和寻路网格。可移动的小道具不改变街道。
const STOVE:=Vector3(30.74,0,-16.84)
const BENCH:=Vector3(32.44,0,-16.82)
const DYE:=Vector3(-43.13,0,-33.04)
const SMELLS:=Vector3(-66.21,0,-33.17)
const FRAME:=Vector3(19.74,0,22.83)
const RADIO:=Vector3(-0.76,0,-17.78)
const COVER:=Vector3(30.74,0,-18.12)
const FURNITURE:=[
	[DYE,Vector3(0.51,0.38,0.51)],
	[SMELLS,Vector3(0.96,0.47,0.37)],
	[STOVE,Vector3(0.58,0.70,0.58)],
	[BENCH,Vector3(0.85,0.81,0.63)],
	[RADIO,Vector3(1.17,0.94,0.39)],
	[COVER,Vector3(0.89,0.83,0.57)],
	[FRAME+Vector3(1.81,0,0),Vector3(2.54,0.88,0.14)],
	[FRAME-Vector3(1.04,0,0),Vector3(0.98,0.85,0.14)],
]
