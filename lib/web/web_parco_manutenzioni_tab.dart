import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'tabella_fissa_widget.dart';

class ParcoManutenzioniTab extends StatefulWidget {
  final List<Map<String, dynamic>> mezzi;
  final List<Map<String, dynamic>> utenti;
  final List<Map<String, dynamic>> manutenzioni;
  final bool puoScrivere;
  final VoidCallback onAggiorna;
  

  const ParcoManutenzioniTab({
    super.key,
    required this.mezzi,
    required this.utenti,
    required this.manutenzioni,
    required this.puoScrivere,
    required this.onAggiorna,
  });

  @override
  State<ParcoManutenzioniTab> createState() => ParcoManutenzioniTabState();
}

class RigaVoceFattura {
  final TextEditingController descCtrl = TextEditingController();
  final TextEditingController importoCtrl = TextEditingController();
  String categoria = 'ORDINARIA';
}

class ParcoManutenzioniTabState extends State<ParcoManutenzioniTab> {
  String filtro = '';
  String filtroCategoria = 'TUTTE';

   Future<void> apriDialogNuovaManutenzione() async {
    if (widget.mezzi.isEmpty) return;
    String targaSel = '${widget.mezzi.first['targa']}';
    final fornitoreCtrl = TextEditingController();
    final numFattCtrl = TextEditingController();
    final kmCtrl = TextEditingController();
    DateTime dataInt = DateTime.now();
    final List<RigaVoceFattura> righe = [RigaVoceFattura()];

    List<String> elencoFornitori = [];
    try {
      final resForn = await Supabase.instance.client
          .from('automezzi_fornitori')
          .select('nome')
          .order('nome');
      elencoFornitori = List<Map<String, dynamic>>.from(resForn)
          .map((f) => '${f['nome'] ?? ''}'.trim().toUpperCase())
          .where((n) => n.isNotEmpty)
          .toList();
    } catch (_) {}

    if (!mounted) return;
    if (elencoFornitori.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Inserisci prima almeno un fornitore in Anagrafiche -> Fornitori'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    String? fornitoreSel;

    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setD) {
          final mezzoObj =
              widget.mezzi.firstWhere((m) => '${m['targa']}' == targaSel, orElse: () => {});
          final totFattura = righe.fold<double>(
            0.0,
            (s, r) => s + (double.tryParse(r.importoCtrl.text.replaceAll(',', '.')) ?? 0),
          );

          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.receipt_long, color: Color(0xFF075E54)),
                const SizedBox(width: 8),
                const Text('Nuova Fattura / Manutenzione Multi-Voce'),
                const Spacer(),
                Chip(
                  label: Text('Totale: € ${totFattura.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  backgroundColor: Colors.teal.shade100,
                ),
              ],
            ),
            content: SizedBox(
              width: 680,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: targaSel,
                            decoration: const InputDecoration(
                                labelText: 'Automezzo (Targa)', border: OutlineInputBorder()),
                            items: widget.mezzi
                                .map((m) => DropdownMenuItem(
                                      value: '${m['targa']}',
                                      child: Text(
                                          '${m['targa']} • ${m['modello']} (${m['utilizzatore']})',
                                          overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(),
                            onChanged: (String? v) => setD(() => targaSel = v ?? targaSel),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final scelta = await showDatePicker(
                                context: ctx,
                                initialDate: dataInt,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2035),
                              );
                              if (scelta != null) setD(() => dataInt = scelta);
                            },
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                  labelText: 'Data Fattura', border: OutlineInputBorder()),
                              child: Text(
                                  '${dataInt.day.toString().padLeft(2, '0')}/${dataInt.month.toString().padLeft(2, '0')}/${dataInt.year}'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: fornitoreSel,
                            hint: const Text('Seleziona fornitore ufficiale *'),
                            decoration: const InputDecoration(
                              labelText: 'Fornitore / Officina *',
                              border: OutlineInputBorder(),
                            ),
                            items: elencoFornitori
                                .map(
                                  (f) => DropdownMenuItem<String>(
                                    value: f,
                                    child: Text(f, overflow: TextOverflow.ellipsis),
                                  ),
                                )
                                .toList(),
                            onChanged: (String? v) {
                              setD(() {
                                fornitoreSel = v;
                                fornitoreCtrl.text = v ?? '';
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: numFattCtrl,
                            decoration: const InputDecoration(
                                labelText: 'Numero Fattura', border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: kmCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Km (${mezzoObj['km_attuali'] ?? 0})',
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Text('Voci di Spesa della Fattura:',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const Spacer(),
                        OutlinedButton.icon(
                          onPressed: () => setD(() => righe.add(RigaVoceFattura())),
                          icon: const Icon(Icons.add),
                          label: const Text('AGGIUNGI VOCE INTERVENTO'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...List.generate(righe.length, (idx) {
                      final r = righe[idx];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: r.descCtrl,
                                decoration: InputDecoration(
                                  labelText: 'Voce ${idx + 1}: Descrizione intervento/ricambio *',
                                  border: const OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                value: r.categoria,
                                decoration: const InputDecoration(
                                  labelText: 'Categoria',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'ORDINARIA', child: Text('Ordinaria')),
                                  DropdownMenuItem(
                                      value: 'STRAORDINARIA', child: Text('Straordinaria')),
                                  DropdownMenuItem(value: 'PNEUMATICI', child: Text('Pneumatici')),
                                  DropdownMenuItem(value: 'SINISTRO', child: Text('Sinistro')),
                                ],
                                onChanged: (String? v) =>
                                    setD(() => r.categoria = v ?? 'ORDINARIA'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 110,
                                  child: TextField(
                                  controller: r.importoCtrl,
                                  keyboardType: TextInputType.number,
                                  onChanged: (_) => setD(() {}),
                                  decoration: const InputDecoration(
                                  labelText: 'Importo € *',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            if (righe.length > 1)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                onPressed: () => setD(() => righe.removeAt(idx)),
                              ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ANNULLA')),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('SALVA TUTTE LE VOCI')),
            ],
          );
        },
      ),
    );

    if (ok != true || fornitoreCtrl.text.trim().isEmpty) return;
    final vociValide = righe.where((r) => r.descCtrl.text.trim().isNotEmpty).toList();
    if (vociValide.isEmpty) return;

    final mezzoObj = widget.mezzi.firstWhere((m) => '${m['targa']}' == targaSel, orElse: () => {});
    final dataStr = dataInt.toIso8601String().split('T').first;
    final gruppoId = '${targaSel}_${DateTime.now().millisecondsSinceEpoch}';

    final records = vociValide
        .map((r) => {
              'data_intervento': dataStr,
              'data_fattura': dataStr,
              'fornitore': fornitoreCtrl.text.trim().toUpperCase(),
              'numero_fattura': numFattCtrl.text.trim().toUpperCase(),
              'interventi': r.descCtrl.text.trim().toUpperCase(),
              'targa': targaSel,
              'mezzo': '${mezzoObj['modello'] ?? ''}',
              'assegnatario': '${mezzoObj['utilizzatore'] ?? ''}',
              'importo': double.tryParse(r.importoCtrl.text.replaceAll(',', '.')) ?? 0,
              'km_intervento': int.tryParse(kmCtrl.text.trim()),
              'categoria_spesa': r.categoria,
              'gruppo_fattura': gruppoId,
            })
        .toList();

    await Supabase.instance.client.from('automezzi_manutenzioni').insert(records);
    widget.onAggiorna();
  }
  @override
  Widget build(BuildContext context) {
    final filtrate = widget.manutenzioni.where((m) {
      if (filtroCategoria != 'TUTTE' && '${m['categoria_spesa']}' != filtroCategoria) return false;
      if (filtro.isNotEmpty) {
        final q = filtro.toLowerCase();
        final blob =
        '${m['targa']} ${m['fornitore']} ${m['interventi']} ${m['assegnatario']} ${m['numero_fattura']} ${m['km_intervento'] ?? ''}'
        .toLowerCase();

        if (!blob.contains(q)) return false;
      }
      return true;
    }).toList();

    final totaleFiltrato = filtrate.fold(
        0.0, (s, m) => s + (double.tryParse('${m['importo'] ?? 0}') ?? 0));

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Cerca Targa, Fornitore, Fattura, Intervento, Driver...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => filtro = v),
              ),
            ),
            const SizedBox(width: 10),
            DropdownButton<String>(
              value: filtroCategoria,
              items: const [
                DropdownMenuItem(value: 'TUTTE', child: Text('Tutte Categorie')),
                DropdownMenuItem(value: 'ORDINARIA', child: Text('Ordinaria')),
                DropdownMenuItem(value: 'STRAORDINARIA', child: Text('Straordinaria')),
                DropdownMenuItem(value: 'PNEUMATICI', child: Text('Pneumatici')),
                DropdownMenuItem(value: 'SINISTRO', child: Text('Sinistro')),
              ],
              onChanged: (v) => setState(() => filtroCategoria = v ?? 'TUTTE'),
            ),
            const SizedBox(width: 12),
            Chip(
              label: Text('Totale (${filtrate.length}): € ${totaleFiltrato.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              backgroundColor: Colors.teal.shade100,
            ),
            const SizedBox(width: 10),
            if (widget.puoScrivere)
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
                onPressed: apriDialogNuovaManutenzione,
                icon: const Icon(Icons.add),
                label: const Text('NUOVA FATTURA / MANUTENZIONE'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: TabellaFissaWeb(
            colonne: const [
              ColonnaTabella(titolo: 'DATA', larghezza: 105, chiaveSort: 'data_intervento'),
              ColonnaTabella(titolo: 'TARGA', larghezza: 95, chiaveSort: 'targa'),
              ColonnaTabella(titolo: 'MEZZO', larghezza: 115, chiaveSort: 'mezzo'),
              ColonnaTabella(titolo: 'ASSEGNATARIO', larghezza: 185, chiaveSort: 'assegnatario'),
              ColonnaTabella(titolo: 'FORNITORE', larghezza: 210, chiaveSort: 'fornitore'),
              ColonnaTabella(titolo: 'FATTURA', larghezza: 100, chiaveSort: 'numero_fattura'),
              ColonnaTabella(titolo: 'INTERVENTO', larghezza: 290, chiaveSort: 'interventi'),
              ColonnaTabella(titolo: 'KM', larghezza: 90, chiaveSort: 'km_intervento', numerica: true),

              ColonnaTabella(titolo: 'CATEGORIA', larghezza: 120, chiaveSort: 'categoria_spesa'),
              ColonnaTabella(
                  titolo: 'IMPORTO €', larghezza: 110, chiaveSort: 'importo', numerica: true),
            ],
            dati: filtrate,
            buildCelle: (m) => [
              Text('${m['data_intervento'] ?? '-'}', style: const TextStyle(fontSize: 12)),
              Text('${m['targa'] ?? '-'}',style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Text('${m['mezzo'] ?? '-'}', style: const TextStyle(fontSize: 12)),
              Text('${m['assegnatario'] ?? '-'}', style: const TextStyle(fontSize: 12)),
              Text('${m['fornitore'] ?? '-'}', style: const TextStyle(fontSize: 12)),
              Text('${m['numero_fattura'] ?? '-'}', style: const TextStyle(fontSize: 12)),
              Text('${m['interventi'] ?? '-'}', style: const TextStyle(fontSize: 12)),
              Text(m['km_intervento'] != null ? '${m['km_intervento']}' : '-', style: const TextStyle(fontSize: 12)),
              Text('${m['categoria_spesa'] ?? '-'}', style: const TextStyle(fontSize: 12)),
              Text('€ ${(double.tryParse('${m['importo'] ?? 0}') ?? 0).toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }
}
class ParcoBudgetTab extends StatefulWidget {
  final List<Map<String, dynamic>> mezzi;
  final List<Map<String, dynamic>> manutenzioni;
  final List<Map<String, dynamic>> rilevazioni;

  const ParcoBudgetTab({
    super.key,
    required this.mezzi,
    required this.manutenzioni,
    required this.rilevazioni,
  });

  @override
  State<ParcoBudgetTab> createState() => ParcoBudgetTabState();
}

class ParcoBudgetTabState extends State<ParcoBudgetTab> {
  int annoRiferimento = DateTime.now().year;
  double incrementoPerc = 5.0;

  @override
  Widget build(BuildContext context) {
    final fattore = 1 + (incrementoPerc / 100);
    double totConsuntivo = 0;
    double totBudget = 0;

    final righe = widget.mezzi.map((m) {
      final targa = '${m['targa']}';
      final bollo = double.tryParse('${m['costo_bollo'] ?? 0}') ?? 0;
      final ass = double.tryParse('${m['costo_assicurazione'] ?? 0}') ?? 0;
      final rentAnno = (double.tryParse('${m['canone_rent_mensile'] ?? 0}') ?? 0) * 12;

      final manAnno = widget.manutenzioni
          .where((x) =>
              '${x['targa']}' == targa &&
              '${x['data_intervento'] ?? ''}'.startsWith('$annoRiferimento'))
          .fold(0.0, (s, x) => s + (double.tryParse('${x['importo'] ?? 0}') ?? 0));

      final carbAnno = widget.rilevazioni
          .where((x) => '${x['targa']}' == targa && x['anno'] == annoRiferimento)
          .fold(0.0, (s, x) => s + (double.tryParse('${x['costo_rifornimento'] ?? 0}') ?? 0));

      final consuntivo = bollo + ass + rentAnno + manAnno + carbAnno;
      final budget = consuntivo * fattore;
      totConsuntivo += consuntivo;
      totBudget += budget;

      return <String, dynamic>{
        'targa': targa,
        'mezzo': '${m['marca'] ?? ''} ${m['modello'] ?? ''}',
        'filiale': '${m['filiale'] ?? '-'}',
        'fissi': bollo + ass + rentAnno,
        'manutenzioni': manAnno,
        'carburante': carbAnno,
        'consuntivo': consuntivo,
        'budget': budget,
      };
    }).toList();

    return Column(
      children: [
        Row(
          children: [
            const Text('Anno Consuntivo: ', style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<int>(
              value: annoRiferimento,
              items: [2024, 2025, 2026, 2027]
                  .map((a) => DropdownMenuItem(value: a, child: Text('$a')))
                  .toList(),
              onChanged: (v) => setState(() => annoRiferimento = v ?? annoRiferimento),
            ),
            const SizedBox(width: 20),
            const Text('Variazione Budget (%): '),
            SizedBox(
              width: 75,
              child: TextFormField(
                initialValue: '5',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                onChanged: (v) =>
                    setState(() => incrementoPerc = double.tryParse(v.replaceAll(',', '.')) ?? 0),
              ),
            ),
            const Spacer(),
            Chip(
              label: Text('Consuntivo $annoRiferimento: € ${totConsuntivo.toStringAsFixed(2)}'),
              backgroundColor: Colors.grey.shade200,
            ),
            const SizedBox(width: 8),
            Chip(
              label: Text('Budget ${annoRiferimento + 1}: € ${totBudget.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              backgroundColor: Colors.teal.shade100,
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () {
                final buf = StringBuffer(
                    'Targa;Mezzo;Filiale;Fissi;Manutenzioni;Carburante;Consuntivo;Budget\n');
                for (final r in righe) {
                  buf.writeln(
                      '${r['targa']};${r['mezzo']};${r['filiale']};${r['fissi']};${r['manutenzioni']};${r['carburante']};${r['consuntivo']};${r['budget']}');
                }
                Clipboard.setData(ClipboardData(text: buf.toString()));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Budget copiato in CSV per Excel!'),
                      backgroundColor: Colors.green),
                );
              },
              icon: const Icon(Icons.download),
              label: const Text('ESPORTA BUDGET CSV'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: TabellaFissaWeb(
            colonne: [
              const ColonnaTabella(titolo: 'TARGA', larghezza: 100, chiaveSort: 'targa'),
              const ColonnaTabella(titolo: 'MEZZO', larghezza: 160, chiaveSort: 'mezzo'),
              const ColonnaTabella(titolo: 'FILIALE', larghezza: 145, chiaveSort: 'filiale'),
              const ColonnaTabella(
                  titolo: 'FISSI (BOLLO/ASS/RENT)',
                  larghezza: 170,
                  chiaveSort: 'fissi',
                  numerica: true),
              const ColonnaTabella(
                  titolo: 'MANUTENZIONI',
                  larghezza: 135,
                  chiaveSort: 'manutenzioni',
                  numerica: true),
              const ColonnaTabella(
                  titolo: 'CARBURANTE / kWh',
                  larghezza: 150,
                  chiaveSort: 'carburante',
                  numerica: true),
              ColonnaTabella(
                  titolo: 'CONSUNTIVO $annoRiferimento',
                  larghezza: 155,
                  chiaveSort: 'consuntivo',
                  numerica: true),
              ColonnaTabella(
                  titolo: 'BUDGET ${annoRiferimento + 1}',
                  larghezza: 155,
                  chiaveSort: 'budget',
                  numerica: true),
            ],
            dati: righe,
            buildCelle: (r) => [
              Text('${r['targa']}', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('${r['mezzo']}'),
              Text('${r['filiale']}'),
              Text('€ ${(r['fissi'] as double).toStringAsFixed(2)}'),
              Text('€ ${(r['manutenzioni'] as double).toStringAsFixed(2)}'),
              Text('€ ${(r['carburante'] as double).toStringAsFixed(2)}'),
              Text('€ ${(r['consuntivo'] as double).toStringAsFixed(2)}'),
              Text('€ ${(r['budget'] as double).toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Color(0xFF075E54))),
            ],
          ),
        ),
      ],
    );
  }
}
