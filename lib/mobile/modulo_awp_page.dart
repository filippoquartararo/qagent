import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ModuloAwpPage extends StatefulWidget {
  final Map<String, dynamic>? locale;
  const ModuloAwpPage({super.key, this.locale});

  @override
  State<ModuloAwpPage> createState() => ModuloAwpPageState();
}

class ModuloAwpPageState extends State<ModuloAwpPage> {
  final codCtrl = TextEditingController();
  final matCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  String nullaOsta = 'SI', sigilli = 'SI', rete = 'SI', etichetta = 'SI', funz = 'SI';
  bool salvataggio = false;
  List<Map<String, dynamic>> apparecchiLocale = List.empty();
  String? pkaSelezionato;

  @override
  void initState() {
    super.initState();
    if (widget.locale != null) {
      codCtrl.text = '${widget.locale!['id_locale'] ?? ''}';
      caricaApparecchiDelLocale('${widget.locale!['pkl']}');
    }
  }

  Future<void> caricaApparecchiDelLocale(String pkl) async {
    final res = await Supabase.instance.client
        .from('anagrafica_apparecchi')
        .select()
        .eq('fk_locale', pkl);
    if (!mounted) return;
    setState(() {
      apparecchiLocale = List<Map<String, dynamic>>.from(res);
    });
  }

  Widget chipSiNo(String titolo, String val, Function(String) onSet) {
    final opzioni = List.of({'SI', 'NO', 'N/A'});
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        title: Text(titolo, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        trailing: Wrap(
          spacing: 6,
          children: opzioni
              .map((o) => ChoiceChip(
                  label: Text(o), selected: val == o, onSelected: (_) => onSet(o)))
              .toList(),
        ),
      ),
    );
  }

  Future<void> salva() async {
    setState(() => salvataggio = true);
    try {
      await Supabase.instance.client.from('controllo_awp').insert({
        'codice_cliente': codCtrl.text.trim().toUpperCase(),
        'matricola_awp': matCtrl.text.trim().toUpperCase(),
        'nulla_osta_esposto': nullaOsta,
        'sigilli_integri': sigilli,
        'collegamento_rete': rete,
        'etichetta_vincita': etichetta,
        'funzionamento_ok': funz,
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
        SnackBar(content: Text('Errore AWP: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => salvataggio = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Controllo Apparecchio AWP')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
          children: List.of({
            TextField(
                controller: codCtrl,
                decoration:
                    const InputDecoration(labelText: 'Codice Cliente', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            if (apparecchiLocale.isNotEmpty) ...List.of({
              DropdownButtonFormField<String>(
                value: pkaSelezionato,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Seleziona Apparecchio del Locale (${apparecchiLocale.length})',
                  border: const OutlineInputBorder(),
                ),
                items: apparecchiLocale.map((a) {
                  final idApp = '${a['identificativo'] ?? ''}'.isNotEmpty
                      ? a['identificativo']
                      : a['codice'];
                  return DropdownMenuItem<String>(
                    value: '${a['pka']}',
                    child: Text('${a['categoria']} • $idApp - ${a['nome']}',
                        overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (v) {
                  final sc = apparecchiLocale.firstWhere((e) => '${e['pka']}' == v);
                  setState(() {
                    pkaSelezionato = v;
                    matCtrl.text = '${sc['identificativo'] ?? sc['codice'] ?? ''}';
                  });
                },
              ),
              const SizedBox(height: 10),
            }),
            TextField(
                controller: matCtrl,
                decoration: const InputDecoration(
                    labelText: 'Matricola / Identificativo AWP', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            chipSiNo('Nulla Osta Esercizio Esposto', nullaOsta, (v) => setState(() => nullaOsta = v)),
            chipSiNo('Sigilli Integri / Non Manomessi', sigilli, (v) => setState(() => sigilli = v)),
            chipSiNo('Collegamento Rete Telematica OK', rete, (v) => setState(() => rete = v)),
            chipSiNo('Etichetta Probabilità Vincita', etichetta, (v) => setState(() => etichetta = v)),
            chipSiNo('Funzionamento Hardware / Monitor', funz, (v) => setState(() => funz = v)),
            const SizedBox(height: 10),
            TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Anomalie / Note Tecniche AWP', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            salvataggio
                ? const Center(child: CircularProgressIndicator())
                : FilledButton.icon(
                    onPressed: salva,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                    icon: const Icon(Icons.save),
                    label: const Text('SALVA CONTROLLO AWP'),
                  ),
          }),
        ),
      ),
    );
  }
}
