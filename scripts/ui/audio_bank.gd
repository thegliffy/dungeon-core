extends RefCounted
class_name AudioBank

static var players: Dictionary = {}
static var music: AudioStreamPlayer
static var sfx_volume := 0.7
static var music_volume := 0.35
static var muted := false
static var ready := false
static var last: Dictionary = {}


static func setup(parent: Node) -> void:
	if ready:
		return
	for name in ["tap", "build", "trap", "hit", "death", "coin", "chest", "rank"]:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://audio/%s.wav" % name)
		parent.add_child(player)
		players[name] = player
	music = AudioStreamPlayer.new()
	var amb = load("res://audio/ambient.wav")
	if amb is AudioStreamWAV:
		amb.loop_mode = AudioStreamWAV.LOOP_FORWARD
		amb.loop_end = amb.get_length()
	music.stream = amb
	parent.add_child(music)
	ready = true
	apply()


static func bind(state: GameState) -> void:
	sfx_volume = clampf(float(state.sfx_volume) / 100.0, 0.0, 1.0)
	music_volume = clampf(float(state.music_volume) / 100.0, 0.0, 1.0)
	muted = state.muted
	apply()


static func apply() -> void:
	if music != null:
		music.volume_db = linear_to_db(0.0001 if muted else maxf(0.0001, music_volume))
		if muted or music_volume <= 0.01:
			if music.playing:
				music.stop()
		elif not music.playing:
			music.play()
	for name in players.keys():
		var player: AudioStreamPlayer = players[name]
		player.volume_db = linear_to_db(0.0001 if muted else maxf(0.0001, sfx_volume))


static func play(name: String) -> void:
	if muted or sfx_volume <= 0.01 or not players.has(name):
		return
	var now := Time.get_ticks_msec()
	var gap := 70 if name == "hit" or name == "trap" or name == "coin" else 40
	if int(last.get(name, 0)) + gap > now:
		return
	last[name] = now
	var player: AudioStreamPlayer = players[name]
	player.play()
