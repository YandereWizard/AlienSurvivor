class_name TdTransport
extends RefCounted
## Swap point for the multiplayer peer. ENet ships now. A Steam peer
## (GodotSteam SteamMultiplayerPeer, App ID 480 while testing) subclasses
## this and is returned from TdNet.make_transport() without touching RPCs.


func display_name() -> String:
	return "none"


func host(port: int, max_clients: int) -> MultiplayerPeer:
	return null


func join(address: String, port: int) -> MultiplayerPeer:
	return null


func close(peer: MultiplayerPeer) -> void:
	if peer != null:
		peer.close()
