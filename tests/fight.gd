extends RefCounted
## The fight every test, still and take plays: the keys of one player by the clock of the game (hit stop does not move that clock), so the same keys meet
## the same enemies with every effect off and with every effect on. tools/find_fight.gd found it: [game second, action, down].

const SECONDS := 20.0
const KEYS := [
	[0.917, "left", true], [0.917, "up", true], [0.967, "left", false], [0.967, "up", false],
	[1.700, "attack", true], [1.750, "attack", false], [2.300, "attack", true], [2.350, "attack", false],
	[2.883, "attack", true], [2.933, "attack", false], [3.000, "right", true], [3.000, "down", true],
	[3.133, "right", false], [3.133, "down", false], [3.417, "attack", true], [3.467, "attack", false],
	[4.067, "attack", true], [4.117, "attack", false], [4.617, "attack", true], [4.667, "attack", false],
	[4.733, "left", true], [4.867, "left", false], [5.200, "attack", true], [5.250, "attack", false],
	[5.717, "attack", true], [5.767, "attack", false], [6.300, "attack", true], [6.350, "attack", false],
	[6.417, "right", true], [6.417, "up", true], [6.550, "right", false], [6.550, "up", false],
	[6.850, "attack", true], [6.900, "attack", false], [7.367, "attack", true], [7.417, "attack", false],
	[7.983, "attack", true], [8.033, "attack", false], [8.100, "left", true], [8.100, "down", true],
	[8.233, "left", false], [8.233, "down", false], [8.583, "attack", true], [8.633, "attack", false],
	[9.183, "attack", true], [9.233, "attack", false], [9.750, "attack", true], [9.800, "attack", false],
	[9.867, "right", true], [10.000, "right", false], [10.350, "attack", true], [10.400, "attack", false],
	[10.933, "attack", true], [10.983, "attack", false], [11.483, "attack", true], [11.533, "attack", false],
	[11.600, "left", true], [11.600, "up", true], [11.733, "left", false], [11.733, "up", false],
	[12.100, "attack", true], [12.150, "attack", false], [12.650, "attack", true], [12.700, "attack", false],
	[13.183, "attack", true], [13.233, "attack", false], [13.300, "right", true], [13.300, "down", true],
	[13.433, "right", false], [13.433, "down", false], [13.717, "attack", true], [13.767, "attack", false],
	[14.283, "attack", true], [14.333, "attack", false], [14.867, "attack", true], [14.917, "attack", false],
	[14.983, "left", true], [15.117, "left", false], [15.400, "attack", true], [15.450, "attack", false],
	[15.933, "attack", true], [15.983, "attack", false], [16.550, "attack", true], [16.600, "attack", false],
	[16.667, "right", true], [16.667, "up", true], [16.800, "right", false], [16.800, "up", false],
	[17.150, "attack", true], [17.200, "attack", false], [17.783, "attack", true], [17.833, "attack", false],
	[18.417, "attack", true], [18.467, "attack", false], [18.533, "left", true], [18.533, "down", true],
	[18.667, "left", false], [18.667, "down", false], [19.017, "attack", true], [19.067, "attack", false],
	[19.633, "attack", true], [19.683, "attack", false],
]

## The same 20 seconds with other enemies, for the takes that need more of the fight than seed 3 has (docs/shot-list.md): fight_seed: keys.
const OTHER_KEYS := {
	15: [
		[0.917, "left", true], [0.917, "up", true], [0.967, "left", false], [0.967, "up", false],
		[1.700, "attack", true], [1.750, "attack", false], [2.267, "attack", true], [2.317, "attack", false],
		[2.833, "attack", true], [2.883, "attack", false], [2.950, "right", true], [2.950, "down", true],
		[3.083, "right", false], [3.083, "down", false], [3.467, "attack", true], [3.517, "attack", false],
		[4.050, "attack", true], [4.100, "attack", false], [4.633, "attack", true], [4.683, "attack", false],
		[4.750, "left", true], [4.883, "left", false], [5.250, "attack", true], [5.300, "attack", false],
		[5.850, "attack", true], [5.900, "attack", false], [6.367, "attack", true], [6.417, "attack", false],
		[6.483, "right", true], [6.483, "up", true], [6.617, "right", false], [6.617, "up", false],
		[6.883, "attack", true], [6.933, "attack", false], [7.450, "attack", true], [7.500, "attack", false],
		[7.983, "attack", true], [8.033, "attack", false], [8.100, "left", true], [8.100, "down", true],
		[8.233, "left", false], [8.233, "down", false], [8.517, "attack", true], [8.567, "attack", false],
		[9.167, "attack", true], [9.217, "attack", false], [9.800, "attack", true], [9.850, "attack", false],
		[9.917, "right", true], [10.050, "right", false], [10.383, "attack", true], [10.433, "attack", false],
		[10.950, "attack", true], [11.000, "attack", false], [11.567, "attack", true], [11.617, "attack", false],
		[11.683, "left", true], [11.683, "up", true], [11.817, "left", false], [11.817, "up", false],
		[12.083, "attack", true], [12.133, "attack", false], [12.617, "attack", true], [12.667, "attack", false],
		[13.133, "attack", true], [13.183, "attack", false], [13.250, "right", true], [13.250, "down", true],
		[13.383, "right", false], [13.383, "down", false], [13.733, "attack", true], [13.783, "attack", false],
		[14.267, "attack", true], [14.317, "attack", false], [14.817, "attack", true], [14.867, "attack", false],
		[14.933, "left", true], [15.067, "left", false], [15.400, "attack", true], [15.450, "attack", false],
		[15.967, "attack", true], [16.017, "attack", false], [16.500, "attack", true], [16.550, "attack", false],
		[16.617, "right", true], [16.617, "up", true], [16.750, "right", false], [16.750, "up", false],
		[17.083, "attack", true], [17.133, "attack", false], [17.667, "attack", true], [17.717, "attack", false],
		[18.267, "attack", true], [18.317, "attack", false], [18.383, "left", true], [18.383, "down", true],
		[18.517, "left", false], [18.517, "down", false], [18.850, "attack", true], [18.900, "attack", false],
		[19.450, "attack", true], [19.500, "attack", false], [19.967, "attack", true],
	],
	12: [
		[0.917, "right", true], [0.967, "right", false], [1.700, "attack", true], [1.750, "attack", false],
		[2.333, "attack", true], [2.383, "attack", false], [2.983, "attack", true], [3.033, "attack", false],
		[3.100, "left", true], [3.100, "up", true], [3.233, "left", false], [3.233, "up", false],
		[3.633, "attack", true], [3.683, "attack", false], [4.183, "attack", true], [4.233, "attack", false],
		[4.783, "attack", true], [4.833, "attack", false], [4.900, "right", true], [4.900, "down", true],
		[5.033, "right", false], [5.033, "down", false], [5.383, "attack", true], [5.433, "attack", false],
		[5.983, "attack", true], [6.033, "attack", false], [6.583, "attack", true], [6.633, "attack", false],
		[6.700, "left", true], [6.833, "left", false], [7.133, "attack", true], [7.183, "attack", false],
		[7.700, "attack", true], [7.750, "attack", false], [8.250, "attack", true], [8.300, "attack", false],
		[8.367, "right", true], [8.367, "up", true], [8.500, "right", false], [8.500, "up", false],
		[8.867, "attack", true], [8.917, "attack", false], [9.383, "attack", true], [9.433, "attack", false],
		[9.900, "attack", true], [9.950, "attack", false], [10.017, "left", true], [10.017, "down", true],
		[10.150, "left", false], [10.150, "down", false], [10.467, "attack", true], [10.517, "attack", false],
		[11.000, "attack", true], [11.050, "attack", false], [11.550, "attack", true], [11.600, "attack", false],
		[11.667, "right", true], [11.800, "right", false], [12.083, "attack", true], [12.133, "attack", false],
		[12.600, "attack", true], [12.650, "attack", false], [13.233, "attack", true], [13.283, "attack", false],
		[13.350, "left", true], [13.350, "up", true], [13.483, "left", false], [13.483, "up", false],
		[13.783, "attack", true], [13.833, "attack", false], [14.400, "attack", true], [14.450, "attack", false],
		[15.000, "attack", true], [15.050, "attack", false], [15.117, "right", true], [15.117, "down", true],
		[15.250, "right", false], [15.250, "down", false], [15.533, "attack", true], [15.583, "attack", false],
		[16.117, "attack", true], [16.167, "attack", false], [16.750, "attack", true], [16.800, "attack", false],
		[16.867, "left", true], [17.000, "left", false], [17.383, "attack", true], [17.433, "attack", false],
		[17.933, "attack", true], [17.983, "attack", false], [18.567, "attack", true], [18.617, "attack", false],
		[18.683, "right", true], [18.683, "up", true], [18.817, "right", false], [18.817, "up", false],
		[19.133, "attack", true], [19.183, "attack", false], [19.700, "attack", true], [19.750, "attack", false],
	],
}

var keys: Array = KEYS
var game := 0.0
var next := 0


## Call once per physics tick with that tick's delta, before the player's own _physics_process.
func play(delta: float) -> void:
	while next < keys.size() and float(keys[next][0]) <= game + 0.001:
		if keys[next][2]:
			Input.action_press(keys[next][1])
		else:
			Input.action_release(keys[next][1])
		next += 1
	game += delta


static func let_go() -> void:
	for action: String in ["left", "right", "up", "down", "attack"]:
		Input.action_release(action)
