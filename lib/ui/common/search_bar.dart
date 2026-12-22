import 'package:flutter/material.dart';

class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.initial, required this.onChanged});
  final String initial;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextFormField(
        initialValue: initial,
        autofocus: true,
        onChanged: onChanged,
        decoration: const InputDecoration(hintText: 'Search', border: InputBorder.none),
      );
}
