class_name MapperWebJsonCodec
extends WebJsonCodec

## Uses Mapper.read_json / write_json and Validator when validation is present.
var mapper: Mapper


func supports_objects() -> bool:
	return mapper != null


func read_object(script: GDScript, bytes: PackedByteArray) -> Object:
	if mapper == null or script == null:
		return null
	return mapper.read_json(script, bytes)


func write_object(instance: Object) -> PackedByteArray:
	if mapper == null or instance == null:
		return PackedByteArray()
	return mapper.write_json(instance)


func validate_object(instance: Object) -> Array:
	if instance == null:
		return []
	var found: Array = []
	for item in Validator.validate(instance):
		var violation := item as Violation
		if violation == null:
			continue
		found.append({
			"member": violation.member,
			"constraint": violation.constraint_name,
			"message": violation.message,
		})
	return found
