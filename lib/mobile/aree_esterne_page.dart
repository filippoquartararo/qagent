import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../main.dart';

class AreaEsattorePage extends StatelessWidget {
  final String nomeEsattore;
  const AreaEsattorePage({super.key, required this.nomeEsattore});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Giro Esattore: $nomeEsattore'),
        actions: List.of({
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (_) => const LoginUnicoPage())),
          )
        }),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: List.of({
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Text('1°')),
              title: const Text('Bar Centrale (CLI-101)'),
              subtitle: const Text('Via Roma 12 - 3 AWP installate'),
              trailing: IconButton(
                icon: const Icon(Icons.navigation, color: Colors.blue),
                onPressed: () => launchUrl(
                    Uri.parse('https://google.com'),
                    mode: LaunchMode.externalApplication),
              ),
            ),
          ),
        }),
      ),
    );
  }
}

class AreaClientePage extends StatefulWidget {
  final String codiceCliente;
  final String nomeLocale;
  const AreaClientePage({super.key, required this.codiceCliente, required this.nomeLocale});

  @override
  State<AreaClientePage> createState() => _AreaClientePageState();
}

class _AreaClientePageState extends State<AreaClientePage> {
  final List<String> _macchine = List.of({
    'AWP-88412 - Slot Book of Ra',
    'AWP-88415 - Slot Sphinx',
    'Cambiamonete CM-09',
  });

  void _segnalaGuasto(String macchina) {
    final descCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20, left: 20, right: 20, top: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: List.of({
            Text('Segnala Guasto: $macchina',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                  labelText: 'Descrivi il problema riscontrato', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Segnalazione guasto inviata all\'assistenza!'),
                      backgroundColor: Colors.green),
                );
              },
              icon: const Icon(Icons.send),
              label: const Text('INVIA SEGNALAZIONE'),
            ),
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.nomeLocale),
        actions: List.of({
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (_) => const LoginUnicoPage())),
          )
        }),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: List.of({
          const Text('APPARECCHI INSTALLATI NEL TUO LOCALE',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
          const SizedBox(height: 10),
          ..._macchine.map((m) => Card(
                child: ListTile(
                  leading: const Icon(Icons.casino, color: Colors.indigo),
                  title: Text(m, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Stato: Attiva'),
                  trailing: FilledButton.tonal(
                      onPressed: () => _segnalaGuasto(m), child: const Text('Guasto')),
                ),
              )),
        }),
      ),
    );
  }
}
