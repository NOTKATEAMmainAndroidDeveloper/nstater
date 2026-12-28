import 'package:flutter/widgets.dart';

class DemoPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final VoidCallback? back;

  const DemoPage({
    required this.title,
    required this.children,
    this.back,
    super.key,
  });

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFF6F4FA),
    child: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (back case final callback?) ...[
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DemoButton('All examples', callback),
                ),
                const SizedBox(height: 18),
              ],
              Text(
                title,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              for (final child in children)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: child,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class DemoButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const DemoButton(this.label, this.onTap, {super.key});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFE7DDF8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF38266F),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}
