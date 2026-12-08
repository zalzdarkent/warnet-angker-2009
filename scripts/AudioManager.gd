extends Node

var _sfx_players: Dictionary = {}
var _amb_player: AudioStreamPlayer

const SFX_PATHS := {
	"click": "res://audio/sfx_click.wav",
	"door_bell": "res://audio/sfx_door_bell.wav",
	"mirc": "res://audio/sfx_mirc.wav",
	"horror": "res://audio/sfx_horror_sting.wav",
	"heart_beep": "res://audio/sfx_heart_beep.wav",
	"power_down": "res://audio/sfx_power_down.wav",
}

func _ready() -> void:
	for key in SFX_PATHS.keys():
		var player := AudioStreamPlayer.new()
		player.stream = load(SFX_PATHS[key])
		player.volume_db = -4.0
		add_child(player)
		_sfx_players[key] = player

	_amb_player = AudioStreamPlayer.new()
	var amb_stream := load("res://audio/amb_crt_hum.wav")
	if amb_stream is AudioStreamWAV:
		amb_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		amb_stream.loop_begin = 0
		amb_stream.loop_end = int(amb_stream.data.size() / 2.0)
	_amb_player.stream = amb_stream
	_amb_player.volume_db = -14.0
	add_child(_amb_player)

func start_ambient() -> void:
	if _amb_player and not _amb_player.playing:
		_amb_player.play()

func stop_ambient() -> void:
	if _amb_player and _amb_player.playing:
		_amb_player.stop()

func play_sfx(sfx_name: String, volume_offset: float = 0.0) -> void:
	if not _sfx_players.has(sfx_name):
		return
	var player: AudioStreamPlayer = _sfx_players[sfx_name]
	player.volume_db = -4.0 + volume_offset
	player.play()
