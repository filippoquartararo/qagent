import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CoperturaControlli2026Web extends StatefulWidget {
  const CoperturaControlli2026Web({super.key});
  @override
  State<CoperturaControlli2026Web> createState() =>
      CoperturaControlli2026WebState();
}

class CoperturaControlli2026WebState extends State<CoperturaControlli2026Web> {
  bool loading = true;
  String vista = 'LOCALI';
  String filtroFiliale = 'TUTTE';
  String filtroEsattore = 'TUTTI';
  String ricerca = '';
  List<Map<String, dynamic>> localiMancanti = [];
  List<Map<String, dynamic>> macchineMancanti = [];
  int totLocali = 0;
  int totMacchine = 0;
  final ScrollController scrollO = ScrollController();
  final ScrollController scrollV = ScrollController();

  @override
  void initState() {
    super.initState();
    elabora();
  }

  @override
  void dispose() {
    scrollO.dispose();
    scrollV.dispose();
    super.dispose();
  }

  Future<void> elabora() async {
    setState(() => loading = true);
    final sb = Supabase.instance.client;
    final List<Map<String, dynamic>> anag = [];
    for (int off = 0; ; off += 1000) {
      final b = List<Map<String, dynamic>>.from(
        await sb
            .from('vista_locali_apparecchi')
            .select(
              'IdLocale, locale, Localita, Filiale, EsattoreNome, Identificativo, Codice, Nome',
            )
            .range(off, off + 999),
      );
      anag.addAll(b);
      if (b.length < 1000) break;
    }
    final eseSet = <String>{
      for (final r in List<Map<String, dynamic>>.from(
        await sb.from('controllo_esercente').select('codice_cliente'),
      ))
        if ('${r['codice_cliente'] ?? ''}'.trim().isNotEmpty)
          '${r['codice_cliente']}'.trim().toUpperCase(),
    };
    final awpSet = <String>{};
    for (int off = 0; ; off += 1000) {
      final b = List<Map<String, dynamic>>.from(
        await sb
            .from('controllo_awp')
            .select('matricola_awp')
            .range(off, off + 999),
      );
      for (final r in b) {
        final m = '${r['matricola_awp'] ?? ''}'.trim().toUpperCase();
        if (m.isNotEmpty) awpSet.add(m);
      }
      if (b.length < 1000) break;
    }
    final unici = <String, Map<String, dynamic>>{};
    final mancAwp = <Map<String, dynamic>>[];
    int contaM = 0;
    for (final r in anag) {
      final idLoc = '${r['IdLocale'] ?? ''}'.trim().toUpperCase();
      if (idLoc.isNotEmpty && !unici.containsKey(idLoc)) unici[idLoc] = r;
      final rawId = '${r['Identificativo'] ?? ''}'.trim();
      final idApp = (rawId.isNotEmpty && rawId != 'NULL'
              ? rawId
              : '${r['Codice'] ?? ''}'.trim())
          .toUpperCase();
      if (idApp.isNotEmpty && idApp != 'NULL') {
        contaM++;
        if (!awpSet.contains(idApp)) mancAwp.add({...r, 'id_app': idApp});
      }
    }
    if (!mounted) return;
    setState(() {
      totLocali = unici.length;
      totMacchine = contaM;
      localiMancanti = unici.values
          .where(
            (l) => !eseSet.contains('${l['IdLocale'] ?? ''}'.trim().toUpperCase()),
          )
          .toList();
      macchineMancanti = mancAwp;
      loading = false;
    });
  }
  @override
  Widget build(BuildContext context) {
    final sorgente = vista == 'LOCALI' ? localiMancanti : macchineMancanti;
    final filiali = <String>{
      'TUTTE',
      for (final r in sorgente)
        if ('${r['Filiale'] ?? ''}'.trim().isNotEmpty) '${r['Filiale']}'.trim(),
    };
    final esattori = <String>{
      'TUTTI',
      for (final r in sorgente)
        if ('${r['EsattoreNome'] ?? ''}'.trim().isNotEmpty)
          '${r['EsattoreNome']}'.trim(),
    };
    final filtrati = sorgente
        .where((r) =>
            (filtroFiliale == 'TUTTE' || '${r['Filiale']}' == filtroFiliale) &&
            (filtroEsattore == 'TUTTI' ||
                '${r['EsattoreNome']}' == filtroEsattore) &&
            (ricerca.isEmpty ||
                '${r['IdLocale']} ${r['locale']} ${r['Localita']} ${r['id_app'] ?? ''}'
                    .toLowerCase()
                    .contains(ricerca.toLowerCase())))
        .toList();
    const lar = <double>[220, 120, 115, 145];
    const tit = <String>['Locale / Macchina', 'Città', 'Filiale', 'Esattore'];
    final tot = lar.fold<double>(0, (a, b) => a + b);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.fact_check, color: Colors.indigo, size: 26),
        const SizedBox(width: 8),
        Text(
          vista == 'LOCALI'
              ? 'Locali NON Controllati 2026 (${filtrati.length} su $totLocali)'
              : 'Macchine NON Controllate 2026 (${filtrati.length} su $totMacchine)',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const Spacer(),
        IconButton(onPressed: elabora, icon: const Icon(Icons.refresh)),
      ]),
      const SizedBox(height: 8),
      Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment<String>(value: 'LOCALI', label: Text('Locali')),
            ButtonSegment<String>(value: 'MACCHINE', label: Text('Macchine')),
          ],
          selected: {vista},
          onSelectionChanged: (Set<String> s) => setState(() => vista = s.first),
        ),
        DropdownButton<String>(
          value: filiali.contains(filtroFiliale) ? filtroFiliale : 'TUTTE',
          items: filiali.map((String f) => DropdownMenuItem<String>(value: f, child: Text('Filiale: $f'))).toList(),
          onChanged: (String? v) => setState(() => filtroFiliale = v ?? 'TUTTE'),
        ),
        DropdownButton<String>(
          value: esattori.contains(filtroEsattore) ? filtroEsattore : 'TUTTI',
          items: esattori.map((String e) => DropdownMenuItem<String>(value: e, child: Text('Esattore: $e'))).toList(),
          onChanged: (String? v) => setState(() => filtroEsattore = v ?? 'TUTTI'),
        ),
        SizedBox(width: 210, child: TextField(onChanged: (String v) => setState(() => ricerca = v), decoration: const InputDecoration(hintText: 'Cerca...', prefixIcon: Icon(Icons.search), isDense: true, border: OutlineInputBorder()))),
      ]),
      const SizedBox(height: 10),
      Expanded(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : Scrollbar(
                controller: scrollO,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: scrollO,
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(width: tot, child: Column(children: [
                    Container(color: Colors.indigo.shade50, padding: const EdgeInsets.symmetric(vertical: 7), child: Row(children: List.generate(tit.length, (int i) => SizedBox(width: lar[i], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Text(tit[i], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))))))),
                    const Divider(height: 1),
                                        Expanded(
                      child: Scrollbar(
                        controller: scrollV,
                        thumbVisibility: true,
                        child: ListView.separated(
                          controller: scrollV,
                          itemCount: filtrati.length,
                          separatorBuilder: (context, index) => const Divider(height: 1),
                          itemBuilder: (_, int i) {

                      final r = filtrati[i];
                      final nome = vista == 'LOCALI' ? '${r['IdLocale']} - ${r['locale']}' : '${r['id_app']} • ${r['Nome']} (${r['locale']})';
                      return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
                        SizedBox(width: lar[0], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Text(nome, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)))),
                        SizedBox(width: lar[1], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Text('${r['Localita'] ?? '-'}', style: const TextStyle(fontSize: 11)))),
                        SizedBox(width: lar[2], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Text('${r['Filiale'] ?? '-'}', style: const TextStyle(fontSize: 11)))),
                        SizedBox(width: lar[3], child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Text('${r['EsattoreNome'] ?? '-'}', style: const TextStyle(fontSize: 11)))),
                      ]));
                    }))),
                  ]))),
                ),
      ),
    ]);
  }
}
