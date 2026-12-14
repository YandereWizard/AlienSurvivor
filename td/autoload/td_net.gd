extends Node
## Tower-defense session transport. Idle during the survivor game.
## The peer lives here so lobby -> match scene changes keep the connection.

const LOBBY_SCENE := "res://td/scenes/lobby.tscn"
const MATCH_SCENE := "res://td/scenes/match.tscn"
const TITLE_SCENE := "res://scenes/ui/title.tscn"

var scripted: bool = false
var shot_path: String = ""
var report_path: String = ""
var quit_after_report: bool = false
var build_demo: bool = false
var gallery_dir: String = ""
var showcase_dir: String = ""
var upgrade_demo: bool = false
var lane_demo: bool = false
var draft_cap: bool = false
## Host pops one grape through its whole split chain. Clients count the pops.
var pop_chain: bool = false
var ui_shot_dir: String = ""
var reward_demo: bool = false
var reward_shot_dir: String = ""
var reward_seed: int = 0
## Directory for a real-match pop capture. Empty during normal play.
var juice_capture: String = ""
## Directory for the feet-sort check. Empty during normal play.
var sort_probe: String = ""
## Directory for the open-ground skin captures. Empty during normal play.
var skin_show: String = ""
var weapon_picks: Dictionary = {}
## Peer id -> skin id. The host collects these before the match starts.
var skin_picks: Dictionary = {}
## Command-line override so two local instances can wear different skins.
var skin_override: String = ""
## Host's map. Clients copy it from the lobby roster and from travel_to_match.
var map_id: StringName = &"farm_test"
var queue_host: bool = false
var queue_join: bool = false
var join_address: String = "127.0.0.1"
## In-process tests set this so a disconnect does not change the scene.
var suppress_scene_changes: bool = false

var _transport: TdTransport
var _leaving: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func make_transport() -> TdTransport:
	# SteamMultiplayerPeer plugs in here once GodotSteam and an App ID exist.
	return TdENetTransport.new()


func port() -> int:
	var data := TdCatalog.balance()
	if data == null:
		return 24590
	return int(data.net_port)


func apply_map(id: String) -> void:
	var key := StringName(id.strip_edges())
	if key == &"" or TdCatalog.map_by_id(key) == null:
		key = &"farm_test"
	map_id = key


func local_skin() -> StringName:
	if skin_override.strip_edges() != "":
		return SkinCatalog.normalize(skin_override)
	if Game:
		return SkinCatalog.normalize(String(Game.skin_id))
	return &"pebble"


func skin_for(peer: int) -> StringName:
	if skin_picks.has(peer):
		return SkinCatalog.normalize(String(skin_picks[peer]))
	if multiplayer.multiplayer_peer != null and peer == multiplayer.get_unique_id():
		return local_skin()
	return &"pebble"


func note_skin(sender: int, id: String) -> void:
	if sender <= 0:
		return
	skin_picks[sender] = String(SkinCatalog.normalize(id))


func weapon_for(peer: int) -> StringName:
	var picked: Variant = weapon_picks.get(peer, "zapper")
	var name := String(picked)
	if not TdProgress.has_weapon(name):
		return &"zapper"
	return StringName(name)


func max_players() -> int:
	var data := TdCatalog.balance()
	if data == null:
		return 4
	return int(data.max_players)


func host(listen_port: int = -1) -> Error:
	close()
	var use_port := port() if listen_port < 0 else listen_port
	_transport = make_transport()
	var peer := _transport.host(use_port, maxi(max_players() - 1, 1))
	if peer == null:
		_transport = null
		return ERR_CANT_CREATE
	multiplayer.multiplayer_peer = peer
	return OK


func join(address: String, listen_port: int = -1) -> Error:
	close()
	var use_port := port() if listen_port < 0 else listen_port
	_transport = make_transport()
	var peer := _transport.join(address, use_port)
	if peer == null:
		_transport = null
		return ERR_CANT_CREATE
	multiplayer.multiplayer_peer = peer
	return OK


func close() -> void:
	if _transport != null and multiplayer.multiplayer_peer != null:
		_transport.close(multiplayer.multiplayer_peer)
	multiplayer.multiplayer_peer = null
	_transport = null


func is_online() -> bool:
	return multiplayer.multiplayer_peer != null


@rpc("authority", "call_local", "reliable")
func travel_to_match(chosen_map: String = "") -> void:
	if chosen_map != "":
		apply_map(chosen_map)
	if suppress_scene_changes:
		return
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(MATCH_SCENE)


func leave_to_title() -> void:
	if _leaving:
		return
	_leaving = true
	scripted = false
	shot_path = ""
	report_path = ""
	quit_after_report = false
	build_demo = false
	gallery_dir = ""
	showcase_dir = ""
	upgrade_demo = false
	lane_demo = false
	draft_cap = false
	pop_chain = false
	ui_shot_dir = ""
	reward_demo = false
	reward_shot_dir = ""
	reward_seed = 0
	juice_capture = ""
	sort_probe = ""
	skin_show = ""
	queue_host = false
	queue_join = false
	close()
	if suppress_scene_changes:
		_leaving = false
		return
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(TITLE_SCENE)
	_leaving = false
