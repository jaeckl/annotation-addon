extends GutTest

## AuthorityAspect: non-authority Nodes skip @ServerOnly bodies.
## is_multiplayer_authority requires the Node to be inside the tree.


var box: IOCContainer
var vault: SoVault


func before_each() -> void:
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	_drop_noise()
	vault = box.resolve(SoVault) as SoVault
	assert_not_null(vault)
	assert_not_null(box.resolve(AuthorityAspect), "aspect is registered")
	# Same resolved product may enter the tree; a second SoVault would error.
	get_tree().root.add_child(vault)


func after_each() -> void:
	if vault != null and is_instance_valid(vault):
		var parent := vault.get_parent()
		if parent != null:
			parent.remove_child(vault)
	vault = null
	if box != null:
		box.shutdown()
	box = null
	_drop_noise()


func _drop_noise() -> void:
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("NoSuchAddon") != -1 or text.find("not a global class") != -1:
			err.handled = true


func test_authority_runs_the_body() -> void:
	# Default authority is 1; offline unique id is 1 → authority.
	assert_true(vault.is_multiplayer_authority())
	vault.apply_hit(3)
	assert_eq(vault.hits, 3)
	assert_eq(vault.score(), 3)
	assert_eq(vault.label_hit("a"), "a")
	assert_eq(vault.last_label, "a")
	assert_eq(vault.hits, 4)


func test_non_authority_skips_the_body() -> void:
	vault.set_multiplayer_authority(999)
	assert_false(vault.is_multiplayer_authority())
	vault.apply_hit(5)
	assert_eq(vault.hits, 0, "void body skipped")
	assert_eq(vault.score(), 0, "gated int returns typed default")
	assert_eq(vault.hits, 0, "score body did not run")
	assert_eq(vault.label_hit("x"), "", "gated String returns empty")
	assert_eq(vault.last_label, "")
	vault.plain_bump()
	assert_eq(vault.hits, 10, "unmarked methods still run")


func test_restoring_authority_runs_again() -> void:
	vault.set_multiplayer_authority(999)
	vault.apply_hit(1)
	assert_eq(vault.hits, 0)
	vault.set_multiplayer_authority(1)
	assert_true(vault.is_multiplayer_authority())
	vault.apply_hit(2)
	assert_eq(vault.hits, 2)


func test_server_only_on_refcounted_errors_and_skips() -> void:
	var desk := box.resolve(SoDesk) as SoDesk
	assert_not_null(desk)
	var result: Variant = desk.secret()
	assert_eq(result, "", "typed default still returned after the error")
	var found := false
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("needs a Node target") != -1:
			err.handled = true
			found = true
	assert_true(found, "non-Node @ServerOnly is refused")
