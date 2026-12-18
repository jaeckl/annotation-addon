@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@RestController("/entity")
class_name EntityApi
extends RefCounted


@GetMapping("/ok")
func ok_entity() -> ResponseEntity:
	return ResponseEntity.ok({"hello": "world"})


@GetMapping("/created")
func created_entity() -> ResponseEntity:
	return ResponseEntity.created({"id": "1"}).header("Location", "/entity/1")


@GetMapping("/empty")
func empty_entity() -> ResponseEntity:
	return ResponseEntity.no_content()
