import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ModuloAwpPage extends StatefulWidget {
  final Map<String, dynamic>? locale;
  const ModuloAwpPage({super.key, this.locale});

  @override
  State<ModuloAwpPage> createState() => ModuloAwpPageState();
}

class ModuloAwpPageState extends State<ModuloAwpPage> {
  final cercaLocaleCtrl = TextEditingController();
  final codCtrl = TextEditingController();
  final matCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  String nullaOsta = 'SI', sigilli = 'SI', rete = 'SI', etichetta = 'SI', funz = 'SI';
  bool salvataggio = false;
  bool caricamentoApp = false;
  String? pklAttivo;
  List<Map<String, dynamic>> localiTrovati = List.empty();
  List<Map<String, dynamic>> apparecchiLocale = List.empty();
  String? pkaSelezionato;

  @override
  void initState() {
    super.initState();
    if (widget.locale != null) {
      impostaLocale(widget.locale!);
    }
  }

  void impostaLocale(Map<String, dynamic> loc) {
   final pklPulito = '${loc['id_locale'] ?? ''}'.trim();
    codCtrl.text = '${loc['id_locale'] ?? ''}';
    cercaLocaleCtrl.text = '${loc['id_locale']} - ${loc['nome']}';
    setState(() {
      pklAttivo = pklPulito;
      localiTrovati = List.empty();
      pkaSelezionato = null;
      matCtrl.clear();
    });
    caricaApparecchiDelLocale(pklPulito);
  }

  Future<void> cercaLocale(String testo) async {
    final q = testo.trim();
    if (q.length < 2) {
      setState(() => localiTrovati = List.empty());
      return;
    }
    final res = await Supabase.instance.client
        .from('anagrafica_locali')
        .select()
        .or('nome.ilike.%$q%,id_locale.ilike.%$q%,localita.ilike.%$q%')
        .limit(10);
    if (!mounted) return;
    setState(() => localiTrovati = List<Map<String, dynamic>>.from(res));
  }

    Future<void> caricaApparecchiDelLocale(String pkl) async {
    final pklCifre = pkl.replaceAll(RegExp(r'[^0-9]'), '');
    if (pklCifre.isEmpty) return;
    setState(() => caricamentoApp = true);
    final res = await Supabase.instance.client
        .from('anagrafica_apparecchi')
        .select()
        .eq('fk_locale', pklCifre);
    if (!mounted) return;
    setState(() {
      apparecchiLocale = List<Map<String, dynamic>>.from(res);
      caricamentoApp = false;
    });
  }


  Widget chipSiNo(String titolo, String val, Function(String) onSet) {
    final opzioni = List.of({'SI', 'NO', 'N/A'});
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.of({
            Text(
              titolo,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              children: opzioni
                  .map((o) => ChoiceChip(
                      label: Text(o), selected: val == o, onSelected: (_) => onSet(o)))
                  .toList(),
            ),
          }),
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
        const SnackBar(
            content: Text('Controllo AWP salvato su Supabase!'), backgroundColor: Colors.green),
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
              controller: cercaLocaleCtrl,
              onChanged: cercaLocale,
              decoration: const InputDecoration(
                labelText: 'Cerca / Seleziona Locale (Nome, Codice o Città)',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            if (localiTrovati.isNotEmpty)
              Card(
                child: Column(
                  children: localiTrovati
                      .map((c) => ListTile(
                            title: Text('${c['id_locale']} - ${c['nome']}',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('${c['localita']} (${c['provincia']})'),
                            onTap: () => impostaLocale(c),
                          ))
                      .toList(),
                ),
              ),
            const SizedBox(height: 10),
            TextField(
                controller: codCtrl,
                decoration:
                    const InputDecoration(labelText: 'Codice Cliente', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            if (caricamentoApp)
              const Padding(
                  padding: EdgeInsets.all(8), child: Center(child: CircularProgressIndicator())),
            if (pklAttivo != null && !caricamentoApp && apparecchiLocale.isEmpty)
              Card(
                color: Colors.amber.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    'Nessun apparecchio trovato per questo locale (PKL: $pklAttivo). Inserisci la matricola manualmente sotto.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            if (apparecchiLocale.isNotEmpty) ...List.of({
              DropdownButtonFormField<String>(
                value: pkaSelezionato,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Seleziona Apparecchio del Locale (${apparecchiLocale.length})',
                  border: const OutlineInputBorder(),
                ),
                items: apparecchiLocale.map((a) {
                  final idApp = '${a['identificativo'] ?? ''}'.trim().isNotEmpty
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
