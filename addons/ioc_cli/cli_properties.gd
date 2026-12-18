@ConfigurationProperties(prefix="cli")
class_name CliProperties
extends RefCounted

## cli/* settings bound from the IoC property environment.
@export var enabled: bool = true
@export var help_enabled: bool = true
@export var quit_after_command: bool = true
@export var require_command: bool = false
@export var fail_on_registry_error: bool = false
@export var error_detail: bool = false
@export var help_show_hidden: bool = false
## In-game console runner (independent of argv cli/enabled). Default off.
@export var console_enabled: bool = false
