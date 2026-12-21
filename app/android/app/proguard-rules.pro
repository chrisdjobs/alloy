# Glance starts a widget action by reflecting on the ActionCallback class name
# and calling its no-arg constructor. glance-appwidget's own keep rule keeps
# only the class name, so R8 still removes the constructor and onAction in
# release builds and every widget tap fails. Keep the whole callback.
-keep class * extends androidx.glance.appwidget.action.ActionCallback {
    *;
}
