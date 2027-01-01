extends Node
## Lightweight ENetMultiplayerPeer scaffold separating input from authority.
## Ready to swap in netfox + netfox.noray later for NAT-free co-op and faction servers.
## Autoload singleton — intentionally omits class_name.

const DEFAULT_PORT: int = 24567
const MAX_PLAYERS: int = 32

var is_online: bool = false


func host_game(port: int = DEFAULT_PORT, max_players: int = MAX_PLAYERS) -> Error:
	disconnect_game()
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, max_players)
	if err != OK:
		GameEvents.toast_message.emit("Host failed (err %d)" % err, Color(0.95, 0.35, 0.3))
		return err
	multiplayer.multiplayer_peer = peer
	is_online = true
	GameEvents.toast_message.emit("Hosting on port %d" % port, Color(0.4, 0.9, 0.55))
	return OK


func join_game(address: String, port: int = DEFAULT_PORT) -> Error:
	disconnect_game()
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(address, port)
	if err != OK:
		GameEvents.toast_message.emit("Join failed (err %d)" % err, Color(0.95, 0.35, 0.3))
		return err
	multiplayer.multiplayer_peer = peer
	is_online = true
	GameEvents.toast_message.emit("Connecting to %s:%d" % [address, port], Color(0.45, 0.8, 1.0))
	return OK


func disconnect_game() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	is_online = false


func is_authority_or_solo() -> bool:
	if not is_online or multiplayer.multiplayer_peer == null:
		return true
	return multiplayer.is_server()
