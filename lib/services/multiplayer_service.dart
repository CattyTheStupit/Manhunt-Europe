import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/map_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Trage hier später deine kostenlosen Keys von supabase.com ein
  await Supabase.initialize(
    url: 'https://supabase.co',
    anonKey: 'DEIN-ANON-PUBLIC-KEY',
  );

  runApp(const ManhuntEuropeApp());
}

class ManhuntEuropeApp extends StatelessWidget {
  const ManhuntEuropeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Manhunt Europe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        primaryColor: Colors.redAccent,
      ),
      home: const LobbyScreen(),
    );
  }
}

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final TextEditingController _roomController = TextEditingController(text: 'EUROPA1');
  final TextEditingController _nameController = TextEditingController(text: 'Spieler 1');

  void _joinGame(bool isHunter) {
    final room = _roomController.text.trim().toUpperCase();
    final name = _nameController.text.trim();
    if (room.isEmpty || name.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MapScreen(
          isHunter: isHunter,
          roomCode: room,
          playerName: name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MANHUNT EUROPE'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.radar, size: 70, color: Colors.redAccent),
            const SizedBox(height: 24),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Dein Spielername',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _roomController,
              decoration: const InputDecoration(
                labelText: 'Lobby-Code (für alle gleichen eingeben)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              icon: const Icon(Icons.directions_run),
              label: const Text('ALS GEJAGTER STARTEN', style: TextStyle(fontSize: 16)),
              onPressed: () => _joinGame(false),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              icon: const Icon(Icons.gps_fixed),
              label: const Text('ALS JÄGER STARTEN', style: TextStyle(fontSize: 16)),
              onPressed: () => _joinGame(true),
            ),
          ],
        ),
      ),
    );
  }
}
