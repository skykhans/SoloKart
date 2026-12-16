extends "res://src/net/server.gd"


static func identify(client, index: int):
	client.identity = "u%016x" % (index + 1)
	client.session_token = "test-" + client.identity


static func setup(game, index := 0, first_run := false):
	assert(game.page == "account")
	game.profile.load_data()
	game.controls.configure(game.cfg.bindings, game.cfg.pad_bindings)
	game.settings()
	game.account.identity = "u%016x" % (index + 1)
	game.account.token = "test-" + game.account.identity
	game.account.set_process(false)
	game.open("onboard" if first_run else "home")


func account_session(id: String) -> String:
	return ("test-" + id).sha256_text()
