extends RefCounted
## Sonidos generados por código (no hace falta ningún archivo de audio).

static func _wav(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


static func noise_burst(duration: float, decay: float, lowpass: float, thump: float = 0.0) -> AudioStreamWAV:
	var rate = 22050
	var n = int(duration * rate)
	var data = PackedByteArray()
	data.resize(n * 2)
	var lp = 0.0
	var norm = 0.45 / (sqrt(lowpass / (2.0 - lowpass)) * 0.577)
	for i in n:
		var t = float(i) / rate
		var env = exp(-t * decay)
		lp += (randf_range(-1.0, 1.0) - lp) * lowpass
		var s = lp * env * norm
		s += sin(TAU * 55.0 * t) * exp(-t * 9.0) * thump
		s = clampf(s, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 30000.0))
	return _wav(data, rate)


static func beep(freq: float, dur: float) -> AudioStreamWAV:
	var rate = 22050
	var n = int(dur * rate)
	var data = PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t = float(i) / rate
		var s = sin(TAU * freq * t) * 0.4 + sin(TAU * freq * 1.5 * t) * 0.2
		s *= exp(-t * 9.0)
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000.0))
	return _wav(data, rate)


static func engine_loop() -> AudioStreamWAV:
	var rate = 22050
	var n = 11025  # 0.5 s -> las frecuencias son múltiplos de 2 Hz para que el loop sea limpio
	var data = PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t = float(i) / rate
		var s = sin(TAU * 70.0 * t) * 0.5 + sin(TAU * 140.0 * t) * 0.35 + sin(TAU * 210.0 * t) * 0.2 + sin(TAU * 280.0 * t) * 0.1
		s *= 1.0 + 0.25 * sin(TAU * 20.0 * t)
		data.encode_s16(i * 2, int(clampf(s * 0.6, -1.0, 1.0) * 28000.0))
	var w = _wav(data, rate)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


static func lamp_hum_loop() -> AudioStreamWAV:
	# Un segundo con ciclos enteros para que la unión del bucle no produzca clics.
	const RATE = 12000
	var data := PackedByteArray()
	data.resize(RATE * 2)
	for i in RATE:
		var t := TAU * float(i) / RATE
		var hum := 0.29 * sin(120.0 * t) + 0.15 * sin(240.0 * t) + 0.085 * sin(360.0 * t)
		hum += 0.055 * sin(600.0 * t) + 0.035 * sin(960.0 * t)
		hum *= 0.91 + 0.09 * cos(3.0 * t)
		data.encode_s16(i * 2, roundi(32767.0 * hum))
	var stream := _wav(data, RATE)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = RATE
	return stream


static func music_loop() -> AudioStreamWAV:
	## Loop lo-fi / synthwave suave: pad + bajo + arpegio + kick + hi-hat (Am - F - C - G)
	var rate = 11025
	var bpm = 96.0
	var beat = 60.0 / bpm
	var bar = beat * 4.0
	var chords = [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]]
	var basses = [45, 41, 36, 43]
	var n = int(bar * 4.0 * rate)
	var data = PackedByteArray()
	data.resize(n * 2)
	var cf = []
	for ch in chords:
		var fs = []
		for note in ch:
			fs.append(440.0 * pow(2.0, (note - 69) / 12.0))
		cf.append(fs)
	var bf = []
	for b in basses:
		bf.append(440.0 * pow(2.0, (b - 69) / 12.0))
	for i in n:
		var t = float(i) / rate
		var ci = int(t / bar) % 4
		var tb = t - int(t / bar) * bar
		var fs = cf[ci]
		var env = minf(1.0, tb / 0.35) * minf(1.0, (bar - tb) / 0.35)
		var s = (sin(TAU * fs[0] * t) + sin(TAU * fs[1] * t) + sin(TAU * fs[2] * t * 1.002)) * 0.07 * env
		var tbeat = fmod(tb, beat)
		s += sin(TAU * bf[ci] * t) * 0.22 * exp(-tbeat * 2.2)
		var step = int(tb / (beat * 0.5))
		var ts = tb - step * beat * 0.5
		var af = fs[step % 3] * 2.0
		s += sin(TAU * af * ts) * exp(-ts * 7.0) * 0.12
		s += sin(TAU * (45.0 + 90.0 * exp(-tbeat * 28.0)) * tbeat) * exp(-tbeat * 8.0) * 0.32
		var th = fmod(tb + beat * 0.5, beat)
		s += randf_range(-1.0, 1.0) * exp(-th * 55.0) * 0.07
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 26000.0))
	var w = _wav(data, rate)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


static func heli_loop() -> AudioStreamWAV:
	## Rotor: golpeteo grave a 10 Hz + turbina
	var rate = 11025
	var n = 5512  # ~0.5 s (5 palas)
	n = 11025 / 2
	var data = PackedByteArray()
	data.resize(n * 2)
	var lp = 0.0
	for i in n:
		var t = float(i) / rate
		var tp = fmod(t, 0.1)
		var env = exp(-tp * 38.0)
		lp += (randf_range(-1.0, 1.0) - lp) * 0.12
		var s = lp * env * 2.2 + sin(TAU * 40.0 * t) * 0.22 * (0.4 + 0.6 * env)
		s += sin(TAU * 420.0 * t) * 0.03 + randf_range(-1.0, 1.0) * 0.03
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 26000.0))
	var w = _wav(data, rate)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w



static func rain_loop() -> AudioStreamWAV:
	var rate = 16000
	var n = 16000
	var data = PackedByteArray()
	data.resize(n * 2)
	var lp = 0.0
	for i in n:
		lp += (randf_range(-1.0, 1.0) - lp) * 0.6
		data.encode_s16(i * 2, int(clampf(lp * 0.5, -1.0, 1.0) * 28000.0))
	var w = _wav(data, rate)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


static func wind_loop() -> AudioStreamWAV:
	var rate = 11025
	var n = 22050
	var data = PackedByteArray()
	data.resize(n * 2)
	var lp = 0.0
	for i in n:
		var t = float(i) / rate
		lp += (randf_range(-1.0, 1.0) - lp) * 0.03
		var amp = 0.6 + 0.4 * sin(TAU * 0.5 * t)
		data.encode_s16(i * 2, int(clampf(lp * amp * 3.2, -1.0, 1.0) * 26000.0))
	var w = _wav(data, rate)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w
