import 'package:material_ui/material_ui.dart';

import 'screens/order_list_screen.dart';

void main() {
  runApp(const PokoApp());
}

class PokoApp extends StatelessWidget {
  const PokoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Poko',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const OrderListScreen(),
    );
  }
}
