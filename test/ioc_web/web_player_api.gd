@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@RestController("/api/players")
class_name WebPlayerApi
extends RefCounted

@Inject var players: WebPlayerService


@GetMapping("/{id}")
func get_player(@PathVariable id: String) -> Dictionary:
	return players.find(id)


@PostMapping
@ResponseStatus(201)
func create(@RequestBody body: Dictionary) -> Dictionary:
	return body


@GetMapping
func list(@RequestParam(required=false, default_value="20") limit: int) -> Array:
	return [limit]
