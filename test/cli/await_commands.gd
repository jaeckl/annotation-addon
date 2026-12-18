@Command(name="await-host", description="Await illegal")
class_name AwaitCommands
extends RefCounted


@Command(name="ping")
func ping() -> int:
	await Engine.get_main_loop().process_frame
	return 0
