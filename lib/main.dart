import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'controller_page.dart';
import 'mobile/aree_esterne_page.dart';
import 'mobile/notifiche_km_service.dart';
import 'web/web_portal_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://xuykbpjsvlcidqfoymuy.supabase.co',
    anonKey: 'sb_publishable_yqVtxGL0Fdmxq48bEOeDzQ_OJoKVFmD',
  );
  NotificheKmService.programmaPromemoriaGiornoUno();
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
      home: const LoginUnicoPage(),
    );
  }
}

class LoginUnicoPage extends StatefulWidget {
  const LoginUnicoPage({super.key});

  @override
  State<LoginUnicoPage> createState() => LoginUnicoPageState();
}

class LoginUnicoPageState extends State<LoginUnicoPage> {
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  bool accessoInCorso = false;
  bool nascondiPass = true;

  @override
  void dispose() {
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  Future<void> accedi() async {
    final input = emailCtrl.text.trim().toLowerCase();
    final p = passCtrl.text.trim();
    if (input.isEmpty || p.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Inserisci Email Aziendale e Password'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => accessoInCorso = true);
    try {
      final db = Supabase.instance.client;

      if (input.contains('@')) {
        await db.auth.signInWithPassword(email: input, password: p);

        final profilo = await db
            .from('utenti_autorizzazioni')
            .select()
            .ilike('email', input)
            .maybeSingle();

        if (!mounted) return;
        if (profilo == null) {
          await db.auth.signOut();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profilo utente non trovato'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        final bool puoApp = profilo['accesso_app'] == true;
        final bool puoWeb =
            profilo['accesso_web'] == true || profilo['is_super_admin'] == true;

        if (!puoApp && !puoWeb) {
          await db.auth.signOut();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Utente non abilitato all\'accesso'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        final bool schermoTelefono = MediaQuery.of(context).size.width < 700;
        final bool apriAppMobile = (puoApp && !puoWeb) || (puoApp && schermoTelefono);
        final nomeOperatore = '${profilo['nome_completo'] ?? input}'.trim();

        if (apriAppMobile) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (BuildContext ctx) => DashboardControllerPage(
                nomeController: nomeOperatore,
                profiloUtente: profilo,
              ),
            ),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (BuildContext ctx) => WebPortalPage(
                nomeUtente: nomeOperatore,
                profiloUtente: profilo,
              ),
            ),
          );
        }
        return;
      }

      final resLegacy = await db
          .from('utenti_autorizzazioni')
          .select()
          .ilike('username', input)
          .eq('password', p)
          .eq('attivo', true)
          .maybeSingle();

      if (!mounted) return;
      if (resLegacy != null &&
          '${resLegacy['ruolo_app'] ?? ''}'.trim().toLowerCase() == 'cliente') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (BuildContext ctx) => AreaClientePage(
              codiceCliente: input,
              nomeLocale: '${resLegacy['nome_completo'] ?? input}'.trim(),
            ),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Credenziali non valide. Usa la tua Email Aziendale.'),
          backgroundColor: Colors.red,
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Accesso negato: ${e.message}'),
          backgroundColor: Colors.red,
        ),
      );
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
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.verified_user, size: 64, color: Colors.indigo),
                  const SizedBox(height: 12),
                  const Text(
                    'QAgent Operativo',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo,
                    ),
                  ),
                  const Text(
                    'Accesso Unico Personale Autorizzato',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Email Aziendale',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: passCtrl,
                    obscureText: nascondiPass,
                    onSubmitted: (_) => accedi(),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(nascondiPass ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => nascondiPass = !nascondiPass),
                      ),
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
