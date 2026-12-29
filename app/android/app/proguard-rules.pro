# Keep Flutter wrapper and plugins intact when minification is later enabled.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.faceswap.studio.** { *; }

# Keep future ONNX Runtime JNI bindings when local inference is enabled.
-keep class ai.onnxruntime.** { *; }
