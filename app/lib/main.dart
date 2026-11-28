import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/webrtc_provider.dart';
import 'screens/room_screen.dart';

void main() {
  runApp(const PalaCamApp());
}

class PalaCamApp extends StatelessWidget {
  const PalaCamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => WebRTCProvider(),
      child: MaterialApp(
        title: 'PalaCAM',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          primaryColor: Colors.blueAccent,
          scaffoldBackgroundColor: Colors.black,
        ),
        home: const RoomScreen(),
      ),
    );
  }
}
