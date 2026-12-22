import 'package:flutter/material.dart';
import '../../audio/equalizer.dart';

Future<void> showEqualizerSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: ListenableBuilder(
          listenable: equalizer,
          builder: (_, __) {
            final eq = equalizer;
            if (!eq.available) {
              return const SizedBox(height: 160, child: Center(child: Text('Play a track to use the equalizer')));
            }
            return Column(mainAxisSize: MainAxisSize.min, children: [
              SwitchListTile(title: const Text('Equalizer'), value: eq.enabled, onChanged: eq.setEnabled),
              Wrap(spacing: 8, children: [
                for (var i = 0; i < eq.presets.length; i++)
                  ChoiceChip(
                      label: Text(eq.presets[i]),
                      selected: eq.preset == i,
                      onSelected: eq.enabled ? (_) => eq.usePreset(i) : null),
              ]),
              SizedBox(
                height: 240,
                child: Row(children: [
                  for (var i = 0; i < eq.levels.length; i++)
                    Expanded(
                      child: Column(children: [
                        Text('${(eq.levels[i] / 100).round()} dB'),
                        Expanded(
                          child: RotatedBox(
                            quarterTurns: 3,
                            child: Slider(
                              min: eq.min.toDouble(),
                              max: eq.max.toDouble(),
                              value: eq.levels[i].clamp(eq.min, eq.max).toDouble(),
                              onChanged: eq.enabled ? (v) => eq.setLevel(i, v.round()) : null,
                            ),
                          ),
                        ),
                        Text('${eq.frequencies[i]} Hz', style: const TextStyle(fontSize: 11)),
                      ]),
                    ),
                ]),
              ),
              TextButton(onPressed: eq.enabled ? eq.flat : null, child: const Text('Reset to flat')),
            ]);
          },
        ),
      ),
    );
