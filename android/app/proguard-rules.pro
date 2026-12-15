# ---------------------------------------------------------------------------
# Baqy Release ProGuard / R8 Rules
# Only minimal, targeted keep rules required by runtime reflection / Android.
# Firebase, Google Sign-In, Play Services, and package:jni ship their own
# consumer-rules.pro inside their AARs and are merged automatically by R8.
# ---------------------------------------------------------------------------

# Gson reflection: preserve generic type signatures, runtime annotations
# (e.g. @SerializedName), and inner/enclosing class metadata needed by
# TypeToken and model deserialization.
-keepattributes Signature, *Annotation*, EnclosingMethod, InnerClasses

# flutter_local_notifications: uses Gson reflection to serialize and
# deserialize NotificationDetails and nested style/channel models when
# scheduling notifications and restoring them after device reboot.
-keep class com.dexterous.flutterlocalnotifications.models.** { *; }
-keep class com.dexterous.flutterlocalnotifications.RuntimeTypeAdapterFactory { *; }

# Gson TypeToken: flutter_local_notifications creates anonymous subclasses
# such as `new TypeToken<ArrayList<NotificationDetails>>() {}` which rely
# on the superclass generic type being preserved at runtime.
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken

# App components instantiated by Android OS via reflection (Widget & Service).
-keep class com.mohamedibrahim.baqy.BaqyVoiceWidget { *; }
-keep class com.mohamedibrahim.baqy.WidgetRecordingService { *; }
