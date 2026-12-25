import 'package:flutter/material.dart';

/// Dar ekranda tek, geniş ekranda iki sütun gösteren liste.
class ResponsiveList extends StatelessWidget {
  const ResponsiveList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.header,
  });

  static const double wideBreakpoint = 700;
  static const double _gap = 12;

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= wideBreakpoint ? 2 : 1;
        final rows = (itemCount / columns).ceil();
        final offset = header == null ? 0 : 1;

        return ListView.separated(
          // Alttaki boşluk, son satırın + butonunun altında kalmasını önler.
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: rows + offset,
          separatorBuilder: (_, _) => const SizedBox(height: _gap),
          itemBuilder: (context, index) {
            if (index < offset) return header;
            final first = (index - offset) * columns;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = first; i < first + columns; i++) ...[
                  if (i > first) const SizedBox(width: _gap),
                  Expanded(
                    child: i < itemCount
                        ? itemBuilder(context, i)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

/// Form ekranlarının gövdesi: kaydırılabilir ve geniş ekranda ortalanmış.
class FormBody extends StatelessWidget {
  const FormBody({
    super.key,
    required this.children,
    this.alignment = Alignment.topCenter,
  });

  final List<Widget> children;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: alignment,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
