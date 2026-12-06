class_name ServerOnly
extends GDScriptAnnotation

## Marks a method that only the multiplayer authority may run. In a full
## build AuthorityAspect skips the body when the target Node is not the
## authority. A client export (feature tag "client") replaces the body with
## a stub so the logic is not shipped.
