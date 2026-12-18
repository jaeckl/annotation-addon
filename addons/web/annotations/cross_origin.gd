class_name CrossOrigin
extends GDScriptAnnotation

## CORS mark. Phase 1 records it and rejects credentialed wildcard origins.
## Preflight polish is a later phase.
## Empty origins means "*". Annotation defaults must be constant expressions.
var origins: Array = []
var methods: Array = []
var headers: Array = []
var allow_credentials: bool = false
var max_age: int = 1800
