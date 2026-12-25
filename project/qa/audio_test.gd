extends Node

var app
var capture = AudioEffectCapture.new()
var success = true

func check(ok, title):
	success = success and ok
	print("Audio ", title, " ", ok)

func rms(seconds):
	capture.clear_buffer()
	await get_tree().create_timer(seconds).timeout
	var n = capture.get_frames_available()
	if n < 480: return -150
	var data = capture.get_buffer(n)
	var energy = 0.0
	for point in data: energy += point.length_squared()
	return linear_to_db(maxf(1e-07, sqrt(energy / (2 * n))))

func sample(offset):
	app.sound.music.play(offset)
	await get_tree().create_timer(0.24).timeout
	return await rms(0.7)

func test(root):
	app = root
	capture.buffer_length = 4
	AudioServer.add_bus_effect(0, capture)
	var snd = app.sound
	check(snd.fx_bank.size() == 31, "18 legacy and 13 player-supplied effects")
	var take = snd.fx_bank.card_take
	check(not take.loop and absf(take.get_length() - 0.293) < 0.01, "trimmed physical card sound")
	check(snd.SETS.fan.size() == 1 and snd.SETS.fan[0][0] == "card_take", "one clean card pickup per turn")
	check(snd.SETS.rip[0][0] == "paper_rip" and snd.SETS.reel_pull[1][0] == "riffle", "separate pack tear and reel lever")
	for key in snd.fx_bank: check(snd.fx_bank[key] != null and snd.fx_bank[key].get_length() > 0.01, key)
	for event in snd.SETS:
		for note in snd.SETS[event]:
			check(snd.fx_bank.has(note[0]), "source for " + event + " / " + note[0])
			if note[0] in snd.ENTRY: check(event == "workshop_entry", "door exclusive to visit")
	snd.trigger("workshop_entry")
	check(not snd.visiting and not snd.history.has("workshop_entry"), "no door outside visit")
	app.go("bench")
	check(snd.visiting and snd.history.count("workshop_entry") == 1, "one entry sound")
	var music = snd.music
	await get_tree().create_timer(0.52).timeout
	var audible_door = 0
	for player in snd.voices:
		if player.playing and player.stream in [snd.fx_bank.door_bell, snd.fx_bank.door_wood]: audible_door += 1
	print("Entry audio layers ", audible_door)
	check(audible_door == 2, "door and bell overlap")
	var first = music.get_playback_position()
	var stream = music.stream
	for page in ["grail", "bench", "materials", "bench", "shop"]:
		app.go(page)
		await get_tree().create_timer(0.07).timeout
		check(music.stream == stream and music.get_playback_position() >= first, "workshop continued " + page)
	check(snd.history.count("workshop_entry") == 1, "no repeat between workshop pages")
	var mark_shop = Lib.audio.workshop
	check(snd.scene == "workshop" and stream is AudioStreamWAV and stream.loop_mode == 1, "workshop has its own PCM loop")
	music.play(mark_shop.loopOut - 0.24)
	await get_tree().create_timer(0.64).timeout
	var restart = music.get_playback_position()
	check(restart > mark_shop.loopIn and restart < mark_shop.loopIn + 1.0, "Treasure Bazaar B loop " + str(restart))
	app.go("summon")
	check(snd.scene == "archive" and snd.music.stream != stream, "original gallery music")
	app.go("bench")
	check(snd.history.count("workshop_entry") == 2, "another visit plays again")
	app.go("home")
	check(not snd.visiting, "leave workshop")
	for note in snd.pending: check(not note[1][0] in snd.ENTRY, "no stale door after exit")
	for player in snd.voices: check(not player.playing or player.stream not in [snd.fx_bank.door_bell, snd.fx_bank.door_wood], "door stops at exit")
	app.go("guide")
	app.go("codex")
	check(snd.scene == "archive" and not snd.visiting and snd.history.count("workshop_entry") == 2, "guide music cannot ring the bell")
	app.go("home")
	app.start()
	music = snd.music
	await get_tree().create_timer(0.84).timeout
	var pcm = music.stream
	var a = roundi(Lib.audio.loopIn * 48000)
	var b = roundi(Lib.audio.loopOut * 48000)
	check(pcm.loop_begin == a and pcm.loop_end == b and pcm.loop_mode == 1, "PCM markers %d - %d" % [a, b])
	music.play(Lib.audio.loopOut - 0.24)
	await get_tree().create_timer(0.64).timeout
	var looped = music.get_playback_position()
	check(looped > Lib.audio.loopIn and looped < Lib.audio.loopIn + 1, "A once, B loop → " + str(looped))
	var playing = await sample(20)
	app.back()
	var paused_at = music.get_playback_position()
	await get_tree().create_timer(0.42).timeout
	check(music.get_playback_position() > paused_at, "pause clock advances")
	var quiet = await sample(20)
	check(playing > -52 and quiet < playing - 8.8 and quiet > playing - 12.6, "duck %.2f dB → %.2f dB" % [playing, quiet])
	app.dispatch("settings")
	check(snd.duck and snd.scene == "battle", "settings in battle")
	app.back()
	app.back()
	check(not snd.duck and music.playing, "restored")
	app.s.finish("win")
	app.sync()
	music = snd.music
	await get_tree().create_timer(0.35).timeout
	check(pcm.loop_mode == 0 and music.get_playback_position() > Lib.audio.loopOut, "C coda")
	app.qa_hold = true
	for chapter in [1, 2]:
		var key = "battle" + str(chapter + 1)
		var mark = Lib.audio[key]
		snd.enter("battle", false, chapter)
		var player = snd.music
		var song = player.stream
		await get_tree().create_timer(0.32).timeout
		check(snd.battle_key == key and song.loop_begin == roundi(mark.loopIn * 48000.0) and song.loop_end == roundi(mark.loopOut * 48000.0) and song.loop_mode == 1, key + " PCM markers")
		check(player.playing and player.get_playback_position() < 1.0, key + " A")
		player.play(mark.loopOut - 0.24)
		await get_tree().create_timer(0.64).timeout
		var loop = player.get_playback_position()
		check(loop > mark.loopIn and loop < mark.loopIn + 1.0, key + " B loop " + str(loop))
		snd.enter("ending", false, chapter)
		await get_tree().create_timer(0.39).timeout
		check(snd.music.stream == song and song.loop_mode == 0 and snd.music.get_playback_position() > mark.loopOut, key + " C coda")
	Profile.prefs.music = 0
	await get_tree().create_timer(1.1).timeout
	var silence = await rms(0.25)
	snd.trigger("jackpot")
	var chime = await rms(0.76)
	print("Audio no music ", silence, " dB  SFX only ", chime, " dB")
	check(silence < -72 and chime > -60, "SFX independent")
	Profile.prefs.muted = true
	await get_tree().create_timer(1.0).timeout
	snd.trigger("win")
	var mute = await rms(0.46)
	check(mute < -70, "mute")
	AudioServer.remove_bus_effect(0, 0)
	print("AUDIO QA ", success)
	app.exit_game(0 if success else 2)
