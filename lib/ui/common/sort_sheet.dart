import 'package:flutter/material.dart';
import '../../data/library_repository.dart';
import '../../data/models.dart';

class SortOrder {
  const SortOrder([this.by = TrackSort.title, this.ascending = true]);
  final TrackSort by;
  final bool ascending;
}

const _labels = ['Title', 'Artist', 'Album', 'Date added', 'Duration'];

Future<SortOrder?> showSortSheet(BuildContext context, SortOrder now) => showModalBottomSheet<SortOrder>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final s in TrackSort.values)
            ListTile(
              title: Text(_labels[s.index]),
              selected: s == now.by,
              onTap: () => Navigator.pop(context, SortOrder(s, now.ascending)),
            ),
          const Divider(),
          for (final up in [true, false])
            ListTile(
              title: Text(up ? 'A-Z / ascending' : 'Z-A / descending'),
              selected: up == now.ascending,
              onTap: () => Navigator.pop(context, SortOrder(now.by, up)),
            ),
        ]),
      ),
    );

List<T> orderGroups<T>(List<T> items, SortOrder order, String Function(T) name, List<Track> Function(T) tracks) {
  int added(T x) => tracks(x).fold(0, (m, t) => t.dateAdded > m ? t.dateAdded : m);
  int length(T x) => tracks(x).fold(0, (m, t) => m + t.duration.inMilliseconds);
  final out = items.toList()
    ..sort((a, b) => switch (order.by) {
          TrackSort.artist => tracks(a).first.artistKey.compareTo(tracks(b).first.artistKey),
          TrackSort.dateAdded => added(a).compareTo(added(b)),
          TrackSort.duration => length(a).compareTo(length(b)),
          _ => name(a).toLowerCase().compareTo(name(b).toLowerCase()),
        });
  return order.ascending ? out : out.reversed.toList();
}
