class_name Formatted
extends GDScriptAnnotation

## Derived display property.
## `from` is one MemberRef (`ClassName::member`) or an Array of them —
## order matches Godot `%` placeholders in the key template.
## `key` is a translation id; empty string means use `template` / caller fallbacks only.
## `template` is an optional printf string used when TranslationServer has no entry.

var from: Variant
var key: String = ""
var template: String = ""


## Normalized MemberRef list (one-item when `from` is a single MemberRef).
func sources() -> Array:
	if from is MemberRef:
		return [from]
	if from is Array:
		var out: Array = []
		for item in from:
			if item is MemberRef:
				out.append(item)
		return out
	return []
