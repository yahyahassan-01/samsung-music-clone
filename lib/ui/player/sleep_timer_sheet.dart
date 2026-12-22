import 'package:flutter/material.dart';
import '../../audio/audio_handler.dart';
import '../../main.dart';

Future<void> showSleepTimerSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: StreamBuilder(
          stream: Stream.periodic(const Duration(seconds: 1)),
          builder: (context, _) {
            final left = player.sleepRemaining;
            final mode = handler.sleepAt.value;
            final status = mode != null
                ? 'Stops at end of ${mode.name}'
                : left != null && !left.isNegative
                    ? 'Stops in ${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')}'
                    : 'Sleep timer off';
            void pick(VoidCallback action) {
              action();
              Navigator.pop(context);
            }

            return Column(mainAxisSize: MainAxisSize.min, children: [
              Text(status, style: Theme.of(context).textTheme.titleMedium),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final m in [5, 10, 15, 30, 45, 60])
                    ActionChip(
                        label: Text('$m min'),
                        onPressed: () => pick(() => player.startSleepTimer(Duration(minutes: m)))),
                  for (final end in SleepAt.values)
                    ActionChip(
                        label: Text('End of ${end.name}'),
                        onPressed: () => pick(() {
                              player.cancelSleepTimer();
                              handler.sleepAtEnd(end);
                            })),
                ]),
              ),
              TextButton(onPressed: () => pick(player.cancelSleepTimer), child: const Text('Cancel timer')),
            ]);
          },
        ),
      ),
    );
