import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DashboardGraficiMezzi extends StatefulWidget {
  final List<Map<String, dynamic>> mezzi;
  const DashboardGraficiMezzi({super.key, required this.mezzi});

  @override
  State<DashboardGraficiMezzi> createState() => DashboardGraficiMezziState();
}

class DashboardGraficiMezziState extends State<DashboardGraficiMezzi> {
  static const List<String> nomiMesi = [
    'Gennaio',
    'Febbraio',
    'Marzo',
    'Aprile',
    'Maggio',
    'Giugno',
    'Luglio',
    'Agosto',
    'Settembre',
    'Ottobre',
    'Novembre',
    'Dicembre',
  ];

  bool loadingFlotta = true;
  int totaleMezzi = 0;
  int mezziAssegnati = 0;
  int mezziLiberi = 0;
  int elettriche = 0;
  int termiche = 0;
  int ibride = 0;
  double manutenzioniAnno = 0;
  double manutenzioniMese = 0;
  double budgetPrevistoAnno = 0;
  int scadenzeUrgenti = 0;
  int kmMancantiPeriodo = 0;
  int totaleDr31 = 0;

  int controlliEsercente = 0;
  int awpControllate = 0;
  int intervisteClienti = 0;
  int fondiCassaControllati = 0;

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

  String formattaEuro(double valore, {bool mostraSegno = false}) {
    final negativo = valore < 0;
    final parti = valore.abs().toStringAsFixed(2).split('.');
    final interi = parti[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (Match m) => '.',
    );
    final prefisso = negativo
        ? '- € '
        : mostraSegno && valore > 0
            ? '+ € '
            : '€ ';
    return '$prefisso$interi,${parti[1]}';
  }

  String formattaDelta(double speso, double budget) {
    if (budget <= 0) return '-';
    final deltaEuro = budget - speso;
    final deltaPerc = (deltaEuro / budget) * 100;
    final segnoPerc = deltaPerc > 0 ? '+' : '';
    return '${formattaEuro(deltaEuro, mostraSegno: true)} ($segnoPerc${deltaPerc.toStringAsFixed(1).replaceAll('.', ',')}%)';
  }

  Future<int> contaRigheTabella(List<String> possibiliNomi) async {
    final db = Supabase.instance.client;
    for (final nome in possibiliNomi) {
      try {
        final res = await db.from(nome).select('id');
        return List.from(res).length;
      } catch (_) {}
    }
    return 0;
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
      final resBudget = await db
          .from('automezzi_budget_annuale')
          .select('budget_previsto')
          .eq('anno', oggi.year)
          .maybeSingle();

      final cEsercente = await contaRigheTabella([
        'controllo_esercente',
        'controlli_esercente',
      ]);
      final cAwp = await contaRigheTabella([
        'controllo_awp',
        'controlli_awp',
      ]);
      final cInterviste = await contaRigheTabella([
        'intervista_dr15',
        'interviste_dr15',
        'controllo_dr15',
      ]);
      final cFondoCassa = await contaRigheTabella([
        'verifica_fondo_cassa',
        'fondo_cassa',
        'controllo_fondo_cassa',
      ]);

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

      double sommaAnno = 0;
      double sommaMese = 0;
      for (final r in List<Map<String, dynamic>>.from(resMan)) {
        final rawImp = '${r['importo'] ?? 0}'.replaceAll(',', '.');
        final imp = double.tryParse(rawImp) ?? 0;
        final dInt = DateTime.tryParse('${r['data_intervento'] ?? ''}');
        if (dInt != null && dInt.year == oggi.year) {
          sommaAnno += imp;
          if (dInt.month == oggi.month) {
            sommaMese += imp;
          }
        }
      }

      final budgetLetto =
          double.tryParse('${resBudget?['budget_previsto'] ?? 0}'.replaceAll(',', '.')) ?? 0;

      if (!mounted) return;
      setState(() {
        totaleMezzi = listaParco.length;
        mezziAssegnati = cAssegnati;
        mezziLiberi = cLiberi;
        elettriche = cElettriche;
        termiche = cTermiche;
        ibride = cIbride;
        manutenzioniAnno = sommaAnno;
        manutenzioniMese = sommaMese;
        budgetPrevistoAnno = budgetLetto;
        scadenzeUrgenti = cScadenze;
        kmMancantiPeriodo = cKmMancanti;
        totaleDr31 = List.from(resDr31).length;
        controlliEsercente = cEsercente;
        awpControllate = cAwp;
        intervisteClienti = cInterviste;
        fondiCassaControllati = cFondoCassa;
        loadingFlotta = false;
      });
    } catch (_) {
      if (mounted) setState(() => loadingFlotta = false);
    }
  }

  Future<void> modificaBudgetDialog() async {
    final annoCorrente = DateTime.now().year;
    final budgetCtrl = TextEditingController(
      text: budgetPrevistoAnno > 0 ? budgetPrevistoAnno.toStringAsFixed(2) : '',
    );

    final salva = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text('Budget Manutenzioni $annoCorrente'),
        content: SizedBox(
          width: 340,
          child: TextField(
            controller: budgetCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Importo budget annuale (€)',
              hintText: 'Es. 25000',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('ANNULLA'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('SALVA'),
          ),
        ],
      ),
    );

    if (salva != true) return;
    final testoPulito = budgetCtrl.text.trim().replaceAll('.', '').replaceAll(',', '.');
    final nuovoValore = double.tryParse(testoPulito);
    if (nuovoValore == null || nuovoValore < 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Inserisci un importo numerico valido'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      await Supabase.instance.client.from('automezzi_budget_annuale').upsert({
        'anno': annoCorrente,
        'budget_previsto': nuovoValore,
        'updated_at': DateTime.now().toIso8601String(),
      });
      if (!mounted) return;
      setState(() => budgetPrevistoAnno = nuovoValore);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Budget annuale aggiornato'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore salvataggio budget: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final oggi = DateTime.now();
    final nomeMese = nomiMesi[oggi.month - 1];
    final percElettriche = totaleMezzi == 0 ? 0.0 : elettriche / totaleMezzi;
    final budgetMensile = budgetPrevistoAnno / 12;
    final deltaAnno = budgetPrevistoAnno - manutenzioniAnno;
    final deltaMese = budgetMensile - manutenzioniMese;
    final percBudget = budgetPrevistoAnno <= 0
        ? 0.0
        : (manutenzioniAnno / budgetPrevistoAnno).clamp(0.0, 1.0);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Dashboard Analitica',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
),
),
IconButton(
tooltip: 'Aggiorna dati dashboard',
onPressed: caricaRiepilogoFlotta,
icon: const Icon(Icons.refresh),
),
],
),
const SizedBox(height: 14),
if (loadingFlotta)
const Padding(
padding: EdgeInsets.symmetric(vertical: 20),
child: LinearProgressIndicator(),
)
else ...[
Card(
clipBehavior: Clip.antiAlias,
child: ExpansionTile(
initiallyExpanded: true,
leading: const Icon(Icons.directions_car_filled, color: Colors.teal),
title: const Text(
'Dash analitica parco mezzi',
style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
),
childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
expandedCrossAxisAlignment: CrossAxisAlignment.start,
children: [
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
ConstrainedBox(
constraints: const BoxConstraints(maxWidth: 680),
child: Column(
children: [
Row(
children: [
Expanded(
child: kpiCard(
'Speso Anno ${oggi.year}',
formattaEuro(manutenzioniAnno),
Icons.build_circle,
Colors.deepOrange,
sottotitolo: 'Totale interventi ${oggi.year}',
larghezzaFissa: false,
),
),
const SizedBox(width: 16),
Expanded(
child: kpiCard(
'Speso $nomeMese',
formattaEuro(manutenzioniMese),
Icons.calendar_month,
Colors.orange.shade800,
sottotitolo: 'Interventi di $nomeMese ${oggi.year}',
larghezzaFissa: false,
),
),
],
),
const SizedBox(height: 12),
Row(
children: [
Expanded(
child: kpiCard(
'Budget Annuale ${oggi.year}',
formattaEuro(budgetPrevistoAnno),
Icons.account_balance_wallet,
Colors.indigo,
sottotitolo: 'Clicca la matita per inserirlo',
onModifica: modificaBudgetDialog,
larghezzaFissa: false,
),
),
const SizedBox(width: 16),
Expanded(
child: kpiCard(
'Budget Mensile (÷ 12)',
formattaEuro(budgetMensile),
Icons.calculate_outlined,
Colors.indigo.shade400,
sottotitolo: 'Quota mensile su 12 mesi',
larghezzaFissa: false,
),
),
],
),
const SizedBox(height: 12),
Row(
children: [
Expanded(
child: kpiCard(
'Delta Anno ${oggi.year}',
formattaDelta(manutenzioniAnno, budgetPrevistoAnno),
deltaAnno >= 0 ? Icons.trending_down : Icons.trending_up,
budgetPrevistoAnno <= 0
? Colors.grey
: deltaAnno >= 0
? Colors.green.shade700
: Colors.red,
sottotitolo: budgetPrevistoAnno <= 0
? 'Imposta prima il budget annuale'
: deltaAnno >= 0
? 'Disponibile rispetto al budget'
: 'Oltre il budget annuale',
larghezzaFissa: false,
dimensioneValore: 15,
),
),
const SizedBox(width: 16),
Expanded(
child: kpiCard(
'Delta $nomeMese',
formattaDelta(manutenzioniMese, budgetMensile),
deltaMese >= 0 ? Icons.trending_down : Icons.trending_up,
budgetMensile <= 0
? Colors.grey
: deltaMese >= 0
? Colors.green.shade700
: Colors.red,
sottotitolo: budgetMensile <= 0
? 'Imposta prima il budget annuale'
: deltaMese >= 0
? 'Disponibile rispetto alla quota mese'
: 'Oltre la quota mensile',
larghezzaFissa: false,
dimensioneValore: 15,
),
),
],
),
],
),
),
if (budgetPrevistoAnno > 0) ...[
const SizedBox(height: 16),
Card(
child: Padding(
padding: const EdgeInsets.all(20),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text(
'Andamento Budget Manutenzioni ${oggi.year}',
style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
Text(
'${formattaEuro(manutenzioniAnno)} / ${formattaEuro(budgetPrevistoAnno)}',
style: const TextStyle(fontWeight: FontWeight.w600),
),
],
),
const SizedBox(height: 8),
LinearProgressIndicator(
value: percBudget,
minHeight: 12,
borderRadius: BorderRadius.circular(6),
color: deltaAnno >= 0 ? Colors.teal : Colors.red,
backgroundColor: Colors.grey.shade200,
),
],
),
),
),
],
const SizedBox(height: 16),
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
),
),
const SizedBox(height: 16),
Card(
clipBehavior: Clip.antiAlias,
child: ExpansionTile(
initiallyExpanded: true,
leading: const Icon(Icons.fact_check, color: Colors.indigo),
title: const Text(
'Dashboard Controlli Operativi',
style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
),
childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
expandedCrossAxisAlignment: CrossAxisAlignment.start,
children: [
Wrap(
spacing: 16,
runSpacing: 16,
children: [
kpiCard(
'Controlli Esercente',
'$controlliEsercente',
Icons.storefront,
Colors.blue,
),
kpiCard(
'AWP Controllate',
'$awpControllate',
Icons.casino,
Colors.purple,
),
kpiCard(
'Interviste Clienti',
'$intervisteClienti',
Icons.star_rate,
Colors.orange.shade800,
),
kpiCard(
'Fondi Cassa Controllati',
'$fondiCassaControllati',
Icons.euro,
Colors.green.shade700,
),
],
),
],
),
),
],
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
VoidCallback? onModifica,
bool larghezzaFissa = true,
double dimensioneValore = 20,
}) {
final contenuto = Card(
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
fontSize: dimensioneValore,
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
if (onModifica != null)
IconButton(
tooltip: 'Modifica budget annuale',
icon: const Icon(Icons.edit, size: 18, color: Colors.indigo),
onPressed: onModifica,
),
],
),
),
);
return larghezzaFissa ? SizedBox(width: 270, child: contenuto) : contenuto;
}
}