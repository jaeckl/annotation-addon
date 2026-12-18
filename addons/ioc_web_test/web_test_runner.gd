class_name WebTestRunner
extends RefCounted

## Builds one web test context and fills the test instance.
static var _cached: Dictionary = {}

var container: IOCContainer
var client: HttpTestClient
var adapter: TestRunnerAdapter
var _test: Object
var _mocks: Dictionary = {}
var _per_method := true
var _saved_settings: Dictionary = {}


func start(test: Object, runner: TestRunnerAdapter) -> void:
	_test = test
	adapter = runner
	var script := test.get_script() as GDScript
	if script == null:
		_fail("Web: test script is missing.")
		return
	var method := adapter.current_method() if adapter != null else ""
	var slice := AnnotationUtils.has_annotation(script, WebSliceTest)
	var integration := AnnotationUtils.has_annotation(script, WebIntegrationTest)
	if slice and integration:
		_fail("Web: a test cannot be both @WebSliceTest and @WebIntegrationTest.")
		return
	if not slice and not integration:
		_fail("Web: test needs @WebSliceTest or @WebIntegrationTest.")
		return
	_mocks = _mock_fields(script)
	if _mocks.has("error"):
		return
	_per_method = integration or not _mocks.is_empty() or AnnotationUtils.has_annotation(script, ResetContext)
	if not method.is_empty() and AnnotationUtils.has_annotation(script, ResetContext, method):
		_per_method = true
	var cache_key := script.resource_path
	if not _per_method and _cached.has(cache_key):
		var kept: Dictionary = _cached[cache_key]
		container = kept.get("container")
		client = kept.get("client")
		if client != null:
			client.reset()
		_fill_test(script)
		_apply_principal(script, method)
		return
	_open(script, slice)
	_apply_principal(script, method)


func stop(test: Object) -> void:
	var script := test.get_script() as GDScript
	var method := adapter.current_method() if adapter != null else ""
	var reset_method := script != null and not method.is_empty() and AnnotationUtils.has_annotation(script, ResetContext, method)
	if _per_method or reset_method:
		_close()
		if script != null:
			_cached.erase(script.resource_path)
	_restore_settings()


static func shutdown_cached() -> void:
	for key in _cached.keys():
		var kept: Dictionary = _cached[key]
		var box: IOCContainer = kept.get("container")
		if box != null:
			box.shutdown()
	_cached.clear()


func _open(script: GDScript, slice: bool) -> void:
	_apply_settings(script)
	ProjectSettings.set_setting("web/test_fixtures", "true")
	container = IOCContainer.new()
	var tree := adapter.scene_tree() if adapter != null else null
	if tree == null:
		_fail("Web: test needs a scene tree.")
		return
	container.setup(tree)
	container.test_features = _features(script)
	container.environment.add_first(_property_source(script))
	if slice:
		var scripts := _slice_scripts(script)
		if scripts.is_empty():
			return
		container.discover_only(scripts, false)
	else:
		container.discover()
		# Integration discover already built eager products. Mocks published now
		# are too late for controllers built during discover. Rebuild with a
		# deferred pass when mocks exist.
	if not _mocks.is_empty():
		if not slice:
			container.shutdown()
			container = IOCContainer.new()
			container.setup(tree)
			container.test_features = _features(script)
			container.environment.add_first(_property_source(script))
			container.discover_only(_all_scripts(), false)
		if not _publish_mocks():
			return
		container.build_eager()
	elif slice:
		container.build_eager()
	var dispatcher := container.resolve(Dispatcher) as Dispatcher
	client = HttpTestClient.new(dispatcher, adapter)
	_fill_test(script)
	if not _per_method:
		_cached[script.resource_path] = {"container": container, "client": client}


func _apply_principal(script: GDScript, method: String) -> void:
	if client == null:
		return
	client.principal = null
	var method_name := StringName(method)
	if not method.is_empty() and AnnotationUtils.has_annotation(script, AsAnonymous, method_name):
		return
	if not method.is_empty() and AnnotationUtils.has_annotation(script, AsUser, method_name):
		var method_mark: Variant = AnnotationUtils.get_annotation_initialized(script, AsUser, method_name)
		if method_mark is AsUser:
			var method_user := method_mark as AsUser
			client.principal = WebPrincipal.new(method_user.name, method_user.roles)
		return
	if AnnotationUtils.has_annotation(script, AsAnonymous):
		return
	if AnnotationUtils.has_annotation(script, AsUser):
		var class_mark: Variant = AnnotationUtils.get_annotation_initialized(script, AsUser)
		if class_mark is AsUser:
			var class_user := class_mark as AsUser
			client.principal = WebPrincipal.new(class_user.name, class_user.roles)


func _close() -> void:
	if container != null:
		container.shutdown()
	container = null
	client = null
	_mocks.clear()


func _slice_scripts(script: GDScript) -> Array:
	var mark: Variant = AnnotationUtils.get_annotation_initialized(script, WebSliceTest)
	var scripts: Array = [WebConfig, WebHook]
	if not (mark is WebSliceTest):
		_fail("Web: @WebSliceTest is missing.")
		return []
	var controllers: Array = (mark as WebSliceTest).controllers
	if controllers.is_empty():
		_fail("Web: @WebSliceTest needs controllers.")
		return []
	for item in controllers:
		if item is String:
			_fail("Web: controllers must be class references, not strings.")
			return []
		var controller := item as GDScript
		if controller == null or not AnnotationUtils.has_annotation(controller, RestController):
			_fail("Web: slice controller is not a @RestController.")
			return []
		scripts.append(controller)
	var imported: Variant = AnnotationUtils.get_annotation_initialized(script, Import)
	if imported is Import:
		for item in (imported as Import).value:
			if item is String:
				_fail("Web: @Import must use class references, not strings.")
				return []
			var extra := item as GDScript
			if extra == null:
				_fail("Web: @Import entry is not a script.")
				return []
			scripts.append(extra)
	return scripts


func _all_scripts() -> Array:
	var scripts: Array = []
	for entry in ProjectSettings.get_global_class_list():
		if String(entry.get("language", "")) != "GDScript":
			continue
		var script := load(String(entry.get("path", ""))) as GDScript
		if script != null:
			scripts.append(script)
	return scripts


func _mock_fields(script: GDScript) -> Dictionary:
	var found := {}
	var current := script
	while current != null:
		var bucket := {"found": found, "script": current, "failed": false}
		AnnotationUtils.for_each_annotation_initialized(MockProduct, current, _take_mock.bind(bucket))
		if bucket["failed"]:
			return {"error": true}
		current = current.get_base_script()
	return found


func _take_mock(annotation: Object, target: Object, bucket: Dictionary) -> void:
	if not (target is VariableInfo):
		push_error("Web: @MockProduct belongs on a field.")
		bucket["failed"] = true
		return
	var info := target as VariableInfo
	var type_name := String(info.type_class)
	var type_script := _global(type_name)
	if type_script == null:
		push_error("Web: @MockProduct %s needs a global class type." % info.name)
		bucket["failed"] = true
		return
	if bucket["found"].has(type_script):
		push_error("Web: two @MockProduct fields share %s." % type_name)
		bucket["failed"] = true
		return
	bucket["found"][type_script] = {
		"field": String(info.name),
		"stub": (annotation as MockProduct).stub if annotation is MockProduct else null,
	}


func _publish_mocks() -> bool:
	for type_script in _mocks.keys():
		var spec: Dictionary = _mocks[type_script]
		var stub: GDScript = spec.get("stub")
		var instance: Object = null
		if stub != null:
			instance = stub.new()
		elif adapter != null and adapter.stub_supported():
			instance = adapter.make_double(type_script)
		if instance == null:
			_fail("Web: @MockProduct %s could not be created." % _label(type_script))
			return false
		spec["instance"] = instance
		container.publish_instance(type_script, instance, true)
	return true


func _fill_test(script: GDScript) -> void:
	for item in ReflectionUtils.get_variable_list(script):
		var info := item as VariableInfo
		if info == null or info.is_static:
			continue
		var field := String(info.name)
		if AnnotationUtils.has_annotation(script, MockProduct, info.name):
			var type_script := _global(String(info.type_class))
			if type_script != null and _mocks.has(type_script):
				_test.set(field, (_mocks[type_script] as Dictionary).get("instance"))
			continue
		if String(info.type_class) == "HttpTestClient":
			_test.set(field, client)
			continue
		if AnnotationUtils.has_annotation(script, Inject, info.name):
			var type_script := _global(String(info.type_class))
			if type_script == null:
				_fail("Web: @Inject %s needs a global class type." % field)
				continue
			_test.set(field, container.resolve(type_script))


func _apply_settings(script: GDScript) -> void:
	_saved_settings.clear()
	_saved_settings["server/enabled"] = ProjectSettings.get_setting("server/enabled", null) if ProjectSettings.has_setting("server/enabled") else null
	_saved_settings["web/test_fixtures"] = ProjectSettings.get_setting("web/test_fixtures", null) if ProjectSettings.has_setting("web/test_fixtures") else null
	ProjectSettings.set_setting("server/enabled", false)
	var current := script
	while current != null:
		AnnotationUtils.for_each_annotation_initialized(TestProperty, current, _take_property.bind(self))
		current = current.get_base_script()


func _take_property(annotation: Object, _target: Object, _runner: WebTestRunner) -> void:
	if not (annotation is TestProperty):
		return
	var mark := annotation as TestProperty
	var key := mark.key.strip_edges()
	if key.is_empty():
		return
	if not _saved_settings.has(key):
		_saved_settings[key] = ProjectSettings.get_setting(key, null) if ProjectSettings.has_setting(key) else null
	ProjectSettings.set_setting(key, mark.value)


func _restore_settings() -> void:
	for key in _saved_settings.keys():
		var previous: Variant = _saved_settings[key]
		if previous == null:
			ProjectSettings.set_setting(key, null)
		else:
			ProjectSettings.set_setting(key, previous)
	_saved_settings.clear()


func _property_source(script: GDScript) -> MapPropertySource:
	var source := MapPropertySource.new()
	var values := {"server/enabled": false}
	var current := script
	while current != null:
		var bucket := {"values": values}
		AnnotationUtils.for_each_annotation_initialized(TestProperty, current, _collect_property.bind(bucket))
		current = current.get_base_script()
	source.fill(values)
	return source


func _collect_property(annotation: Object, _target: Object, bucket: Dictionary) -> void:
	if annotation is TestProperty:
		var mark := annotation as TestProperty
		bucket["values"][mark.key] = mark.value


func _features(script: GDScript) -> PackedStringArray:
	var mark: Variant = AnnotationUtils.get_annotation_initialized(script, ActiveFeatures)
	var tags := PackedStringArray()
	if mark is ActiveFeatures:
		for item in (mark as ActiveFeatures).value:
			tags.append(String(item))
	return tags


func _global(type_name: String) -> GDScript:
	if type_name.is_empty():
		return null
	for entry in ProjectSettings.get_global_class_list():
		if String(entry.get("class", "")) == type_name:
			return load(String(entry.get("path", ""))) as GDScript
	return null


func _label(script: GDScript) -> String:
	var global_name := String(script.get_global_name())
	if global_name.is_empty():
		return script.resource_path.get_file()
	return global_name


func _fail(message: String) -> void:
	push_error(message)
	if adapter != null:
		adapter.fail(message)
