@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@RestController
class_name MultipartApi
extends RefCounted


@PostMapping(path="/upload")
func upload(@RequestPart name: String, @RequestPart file: Dictionary) -> Dictionary:
	return {
		"name": name,
		"filename": String(file.get("filename", "")),
		"size": (file.get("bytes", PackedByteArray()) as PackedByteArray).size(),
	}
