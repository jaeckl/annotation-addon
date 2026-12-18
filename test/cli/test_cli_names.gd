extends GutTest


func test_kebab_case_from_class_and_method_names() -> void:
	assert_eq(CliNames.kebab_case("SaveCommands"), "save-commands")
	assert_eq(CliNames.kebab_case("list_slots"), "list-slots")
	assert_eq(CliNames.kebab_case("WriteSlot"), "write-slot")


func test_default_option_names() -> void:
	var names := CliNames.default_option_names("force_write")
	assert_eq(names, PackedStringArray(["--force-write"]))
