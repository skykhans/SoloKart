extends RefCounted
const PORT := 29472
const PROTOCOL := "SK110-1"
const RANKED := 4
const MATCH_SIZE := [2, 2, 4, 4, 2]
var peer: ENetMultiplayerPeer
var crypto := Crypto.new()


static func simulation_digest() -> PackedByteArray:
	const Tracks = preload("res://src/track/circuit.gd")
	const Kart = preload("res://src/kart/motor.gd")
	var spec = Kart.MODELS[0]
	var values := [Kart.PHYSICS_VERSION, Tracks.ROUTES, Tracks.WIDTH, Tracks.SHORTCUTS,
		Tracks.BENDS, Tracks.MIN_WIDTH, Tracks.TAPER, Tracks.KART_RADIUS, Kart.DEFAULTS,
		spec.acceleration, spec.steering, spec.response, spec.drift_turn]
	for terrain in Tracks.PROFILES:
		values.append([terrain.hills, terrain.crest, terrain.incline, terrain.ramp_length, terrain.pads])
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(var_to_bytes(values))
	return digest.finish()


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
	if peer:
		peer.close()
