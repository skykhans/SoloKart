extends RefCounted

const RATE := 22050
const BASS := [38, 34, 41, 36, 38, 34, 43, 36]
const LEAD := [
	69,
	72,
	74,
	77,
	76,
	72,
	69,
	65,
	65,
	69,
	72,
	74,
	77,
	74,
	72,
	69,
	69,
	72,
	76,
	79,
	81,
	79,
	76,
	72,
	67,
	72,
	74,
	76,
	74,
	72,
	67,
	64
]


static func track(racing: bool, final_lap := false) -> AudioStreamWAV:
	var step := 3675 if final_lap else (4410 if racing else 6615)
	var bytes := PackedByteArray()
	bytes.resize(step * 64 * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 997
	for beat in 64:
		var root := midi(BASS[beat / 8])
		var lead := midi(LEAD[beat % 32] + (12 if beat >= 32 and beat % 4 == 3 else 0))
		for i in step:
			var t := float(i) / RATE
			var phase := TAU * t
			var gate := minf(t * 250, 1) * minf((step - i) * 0.004, 1)
			var value := (sin(lead * phase) + 0.2 * sin(lead * phase * 2)) * exp(-t * 11) * 0.31
			value += sin(root * phase * (2 if beat % 4 == 3 else 1)) * exp(-t * 6) * 0.36
			var noise := rng.randf_range(-1, 1)
			if beat % 2 == 0:
				value += sin(phase * (49 + 75 * exp(-t * 17))) * exp(-t * 19) * 0.5
			if beat % 4 == 2:
				value += noise * exp(-t * 26) * 0.36
			if racing or beat % 2:
				value += noise * exp(-t * 120) * 0.25
			if final_lap:
				var offbeat := t - step * 0.5 / RATE
				if offbeat >= 0:
					value += (0.24 * sin(TAU * root * 3 * offbeat) + noise * 0.16) * exp(-offbeat * 30)
				if beat % 4 == 3:
					value += noise * 0.25 * exp(-t * 45.0)
			bytes.encode_s16(2 * (beat * step + i), int(value * gate * 17200))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = bytes
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = step * 64
	return clip


static func midi(note: int) -> float:
	return 440 * pow(2.0, (note - 69) / 12.0)
