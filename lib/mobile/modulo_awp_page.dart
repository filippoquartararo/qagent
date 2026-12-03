import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ModuloAwpPage extends StatefulWidget {
  final String operatore;
  const ModuloAwpPage({super.key, this.operatore = ''});

  @override
  State<ModuloAwpPage> createState() => ModuloAwpPageState();
}

class ModuloAwpPageState extends State<ModuloAwpPage> {
  final cercaLocaleCtrl = TextEditingController();
  final codCtrl = TextEditingController();
  final nomeLocaleCtrl = TextEditingController();
  final filialeCtrl = TextEditingController();
  final esattoreCtrl = TextEditingController();
  final matCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  String caricaCash = 'NON VERIFICATO';
  String schedaAncorata = 'SI';
  String ludopatiaAwp = 'SI';
  String pulsantiIntegri = 'SI';
  String nullaOsta = 'SI';
  String etichettaEsterna = 'SI';
  String sigilliIntegri = 'SI';
  String schedaEsplicativa = 'SI';
  String luciTestatina = 'SI';
  String luciPlancia = 'SI';
  String pulitoEsterno = 'SI';
  String pulitoInterno = 'SI';
  String cambiamoneteAncorato = 'N/A';
  String batteriaContinuita = 'N/A';

  bool salvataggio = false;
  bool caricamentoApp = false;
  List<Map<String, dynamic>> localiTrovati = List.empty();
  List<Map<String, dynamic>> apparecchiLocale = List.empty();
  String? pkaSelezionato;

  void impostaLocale(Map<String, dynamic> loc) {
    final idLoc = '${loc['IdLocale'] ?? ''}'.trim();
    final nomeLoc = '${loc['locale'] ?? ''}'.trim();
    codCtrl.text = idLoc;
    nomeLocaleCtrl.text = nomeLoc;
    filialeCtrl.text = '${loc['Filiale'] ?? ''}'.trim();
    esattoreCtrl.text = '${loc['EsattoreNome'] ?? ''}'.trim();
    cercaLocaleCtrl.text = '$idLoc - $nomeLoc';
    setState(() {
      localiTrovati = List.empty();
      pkaSelezionato = null;
      matCtrl.clear();
    });
    caricaApparecchiDelLocale(idLoc);
  }

  Future<void> cercaLocale(String testo) async {
    final q = testo.trim();
    if (q.length < 2) {
      setState(() => localiTrovati = List.empty());
      return;
    }
    final res = await Supabase.instance.client
        .from('vista_locali_apparecchi')
        .select()
        .or('locale.ilike.%$q%,"IdLocale".ilike.%$q%,"Localita".ilike.%$q%')
        .limit(50);

    final mappaUnici = <String, Map<String, dynamic>>{};
    for (final r in List<Map<String, dynamic>>.from(res)) {
      final key = '${r['IdLocale']}_${r['Filiale']}';
      if (!mappaUnici.containsKey(key)) mappaUnici[key] = r;
    }
    if (!mounted) return;
    setState(() => localiTrovati = mappaUnici.values.take(10).toList());
  }

  Future<void> caricaApparecchiDelLocale(String idLoc) async {
    if (idLoc.isEmpty) return;
    setState(() => caricamentoApp = true);
    final res = await Supabase.instance.client
        .from('vista_locali_apparecchi')
        .select()
        .eq('IdLocale', idLoc);
    if (!mounted) return;
    setState(() {
      apparecchiLocale = List<Map<String, dynamic>>.from(res);
      caricamentoApp = false;
    });
  }

  Widget chipDomanda(String titolo, String val, List<String> opzioni, Function(String) onSet) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.of({
            Text(titolo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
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
    final now = DateTime.now();
    final dataStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
    try {
      await Supabase.instance.client.from('controllo_awp').insert({
        'informazioni_cronologiche': now.toIso8601String(),
        'operatore': widget.operatore,
        'data_controllo': dataStr,
        'matricola_awp': matCtrl.text.trim().toUpperCase(),
        'codice_cliente': codCtrl.text.trim().toUpperCase(),
        'nome_locale': nomeLocaleCtrl.text.trim(),
        'filiale': filialeCtrl.text.trim(),
        'esattore': esattoreCtrl.text.trim(),
        'carica_fisica_cash': caricaCash,
        'scheda_ancorata_mobile': schedaAncorata,
        'ludopatia_presente_awp': ludopatiaAwp,
        'pulsanti_esternamente_integri': pulsantiIntegri,
        'nulla_osta_esposto': nullaOsta,
        'etichetta_esterna_presente': etichettaEsterna,
        'sigilli_integri': sigilliIntegri,
        'scheda_esplicativa_presente': schedaEsplicativa,
        'luci_testatina_funzionanti': luciTestatina,
        'luci_plancia_funzionanti': luciPlancia,
        'apparecchio_esternamente_pulito': pulitoEsterno,
        'apparecchio_internamente_pulito': pulitoInterno,
        'cambiamonete_ancorato': cambiamoneteAncorato,
        'batteria_gruppo_continuita': batteriaContinuita,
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
    final siNoNa = List.of({'SI', 'NO', 'N/A'});
    final cashOpt = List.of({'SI', 'NO', 'NON VERIFICATO'});
    return Scaffold(
      appBar: AppBar(title: const Text('Controllo AWP')),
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
                            title: Text('${c['IdLocale']} - ${c['locale']}',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('${c['Localita']} (${c['Filiale']})'),
                            onTap: () => impostaLocale(c),
                          ))
                      .toList(),
                ),
              ),
            const SizedBox(height: 10),
            if (caricamentoApp)
              const Padding(
                  padding: EdgeInsets.all(8), child: Center(child: CircularProgressIndicator())),
            if (apparecchiLocale.isNotEmpty) ...List.of({
              DropdownButtonFormField<String>(
                value: pkaSelezionato,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Seleziona Apparecchio del Locale (${apparecchiLocale.length})',
                  border: const OutlineInputBorder(),
                ),
                items: apparecchiLocale.map((a) {
                  final idApp = ('${a['Identificativo'] ?? ''}'.trim().isNotEmpty &&
                          '${a['Identificativo']}' != 'NULL')
                      ? '${a['Identificativo']}'
                      : '${a['Codice'] ?? ''}';
                  return DropdownMenuItem<String>(
                    value: '${a['PKA']}',
                    child: Text('${a['Categoria']} • $idApp - ${a['Nome']}',
                        overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (v) {
                  final sc = apparecchiLocale.firstWhere((e) => '${e['PKA']}' == v);
                  final idScelto = ('${sc['Identificativo'] ?? ''}'.trim().isNotEmpty &&
                          '${sc['Identificativo']}' != 'NULL')
                      ? '${sc['Identificativo']}'
                      : '${sc['Codice'] ?? ''}';
                  setState(() {
                    pkaSelezionato = v;
                    matCtrl.text = idScelto;
                  });
                },
              ),
              const SizedBox(height: 10),
            }),
            TextField(
                controller: matCtrl,
                decoration: const InputDecoration(
                    labelText: 'Identificativo o Matricola AWP', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            chipDomanda('Carica Fisica Cash corrispondente al Q.odi', caricaCash, cashOpt,
                (v) => setState(() => caricaCash = v)),
            chipDomanda('Scheda Ancorata su Mobile', schedaAncorata, siNoNa,
                (v) => setState(() => schedaAncorata = v)),
            chipDomanda('Ludopatia Presente su AWP', ludopatiaAwp, siNoNa,
                (v) => setState(() => ludopatiaAwp = v)),
            chipDomanda('Pulsanti Esternamente Integri', pulsantiIntegri, siNoNa,
                (v) => setState(() => pulsantiIntegri = v)),
            chipDomanda('Nulla Osta Esposti', nullaOsta, siNoNa,
                (v) => setState(() => nullaOsta = v)),
            chipDomanda('Etichetta Esterna Presente', etichettaEsterna, siNoNa,
                (v) => setState(() => etichettaEsterna = v)),
            chipDomanda('Sigillo Scheda Presente / Integro', sigilliIntegri, siNoNa,
                (v) => setState(() => sigilliIntegri = v)),
            chipDomanda('Scheda Esplicativa Presente', schedaEsplicativa, siNoNa,
                (v) => setState(() => schedaEsplicativa = v)),
            chipDomanda('Luci Testatina Funzionanti', luciTestatina, siNoNa,
                (v) => setState(() => luciTestatina = v)),
            chipDomanda('Luci Plancia Funzionanti', luciPlancia, siNoNa,
                (v) => setState(() => luciPlancia = v)),
            chipDomanda('Apparecchio Esternamente Pulito', pulitoEsterno, siNoNa,
                (v) => setState(() => pulitoEsterno = v)),
            chipDomanda('Apparecchio Internamente Pulito', pulitoInterno, siNoNa,
                (v) => setState(() => pulitoInterno = v)),
            chipDomanda('Cambiamonete Ancorato', cambiamoneteAncorato, siNoNa,
                (v) => setState(() => cambiamoneteAncorato = v)),
            chipDomanda('Batteria Gruppo Continuità OK', batteriaContinuita, siNoNa,
                (v) => setState(() => batteriaContinuita = v)),
            const SizedBox(height: 10),
            TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration:
                    const InputDecoration(labelText: 'Note / Anomalie AWP', border: OutlineInputBorder())),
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
