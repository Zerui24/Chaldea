extends "res://qa/audio_test.gd"

func pause_for(t):
	await get_tree().create_timer(t).timeout

func test(root):
	app = root
	check(Profile.no_save, "temporary profile")
	app.qa_hold = false
	var s = app.workshop.speaker
	Profile.prefs.music = 0
	Profile.prefs.sfx = 0
	Profile.prefs.voice = 80
	Profile.prefs.muted = false
	capture.buffer_length = 4
	AudioServer.add_bus_effect(0, capture)
	app.go("bench")
	await pause_for(0.48)
	var actor = app.workshop.keeper
	check(s.playing and s.audible and app.sound.narrating and s.current.id == "welcome", "greeting audible")
	var sample_start = s.elapsed
	var energy = await rms(0.55)
	check(energy > -48.0 and energy < -8.0, "Japanese voice isolated %.1f dB" % energy)
	check(s.elapsed > sample_start + 0.42 and s.elapsed < sample_start + 0.71, "speech follows audio clock")
	var sequence = s.serial
	app.workshop.point_at("grail", Vector2(943, 214), false, 0.5)
	app.workshop.point_at("shop", Vector2(942, 178), false, 0.6)
	check(s.serial == sequence and not s.pending, "silent hover")
	Profile.prefs.voice = 0
	await pause_for(0.17)
	var muted = await rms(0.31)
	check(not s.playing and not app.sound.narrating and s.subtitle() != "" and muted < -70.0, "muted with subtitles %.1f dB" % muted)
	await pause_for(1.9)
	check(s.current.is_empty() and is_zero_approx(actor._pose.vowel), "mouth at rest")
	app.go("grail")
	app.go("bench")
	app.go("materials")
	app.go("bench")
	app.go("shop")
	await pause_for(0.47)
	check(s.serial == sequence + 1 and s.category == "shop" and not s.playing, "debounced pane")
	Profile.prefs.voice = 72
	s.cue("heal")
	await pause_for(0.27)
	check(s.category == "heal" and s.playing and app.sound.narrating, "priority reply")
	sequence = s.serial
	for j in 8:
		s.cue("heal")
		s.cue("tap")
		s.cue("boost")
	check(s.serial == sequence and not s.pending and s.max_polyphony == 1, "rapid clicks cannot stack or cut success")
	await pause_for(0.18)
	var moving = false
	var quiet = false
	for i in 45:
		await get_tree().process_frame
		var lip = actor._pose._p[21]
		if lip > 0.31: moving = true
		if lip < 0.15: quiet = true
	check(moving and quiet, "open and closed lips")
	Profile.prefs.muted = true
	await pause_for(0.14)
	check(not s.playing and not app.sound.narrating and await rms(0.2) < -70.0, "mute all")
	Profile.prefs.muted = false
	app.go("home")
	check(not s.playing and s.current.is_empty() and not s.pending and not app.workshop.keeper, "speaker released")
	app.go("bench")
	check(s.current.id != "welcome" and s.playing, "alternate greeting")
	app.go("home")
	await pause_for(0.17)
	check(await rms(0.33) < -70.0 and not s.playing, "instant departure cancels audio")
	AudioServer.remove_bus_effect(0, 0)
	print("SPEECH QA ", success)
	app.exit_game(0 if success else 2)
