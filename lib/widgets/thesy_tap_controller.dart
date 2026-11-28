import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../content/thesy_lines.dart';
import '../providers/finance_provider.dart';

enum ThesyMood { idle, talking, annoyed, angry, happy }

/// Distinguishes steady consecutive taps from rapid spam by inter-tap gap (450ms):
/// - Gap >= 450ms (steady tap): ALWAYS advances to a fresh, non-repeating advice line
/// - Gap < 450ms, 3–5 times in a row: annoyed expression + quip
/// - Gap < 450ms, >= 6 times in a row: angry 4-second sulk (taps during sulk
///   produce a subtle stubborn head-shake so input never feels dead), followed
///   by a forgiving blink back to normal.
class ThesyTapController extends ChangeNotifier {
  static const Duration rapidTapThreshold = Duration(milliseconds: 450);

  final AdviceBag _advice;
  final DateTime Function() _clock;
  final Random _rng;
  final VoidCallback? onForgiveBlink;

  DateTime? _lastTapAt;
  DateTime? _sulkUntil;
  int _rapidStreak = 0;

  ThesyMood _mood = ThesyMood.idle;
  String? _bubble;
  Timer? _resetTimer;

  int _talkBounceTick = 0;
  int _sulkShakeTick = 0;
  int _forgiveBlinkTick = 0;

  ThesyTapController({
    AdviceBag? advice,
    DateTime Function()? clock,
    Random? random,
    this.onForgiveBlink,
  })  : _advice = advice ?? AdviceBag(),
        _clock = clock ?? DateTime.now,
        _rng = random ?? Random();

  ThesyMood get mood => _mood;
  String? get bubble => _bubble;
  int get talkBounceTick => _talkBounceTick;
  int get sulkShakeTick => _sulkShakeTick;
  int get forgiveBlinkTick => _forgiveBlinkTick;

  bool get isSulking {
    final until = _sulkUntil;
    return until != null && _clock().isBefore(until);
  }

  String _pickDifferent(List<String> list) {
    final candidates = list.where((line) => line != _bubble).toList();
    final src = candidates.isNotEmpty ? candidates : list;
    return src[_rng.nextInt(src.length)];
  }

  void onTap(FinanceProvider provider, {bool bubbleEnabled = true}) {
    final now = _clock();
    final gap = _lastTapAt == null ? null : now.difference(_lastTapAt!);
    _lastTapAt = now;

    // While sulking, still give a tiny stubborn head-shake so tap doesn't feel broken
    if (_sulkUntil != null && now.isBefore(_sulkUntil!)) {
      _sulkShakeTick++;
      HapticFeedback.selectionClick();
      notifyListeners();
      return;
    }
    _sulkUntil = null;

    _rapidStreak =
        (gap != null && gap < rapidTapThreshold) ? _rapidStreak + 1 : 0;

    if (_rapidStreak >= 6) {
      _sulkUntil = now.add(const Duration(seconds: 4));
      _rapidStreak = 0;
      _show(
        ThesyMood.angry,
        bubbleEnabled
            ? _pickDifferent(ThesyLines.angry(isEn: provider.isEnglish))
            : null,
        4000,
        forgiveOnDone: true,
      );
      HapticFeedback.heavyImpact();
    } else if (_rapidStreak >= 3) {
      _show(
        ThesyMood.annoyed,
        bubbleEnabled
            ? _pickDifferent(ThesyLines.annoyed(isEn: provider.isEnglish))
            : null,
        2500,
      );
      HapticFeedback.mediumImpact();
    } else {
      _talkBounceTick++;
      _show(
        ThesyMood.talking,
        bubbleEnabled ? _advice.next(provider) : null,
        4500,
      );
      HapticFeedback.selectionClick();
    }
  }

  /// Plays a brief happy expression (e.g. when income is added) without
  /// interrupting an active angry sulk.
  void showHappyReaction({int durationMs = 1500}) {
    if (isSulking) return;
    _show(ThesyMood.happy, _bubble, durationMs);
  }

  /// Dismisses the active speech bubble cleanly (while keeping sulk lock if angry).
  void dismissBubble() {
    if (_bubble == null && _mood == ThesyMood.idle) return;
    if (isSulking) {
      _bubble = null;
      notifyListeners();
      return;
    }
    _resetTimer?.cancel();
    _mood = ThesyMood.idle;
    _bubble = null;
    notifyListeners();
  }

  void _show(
    ThesyMood nextMood,
    String? text,
    int durationMs, {
    bool forgiveOnDone = false,
  }) {
    _mood = nextMood;
    _bubble = text;
    notifyListeners();
    _resetTimer?.cancel();
    _resetTimer = Timer(Duration(milliseconds: durationMs), () {
      final wasAngry = forgiveOnDone;
      _mood = ThesyMood.idle;
      _bubble = null;
      _sulkUntil = null;
      if (wasAngry) {
        _forgiveBlinkTick++;
      }
      notifyListeners();
      if (wasAngry) {
        onForgiveBlink?.call();
      }
    });
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }
}
