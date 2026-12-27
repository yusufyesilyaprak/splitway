import 'package:flutter/material.dart';

import 'landmarks.dart';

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
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= wideBreakpoint ? 2 : 1;
        final rows = (itemCount / columns).ceil();
        final offset = header == null ? 0 : 1;

        return ListView.separated(
          // Alttaki boşluk, son satırın + butonunun altında kalmasını önler.
          padding: EdgeInsets.fromLTRB(16, 16, 16, 96 + bottomInset),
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
  const FormBody({super.key, required this.children, this.banner});

  final List<Widget> children;

  /// Formun üstünde, kenardan kenara duran ve onunla kayan görsel.
  final Widget? banner;

  @override
  Widget build(BuildContext context) {
    return LandmarkBackground(
      child: SingleChildScrollView(
        child: Column(
          children: [
            ?banner,
            SafeArea(
              top: false,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 520),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: children,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
