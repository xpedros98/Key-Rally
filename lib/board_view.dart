// The board to move around in: the wheel or two fingers bring it nearer,
// dragging moves it, and a click on a square tells what is played on it.
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'board.dart';
import 'board_scene.dart';
import 'mini_icons.dart';
import 'minigames.dart';
import 'party.dart';

/// Built again on every frame by whoever holds it: that moves the camera.
class BoardView extends StatefulWidget {
  const BoardView(
      {super.key,
      required this.s,
      required this.t,
      required this.painter,
      required this.walking,
      required this.team,
      this.onMiss});

  final PartyState s;
  final String Function(String) t;

  /// The board as seen by a camera, with one square lit (or -1).
  final BoardPainter Function(BoardCamera camera, int lit) painter;

  /// The die or a pawn is moving.
  final bool walking;

  /// The team whose piece the button looks for.
  final int team;

  /// A click that is not on any square, on the board, and the board's size.
  final void Function(Offset at, Size size)? onMiss;

  @override
  State<BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<BoardView> {
  /// Kept while a minigame is on, so the board comes back as it was left.
  static BoardCamera _kept = BoardCamera();
  late final BoardCamera camera;
  Size _size = Size.zero;

  /// The square under the mouse, and the one that was clicked.
  int _over = -1, _chosen = -1;

  /// Where the camera is going by itself: a place and how near.
  (Offset, double)? _goal;

  /// Goes after the pawn, unless someone has moved the board meanwhile.
  bool _follow = true;
  double _from = 1; // the zoom when two fingers came down

  /// No more need for the hint. Kept from one round to the next, though the
  /// board is made anew after each minigame.
  static bool _used = false;

  @override
  void initState() {
    super.initState();
    // A new game starts with the whole board in sight.
    if (widget.s.round <= 1) _kept = BoardCamera();
    camera = _kept..pawn = null;
  }

  @override
  void didUpdateWidget(BoardView old) {
    super.didUpdateWidget(old);
    if (widget.walking && !old.walking) {
      _follow = true;
      _chosen = -1;
      camera.pawn = null;
    }
    if (_size.isEmpty) return;
    final goal = _goal, pawn = camera.pawn;
    if (goal != null) {
      if (camera.glide(goal.$1, goal.$2, .14, _size)) _goal = null;
    } else if (widget.walking && _follow && !camera.whole && pawn != null) {
      camera.glide(pawn, camera.zoom, .08, _size);
    }
  }

  void _byHand() {
    _goal = null;
    _follow = false;
    _used = true;
  }

  /// The square at [at] on the screen, or -1.
  int _squareAt(Offset at) {
    final l = camera.layout;
    if (l == null) return -1;
    final p = camera.toBoard(at);
    var best = -1;
    var least = l.step * .55;
    for (var i = 0; i < l.stones.length; i++) {
      final d = (l.stones[i] - p).distance;
      if (d < least) {
        least = d;
        best = i;
      }
    }
    return best;
  }

  void _zoomBy(double k) {
    _byHand();
    final to = (camera.zoom * k).clamp(1.0, BoardCamera.most);
    _goal = (camera.toBoard(_size.center(Offset.zero)), to);
  }

  /// To where the team stands.
  void _find() {
    final l = camera.layout;
    if (l == null) return;
    _byHand();
    final at = widget.s.pos[widget.team.clamp(0, 1)];
    _goal = (
      l.stones[at.clamp(0, l.stones.length - 1)],
      math.max(2.2, camera.zoom)
    );
  }

  Widget _button(IconData icon, VoidCallback? onTap, String key,
          {Color color = Vint.paperLight, Color ink = Vint.ink}) =>
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: GestureDetector(
          key: Key(key),
          behavior: HitTestBehavior.opaque,
          onTap: onTap ?? () {},
          child: MouseRegion(
            cursor: onTap == null
                ? SystemMouseCursors.basic
                : SystemMouseCursors.click,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Vint.ink, width: 2.5),
              ),
              child: Icon(icon,
                  size: 24, color: onTap == null ? ink.withAlpha(90) : ink),
            ),
          ),
        ),
      );

  /// What is played on square [i], beside it and never over it.
  Widget _card(int i) {
    final l = camera.layout!;
    final game = widget.s.picked[i];
    final at = camera.toScreen(l.stones[i]);
    final gap = l.step * camera.zoom * .62 + 6;
    final wide = math.min(320.0, _size.width - 16);
    final below = at.dy < _size.height / 2;
    final left =
        (at.dx - wide / 2).clamp(8.0, math.max(8.0, _size.width - wide - 8));
    // With a big stone near the middle there is still room for the card.
    return Positioned(
      left: left.toDouble(),
      width: wide,
      top: below ? math.min(at.dy + gap, _size.height - 150) : null,
      bottom: below
          ? null
          : math.min(_size.height - at.dy + gap, _size.height - 150),
      child: IgnorePointer(
        child: Container(
          key: const Key('squarecard'),
          padding: const EdgeInsets.fromLTRB(10, 9, 12, 10),
          decoration: BoxDecoration(
            color: Vint.paperLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Vint.ink, width: 3),
            boxShadow: const [BoxShadow(color: Vint.ink, offset: Offset(0, 4))],
          ),
          child: Row(children: [
            MiniIcon(game, 72),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.t('square').replaceFirst('{}', '$i'),
                        style: const TextStyle(
                            fontFamily: 'Rubik',
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: Vint.inkSoft)),
                    Text(widget.t('m_$game'),
                        style: const TextStyle(
                            fontFamily: 'Lilita',
                            fontSize: 21,
                            height: 1.05,
                            color: Vint.red)),
                    const SizedBox(height: 3),
                    Text(widget.t('h_$game'),
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontFamily: 'Rubik',
                            fontWeight: FontWeight.w500,
                            fontSize: 12.5,
                            height: 1.2,
                            color: Vint.ink)),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }

  /// Beside the board, so as not to hide any square.
  Widget _tools() => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _button(
                Icons.add,
                camera.zoom < BoardCamera.most - .01
                    ? () => _zoomBy(1.6)
                    : null,
                'zoomin'),
            _button(Icons.remove, camera.whole ? null : () => _zoomBy(1 / 1.6),
                'zoomout'),
            _button(
                Icons.zoom_out_map,
                camera.whole
                    ? null
                    : () {
                        _byHand();
                        _goal = (_size.center(Offset.zero), 1);
                      },
                'zoomall'),
            _button(Icons.my_location, _find, 'findteam',
                color: Vint.teams[widget.team.clamp(0, 1)],
                ink: Vint.paperLight),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: _board()),
        const SizedBox(width: 6),
        SizedBox(width: 40, child: _tools()),
      ]);

  Widget _board() => LayoutBuilder(builder: (context, box) {
        if (_size != box.biggest) {
          _size = box.biggest;
          camera
            ..layout = null
            ..pan(Offset.zero, _size);
        }
        final lit = _over >= 0 ? _over : _chosen;
        final shown = !widget.walking &&
            lit > 0 &&
            lit < widget.s.picked.length &&
            camera.layout != null &&
            // Not once its square has been left out of sight.
            (Offset.zero & _size)
                .contains(camera.toScreen(camera.layout!.stones[lit]));
        return Stack(fit: StackFit.expand, children: [
          Listener(
            onPointerSignal: (e) {
              if (e is! PointerScrollEvent) return;
              GestureBinding.instance.pointerSignalResolver.register(e, (_) {
                _byHand();
                camera.zoomTo(
                    camera.zoom * math.exp(-e.scrollDelta.dy * .0018),
                    e.localPosition,
                    _size);
              });
            },
            child: MouseRegion(
              cursor: _over > 0
                  ? SystemMouseCursors.click
                  : camera.whole
                      ? MouseCursor.defer
                      : SystemMouseCursors.grab,
              onHover: (e) => _over = _squareAt(e.localPosition),
              onExit: (_) => _over = -1,
              child: GestureDetector(
                key: const Key('board'),
                behavior: HitTestBehavior.opaque,
                onTapUp: (e) {
                  final i = _squareAt(e.localPosition);
                  _used = true;
                  _chosen = i == _chosen ? -1 : i;
                  // A finger leaves nothing pointing at a square.
                  if (e.kind != PointerDeviceKind.mouse) _over = -1;
                  if (i < 0) {
                    widget.onMiss?.call(camera.toBoard(e.localPosition), _size);
                  }
                },
                onScaleStart: (_) {
                  _byHand();
                  _over = -1;
                  _from = camera.zoom;
                },
                onScaleUpdate: (e) => camera
                  ..pan(e.focalPointDelta, _size)
                  ..zoomTo(_from * e.scale, e.localFocalPoint, _size),
                child: CustomPaint(
                    size: Size.infinite, painter: widget.painter(camera, lit)),
              ),
            ),
          ),
          if (shown) _card(lit),
          if (!_used && !widget.walking)
            Positioned(
              left: 0,
              right: 0,
              // Between the path and the wheels.
              top: (camera.layout?.step ?? 60) * 1.32,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                        color: const Color(0xCC3B2A20),
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(widget.t('boardhint'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontFamily: 'Rubik',
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: Vint.paperLight)),
                  ),
                ),
              ),
            ),
        ]);
      });
}
