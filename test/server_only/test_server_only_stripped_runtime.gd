extends GutTest

## Stripped source must compile and refuse to run the old bodies.


func test_stripped_vault_compiles_and_stubs_run() -> void:
	var original := FileAccess.get_file_as_string("res://test/server_only/so_vault.gd")
	assert_false(original.is_empty())
	var stripped := ServerOnlyStrip.strip_source(original)
	# Avoid clashing with the live global class_name SoVault.
	stripped = stripped.replace("class_name SoVault", "class_name SoVaultStrippedProbe")
	assert_true(stripped.find("hits += amount") < 0)
	assert_true(stripped.find("@Component") >= 0, "component mark kept")
	assert_true(stripped.find("func plain_bump") >= 0)
	assert_true(stripped.find("hits += 10") >= 0, "plain body kept")

	var script := GDScript.new()
	script.source_code = stripped
	var err := script.reload()
	assert_eq(err, OK, "stripped script compiles")

	var node: Node = script.new() as Node
	assert_not_null(node)
	assert_eq(node.get("hits"), 0)
	node.call("apply_hit", 9)
	assert_eq(node.get("hits"), 0, "stripped void body is a no-op")
	assert_eq(node.call("score"), 0, "stripped int returns 0")
	assert_eq(node.call("label_hit", "z"), "", "stripped String returns empty")
	assert_eq(node.get("last_label"), "")
	node.call("plain_bump")
	assert_eq(node.get("hits"), 10, "unmarked method still works")
	node.free()


func test_export_plugin_script_loads() -> void:
	assert_false(ServerOnlyStrip.should_strip(PackedStringArray(["android"])))
	assert_true(ServerOnlyStrip.should_strip(PackedStringArray(["client", "android"])))
	var plugin_script := load("res://addons/server_only/server_only_export_plugin.gd") as Script
	assert_not_null(plugin_script, "export plugin script is present")
	assert_eq(plugin_script.resource_path, "res://addons/server_only/server_only_export_plugin.gd")
