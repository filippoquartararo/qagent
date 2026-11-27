import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ModuloAwpPage extends StatefulWidget {
  const ModuloAwpPage({super.key});

  @override
  State<ModuloAwpPage> createState() => ModuloAwpPageState();
}

class ModuloAwpPageState extends State<ModuloAwpPage> {
  final codCtrl = TextEditingController();
  final matrCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  final Map<String, String> check = {
    'Nulla osta originale esposto': 'Sì',
    'Sigilli ADM integri': 'Sì',
    'Collegamento rete telematica OK': 'Sì',
    'Etichetta % vincita presente': 'Sì',
    'Funzionamento gettoniera/lettore': 'Sì',
  };
  bool salvataggio = false;

  Future<void> salva() async {
    setState(() => salvataggio = true);
    try {
      await Supabase.instance.client.from('controllo_awp').insert({
        'codice_cliente': codCtrl.text.trim().toUpperCase(),
        'matricola_awp': matrCtrl.text.trim().toUpperCase(),
        'nulla_osta_esposto': check['Nulla osta originale esposto'],
        'sigilli_integri': check['Sigilli ADM integri'],
        'collegamento_rete': check['Collegamento rete telematica OK'],
        'etichetta_vincita': check['Etichetta % vincita presente'],
        'funzionamento_ok': check['Funzionamento gettoniera/lettore'],
        'note': noteCtrl.text.trim(),
      });
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Controllo AWP salvato su Supabase!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => salvataggio = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Controllo AWP')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: List.of({
          TextField(controller: codCtrl, decoration: const InputDecoration(labelText: 'Codice Cliente', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: matrCtrl, decoration: const InputDecoration(labelText: 'Matricola AWP (es. AWP-88412)', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          ...check.keys.map((k) => SwitchListTile(
                title: Text(k),
                value: check[k] == 'Sì',
                onChanged: (v) => setState(() => check[k] = v ? 'Sì' : 'No'),
              )),
          TextField(controller: noteCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Note', border: OutlineInputBorder())),
          const SizedBox(height: 16),
          salvataggio
              ? const Center(child: CircularProgressIndicator())
              : FilledButton.icon(onPressed: salva, icon: const Icon(Icons.save), label: const Text('SALVA CONTROLLO AWP')),
        }),
      ),
    );
  }
}
