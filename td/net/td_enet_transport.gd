class_name TdENetTransport
extends TdTransport
## LAN / localhost peer. The lobby joins by IP. Steam lobbies replace this class later.


func display_name() -> String:
	return "ENet"


func host(port: int, max_clients: int) -> MultiplayerPeer:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, max_clients)
	if err != OK:
		push_error("TdENet host %s:%s failed: %s" % [port, max_clients, error_string(err)])
		return null
	return peer


func join(address: String, port: int) -> MultiplayerPeer:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port)
	if err != OK:
		push_error("TdENet join %s:%s failed: %s" % [address, port, error_string(err)])
		return null
	return peer
