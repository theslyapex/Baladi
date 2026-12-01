@tool
extends EditorPlugin

var export_plugin: AndroidExportPlugin

func _enter_tree() -> void:
    export_plugin = AndroidExportPlugin.new()
    add_export_plugin(export_plugin)

func _exit_tree() -> void:
    remove_export_plugin(export_plugin)
    export_plugin = null

class AndroidExportPlugin extends EditorExportPlugin:
    const PLUGIN_NAME := "BaladiMediaPicker"

    func _supports_platform(platform):
        return platform is EditorExportPlatformAndroid

    func _get_android_libraries(platform, debug):
        if debug:
            return PackedStringArray(["res://addons/baladi_media_picker/bin/debug/BaladiMediaPicker-debug.aar"])
        return PackedStringArray(["res://addons/baladi_media_picker/bin/release/BaladiMediaPicker-release.aar"])

    func _get_android_dependencies(platform, debug):
        return PackedStringArray([
            "com.google.firebase:firebase-messaging:24.1.2",
            "com.github.cafebazaar.Poolakey:poolakey:2.3.0"
        ])

    func _get_android_dependencies_maven_repos(platform, debug):
        return PackedStringArray(["https://maven.google.com", "https://jitpack.io"])

    func _get_name():
        return PLUGIN_NAME
