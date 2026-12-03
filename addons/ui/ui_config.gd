@Configuration
class_name UiConfig
extends RefCounted

## Publishes UiRoot + Ui unless a game product already exists.


@ConditionalOnMissingComponent(type_name="UiRoot")
@Component
func ui_root() -> UiRoot:
	return UiRoot.new()


@ConditionalOnMissingComponent(type_name="Ui")
@Component
func ui() -> Ui:
	return Ui.new()
