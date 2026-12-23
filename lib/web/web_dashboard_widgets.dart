import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DashboardGraficiMezzi extends StatefulWidget {
  final List<Map<String, dynamic>> mezzi;
  const DashboardGraficiMezzi({super.key, required this.mezzi});

  @override
  State<DashboardGraficiMezzi> createState() => DashboardGraficiMezziState();
}

class DashboardGraficiMezziState extends State<DashboardGraficiMezzi> {
  bool loadingFlotta = true;
  int totaleMezzi = 0;
  int mezziAssegnati = 0;
  int mezziLiberi = 0;
  int elettriche = 0;
  int termiche = 0;
  int ibride = 0;
  double totaleManutenzioni = 0;
  double manutenzioniAnno = 0;
  int scadenzeUrgenti = 0;
  int kmMancantiPeriodo = 0;
  int totaleDr31 = 0;

  @override
  void initState() {
    super.initState();
    caricaRiepilogoFlotta();
  }

  ({int mese, int anno}) periodoRiferimento(DateTime oggi) {
    final int mese = oggi.day <= 2 ? (oggi.month == 1 ? 12 : oggi.month - 1) : oggi.month;
    final int anno = (oggi.day <= 2 && oggi.month == 1) ? oggi.year - 1 : oggi.year;
    return (mese: mese, anno: anno);
  }

  String formattaEuro(double valore) {
    final parti = valore.toStringAsFixed(2).split('.');
    final interi = parti[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (Match m) => '.',
    );
    return '€ $interi,${parti[1]}';
  }

  Future<void> caricaRiepilogoFlotta() async {
    setState(() => loadingFlotta = true);
    try {
      final db = Supabase.instance.client;
      final oggi = DateTime.now();
      final rif = periodoRiferimento(oggi);

      final resParco = await db.from('parco_automezzi').select();
      final resMan = await db
          .from('automezzi_manutenzioni')
          .select('importo, data_intervento');
      final resRil = await db
          .from('automezzi_rilevazioni_mensili')
          .select('targa')
          .eq('anno', rif.anno)
          .eq('mese', rif.mese);
      final resDr31 = await db.from('automezzi_dr31').select('id');

      final listaParco = List<Map<String, dynamic>>.from(resParco);
      final targheConKm = List<Map<String, dynamic>>.from(resRil)
          .map((r) => '${r['targa'] ?? ''}'.trim().toUpperCase())
          .toSet();

      int cAssegnati = 0;
      int cLiberi = 0;
      int cElettriche = 0;
      int cTermiche = 0;
      int cIbride = 0;
      int cScadenze = 0;
      int cKmMancanti = 0;

      for (final m in listaParco) {
        final targa = '${m['targa'] ?? ''}'.trim().toUpperCase();
        final util = '${m['utilizzatore'] ?? ''}'.trim().toUpperCase();
        final libero = util.isEmpty || util == 'NON ASSEGNATO';
        if (libero) {
          cLiberi++;
        } else {
          cAssegnati++;
          if (targa.isNotEmpty && !targheConKm.contains(targa)) {
            cKmMancanti++;
          }
        }

        final alim = '${m['alimentazione'] ?? ''}'.trim().toLowerCase();
        if (alim.contains('elettric')) {
          cElettriche++;
        } else if (alim.contains('ibrid')) {
          cIbride++;
        } else {
          cTermiche++;
        }

        for (final campo in [
          'scadenza_assicurazione',
          'scadenza_bollo',
          'scadenza_revisione',
        ]) {
          final d = DateTime.tryParse('${m[campo] ?? ''}');
          if (d != null && d.difference(oggi).inDays <= 30) {
            cScadenze++;
          }
        }
      }

      double sommaTot = 0;
      double sommaAnno = 0;
      for (final r in List<Map<String, dynamic>>.from(resMan)) {
        final rawImp = '${r['importo'] ?? 0}'.replaceAll(',', '.');
        final imp = double.tryParse(rawImp) ?? 0;
        sommaTot += imp;
        final dInt = DateTime.tryParse('${r['data_intervento'] ?? ''}');
        if (dInt != null && dInt.year == oggi.year) {
          sommaAnno += imp;
        }
      }

      if (!mounted) return;
      setState(() {
        totaleMezzi = listaParco.length;
        mezziAssegnati = cAssegnati;
        mezziLiberi = cLiberi;
        elettriche = cElettriche;
        termiche = cTermiche;
        ibride = cIbride;
        totaleManutenzioni = sommaTot;
        manutenzioniAnno = sommaAnno;
        scadenzeUrgenti = cScadenze;
        kmMancantiPeriodo = cKmMancanti;
        totaleDr31 = List.from(resDr31).length;
        loadingFlotta = false;
      });
    } catch (_) {
      if (mounted) setState(() => loadingFlotta = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totaleControlli = widget.mezzi.length;
    final conDanni = widget.mezzi
        .where((m) => (m['descrizione_danni_carrozzeria'] ?? '').toString().trim().isNotEmpty)
        .length;
    final spieAccese = widget.mezzi
        .where((m) => (m['spie_accese'] ?? '').toString().toLowerCase() == 'sì')
        .length;

    final Map<String, int> conteggioGomme = {};
    for (final m in widget.mezzi) {
      final tipo = (m['pneumatici'] ?? 'Non spec.').toString();
      conteggioGomme[tipo] = (conteggioGomme[tipo] ?? 0) + 1;
    }

    final percElettriche = totaleMezzi == 0 ? 0.0 : elettriche / totaleMezzi;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Dashboard Analitica • Parco Automezzi',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Aggiorna dati flotta',
                onPressed: caricaRiepilogoFlotta,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (loadingFlotta)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: LinearProgressIndicator(),
            )
          else ...[
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                kpiCard(
                  'Totale Mezzi',
                  '$totaleMezzi',
                  Icons.directions_car_filled,
                  Colors.teal,
                  sottotitolo: '$mezziAssegnati assegnati • $mezziLiberi liberi',
                ),
                kpiCard(
                  'Elettriche',
                  '$elettriche',
                  Icons.electric_car,
                  Colors.green.shade700,
                  sottotitolo: '${(percElettriche * 100).toStringAsFixed(0)}% della flotta',
                ),
                kpiCard(
                  'Termiche',
                  '$termiche',
                  Icons.local_gas_station,
                  Colors.blueGrey,
                  sottotitolo: ibride > 0 ? '+ $ibride ibride' : 'Diesel / Benzina / Gas',
                ),
                kpiCard(
                  'Speso Manutenzioni',
                  formattaEuro(totaleManutenzioni),
                  Icons.build_circle,
                  Colors.deepOrange,
                  sottotitolo: 'Anno ${DateTime.now().year}: ${formattaEuro(manutenzioniAnno)}',
                ),
                kpiCard(
                  'Scadenze ≤ 30 gg',
                  '$scadenzeUrgenti',
                  Icons.event_busy,
                  scadenzeUrgenti > 0 ? Colors.red : Colors.green,
                  sottotitolo: 'Assic., bollo e revisione',
                ),
                kpiCard(
                  'Km Mancanti Mese',
                  '$kmMancantiPeriodo',
                  Icons.speed,
                  kmMancantiPeriodo > 0 ? Colors.orange.shade800 : Colors.green,
                  sottotitolo: 'Su $mezziAssegnati mezzi assegnati',
                ),
                kpiCard(
                  'Verbali DR 31',
                  '$totaleDr31',
                  Icons.swap_horiz,
                  Colors.indigo,
                  sottotitolo: 'Passaggi mezzo archiviati',
                ),
              ],
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ripartizione Flotta: Elettriche vs Termiche',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Elettriche: $elettriche (${(percElettriche * 100).toStringAsFixed(0)}%)',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          ibride > 0
                              ? 'Termiche: $termiche • Ibride: $ibride'
                              : 'Termiche: $termiche',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: percElettriche,
                      minHeight: 12,
                      borderRadius: BorderRadius.circular(6),
                      color: Colors.green.shade600,
                      backgroundColor: Colors.blueGrey.shade100,
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 28),
          const Text(
            'Controlli Operativi App',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
const SizedBox(height: 12),
Wrap(
spacing: 16,
runSpacing: 16,
children: [
kpiCard(
'Controlli Totali',
'$totaleControlli',
Icons.assignment_turned_in,
Colors.indigo,
),
kpiCard(
'Con Danni Segnalati',
'$conDanni',
Icons.car_crash,
Colors.orange,
),
kpiCard(
'Spie Motore Accese',
'$spieAccese',
Icons.warning_amber,
Colors.red,
),
],
),
const SizedBox(height: 20),
Card(
child: Padding(
padding: const EdgeInsets.all(20),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Distribuzione Stato Pneumatici',
style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
),
const SizedBox(height: 16),
...conteggioGomme.entries.map((e) {
final perc = totaleControlli == 0 ? 0.0 : e.value / totaleControlli;
return Padding(
padding: const EdgeInsets.only(bottom: 12),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600)),
Text('${e.value} mezzi (${(perc * 100).toStringAsFixed(0)}%)'),
],
),
const SizedBox(height: 6),
LinearProgressIndicator(
value: perc,
minHeight: 12,
borderRadius: BorderRadius.circular(6),
color: Colors.indigo,
backgroundColor: Colors.indigo.shade50,
),
],
),
);
}),
],
),
),
),
],
),
);
}
Widget kpiCard(
String titolo,
String valore,
IconData icona,
Color colore, {
String? sottotitolo,
}) {
return SizedBox(
width: 260,
child: Card(
elevation: 2,
child: Padding(
padding: const EdgeInsets.all(16),
child: Row(
children: [
CircleAvatar(
backgroundColor: colore.withOpacity(0.15),
child: Icon(icona, color: colore),
),
const SizedBox(width: 12),
Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
valore,
overflow: TextOverflow.ellipsis,
style: TextStyle(
fontSize: 20,
fontWeight: FontWeight.bold,
color: colore,
),
),
Text(
titolo,
style: const TextStyle(fontSize: 13, color: Colors.black87),
),
if (sottotitolo != null)
Text(
sottotitolo,
style: const TextStyle(fontSize: 11, color: Colors.black54),
),
],
),
),
],
),
),
),
);
}
}