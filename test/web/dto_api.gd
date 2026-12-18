@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@RestController("/dto")
class_name DtoApi
extends RefCounted


@PostMapping
@ResponseStatus(201)
func create(@RequestBody body: PlayerDto) -> PlayerDto:
	return body


@GetMapping("/sample")
func sample() -> PlayerDto:
	var dto := PlayerDto.new()
	dto.id = "p1"
	dto.name = "Bea"
	return dto
