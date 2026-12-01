# Alloy patches

Vendored copy of `just_audio_media_kit` 2.1.0 (Unlicense, see LICENSE). It is
kept in the tree because the Linux playback engine needs the inner
`media_kit` player to run mpv audio filters (the equalizer), and the published
package keeps that player private.

Changes against upstream 2.1.0, both backward compatible:

- `MediaKitPlayer.player`: public getter for the underlying `media_kit`
  `Player`.
- `JustAudioMediaKit.activePlayer`: static getter for the most recently
  created `MediaKitPlayer`, cleared when that player is disposed.

Nothing else differs except formatting. When upstream ships an equivalent
accessor, delete this folder, point `pubspec.yaml` back at the hosted package
and update the Linux engine.
