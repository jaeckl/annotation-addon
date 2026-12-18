@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@Component
class_name WebPlayerService
extends RefCounted

## Real collaborator for integration tests.


func find(id: String) -> Dictionary:
	return {"id": id, "name": "Bea"}
