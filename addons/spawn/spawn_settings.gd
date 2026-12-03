@ConfigurationProperties(prefix="spawn")
class_name SpawnSettings
extends RefCounted

## Tuning for the Spawner. spawn/pooling=false turns recycling off for the
## whole game, which tells a reset bug from a logic bug. default_limit is the
## most parked bodies one prefab keeps when its @Pooled gives no limit. 0 is
## no cap.

var pooling: bool = true

@Min(0)
var default_limit: int = 0
