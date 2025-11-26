// import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kasirfood/pages/home_page.dart';
// import 'package:path_provider/path_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // final dir = await getApplicationDocumentsDirectory();
  // print(dir);
  // final dbFile = File('${dir.path}/izikasir.db');
  // if (await dbFile.exists()) {
  //   await dbFile.delete();
  //   print("DATABASE DELETED");
  // }

  runApp(const ProviderScope(child: KasirFood()));
}

class KasirFood extends StatelessWidget {
  const KasirFood({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kasir Food',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
      home: const HomePage(),
    );
  }
}
