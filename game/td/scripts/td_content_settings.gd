@ConfigurationProperties(prefix="td.content")
class_name TdContentSettings
extends RefCounted

## Points at catalog + wave tables. Bound from cfg paths or Resource fields.
## Cadence stays on TdSettings.


@export var catalog: TdCatalogData
@export var waves: TdWaveTable
