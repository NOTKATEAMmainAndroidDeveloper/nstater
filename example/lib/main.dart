import 'package:flutter/widgets.dart';
import 'package:nstater/nstater.dart';

void main() {
  runApp(
    WidgetsApp(
      title: 'NStater Example',
      color: const Color(0xFFF6F4FA),
      builder: (_, _) => const MyHomePage(),
    ),
  );
}

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF6F4FA),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: DefaultTextStyle(
              style: const TextStyle(color: Color(0xFF211B2C), fontSize: 16),
              textAlign: TextAlign.center,
              child: NState<ExampleController>(
                create: ExampleController.new,
                builder: (ctl) => Column(
                  children: [
                    const Text('NStater Example', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 24),
                    const Text('Reactive counter'),
                    NField(data: ctl.counter, builder: (value) => Text('$value')),
                    const SizedBox(height: 16),
                    const Text('Counter after controller update'),
                    Text('${ctl.counter.value}'),
                    const SizedBox(height: 24),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        _ExampleButton(label: 'Increment', onTap: ctl.increment),
                        _ExampleButton(label: 'Update', onTap: ctl.updateCtl),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExampleButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _ExampleButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFE7DDF8),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14), child: Text(label)),
      ),
    ),
  );
}

class ExampleController extends NController<ExampleController> {
  final NVar<int> counter = NVar(0);

  void increment() {
    counter.value++;
  }

  void updateCtl() {
    update();
  }

  @override
  void dispose() {
    counter.dispose();
    super.dispose();
  }
}
