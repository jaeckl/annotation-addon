@ConditionalOnProperty(key="web/test_fixtures", having_value="true")
@Component
class_name FaultAdvice
extends RefCounted


@FaultHandler
func map_fault(fault: WebFault) -> Dictionary:
	return {
		"handled": true,
		"status": fault.status,
		"message": fault.message,
	}
