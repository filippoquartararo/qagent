import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NonConformitaEsattorePage extends StatefulWidget {
  final String nomeEsattore;

  const NonConformitaEsattorePage({
    super.key,
    required this.nomeEsattore,
  });

  @override
  State<NonConformitaEsattorePage> createState() => NonConformitaEsattorePageState();
}

class NonConformitaEsattorePageState extends State<NonConformitaEsattorePage> {
  bool caricamento = true;
  String? errore;
  List<Map<String, dynamic>> elenco = List<Map<String, dynamic>>.empty();

  @override
  void initState() {
    super.initState();
    caricaNonConformita();
  }

  String normalizzaParoleOrdinate(String testo) {
    final parti = testo
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), ' ')
        .trim()
        .split(' ')
        .where((String p) => p.isNotEmpty)
        .toList();
    parti.sort();
    return parti.join(' ');
  }

  bool corrispondeEsattore(String assegnato, String utente) {
    final a = assegnato.trim().toUpperCase();
    final u = utente.trim().toUpperCase();
    if (a.isEmpty || u.isEmpty) return false;
    if (a == u) return true;
    return normalizzaParoleOrdinate(a) == normalizzaParoleOrdinate(u);
  }

  Future<void> caricaNonConformita() async {
    setState(() {
      caricamento = true;
      errore = null;
    });
    try {
      final res = await Supabase.instance.client
          .from('non_conformita')
          .select()
          .neq('stato', 'CHIUSA')
          .order('created_at', ascending: false);

      final tutte = List<Map<String, dynamic>>.from(res);
      final filtrate = tutte
          .where(
            (Map<String, dynamic> nc) => corrispondeEsattore(
              '${nc['esattore_assegnato'] ?? ''}',
              widget.nomeEsattore,
            ),
          )
          .toList();

      if (!mounted) return;
      setState(() {
        elenco = filtrate;
        caricamento = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errore = 'Errore caricamento non conformità: $e';
        caricamento = false;
      });
    }
  }

  String formattaData(dynamic valore) {
    final parsed = DateTime.tryParse('${valore ?? ''}');
    if (parsed == null) return '-';
    final loc = parsed.toLocal();
    final g = loc.day.toString().padLeft(2, '0');
    final m = loc.month.toString().padLeft(2, '0');
    final a = loc.year.toString();
    final h = loc.hour.toString().padLeft(2, '0');
    final min = loc.minute.toString().padLeft(2, '0');
    return '$g/$m/$a\n$h.$min';
  }

  Future<void> apriSchedaIntervento(Map<String, dynamic> nc) async {
    final testoCtrl = TextEditingController(
      text: '${nc['note_risoluzione'] ?? ''}'.trim(),
    );
    String sceltaFlag =
        '${nc['stato'] ?? ''}'.toUpperCase() == 'LAVORATA_NON_CHIUSA'
            ? 'NON_LAVORATO'
            : 'CHIUSURA';
    bool invio = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetCtx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setSheetState) => SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    '${nc['nome_locale'] ?? nc['codice_cliente'] ?? 'Locale'}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  if ('${nc['matricola_awp'] ?? ''}'.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Matricola AWP: ${nc['matricola_awp']}',
                        style: const TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${nc['descrizione_anomalia'] ?? '-'}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: testoCtrl,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Intervento eseguito *',
                      hintText: 'Scrivi cosa hai fatto o perché non è stato chiuso...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Chiusura'),
                    subtitle: const Text('Chiude definitivamente la non conformità'),
                    value: sceltaFlag == 'CHIUSURA',
                    onChanged: invio
                        ? null
                        : (bool? v) => setSheetState(() => sceltaFlag = 'CHIUSURA'),
                  ),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Non lavorato'),
                    subtitle: const Text(
                      "Resta aperta ma evidenziata come lavorata dall'esattore",
                    ),
                    value: sceltaFlag == 'NON_LAVORATO',
                    onChanged: invio
                        ? null
                        : (bool? v) => setSheetState(() => sceltaFlag = 'NON_LAVORATO'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          sceltaFlag == 'CHIUSURA' ? Colors.green : Colors.orange.shade800,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: invio
                        ? null
                        : () async {
                            final nota = testoCtrl.text.trim();
                            if (nota.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Inserisci la descrizione dell'intervento"),
                                  backgroundColor: Colors.orange,
                                ),
                              );
                              return;
                            }
                            setSheetState(() => invio = true);
                            try {
                              final bool chiudi = sceltaFlag == 'CHIUSURA';
                              final dati = <String, dynamic>{
                                'stato': chiudi ? 'CHIUSA' : 'LAVORATA_NON_CHIUSA',
                                'note_risoluzione': nota,
                                'chiusa_da': chiudi ? widget.nomeEsattore.trim() : null,
                                'data_chiusura':
                                    chiudi ? DateTime.now().toUtc().toIso8601String() : null,
                              };
                              final nav = Navigator.of(sheetCtx);
                              final messenger = ScaffoldMessenger.of(context);
                              await Supabase.instance.client
                                  .from('non_conformita')
                                  .update(dati)
                                  .eq('id', nc['id']);
                              if (!mounted) return;
                              nav.pop();
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    chiudi
                                        ? 'Non conformità chiusa'
                                        : "Segnalata come lavorata dall'esattore (non chiusa)",
                                  ),
                                  backgroundColor:
                                      chiudi ? Colors.green : Colors.orange.shade800,
                                ),
                              );
                              caricaNonConformita();
                            } catch (e) {
                              setSheetState(() => invio = false);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Errore invio: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                    icon: const Icon(Icons.send),
                    label: Text(invio ? 'INVIO...' : 'INVIA'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    testoCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const List<double> larghezze = <double>[102.0, 145.0, 88.0, 68.0];
const List titoli = ['Locale', 'Problema', 'Stato', 'Data'];
final double larghezzaTotale =
larghezze.fold(0.0, (double a, double b) => a + b);
return Scaffold(
appBar: AppBar(
title: const Text('Non Conformità'),
actions: [
IconButton(
icon: const Icon(Icons.refresh),
onPressed: caricaNonConformita,
),
],
),
body: SafeArea(
top: false,
child: caricamento
? const Center(child: CircularProgressIndicator())
: errore != null
? Center(
child: Padding(
padding: const EdgeInsets.all(16),
child: Text(errore!, textAlign: TextAlign.center),
),
)
: elenco.isEmpty
? const Center(
child: Text('Nessuna non conformità aperta per i tuoi locali.'),
)
: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
Container(
color: Colors.amber.shade50,
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
child: const Text(
"Tocca una riga per inserire l'intervento. In ambra sono evidenziate le non conformità lavorate dall'esattore ma non chiuse.",
style: TextStyle(fontSize: 11),
),
),
Expanded(
child: SingleChildScrollView(
scrollDirection: Axis.horizontal,
child: SizedBox(
width: larghezzaTotale,
child: Column(
children: [
Container(
color: Colors.indigo.shade50,
padding: const EdgeInsets.symmetric(vertical: 7),
child: Row(
children: List.generate(titoli.length, (int i) {
return SizedBox(
width: larghezze.elementAt(i),
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 5),
child: Text(
titoli.elementAt(i),
style: const TextStyle(
fontSize: 11,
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
itemCount: elenco.length,
separatorBuilder: (BuildContext context, int index) =>
const Divider(height: 1),
itemBuilder: (BuildContext context, int idx) {
final nc = elenco.elementAt(idx);
final bool lavorataNonChiusa =
'${nc['stato'] ?? ''}'.toUpperCase() ==
'LAVORATA_NON_CHIUSA';
return InkWell(
onTap: () => apriSchedaIntervento(nc),
child: Container(
color: lavorataNonChiusa
? Colors.amber.shade100
: null,
padding: const EdgeInsets.symmetric(vertical: 7),
child: Row(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
SizedBox(
width: larghezze.elementAt(0),
child: Padding(
padding:
const EdgeInsets.symmetric(horizontal: 5),
child: Text(
'${nc['nome_locale'] ?? nc['codice_cliente'] ?? '-'}',
style: const TextStyle(
fontSize: 11,
fontWeight: FontWeight.bold,
),
),
),
),
SizedBox(
width: larghezze.elementAt(1),
child: Padding(
padding:
const EdgeInsets.symmetric(horizontal: 5),
child: Text(
'${nc['descrizione_anomalia'] ?? '-'}',
style: const TextStyle(fontSize: 11),
maxLines: 3,
overflow: TextOverflow.ellipsis,
),
),
),
SizedBox(
width: larghezze.elementAt(2),
child: Padding(
padding:
const EdgeInsets.symmetric(horizontal: 5),
child: Text(
lavorataNonChiusa
? "Lavorato dall'esattore (non chiuso)"
: 'Aperta',
style: TextStyle(
fontSize: 10,
fontWeight: FontWeight.bold,
color: lavorataNonChiusa
? Colors.orange.shade900
: Colors.red.shade800,
),
),
),
),
SizedBox(
width: larghezze.elementAt(3),
child: Padding(
padding:
const EdgeInsets.symmetric(horizontal: 4),
child: Text(
formattaData(nc['created_at']),
style: const TextStyle(fontSize: 10),
),
),
),
],
),
),
);
},
),
),
],
),
),
),
),
],
),
),
);
}
}