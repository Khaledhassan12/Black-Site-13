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

	# --- The launcher icon that follows the theme (decision 0008) ---
	# Three launcher entries, one per icon, each an activity-alias pointing at a
	# trampoline activity rather than at GodotApp itself. That indirection is
	# load-bearing: while an alias is the entry the player tapped, that alias is
	# the task's root, and disabling the root finishes the task - so a switch
	# made from the settings screen would close the game. With the trampoline the
	# task is rooted in GodotApp, which is never disabled, and a switch only
	# moves the entry (measured on HyperOS in expo/exact#1586, findings 1-3).
	# `package/show_in_app_library` is off in the Android presets so Godot's own
	# .GodotAppLauncher alias is not a fourth launcher entry; these three are.
	const LAUNCHER_VARIANTS := ["morning", "night"]

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return """
		<activity
			android:name=".BlackSite13LauncherEntry"
			android:theme="@android:style/Theme.NoDisplay"
			android:exported="false"
			android:excludeFromRecents="true"
			android:noHistory="true"
			android:taskAffinity="io.github.khaledhassan.blacksite13.entry" />
""" + _launcher_alias("Gold", "@mipmap/icon", true) \
			+ _launcher_alias("Morning", "@mipmap/icon_morning", false) \
			+ _launcher_alias("Night", "@mipmap/icon_night", false)

	## One launcher entry: the icon, and the same MAIN/LAUNCHER filter as the
	## app has always had. Gold ships enabled, the other two disabled, so a fresh
	## install shows exactly the icon the app had before this feature.
	func _launcher_alias(name: String, icon: String, enabled: bool) -> String:
		return """
		<activity-alias
			android:name=".BlackSite13%s"
			android:targetActivity=".BlackSite13LauncherEntry"
			android:icon="%s"
			android:enabled="%s"
			android:exported="true">
			<intent-filter>
				<action android:name="android.intent.action.MAIN" />
				<category android:name="android.intent.category.DEFAULT" />
				<category android:name="android.intent.category.LAUNCHER" />
			</intent-filter>
		</activity-alias>
""" % [name, icon, "true" if enabled else "false"]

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
		_write_theme_icons()
		_write_launcher_icon_class()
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


	# --- The icon each launcher variant points at (decision 0008) ---
	# Rendered here from the committed art instead of shipped as PNGs: the
	# generated build template is rewritten on every export, so these mipmaps go
	# in beside the ones Godot writes for the default icon
	# (platform/android/export/export_plugin.cpp, ICON_DENSITIES).
	const THEME_ICON_DIR := "res://art/icon/themes/"
	## mipmap directory -> legacy icon size, px.
	const LEGACY_ICONS := {"mipmap-mdpi-v4": 48, "mipmap-hdpi-v4": 72, "mipmap-xhdpi-v4": 96,
			"mipmap-xxhdpi-v4": 144, "mipmap-xxxhdpi-v4": 192, "mipmap": 192}
	## mipmap directory -> adaptive layer size, px (108 dp at that density).
	const ADAPTIVE_LAYERS := {"mipmap-mdpi-v4": 108, "mipmap-hdpi-v4": 162, "mipmap-xhdpi-v4": 216,
			"mipmap-xxhdpi-v4": 324, "mipmap-xxxhdpi-v4": 432, "mipmap": 432}
	## The agreed small-size rule: 13B reads at 48 px and above, the 13 alone
	## below it. Every legacy icon is 48 px or larger, so this is the art a
	## smaller slot (the 32 px drawable below) takes.
	const SMALL_ICON_PX := 32
	const ADAPTIVE_ICON := """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
	<background android:drawable="@mipmap/icon_%s_background"/>
	<foreground android:drawable="@mipmap/icon_%s_foreground"/>
%s</adaptive-icon>
"""

	func _write_theme_icons() -> void:
		if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://android/build")):
			return  # no Android build template in this checkout: nothing to write into
		var res := ProjectSettings.globalize_path("res://android/build/res")
		var monochrome := "    <monochrome android:drawable=\"@mipmap/icon_monochrome\"/>\n" if _has_monochrome() else ""
		for variant: String in LAUNCHER_VARIANTS:
			var dir := THEME_ICON_DIR + variant + "/"
			var background := _svg(dir + "background.svg")
			var foreground := _svg(dir + "foreground.svg")
			var full := _svg(dir + "icon.svg")
			var small := _svg(dir + "small.svg")
			if background == null or foreground == null or full == null or small == null:
				return
			for density: String in LEGACY_ICONS:
				_save_icon(res.path_join(density).path_join("icon_%s.png" % variant), full, LEGACY_ICONS[density])
				_save_icon(res.path_join(density).path_join("icon_%s_foreground.png" % variant), foreground,
						ADAPTIVE_LAYERS[density])
				_save_icon(res.path_join(density).path_join("icon_%s_background.png" % variant), background,
						ADAPTIVE_LAYERS[density])
			_store(res.path_join("mipmap-anydpi-v26").path_join("icon_%s.xml" % variant),
					ADAPTIVE_ICON % [variant, variant, monochrome])
			_save_icon(res.path_join("drawable-mdpi").path_join("icon_13_%s.png" % variant), small, SMALL_ICON_PX)

	func _svg(path: String) -> Image:
		var text := FileAccess.get_file_as_string(path)
		if text.is_empty():
			push_error("BlackSite13Android: can't read %s" % path)
			return null
		var img := Image.new()
		if img.load_svg_from_string(text, 1.0) != OK:
			push_error("BlackSite13Android: can't render %s" % path)
			return null
		img.convert(Image.FORMAT_RGBA8)
		return img

	## One mipmap at the density's own size. PNG, so the art stays lossless.
	func _save_icon(path: String, src: Image, px: int) -> void:
		var img := src.duplicate() as Image
		if img.get_width() != px:
			img.resize(px, px, Image.INTERPOLATE_LANCZOS)
		_store(path, img.save_png_to_buffer())

	func _store(path: String, data: Variant) -> void:
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			push_error("BlackSite13Android: can't write %s" % path)
			return
		if data is PackedByteArray:
			f.store_buffer(data)
		else:
			f.store_string(str(data))
		f.close()

	## True when the preset carries a monochrome layer, so the variant icons
	## keep it (Android 13+ themed icons draw that layer, not the colour one).
	func _has_monochrome() -> bool:
		var cfg := ConfigFile.new()
		if cfg.load("res://export_presets.cfg") != OK:
			return false
		for section: String in cfg.get_sections():
			if str(cfg.get_value(section, "platform", "")) != "Android":
				continue
			if not str(cfg.get_value(section, "launcher_icons/adaptive_monochrome_432x432", "")).strip_edges().is_empty():
				return true
		return false


	# --- The switch itself (decision 0008) ---
	# The alias state is a package-manager setting, which GDScript reaches only
	# through JavaClassWrapper, so the call lives in Java: one method, called
	# from core/launcher_icon.gd with the variant the theme resolved to.
	const LAUNCHER_MARK := "BLACKSITE13-LAUNCHER-ICON"
	const LAUNCHER_ICON_CLASS := "res://android/build/src/main/java/com/godot/game/BlackSite13LauncherIcon.java"
	const LAUNCHER_ICON_SOURCE := """package com.godot.game;

import android.content.ComponentName;
import android.content.Context;
import android.content.pm.PackageManager;

/**
 * Which launcher icon Black Site 13 shows, for the theme the player picked.
 *
 * Android cannot repaint an app's icon at runtime, so the app declares one
 * activity-alias per icon (AndroidManifest.xml, written at export time by
 * addons/blacksite13_android/plugin.gd) and this class enables exactly one of
 * them. The aliases are .BlackSite13Gold (enabled, the icon the app has always
 * had), .BlackSite13Morning and .BlackSite13Night (disabled), and each one
 * starts BlackSite13LauncherEntry rather than GodotApp, so disabling the entry
 * the player launched from never finishes the running task.
 *
 * Written at export time by addons/blacksite13_android/plugin.gd and called
 * from GDScript through JavaClassWrapper (core/launcher_icon.gd).
 */
public final class BlackSite13LauncherIcon {
	private static final String DEFAULT = ".BlackSite13Gold";
	private static final String MORNING = ".BlackSite13Morning";
	private static final String NIGHT = ".BlackSite13Night";
	private static final String[] ALL = {DEFAULT, MORNING, NIGHT};

	private static Context context;

	private BlackSite13LauncherIcon() {}

	/** Called once from GodotApp.onCreate. */
	public static void attach(Context appContext) {
		context = appContext.getApplicationContext();
	}

	/**
	 * Enables the alias for `variant` and disables the other two, in that
	 * order, so a launcher that reads the package between the two calls never
	 * finds nothing enabled. An unknown variant means the default icon, which
	 * is also what a build without these aliases keeps. Returns false when the
	 * platform refused the call; the state the player had is left alone.
	 */
	public static boolean apply(String variant) {
		if (context == null) {
			return false;
		}
		String want = DEFAULT;
		if ("morning".equals(variant)) {
			want = MORNING;
		} else if ("night".equals(variant)) {
			want = NIGHT;
		}
		PackageManager pm = context.getPackageManager();
		try {
			_enable(pm, want, true);
			for (String other : ALL) {
				if (!other.equals(want)) {
					_enable(pm, other, false);
				}
			}
			return true;
		} catch (IllegalArgumentException | SecurityException e) {
			return false;
		}
	}

	/**
	 * Sets one alias, and only when it is not already in that state: every
	 * change makes launchers re-read the app's components, which is what can
	 * drop the icon off a home screen.
	 */
	private static void _enable(PackageManager pm, String name, boolean enabled) {
		int now = pm.getComponentEnabledSetting(_component(name));
		boolean is = now == PackageManager.COMPONENT_ENABLED_STATE_ENABLED
				|| (now == PackageManager.COMPONENT_ENABLED_STATE_DEFAULT && name.equals(DEFAULT));
		if (is == enabled) {
			return;
		}
		pm.setComponentEnabledSetting(_component(name),
				enabled ? PackageManager.COMPONENT_ENABLED_STATE_ENABLED : PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
				PackageManager.DONT_KILL_APP);
	}

	private static ComponentName _component(String name) {
		return new ComponentName(context.getPackageName(), context.getPackageName() + name);
	}
}
"""

	const LAUNCHER_ENTRY_CLASS := "res://android/build/src/main/java/com/godot/game/BlackSite13LauncherEntry.java"
	const LAUNCHER_ENTRY_SOURCE := """package com.godot.game;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;

/**
 * What a launcher entry starts, which starts GodotApp and gets out of the way.
 *
 * The launcher aliases point here rather than at GodotApp so the app's task is
 * rooted in an activity that is never disabled: while an alias is the task's
 * root, disabling that alias finishes the task, and the theme switch would
 * then close the game from the settings screen. The launch intent is forwarded
 * whole, because Godot reads the restart arguments off it. Theme.NoDisplay
 * means the hop is never drawn. Measured on HyperOS in expo/exact#1586 (findings 1-3).
 *
 * Written at export time by addons/blacksite13_android/plugin.gd.
 */
public final class BlackSite13LauncherEntry extends Activity {
	@Override
	protected void onCreate(Bundle savedInstanceState) {
		super.onCreate(savedInstanceState);
		// The launch intent is forwarded whole: a restart into another renderer
		// (OS.set_restart_on_exit) and a launcher intent both arrive here, and
		// GodotApp reads the arguments and extras off it.
		Intent incoming = getIntent();
		Intent intent = incoming != null ? new Intent(incoming) : new Intent();
		intent.setClass(this, GodotApp.class);
		intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
		startActivity(intent);
		finish();
	}
}
"""

	func _write_launcher_icon_class() -> void:
		if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://android/build")):
			return
		_store(LAUNCHER_ICON_CLASS, LAUNCHER_ICON_SOURCE)
		_store(LAUNCHER_ENTRY_CLASS, LAUNCHER_ENTRY_SOURCE)
		# Same package, so no import is needed. Without this line apply()
		# returns false and the icon stays the default.
		_patch("res://android/build/src/main/java/com/godot/game/GodotApp.java",
				"\t\tEdgeToEdge.enable(this);\n",
				"\t\tEdgeToEdge.enable(this);\n\t\tBlackSite13LauncherIcon.attach(this); // %s\n" % LAUNCHER_MARK,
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
