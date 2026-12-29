import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
export 'web_copertura_2026_page.dart';
export 'web_regia_domande_page.dart';

class GestioneNonConformitaWeb extends StatefulWidget {
  final String nomeAdmin;
  const GestioneNonConformitaWeb({super.key, required this.nomeAdmin});

  @override
  State<GestioneNonConformitaWeb> createState() => GestioneNonConformitaWebState();
}

class GestioneNonConformitaWebState extends State<GestioneNonConformitaWeb> {
  List<Map<String, dynamic>> elenco = [];
  Map<String, String> noteCtrlMap = {};
  bool loading = true;
  String modulo = 'CONTROLLO_ESERCENTE';
  String filtroStato = 'APERTA';
  String filtroFiliale = 'TUTTE';
  String ricerca = '';
  final ScrollController scrollO = ScrollController();
  final ScrollController scrollV = ScrollController();

  @override
  void initState() {
    super.initState();
    carica();
  }

  @override
  void dispose() {
    scrollO.dispose();
    scrollV.dispose();
    super.dispose();
  }

  Future<void> carica() async {
    setState(() => loading = true);
    final sb = Supabase.instance.client;
    final res = await sb.from('non_conformita').select().order('id', ascending: false);
    final Map<String, String> mappa = {};
    const sorgenti = <String, String>{
      'CONTROLLO_ESERCENTE': 'controllo_esercente',
      'CONTROLLO_AWP': 'controllo_awp',
      'VERIFICA_FONDO_CASSA': 'verifica_fondo_cassa',
      'CONTROLLO_AUTOMEZZO': 'controllo_automezzo',
    };
    for (final e in sorgenti.entries) {
      try {
        final col = e.key == 'CONTROLLO_AUTOMEZZO' ? 'descrizione_danni_carrozzeria' : 'note';
        final rows = await sb.from(e.value).select('id, $col');
        for (final r in List<Map<String, dynamic>>.from(rows)) {
          final n = '${r[col] ?? ''}'.trim();
          if (n.isNotEmpty) mappa['${e.key}_${r['id']}'] = n;
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      elenco = List<Map<String, dynamic>>.from(res);
      noteCtrlMap = mappa;
      loading = false;
    });
  }

  String dataOra(dynamic v) {
    final p = DateTime.tryParse('${v ?? ''}');
    if (p == null) return '-';
    final l = p.toLocal();
    String d(int n) => n.toString().padLeft(2, '0');
    return '${d(l.day)}/${d(l.month)}/${l.year}\n${d(l.hour)}.${d(l.minute)}';
  }

  bool nonChiusa(Map<String, dynamic> r) {
    final s = '${r['stato'] ?? ''}'.toUpperCase();
    return s == 'APERTA' || s == 'LAVORATA_NON_CHIUSA';
  }

  String notaCtrl(Map<String, dynamic> nc) {
    if ('${nc['descrizione_anomalia'] ?? ''}'.contains('Note controller:')) return '';
    return noteCtrlMap['${nc['origine_modulo']}_${nc['origine_record_id']}'] ?? '';
  }

  Future<void> chiudi(Map<String, dynamic> nc) async {
    final ctrl = TextEditingController(text: '${nc['note_risoluzione'] ?? ''}'.trim());
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text('Chiudi NC #${nc['id']}'),
        content: TextField(controller: ctrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Note risoluzione', border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('CHIUDI NC')),
        ],
      ),
    );
    if (ok != true) return;
    await Supabase.instance.client.from('non_conformita').update({
      'stato': 'CHIUSA',
      'data_chiusura': DateTime.now().toIso8601String(),
      'chiusa_da': widget.nomeAdmin,
      'note_risoluzione': ctrl.text.trim(),
    }).eq('id', nc['id']);
    carica();
  }

  Future<void> elimina(Map<String, dynamic> nc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text('Elimina NC #${nc['id']}'),
        content: Text('Eliminare ${nc['nome_locale'] ?? nc['targa_mezzo'] ?? '-'}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(ctx, true), child: const Text('ELIMINA')),
        ],
      ),
    );
    if (ok != true) return;
    await Supabase.instance.client.from('non_conformita').delete().eq('id', nc['id']);
    carica();
  }

  int conta(String m) => elenco.where((r) => '${r['origine_modulo']}' == m && nonChiusa(r)).length;
  @override
  Widget build(BuildContext context) {
    final Set<String> filiali = {'TUTTE'};
    for (final r in elenco) {
      final f = '${r['filiale'] ?? ''}'.trim();
      if (f.isNotEmpty) filiali.add(f);
    }
    final filtrati = elenco.where((r) {
      if ('${r['origine_modulo']}' != modulo) return false;
      final st = '${r['stato'] ?? ''}'.toUpperCase();
      if (filtroStato == 'APERTA' && !nonChiusa(r)) return false;
      if (filtroStato == 'CHIUSA' && st != 'CHIUSA') return false;
      if (filtroFiliale != 'TUTTE' && '${r['filiale']}' != filtroFiliale) return false;
      if (ricerca.isNotEmpty) {
        final blob = '${r['codice_cliente']} ${r['nome_locale']} ${r['esattore_assegnato']} ${r['matricola_awp']} ${r['targa_mezzo']} ${r['descrizione_anomalia']} ${r['note_risoluzione']} ${notaCtrl(r)}'.toLowerCase();
        if (!blob.contains(ricerca.toLowerCase())) return false;
      }
      return true;
    }).toList();
    const lar = <double>[88, 190, 245, 155, 140, 118];
    const tit = <String>['Data / Ora', 'Locale / Rif.', 'Anomalia & Note', 'Assegnata / Info', 'Stato', 'Azioni'];
    final tot = lar.fold<double>(0, (a, b) => a + b);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.report_problem, color: Colors.red, size: 26),
        const SizedBox(width: 8),
        const Text('Non Conformità per Attività di Controllo', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const Spacer(),
        IconButton(onPressed: carica, icon: const Icon(Icons.refresh)),
      ]),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 6, children: [
        for (final m in const [
          ('CONTROLLO_ESERCENTE', 'Esercente'),
          ('CONTROLLO_AWP', 'AWP'),
          ('CONTROLLO_AUTOMEZZO', 'Automezzo'),
          ('VERIFICA_FONDO_CASSA', 'Fondo Cassa'),
        ])
          ChoiceChip(label: Text('${m.$2} (${conta(m.$1)})'), selected: modulo == m.$1, onSelected: (_) => setState(() => modulo = m.$1)),
      ]),
      const SizedBox(height: 8),
      Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment<String>(value: 'APERTA', label: Text('Aperte')),
            ButtonSegment<String>(value: 'CHIUSA', label: Text('Chiuse')),
            ButtonSegment<String>(value: 'TUTTE', label: Text('Tutte')),
          ],
          selected: {filtroStato},
          onSelectionChanged: (Set<String> s) => setState(() => filtroStato = s.first),
        ),
        DropdownButton<String>(
          value: filiali.contains(filtroFiliale) ? filtroFiliale : 'TUTTE',
          items: filiali.map((f) => DropdownMenuItem<String>(value: f, child: Text('Filiale: $f'))).toList(),
          onChanged: (v) => setState(() => filtroFiliale = v ?? 'TUTTE'),
        ),
        SizedBox(width: 220, child: TextField(onChanged: (v) => setState(() => ricerca = v), decoration: const InputDecoration(hintText: 'Cerca...', prefixIcon: Icon(Icons.search), isDense: true, border: OutlineInputBorder()))),
      ]),
      const SizedBox(height: 10),
      Expanded(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : filtrati.isEmpty
                ? const Center(child: Text('Nessuna Non Conformità in questa categoria.'))
                : Scrollbar(
                    controller: scrollO,
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      controller: scrollO,
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(width: tot, child: Column(children: [
                        Container(color: Colors.indigo.shade50, padding: const EdgeInsets.symmetric(vertical: 7), child: Row(children: List.generate(tit.length, (i) => SizedBox(width: lar[i], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Text(tit[i], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))))))),
                        const Divider(height: 1),
      Expanded(
  child: Scrollbar(
    controller: scrollV,
    thumbVisibility: true,
    child: ListView.separated(
      controller: scrollV,
      itemCount: filtrati.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, i) {

                          final nc = filtrati[i];
                          final st = '${nc['stato'] ?? ''}'.toUpperCase();
                          final lav = st == 'LAVORATA_NON_CHIUSA';
                          final ap = st == 'APERTA';
                          final ruolo = '${nc['ruolo_destinatario'] ?? ''}'.toUpperCase();
                          final ass = ruolo == 'DIRETTORE_FILIALE' ? 'Direttore di Filiale' : ruolo == 'ENTRAMBI' ? '${nc['esattore_assegnato'] ?? '-'}\n+ Dir. Filiale (solo info)' : '${nc['esattore_assegnato'] ?? '-'}';
                          final rif = modulo == 'CONTROLLO_AUTOMEZZO' ? 'Targa: ${nc['targa_mezzo'] ?? '-'}' : modulo == 'VERIFICA_FONDO_CASSA' ? 'Esattore: ${nc['esattore_assegnato'] ?? '-'}' : '${nc['codice_cliente'] ?? ''} - ${nc['nome_locale'] ?? ''}';
                          final nCtrl = notaCtrl(nc);
                          final nEsa = '${nc['note_risoluzione'] ?? ''}'.trim();
                          return Container(color: lav ? Colors.amber.shade100 : null, padding: const EdgeInsets.symmetric(vertical: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            SizedBox(width: lar[0], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Text(dataOra(nc['created_at']), style: const TextStyle(fontSize: 11)))),
                            SizedBox(width: lar[1], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Text(rif, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))),
                            SizedBox(width: lar[2], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${nc['descrizione_anomalia'] ?? '-'}', style: const TextStyle(fontSize: 11)),
                              if (nCtrl.isNotEmpty) Text('Note controller: $nCtrl', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.indigo.shade900)),
                              if (nEsa.isNotEmpty) Text('Nota esattore: $nEsa', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.brown.shade900)),
                            ]))),
                            SizedBox(width: lar[3], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Text('$ass\nFiliale: ${nc['filiale'] ?? '-'}', style: const TextStyle(fontSize: 10)))),
                            SizedBox(width: lar[4], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Text(lav ? "Lavorato dall'esattore (non chiuso)" : ap ? 'Aperta' : 'Chiusa da ${nc['chiusa_da'] ?? '-'}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: lav ? Colors.orange.shade900 : ap ? Colors.red.shade800 : Colors.green.shade800)))),
                            SizedBox(width: lar[5], child: Row(children: [
                              if (ap || lav) FilledButton(style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap), onPressed: () => chiudi(nc), child: const Text('CHIUDI', style: TextStyle(fontSize: 10))),
                              const SizedBox(width: 4),
                              IconButton(tooltip: 'Elimina NC', padding: EdgeInsets.zero, constraints: const BoxConstraints(), icon: const Icon(Icons.delete, color: Colors.red, size: 18), onPressed: () => elimina(nc)),
                            ])),
                          ]));
                                              }),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}
