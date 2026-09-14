import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reliquary_game/game.dart';

import 'card_surface.dart';
import 'portraits.dart';
import 'rating_bar.dart';
import 'review_controller.dart';
import 'review_hud.dart';

/// Locked desktop review layout (brief §3).
class ReviewShell extends StatefulWidget {
  const ReviewShell({
    super.key,
    required this.controller,
    this.autoTick = true,
    this.onOpenOutpost,
    this.onOpenArchive,
    this.onOpenMap,
  });

  final ReviewController controller;

  /// When false, tests drive [ReviewController.tick] themselves so
  /// `pumpAndSettle` is not blocked by a periodic timer.
  final bool autoTick;

  final VoidCallback? onOpenOutpost;
  final VoidCallback? onOpenArchive;
  final VoidCallback? onOpenMap;

  @override
  State<ReviewShell> createState() => _ReviewShellState();
}

class _ReviewShellState extends State<ReviewShell> {
  Timer? _tick;
  final FocusNode _focus = FocusNode();

  ReviewController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    if (widget.autoTick) {
      _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
        unawaited(controller.tick(const Duration(milliseconds: 100)));
      });
    }
  }

  @override
  void didUpdateWidget(covariant ReviewShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoTick && !widget.autoTick) {
      _tick?.cancel();
      _tick = null;
    } else if (!oldWidget.autoTick && widget.autoTick && _tick == null) {
      _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
        unawaited(controller.tick(const Duration(milliseconds: 100)));
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _focus.dispose();
    super.dispose();
  }

  Map<ShortcutActivator, VoidCallback> get _bindings => {
    const SingleActivator(LogicalKeyboardKey.space): controller.onSpaceOrEnter,
    const SingleActivator(LogicalKeyboardKey.enter): controller.onSpaceOrEnter,
    const SingleActivator(LogicalKeyboardKey.numpadEnter):
        controller.onSpaceOrEnter,
    const SingleActivator(LogicalKeyboardKey.digit1): () =>
        controller.rate(Ease.again),
    const SingleActivator(LogicalKeyboardKey.numpad1): () =>
        controller.rate(Ease.again),
    const SingleActivator(LogicalKeyboardKey.digit2): () =>
        controller.rate(Ease.hard),
    const SingleActivator(LogicalKeyboardKey.numpad2): () =>
        controller.rate(Ease.hard),
    const SingleActivator(LogicalKeyboardKey.digit3): () =>
        controller.rate(Ease.good),
    const SingleActivator(LogicalKeyboardKey.numpad3): () =>
        controller.rate(Ease.good),
    const SingleActivator(LogicalKeyboardKey.digit4): () =>
        controller.rate(Ease.easy),
    const SingleActivator(LogicalKeyboardKey.numpad4): () =>
        controller.rate(Ease.easy),
    const SingleActivator(LogicalKeyboardKey.escape): controller.togglePause,
    const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
        controller.undoLast,
  };

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: _bindings,
      child: Focus(
        autofocus: true,
        focusNode: _focus,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            return Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ReviewHud(controller: controller),
                    const SizedBox(height: 10),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: PlayerPortraitStub(
                              session: controller.session,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 5,
                            child: AnkiCardWebView(
                              html: controller.displayedHtml,
                              paused: controller.paused,
                              answerVisible: controller.answerVisible,
                              emptyMessage: controller.status,
                              onOpenOutpost: widget.onOpenOutpost,
                              onOpenArchive: widget.onOpenArchive,
                              onOpenMap: widget.onOpenMap,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: EnemyPortraitStub(controller: controller),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    RatingBar(controller: controller),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
