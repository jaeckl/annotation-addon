class_name RequestScoped
extends GDScriptAnnotation

## One instance per open HTTP request. The mark sits next to @Component, on a
## class or on a factory method. Resolve through Requests while a request is
## open. An app product cannot inject it (same rule as @RunScope / @SceneScoped).
