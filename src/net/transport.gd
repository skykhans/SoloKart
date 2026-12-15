extends RefCounted
const PORT := 29472
const PROTOCOL := "SK12-2"
var peer := ENetMultiplayerPeer.new()
var crypto := Crypto.new()


func send(to: int, data: Array, fast := false):
	peer.set_target_peer(to)
	peer.transfer_mode = (
		MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED if fast else MultiplayerPeer.TRANSFER_MODE_RELIABLE
	)
	peer.put_packet(var_to_bytes(data))


func poll():
	peer.poll()
	while peer.get_available_packet_count():
		var id := peer.get_packet_peer()
		var packet := peer.get_packet()
		if packet.size() > 16384:
			continue
		var data = bytes_to_var(packet)
		if data is Array and data.size() and data[0] is String:
			receive(id, data)


func receive(_id: int, _data: Array):
	pass


func close():
	peer.close()
