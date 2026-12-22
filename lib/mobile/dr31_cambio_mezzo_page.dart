import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:signature/signature.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Dr31CambioMezzoPage extends StatefulWidget {
  final String nomeSubentrante;
  const Dr31CambioMezzoPage({super.key, required this.nomeSubentrante});

  @override
  State<Dr31CambioMezzoPage> createState() => Dr31CambioMezzoPageState();
}

class Dr31CambioMezzoPageState extends State<Dr31CambioMezzoPage> {
  bool loading = true;
  bool salvataggio = false;
  List<Map<String, dynamic>> mezzi = [];
  Map<String, dynamic>? mezzoSelezionato;

  final kmCtrl = TextEditingController();
  final usuraCtrl = TextEditingController(text: '70%');
  final noteCtrl = TextEditingController();
  final dannoStatoCtrl = TextEditingController();

  bool documentiPresenti = true;
  bool dotazioniPresenti = true;
  final List<Map<String, dynamic>> danni = [];

  final SignatureController firmaUscenteCtrl = SignatureController(
    penStrokeWidth: 2.5,
    penColor: Colors.black,
    exportBackgroundColor: Colors.white,
  );
  final SignatureController firmaSubentranteCtrl = SignatureController(
    penStrokeWidth: 2.5,
    penColor: Colors.indigo.shade900,
    exportBackgroundColor: Colors.white,
  );

  @override
  void initState() {
    super.initState();
    caricaMezzi();
  }

  @override
  void dispose() {
    kmCtrl.dispose();
    usuraCtrl.dispose();
    noteCtrl.dispose();
    dannoStatoCtrl.dispose();
    firmaUscenteCtrl.dispose();
    firmaSubentranteCtrl.dispose();
    super.dispose();
  }

  String leggiAssegnatario(Map<String, dynamic> m) {
    final u1 = '${m['utilizzatore'] ?? ''}'.trim();
    if (u1.isNotEmpty) return u1;
    final u2 = '${m['assegnatario'] ?? ''}'.trim();
    if (u2.isNotEmpty) return u2;
    final u3 = '${m['driver'] ?? ''}'.trim();
    if (u3.isNotEmpty) return u3;
    return 'NON ASSEGNATO';
  }

  String colonnaAssegnatario(Map<String, dynamic> m) {
    if (m.containsKey('utilizzatore')) return 'utilizzatore';
    if (m.containsKey('assegnatario')) return 'assegnatario';
    if (m.containsKey('driver')) return 'driver';
    return 'utilizzatore';
  }

  Future<void> caricaMezzi() async {
    setState(() => loading = true);
    try {
      final res = await Supabase.instance.client
          .from('parco_automezzi')
          .select()
          .order('targa');
      if (!mounted) return;
      setState(() {
        mezzi = List<Map<String, dynamic>>.from(res);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore caricamento mezzi: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<String?> caricaFirmaStorage(Uint8List bytes, String prefisso, String targa) async {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final path = 'dr31/${targa}_${prefisso}_$ts.png';
    final storage = Supabase.instance.client.storage.from('allegati');
    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: const FileOptions(contentType: 'image/png', upsert: true),
    );
    return storage.getPublicUrl(path);
  }

  Future<void> salvaVerbaleDr31() async {
    final mezzo = mezzoSelezionato;
    if (mezzo == null) return;

    final km = int.tryParse(kmCtrl.text.trim().replaceAll('.', ''));
    if (km == null || km <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Inserisci i chilometri attuali del veicolo'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    if (firmaUscenteCtrl.isEmpty || firmaSubentranteCtrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Servono entrambe le firme (consegnatario e subentrante)'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => salvataggio = true);
    try {
      final db = Supabase.instance.client;
      final targa = '${mezzo['targa'] ?? ''}'.trim().toUpperCase();
      final uscente = leggiAssegnatario(mezzo).toUpperCase();
      final subentrante = widget.nomeSubentrante.trim().toUpperCase();

      final bytesUscente = await firmaUscenteCtrl.toPngBytes();
      final bytesSubentrante = await firmaSubentranteCtrl.toPngBytes();

      final urlUscente = bytesUscente != null
          ? await caricaFirmaStorage(bytesUscente, 'uscente', targa)
          : null;
      final urlSubentrante = bytesSubentrante != null
          ? await caricaFirmaStorage(bytesSubentrante, 'subentrante', targa)
          : null;

      await db.from('automezzi_dr31').insert({
        'targa': targa,
        'driver_uscente': uscente,
        'driver_subentrante': subentrante,
        'km': km,
        'usura_pneumatici': usuraCtrl.text.trim(),
        'documenti_presenti': documentiPresenti,
        'dotazioni_presenti': dotazioniPresenti,
        'danni_json': danni,
        'note': noteCtrl.text.trim(),
        'firma_uscente_url': urlUscente,
        'firma_subentrante_url': urlSubentrante,
      });

      final col = colonnaAssegnatario(mezzo);
      await db.from('parco_automezzi').update({col: subentrante}).eq('targa', targa);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Verbale DR 31 registrato: $targa assegnata a $subentrante'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => salvataggio = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore salvataggio DR 31: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          mezzoSelezionato == null
              ? 'Cambio Mezzo (DR 31)'
              : 'DR 31 • ${mezzoSelezionato!['targa']}',
        ),
        actions: [
          if (mezzoSelezionato != null)
            TextButton(
              onPressed: salvataggio ? null : () => setState(() => mezzoSelezionato = null),
              child: const Text('CAMBIA TARGA'),
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : mezzoSelezionato == null
              ? ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: mezzi.length,
                  itemBuilder: (_, i) {
                    final m = mezzi[i];
                    final targa = '${m['targa'] ?? ''}'.trim().toUpperCase();
                    final assegnato = leggiAssegnatario(m);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                          child: Icon(Icons.swap_horiz),
                        ),
                        title: Text(
                          '$targa • Assegnata a $assegnato',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('${m['marca'] ?? ''} ${m['modello'] ?? ''}'.trim()),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => setState(() => mezzoSelezionato = m),
                      ),
                    );
                  },
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                  children: [
                    Card(
                      color: Colors.teal.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${mezzoSelezionato!['targa']} • ${mezzoSelezionato!['marca'] ?? ''} ${mezzoSelezionato!['modello'] ?? ''}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            Text('Consegna (uscente): ${leggiAssegnatario(mezzoSelezionato!)}'),
                            Text('Ritira (subentrante): ${widget.nomeSubentrante}'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: kmCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Km alla consegna *',
                        prefixIcon: Icon(Icons.speed),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: usuraCtrl,
                      decoration: const InputDecoration(
                        labelText: '% Stato / Usura Pneumatici',
                        prefixIcon: Icon(Icons.tire_repair),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      title: const Text('Carta di circolazione e assicurazione presenti'),
                      value: documentiPresenti,
                      onChanged: (v) => setState(() => documentiPresenti = v),
),
SwitchListTile(
title: const Text('Dotazioni di servizio (triangolo / gilet alta visibilità)'),
value: dotazioniPresenti,
onChanged: (v) => setState(() => dotazioniPresenti = v),
),
const Divider(height: 24),
const Text(
'Rilevazione Danni Carrozzeria (N° / Stato)',
style: TextStyle(fontWeight: FontWeight.bold),
),
const SizedBox(height: 8),
Row(
children: [
Expanded(
child: TextField(
controller: dannoStatoCtrl,
decoration: const InputDecoration(
hintText: 'Es. Graffio paraurti anteriore sx',
border: OutlineInputBorder(),
isDense: true,
),
),
),
const SizedBox(width: 8),
FilledButton(
onPressed: () {
final testo = dannoStatoCtrl.text.trim();
if (testo.isEmpty) return;
setState(() {
danni.add({'numero': danni.length + 1, 'stato': testo});
dannoStatoCtrl.clear();
});
},
child: const Text('AGGIUNGI'),
),
],
),
...danni.map((d) => ListTile(
dense: true,
leading: CircleAvatar(radius: 12, child: Text('${d['numero']}')),
title: Text('${d['stato']}'),
trailing: IconButton(
icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
onPressed: () => setState(() => danni.remove(d)),
),
)),
const SizedBox(height: 12),
TextField(
controller: noteCtrl,
maxLines: 3,
decoration: const InputDecoration(
labelText: 'Note aggiuntive DR 31',
border: OutlineInputBorder(),
),
),
const SizedBox(height: 18),
Row(
children: [
const Expanded(
child: Text(
'Firma Conducente Uscente (chi consegna) *',
style: TextStyle(fontWeight: FontWeight.bold),
),
),
TextButton(
onPressed: () => firmaUscenteCtrl.clear(),
child: const Text('Pulisci'),
),
],
),
Container(
height: 140,
decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
child: Signature(controller: firmaUscenteCtrl, backgroundColor: Colors.white),
),
const SizedBox(height: 16),
Row(
children: [
const Expanded(
child: Text(
'Firma Conducente Subentrante (chi ritira) *',
style: TextStyle(fontWeight: FontWeight.bold),
),
),
TextButton(
onPressed: () => firmaSubentranteCtrl.clear(),
child: const Text('Pulisci'),
),
],
),
Container(
height: 140,
decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
child: Signature(
controller: firmaSubentranteCtrl,
backgroundColor: Colors.white,
),
),
const SizedBox(height: 22),
FilledButton.icon(
style: FilledButton.styleFrom(
backgroundColor: Colors.teal,
padding: const EdgeInsets.all(16),
),
onPressed: salvataggio ? null : salvaVerbaleDr31,
icon: const Icon(Icons.verified),
label: Text(
salvataggio ? 'SALVATAGGIO...' : 'CONFERMA CAMBIO MEZZO (DR 31)',
),
),
],
),
);
}
}