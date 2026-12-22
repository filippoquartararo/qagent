import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:signature/signature.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ModuloAutomezzoPage extends StatefulWidget {
  final String operatore;
  const ModuloAutomezzoPage({super.key, this.operatore = ''});

  @override
  State<ModuloAutomezzoPage> createState() => ModuloAutomezzoPageState();
}

class ModuloAutomezzoPageState extends State<ModuloAutomezzoPage> {
  final targaCtrl = TextEditingController();
  final driverCtrl = TextEditingController();
  final kmCtrl = TextEditingController();
  final danniCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  String statoCabina = 'Conforme';
  String vanoCarico = 'Conforme';
  String carrozzeria = 'Integra';
  String librettoAssic = 'Presente';
  String pneumatici = 'Conformi';
  String autorizzazioneUtilizzo = 'Sì';
  String spieAccese = 'No';
  String dispositiviEmergenza = 'Presenti';
  String funzionalitaGps = 'Funzionante';
  String dr31Presente = 'Sì';

      final Map<String, Uint8List?> fotoLati = {
    'Anteriore': null,
    'Posteriore': null,
    'Lato Destro': null,
    'Lato Sinistro': null,
    'Cabina': null,
    'Vano di Carico': null,
    'Tachigrafo con Km': null,
  };


  final firmaDriverCtrl = SignatureController(penStrokeWidth: 3, penColor: Colors.black);

  List<Map<String, dynamic>> domandeExtra = [];
  final Map<String, String> risposteExtra = {};
  bool salvataggio = false;

  @override
  void initState() {
    super.initState();
    caricaDomandeExtra();
  }

    Future<void> caricaDomandeExtra() async {
    try {
      final res = await Supabase.instance.client
          .from('config_domande_controllo')
          .select()
          .eq('modulo', 'CONTROLLO_AUTOMEZZO')
          .eq('attiva', true)
          .eq('domanda_extra', true)
          .order('ordine');
      if (mounted) {
        setState(() {
          domandeExtra = List<Map<String, dynamic>>.from(res);
          for (var d in domandeExtra) {
            risposteExtra['${d['codice_campo']}'] = 'Sì';
          }
        });
      }
    } catch (_) {}
  }


  Widget selettoreOpzioni(
      String titolo, List<String> opzioni, String valoreAttuale, Function(String) onSelect) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titolo, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: opzioni
                  .map((o) => ChoiceChip(
                        label: Text(o),
                        selected: valoreAttuale == o,
                        selectedColor: Colors.teal.shade100,
                        onSelected: (sel) => onSelect(o),
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

    Future<void> scattaFotoLato(String lato) async {
    final img = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70);
    if (img != null) {
      final bytes = await img.readAsBytes();
      setState(() => fotoLati[lato] = bytes);
    }
  }

  Future<void> salva() async {
    if (targaCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Inserisci la Targa del veicolo!'), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => salvataggio = true);
    try {
      final storage = Supabase.instance.client.storage.from('allegati');
      final ts = DateTime.now().millisecondsSinceEpoch;
      final targaSlug = targaCtrl.text.trim().toUpperCase().replaceAll(' ', '');

            final List<String> urlsFoto = [];
      for (final entry in fotoLati.entries) {
        if (entry.value != null) {
          final latoSlug = entry.key.toLowerCase().replaceAll(' ', '_');
          final path = 'automezzi/mezzo_${targaSlug}_${latoSlug}_$ts.jpg';
          await storage.uploadBinary(path, entry.value!);
          urlsFoto.add(storage.getPublicUrl(path));
        }
      }
      final now = DateTime.now();
      final dataItaliana =
          '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} ${now.hour.toString().padLeft(2, '0')}.${now.minute.toString().padLeft(2, '0')}.${now.second.toString().padLeft(2, '0')}';


      String firmaDriverUrl = '';
      if (firmaDriverCtrl.isNotEmpty) {
        final fBytes = await firmaDriverCtrl.toPngBytes();
        if (fBytes != null) {
          final path = 'firme/driver_${targaSlug}_$ts.png';
          await storage.uploadBinary(path, fBytes);
          firmaDriverUrl = storage.getPublicUrl(path);
        }
      }

      await Supabase.instance.client.from('controllo_automezzo').insert({
        
                'informazioni_cronologiche':
            '${DateTime.now().day.toString().padLeft(2, '0')}/${DateTime.now().month.toString().padLeft(2, '0')}/${DateTime.now().year} ${DateTime.now().hour.toString().padLeft(2, '0')}.${DateTime.now().minute.toString().padLeft(2, '0')}.${DateTime.now().second.toString().padLeft(2, '0')}',
'operatore': widget.operatore,
        'targa': targaSlug,
        'driver': driverCtrl.text.trim(),
        'km': int.tryParse(kmCtrl.text.trim()) ?? 0,
        'stato_cabina': statoCabina,
        'vano_carico': vanoCarico,
        'carrozzeria': carrozzeria,
        'descrizione_danni_carrozzeria': danniCtrl.text.trim(),
        'libretto_e_assicurazione': librettoAssic,
        'pneumatici': pneumatici,
        'autorizzazione_utilizzo': autorizzazioneUtilizzo,
        'spie_accese': spieAccese,
        'dispositivi_emergenza': dispositiviEmergenza,
        'funzionalita_gps': funzionalitaGps,
        'dr_31_presente': dr31Presente,
        'note': noteCtrl.text.trim(),
        'foto_urls': urlsFoto.join(','),
        'firma_driver_url': firmaDriverUrl,
        'stato_invio': 'bozza',
        'risposte_extra': risposteExtra,
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Controllo Automezzo salvato in bozza!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore salvataggio Automezzo: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => salvataggio = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Controllo Automezzo')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
          children: [
            TextField(
              controller: targaCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration:
                  const InputDecoration(labelText: 'Targa Veicolo *', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: driverCtrl,
              decoration: const InputDecoration(
                  labelText: 'Nome Driver / Conducente', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: kmCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Chilometri (Km)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            selettoreOpzioni('Stato e Pulizia Cabina', ['Conforme', 'Non Conforme'], statoCabina,
                (v) => setState(() => statoCabina = v)),
            selettoreOpzioni('Stato Vano di Carico', ['Conforme', 'Non Conforme'], vanoCarico,
                (v) => setState(() => vanoCarico = v)),
            selettoreOpzioni('Stato Carrozzeria', ['Integra', 'Danni Lievi', 'Danni Gravi'],
                carrozzeria, (v) => setState(() => carrozzeria = v)),
            if (carrozzeria != 'Integra') ...[
              const SizedBox(height: 6),
              TextField(
                controller: danniCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                    labelText: 'Descrizione Danni Carrozzeria', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 6),
            ],
            selettoreOpzioni('Libretto e Assicurazione', ['Presente', 'Mancante', 'Scaduta'],
                librettoAssic, (v) => setState(() => librettoAssic = v)),
            selettoreOpzioni('Stato Pneumatici', ['Conformi', 'Usurati', 'Da Sostituire'],
                pneumatici, (v) => setState(() => pneumatici = v)),
            selettoreOpzioni('Autorizzazione Utilizzo Mezzo', ['Sì', 'No'], autorizzazioneUtilizzo,
                (v) => setState(() => autorizzazioneUtilizzo = v)),
            selettoreOpzioni('Spie Avaria Accese sul Cruscotto', ['No', 'Sì'], spieAccese,
                (v) => setState(() => spieAccese = v)),
            selettoreOpzioni(
                'Dispositivi di Emergenza (Giubbotto/Triangolo)',
                ['Presenti', 'Mancanti'],
                dispositiviEmergenza,
                (v) => setState(() => dispositiviEmergenza = v)),
            selettoreOpzioni('Funzionalità GPS / Satellitare', ['Funzionante', 'Non Funzionante'],
                funzionalitaGps, (v) => setState(() => funzionalitaGps = v)),
            selettoreOpzioni('Modulo DR 31 Presente a Bordo', ['Sì', 'No'], dr31Presente,
                (v) => setState(() => dr31Presente = v)),
            if (domandeExtra.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('CONTROLLI AGGIUNTIVI',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
              ...domandeExtra.map((d) {
                final cod = d['codice_domanda'];
                final testo = d['testo_domanda'] ?? cod;
                return selettoreOpzioni(
                    testo, ['Sì', 'No', 'N.A.'], risposteExtra[cod] ?? 'Sì', (v) {
                  setState(() => risposteExtra[cod] = v);
                });
              }),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              maxLines: 3,
              decoration:
                  const InputDecoration(labelText: 'Note Generali', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
                        const Text('FOTO DEI 4 LATI DEL MEZZO:',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
            const SizedBox(height: 6),
            ...fotoLati.keys.map((lato) {
              final scattata = fotoLati[lato] != null;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: OutlinedButton.icon(
                  onPressed: () => scattaFotoLato(lato),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scattata ? Colors.green.shade800 : null,
                    side: BorderSide(color: scattata ? Colors.green : Colors.grey),
                  ),
                  icon: Icon(scattata ? Icons.check_circle : Icons.camera_alt),
                  label: Text(scattata ? '$lato (Foto Acquisita ✓)' : 'Scatta Foto: $lato'),
                ),
              );
            }),

            const SizedBox(height: 16),
            const Text('FIRMA DEL DRIVER:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
              child: Signature(
                  controller: firmaDriverCtrl, height: 140, backgroundColor: Colors.grey.shade100),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                  onPressed: () => firmaDriverCtrl.clear(), child: const Text('Cancella Firma')),
            ),
            const SizedBox(height: 12),
            salvataggio
                ? const Center(child: CircularProgressIndicator())
                : FilledButton.icon(
                    onPressed: salva,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                    icon: const Icon(Icons.save),
                    label: const Text('SALVA SCHEDA AUTOMEZZO'),
                  ),
          ],
        ),
      ),
    );
  }
}

class ModuloFondoCassaPage extends StatefulWidget {
  final String operatore;
  const ModuloFondoCassaPage({super.key, this.operatore = ''});

  @override
  State<ModuloFondoCassaPage> createState() => ModuloFondoCassaPageState();
}

class ModuloFondoCassaPageState extends State<ModuloFondoCassaPage> {
  final filialeCtrl = TextEditingController();
  final esattoreCtrl = TextEditingController();
  final athenaCtrl = TextEditingController();
  final scartiAthenaCtrl = TextEditingController(text: '0');
  final nonPresentiAthenaCtrl = TextEditingController(text: '0');
  final noteCtrl = TextEditingController();

  final b50Ctrl = TextEditingController(text: '0');
  final b20Ctrl = TextEditingController(text: '0');
  final b10Ctrl = TextEditingController(text: '0');
  final b5Ctrl = TextEditingController(text: '0');
  final m2Ctrl = TextEditingController(text: '0');
  final m1Ctrl = TextEditingController(text: '0');

  String riceviReportChange = 'Sì';
  String riceviReportMaturato = 'Sì';

  final firmaEsattoreCtrl = SignatureController(penStrokeWidth: 3, penColor: Colors.black);
  final firmaControllerCtrl = SignatureController(penStrokeWidth: 3, penColor: Colors.black);

  double contanteContato = 0.0;
  double totaleRilevato = 0.0;
  double differenza = 0.0;
  bool salvataggio = false;

  void ricalcolaTutto() {
    final n50 = int.tryParse(b50Ctrl.text.trim()) ?? 0;
    final n20 = int.tryParse(b20Ctrl.text.trim()) ?? 0;
    final n10 = int.tryParse(b10Ctrl.text.trim()) ?? 0;
    final n5 = int.tryParse(b5Ctrl.text.trim()) ?? 0;
    final n2 = int.tryParse(m2Ctrl.text.trim()) ?? 0;
    final n1 = int.tryParse(m1Ctrl.text.trim()) ?? 0;

    final contato =
        (n50 * 50.0) + (n20 * 20.0) + (n10 * 10.0) + (n5 * 5.0) + (n2 * 2.0) + (n1 * 1.0);
    final scarti = double.tryParse(scartiAthenaCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final nonPresenti = double.tryParse(nonPresentiAthenaCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final athena = double.tryParse(athenaCtrl.text.replaceAll(',', '.')) ?? 0.0;

    final rilevato = contato + scarti + nonPresenti;
    setState(() {
      contanteContato = contato;
      totaleRilevato = rilevato;
      differenza = rilevato - athena;
    });
  }
  Widget rigaTaglio(String etichetta, int valoreUnitario, TextEditingController ctrl) {
    final pezzi = int.tryParse(ctrl.text.trim()) ?? 0;
    final subtotale = pezzi * valoreUnitario;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 115,
            child: Text(etichetta, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              onChanged: (val) => ricalcolaTutto(),
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Quantità',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              '€ ${subtotale.toStringAsFixed(2)}',
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> salva() async {
    if (esattoreCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Inserisci il Nome Esattore / Cassiere!'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => salvataggio = true);
    try {
      final storage = Supabase.instance.client.storage.from('allegati');
      final ts = DateTime.now().millisecondsSinceEpoch;
      final esattoreSlug = esattoreCtrl.text.trim().toUpperCase().replaceAll(' ', '_');

      String firmaEsattoreUrl = '';
      if (firmaEsattoreCtrl.isNotEmpty) {
        final bytes = await firmaEsattoreCtrl.toPngBytes();
        if (bytes != null) {
          final path = 'firme/cassa_esattore_${esattoreSlug}_$ts.png';
          await storage.uploadBinary(path, bytes);
          firmaEsattoreUrl = storage.getPublicUrl(path);
        }
      }

      String firmaControllerUrl = '';
      if (firmaControllerCtrl.isNotEmpty) {
        final bytes = await firmaControllerCtrl.toPngBytes();
        if (bytes != null) {
          final path = 'firme/cassa_controller_${esattoreSlug}_$ts.png';
          await storage.uploadBinary(path, bytes);
          firmaControllerUrl = storage.getPublicUrl(path);
        }
      }

      final n50 = int.tryParse(b50Ctrl.text.trim()) ?? 0;
      final n20 = int.tryParse(b20Ctrl.text.trim()) ?? 0;
      final n10 = int.tryParse(b10Ctrl.text.trim()) ?? 0;
      final n5 = int.tryParse(b5Ctrl.text.trim()) ?? 0;
      final n2 = int.tryParse(m2Ctrl.text.trim()) ?? 0;
      final n1 = int.tryParse(m1Ctrl.text.trim()) ?? 0;

      final athena = double.tryParse(athenaCtrl.text.replaceAll(',', '.')) ?? 0.0;
      final scarti = double.tryParse(scartiAthenaCtrl.text.replaceAll(',', '.')) ?? 0.0;
      final nonPresenti = double.tryParse(nonPresentiAthenaCtrl.text.replaceAll(',', '.')) ?? 0.0;

      final dettaglioTagli = jsonEncode({
        'banconote_50': n50,
        'banconote_20': n20,
        'banconote_10': n10,
        'banconote_5': n5,
        'monete_2': n2,
        'monete_1': n1,
      });

      await Supabase.instance.client.from('verifica_fondo_cassa').insert({
                'informazioni_cronologiche':
            '${DateTime.now().day.toString().padLeft(2, '0')}/${DateTime.now().month.toString().padLeft(2, '0')}/${DateTime.now().year} ${DateTime.now().hour.toString().padLeft(2, '0')}.${DateTime.now().minute.toString().padLeft(2, '0')}.${DateTime.now().second.toString().padLeft(2, '0')}',

        'operatore': widget.operatore,
        'nome_esattore_cassiere': esattoreCtrl.text.trim(),
        'nome_esattore': esattoreCtrl.text.trim(),
        'nome_controller': widget.operatore,
        'filiale': filialeCtrl.text.trim(),
        'importo_fondo_cassa_athena': athena,
        'fondo_teorico': athena,
        'importo_fondo_cassa_contato': contanteContato,
        'banconote_50': n50,
        'banconote_20': n20,
        'banconote_10': n10,
        'banconote_5': n5,
        'monete_2': n2,
        'monete_1': n1,
        'dettaglio_tagli_json': dettaglioTagli,
        'scarti_athena': scarti,
        'non_presenti_athena': nonPresenti,
        'totale_rilevato': totaleRilevato,
        'differenza': differenza,
        'ricevi_report_change': riceviReportChange,
        'ricevi_report_maturato': riceviReportMaturato,
        'note': noteCtrl.text.trim(),
        'firma_esattore_url': firmaEsattoreUrl,
        'firma_controller_url': firmaControllerUrl,
        'stato_invio': 'bozza',
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Verifica Fondo Cassa salvata in bozza!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore Fondo Cassa: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => salvataggio = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isZero = differenza.abs() < 0.01;
    return Scaffold(
      appBar: AppBar(title: const Text('Verifica Fondo Cassa')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
          children: [
            TextField(
              controller: filialeCtrl,
              decoration:
                  const InputDecoration(labelText: 'Filiale', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: esattoreCtrl,
              decoration: const InputDecoration(
                  labelText: 'Nome Esattore / Cassiere *', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: athenaCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (val) => ricalcolaTutto(),
              decoration: const InputDecoration(
                  labelText: 'Importo Fondo Cassa Athena (€)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            const Text('CONTEGGIO BANCONOTE E MONETE',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    rigaTaglio('Banconote 50 €', 50, b50Ctrl),
                    rigaTaglio('Banconote 20 €', 20, b20Ctrl),
                    rigaTaglio('Banconote 10 €', 10, b10Ctrl),
                    rigaTaglio('Banconote 5 €', 5, b5Ctrl),
                    rigaTaglio('Monete 2 €', 2, m2Ctrl),
                    rigaTaglio('Monete 1 €', 1, m1Ctrl),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                                                const Expanded(
                          child: Text('Totale Contante Contato:',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ),

                        Text('€ ${contanteContato.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: scartiAthenaCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (val) => ricalcolaTutto(),
                    decoration: const InputDecoration(
                        labelText: 'Scarti Athena (€)', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: nonPresentiAthenaCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (val) => ricalcolaTutto(),
                    decoration: const InputDecoration(
                        labelText: 'Non Presenti Athena (€)', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              color: isZero ? Colors.green.shade50 : Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Totale Rilevato:'),
                        Text('€ ${totaleRilevato.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Differenza Cassa:',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(
                          '€ ${differenza.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: isZero ? Colors.green.shade800 : Colors.red.shade800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
Card(
child: Padding(
padding: const EdgeInsets.all(12),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text('Ricevi regolarmente Report Change?',
style: TextStyle(fontWeight: FontWeight.w600)),
Wrap(
spacing: 8,
children: ['Sì', 'No']
.map((o) => ChoiceChip(
label: Text(o),
selected: riceviReportChange == o,
onSelected: (sel) => setState(() => riceviReportChange = o),
))
.toList(),
),
const SizedBox(height: 8),
const Text('Ricevi regolarmente Report Maturato?',
style: TextStyle(fontWeight: FontWeight.w600)),
Wrap(
spacing: 8,
children: ['Sì', 'No']
.map((o) => ChoiceChip(
label: Text(o),
selected: riceviReportMaturato == o,
onSelected: (sel) => setState(() => riceviReportMaturato = o),
))
.toList(),
),
],
),
),
),
const SizedBox(height: 10),
TextField(
controller: noteCtrl,
maxLines: 3,
decoration:
const InputDecoration(labelText: 'Note Verifica', border: OutlineInputBorder()),
),
const SizedBox(height: 16),
const Text('FIRMA ESATTORE / CASSIERE:', style: TextStyle(fontWeight: FontWeight.bold)),
const SizedBox(height: 6),
Container(
decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
child: Signature(
controller: firmaEsattoreCtrl, height: 130, backgroundColor: Colors.grey.shade100),
),
Align(
alignment: Alignment.centerRight,
child: TextButton(
onPressed: () => firmaEsattoreCtrl.clear(),
child: const Text('Cancella Firma Esattore')),
),
const SizedBox(height: 8),
const Text('FIRMA CONTROLLER:', style: TextStyle(fontWeight: FontWeight.bold)),
const SizedBox(height: 6),
Container(
decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
child: Signature(
controller: firmaControllerCtrl,
height: 130,
backgroundColor: Colors.grey.shade100),
),
Align(
alignment: Alignment.centerRight,
child: TextButton(
onPressed: () => firmaControllerCtrl.clear(),
child: const Text('Cancella Firma Controller')),
),
const SizedBox(height: 16),
salvataggio
? const Center(child: CircularProgressIndicator())
: FilledButton.icon(
onPressed: salva,
style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
icon: const Icon(Icons.save),
label: const Text('SALVA VERIFICA FONDO CASSA'),
),
],
),
),
);
}
}