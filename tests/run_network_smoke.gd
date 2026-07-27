extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var suite := preload("res://tests/network_smoke.gd").new()
	root.add_child(suite)
	var failures := await suite.run_all()
	if failures == 0:
		print("NETWORK_SMOKE: PASS")
	else:
		push_error("NETWORK_SMOKE: %d failure(s)" % failures)
	quit(1 if failures > 0 else 0)
