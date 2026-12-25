import 'package:material_ui/material_ui.dart';

class CargoScreen extends StatelessWidget {
  const CargoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ачаа')),
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_shipping_outlined, size: 64),
            SizedBox(height: 12),
            Text('Ачаа хоосон байна'),
          ],
        ),
      ),
    );
  }
}
