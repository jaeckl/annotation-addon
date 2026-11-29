class_name Formatted
extends GDScriptAnnotation

## Derived display property. `from` is a MemberRef (`ClassName::member`).
## `key` is a translation id; empty uses English fallbacks in TdFormat.

var from: MemberRef
var key: String = ""
