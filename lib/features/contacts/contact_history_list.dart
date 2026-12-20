import 'package:flutter/material.dart';

class ContactHistoryList extends StatefulWidget {
  const ContactHistoryList({super.key, required this.entries});

  final List<Widget> entries;

  @override
  State<ContactHistoryList> createState() => _ContactHistoryListState();
}

class _ContactHistoryListState extends State<ContactHistoryList> {
  final _previewKey = GlobalKey();
  final _scrollController = ScrollController();
  double? _height;
  static const _gap = 20.0;

  Widget _preview(List<Widget> entries, {Key? key}) => Column(
    key: key,
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < entries.length && i < 5; i++) ...[
        if (i > 0) const SizedBox(height: _gap),
        entries[i],
      ],
    ],
  );

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries.take(50).toList();
    if (entries.length <= 5) return _preview(entries);

    return LayoutBuilder(builder: (context, constraints) {
      // Measure the actual five rows, including wrapped text and text scaling.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final height = _previewKey.currentContext?.size?.height;
        if (height != null && (_height == null || (_height! - height).abs() > 0.1)) {
          setState(() => _height = height);
        }
      });
      return Stack(children: [
        Offstage(
          child: SizedBox(
            width: constraints.maxWidth,
            child: _preview(entries, key: _previewKey),
          ),
        ),
        if (_height == null)
          _preview(entries)
        else
          SizedBox(
            height: _height,
            child: NotificationListener<ScrollNotification>(
              onNotification: (_) => true,
              child: Scrollbar(
                controller: _scrollController,
                thumbVisibility: true,
                thickness: 3,
                child: ListView.separated(
                  controller: _scrollController,
                  primary: false,
                  padding: EdgeInsets.zero,
                  physics: const ClampingScrollPhysics(),
                  itemCount: entries.length,
                  itemBuilder: (_, index) => entries[index],
                  separatorBuilder: (_, _) => const SizedBox(height: _gap),
                ),
              ),
            ),
          ),
      ]);
    });
  }
}
