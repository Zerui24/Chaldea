extends Resource

@export var body_height: float = 96.0
@export_range (4.4, 6.0, 0.05) var heads: float = 5.0
@export var shoulder_span: float = 12.6
@export var upper_arm: float = 18.5
@export var forearm: float = 17.2
@export var hip_span: float = 7.6
@export var thigh: float = 24.3
@export var shin: float = 23.6
@export var hip_height: float = 48.7
@export var hand_gap: float = 7.5
@export var pace: float = 12.6
@export var cape_length: float = 53.0

func valid():
	return body_height > 0 and heads > 3.0 and hip_height > 8 and hip_height < 100.0 - 100.0 / heads - 5.0 and shoulder_span > 0 and hip_span > 0 and minf(minf(upper_arm, forearm), minf(thigh, shin)) > 0 and hand_gap > 0 and hand_gap < upper_arm + forearm and pace >= 0
