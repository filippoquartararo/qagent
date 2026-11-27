import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'controller_page.dart';
import 'mobile/aree_esterne_page.dart';
import 'web/web_login_page.dart';

const String supabaseUrl = 'https://xuykbpjsvlcidqfoymuy.supabase.co';
const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inh1eWticGpzdmxjaWRxZm95bXV5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTQ5OTQyNzEsImV4cCI6MjExMDU3MDI3MX0.t45JijRs_1QCF5qkDSaAJSdW3t8RyqyGM32KTimkeYE';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseUrl.startsWith('http')) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
  runApp(const QagentApp());
}

class QagentApp extends StatelessWidget {
  const QagentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QAgent',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: kIsWeb ? const WebLoginPage() : const LoginUnicoPage(),
    );
  }
}

class LoginUnicoPage extends StatefulWidget {
  const LoginUnicoPage({super.key});

  @override
  State<LoginUnicoPage> createState() => _LoginUnicoPageState();
}

class _LoginUnicoPageState extends State<LoginUnicoPage> {
  final _userCtrl = TextEditingController(text: 'controller1');
  final _passCtrl = TextEditingController(text: '1234');
  String _ruoloTest = 'Controller';

  void _accedi() {
    Widget destinazione;
    if (_ruoloTest == 'Controller') {
      destinazione = DashboardControllerPage(nomeController: _userCtrl.text);
    } else if (_ruoloTest == 'Esattore') {
      destinazione = AreaEsattorePage(nomeEsattore: _userCtrl.text);
    } else {
      destinazione = const AreaClientePage(codiceCliente: 'CLI-101', nomeLocale: 'Bar Centrale');
    }
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => destinazione));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: List.of({
              Center(
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: const BoxDecoration(color: Colors.indigo, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: const Text('Q',
                      style: TextStyle(fontSize: 54, fontWeight: FontWeight.w900, color: Colors.white, height: 1.0)),
                ),
              ),
              const SizedBox(height: 10),
              const Text('Agent',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 3.0, color: Colors.indigo)),
              const SizedBox(height: 28),
              TextField(
                controller: _userCtrl,
                decoration: const InputDecoration(
                    labelText: 'Codice Utente / Email', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'Password', border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock)),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _ruoloTest,
                decoration: const InputDecoration(
                    labelText: 'Area Operativa', border: OutlineInputBorder(), prefixIcon: Icon(Icons.badge)),
                items: List.of({'Controller', 'Esattore', 'Cliente'})
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) => setState(() => _ruoloTest = v!),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _accedi,
                style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                child: const Text('ACCEDI', style: TextStyle(fontSize: 16)),
              ),
            }),
          ),
        ),
      ),
    );
  }
}
