import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dr31_cambio_mezzo_page.dart';

class MioAutomezzoPage extends StatefulWidget {
  final String nomeOperatore;
  const MioAutomezzoPage({super.key, required this.nomeOperatore});

  @override
  State<MioAutomezzoPage> createState() => MioAutomezzoPageState();
}

class MioAutomezzoPageState extends State<MioAutomezzoPage> {
  bool loading = true;
  bool invioKm = false;
  List<Map<String, dynamic>> mieiVeicoli = [];
  String? targaSelezionata;
  List<Map<String, dynamic>> manutenzioni = [];
  List<Map<String, dynamic>> rilevazioni = [];
  Set<String> targheConKmPeriodo = {};
  final kmCtrl = TextEditingController();

  Map<String, dynamic>? get veicolo {
    if (mieiVeicoli.isEmpty) return null;
    for (final m in mieiVeicoli) {
      if ('${m['targa'] ?? ''}'.trim().toUpperCase() == targaSelezionata) {
        return m;
      }
    }
    return mieiVeicoli.first;
  }

  @override
  void initState() {
    super.initState();
    caricaDatiVeicoli();
  }

  @override
  void dispose() {
    kmCtrl.dispose();
    super.dispose();
  }

  bool isFinestraKmValida(DateTime oggi) {
    final ultimoGiornoMese = DateTime(oggi.year, oggi.month + 1, 0).day;
    final inizioApertura = ultimoGiornoMese < 30 ? ultimoGiornoMese : 30;
    return oggi.day >= inizioApertura || oggi.day <= 2;
  }

  ({int mese, int anno}) periodoRiferimento(DateTime oggi) {
    final int mese = oggi.day <= 2 ? (oggi.month == 1 ? 12 : oggi.month - 1) : oggi.month;
    final int anno = (oggi.day <= 2 && oggi.month == 1) ? oggi.year - 1 : oggi.year;
    return (mese: mese, anno: anno);
  }

  bool kmPeriodoGiaInseriti(DateTime oggi) {
    final rif = periodoRiferimento(oggi);
    return rilevazioni.any((r) => r['anno'] == rif.anno && r['mese'] == rif.mese);
  }

  Future<void> caricaDatiVeicoli({bool mostraPopupSeMancano = true}) async {
    setState(() => loading = true);
    try {
      final db = Supabase.instance.client;
      final nome = widget.nomeOperatore.trim().toUpperCase();
      final resMezzi = await db.from('parco_automezzi').select().order('targa');
      final listaMezzi = List<Map<String, dynamic>>.from(resMezzi);

      final trovati = <Map<String, dynamic>>[];
      for (final m in listaMezzi) {
        final u1 = '${m['utilizzatore'] ?? ''}'.trim().toUpperCase();
        final u2 = '${m['assegnatario'] ?? ''}'.trim().toUpperCase();
        final u3 = '${m['driver'] ?? ''}'.trim().toUpperCase();
        if (u1 == nome || u2 == nome || u3 == nome) {
          trovati.add(m);
        }
      }

      String? targaAttiva = targaSelezionata;
      final targheTrovate =
          trovati.map((m) => '${m['targa'] ?? ''}'.trim().toUpperCase()).toList();
      if (targaAttiva == null || !targheTrovate.contains(targaAttiva)) {
        targaAttiva = targheTrovate.isNotEmpty ? targheTrovate.first : null;
      }

      final oggi = DateTime.now();
      final rif = periodoRiferimento(oggi);
      final inviate = <String>{};

      for (final t in targheTrovate) {
        final ok = await db
            .from('automezzi_rilevazioni_mensili')
            .select('id')
            .eq('targa', t)
            .eq('anno', rif.anno)
            .eq('mese', rif.mese)
            .maybeSingle();
        if (ok != null) inviate.add(t);
      }

      List<Map<String, dynamic>> resMan = [];
      List<Map<String, dynamic>> resRil = [];
      if (targaAttiva != null) {
        final mData = await db
            .from('automezzi_manutenzioni')
            .select()
            .eq('targa', targaAttiva)
            .order('data_intervento', ascending: false)
            .limit(30);
        final rData = await db
            .from('automezzi_rilevazioni_mensili')
            .select()
            .eq('targa', targaAttiva)
            .order('anno', ascending: false)
            .order('mese', ascending: false)
            .limit(12);
        resMan = List<Map<String, dynamic>>.from(mData);
        resRil = List<Map<String, dynamic>>.from(rData);
      }

      if (!mounted) return;
      setState(() {
        mieiVeicoli = trovati;
        targaSelezionata = targaAttiva;
        targheConKmPeriodo = inviate;
        manutenzioni = resMan;
        rilevazioni = resRil;
        loading = false;
      });

      if (mostraPopupSeMancano && isFinestraKmValida(oggi)) {
        Map<String, dynamic>? mezzoSenzaKm;
        for (final m in trovati) {
          final t = '${m['targa'] ?? ''}'.trim().toUpperCase();
          if (!inviate.contains(t)) {
            mezzoSenzaKm = m;
            break;
          }
        }
        if (mezzoSenzaKm != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) mostraPopupPromemoriaKm(mezzoSenzaKm!, oggi);
          });
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore caricamento veicoli: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> cambiaTargaSelezionata(String nuovaTarga) async {
    if (nuovaTarga == targaSelezionata) return;
    setState(() {
      targaSelezionata = nuovaTarga;
      kmCtrl.clear();
    });
    await caricaDatiVeicoli(mostraPopupSeMancano: false);
  }

  String formattaValore(String chiave, dynamic grezzo) {
    final testo = '$grezzo'.trim();
    if (chiave.contains('created_at') || chiave.contains('updated_at')) {
      final dt = DateTime.tryParse(testo)?.toLocal();
      if (dt != null) {
        final g = dt.day.toString().padLeft(2, '0');
        final m = dt.month.toString().padLeft(2, '0');
        final h = dt.hour.toString().padLeft(2, '0');
        final min = dt.minute.toString().padLeft(2, '0');
        return '$g/$m/${dt.year} $h:$min';
      }
    }
    return testo;
  }

  void apriDettaglioIntervento(Map<String, dynamic> m) {
    final voci = m.entries
        .where((e) => e.value != null && '${e.value}'.trim().isNotEmpty && e.key != 'id')
        .toList();

    showDialog(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        contentPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        title: Text(
          'Intervento • ${m['data_intervento'] ?? '-'}',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Table(
              border: TableBorder.all(color: Colors.grey.shade300, width: 0.8),
              columnWidths: const {
                0: FlexColumnWidth(1.1),
                1: FlexColumnWidth(1.5),
              },
              children: voci.map((e) {
                final etichetta = e.key.replaceAll('_', ' ').toUpperCase();
                final valore = formattaValore(e.key, e.value);
                return TableRow(
                  children: [
                    Container(
                      color: Colors.indigo.shade50,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      child: Text(
                        etichetta,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      child: valore.startsWith('http')
                          ? InkWell(
                              onTap: () {
                                final uri = Uri.tryParse(valore);
                                if (uri != null) {
                                  launchUrl(uri, mode: LaunchMode.externalApplication);
                                }
                              },
                              child: const Text(
                                'Apri allegato',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.indigo,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            )
                          : Text(
                              valore,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black87,
                              ),
                            ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CHIUDI'),
          ),
        ],
      ),
    );
  }

  Future<void> mostraPopupPromemoriaKm(Map<String, dynamic> mezzo, DateTime oggi) async {
    final rif = periodoRiferimento(oggi);
    final popupKmCtrl = TextEditingController();
    bool salvataggio = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setDialogState) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.notifications_active, color: Colors.orange),
              const SizedBox(width: 8),
              Expanded(child: Text('Inserisci Km • ${rif.mese}/${rif.anno}')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'Targa ${mezzo['targa']} (${'${mezzo['marca'] ?? ''} ${mezzo['modello'] ?? ''}'.trim()}): inserisci i chilometri del mese ${rif.mese}/${rif.anno}. Il promemoria resterà attivo finché non invii il dato.',
),
const SizedBox(height: 12),
TextField(
controller: popupKmCtrl,
keyboardType: TextInputType.number,
autofocus: true,
decoration: const InputDecoration(
labelText: 'Chilometri attuali sul cruscotto *',
prefixIcon: Icon(Icons.speed),
border: OutlineInputBorder(),
),
),
],
),
actions: [
TextButton(
onPressed: salvataggio ? null : () => Navigator.pop(ctx),
child: const Text('RICORDAMELO DOPO'),
),
FilledButton.icon(
style: FilledButton.styleFrom(backgroundColor: Colors.teal),
onPressed: salvataggio
? null
: () async {
final km = int.tryParse(popupKmCtrl.text.trim().replaceAll('.', ''));
if (km == null || km <= 0) {
ScaffoldMessenger.of(this.context).showSnackBar(
const SnackBar(
content: Text('Inserisci un valore chilometri valido'),
backgroundColor: Colors.orange,
),
);
return;
}
setDialogState(() => salvataggio = true);
final ok = await salvaRilevazioneSuDb(mezzo, km, rif.mese, rif.anno);
if (!mounted) return;
if (ok) {
Navigator.pop(ctx);
caricaDatiVeicoli();
} else {
setDialogState(() => salvataggio = false);
}
},
icon: const Icon(Icons.check),
label: Text(salvataggio ? 'INVIO...' : 'INVIA KM'),
),
],
),
),
);
}
Future salvaRilevazioneSuDb(
Map<String, dynamic> mezzo,
int km,
int meseRif,
int annoRif,
) async {
try {
await Supabase.instance.client.from('automezzi_rilevazioni_mensili').insert({
'targa': mezzo['targa'],
'anno': annoRif,
'mese': meseRif,
'km_attuali': km,
'driver': widget.nomeOperatore.trim().toUpperCase(),
});
if (!mounted) return true;
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text('Km salvati per ${mezzo['targa']} ($meseRif/$annoRif)!'),
backgroundColor: Colors.green,
),
);
return true;
} catch (e) {
if (!mounted) return false;
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Errore salvataggio km: $e'), backgroundColor: Colors.red),
);
return false;
}
}
Future inviaChilometri() async {
final mezzo = veicolo;
if (mezzo == null) return;
final km = int.tryParse(kmCtrl.text.trim().replaceAll('.', ''));
if (km == null || km <= 0) {
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text('Inserisci un valore chilometri valido'),
backgroundColor: Colors.orange,
),
);
return;
}
final oggi = DateTime.now();
if (!isFinestraKmValida(oggi)) {
kmCtrl.clear();
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text(
'Dato non registrato: la rilevazione Km mensile è aperta solo dal 30 al 2 di ogni mese.',
),
backgroundColor: Colors.orange,
duration: Duration(seconds: 4),
),
);
return;
}
final rif = periodoRiferimento(oggi);
setState(() => invioKm = true);
final ok = await salvaRilevazioneSuDb(mezzo, km, rif.mese, rif.anno);
if (mounted) setState(() => invioKm = false);
if (ok) {
kmCtrl.clear();
caricaDatiVeicoli();
}
}
@override
Widget build(BuildContext context) {
final oggi = DateTime.now();
final finestraAperta = isFinestraKmValida(oggi);
final giaInviati = kmPeriodoGiaInseriti(oggi);
final mezzoAttuale = veicolo;
return Scaffold(
appBar: AppBar(
title: Text(mieiVeicoli.length > 1 ? 'I Miei Automezzi' : 'Il Mio Automezzo'),
),
body: loading
? const Center(child: CircularProgressIndicator())
: RefreshIndicator(
onRefresh: caricaDatiVeicoli,
child: ListView(
padding: const EdgeInsets.all(16),
children: [
SizedBox(
width: double.infinity,
child: FilledButton.icon(
style: FilledButton.styleFrom(
backgroundColor: Colors.indigo,
padding: const EdgeInsets.all(14),
),
onPressed: () async {
final aggiornato = await Navigator.push(
context,
MaterialPageRoute(
builder: (BuildContext ctx) =>
Dr31CambioMezzoPage(nomeSubentrante: widget.nomeOperatore),
),
);
if (aggiornato == true) caricaDatiVeicoli();
},
icon: const Icon(Icons.swap_horiz),
label: const Text('CAMBIO MEZZO (VERBALE DR 31)'),
),
),
const SizedBox(height: 14),
if (mieiVeicoli.length > 1) ...[
const Text(
'SELEZIONA IL VEICOLO ASSEGNATO',
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: Colors.teal,
),
),
const SizedBox(height: 8),
Wrap(
spacing: 8,
runSpacing: 8,
children: mieiVeicoli.map((m) {
final t = '${m['targa'] ?? ''}'.trim().toUpperCase();
final mod = '${m['modello'] ?? ''}'.trim();
final selezionato = t == targaSelezionata;
final mancanoKm = finestraAperta && !targheConKmPeriodo.contains(t);
return ChoiceChip(
selected: selezionato,
avatar: mancanoKm
? const Icon(Icons.warning_amber_rounded,
color: Colors.orange, size: 18)
: const Icon(Icons.directions_car, size: 18),
label: Text(mod.isEmpty ? t : '$t • $mod'),
onSelected: (_) => cambiaTargaSelezionata(t),
);
}).toList(),
),
const SizedBox(height: 14),
],
if (mezzoAttuale == null)
const Card(
child: Padding(
padding: EdgeInsets.all(20),
child: Text(
'Nessun veicolo risulta attualmente assegnato al tuo profilo.',
textAlign: TextAlign.center,
style: TextStyle(color: Colors.grey, fontSize: 15),
),
),
)
else ...[
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
children: [
const Icon(Icons.directions_car, color: Colors.teal, size: 30),
const SizedBox(width: 10),
Text(
'${mezzoAttuale['targa'] ?? ''}',
style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
),
],
),
const SizedBox(height: 6),
Text(
'${mezzoAttuale['marca'] ?? ''} ${mezzoAttuale['modello'] ?? ''}'.trim(),
style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
),
const Divider(height: 20),
Text('Alimentazione: ${mezzoAttuale['alimentazione'] ?? '-'}'),
Text(
'Scadenza Assicurazione: ${mezzoAttuale['scadenza_assicurazione'] ?? '-'}',
),
Text('Scadenza Revisione: ${mezzoAttuale['scadenza_revisione'] ?? '-'}'),
if ('${mezzoAttuale['carta_dkv'] ?? ''}'.isNotEmpty)
Text('Carta DKV: ${mezzoAttuale['carta_dkv']}'),
if ('${mezzoAttuale['telepass'] ?? ''}'.isNotEmpty)
Text('Telepass: ${mezzoAttuale['telepass']}'),
],
),
),
),
const SizedBox(height: 14),
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'RILEVAZIONE CHILOMETRI MENSILE • ${mezzoAttuale['targa'] ?? ''}',
style: const TextStyle(
fontWeight: FontWeight.bold,
color: Colors.teal,
),
),
const SizedBox(height: 4),
Text(
giaInviati
? 'Chilometri del periodo già registrati per questa targa.'
: finestraAperta
? 'Finestra attiva (dal 30 al 2 del mese): puoi inviare i km.'
: 'Raccolta mensile attiva solo dal 30 al 2 di ogni mese.',
style: TextStyle(
fontSize: 12,
color: (finestraAperta || giaInviati)
? Colors.green.shade700
: Colors.grey.shade700,
),
),
const SizedBox(height: 10),
Row(
children: [
Expanded(
child: TextField(
controller: kmCtrl,
keyboardType: TextInputType.number,
decoration: const InputDecoration(
labelText: 'Inserisci Km attuali',
border: OutlineInputBorder(),
isDense: true,
),
),
),
const SizedBox(width: 10),
FilledButton(
style: FilledButton.styleFrom(backgroundColor: Colors.teal),
onPressed: invioKm ? null : inviaChilometri,
child: Text(invioKm ? '...' : 'INVIA'),
),
],
),
],
),
),
),
const SizedBox(height: 16),
const Text(
'STORICO MANUTENZIONI & TAGLIANDI',
style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo),
),
const SizedBox(height: 8),
if (manutenzioni.isEmpty)
const Card(
child: ListTile(title: Text('Nessuna manutenzione registrata')),
)
else
...manutenzioni.map(
(m) => Card(
child: ListTile(
leading: const Icon(Icons.build_circle, color: Colors.orange),
title: Text(
'${m['descrizione'] ?? m['tipo_intervento'] ?? 'Intervento'}',
),
subtitle: Text(
'Data: ${m['data_intervento'] ?? '-'} • Km: ${m['km'] ?? '-'}',
),
trailing: const Icon(Icons.chevron_right),
onTap: () => apriDettaglioIntervento(m),
),
),
),
],
],
),
),
);
}
}