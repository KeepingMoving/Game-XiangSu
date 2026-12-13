extends RefCounted
## B008 茶棚、B027 塘沿。家具外廓同时生成碰撞和行走避让区。
const RACK:=Vector3(-31.04,0,39.93)
const RAIN:=Vector3(-30.75,0,36.92)
const SHADOW:=Vector3(-22.83,0,11.48)
const BENCH:=SHADOW+Vector3(1.08,0,0.61)
const GUEST:=SHADOW+Vector3(-1.03,0,0.58)
const FURNITURE:=[
	[RACK,Vector3(0.98,0.58,0.69)],
	[SHADOW,Vector3(0.94,0.48,0.51)],
	[BENCH,Vector3(0.82,0.42,0.43)],
	[GUEST,Vector3(0.86,0.41,0.41)],
	[SHADOW+Vector3(-1.60,0,0.12),Vector3(0.13,2.53,1.42)],
	[SHADOW+Vector3(1.61,0,0.12),Vector3(0.12,2.53,1.42)]
]
