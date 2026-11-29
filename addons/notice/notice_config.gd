@Configuration
class_name NoticeConfig
extends RefCounted

## Publishes NoticeHost always; NoticeUiBridge only when Ui is registered.


@ConditionalOnMissingComponent(type_name="NoticeHost")
@Component
func notice_host() -> NoticeHost:
	return NoticeHost.new()


## Class presence — not @ConditionalOnComponent(Ui). Ui is itself a
## registry-gated factory product, so it would not count as a component gate.
@ConditionalOnClass(type_name="Ui")
@ConditionalOnMissingComponent(type_name="NoticeUiBridge")
@Component
func notice_ui_bridge() -> NoticeUiBridge:
	return NoticeUiBridge.new()
