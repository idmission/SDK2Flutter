# The plugin applies per-request options by calling SDK setters and enum
# constants by name (IdmOptionsMapper), so keep them in minified app builds.
# The SDK's own rules already keep com.idmission.sdk2.client.model.**.
-keep class com.idmission.sdk2.capture.presentation.camera.helpers.** { *; }
-keep enum com.idmission.sdk2.** { *; }
