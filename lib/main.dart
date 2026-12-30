import 'app_version.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'controller_page.dart';
import 'mobile/aree_esterne_page.dart';
import 'mobile/notifiche_km_service.dart';
import 'web/web_portal_page.dart';
import 'package:shared_preferences/shared_preferences.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const projectRef = 'xuykbpjsvlcidqfoymuy';
  await Supabase.initialize(
    url: 'https://$projectRef.supabase.co',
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
  bool verificaSessione = true;
  bool nascondiPass = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ripristinaSessioneAttiva();
    });
  }

  @override
  void dispose() {
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  Future<bool> apriProfiloDaEmail(String email) async {
    final db = Supabase.instance.client;
    final profilo = await db
        .from('utenti_autorizzazioni')
        .select()
        .ilike('email', email)
        .maybeSingle();

    if (!mounted) return false;
    if (profilo == null) {
      await db.auth.signOut();
      return false;
    }

    final bool puoApp = profilo['accesso_app'] == true;
    final bool puoWeb =
        profilo['accesso_web'] == true || profilo['is_super_admin'] == true;

    if (!puoApp && !puoWeb) {
      await db.auth.signOut();
      return false;
    }

    final bool schermoTelefono = MediaQuery.of(context).size.width < 700;
    final bool apriAppMobile = (puoApp && !puoWeb) || (puoApp && schermoTelefono);
    final nomeOperatore = '${profilo['nome_completo'] ?? email}'.trim();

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
            profiloUtente: profilo,
          ),
        ),
      );
    }
    return true;
  }

  Future<void> ripristinaSessioneAttiva() async {
    try {
      final sessione = Supabase.instance.client.auth.currentSession;
      final emailSessione = (sessione?.user.email ?? '').trim().toLowerCase();
      if (emailSessione.isNotEmpty) {
        emailCtrl.text = emailSessione;
        final aperto = await apriProfiloDaEmail(emailSessione);
        if (aperto) return;
      }
    } catch (_) {
      // Se la sessione salvata non è più valida, resta sulla schermata di accesso.
    }
    if (mounted) {
      setState(() => verificaSessione = false);
          if (emailCtrl.text.trim().isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      final salvata = prefs.getString('ultimo_utente_qagent') ?? '';
      if (salvata.isNotEmpty) emailCtrl.text = salvata;
    }

    }
  }

  Future<void> accedi() async {
    final input = emailCtrl.text.trim().toLowerCase();
    final p = passCtrl.text.trim();
    if (input.isEmpty || p.isEmpty) {
         final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ultimo_utente_qagent', input); 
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
        TextInput.finishAutofillContext(shouldSave: true);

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
        TextInput.finishAutofillContext(shouldSave: true);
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

  Widget buildCampiAccesso({required String testoBottone, required Color coloreBottone}) {
    return AutofillGroup(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          const SizedBox(height: 14),
          TextField(
            controller: passCtrl,
            obscureText: nascondiPass,
            autofillHints: const [AutofillHints.password],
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
          accessoInCorso
              ? const Center(child: CircularProgressIndicator())
              : FilledButton(
                  onPressed: accedi,
                  style: FilledButton.styleFrom(
                    backgroundColor: coloreBottone,
                    padding: const EdgeInsets.all(16),
                  ),
                  child: Text(testoBottone, style: const TextStyle(fontSize: 15)),
                ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              kAppVersion,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (verificaSessione) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
SizedBox(height: 12),
Text(
kAppVersion,
style: TextStyle(fontSize: 12, color: Colors.grey),
),
],
),
),
);
}
final bool schermoLargo = MediaQuery.of(context).size.width >= 700;
if (schermoLargo) {
return Scaffold(
body: Row(
children: [
Expanded(
child: Container(
color: const Color(0xFF005C4B),
padding: const EdgeInsets.all(40),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Spacer(),
Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Container(
width: 72,
height: 72,
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(18),
),
child: const Center(
child: Text(
'Q',
style: TextStyle(
fontSize: 42,
fontWeight: FontWeight.bold,
color: Color(0xFF00A884),
),
),
),
),
const SizedBox(width: 18),
const Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'QAgent',
style: TextStyle(
fontSize: 34,
fontWeight: FontWeight.bold,
color: Colors.white,
),
),
Text(
'Portale R.G.I.',
style: TextStyle(fontSize: 16, color: Colors.white70),
),
],
),
],
),
const Spacer(),
const Text(
'Creato da Filippo Quartararo',
style: TextStyle(color: Colors.white70, fontSize: 12),
),
],
),
),
),
Expanded(
child: Center(
child: ConstrainedBox(
constraints: const BoxConstraints(maxWidth: 360),
child: Padding(
padding: const EdgeInsets.all(24),
child: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Accesso Ufficio',
style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
),
const SizedBox(height: 6),
const Text(
'Inserisci le tue credenziali aziendali autorizzate',
style: TextStyle(color: Colors.grey, fontSize: 14),
),
const SizedBox(height: 24),
buildCampiAccesso(
testoBottone: 'ENTRA NEL PORTALE',
coloreBottone: const Color(0xFF00796B),
),
],
),
),
),
),
),
],
),
);
}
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
buildCampiAccesso(
testoBottone: 'ACCEDI A QAGENT',
coloreBottone: Colors.indigo,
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