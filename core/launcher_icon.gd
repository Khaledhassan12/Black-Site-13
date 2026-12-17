class_name LauncherIcon
extends RefCounted
## The launcher icon that follows the in-game colour choice (decision 0008).
##
## Android cannot repaint an app's icon at runtime: the icon belongs to the
## component the launcher starts. So the app carries one `activity-alias` per
## variant, each with its own icon and the same MAIN/LAUNCHER intent filter,
## and exactly one of them is enabled at a time. Enabling and disabling those
## components is a package-manager call, which this file makes through the
## small Java class `addons/blacksite13_android/plugin.gd` writes into the app
## at export time.
##
## The variants are the themes' own - Gold, Morning, Night - not their accents:
## Morning alone names four accents and Night four more, and an alias for each
## of those nine icons would be nine components to keep in step. Follow System
## has no icon of its own either; it resolves to Morning on a light phone and
## Night on a dark one, so the icon matches the colours the player is looking
## at.
##
## The rules this keeps:
## - exactly one alias is enabled, never zero: the wanted alias is enabled
##   before any other is disabled, and a component that is already in the
##   wanted state is left alone;
## - an unknown variant, a build without the Java class, or a platform that
##   refuses the call all fall back to the default (Gold) icon;
## - the state lives in the platform, so it survives a restart, and the app
##   re-asserts it at every start and on every theme change anyway.
##
## What it costs, and why it is explicit: a launcher may drop the icon off the
## home screen when its component changes, and only a real phone shows which
## launchers do. The switch therefore runs when the player picks a theme, not
## per frame or per accent.

const JAVA_CLASS := "com.godot.game.BlackSite13LauncherIcon"

const GOLD := "gold"
const MORNING := "morning"
const NIGHT := "night"
## Every variant the manifest carries: addons/blacksite13_android/plugin.gd
## writes one launcher alias per variant, all pointing at a trampoline activity
## so that disabling the one the player launched from cannot finish the game.
const VARIANTS := [GOLD, MORNING, NIGHT]


## The icon variant for a theme. Follow System resolves to the light or the
## dark variant; a mode the catalogue does not know is the default icon.
static func variant_for(mode: String, dark: bool) -> String:
	match mode:
		ThemeCatalogue.MORNING:
			return MORNING
		ThemeCatalogue.NIGHT:
			return NIGHT
		ThemeCatalogue.SYSTEM:
			return NIGHT if dark else MORNING
		_:
			return GOLD


## Points the launcher at `mode`'s icon. Off Android this is a no-op; on
## Android it is still a logged no-op when the build carries no switch, so a
## desktop export and an Android export run the same code.
static func apply(mode: String, dark: bool) -> void:
	if OS.get_name() != "Android":
		return
	var variant := variant_for(mode, dark)
	var java: Object = JavaClassWrapper.wrap(JAVA_CLASS)
	if java == null or not _has(java, "apply"):
		Log.w("theme", "launcher icon: %s is not in this build; the icon stays %s" % [JAVA_CLASS, GOLD])
		return
	var done: Variant = java.call("apply", variant)
	if done is bool and not done:
		Log.w("theme", "launcher icon: the platform refused %s; the icon stays as it was" % variant)
	else:
		Log.i("theme", "launcher icon: %s" % variant)


static func _has(java: Object, method: String) -> bool:
	for entry: Dictionary in java.get_java_method_list():
		if str(entry.get("name", "")) == method:
			return true
	return false
