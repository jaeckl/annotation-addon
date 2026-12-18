class_name WebJsonCodec
extends RefCounted

## Object ↔ JSON for REST bodies. The default only supports Dictionary and Array.
## ioc_web publishes a Mapper-backed codec when serialize is present.


func supports_objects() -> bool:
	return false


func read_object(_script: GDScript, _bytes: PackedByteArray) -> Object:
	return null


func write_object(_instance: Object) -> PackedByteArray:
	return PackedByteArray()


## Returns Violation-shaped dictionaries: member, constraint, message.
func validate_object(_instance: Object) -> Array:
	return []
