@Component
class_name AnimHook
extends ContainerHook

## Thin IoC bridge: arms @OnAnim via AnimBinder after the Node is ready.

var binder: AnimBinder = AnimBinder.new()


func before_ready(instance: Object) -> void:
	binder.prepare(instance)
