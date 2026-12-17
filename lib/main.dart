import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'screens/shell.dart';
import 'state/stores.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark, statusBarBrightness: Brightness.light));
  final cart = CartState();
  final auth = AuthState();
  final store = StoreState();
  await cart.load(); // local cart is instant; the rest loads in the background
  auth.init();
  store.load();
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: cart),
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: store),
      ChangeNotifierProvider(create: (_) => NavState()),
    ],
    child: const AgrixmartApp(),
  ));
}

class AgrixmartApp extends StatelessWidget {
  const AgrixmartApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Agrixmart',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const Shell(),
      );
}
