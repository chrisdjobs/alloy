# Changelog

All notable changes to Alloy are documented here. The Flutter app version lives
in [`app/pubspec.yaml`](../app/pubspec.yaml); the future web app will read this
file.

## Unreleased

- The queue can now be reordered while shuffle is on: dragging a row changes
  the playing order without reloading playback, and turning shuffle off still
  returns to the order the queue was built in.
- The now-playing screen now derives its accent color from the artwork, skipping
  black and lifting dark hues so the controls stay readable; tracks without a
  cover keep the theme accent.
- Share cards now save and share the image together with the audio segment.
  Saved files go to the public Downloads folder (`Downloads/Alloy`) on Android
  and Linux, so the gallery and other apps can reach them; sharing writes the
  files to a temporary folder the system can clean, and the receiving app gets
  real attachments instead of text only.
