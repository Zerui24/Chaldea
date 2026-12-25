extends RefCounted
const Bench = preload("res://system/benchmark.gd")

func run():
	var b = Bench.new("home", 1152)
	var bins = []
	var sum = 0.0
	var start = Time.get_ticks_usec()
	for i in 960:
		var before = Time.get_ticks_usec()
		b.step(1.0 / 60)
		var cost = (Time.get_ticks_usec() - before) * 0.001
		if i >= 120:
			bins.append(cost)
			sum += cost
		if i % 240 == 239: print("Stress t=", b.run.t, " enemies=", b.run.enemies.size(), " kills=", b.run.kill, " hits=", b.run.dealt)
	bins.sort()
	print("CPU 155 enemies / 5+1 / 5 / 960 ticks, 120 warmup / mean_ms=", sum / bins.size(), " p50=", bins[bins.size() / 2], " p95=", bins[floori(bins.size() * 0.95)], " p99=", bins[floori(bins.size() * 0.99)], " max=", bins.back(), " real_s=", (Time.get_ticks_usec() - start) * 1e-06)
	return b.run.enemies.size() == 155 and b.run.kill > 0 and b.run.offense().size() == 6 and b.run.slots[0].size() == 5 and b.run.slots[1].size() == 5
