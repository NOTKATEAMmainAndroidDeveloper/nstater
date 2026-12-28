import 'package:flutter/widgets.dart';
import 'package:nstater/nstater.dart';

import 'demo_widgets.dart';

class LifecycleScreen extends StatelessWidget {
  const LifecycleScreen({super.key});

  @override
  Widget build(BuildContext context) => NState<_AnimationDemoController>(
    create: _AnimationDemoController.new,
    builder:
        (controller) => DemoPage(
          title: 'Controllers and lifecycle',
          back: () => N.navigation.back<void>(),
          children: [
            const Text(
              'The controller creates the animation in onInit and starts it in onReady.',
            ),
            Center(
              child: RotationTransition(
                turns: controller.animation,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFF5941A9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const SizedBox.square(dimension: 48),
                ),
              ),
            ),
            DemoButton('Replay animation', controller.play),
          ],
        ),
  );
}

class _AnimationDemoController extends NController<_AnimationDemoController>
    with NSingleTickerProviderMixin<_AnimationDemoController> {
  late final AnimationController animation;

  @override
  void onInit() {
    super.onInit();
    animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
  }

  @override
  void onReady() {
    super.onReady();
    play();
  }

  void play() => animation.forward(from: 0);

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }
}
