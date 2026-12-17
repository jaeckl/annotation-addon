class_name WebPlayerStub
extends WebPlayerService

## Hand-written stand-in for @MockProduct(stub=...).


func find(id: String) -> Dictionary:
	return {"id": id, "name": "Stub"}
