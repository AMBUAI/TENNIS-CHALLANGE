extends Node
## Manages arcade SFX playback and background music with independent toggles.

signal settings_changed

var sfx_enabled: bool = true
var music_enabled: bool = true

var _sfx_players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer
var _streams: Dictionary = {}

const SFX_FILES := {
	"throw": "res://assets/audio/throw.wav",
	"hit_return": "res://assets/audio/hit_return.wav",
	"smash_windup": "res://assets/audio/smash_windup.wav",
	"smash_hit": "res://assets/audio/smash_hit.wav",
	"dodge": "res://assets/audio/dodge.wav",
	"damage": "res://assets/audio/damage.wav",
	"score": "res://assets/audio/score.wav",
	"unlock": "res://assets/audio/unlock.wav",
	"victory": "res://assets/audio/victory.wav",
	"defeat": "res://assets/audio/defeat.wav",
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SFX_FILES:
		var path: String = SFX_FILES[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	_bgm_player.volume_db = -10.0
	add_child(_bgm_player)
	var bgm_path := "res://assets/audio/bgm_loop.wav"
	if ResourceLoader.exists(bgm_path):
		var stream := load(bgm_path)
		if stream is AudioStreamWAV:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
		_bgm_player.stream = stream
		_bgm_player.finished.connect(_on_bgm_finished)
		if music_enabled:
			_bgm_player.play()

func _on_bgm_finished() -> void:
	if music_enabled and _bgm_player.stream != null:
		_bgm_player.play()

func play_sfx(name: String, pitch_scale: float = 1.0) -> void:
	if not sfx_enabled:
		return
	var stream: AudioStream = _streams.get(name, null)
	if stream == null:
		return
	for p in _sfx_players:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = pitch_scale
			p.play()
			return
	# Fallback to first player if pool is saturated.
	_sfx_players[0].stream = stream
	_sfx_players[0].pitch_scale = pitch_scale
	_sfx_players[0].play()

func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled
	settings_changed.emit()

func set_music_enabled(enabled: bool) -> void:
	music_enabled = enabled
	if music_enabled:
		if not _bgm_player.playing and _bgm_player.stream != null:
			_bgm_player.play()
	else:
		_bgm_player.stop()
	settings_changed.emit()

func toggle_sfx() -> bool:
	set_sfx_enabled(not sfx_enabled)
	return sfx_enabled

func toggle_music() -> bool:
	set_music_enabled(not music_enabled)
	return music_enabled
