extends GutTest

var box: IOCContainer


func before_each() -> void:
	ProjectSettings.set_setting("cli/enabled", true)
	ProjectSettings.set_setting("cli/quit_after_command", false)
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Cli:") == -1:
			err.handled = true


func after_each() -> void:
	if box != null:
		box.shutdown()
	box = null
	ProjectSettings.set_setting("cli/enabled", null)
	ProjectSettings.set_setting("cli/quit_after_command", null)
	ProjectSettings.set_setting("cli/require_command", null)
	ProjectSettings.set_setting("cli/console_enabled", null)


func test_command_host_is_eager_product_without_component() -> void:
	var host := box.resolve(SaveCommands) as SaveCommands
	assert_not_null(host)
	var registry := box.resolve(CommandRegistry) as CommandRegistry
	assert_not_null(registry)
	var resolved := registry.resolve(PackedStringArray(["save", "list"]))
	var node := resolved.get("node") as CommandNode
	assert_not_null(node)
	assert_true(node.is_leaf())


func test_lazy_command_host_is_rejected() -> void:
	# Rediscover inside the test: GUT starts error tracking after before_each.
	box.shutdown()
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Cli: LazyCommands is @Lazy") == -1:
			err.handled = true
	assert_push_error("Cli: LazyCommands is @Lazy")
	var found := false
	for item in box.definitions:
		var definition := item as ComponentDefinition
		if definition != null and definition.type == LazyCommands:
			found = true
	assert_false(found, "a lazy command host is not registered")


func test_application_runs_style_a_and_style_b() -> void:
	var app := box.resolve(CliApplication) as CliApplication
	assert_not_null(app)
	var host := box.resolve(SaveCommands) as SaveCommands
	var dto_host := box.resolve(DtoCommands) as DtoCommands
	var style_a := app.run_tokens(PackedStringArray(["save", "write", "demo", "-f"]), false, box)
	assert_eq(style_a.code, 0)
	assert_eq(host.last_slot, "demo")
	assert_true(host.last_force)
	var style_b := app.run_tokens(PackedStringArray(["dto", "write", "pack", "--force"]), false, box)
	assert_eq(style_b.code, 0)
	assert_not_null(dto_host.last)
	assert_eq(dto_host.last.slot, "pack")
	assert_true(dto_host.last.force)


func test_empty_argv_is_noop_when_command_not_required() -> void:
	var app := box.resolve(CliApplication) as CliApplication
	var result := app.run_tokens(PackedStringArray(), false, box)
	assert_null(result)


func test_cli_properties_defaults() -> void:
	var props := box.resolve(CliProperties) as CliProperties
	assert_not_null(props)
	assert_true(props.enabled)
	assert_true(props.help_enabled)
	# before_each sets quit_after_command false so tests never SceneTree.quit.
	assert_false(props.quit_after_command)
	assert_false(props.console_enabled)


func test_console_run_line_gated_and_no_quit() -> void:
	var app := box.resolve(CliApplication) as CliApplication
	var host := box.resolve(SaveCommands) as SaveCommands
	var blocked := app.run_line("save write demo -f", box)
	assert_null(blocked)
	assert_eq(host.last_slot, "")
	ProjectSettings.set_setting("cli/console_enabled", true)
	ProjectSettings.set_setting("cli/quit_after_command", false)
	box.shutdown()
	box = IOCContainer.new()
	box.setup(get_tree())
	box.discover()
	for err in get_errors():
		var text := "%s %s" % [err.code, err.rationale]
		if text.find("Cli:") == -1:
			err.handled = true
	app = box.resolve(CliApplication) as CliApplication
	host = box.resolve(SaveCommands) as SaveCommands
	var props := box.resolve(CliProperties) as CliProperties
	assert_true(props.console_enabled)
	var result := app.run_line("save write demo -f", box)
	assert_eq(result.code, 0)
	assert_eq(host.last_slot, "demo")
	assert_true(host.last_force)
	assert_eq(app.last_result.code, 0)
