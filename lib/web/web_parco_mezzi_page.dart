import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'web_parco_manutenzioni_tab.dart';
import 'tabella_fissa_widget.dart';

class ParcoAutomezziPage extends StatefulWidget {
  final String sottoSezione;
  final bool puoScrivere;
  final bool isSuperAdmin;

  const ParcoAutomezziPage({
    super.key,
    required this.sottoSezione,
    required this.puoScrivere,
    required this.isSuperAdmin,
  });

  @override
  State<ParcoAutomezziPage> createState() => ParcoAutomezziPageState();
}

class ParcoAutomezziPageState extends State<ParcoAutomezziPage> {
  bool loading = true;

  List<Map<String, dynamic>> mezzi = [];
  List<Map<String, dynamic>> utenti = [];
  List<Map<String, dynamic>> storico = [];
  List<Map<String, dynamic>> rilevazioni = [];
  List<Map<String, dynamic>> manutenzioni = [];
  List<Map<String, dynamic>> controlliApp = [];

  String filtroTesto = '';
  String filtroFiliale = 'TUTTE';
  String filtroProprieta = 'TUTTE';
  int annoRilevazioni = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    caricaTutto();
  }

  Future<void> caricaTutto() async {
    setState(() => loading = true);
    try {
      final db = Supabase.instance.client;
      final resMezzi = await db.from('parco_automezzi').select().order('targa');
      final resUtenti = await db.from('utenti_autorizzazioni').select().order('nome_completo');
      final resStorico = await db
          .from('automezzi_storico_assegnazioni')
          .select()
          .order('data_inizio', ascending: false);
      final resRil = await db
          .from('automezzi_rilevazioni_mensili')
          .select()
          .order('anno', ascending: false)
          .order('mese', ascending: false);
      final resMan = await db
          .from('automezzi_manutenzioni')
          .select()
          .order('data_intervento', ascending: false);
      final resCtrl = await db
          .from('controllo_automezzo')
          .select('id, targa, km, driver, informazioni_cronologiche')
          .order('id', ascending: false)
          .limit(300);

      if (!mounted) return;
      setState(() {
        mezzi = List<Map<String, dynamic>>.from(resMezzi);
        utenti = List<Map<String, dynamic>>.from(resUtenti);
        storico = List<Map<String, dynamic>>.from(resStorico);
        rilevazioni = List<Map<String, dynamic>>.from(resRil);
        manutenzioni = List<Map<String, dynamic>>.from(resMan);
        controlliApp = List<Map<String, dynamic>>.from(resCtrl);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore caricamento flotta: $e'), backgroundColor: Colors.red),
      );
    }
  }

    String _cercaKm = '';
  bool _soloMancantiKm = false;

  ({int anno, int mese}) get _periodoControlloKm {
    final now = DateTime.now();
    final p = DateTime(now.year, now.month - 1);
    return (anno: p.year, mese: p.month);
  }

  int _kmDaRiga(Map<String, dynamic> x) {
    final v = x['km_attuali'] ?? x['km_fine_mese'];
    return v is num ? v.round() : (int.tryParse('$v') ?? 0);
  }

  int? _ultimoKmRilevato(String targa) {
    final t = targa.trim().toUpperCase();
    for (final x in rilevazioni) {
      if ('${x['targa'] ?? ''}'.trim().toUpperCase() != t) continue;
      final km = _kmDaRiga(x);
      if (km > 0) return km;
    }
    return null;
  }

  bool _haRilevazionePeriodo(String targa) {
    final t = targa.trim().toUpperCase();
    final p = _periodoControlloKm;
    return rilevazioni.any((x) =>
        '${x['targa'] ?? ''}'.trim().toUpperCase() == t &&
        int.tryParse('${x['anno']}') == p.anno &&
        int.tryParse('${x['mese']}') == p.mese &&
        _kmDaRiga(x) > 0);
  }

  List<Map<String, dynamic>> get soloDriver =>
    utenti.where((u) => u['is_driver'] == true).toList();

  String mansionePerUtente(String nome) {
    final n = nome.trim().toUpperCase();
    final trovato = utenti.firstWhere(
      (u) => '${u['nome_completo'] ?? ''}'.trim().toUpperCase() == n,
      orElse: () => {},
    );
    return '${trovato['mansione'] ?? ''}'.trim();
  }

  String telefonoPerUtente(String nome) {
    final n = nome.trim().toUpperCase();
    final trovato = utenti.firstWhere(
      (u) => '${u['nome_completo'] ?? ''}'.trim().toUpperCase() == n,
      orElse: () => {},
    );
    return '${trovato['telefono'] ?? ''}'.trim();
  }

  Widget badgeScadenza(dynamic dataStr) {
    if (dataStr == null || '$dataStr'.isEmpty) return const Text('-');
    final d = DateTime.tryParse('$dataStr');
    if (d == null) return Text('$dataStr');
    final giorni = d.difference(DateTime.now()).inDays;
    final testo =
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    Color col = Colors.green.shade100;
    if (giorni < 0) {
      col = Colors.red.shade200;
    } else if (giorni <= 30) {
      col = Colors.orange.shade200;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(6)),
      child: Text('$testo (${giorni}gg)', style: const TextStyle(fontSize: 11)),
    );
  }

  Future<void> apriDialogMezzo({Map<String, dynamic>? esistente}) async {
    final isEdit = esistente != null;
    final targaCtrl = TextEditingController(text: '${esistente?['targa'] ?? ''}');
    final marcaCtrl = TextEditingController(text: '${esistente?['marca'] ?? ''}');
    final modelloCtrl = TextEditingController(text: '${esistente?['modello'] ?? ''}');
    final filialeCtrl = TextEditingController(text: '${esistente?['filiale'] ?? ''}');
    final kmCtrl = TextEditingController(text: '${esistente?['km_attuali'] ?? 0}');
    final dkvCtrl = TextEditingController(text: '${esistente?['carta_carburante'] ?? ''}');
    final telepassCtrl = TextEditingController(text: '${esistente?['telepass'] ?? ''}');
    final kmRentCtrl = TextEditingController(text: '${esistente?['km_contrattuali_rent'] ?? 0}');
    final mesiRentCtrl = TextEditingController(text: '${esistente?['durata_mesi_rent'] ?? 48}');
    final noteCtrl = TextEditingController(text: '${esistente?['note'] ?? ''}');

    DateTime? scadRent = DateTime.tryParse('${esistente?['scadenza_rent'] ?? ''}');
    DateTime? scadAss = DateTime.tryParse('${esistente?['scadenza_assicurazione'] ?? ''}');
    DateTime? scadBollo = DateTime.tryParse('${esistente?['scadenza_bollo'] ?? ''}');
    DateTime? scadRev = DateTime.tryParse('${esistente?['scadenza_revisione'] ?? ''}');

    String alimentazione = '${esistente?['alimentazione'] ?? 'Diesel'}';
    String proprieta = '${esistente?['proprieta'] ?? 'ACQUISTO'}';
    if (proprieta == 'R.G.I.') proprieta = 'ACQUISTO';

    final vecchiaAssegnazione = '${esistente?['utilizzatore'] ?? ''}'.trim().toUpperCase();
    String utilizzatoreSel = vecchiaAssegnazione;

    final opzioniUtenti = <String>{
      if (utilizzatoreSel.isNotEmpty) utilizzatoreSel,
      'NON ASSEGNATO',
      'FILIALE DI PALERMO',
      'FILIALE DI CATANIA',
      'FILIALE DI RAGUSA',
      'FILIALE DI TRAPANI',
      'FILIALE DI ENNA',
      'FILIALE DI SALERNO',
      'FILIALE DI CAMPOBASSO',
      'FILIALE DI ROMA',
      ...utenti
          .map((u) => '${u['nome_completo'] ?? ''}'.trim().toUpperCase())
          .where((n) => n.isNotEmpty),
    }.toList();

    String testoData(DateTime? d) {
      if (d == null) return 'Seleziona data';
      return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    }

    Future<DateTime?> scegliData(BuildContext ctx, DateTime? iniziale) {
      return showDatePicker(
        context: ctx,
        initialDate: iniziale ?? DateTime.now(),
        firstDate: DateTime(2015),
        lastDate: DateTime(2040),
      );
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setD) => AlertDialog(
          title: Text(isEdit ? 'Modifica Mezzo ${esistente['targa']}' : 'Nuovo Automezzo'),
          content: SizedBox(
            width: 680,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: targaCtrl,
                          enabled: !isEdit,
                          decoration: const InputDecoration(
                            labelText: 'Targa *',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: marcaCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Marca',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: modelloCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Modello',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: opzioniUtenti.contains(utilizzatoreSel)
                              ? utilizzatoreSel
                              : opzioniUtenti.first,
                          decoration: const InputDecoration(
                            labelText: 'Utilizzatore / Driver (Storico automatico)',
                            border: OutlineInputBorder(),
                          ),
                          items: opzioniUtenti
                              .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                              .toList(),
                          onChanged: (String? v) => setD(() => utilizzatoreSel = v ?? ''),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: filialeCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Filiale',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: ['Diesel', 'Benzina/Gas', 'Benzina/Metano', 'Elettrico', 'Ibrido']
                                  .contains(alimentazione)
                              ? alimentazione
                              : 'Diesel',
                          decoration: const InputDecoration(
                            labelText: 'Alimentazione',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'Diesel', child: Text('Diesel')),
                            DropdownMenuItem(value: 'Benzina/Gas', child: Text('Benzina/Gas')),
                            DropdownMenuItem(
                              value: 'Benzina/Metano',
                              child: Text('Benzina/Metano'),
                            ),
                            DropdownMenuItem(value: 'Elettrico', child: Text('Elettrico')),
                            DropdownMenuItem(value: 'Ibrido', child: Text('Ibrido')),
                          ],
                          onChanged: (String? v) => setD(() => alimentazione = v ?? 'Diesel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: ['ACQUISTO', 'LEASING', 'RENT'].contains(proprieta)
                              ? proprieta
                              : 'ACQUISTO',
                          decoration: const InputDecoration(
                            labelText: 'Contratto / Proprietà',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'ACQUISTO', child: Text('Acquisto (R.G.I.)')),
                            DropdownMenuItem(value: 'LEASING', child: Text('Leasing')),
                            DropdownMenuItem(value: 'RENT', child: Text('Rent / Noleggio L.T.')),
                          ],
                          onChanged: (String? v) => setD(() => proprieta = v ?? 'ACQUISTO'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: kmCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Km Attuali',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final scelta = await scegliData(ctx, scadAss);
                            if (scelta != null) setD(() => scadAss = scelta);
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Scad. Assicurazione',
                              border: OutlineInputBorder(),
                              suffixIcon: Icon(Icons.calendar_today, size: 18),
                            ),
                            child: Text(testoData(scadAss)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
onTap: () async {
final scelta = await scegliData(ctx, scadBollo);
if (scelta != null) setD(() => scadBollo = scelta);
},
child: InputDecorator(
decoration: const InputDecoration(
labelText: 'Scad. Bollo',
border: OutlineInputBorder(),
suffixIcon: Icon(Icons.calendar_today, size: 18),
),
child: Text(testoData(scadBollo)),
),
),
),
const SizedBox(width: 10),
Expanded(
child: InkWell(
onTap: () async {
final scelta = await scegliData(ctx, scadRev);
if (scelta != null) setD(() => scadRev = scelta);
},
child: InputDecorator(
decoration: const InputDecoration(
labelText: 'Scad. Revisione',
border: OutlineInputBorder(),
suffixIcon: Icon(Icons.calendar_today, size: 18),
),
child: Text(testoData(scadRev)),
),
),
),
],
),
if (proprieta == 'RENT' || proprieta == 'LEASING') ...[
const SizedBox(height: 10),
Row(
children: [
Expanded(
child: TextField(
controller: kmRentCtrl,
keyboardType: TextInputType.number,
decoration: const InputDecoration(
labelText: 'Km Contrattuali Rent',
border: OutlineInputBorder(),
),
),
),
const SizedBox(width: 10),
Expanded(
child: TextField(
controller: mesiRentCtrl,
keyboardType: TextInputType.number,
decoration: const InputDecoration(
labelText: 'Durata Mesi Rent',
border: OutlineInputBorder(),
),
),
),
const SizedBox(width: 10),
Expanded(
child: InkWell(
onTap: () async {
final scelta = await scegliData(ctx, scadRent);
if (scelta != null) setD(() => scadRent = scelta);
},
child: InputDecorator(
decoration: const InputDecoration(
labelText: 'Scadenza Rent',
border: OutlineInputBorder(),
suffixIcon: Icon(Icons.calendar_today, size: 18),
),
child: Text(testoData(scadRent)),
),
),
),
],
),
],
const SizedBox(height: 10),
Row(
children: [
Expanded(
child: TextField(
controller: dkvCtrl,
decoration: const InputDecoration(
labelText: 'Carta Carburante DKV',
border: OutlineInputBorder(),
),
),
),
const SizedBox(width: 10),
Expanded(
child: TextField(
controller: telepassCtrl,
decoration: const InputDecoration(
labelText: 'Telepass',
border: OutlineInputBorder(),
),
),
),
],
),
const SizedBox(height: 10),
TextField(
controller: noteCtrl,
maxLines: 2,
decoration: const InputDecoration(
labelText: 'Note',
border: OutlineInputBorder(),
),
),
],
),
),
),
actions: [
TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ANNULLA')),
FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('SALVA')),
],
),
),
);
if (ok != true) return;
final targa = targaCtrl.text.trim().toUpperCase();
if (targa.isEmpty) return;
final kmNuovi = int.tryParse(kmCtrl.text.trim()) ?? 0;
final mansioneAuto = mansionePerUtente(utilizzatoreSel);
final payload = {
'targa': targa,
'marca': marcaCtrl.text.trim().toUpperCase(),
'modello': modelloCtrl.text.trim().toUpperCase(),
'filiale': filialeCtrl.text.trim().toUpperCase(),
'utilizzatore': utilizzatoreSel,
if (mansioneAuto.isNotEmpty) 'mansione': mansioneAuto,
'alimentazione': alimentazione,
'proprieta': proprieta == 'ACQUISTO' ? 'R.G.I.' : proprieta,
'km_attuali': kmNuovi,
'km_contrattuali_rent': int.tryParse(kmRentCtrl.text.trim()) ?? 0,
'durata_mesi_rent': int.tryParse(mesiRentCtrl.text.trim()) ?? 48,
'scadenza_rent': scadRent?.toIso8601String().split('T').first,
'scadenza_assicurazione': scadAss?.toIso8601String().split('T').first,
'scadenza_bollo': scadBollo?.toIso8601String().split('T').first,
'scadenza_revisione': scadRev?.toIso8601String().split('T').first,
'carta_carburante': dkvCtrl.text.trim(),
'telepass': telepassCtrl.text.trim(),
'note': noteCtrl.text.trim(),
};
final db = Supabase.instance.client;
if (isEdit) {
await db.from('parco_automezzi').update(payload).eq('id', esistente['id']);
if (utilizzatoreSel != vecchiaAssegnazione) {
final oggi = DateTime.now().toIso8601String().split('T').first;
await db
.from('automezzi_storico_assegnazioni')
.update({'data_fine': oggi, 'km_fine': kmNuovi})
.eq('targa', targa)
.isFilter('data_fine', null);
await db.from('automezzi_storico_assegnazioni').insert({
'targa': targa,
'utilizzatore': utilizzatoreSel,
'data_inizio': oggi,
'km_inizio': kmNuovi,
'note': 'Cambio assegnatario da Portale Web',
});
}
} else {
await db.from('parco_automezzi').insert(payload);
await db.from('automezzi_storico_assegnazioni').insert({
'targa': targa,
'utilizzatore': utilizzatoreSel,
'data_inizio': DateTime.now().toIso8601String().split('T').first,
'km_inizio': kmNuovi,
'note': 'Inserimento nuovo mezzo',
});
}
caricaTutto();
}
Future<void> apriDialogRilevazioneMensile() async {
    if (mezzi.isEmpty) return;
    String targaSel = '${mezzi.first['targa']}';
    int meseSel = DateTime.now().month;
    final kmFineCtrl = TextEditingController();
    final litriCtrl = TextEditingController(text: '0');
    final kwhCtrl = TextEditingController(text: '0');
    final costoCtrl = TextEditingController(text: '0');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final mezzoObj = mezzi.firstWhere((m) => '${m['targa']}' == targaSel, orElse: () => {});
          final isElettrico = '${mezzoObj['alimentazione']}'.toUpperCase().contains('ELETTR');
          return AlertDialog(
            title: Text('Nuova Rilevazione Mensile ($annoRilevazioni)'),
            content: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: targaSel,
                    decoration: const InputDecoration(
                        labelText: 'Automezzo (Targa)', border: OutlineInputBorder()),
                    items: mezzi
                        .map((m) => DropdownMenuItem(
                              value: '${m['targa']}',
                              child: Text('${m['targa']} • ${m['modello']} (${m['utilizzatore']})',
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setD(() => targaSel = v ?? targaSel),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    value: meseSel,
                    decoration:
                        const InputDecoration(labelText: 'Mese', border: OutlineInputBorder()),
                    items: List.generate(
                      12,
                      (i) => DropdownMenuItem(value: i + 1, child: Text('Mese ${i + 1}')),
                    ),
                    onChanged: (v) => setD(() => meseSel = v ?? meseSel),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: kmFineCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Km Fine Mese * (Attuali: ${mezzoObj['km_attuali'] ?? 0})',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: isElettrico ? kwhCtrl : litriCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isElettrico ? 'Consumo Elettrico (kWh)' : 'Carburante (Litri)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: costoCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Spesa Rifornimento / Ricarica (€)',
                        border: OutlineInputBorder()),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ANNULLA')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('SALVA')),
            ],
          );
        },
      ),
    );

    if (ok != true) return;
    final kmFine = int.tryParse(kmFineCtrl.text.trim()) ?? 0;
    if (kmFine <= 0) return;

    final mezzoObj = mezzi.firstWhere((m) => '${m['targa']}' == targaSel, orElse: () => {});
    final kmPrec = int.tryParse('${mezzoObj['km_attuali'] ?? 0}') ?? 0;
    final kmPercorsi = kmFine > kmPrec ? (kmFine - kmPrec) : 0;
    final driverAttuale = '${mezzoObj['utilizzatore'] ?? ''}';

    final db = Supabase.instance.client;
    await db.from('automezzi_rilevazioni_mensili').upsert({
      'targa': targaSel,
      'utilizzatore': driverAttuale,
      'anno': annoRilevazioni,
      'mese': meseSel,
      'km_fine_mese': kmFine,
      'km_percorsi_mese': kmPercorsi,
      'litri_carburante': double.tryParse(litriCtrl.text.replaceAll(',', '.')) ?? 0,
      'kwh_elettrico': double.tryParse(kwhCtrl.text.replaceAll(',', '.')) ?? 0,
      'costo_rifornimento': double.tryParse(costoCtrl.text.replaceAll(',', '.')) ?? 0,
    }, onConflict: 'targa,anno,mese');

    if (kmFine > kmPrec) {
      await db.from('parco_automezzi').update({
        'km_attuali': kmFine,
        'data_rilevazione_km': DateTime.now().toIso8601String().split('T').first,
      }).eq('targa', targaSel);
    }
    caricaTutto();
  }
   @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());

    final titoli = {
      'anagrafica': 'Anagrafica Automezzi (${mezzi.length})',
      'assegnazioni': 'Assegnazioni & Storico Driver',
      'km': 'Rilevazioni Km, Proiezione Rent & Consumi Elettrico',
      'manutenzioni': 'Manutenzioni & Fatture (${manutenzioni.length})',
      'budget': 'Riepilogo Costi & Budget Flotta',
    };

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.local_shipping, color: Color(0xFF075E54), size: 28),
              const SizedBox(width: 10),
              Text('Automezzi • ${titoli[widget.sottoSezione] ?? ''}',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const Spacer(),
              IconButton(icon: const Icon(Icons.refresh), onPressed: caricaTutto),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: widget.sottoSezione == 'assegnazioni'
                ? buildTabAssegnazioni()
                : widget.sottoSezione == 'km'
                    ? buildTabRilevazioni()
                    : widget.sottoSezione == 'manutenzioni'
                        ? ParcoManutenzioniTab(
                            mezzi: mezzi,
                            utenti: utenti,
                            manutenzioni: manutenzioni,
                            puoScrivere: widget.puoScrivere,
                            onAggiorna: caricaTutto,
                          )
                        : widget.sottoSezione == 'budget'
                            ? ParcoBudgetTab(
                                mezzi: mezzi,
                                manutenzioni: manutenzioni,
                                rilevazioni: rilevazioni,
                              )
                            : buildTabAnagrafica(),
          ),
        ],
      ),
    );
  }

  Widget buildTabAnagrafica() {
    final filiali = <String>{
      'TUTTE',
      ...mezzi.map((m) => '${m['filiale'] ?? ''}').where((f) => f.isNotEmpty),
    }.toList();

    final mezziFiltrati = mezzi.where((m) {
      if (filtroFiliale != 'TUTTE' && '${m['filiale']}' != filtroFiliale) return false;
      if (filtroProprieta != 'TUTTE' && '${m['proprieta']}' != filtroProprieta) return false;
      if (filtroTesto.isNotEmpty) {
        final q = filtroTesto.toLowerCase();
        final blob =
            '${m['targa']} ${m['marca']} ${m['modello']} ${m['utilizzatore']} ${m['alimentazione']}'
                .toLowerCase();
        if (!blob.contains(q)) return false;
      }
      return true;
    }).toList();

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Cerca Targa, Modello, Driver, Alimentazione...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => filtroTesto = v),
              ),
            ),
            const SizedBox(width: 10),
            DropdownButton<String>(
              value: filtroFiliale,
              items: filiali.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
              onChanged: (v) => setState(() => filtroFiliale = v ?? 'TUTTE'),
            ),
            const SizedBox(width: 10),
            DropdownButton<String>(
              value: filtroProprieta,
              items: const [
                DropdownMenuItem(value: 'TUTTE', child: Text('Tutte Formule')),
                DropdownMenuItem(value: 'R.G.I.', child: Text('Acquisto (R.G.I.)')),
                DropdownMenuItem(value: 'LEASING', child: Text('Leasing')),
                DropdownMenuItem(value: 'RENT', child: Text('Rent')),
              ],
              onChanged: (v) => setState(() => filtroProprieta = v ?? 'TUTTE'),
            ),
            const SizedBox(width: 10),
            if (widget.puoScrivere)
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
                onPressed: () => apriDialogMezzo(),
                icon: const Icon(Icons.add),
                label: const Text('NUOVO MEZZO'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
                    child: TabellaFissaWeb(
            colonne: const [
              ColonnaTabella(titolo: 'TARGA', larghezza: 95, chiaveSort: 'targa'),
              ColonnaTabella(titolo: 'MARCA', larghezza: 120, chiaveSort: 'marca'),
              ColonnaTabella(titolo: 'MODELLO', larghezza: 145, chiaveSort: 'modello'),
              ColonnaTabella(titolo: 'ALIM.', larghezza: 105, chiaveSort: 'alimentazione'),
              ColonnaTabella(titolo: 'FORMULA', larghezza: 95, chiaveSort: 'proprieta'),
              ColonnaTabella(titolo: 'DRIVER ATTUALE', larghezza: 195, chiaveSort: 'utilizzatore'),
              ColonnaTabella(titolo: 'FILIALE', larghezza: 135, chiaveSort: 'filiale'),
              ColonnaTabella(
                  titolo: 'KM', larghezza: 90, chiaveSort: 'km_attuali', numerica: true),
              ColonnaTabella(
                  titolo: 'SCAD. ASS.', larghezza: 135, chiaveSort: 'scadenza_assicurazione'),
              ColonnaTabella(titolo: 'SCAD. BOLLO', larghezza: 135, chiaveSort: 'scadenza_bollo'),
              ColonnaTabella(
                  titolo: 'SCAD. REV.', larghezza: 135, chiaveSort: 'scadenza_revisione'),
              ColonnaTabella(titolo: 'MODIFICA', larghezza: 75, chiaveSort: ''),
            ],
            dati: mezziFiltrati,
            buildCelle: (m) => [
              Text('${m['targa']}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Text('${m['marca'] ?? '-'}', style: const TextStyle(fontSize: 12)),
              Text('${m['modello'] ?? '-'}', style: const TextStyle(fontSize: 12)),
              Text('${m['alimentazione'] ?? '-'}', style: const TextStyle(fontSize: 12)),
              Text('${m['proprieta'] == 'R.G.I.' ? 'ACQUISTO' : m['proprieta']}',
                  style: const TextStyle(fontSize: 12)),
              Text('${m['utilizzatore'] ?? '-'}', style: const TextStyle(fontSize: 12)),
              Text('${m['filiale'] ?? '-'}', style: const TextStyle(fontSize: 12)),
              Text('${m['km_attuali'] ?? 0}', style: const TextStyle(fontSize: 12)),
              badgeScadenza(m['scadenza_assicurazione']),
              badgeScadenza(m['scadenza_bollo']),
              badgeScadenza(m['scadenza_revisione']),
              widget.puoScrivere
                  ? IconButton(
                      icon: const Icon(Icons.edit, color: Colors.teal, size: 19),
                      onPressed: () => apriDialogMezzo(esistente: m),
                    )
                  : const Text('-'),
            ],
          ),
        ),
      ],
    );
  }


  Widget buildTabAssegnazioni() {
    final filtrati = storico.where((s) {
      if (filtroTesto.isEmpty) return true;
      final q = filtroTesto.toLowerCase();
      return '${s['targa']} ${s['utilizzatore']}'.toLowerCase().contains(q);
    }).toList();

        return Column(
      children: [
        TextField(
          decoration: const InputDecoration(
            hintText: 'Cerca Targa o Nome Driver nello storico assegnazioni...',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => setState(() => filtroTesto = v),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: TabellaFissaWeb(
            coloreHeader: const Color(0xFFE8EAF6),
            colonne: const [
              ColonnaTabella(titolo: 'TARGA', larghezza: 95, chiaveSort: 'targa'),
              ColonnaTabella(titolo: 'MARCA', larghezza: 115, chiaveSort: ''),
              ColonnaTabella(titolo: 'MODELLO', larghezza: 140, chiaveSort: ''),
              ColonnaTabella(
                  titolo: 'DRIVER / UTILIZZATORE', larghezza: 210, chiaveSort: 'utilizzatore'),
              ColonnaTabella(titolo: 'MANSIONE / TEL', larghezza: 170, chiaveSort: ''),
              ColonnaTabella(titolo: 'DATA INIZIO', larghezza: 115, chiaveSort: 'data_inizio'),
              ColonnaTabella(titolo: 'DATA FINE', larghezza: 115, chiaveSort: 'data_fine'),
              ColonnaTabella(
                  titolo: 'KM INIZIO', larghezza: 95, chiaveSort: 'km_inizio', numerica: true),
              ColonnaTabella(titolo: 'STATO', larghezza: 95, chiaveSort: 'data_fine'),
              ColonnaTabella(titolo: 'CAMBIA DRIVER', larghezza: 115, chiaveSort: ''),
            ],
            dati: filtrati,
            buildCelle: (s) {
              final uNome = '${s['utilizzatore'] ?? '-'}';
              final mans = mansionePerUtente(uNome);
              final tel = telefonoPerUtente(uNome);
              final inCorso = s['data_fine'] == null;
              final mezzoObj =
                  mezzi.firstWhere((m) => '${m['targa']}' == '${s['targa']}', orElse: () => {});
              return [
                Text('${s['targa']}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                Text('${mezzoObj['marca'] ?? '-'}', style: const TextStyle(fontSize: 12)),
                Text('${mezzoObj['modello'] ?? '-'}', style: const TextStyle(fontSize: 12)),
                Text(uNome, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                Text('$mans ${tel.isNotEmpty ? '• $tel' : ''}',
                    style: const TextStyle(fontSize: 12)),
                Text('${s['data_inizio'] ?? '-'}', style: const TextStyle(fontSize: 12)),
                Text(inCorso ? 'IN CORSO' : '${s['data_fine']}',
                    style: const TextStyle(fontSize: 12)),
                Text('${s['km_inizio'] ?? 0} → ${s['km_fine'] ?? '-'}',
                    style: const TextStyle(fontSize: 12)),
                Chip(
                  label: Text(inCorso ? 'Attuale' : 'Storico',
                      style: const TextStyle(fontSize: 11)),
                  backgroundColor: inCorso ? Colors.green.shade100 : Colors.grey.shade200,
                ),
                inCorso && widget.puoScrivere && mezzoObj.isNotEmpty
                    ? TextButton.icon(
                        onPressed: () => apriDialogMezzo(esistente: mezzoObj),
                        icon: const Icon(Icons.swap_horiz, size: 17),
                        label: const Text('Cambia', style: TextStyle(fontSize: 12)),
                      )
                    : const Text('-'),
              ];
            },

),
),
],
);
}
Widget buildTabRilevazioni() {
final righeCalcolate = mezzi.map((m) {
final targa = '${m['targa']}';
final driver = '${m['utilizzatore'] ?? '-'}';
final kmDb = int.tryParse('${m['km_attuali'] ?? 0}') ?? 0;
// Media Km/Mese calcolata sulle rilevazioni del driver attuale (segue il driver!)
final rilDriver = rilevazioni
.where((r) =>
'${r['utilizzatore'] ?? ''}'.trim().toUpperCase() == driver.trim().toUpperCase() &&
r['anno'] == annoRilevazioni)
.toList();
final totKmDriver = rilDriver.fold(
0, (s, r) => s + (int.tryParse('${r['km_percorsi_mese'] ?? 0}') ?? 0));
final mediaDriver = rilDriver.isNotEmpty
? (totKmDriver / rilDriver.length).round()
: (int.tryParse('${m['media_km_storica'] ?? 0}') ?? 0);
// Proiezione Rent a Scadenza
final kmContratto = int.tryParse('${m['km_contrattuali_rent'] ?? 0}') ?? 0;
final scadRent = DateTime.tryParse('${m['scadenza_rent'] ?? ''}');
int mesiResidui = 0;
if (scadRent != null && scadRent.isAfter(DateTime.now())) {
mesiResidui = (scadRent.difference(DateTime.now()).inDays / 30.43).round();
}
      final proiezioneFinale = (kmContratto > 0 && mediaDriver > 0 && mesiResidui > 0)
          ? (kmDb + (mediaDriver * mesiResidui))
          : 0;

final deltaRent = kmContratto > 0 && proiezioneFinale > 0 ? (proiezioneFinale - kmContratto) : 0;
// Consumi anno del mezzo
final rilMezzo = rilevazioni
.where((r) => '${r['targa']}' == targa && r['anno'] == annoRilevazioni)
.toList();
final totLitri = rilMezzo.fold(
0.0, (s, r) => s + (double.tryParse('${r['litri_carburante'] ?? 0}') ?? 0));
final totKwh = rilMezzo.fold(
0.0, (s, r) => s + (double.tryParse('${r['kwh_elettrico'] ?? 0}') ?? 0));
final ultimoCtrl = controlliApp.firstWhere(
(c) => '${c['targa']}'.replaceAll(' ', '').toUpperCase() == targa,
orElse: () => {},
);
final kmApp = int.tryParse('${ultimoCtrl['km'] ?? 0}') ?? 0;
return <String, dynamic>{
'targa': targa,
'driver': driver,
'alimentazione': '${m['alimentazione'] ?? '-'}',
'km_attuali': kmDb,
'media_driver': mediaDriver,
'km_contratto': kmContratto,
'mesi_residui': mesiResidui,
'proiezione': proiezioneFinale,
'delta_rent': deltaRent,
'consumi': totKwh > 0 ? '${totKwh.toStringAsFixed(1)} kWh' : '${totLitri.toStringAsFixed(1)} L',
'km_app': kmApp,
'ha_app': ultimoCtrl.isNotEmpty,
};
}).toList();

final pKm = _periodoControlloKm;
    final etichettaPeriodo = '${pKm.mese.toString().padLeft(2, '0')}/${pKm.anno}';
    final righeArricchite = righeCalcolate.map((r) {
      final t = '${r['targa'] ?? ''}';
      final kmRil = _ultimoKmRilevato(t);
      final okMese = _haRilevazionePeriodo(t);
      return {
        ...r,
        'km_attuali': kmRil ?? (r['km_attuali'] as int),
        'ril_ok': okMese ? 1 : 0,
      };
    }).toList();
    final nMancanti = righeArricchite.where((r) => r['ril_ok'] == 0).length;
    final q = _cercaKm.trim().toLowerCase();
    final righeVisibili = righeArricchite.where((r) {
      if (_soloMancantiKm && r['ril_ok'] == 1) return false;
      if (q.isEmpty) return true;
      return '${r['targa']} ${r['driver']}'.toLowerCase().contains(q);
    }).toList();
return Column(
children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Rilevazioni Mensili Anno $annoRilevazioni & Proiezione Rent',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(
              width: 220,
              height: 36,
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Cerca targa o driver...',
                  prefixIcon: Icon(Icons.search, size: 18),
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => _cercaKm = v),
              ),
            ),
            FilterChip(
              selected: _soloMancantiKm,
              label: Text('Mancanti $etichettaPeriodo: $nMancanti'),
              onSelected: (v) => setState(() => _soloMancantiKm = v),
            ),
            if (widget.puoScrivere)
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
                onPressed: apriDialogRilevazioneMensile,
                icon: const Icon(Icons.add_chart),
                label: const Text('INSERISCI RILEVAZIONE MESE'),
              ),
          ],
        ),

const SizedBox(height: 12),
Expanded(
child: TabellaFissaWeb(
colonne: const [
ColonnaTabella(titolo: 'TARGA', larghezza: 95, chiaveSort: 'targa'),
ColonnaTabella(titolo: 'DRIVER ATTUALE', larghezza: 185, chiaveSort: 'driver'),
ColonnaTabella(
titolo: 'KM ATTUALI', larghezza: 105, chiaveSort: 'km_attuali', numerica: true),
                ColonnaTabella(titolo: 'RILEV. MESE', larghezza: 105, chiaveSort: 'ril_ok'),

ColonnaTabella(
titolo: 'MEDIA DRIVER',
larghezza: 125,
chiaveSort: 'media_driver',
numerica: true),
ColonnaTabella(
titolo: 'TETTO RENT',
larghezza: 115,
chiaveSort: 'km_contratto',
numerica: true),
ColonnaTabella(
titolo: 'PROIEZIONE SCAD.',
larghezza: 145,
chiaveSort: 'proiezione',
numerica: true),
ColonnaTabella(
titolo: 'ESITO RENT', larghezza: 155, chiaveSort: 'delta_rent', numerica: true),
ColonnaTabella(titolo: 'CONSUMI ANNO', larghezza: 115, chiaveSort: 'consumi'),
ColonnaTabella(
titolo: 'CONGRUITÀ APP', larghezza: 155, chiaveSort: 'km_app', numerica: true),
],
 dati: righeVisibili,

buildCelle: (r) {
final kmContratto = r['km_contratto'] as int;
final proiezione = r['proiezione'] as int;
final delta = r['delta_rent'] as int;
final sfora = delta > 0;
final kmApp = r['km_app'] as int;
final kmDb = r['km_attuali'] as int;
final incongruente = kmApp > 0 && (kmApp - kmDb).abs() > 5000;
return [
Text('${r['targa']}',
style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
Text('${r['driver']}', style: const TextStyle(fontSize: 12)),
Text('$kmDb', style: const TextStyle(fontSize: 12)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: r['ril_ok'] == 1
                          ? Colors.green.shade100
                          : Colors.orange.shade200,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      r['ril_ok'] == 1 ? 'OK $etichettaPeriodo' : 'MANCA',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),

Text((r['media_driver'] as int) > 0 ? '${r['media_driver']} km/m' : '-',
style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
Text(kmContratto > 0 ? '$kmContratto km' : '-',
style: const TextStyle(fontSize: 12)),
Text(
proiezione > 0
? '$proiezione km (${r['mesi_residui']}m)'
: '-',
style: const TextStyle(fontSize: 12)),
kmContratto == 0
? const Text('-')
: proiezione == 0
? const Text('Inserisci scad. Rent',
style: TextStyle(fontSize: 11, color: Colors.grey))
: Container(
padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
decoration: BoxDecoration(
color: sfora ? Colors.red.shade200 : Colors.green.shade100,
borderRadius: BorderRadius.circular(6),
),
child: Text(
sfora ? 'SFORA (+$delta)' : 'RIENTRA ($delta)',
style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
),
),
Text('${r['consumi']}', style: const TextStyle(fontSize: 12)),
!(r['ha_app'] as bool)
? const Text('Nessun verbale',
style: TextStyle(fontSize: 11, color: Colors.grey))
: Container(
padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
decoration: BoxDecoration(
color: incongruente ? Colors.orange.shade200 : Colors.green.shade100,
borderRadius: BorderRadius.circular(6),
),
child: Text(
incongruente ? 'Verifica ($kmApp)' : 'OK ($kmApp)',
style: const TextStyle(fontSize: 11),
),
),
];
},
),
),
],
);
}
}