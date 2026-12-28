import 'package:flutter/widgets.dart';
import 'package:nstater/nstater.dart';

import 'demo_widgets.dart';

class DerivedStateScreen extends StatelessWidget {
  const DerivedStateScreen({super.key});

  @override
  Widget build(BuildContext context) => NState<_OrderController>(
    create: _OrderController.new,
    builder:
        (controller) => DemoPage(
          title: 'State and rebuilds',
          back: () => N.navigation.back<void>(),
          children: [
            NField(
              data: controller.quantity,
              builder: (value) => Text('Items: $value'),
            ),
            NField(
              data: controller.unitPrice,
              builder: (value) => Text('Unit price: $value credits'),
            ),
            NField(
              data: controller.total,
              builder: (value) => Text('Total: $value credits'),
            ),
            DemoButton('Add an item', controller.addItem),
            DemoButton('Increase unit price', controller.increasePrice),
          ],
        ),
  );
}

class _OrderController extends NController<_OrderController> {
  final quantity = NVar(1);
  final unitPrice = NVar(5);
  late final total = NVarCombiner<int>([
    quantity,
    unitPrice,
  ], () => quantity.value * unitPrice.value);

  void addItem() => quantity.value++;

  void increasePrice() => unitPrice.value++;

  @override
  void dispose() {
    total.dispose();
    quantity.dispose();
    unitPrice.dispose();
    super.dispose();
  }
}
