import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'web_portal_page.dart';

class WebLoginPage extends StatefulWidget {
  const WebLoginPage({super.key});

  @override
  State<WebLoginPage> createState() => WebLoginPageState();
}

class WebLoginPageState extends State<WebLoginPage> {
  final emailCtrl = TextEditingController(text: 'f.quartararo@retegiocoitalia.it');
  final passCtrl = TextEditingController();
  bool loading = false;

  Future<void> accediWeb() async {
    setState(() => loading = true);
    try {
      final authRes = await Supabase.instance.client.auth.signInWithPassword(
        email: emailCtrl.text.trim(),
        password: passCtrl.text.trim(),
      );
      final email = authRes.user?.email ?? '';
      final profilo = await Supabase.instance.client
          .from('utenti_autorizzazioni')
          .select()
          .eq('email', email)
          .single();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => WebPortalPage(profiloUtente: profilo)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Credenziali non valide: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: List.of({
          Expanded(
            flex: 5,
            child: Container(
              color: Colors.indigo.shade900,
              padding: const EdgeInsets.all(48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.of({
                  Container(
                    width: 84,
                    height: 84,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text('Q',
                        style: TextStyle(
                            fontSize: 50, fontWeight: FontWeight.w900, color: Colors.indigo.shade900)),
                  ),
                  const SizedBox(height: 24),
                  const Text('QAgent • Portale Direzionale',
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 12),
                  const Text(
                    'Analisi controlli ispettivi, gestione parco automezzi, verifiche fondo cassa e tracciabilità ricambi.',
                    style: TextStyle(fontSize: 16, color: Colors.white70, height: 1.5),
                  ),
                }),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: List.of({
                      const Text('Accesso Ufficio',
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      const Text('Inserisci le tue credenziali aziendali autorizzate',
                          style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 28),
                      TextField(
                        controller: emailCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Email Aziendale',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.email_outlined)),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: passCtrl,
                        obscureText: true,
                        onSubmitted: (_) => accediWeb(),
                        decoration: const InputDecoration(
                            labelText: 'Password',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.lock_outline)),
                      ),
                      const SizedBox(height: 24),
                      loading
                          ? const Center(child: CircularProgressIndicator())
                          : FilledButton(
                              onPressed: accediWeb,
                              style: FilledButton.styleFrom(padding: const EdgeInsets.all(18)),
                              child: const Text('ENTRA NEL PORTALE', style: TextStyle(fontSize: 15)),
                            ),
                    }),
                  ),
                ),
              ),
            ),
          ),
        }),
      ),
    );
  }
}
