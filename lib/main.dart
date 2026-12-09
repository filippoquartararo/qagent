import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'controller_page.dart';
import 'mobile/aree_esterne_page.dart';
import 'web/web_login_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://xuykbpjsvlcidqfoymuy.supabase.co',
    anonKey: 'sb_publishable_yqVtxGL0Fdmxq48bEOeDzQ_OJoKVFmD',
  );
  runApp(const QAgentApp());
}

class QAgentApp extends StatelessWidget {
  const QAgentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QAgent Operativo',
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
  State<LoginUnicoPage> createState() => LoginUnicoPageState();
}

class LoginUnicoPageState extends State<LoginUnicoPage> {
  final userCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  bool accessoInCorso = false;

  Future<void> accedi() async {
    final u = userCtrl.text.trim().toLowerCase();
    final p = passCtrl.text.trim();
    if (u.isEmpty || p.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Inserisci Cognome (User) e Password'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => accessoInCorso = true);
    try {
      final res = await Supabase.instance.client
          .from('utenti_autorizzazioni')
          .select()
          .ilike('username', u)
          .eq('password', p)
          .eq('attivo', true)
          .maybeSingle();

      if (!mounted) return;
      if (res == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Credenziali non valide o utente disabilitato'),
              backgroundColor: Colors.red),
        );
        return;
      }

      final ruolo = '${res['ruolo_app'] ?? 'nessuno'}'.trim().toLowerCase();
      final nomeOperatore = '${res['nome_completo'] ?? u}'.trim();

      if (ruolo == 'controller') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => DashboardControllerPage(nomeController: nomeOperatore)),
        );
            } else if (ruolo == 'cliente') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
             builder: (_) => AreaClientePage(codiceCliente: u, nomeLocale: nomeOperatore)),
        );
      } else {

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Ruolo non abilitato per l\'App Mobile'),
              backgroundColor: Colors.orange),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore di accesso: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => accessoInCorso = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.of({
                const Icon(Icons.verified_user, size: 64, color: Colors.indigo),
                const SizedBox(height: 12),
                const Text('QAgent Operativo',
                    style: TextStyle(
                        fontSize: 26, fontWeight: FontWeight.bold, color: Colors.indigo)),
                const Text('Accesso Personale Autorizzato',
                    style: TextStyle(color: Colors.grey, fontSize: 14)),
                const SizedBox(height: 28),
                TextField(
                  controller: userCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Cognome (Username)',
                    prefixIcon: Icon(Icons.person),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  onSubmitted: (_) => accedi(),
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(Icons.lock),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: accessoInCorso
                      ? const Center(child: CircularProgressIndicator())
                      : FilledButton.icon(
                          onPressed: accedi,
                          style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                          icon: const Icon(Icons.login),
                          label: const Text('ACCEDI A QAGENT', style: TextStyle(fontSize: 16)),
                        ),
                ),
              }),
            ),
          ),
        ),
      ),
    );
  }
}
