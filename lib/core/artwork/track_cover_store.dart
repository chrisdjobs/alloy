import 'dart:typed_data';

import 'package:alloy/core/artwork/artwork_ref.dart';
import 'package:alloy/core/platform/artwork_store.dart';
import 'package:crypto/crypto.dart';

/// Covers picked by the listener, kept in the app and never written to files.
///
/// The store is keyed by the content hash, so the same image picked twice
/// resolves to one entry and the artwork pipeline treats it like any other
/// reference. It must use persistent storage: evicting a picked cover would
/// silently drop the choice.
final class TrackCoverStore {
  /// Creates the store over [store].
  const new({required this.store});

  /// Persistent byte storage for the picked covers.
  final ArtworkStore store;

  /// Stores [bytes] and returns the reference that resolves them.
  Future<ArtworkRef> save(Uint8List bytes) async {
    final ref = ArtworkRef(sha256.convert(bytes).toString());
    await store.write(ref.hash, bytes);
    return ref;
  }

  /// Returns the picked cover behind [ref], or null when it is not one.
  Future<Uint8List?> read(ArtworkRef ref) => store.read(ref.hash);
}
