import 'package:flutter/material.dart';
import 'package:myshimizu/core/theme.dart';

class PageFrame extends StatelessWidget {
  final Widget child;

  const PageFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final screen = screenOf(mq.size.width);
    
    if (screen == Screen.mobile) {
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          13, 21 + mq.padding.top, 13, 16 + 86 + mq.viewPadding.bottom),
        child: child,
      );
    }

    final h = clamPx(24, mq.size.width * .033, 54);

    return SingleChildScrollView(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1540),
          child: Padding(
            padding: EdgeInsetsGeometry.fromLTRB(h, 31, h, 23),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                child,
                const SizedBox(height: 27),
                const _Footer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final s = manrope(7, w: FontWeight.w700, color: const Color(0xFF879592), em: .11);

    return Container(
      padding: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: rgba(32, 66, 65, .1))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('MYSHIMIZU CONTROL SYSTEM', style: s),
          Text('Last sync 08:42:16   GMT+7', style: s),
        ],
      ),
    );
  }
}