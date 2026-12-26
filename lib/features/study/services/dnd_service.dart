import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Abstraction over Android Do Not Disturb (Notification Policy Access).
abstract interface class DndService {
  bool get isSupported;

  Future<bool> hasPolicyAccess();

  Future<void> openPolicyAccessSettings();

  Future<int?> getCurrentInterruptionFilter();

  /// Enables priority-only DND (preserving alarms & allowed calls per user
  /// policy) ONLY when permission is granted. Returns `true` if changed.
  Future<bool> enablePriorityDnd();

  /// Restores the previously captured interruption filter when permitted.
  Future<bool> restoreInterruptionFilter(int? previousFilter);
}

/// Safe `MethodChannel` bridge to Android's `NotificationManager`.
///
/// Never silently changes DND without explicit Notification Policy Access.
class AndroidDndService implements DndService {
  static const _channel = MethodChannel('com.flashflow.app/dnd');

  @override
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> hasPolicyAccess() async {
    if (!isSupported) return false;
    try {
      final result = await _channel.invokeMethod<bool>('hasPolicyAccess');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> openPolicyAccessSettings() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('openPolicyAccessSettings');
    } catch (_) {
      // Ignore on unsupported devices.
    }
  }

  @override
  Future<int?> getCurrentInterruptionFilter() async {
    if (!isSupported) return null;
    try {
      return await _channel.invokeMethod<int>('getCurrentInterruptionFilter');
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> enablePriorityDnd() async {
    if (!isSupported) return false;
    try {
      final hasAccess = await hasPolicyAccess();
      if (!hasAccess) return false;
      final ok = await _channel.invokeMethod<bool>('setPriorityDnd');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> restoreInterruptionFilter(int? previousFilter) async {
    if (!isSupported || previousFilter == null) return false;
    try {
      final hasAccess = await hasPolicyAccess();
      if (!hasAccess) return false;
      final ok = await _channel.invokeMethod<bool>(
        'restoreInterruptionFilter',
        {'filter': previousFilter},
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
