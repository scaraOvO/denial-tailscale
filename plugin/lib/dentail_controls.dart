@Plugin()
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:denial_flutter_sdk/dashboard.dart';
import 'package:denial_flutter_sdk/status_bar.dart';
import 'package:denial_sdk/composition.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const _cli = '/usr/bin/tailscale';

Future<String> _readState() async {
  try {
    final result = await Process.run(_cli, ['status','--json','--peers=false'])
        .timeout(const Duration(seconds: 4));
    return jsonDecode(result.stdout as String)['BackendState'] as String;
  } catch (_) {
    return 'Unavailable';
  }
}

final _state = StreamProvider.autoDispose<String>((ref) async* {
  var stopped = false;
  ref.onDispose(() => stopped = true);
  while (!stopped) {
    yield await _readState();
    await Future<void>.delayed(const Duration(seconds: 5));
  }
});

final _control = NotifierProvider<_Control, bool>(_Control.new);

class _Control extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> toggle() async {
    if (state) return;
    state = true;
    try {
      final current = await _readState();
      if (current == 'Running' || current == 'Stopped') {
        final args = current == 'Running' ? ['down'] : ['up', '--timeout=10s'];
        var result = await Process.run(_cli, args);
        if (result.exitCode != 0 &&
            result.stderr.toString().toLowerCase().contains('access denied')) {
          result = await Process.run('/usr/bin/pkexec', [_cli,...args]);
        }
        if (result.exitCode == 0 || result.exitCode == 126) return;
      }
      await Process.start('/usr/bin/dentail', [], mode: ProcessStartMode.detached);
    } on ProcessException {
      // Missing CLI or GUI: keep the shell responsive.
    } finally {
      if (ref.mounted) {
        state = false;
        ref.invalidate(_state);
      }
    }
  }
}

@Provides(ShellStatusMark)
final class DenTailStatus implements ShellStatusMark {
  const DenTailStatus();

  @override
  String get id => 'dentail_controls.status';

  @override
  StatusMarkState? watch(BuildContext context, WidgetRef ref) {
    if (ref.watch(_state).value != 'Running') return null;
    return const StatusMarkState(icon: Icons.vpn_key_rounded, label: 'Tailscale 已连接');
  }
}

@Provides(ShellQuickTile)
final class DenTailTile implements ShellQuickTile {
  const DenTailTile();

  @override
  String get id => 'dentail_controls.toggle';

  @override
  QuickTileState watch(BuildContext context, WidgetRef ref) {
    final status = ref.watch(_state).value;
    final busy = ref.watch(_control);
    return QuickTileState(
      title: 'Tailscale',
      icon: Icons.vpn_key_rounded,
      active: status == 'Running',
      enabled: !busy && status != null,
      busy: busy,
      subtitle: busy ? '正在切换' : switch(status) {
        'Running' => '已连接',
        'Stopped' => '已断开',
        'NeedsLogin' => '登录',
        'Starting' => '连接中',
        null => '读取中',
        _ => '打开 DenTail',
      },
    );
  }

  @override
  void activate(WidgetRef ref) {
    unawaited(ref.read(_control.notifier).toggle());
  }
}
