import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GestioneNonConformitaWeb extends StatefulWidget {
  final String nomeAdmin;
  const GestioneNonConformitaWeb({super.key, required this.nomeAdmin});

  @override
  State<GestioneNonConformitaWeb> createState() => GestioneNonConformitaWebState();
}

class GestioneNonConformitaWebState extends State<GestioneNonConformitaWeb> {
  List<Map<String, dynamic>> elenco = List<Map<String, dynamic>>.empty();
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

  bool isNonChiusa(Map<String, dynamic> r) {
    final s = '${r['stato'] ?? ''}'.toUpperCase();
    return s == 'APERTA' || s == 'LAVORATA_NON_CHIUSA';
  }

  Future<void> chiudiManualmente(Map<String, dynamic> nc) async {
    final noteCtrl = TextEditingController(
      text: '${nc['note_risoluzione'] ?? ''}'.trim(),
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text('Chiudi Non Conformità #${nc['id']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List<Widget>.of(<Widget>[
            Text('Modulo: ${nc['origine_modulo']}'),
            Text(
              'Anomalia: ${nc['descrizione_anomalia']}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Note risoluzione intervento',
                border: OutlineInputBorder(),
              ),
            ),
          ]),
        ),
        actions: List<Widget>.of(<Widget>[
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('CHIUDI NC')),
        ]),
      ),
    );
    if (ok != true) return;

    await Supabase.instance.client.from('non_conformita').update(<String, dynamic>{
      'stato': 'CHIUSA',
      'data_chiusura': DateTime.now().toIso8601String(),
      'chiusa_da': widget.nomeAdmin,
      'note_risoluzione': noteCtrl.text.trim(),
    }).eq('id', nc['id']);
    carica();
  }

  int contaAperteModulo(String mod) =>
      elenco.where((r) => '${r['origine_modulo']}' == mod && isNonChiusa(r)).length;

  @override
  Widget build(BuildContext context) {
    final Set<String> filiali = Set<String>.of(<String>{'TUTTE'});
    for (final r in elenco) {
      final f = '${r['filiale'] ?? ''}'.trim();
      if (f.isNotEmpty) filiali.add(f);
    }

    final filtrati = elenco.where((r) {
      if ('${r['origine_modulo']}' != moduloSelezionato) return false;
      final statoRiga = '${r['stato'] ?? ''}'.toUpperCase();
      if (filtroStato == 'APERTA' && !isNonChiusa(r)) return false;
      if (filtroStato == 'CHIUSA' && statoRiga != 'CHIUSA') return false;
      if (filtroFiliale != 'TUTTE' && '${r['filiale']}' != filtroFiliale) return false;
      if (ricerca.isNotEmpty) {
        final q = ricerca.toLowerCase();
        final blob =
            '${r['codice_cliente']} ${r['nome_locale']} ${r['esattore_assegnato']} ${r['matricola_awp']} ${r['targa_mezzo']} ${r['descrizione_anomalia']} ${r['note_risoluzione']}'
                .toLowerCase();
        if (!blob.contains(q)) return false;
      }
      return true;
    }).toList();

    final List<double> larghezze = List<double>.unmodifiable(<double>[
      220.0,
      250.0,
      150.0,
      165.0,
      110.0,
    ]);
    final List<String> titoli = List<String>.unmodifiable(<String>[
      'Locale / Riferimento',
      'Anomalia & Nota Esattore',
      'Assegnata / Filiale',
      'Stato',
      'Azioni',
    ]);
    final double larghezzaTotale = larghezze.fold<double>(0.0, (a, b) => a + b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List<Widget>.of(<Widget>[
        Row(
          children: List<Widget>.of(<Widget>[
            const Icon(Icons.report_problem, color: Colors.red, size: 28),
            const SizedBox(width: 10),
            const Text(
              'Non Conformità per Attività di Controllo',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            IconButton(onPressed: carica, icon: const Icon(Icons.refresh)),
          ]),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List<Widget>.of(<Widget>[
            ChoiceChip(
              label: Text('Esercente (${contaAperteModulo('CONTROLLO_ESERCENTE')} aperte)'),
              selected: moduloSelezionato == 'CONTROLLO_ESERCENTE',
              onSelected: (bool sel) =>
                  setState(() => moduloSelezionato = 'CONTROLLO_ESERCENTE'),
            ),
            ChoiceChip(
              label: Text('AWP (${contaAperteModulo('CONTROLLO_AWP')} aperte)'),
              selected: moduloSelezionato == 'CONTROLLO_AWP',
              onSelected: (bool sel) => setState(() => moduloSelezionato = 'CONTROLLO_AWP'),
            ),
            ChoiceChip(
              label: Text('Automezzo (${contaAperteModulo('CONTROLLO_AUTOMEZZO')} aperte)'),
              selected: moduloSelezionato == 'CONTROLLO_AUTOMEZZO',
              onSelected: (bool sel) =>
                  setState(() => moduloSelezionato = 'CONTROLLO_AUTOMEZZO'),
            ),
            ChoiceChip(
              label: Text('Fondo Cassa (${contaAperteModulo('VERIFICA_FONDO_CASSA')} aperte)'),
              selected: moduloSelezionato == 'VERIFICA_FONDO_CASSA',
              onSelected: (bool sel) =>
                  setState(() => moduloSelezionato = 'VERIFICA_FONDO_CASSA'),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: List<Widget>.of(<Widget>[
            SegmentedButton<String>(
              segments: const <ButtonSegment<String>>[
                ButtonSegment<String>(value: 'APERTA', label: Text('Aperte')),
                ButtonSegment<String>(value: 'CHIUSA', label: Text('Chiuse')),
                ButtonSegment<String>(value: 'TUTTE', label: Text('Tutte')),
              ],
              selected: Set<String>.of(<String>{filtroStato}),
              onSelectionChanged: (Set<String> s) => setState(() => filtroStato = s.first),
            ),
            DropdownButton<String>(
              value: filiali.contains(filtroFiliale) ? filtroFiliale : 'TUTTE',
              items: filiali
                  .map<DropdownMenuItem<String>>(
                    (String f) => DropdownMenuItem<String>(
                      value: f,
                      child: Text('Filiale: $f'),
                    ),
                  )
                  .toList(),
              onChanged: (String? v) => setState(() => filtroFiliale = v ?? 'TUTTE'),
            ),
            SizedBox(
              width: 280,
              child: TextField(
                onChanged: (String v) => setState(() => ricerca = v),
                decoration: const InputDecoration(
                  hintText: 'Cerca locale, esattore, targa, matricola...',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : filtrati.isEmpty
                  ? const Center(child: Text('Nessuna Non Conformità in questa categoria.'))
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: larghezzaTotale,
                        child: Column(
                          children: List<Widget>.of(<Widget>[
                            Container(
                              color: Colors.indigo.shade50,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: List<Widget>.generate(titoli.length, (int i) {
                                  return SizedBox(
                                    width: larghezze.elementAt(i),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 6),
                                      child: Text(
                                        titoli.elementAt(i),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            const Divider(height: 1),
                            Expanded(
child: ListView.separated(
itemCount: filtrati.length,
separatorBuilder: (BuildContext context, int index) =>
const Divider(height: 1),
itemBuilder: (BuildContext context, int i) {
final nc = filtrati.elementAt(i);
final stato = '${nc['stato'] ?? ''}'.toUpperCase();
final bool aperta = stato == 'APERTA';
final bool lavorataNonChiusa =
stato == 'LAVORATA_NON_CHIUSA';
final bool nonChiusa = aperta || lavorataNonChiusa;
final bool isDir =
'${nc['ruolo_destinatario']}' == 'DIRETTORE_FILIALE';
final String rifRiga =
moduloSelezionato == 'CONTROLLO_AUTOMEZZO'
? 'Targa: ${nc['targa_mezzo'] ?? '-'}'
: moduloSelezionato == 'VERIFICA_FONDO_CASSA'
? 'Esattore: ${nc['esattore_assegnato'] ?? '-'}'
: '${nc['codice_cliente'] ?? ''} - ${nc['nome_locale'] ?? ''}';
final String nota = '${nc['note_risoluzione'] ?? ''}'.trim();
return Container(
color: lavorataNonChiusa ? Colors.amber.shade100 : null,
padding: const EdgeInsets.symmetric(vertical: 7),
child: Row(
crossAxisAlignment: CrossAxisAlignment.start,
children: List.of([
SizedBox(
width: larghezze.elementAt(0),
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 6),
child: Text(
rifRiga,
style: const TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
),
),
),
),
SizedBox(
width: larghezze.elementAt(1),
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 6),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: List.of([
Text(
'${nc['descrizione_anomalia'] ?? '-'}',
style: const TextStyle(fontSize: 12),
),
if (nota.isNotEmpty)
Padding(
padding: const EdgeInsets.only(top: 3),
child: Text(
'Nota: $nota',
style: TextStyle(
fontSize: 11,
fontWeight: FontWeight.w600,
color: Colors.brown.shade900,
),
),
),
]),
),
),
),
SizedBox(
width: larghezze.elementAt(2),
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 6),
child: Text(
'${isDir ? 'Direttore di Filiale' : (nc['esattore_assegnato'] ?? '-')}\nFiliale: ${nc['filiale'] ?? '-'}',
style: const TextStyle(fontSize: 11),
),
),
),
SizedBox(
width: larghezze.elementAt(3),
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 6),
child: Text(
lavorataNonChiusa
? "Lavorato dall'esattore (non chiuso)"
: aperta
? 'Aperta'
: 'Chiusa da ${nc['chiusa_da'] ?? '-'}',
style: TextStyle(
fontSize: 11,
fontWeight: FontWeight.bold,
color: lavorataNonChiusa
? Colors.orange.shade900
: aperta
? Colors.red.shade800
: Colors.green.shade800,
),
),
),
),
SizedBox(
width: larghezze.elementAt(4),
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 6),
child: nonChiusa
? FilledButton(
style: FilledButton.styleFrom(
padding: const EdgeInsets.symmetric(
horizontal: 10,
vertical: 6,
),
minimumSize: Size.zero,
tapTargetSize:
MaterialTapTargetSize.shrinkWrap,
),
onPressed: () => chiudiManualmente(nc),
child: const Text(
'CHIUDI',
style: TextStyle(fontSize: 11),
),
)
: const SizedBox.shrink(),
),
),
]),
),
);
},
),
),
]),
),
),
),
),
]),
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
List<Map<String, dynamic>> localiNonControllati = List<Map<String, dynamic>>.empty();
List<Map<String, dynamic>> macchineNonControllate = List<Map<String, dynamic>>.empty();
int totLocali = 0;
int totMacchine = 0;
@override
void initState() {
super.initState();
elabora();
}
Future elabora() async {
setState(() => loading = true);
final sb = Supabase.instance.client;
final List<Map<String, dynamic>> anagrafica =
List<Map<String, dynamic>>.empty(growable: true);
int offset = 0;
while (true) {
final batch = await sb
.from('vista_locali_apparecchi')
.select(
'IdLocale, locale, Localita, Filiale, EsattoreNome, Identificativo, Codice, Nome, Categoria',
)
.range(offset, offset + 999);
final lista = List<Map<String, dynamic>>.from(batch);
anagrafica.addAll(lista);
if (lista.length < 1000) break;
offset += 1000;
}
final resEse = await sb.from('controllo_esercente').select('codice_cliente');
final Set<String> localiControllatiSet = Set<String>();
for (final r in List<Map<String, dynamic>>.from(resEse)) {
final c = '${r['codice_cliente'] ?? ''}'.trim().toUpperCase();
if (c.isNotEmpty) localiControllatiSet.add(c);
}
final Set<String> macchineControllateSet = Set<String>();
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
final Map<String, Map<String, dynamic>> mappaLocaliUnici =
Map<String, Map<String, dynamic>>();
final List<Map<String, dynamic>> listMacchineMancanti =
List<Map<String, dynamic>>.empty(growable: true);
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
final copia = Map<String, dynamic>.of(r);
copia['id_app_calcolato'] = idApp;
listMacchineMancanti.add(copia);
}
}
}
final listLocaliMancanti = mappaLocaliUnici.values
.where(
(Map<String, dynamic> l) =>
!localiControllatiSet.contains('${l['IdLocale'] ?? ''}'.trim().toUpperCase()),
)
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
final Set<String> filiali = Set<String>.of({'TUTTE'});
final Set<String> esattori = Set<String>.of({'TUTTI'});
for (final r in sorgente) {
final f = '${r['Filiale'] ?? ''}'.trim();
final e = '${r['EsattoreNome'] ?? ''}'.trim();
if (f.isNotEmpty) filiali.add(f);
if (e.isNotEmpty) esattori.add(e);
}
final filtrati = sorgente.where((Map<String, dynamic> r) {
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
children: List.of([
Row(
children: List.of([
const Icon(Icons.fact_check, color: Colors.indigo, size: 28),
const SizedBox(width: 10),
Text(
vista == 'LOCALI'
? 'Locali NON Controllati 2026 (${filtrati.length} su $totLocali)'
: 'Macchine NON Controllate 2026 (${filtrati.length} su $totMacchine)',
style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
),
const Spacer(),
IconButton(onPressed: elabora, icon: const Icon(Icons.refresh)),
]),
),
const SizedBox(height: 12),
Wrap(
spacing: 12,
runSpacing: 8,
crossAxisAlignment: WrapCrossAlignment.center,
children: List.of([
SegmentedButton<String>(
segments: const <ButtonSegment<String>>[
ButtonSegment<String>(value: 'LOCALI', label: Text('Locali da Controllare')),
ButtonSegment<String>(value: 'MACCHINE', label: Text('Macchine da Controllare')),
],
selected: Set.of({vista}),
onSelectionChanged: (Set<String> s) => setState(() => vista = s.first),
),
DropdownButton<String>(
value: filiali.contains(filtroFiliale) ? filtroFiliale : 'TUTTE',
items: filiali
.map<DropdownMenuItem<String>>(
(String f) => DropdownMenuItem<String>(
value: f,
child: Text('Filiale: $f'),
),
)
.toList(),
onChanged: (String? v) => setState(() => filtroFiliale = v ?? 'TUTTE'),
),
DropdownButton<String>(
value: esattori.contains(filtroEsattore) ? filtroEsattore : 'TUTTI',
items: esattori
.map<DropdownMenuItem<String>>(
(String e) => DropdownMenuItem<String>(
value: e,
child: Text('Esattore: $e'),
),
)
.toList(),
onChanged: (String? v) => setState(() => filtroEsattore = v ?? 'TUTTI'),
),
SizedBox(
width: 260,
child: TextField(
onChanged: (String v) => setState(() => ricerca = v),
decoration: const InputDecoration(
hintText: 'Cerca codice, nome locale, matricola...',
prefixIcon: Icon(Icons.search),
isDense: true,
border: OutlineInputBorder(),
),
),
),
]),
),
const SizedBox(height: 14),
Expanded(
child: loading
? const Center(child: CircularProgressIndicator())
: ListView.builder(
itemCount: filtrati.length,
itemBuilder: (BuildContext context, int i) {
final r = filtrati.elementAt(i);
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
style: const TextStyle(fontWeight: FontWeight.bold),
),
subtitle: Text(
'Città: ${r['Localita'] ?? '-'} | Filiale: ${r['Filiale'] ?? '-'} | Esattore: ${r['EsattoreNome'] ?? '-'}',
),
),
);
},
),
),
]),
);
}
}
class RegiaDomandeWeb extends StatefulWidget {
const RegiaDomandeWeb({super.key});
@override
State<RegiaDomandeWeb> createState() => RegiaDomandeWebState();
}
class RegiaDomandeWebState extends State<RegiaDomandeWeb> {
List<Map<String, dynamic>> domande = List<Map<String, dynamic>>.empty();
bool loading = true;
String moduloFiltro = 'CONTROLLO_ESERCENTE';
@override
void initState() {
super.initState();
carica();
}
Future carica() async {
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
Future aggiornaCampo(dynamic id, Map<String, dynamic> campi) async {
await Supabase.instance.client.from('config_domande_controllo').update(campi).eq('id', id);
carica();
}
Future aggiungiNuovaDomanda() async {
final testoCtrl = TextEditingController();
String mod = moduloFiltro;
bool genNc = true;
String riscCrit = 'NO';
String dest = (mod == 'CONTROLLO_AUTOMEZZO' || mod == 'VERIFICA_FONDO_CASSA')
? 'DIRETTORE_FILIALE'
: 'ESATTORE';
final ok = await showDialog<bool>(
context: context,
builder: (BuildContext ctx) => StatefulBuilder(
builder: (BuildContext ctx, StateSetter setD) => AlertDialog(
title: const Text('Aggiungi Nuova Domanda di Controllo'),
content: Column(
mainAxisSize: MainAxisSize.min,
children: List.of([
DropdownButtonFormField<String>(
initialValue: mod,
decoration:
const InputDecoration(labelText: 'Modulo', border: OutlineInputBorder()),
items: const <DropdownMenuItem<String>>[
DropdownMenuItem<String>(
value: 'CONTROLLO_ESERCENTE',
child: Text('Controllo Esercente'),
),
DropdownMenuItem<String>(
value: 'CONTROLLO_AWP',
child: Text('Controllo AWP'),
),
DropdownMenuItem<String>(
value: 'CONTROLLO_AUTOMEZZO',
child: Text('Controllo Automezzo'),
),
DropdownMenuItem<String>(
value: 'ESATTORE',
child: Text('Esattore del Locale'),
),
DropdownMenuItem<String>(
value: 'DIRETTORE_FILIALE',
child: Text('Direttore di Filiale'),
),
DropdownMenuItem<String>(
value: 'ENTRAMBI',
child: Text('Entrambi (Esattore + Dir. Filiale)'),
),
],
onChanged: (String? v) => setD(() => mod = v ?? mod),
),
const SizedBox(height: 10),
TextField(
controller: testoCtrl,
decoration: const InputDecoration(
labelText: 'Testo della nuova domanda',
border: OutlineInputBorder(),
),
),
const SizedBox(height: 10),
SwitchListTile(
title: const Text('Genera Non Conformità'),
value: genNc,
onChanged: (bool v) => setD(() => genNc = v),
),
if (genNc)
DropdownButtonFormField<String>(
initialValue: riscCrit,
decoration: const InputDecoration(
labelText: 'Risposta che apre NC',
border: OutlineInputBorder(),
),
items: const <DropdownMenuItem<String>>[
DropdownMenuItem<String>(value: 'NO', child: Text('Se risposta = NO')),
DropdownMenuItem<String>(value: 'SI', child: Text('Se risposta = SI')),
],
onChanged: (String? v) => setD(() => riscCrit = v ?? 'NO'),
),
if (genNc) const SizedBox(height: 10),
if (genNc)
DropdownButtonFormField<String>(
initialValue: dest,
decoration: const InputDecoration(
labelText: 'Destinatario NC',
border: OutlineInputBorder(),
),
items: const <DropdownMenuItem<String>>[
DropdownMenuItem<String>(
value: 'ESATTORE',
child: Text('Esattore del Locale'),
),
DropdownMenuItem<String>(
value: 'DIRETTORE_FILIALE',
child: Text('Direttore di Filiale'),
),
],
onChanged: (String? v) => setD(() => dest = v ?? 'ESATTORE'),
),
]),
),
actions: List.of([
TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
FilledButton(
onPressed: () => Navigator.pop(ctx, true),
child: const Text('SALVA DOMANDA'),
),
]),
),
),
);
if (ok != true || testoCtrl.text.trim().isEmpty) return;
final slug = 'extra_${DateTime.now().millisecondsSinceEpoch}';
await Supabase.instance.client.from('config_domande_controllo').insert(<String, dynamic>{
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
children: List.of([
Row(
children: List.of([
const Icon(Icons.tune, color: Colors.indigo, size: 28),
const SizedBox(width: 10),
const Text(
'Regia Domande & Regole Non Conformità',
style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
),
const Spacer(),
FilledButton.icon(
onPressed: aggiungiNuovaDomanda,
icon: const Icon(Icons.add),
label: const Text('Nuova Domanda'),
),
]),
),
const SizedBox(height: 12),
Wrap(
spacing: 8,
children: List.of([
ChoiceChip(
label: const Text('Controllo Esercente'),
selected: moduloFiltro == 'CONTROLLO_ESERCENTE',
onSelected: (bool sel) => setState(() => moduloFiltro = 'CONTROLLO_ESERCENTE'),
),
ChoiceChip(
label: const Text('Controllo AWP'),
selected: moduloFiltro == 'CONTROLLO_AWP',
onSelected: (bool sel) => setState(() => moduloFiltro = 'CONTROLLO_AWP'),
),
ChoiceChip(
label: const Text('Controllo Automezzo'),
selected: moduloFiltro == 'CONTROLLO_AUTOMEZZO',
onSelected: (bool sel) => setState(() => moduloFiltro = 'CONTROLLO_AUTOMEZZO'),
),
ChoiceChip(
label: const Text('Verifica Fondo Cassa'),
selected: moduloFiltro == 'VERIFICA_FONDO_CASSA',
onSelected: (bool sel) => setState(() => moduloFiltro = 'VERIFICA_FONDO_CASSA'),
),
]),
),
const SizedBox(height: 12),
Expanded(
child: loading
? const Center(child: CircularProgressIndicator())
: ListView.builder(
itemCount: filtrate.length,
itemBuilder: (BuildContext context, int i) {
final d = filtrate.elementAt(i);
final bool genNc = d['genera_nc'] == true;
return Card(
margin: const EdgeInsets.only(bottom: 6),
child: ListTile(
title: Text(
'${d['testo_domanda']}',
style: const TextStyle(fontWeight: FontWeight.bold),
),
subtitle: Text(
genNc
? 'Apre NC se risposta = ${d['risposta_critica']} • Destinatario: ${d['ruolo_destinatario']}'
: 'Solo informativa (non apre Non Conformità)',
),
trailing: Wrap(
spacing: 12,
crossAxisAlignment: WrapCrossAlignment.center,
children: List.of([
if (genNc)
DropdownButton<String>(
value: '${d['ruolo_destinatario'] ?? 'ESATTORE'}',
items: const <DropdownMenuItem<String>>[
DropdownMenuItem<String>(
value: 'ESATTORE',
child: Text('Esattore'),
),
DropdownMenuItem<String>(
value: 'DIRETTORE_FILIALE',
child: Text('Dir. Filiale'),
),
DropdownMenuItem<String>(
value: 'ENTRAMBI',
child: Text('Entrambi'),
),
],
onChanged: (String? v) => aggiornaCampo(
d['id'],
<String, dynamic>{'ruolo_destinatario': v},
),
),
Row(
mainAxisSize: MainAxisSize.min,
children: List.of([
const Text('Genera NC: '),
Switch(
value: genNc,
onChanged: (bool v) => aggiornaCampo(
d['id'],
<String, dynamic>{'genera_nc': v},
),
),
]),
),
]),
),
),
);
},
),
),
]),
);
}
}