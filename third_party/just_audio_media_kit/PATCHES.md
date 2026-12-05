# Alloy patches

Vendored copy of `just_audio_media_kit` 2.1.0 (Unlicense, see LICENSE). It is
kept in the tree because the Linux playback engine needs the inner
`media_kit` player to run mpv audio filters (the equalizer), and the published
package keeps that player private.

Changes against upstream 2.1.0, all backward compatible:

- `MediaKitPlayer.player`: public getter for the underlying `media_kit`
  `Player`.
- `JustAudioMediaKit.activePlayer`: static getter for the most recently
  created `MediaKitPlayer`, cleared when that player is disposed.
- `MediaKitPlayer.concatenatingInsertAll`: moves the appended source from
  `length - 1` instead of `length`. Upstream passed an index past the end, so
  the move silently did nothing and an inserted track stayed at the end of the
  media_kit playlist while just_audio believed it was at `request.index`.

Nothing else differs except formatting. When upstream ships an equivalent
accessor, delete this folder, point `pubspec.yaml` back at the hosted package
and update the Linux engine.
