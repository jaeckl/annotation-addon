class_name CrossOrigin
extends GDScriptAnnotation

## CORS mark. Empty origins means "*". Credentialed wildcard origins are rejected.
## Empty methods means the mapping verbs plus OPTIONS.
var origins: Array = []
var methods: Array = []
var headers: Array = []
var allow_credentials: bool = false
var max_age: int = 1800
