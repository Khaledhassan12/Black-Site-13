@tool
extends EditorPlugin
## Android export additions that Godot's export presets can't express.

var _export_plugin: ExportPlugin


func _enter_tree() -> void:
	_export_plugin = ExportPlugin.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	remove_export_plugin(_export_plugin)
	_export_plugin = null


class ExportPlugin:
	extends EditorExportPlugin

	func _get_name() -> String:
		return "BlackSite13Android"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	## Join links: blacksite13://join?host=…&port=… open the game (PLAN §3.6).
	## Platform.take_join_link() reads the intent's data.
	func _get_android_manifest_activity_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return """
			<intent-filter>
				<action android:name="android.intent.action.VIEW" />
				<category android:name="android.intent.category.DEFAULT" />
				<category android:name="android.intent.category.BROWSABLE" />
				<data android:scheme="blacksite13" android:host="join" />
			</intent-filter>
"""

	# --- Epic Online Services (decision 0005) ---
	# EOSG's manual steps for Android, done at export time so the generated
	# build template (android/, not committed) never needs hand edits.

	const EOS_AAR := "res://addons/epic-online-services-godot/bin/android/eossdk-StaticSTDC-release.aar"
	const EOS_CREDENTIALS := "res://eos_credentials.cfg"
	const MARK := "BLACKSITE13-EOS"
	## Marker on the Follow System lines, so a second export doesn't re-add them.
	const SYSTEM_MARK := "BLACKSITE13-SYSTEM-COLOURS"

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		# Relative to res://addons/ (EditorExportPlugin docs).
		return PackedStringArray([EOS_AAR.trim_prefix("res://addons/")]) if FileAccess.file_exists(EOS_AAR) else PackedStringArray()

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		if not FileAccess.file_exists(EOS_AAR):
			return PackedStringArray()
		return PackedStringArray(["androidx.appcompat:appcompat:1.5.1",
				"androidx.constraintlayout:constraintlayout:2.1.4", "androidx.security:security-crypto:1.0.0",
				"androidx.browser:browser:1.4.0", "androidx.webkit:webkit:1.7.0"])


	# --- Follow System: the phone's own colours (decision 0007) ---
	# Android 12+ publishes the Material You tonal palettes as
	# android.R.color.system_accent1_* and friends. Godot's DisplayServer
	# returns the app theme's colorAccent instead, which on Godot's
	# Theme.DeviceDefault app theme is the device default accent and not the
	# wallpaper's, so the class below reads the real palettes and
	# core/system_colors.gd calls it through JavaClassWrapper. Written into the
	# generated build rather than committed to android/, which Godot rewrites.

	const SYSTEM_COLORS := "res://android/build/src/main/java/com/godot/game/BlackSite13SystemColors.java"
	const SYSTEM_COLORS_SOURCE := """package com.godot.game;

import android.content.Context;
import android.content.res.Resources;
import android.os.Build;

/**
 * The phone's own colours for Black Site 13's Follow System theme.
 *
 * Android 12 (API 31) publishes the Material You tonal palettes the wallpaper
 * seed expands to as android.R.color.system_accent1_* and friends: the same
 * resources Material's DynamicColors reads. Godot's DisplayServer returns the
 * app theme's colorAccent instead, which on Theme.DeviceDefault is the device
 * default accent and not the wallpaper's, so the game asks here.
 *
 * Written at export time by addons/blacksite13_android/plugin.gd and called from
 * GDScript through JavaClassWrapper (core/system_colors.gd).
 */
public final class BlackSite13SystemColors {
	private static final int[] TONES = {0, 10, 50, 100, 200, 300, 400, 500, 600, 700, 800, 900, 1000};
	private static final String[] GROUPS = {"", "accent1", "accent2", "accent3", "neutral1", "neutral2"};

	private static Context context;

	private BlackSite13SystemColors() {}

	/** Called once from GodotApp.onCreate. */
	public static void attach(Context appContext) {
		context = appContext.getApplicationContext();
	}

	/**
	 * The platform's tonal palettes as triples of group id, tone and ARGB.
	 * Group 1 is accent1 (primary), 2 accent2, 3 accent3, 4 neutral1
	 * (surfaces), 5 neutral2. Empty below API 31, which is what makes the
	 * game fall back to the accent the system does report.
	 */
	public static int[] tones() {
		if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || context == null) {
			return new int[0];
		}
		Resources res = context.getResources();
		int[] out = new int[5 * TONES.length * 3];
		int at = 0;
		for (int group = 1; group < GROUPS.length; group++) {
			for (int tone : TONES) {
				int id = res.getIdentifier("system_" + GROUPS[group] + "_" + tone, "color", "android");
				if (id == 0) {
					continue;
				}
				out[at++] = group;
				out[at++] = tone;
				out[at++] = context.getColor(id);
			}
		}
		int[] trimmed = new int[at];
		System.arraycopy(out, 0, trimmed, 0, at);
		return trimmed;
	}
}
"""

	func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		_write_system_colors()
		if not FileAccess.file_exists(EOS_AAR):
			return
		# The EOS SDK's manifest needs its login redirect scheme.
		var cfg := ConfigFile.new()
		var client_id := ""
		if cfg.load(EOS_CREDENTIALS) == OK:
			client_id = str(cfg.get_value("eos", "client_id", "")).to_lower()
		_patch("res://android/build/build.gradle", "        missingDimensionStrategy 'products', 'template'\n",
				"        missingDimensionStrategy 'products', 'template'\n        // %s\n        resValue('string', 'eos_login_protocol_scheme', 'eos.%s')\n" % [MARK, client_id])
		# The EOS SDK AAR requires core library desugaring.
		_patch("res://android/build/build.gradle", "        targetCompatibility versions.javaVersion\n",
				"        targetCompatibility versions.javaVersion\n        coreLibraryDesugaringEnabled true // %s\n" % MARK)
		_patch("res://android/build/build.gradle", "dependencies {\n",
				"dependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4' // %s\n" % MARK)
		# The EOS SDK loads its native library and needs the activity first.
		var java := "res://android/build/src/main/java/com/godot/game/GodotApp.java"
		_patch(java, "import android.os.Bundle;\n",
				"import android.os.Bundle;\nimport com.epicgames.mobile.eossdk.EOSSDK; // %s\n" % MARK)
		_patch(java, "public class GodotApp extends GodotActivity {\n",
				"public class GodotApp extends GodotActivity {\n\tstatic { System.loadLibrary(\"EOSSDK\"); } // %s\n" % MARK)
		_patch(java, "\t\tEdgeToEdge.enable(this);\n",
				"\t\tEdgeToEdge.enable(this);\n\t\tEOSSDK.init(this); // %s\n" % MARK)

	## Writes the Follow System class into the generated app module and hooks
	## it into GodotApp.onCreate, where the app's context is available.
	func _write_system_colors() -> void:
		if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://android/build")):
			return  # no Android build template in this checkout: nothing to write into
		var f := FileAccess.open(SYSTEM_COLORS, FileAccess.WRITE)
		if f == null:
			push_error("BlackSite13Android: can't write %s" % SYSTEM_COLORS)
			return
		f.store_string(SYSTEM_COLORS_SOURCE)
		f.close()
		# Same package, so no import is needed; the context arrives with the
		# activity. Without this line the class still compiles and tones()
		# returns empty, which is the fallback path.
		_patch("res://android/build/src/main/java/com/godot/game/GodotApp.java",
				"\t\tEdgeToEdge.enable(this);\n",
				"\t\tEdgeToEdge.enable(this);\n\t\tBlackSite13SystemColors.attach(this); // %s\n" % SYSTEM_MARK,
				false)


	## Inserts `replacement` in place of `anchor` once (idempotent via the
	## marker on the inserted line).
	func _patch(path: String, anchor: String, replacement: String, fatal := true) -> void:
		var text := FileAccess.get_file_as_string(path)
		var marked_line := replacement.trim_prefix(anchor).strip_edges()
		if text.is_empty() or text.contains(marked_line):
			return
		if not text.contains(anchor):
			var why := "BlackSite13Android: can't patch %s (anchor not found)" % path
			if fatal:
				push_error(why)
			else:
				push_warning(why)
			return
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text.replace(anchor, replacement))
