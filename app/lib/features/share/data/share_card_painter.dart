import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:alloy/features/share/data/share_card_palette.dart';
import 'package:alloy/features/share/domain/share_card.dart';
import 'package:alloy/features/share/domain/share_card_data.dart';
import 'package:alloy/features/share/domain/share_format.dart';
import 'package:alloy/features/share/domain/share_lyrics_window.dart';
import 'package:alloy/features/share/domain/share_style.dart';
import 'package:alloy/shared/design/tokens.dart';
import 'package:flutter/painting.dart';

/// Draws one [ShareCardData] onto a canvas of [size].
///
/// The preview and the exported file run this same painter at different
/// sizes; every length is relative to the width, so both look identical.
final class ShareCardPainter {
  /// Creates a painter for [data] over an already decoded [cover].
  new({
    required this.canvas,
    required this.size,
    required this.data,
    required this.cover,
    required this.backdrop,
  });

  /// Canvas the card is drawn on.
  final ui.Canvas canvas;

  /// Size of the exported card or of its preview.
  final ui.Size size;

  /// Contents of the card.
  final ShareCardData data;

  /// Decoded cover of the track, when it has one.
  final ui.Image? cover;

  /// Tiny pre-blurred cover used by the cover background style.
  final ui.Image? backdrop;

  /// Line box of every text, as a multiple of its font size.
  static const double _lineHeight = 1.16;

  late final double _s = size.width / 1080;
  late final bool _story = data.config.format == ShareFormat.story;
  late final double _margin = 84 * _s;
  late final SharePalette _palette = SharePalette.of(
    data.config.style,
    data.backdropColorArgb,
  );

  /// Paints the whole card.
  ///
  /// [withLyrics] is false for the background layer of the on-screen preview,
  /// which draws the lines as live text so the highlight follows the clip. The
  /// exported card always keeps them.
  void paint({bool withLyrics = true}) {
    _background();
    _wordmark();
    _content(withLyrics);
    _audioChip();
  }

  void _background() {
    final rect = ui.Offset.zero & size;
    final style = data.config.style;
    if (style == ShareStyle.cover && backdrop != null) {
      _drawCoverFit(backdrop!, rect);
      _scrim(rect);
    } else if (style == ShareStyle.cover && cover != null) {
      canvas.saveLayer(
        rect,
        ui.Paint()
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 48 * _s, sigmaY: 48 * _s),
      );
      _drawCoverFit(cover!, rect);
      canvas.restore();
      _scrim(rect);
    } else {
      canvas.drawRect(
        rect,
        ui.Paint()
          ..shader = ui.Gradient.linear(
            ui.Offset.zero,
            ui.Offset(size.width, size.height),
            [_palette.top, _palette.bottom],
          ),
      );
    }
    _glow();
  }

  void _scrim(ui.Rect rect) {
    canvas
      ..drawRect(rect, ui.Paint()..color = const Color(0x8C000000))
      ..drawRect(
        rect,
        ui.Paint()
          ..shader = ui.Gradient.linear(
            ui.Offset.zero,
            ui.Offset(0, size.height),
            [const Color(0x00000000), const Color(0x99000000)],
          ),
      );
  }

  void _glow() {
    final center = ui.Offset(size.width / 2, size.height * 0.3);
    final radius = size.width * 0.95;
    final strength = data.config.style == ShareStyle.cover ? 0.16 : 0.28;
    canvas.drawCircle(
      center,
      radius,
      ui.Paint()
        ..shader = ui.Gradient.radial(center, radius, [
          _palette.glow.withValues(alpha: strength),
          _palette.glow.withValues(alpha: 0),
        ]),
    );
  }

  void _wordmark() {
    final top = size.height * (_story ? 0.045 : 0.05);
    final painter = _text(
      'Alloy',
      fontSize: (_story ? 46 : 36) * _s,
      family: AppFonts.spaceGrotesk,
      weight: FontWeight.w700,
      color: const Color(0xF2FFFFFF),
      letterSpacing: 0.5 * _s,
      maxWidth: double.infinity,
    )..paint(canvas, ui.Offset(_margin, top));
    canvas.drawCircle(
      ui.Offset(_margin + painter.width + 10 * _s, top + painter.height * 0.68),
      4 * _s,
      ui.Paint()..color = _palette.accent,
    );
  }

  void _content(bool withLyrics) {
    if (data.config.card == ShareCard.lyrics) {
      _lyricsCard(withLyrics);
      return;
    }
    final items = _items();
    final top = size.height * (_story ? 0.15 : 0.13);
    final bottom = size.height * (_story ? 0.87 : 0.85);
    final total = items.fold<double>(
      0,
      (sum, item) => sum + item.gap + item.height,
    );
    var y = top + math.max(0, (bottom - top - total) / 2);
    for (final item in items) {
      y += item.gap;
      final side = item.coverSide;
      if (side != null) {
        _paintCover(
          ui.Rect.fromCenter(
            center: ui.Offset(size.width / 2, y + side / 2),
            width: side,
            height: side,
          ),
        );
      } else if (item.painter != null) {
        item.painter!.paint(canvas, ui.Offset(_margin, y));
      } else {
        item.custom!.paint(canvas, y);
      }
      y += item.height;
    }
  }

  /// Contents of the card, top to bottom, for the chosen template.
  List<_CardItem> _items() {
    final labels = data.labels;
    switch (data.config.card) {
      case ShareCard.cover:
        final artist = _artist();
        return [
          _CardItem(coverSide: (_story ? 720 : 320) * _s, gap: 0),
          _CardItem(painter: _title(), gap: (_story ? 56 : 36) * _s),
          if (artist != null) _CardItem(painter: artist, gap: 10 * _s),
        ];
      case ShareCard.lyrics:
        // Drawn by _lyricsCard; the lyrics are a scrolling window, not a
        // centered column of items.
        return const <_CardItem>[];
      case ShareCard.details:
        final artist = _artist();
        final album = _album();
        final quality = labels.quality;
        final tagline = labels.tagline;
        return [
          _CardItem(coverSide: (_story ? 560 : 300) * _s, gap: 0),
          _CardItem(painter: _title(), gap: (_story ? 48 : 32) * _s),
          if (artist != null) _CardItem(painter: artist, gap: 10 * _s),
          if (album != null) _CardItem(painter: album, gap: 8 * _s),
          if (quality != null) _CardItem(custom: _chip(quality), gap: 20 * _s),
          if (tagline != null)
            _CardItem(painter: _tagline(tagline), gap: 60 * _s),
        ];
    }
  }

  TextPainter _title() {
    return _text(
      data.track.title,
      fontSize: (_story ? 68 : 46) * _s,
      family: AppFonts.spaceGrotesk,
      weight: FontWeight.w700,
      maxLines: 2,
      letterSpacing: -0.4 * _s,
    );
  }

  TextPainter? _artist() {
    final artist = data.track.artist?.trim();
    if (artist == null || artist.isEmpty) return null;
    return _text(
      artist,
      fontSize: (_story ? 40 : 30) * _s,
      color: const Color(0xB3FFFFFF),
    );
  }

  TextPainter? _album() {
    final album = data.track.album?.trim();
    if (album == null || album.isEmpty) return null;
    return _text(
      album,
      fontSize: (_story ? 26 : 22) * _s,
      color: const Color(0x99FFFFFF),
    );
  }

  TextPainter _tagline(String text) {
    return _text(
      text,
      fontSize: (_story ? 38 : 30) * _s,
      weight: FontWeight.w600,
      color: const Color(0xE6FFFFFF),
    );
  }

  /// Small cover, title and artist that close the lyrics card.
  _Custom _footer() {
    final side = (_story ? 150 : 110) * _s;
    final gap = 26 * _s;
    final textWidth = size.width - 2 * _margin - side - gap;
    final title = _text(
      data.track.title,
      fontSize: (_story ? 36 : 26) * _s,
      family: AppFonts.spaceGrotesk,
      weight: FontWeight.w700,
      align: TextAlign.left,
      maxWidth: textWidth,
    );
    final artistText = data.track.artist?.trim();
    final artist = artistText == null || artistText.isEmpty
        ? null
        : _text(
            artistText,
            fontSize: (_story ? 26 : 20) * _s,
            color: const Color(0xB3FFFFFF),
            align: TextAlign.left,
            maxWidth: textWidth,
          );
    final textHeight =
        title.height + (artist == null ? 0 : 8 * _s + artist.height);
    final height = math.max(side, textHeight);
    return _Custom(
      height: height,
      paint: (canvas, y) {
        final width = side + gap + math.max(title.width, artist?.width ?? 0);
        final left = (size.width - width) / 2;
        _paintCover(
          ui.Rect.fromLTWH(left, y + (height - side) / 2, side, side),
        );
        final textLeft = left + side + gap;
        final textTop = y + (height - textHeight) / 2;
        title.paint(canvas, ui.Offset(textLeft, textTop));
        artist?.paint(
          canvas,
          ui.Offset(textLeft, textTop + title.height + 8 * _s),
        );
      },
    );
  }

  /// Outlined pill with the technical line of the file.
  _Custom _chip(String text) {
    final label = _text(
      text,
      fontSize: (_story ? 26 : 22) * _s,
      color: const Color(0xCCFFFFFF),
      letterSpacing: 0.4 * _s,
      maxWidth: double.infinity,
    );
    final padX = 22 * _s;
    final padY = 10 * _s;
    final width = label.width + 2 * padX;
    final height = label.height + 2 * padY;
    return _Custom(
      height: height,
      paint: (canvas, y) {
        final rect = ui.Rect.fromLTWH(_margin, y, width, height);
        final rrect = ui.RRect.fromRectAndRadius(
          rect,
          ui.Radius.circular(height / 2),
        );
        canvas
          ..drawRRect(rrect, ui.Paint()..color = const Color(0x14FFFFFF))
          ..drawRRect(
            rrect,
            ui.Paint()
              ..style = ui.PaintingStyle.stroke
              ..strokeWidth = 1.2 * _s
              ..color = const Color(0x33FFFFFF),
          );
        label.paint(canvas, ui.Offset(rect.left + padX, y + padY));
      },
    );
  }

  /// Paints the footer and the scrolling window of lyric lines.
  void _lyricsCard(bool withLyrics) {
    final footer = _footer();
    final footerBottom = size.height * (_story ? 0.87 : 0.85);
    footer.paint(canvas, footerBottom - footer.height);
    if (withLyrics) _paintLyricsWindow();
  }

  /// Draws the active line and its neighbours inside the window.
  void _paintLyricsWindow() {
    final rows = _lyricsRows;
    if (rows.isEmpty) return;
    final viewport = _lyricsViewport();
    final anchorTop = viewport.top + viewport.height * ShareLyricsWindow.anchor;
    final anchor = _anchorRow(rows);
    canvas
      ..save()
      ..clipRect(viewport)
      ..saveLayer(viewport, ui.Paint());
    for (final row in rows) {
      final top = anchorTop + row.top - anchor.top;
      if (top + row.painter.height < viewport.top || top > viewport.bottom) {
        continue;
      }
      row.painter.paint(canvas, ui.Offset(_margin, top));
    }
    // Fade the open edges so the window reads as a viewport, not a hard clip.
    canvas
      ..saveLayer(viewport, ui.Paint())
      ..drawRect(
        viewport,
        ui.Paint()
          ..blendMode = ui.BlendMode.dstIn
          ..shader = ui.Gradient.linear(
            viewport.topCenter,
            viewport.bottomCenter,
            const [
              Color(0x00FFFFFF),
              Color(0xFFFFFFFF),
              Color(0xFFFFFFFF),
              Color(0x00FFFFFF),
            ],
            const [0, ShareLyricsWindow.fade, 1 - ShareLyricsWindow.fade, 1],
          ),
      )
      ..restore()
      ..restore()
      ..restore();
  }

  /// Accent color the card uses for the active lyric line.
  int get accentArgb => _palette.accent.toARGB32();

  /// Window of the card that shows lyrics, top to bottom.
  ui.Rect _lyricsViewport() {
    final top = size.height * ShareLyricsWindow.top(story: _story);
    final bottom = size.height * ShareLyricsWindow.bottom(story: _story);
    return ui.Rect.fromLTRB(0, top, size.width, bottom);
  }

  /// Every lyric line with its top inside the window layout.
  ///
  /// Lines wrap when they do not fit in the width instead of being cut, as in
  /// the Now Playing lyrics, so an entry may take more than one row.
  late final List<_LyricRow> _lyricsRows = _layOutLyrics();

  List<_LyricRow> _layOutLyrics() {
    final viewport = _lyricsViewport();
    final row = viewport.height / ShareLyricsWindow.rows;
    final fontSize = row * ShareLyricsWindow.fontShare;
    final gap = row * ShareLyricsWindow.gapShare;
    final active = data.activeLine;
    final rows = <_LyricRow>[];
    var top = 0.0;
    for (var index = 0; index < data.lines.length; index++) {
      final text = data.lines[index].text.trim();
      if (text.isEmpty) continue;
      final highlighted = active != null && index == active;
      final painter = _text(
        text,
        fontSize: fontSize,
        weight: highlighted ? FontWeight.w700 : FontWeight.w500,
        color: highlighted
            ? _palette.accent
            : active == null && rows.isEmpty
            ? const Color(0xF2FFFFFF)
            : const Color(0xA6FFFFFF),
        align: TextAlign.left,
        maxLines: null,
      );
      rows.add(_LyricRow(line: index, top: top, painter: painter));
      top += painter.height + gap;
    }
    return rows;
  }

  /// Row the window keeps at the anchor.
  _LyricRow _anchorRow(List<_LyricRow> rows) {
    final active = data.activeLine;
    if (active == null) return rows.first;
    return rows.firstWhere(
      (row) => row.line == active,
      orElse: () => rows.first,
    );
  }

  void _paintCover(ui.Rect rect) {
    final radius = math.min(34 * _s, rect.width * 0.14);
    final rrect = ui.RRect.fromRectAndRadius(rect, ui.Radius.circular(radius));
    canvas
      ..drawRRect(
        rrect.shift(ui.Offset(0, 16 * _s)),
        ui.Paint()
          ..color = const Color(0x66000000)
          ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, 26 * _s),
      )
      ..save()
      ..clipRRect(rrect);
    if (cover != null) {
      final image = cover!;
      final side = math.min(image.width, image.height).toDouble();
      canvas.drawImageRect(
        image,
        ui.Rect.fromCenter(
          center: ui.Offset(image.width / 2, image.height / 2),
          width: side,
          height: side,
        ),
        rect,
        ui.Paint()..filterQuality = ui.FilterQuality.high,
      );
    } else {
      canvas.drawRect(
        rect,
        ui.Paint()
          ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [
            _palette.top,
            _palette.bottom,
          ]),
      );
      _note(rect);
    }
    canvas
      ..restore()
      ..drawRRect(
        rrect,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.5 * _s
          ..color = const Color(0x1FFFFFFF),
      );
  }

  void _note(ui.Rect rect) {
    final paint = ui.Paint()..color = const Color(0x80FFFFFF);
    final stroke = ui.Paint()
      ..color = const Color(0x80FFFFFF)
      ..strokeWidth = rect.width * 0.02
      ..strokeCap = ui.StrokeCap.round;
    final r = rect.width * 0.05;
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    canvas
      ..drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(cx - r * 1.7, cy + r * 1.3),
          width: r * 2.6,
          height: r * 2,
        ),
        paint,
      )
      ..drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(cx + r * 1.9, cy + r * 0.2),
          width: r * 2.6,
          height: r * 2,
        ),
        paint,
      )
      ..drawLine(
        ui.Offset(cx - r * 0.5, cy + r * 1.3),
        ui.Offset(cx - r * 0.5, cy - r * 2.4),
        stroke,
      )
      ..drawLine(
        ui.Offset(cx + r * 3.1, cy + r * 0.2),
        ui.Offset(cx + r * 3.1, cy - r * 3.3),
        stroke,
      )
      ..drawLine(
        ui.Offset(cx - r * 0.5, cy - r * 2.4),
        ui.Offset(cx + r * 3.1, cy - r * 3.3),
        stroke,
      );
  }

  void _audioChip() {
    if (!data.config.withAudio) return;
    final width = 356 * _s;
    final height = 84 * _s;
    final center = ui.Offset(
      size.width / 2,
      size.height - (_story ? 150 : 90) * _s,
    );
    final rect = ui.Rect.fromCenter(
      center: center,
      width: width,
      height: height,
    );
    final rrect = ui.RRect.fromRectAndRadius(
      rect,
      ui.Radius.circular(height / 2),
    );
    canvas
      ..drawRRect(rrect, ui.Paint()..color = const Color(0x1AFFFFFF))
      ..drawRRect(
        rrect,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 1.5 * _s
          ..color = const Color(0x2EFFFFFF),
      );

    final random = math.Random(data.track.id.hashCode);
    const bars = 18;
    final barWidth = 4.5 * _s;
    final gap = 5.5 * _s;
    final barsWidth = bars * barWidth + (bars - 1) * gap;
    final label = _text(
      _formatDuration(data.config.length),
      fontSize: 28 * _s,
      weight: FontWeight.w500,
      color: const Color(0xD9FFFFFF),
      maxWidth: double.infinity,
    );
    final contentWidth = barsWidth + 14 * _s + label.width;
    var x = center.dx - contentWidth / 2;
    final barPaint = ui.Paint()..color = _palette.accent;
    for (var i = 0; i < bars; i++) {
      final barHeight = (10 + random.nextInt(26)) * _s;
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(x, center.dy - barHeight / 2, barWidth, barHeight),
          ui.Radius.circular(barWidth / 2),
        ),
        barPaint,
      );
      x += barWidth + gap;
    }
    label.paint(canvas, ui.Offset(x + 14 * _s, center.dy - label.height / 2));
  }

  void _drawCoverFit(ui.Image image, ui.Rect dst) {
    final imageWidth = image.width.toDouble();
    final imageHeight = image.height.toDouble();
    final scale = math.max(dst.width / imageWidth, dst.height / imageHeight);
    canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(0, 0, imageWidth, imageHeight),
      ui.Rect.fromCenter(
        center: dst.center,
        width: imageWidth * scale,
        height: imageHeight * scale,
      ),
      ui.Paint()..filterQuality = ui.FilterQuality.low,
    );
  }

  TextPainter _text(
    String text, {
    required double fontSize,
    String family = AppFonts.inter,
    FontWeight weight = FontWeight.w400,
    Color color = const Color(0xFFFFFFFF),
    double letterSpacing = 0,
    int? maxLines = 1,
    double? maxWidth,
    TextAlign align = TextAlign.center,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: family,
          fontSize: fontSize,
          fontWeight: weight,
          color: color,
          letterSpacing: letterSpacing,
          height: _lineHeight,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
      ellipsis: maxLines == null ? null : '…',
    )..layout(maxWidth: maxWidth ?? size.width - 2 * _margin);
    return painter;
  }
}

String _formatDuration(Duration duration) {
  final seconds = duration.inSeconds;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

final class _CardItem {
  const new({required this.gap, this.painter, this.coverSide, this.custom});

  final TextPainter? painter;
  final double? coverSide;
  final _Custom? custom;
  final double gap;

  double get height => custom?.height ?? coverSide ?? painter!.height;
}

/// One lyric entry inside the window layout.
final class _LyricRow {
  const new({required this.line, required this.top, required this.painter});

  /// Index of the line in the card data.
  final int line;

  /// Top of the entry after the previous one, in card pixels.
  final double top;

  /// Text of the entry, already laid out at the window width.
  final TextPainter painter;
}

/// Drawing that does not fit the centered text or cover items.
final class _Custom {
  const new({required this.height, required this.paint});

  final double height;
  final void Function(ui.Canvas canvas, double y) paint;
}
