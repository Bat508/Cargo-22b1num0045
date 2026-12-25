import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Нүүр')),
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.home_outlined, size: 64),
            SizedBox(height: 12),
            Text('Нүүр хуудас'),
            Text("Одоогоор ачаагүй байна"),
          ],
        ),
      ),
    );
  }
}