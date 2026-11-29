@Component
@Eager
class_name TdCatalog
extends RefCounted

## Tower and creep lookup. Tables come from TdContentSettings (Resources).

@Inject var content: TdContentSettings


func tower(kind: StringName) -> Dictionary:
	var data := _data()
	if data == null:
		return {}
	var spec := data.tower(kind)
	if spec == null:
		push_error("TD: unknown tower kind %s." % String(kind))
		return {}
	return spec.to_dict()


func creep(kind: StringName) -> Dictionary:
	var data := _data()
	if data == null:
		return {}
	var spec := data.creep(kind)
	if spec == null:
		push_error("TD: unknown creep kind %s." % String(kind))
		return {}
	return spec.to_dict()


func kinds() -> Array[StringName]:
	var data := _data()
	if data == null:
		return []
	return data.tower_kinds()


func _data() -> TdCatalogData:
	if content == null or content.catalog == null:
		push_error("TD: TdContentSettings.catalog is missing.")
		return null
	return content.catalog
