import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'web_portal_page.dart';

class WebLoginPage extends StatefulWidget {
  const WebLoginPage({super.key});

  @override
  State<WebLoginPage> createState() => WebLoginPageState();
}

class WebLoginPageState extends State<WebLoginPage> {
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  bool loading = false;

  @override
  void initState() {
    super.initState();
    verificaSessioneAttiva();
  }

  Future<void> verificaSessioneAttiva() async {
    final session = Supabase.instance.client.auth.currentSession;
    final email = session?.user.email;
    if (email == null || email.isEmpty) return;

    setState(() => loading = true);
    try {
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
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> accedi() async {
    final email = emailCtrl.text.trim().toLowerCase();
    final pass = passCtrl.text.trim();
    if (email.isEmpty || pass.isEmpty) return;

    setState(() => loading = true);
    try {
      await Supabase.instance.client.auth.signInWithPassword(email: email, password: pass);
      final profilo = await Supabase.instance.client
          .from('utenti_autorizzazioni')
          .select()
          .eq('email', email)
          .maybeSingle();

      if (profilo == null || profilo['attivo'] != true) {
        await Supabase.instance.client.auth.signOut();
        throw Exception('Utente non autorizzato o disabilitato.');
      }

      if (!mounted) return;
      TextInput.finishAutofillContext(shouldSave: true);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => WebPortalPage(profiloUtente: profilo)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Accesso negato: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (MediaQuery.of(context).size.width > 800)
            Expanded(
              flex: 6,
              child: Container(
                color: const Color(0xFF075E54),
                padding: const EdgeInsets.all(48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Image.asset('assets/icona_qagent.png', width: 96, height: 96),
                        ),
                        const SizedBox(width: 24),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'QAgent',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 42,
                                fontWeight: FontWeight.bold,
                                height: 1.1,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Portale R.G.I.',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 22,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Spacer(),
                    const Text(
                      'Creato da Filippo Quartararo',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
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
                  child: AutofillGroup(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Accesso Ufficio',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        const Text('Inserisci le tue credenziali aziendali autorizzate',
                            style: TextStyle(color: Colors.grey)),
                        const SizedBox(height: 24),
                        TextField(
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.username, AutofillHints.email],
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Email Aziendale',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: passCtrl,
                          obscureText: true,
                          autofillHints: const [AutofillHints.password],
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => accedi(),
                          decoration: const InputDecoration(
                            labelText: 'Password',
                            prefixIcon: Icon(Icons.lock_outline),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 24),
                        loading
                            ? const Center(child: CircularProgressIndicator())
                            : FilledButton(
                                onPressed: accedi,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF128C7E),
                                  padding: const EdgeInsets.all(16),
                                ),
                                child: const Text('ENTRA NEL PORTALE'),
                              ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
