import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GestioneNonConformitaWeb extends StatefulWidget {
  final String nomeAdmin;
  const GestioneNonConformitaWeb({super.key, required this.nomeAdmin});

  @override
  State<GestioneNonConformitaWeb> createState() => GestioneNonConformitaWebState();
}

class GestioneNonConformitaWebState extends State<GestioneNonConformitaWeb> {
  List<Map<String, dynamic>> elenco = List.empty();
  bool loading = true;
  String moduloSelezionato = 'CONTROLLO_ESERCENTE';
  String filtroStato = 'APERTA';
  String filtroFiliale = 'TUTTE';
  String ricerca = '';

  @override
  void initState() {
    super.initState();
    carica();
  }

  Future<void> carica() async {
    setState(() => loading = true);
    final res = await Supabase.instance.client
        .from('non_conformita')
        .select()
        .order('id', ascending: false);
    if (!mounted) return;
    setState(() {
      elenco = List<Map<String, dynamic>>.from(res);
      loading = false;
    });
  }

  Future<void> chiudiManualmente(Map<String, dynamic> nc) async {
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Chiudi Non Conformità #${nc['id']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.of({
            Text('Modulo: ${nc['origine_modulo']}'),
            Text('Anomalia: ${nc['descrizione_anomalia']}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                  labelText: 'Note risoluzione intervento', border: OutlineInputBorder()),
            ),
          }),
        ),
        actions: List.of({
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('CHIUDI NC')),
        }),
      ),
    );
    if (ok != true) return;

    await Supabase.instance.client.from('non_conformita').update({
      'stato': 'CHIUSA',
      'data_chiusura': DateTime.now().toIso8601String(),
      'chiusa_da': widget.nomeAdmin,
      'note_risoluzione': noteCtrl.text.trim(),
    }).eq('id', nc['id']);
    carica();
  }

  int contaAperteModulo(String mod) =>
      elenco.where((r) => '${r['origine_modulo']}' == mod && '${r['stato']}' == 'APERTA').length;

  @override
  Widget build(BuildContext context) {
    final filiali = <String>{'TUTTE'};
    for (final r in elenco) {
      final f = '${r['filiale'] ?? ''}'.trim();
      if (f.isNotEmpty) filiali.add(f);
    }

    final filtrati = elenco.where((r) {
      if ('${r['origine_modulo']}' != moduloSelezionato) return false;
      if (filtroStato != 'TUTTE' && '${r['stato']}' != filtroStato) return false;
      if (filtroFiliale != 'TUTTE' && '${r['filiale']}' != filtroFiliale) return false;
      if (ricerca.isNotEmpty) {
        final q = ricerca.toLowerCase();
        final blob =
            '${r['codice_cliente']} ${r['nome_locale']} ${r['esattore_assegnato']} ${r['matricola_awp']} ${r['targa_mezzo']} ${r['descrizione_anomalia']}'
                .toLowerCase();
        if (!blob.contains(q)) return false;
      }
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.of({
        Row(
          children: List.of({
            const Icon(Icons.report_problem, color: Colors.red, size: 28),
            const SizedBox(width: 10),
            const Text('Non Conformità per Attività di Controllo',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const Spacer(),
            IconButton(onPressed: carica, icon: const Icon(Icons.refresh)),
          }),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.of({
            ChoiceChip(
              label: Text('Esercente (${contaAperteModulo('CONTROLLO_ESERCENTE')} aperte)'),
              selected: moduloSelezionato == 'CONTROLLO_ESERCENTE',
              onSelected: (_) => setState(() => moduloSelezionato = 'CONTROLLO_ESERCENTE'),
            ),
            ChoiceChip(
              label: Text('AWP (${contaAperteModulo('CONTROLLO_AWP')} aperte)'),
              selected: moduloSelezionato == 'CONTROLLO_AWP',
              onSelected: (_) => setState(() => moduloSelezionato = 'CONTROLLO_AWP'),
            ),
            ChoiceChip(
              label: Text('Automezzo (${contaAperteModulo('CONTROLLO_AUTOMEZZO')} aperte)'),
              selected: moduloSelezionato == 'CONTROLLO_AUTOMEZZO',
              onSelected: (_) => setState(() => moduloSelezionato = 'CONTROLLO_AUTOMEZZO'),
            ),
            ChoiceChip(
              label: Text('Fondo Cassa (${contaAperteModulo('VERIFICA_FONDO_CASSA')} aperte)'),
              selected: moduloSelezionato == 'VERIFICA_FONDO_CASSA',
              onSelected: (_) => setState(() => moduloSelezionato = 'VERIFICA_FONDO_CASSA'),
            ),
          }),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: List.of({
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'APERTA', label: Text('Aperte')),
                ButtonSegment(value: 'CHIUSA', label: Text('Chiuse')),
                ButtonSegment(value: 'TUTTE', label: Text('Tutte')),
              ],
              selected: {filtroStato},
              onSelectionChanged: (s) => setState(() => filtroStato = s.first),
            ),
            DropdownButton<String>(
              value: filiali.contains(filtroFiliale) ? filtroFiliale : 'TUTTE',
              items: filiali
                  .map((f) => DropdownMenuItem(value: f, child: Text('Filiale: $f')))
                  .toList(),
              onChanged: (v) => setState(() => filtroFiliale = v ?? 'TUTTE'),
            ),
            SizedBox(
              width: 280,
              child: TextField(
                onChanged: (v) => setState(() => ricerca = v),
                decoration: const InputDecoration(
                  hintText: 'Cerca locale, esattore, targa, matricola...',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          }),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : filtrati.isEmpty
                  ? const Center(child: Text('Nessuna Non Conformità in questa categoria.'))
                  : ListView.builder(
                      itemCount: filtrati.length,
                      itemBuilder: (_, i) {
                        final nc = filtrati[i];
                        final aperta = '${nc['stato']}' == 'APERTA';
                        final isDir = '${nc['ruolo_destinatario']}' == 'DIRETTORE_FILIALE';
                        final titoloRiga = moduloSelezionato == 'CONTROLLO_AUTOMEZZO'
                            ? 'Targa: ${nc['targa_mezzo'] ?? '-'} • ${nc['descrizione_anomalia']}'
                            : moduloSelezionato == 'VERIFICA_FONDO_CASSA'
                                ? 'Esattore: ${nc['esattore_assegnato'] ?? '-'} • ${nc['descrizione_anomalia']}'
                                : '${nc['codice_cliente'] ?? ''} - ${nc['nome_locale'] ?? ''} • ${nc['descrizione_anomalia']}';
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  aperta ? Colors.red.shade100 : Colors.green.shade100,
                              child: Icon(aperta ? Icons.warning : Icons.check,
                                  color: aperta ? Colors.red : Colors.green),
                            ),
                            title: Text(titoloRiga,
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(
                                'Assegnata a: ${isDir ? 'Direttore di Filiale' : (nc['esattore_assegnato'] ?? '-')} | Filiale: ${nc['filiale'] ?? '-'} | Controller: ${nc['controller_rilevatore'] ?? '-'}'),
                            trailing: aperta
                                ? FilledButton(
                                    onPressed: () => chiudiManualmente(nc),
                                    child: const Text('CHIUDI'),
                                  )
                                : Chip(
                                    label: Text('Chiusa da ${nc['chiusa_da'] ?? '-'}'),
                                    backgroundColor: Colors.green.shade50),
                          ),
                        );
                      },
                    ),
        ),
      }),
    );
  }
}
class CoperturaControlli2026Web extends StatefulWidget {
  const CoperturaControlli2026Web({super.key});

  @override
  State<CoperturaControlli2026Web> createState() => CoperturaControlli2026WebState();
}

class CoperturaControlli2026WebState extends State<CoperturaControlli2026Web> {
  bool loading = true;
  String vista = 'LOCALI';
  String filtroFiliale = 'TUTTE';
  String filtroEsattore = 'TUTTI';
  String ricerca = '';

  List<Map<String, dynamic>> localiNonControllati = List.empty();
  List<Map<String, dynamic>> macchineNonControllate = List.empty();
  int totLocali = 0;
  int totMacchine = 0;

  @override
  void initState() {
    super.initState();
    elabora();
  }

  Future<void> elabora() async {
    setState(() => loading = true);
    final sb = Supabase.instance.client;

    final anagrafica = <Map<String, dynamic>>[];
    int offset = 0;
    while (true) {
      final batch = await sb
          .from('vista_locali_apparecchi')
          .select('IdLocale, locale, Localita, Filiale, EsattoreNome, Identificativo, Codice, Nome, Categoria')
          .range(offset, offset + 999);
      final lista = List<Map<String, dynamic>>.from(batch);
      anagrafica.addAll(lista);
      if (lista.length < 1000) break;
      offset += 1000;
    }

    final resEse = await sb.from('controllo_esercente').select('codice_cliente');
    final localiControllatiSet = <String>{};
    for (final r in List<Map<String, dynamic>>.from(resEse)) {
      final c = '${r['codice_cliente'] ?? ''}'.trim().toUpperCase();
      if (c.isNotEmpty) localiControllatiSet.add(c);
    }

    final macchineControllateSet = <String>{};
    offset = 0;
    while (true) {
      final batchAwp =
          await sb.from('controllo_awp').select('matricola_awp').range(offset, offset + 999);
      final lista = List<Map<String, dynamic>>.from(batchAwp);
      for (final r in lista) {
        final m = '${r['matricola_awp'] ?? ''}'.trim().toUpperCase();
        if (m.isNotEmpty) macchineControllateSet.add(m);
      }
      if (lista.length < 1000) break;
      offset += 1000;
    }

    final mappaLocaliUnici = <String, Map<String, dynamic>>{};
    final listMacchineMancanti = <Map<String, dynamic>>[];
    int contaMacchine = 0;

    for (final r in anagrafica) {
      final idLoc = '${r['IdLocale'] ?? ''}'.trim().toUpperCase();
      if (idLoc.isNotEmpty && !mappaLocaliUnici.containsKey(idLoc)) {
        mappaLocaliUnici[idLoc] = r;
      }
      final idApp = ('${r['Identificativo'] ?? ''}'.trim().isNotEmpty &&
              '${r['Identificativo']}' != 'NULL')
          ? '${r['Identificativo']}'.trim().toUpperCase()
          : '${r['Codice'] ?? ''}'.trim().toUpperCase();
      if (idApp.isNotEmpty && idApp != 'NULL') {
        contaMacchine++;
        if (!macchineControllateSet.contains(idApp)) {
          listMacchineMancanti.add({...r, 'id_app_calcolato': idApp});
        }
      }
    }

    final listLocaliMancanti = mappaLocaliUnici.values
        .where((l) => !localiControllatiSet.contains('${l['IdLocale'] ?? ''}'.trim().toUpperCase()))
        .toList();

    if (!mounted) return;
    setState(() {
      totLocali = mappaLocaliUnici.length;
      totMacchine = contaMacchine;
      localiNonControllati = listLocaliMancanti;
      macchineNonControllate = listMacchineMancanti;
      loading = false;
    });
  }
  @override
  Widget build(BuildContext context) {
    final sorgente = vista == 'LOCALI' ? localiNonControllati : macchineNonControllate;
    final filiali = <String>{'TUTTE'};
    final esattori = <String>{'TUTTI'};
    for (final r in sorgente) {
      final f = '${r['Filiale'] ?? ''}'.trim();
      final e = '${r['EsattoreNome'] ?? ''}'.trim();
      if (f.isNotEmpty) filiali.add(f);
      if (e.isNotEmpty) esattori.add(e);
    }

    final filtrati = sorgente.where((r) {
      if (filtroFiliale != 'TUTTE' && '${r['Filiale']}' != filtroFiliale) return false;
      if (filtroEsattore != 'TUTTI' && '${r['EsattoreNome']}' != filtroEsattore) return false;
      if (ricerca.isNotEmpty) {
        final q = ricerca.toLowerCase();
        final blob =
            '${r['IdLocale']} ${r['locale']} ${r['Localita']} ${r['id_app_calcolato'] ?? ''}'
                .toLowerCase();
        if (!blob.contains(q)) return false;
      }
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.of({
        Row(
          children: List.of({
            const Icon(Icons.fact_check, color: Colors.indigo, size: 28),
            const SizedBox(width: 10),
            Text(
                vista == 'LOCALI'
                    ? 'Locali NON Controllati 2026 (${filtrati.length} su $totLocali)'
                    : 'Macchine NON Controllate 2026 (${filtrati.length} su $totMacchine)',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const Spacer(),
            IconButton(onPressed: elabora, icon: const Icon(Icons.refresh)),
          }),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: List.of({
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'LOCALI', label: Text('Locali da Controllare')),
                ButtonSegment(value: 'MACCHINE', label: Text('Macchine da Controllare')),
              ],
              selected: {vista},
              onSelectionChanged: (s) => setState(() => vista = s.first),
            ),
            DropdownButton<String>(
              value: filiali.contains(filtroFiliale) ? filtroFiliale : 'TUTTE',
              items: filiali
                  .map((f) => DropdownMenuItem(value: f, child: Text('Filiale: $f')))
                  .toList(),
              onChanged: (v) => setState(() => filtroFiliale = v ?? 'TUTTE'),
            ),
            DropdownButton<String>(
              value: esattori.contains(filtroEsattore) ? filtroEsattore : 'TUTTI',
              items: esattori
                  .map((e) => DropdownMenuItem(value: e, child: Text('Esattore: $e')))
                  .toList(),
              onChanged: (v) => setState(() => filtroEsattore = v ?? 'TUTTI'),
            ),
            SizedBox(
              width: 260,
              child: TextField(
                onChanged: (v) => setState(() => ricerca = v),
                decoration: const InputDecoration(
                  hintText: 'Cerca codice, nome locale, matricola...',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          }),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  itemCount: filtrati.length,
                  itemBuilder: (_, i) {
                    final r = filtrati[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        leading: Icon(
                          vista == 'LOCALI' ? Icons.store_mall_directory : Icons.casino,
                          color: Colors.indigo,
                        ),
                        title: Text(
                            vista == 'LOCALI'
                                ? '${r['IdLocale']} - ${r['locale']}'
                                : '${r['id_app_calcolato']} • ${r['Nome']} (${r['locale']})',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                            'Città: ${r['Localita'] ?? '-'} | Filiale: ${r['Filiale'] ?? '-'} | Esattore: ${r['EsattoreNome'] ?? '-'}'),
                      ),
                    );
                  },
                ),
        ),
      }),
    );
  }
}
class RegiaDomandeWeb extends StatefulWidget {
  const RegiaDomandeWeb({super.key});

  @override
  State<RegiaDomandeWeb> createState() => RegiaDomandeWebState();
}

class RegiaDomandeWebState extends State<RegiaDomandeWeb> {
  List<Map<String, dynamic>> domande = List.empty();
  bool loading = true;
  String moduloFiltro = 'CONTROLLO_ESERCENTE';

  @override
  void initState() {
    super.initState();
    carica();
  }

  Future<void> carica() async {
    setState(() => loading = true);
    final res = await Supabase.instance.client
        .from('config_domande_controllo')
        .select()
        .order('ordine', ascending: true);
    if (!mounted) return;
    setState(() {
      domande = List<Map<String, dynamic>>.from(res);
      loading = false;
    });
  }

  Future<void> aggiornaCampo(dynamic id, Map<String, dynamic> campi) async {
    await Supabase.instance.client.from('config_domande_controllo').update(campi).eq('id', id);
    carica();
  }

  Future<void> aggiungiNuovaDomanda() async {
    final testoCtrl = TextEditingController();
    String mod = moduloFiltro;
    bool genNc = true;
    String riscCrit = 'NO';
    String dest = (mod == 'CONTROLLO_AUTOMEZZO' || mod == 'VERIFICA_FONDO_CASSA')
        ? 'DIRETTORE_FILIALE'
        : 'ESATTORE';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Aggiungi Nuova Domanda di Controllo'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.of({
              DropdownButtonFormField<String>(
                value: mod,
                decoration: const InputDecoration(labelText: 'Modulo', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'CONTROLLO_ESERCENTE', child: Text('Controllo Esercente')),
                  DropdownMenuItem(value: 'CONTROLLO_AWP', child: Text('Controllo AWP')),
                  DropdownMenuItem(value: 'CONTROLLO_AUTOMEZZO', child: Text('Controllo Automezzo')),
                  DropdownMenuItem(value: 'ESATTORE', child: Text('Esattore del Locale')),
                  DropdownMenuItem(value: 'DIRETTORE_FILIALE', child: Text('Direttore di Filiale')),
                  DropdownMenuItem(value: 'ENTRAMBI', child: Text('Entrambi (Esattore + Dir. Filiale)')),
                ],
                onChanged: (v) => setD(() => mod = v ?? mod),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: testoCtrl,
                decoration: const InputDecoration(
                    labelText: 'Testo della nuova domanda', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                title: const Text('Genera Non Conformità'),
                value: genNc,
                onChanged: (v) => setD(() => genNc = v),
              ),
              if (genNc) ...List.of({
                DropdownButtonFormField<String>(
                  value: riscCrit,
                  decoration: const InputDecoration(
                      labelText: 'Risposta che apre NC', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'NO', child: Text('Se risposta = NO')),
                    DropdownMenuItem(value: 'SI', child: Text('Se risposta = SI')),
                  ],
                  onChanged: (v) => setD(() => riscCrit = v ?? 'NO'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: dest,
                  decoration: const InputDecoration(
                      labelText: 'Destinatario NC', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'ESATTORE', child: Text('Esattore del Locale')),
                    DropdownMenuItem(value: 'DIRETTORE_FILIALE', child: Text('Direttore di Filiale')),
                  ],
                  onChanged: (v) => setD(() => dest = v ?? 'ESATTORE'),
                ),
              }),
            }),
          ),
          actions: List.of({
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('SALVA DOMANDA')),
          }),
        ),
      ),
    );

    if (ok != true || testoCtrl.text.trim().isEmpty) return;
    final slug = 'extra_${DateTime.now().millisecondsSinceEpoch}';
    await Supabase.instance.client.from('config_domande_controllo').insert({
      'modulo': mod,
      'codice_campo': slug,
      'testo_domanda': testoCtrl.text.trim(),
      'ordine': 99,
      'attiva': true,
      'domanda_extra': true,
      'genera_nc': genNc,
      'risposta_critica': riscCrit,
      'ruolo_destinatario': dest,
    });
    carica();
  }

  @override
  Widget build(BuildContext context) {
    final filtrate = domande.where((d) => '${d['modulo']}' == moduloFiltro).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.of({
        Row(
          children: List.of({
            const Icon(Icons.tune, color: Colors.indigo, size: 28),
            const SizedBox(width: 10),
            const Text('Regia Domande & Regole Non Conformità',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const Spacer(),
            FilledButton.icon(
              onPressed: aggiungiNuovaDomanda,
              icon: const Icon(Icons.add),
              label: const Text('Nuova Domanda'),
            ),
          }),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: List.of({
            ChoiceChip(
              label: const Text('Controllo Esercente'),
              selected: moduloFiltro == 'CONTROLLO_ESERCENTE',
              onSelected: (_) => setState(() => moduloFiltro = 'CONTROLLO_ESERCENTE'),
            ),
            ChoiceChip(
              label: const Text('Controllo AWP'),
              selected: moduloFiltro == 'CONTROLLO_AWP',
              onSelected: (_) => setState(() => moduloFiltro = 'CONTROLLO_AWP'),
            ),
            ChoiceChip(
              label: const Text('Controllo Automezzo'),
              selected: moduloFiltro == 'CONTROLLO_AUTOMEZZO',
              onSelected: (_) => setState(() => moduloFiltro = 'CONTROLLO_AUTOMEZZO'),
            ),
            ChoiceChip(
              label: const Text('Verifica Fondo Cassa'),
              selected: moduloFiltro == 'VERIFICA_FONDO_CASSA',
              onSelected: (_) => setState(() => moduloFiltro = 'VERIFICA_FONDO_CASSA'),
            ),
          }),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  itemCount: filtrate.length,
                  itemBuilder: (_, i) {
                    final d = filtrate[i];
                    final genNc = d['genera_nc'] == true;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        title: Text('${d['testo_domanda']}',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(genNc
                            ? 'Apre NC se risposta = ${d['risposta_critica']} • Destinatario: ${d['ruolo_destinatario']}'
                            : 'Solo informativa (non apre Non Conformità)'),
                        trailing: Wrap(
                          spacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: List.of({
                            if (genNc)
                              DropdownButton<String>(
                                value: '${d['ruolo_destinatario'] ?? 'ESATTORE'}',
                                items: const [
                                  DropdownMenuItem(value: 'ESATTORE', child: Text('Esattore')),
                                  DropdownMenuItem(
                                      value: 'DIRETTORE_FILIALE', child: Text('Dir. Filiale')),
                                  DropdownMenuItem(
                                      value: 'ENTRAMBI', child: Text('Entrambi')),
                                ],
                                onChanged: (v) =>
                                    aggiornaCampo(d['id'], {'ruolo_destinatario': v}),
                              ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.of({
                                const Text('Genera NC: '),
                                Switch(
                                  value: genNc,
                                  onChanged: (v) => aggiornaCampo(d['id'], {'genera_nc': v}),
                                ),
                              }),
                            ),
                          }),
                        ),
                      ),
                    );
                  },
                ),
        ),
      }),
    );
  }
}