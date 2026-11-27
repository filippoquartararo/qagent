import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:signature/signature.dart';
import 'dart:io';


class ModuloAutomezzoPage extends StatefulWidget {
  const ModuloAutomezzoPage({super.key});

  @override
  State<ModuloAutomezzoPage> createState() => ModuloAutomezzoPageState();
}

class ModuloAutomezzoPageState extends State<ModuloAutomezzoPage> {
  final targaCtrl = TextEditingController();
  final driverCtrl = TextEditingController();
  final kmCtrl = TextEditingController();
  final danniCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  int statoCabina = 5, vanoCarico = 5, carrozzeria = 5;
  String pneumatici = '4 stagioni';
  final Map<String, String> check = {
    'Libretto e assicurazione': 'Sì',
    'Autorizzazione utilizzo': 'Sì',
    'Spie accese': 'No',
    'Dispositivi d\'emergenza': 'Sì',
    'Funzionalità GPS': 'Sì',
    'DR 31 presente': 'Sì',
  };
  final List<String> latiFoto = List.of({
    'Anteriore',
    'Posteriore',
    'Fiancata Destra',
    'Fiancata Sinistra',
    'Interno Cabina',
    'Interno Vano Carico',
    'Altro / Dettaglio Danni',
  });
  final Map<String, XFile> fotoMappa = {};
  bool salvataggioInCorso = false;
  final firmaCtrl = SignatureController(penStrokeWidth: 3, penColor: Colors.black);

  Widget votoRow(String label, int val, Function(int) onSet) {
    final scala = List.generate(5, (i) => i + 1);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.of({
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: scala
                  .map((n) => ChoiceChip(
                        label: Text('$n'),
                        selected: val == n,
                        onSelected: (_) => onSet(n),
                      ))
                  .toList(),
            ),
          }),
        ),
      ),
    );
  }

  Future<void> scattaLato(String lato) async {
    final img = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70);
    if (img != null) setState(() => fotoMappa[lato] = img);
  }

  Future<void> salvaTutto() async {
    setState(() => salvataggioInCorso = true);
    try {
      final storage = Supabase.instance.client.storage.from('allegati');
      final targaPulita = targaCtrl.text.trim().isEmpty
          ? 'SENZA_TARGA'
          : targaCtrl.text.trim().toUpperCase().replaceAll(' ', '');
      final dataOggi = DateTime.now().toIso8601String().split('T').first;
      final ts = DateTime.now().millisecondsSinceEpoch;
      final List<String> urlsFoto = List.empty(growable: true);

      for (var entry in fotoMappa.entries) {
        final latoPulito = entry.key.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
        final path = 'automezzi/${targaPulita}_${dataOggi}_${latoPulito}_$ts.jpg';
        await storage.upload(path, File(entry.value.path));
        urlsFoto.add('${entry.key}: ${storage.getPublicUrl(path)}');
      }

      String firmaUrl = '';
      if (firmaCtrl.isNotEmpty) {
        final bytes = await firmaCtrl.toPngBytes();
        if (bytes != null) {
          final pathFirma = 'firme/${targaPulita}_${dataOggi}_driver_$ts.png';
          await storage.uploadBinary(pathFirma, bytes);
          firmaUrl = storage.getPublicUrl(pathFirma);
        }
      }

      await Supabase.instance.client.from('controllo_automezzo').insert({
        'targa': targaCtrl.text.trim().toUpperCase(),
        'driver': driverCtrl.text.trim(),
        'km': int.tryParse(kmCtrl.text) ?? 0,
        'stato_cabina': '$statoCabina',
        'vano_carico': '$vanoCarico',
        'carrozzeria': '$carrozzeria',
        'descrizione_danni_carrozzeria': danniCtrl.text,
        'libretto_e_assicurazione': check['Libretto e assicurazione'],
        'pneumatici': pneumatici,
        'autorizzazione_utilizzo': check['Autorizzazione utilizzo'],
        'spie_accese': check['Spie accese'],
        'dispositivi_emergenza': check['Dispositivi d\'emergenza'],
        'funzionalita_gps': check['Funzionalità GPS'],
        'note': noteCtrl.text,
        'dr_31_presente': check['DR 31 presente'],
        'foto_urls': urlsFoto.join('\n'),
        'firma_driver_url': firmaUrl,
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Scheda, Foto per lato e Firma salvate su Supabase!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore salvataggio: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => salvataggioInCorso = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Controllo Automezzo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: List.of({
          TextField(
              controller: targaCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Targa', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(
              controller: driverCtrl,
              decoration:
                  const InputDecoration(labelText: 'Nome Driver', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(
              controller: kmCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Km attuali', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          votoRow('Stato cabina', statoCabina, (v) => setState(() => statoCabina = v)),
          votoRow('Vano carico', vanoCarico, (v) => setState(() => vanoCarico = v)),
          votoRow('Carrozzeria', carrozzeria, (v) => setState(() => carrozzeria = v)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: pneumatici,
            decoration:
                const InputDecoration(labelText: 'Pneumatici', border: OutlineInputBorder()),
            items: List.of({'Estivi', 'Invernali', '4 stagioni', 'Da sostituire'})
                .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                .toList(),
            onChanged: (v) => setState(() => pneumatici = v!),
          ),
          const SizedBox(height: 8),
          ...check.keys.map((k) => SwitchListTile(
                title: Text(k),
                value: check[k] == 'Sì',
                onChanged: (val) => setState(() => check[k] = val ? 'Sì' : 'No'),
              )),
          TextField(
              controller: danniCtrl,
              decoration: const InputDecoration(
                  labelText: 'Descrizione danni carrozzeria', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Note', border: OutlineInputBorder())),
          const SizedBox(height: 16),
          const Text('DOCUMENTAZIONE FOTOGRAFICA VEICOLO:',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
          const SizedBox(height: 8),
          ...latiFoto.map((lato) {
            final scattata = fotoMappa.containsKey(lato);
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: scattata ? Colors.green.shade50 : null,
                  side: BorderSide(color: scattata ? Colors.green : Colors.grey),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                onPressed: () => scattaLato(lato),
                icon: Icon(scattata ? Icons.check_circle : Icons.camera_alt,
                    color: scattata ? Colors.green : Colors.indigo),
                label: Text(scattata ? '$lato (Foto acquisita - Tocca per rifare)' : lato),
              ),
            );
          }),
          const SizedBox(height: 16),
          const Text('FIRMA DEL DRIVER:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
            child: Signature(controller: firmaCtrl, height: 150, backgroundColor: Colors.grey.shade100),
          ),
          TextButton(onPressed: () => firmaCtrl.clear(), child: const Text('Cancella Firma')),
          salvataggioInCorso
              ? const Center(child: CircularProgressIndicator())
              : FilledButton.icon(
                  onPressed: salvaTutto,
                  icon: const Icon(Icons.save),
                  label: const Text('SALVA CONTROLLO AUTOMEZZO'),
                ),
        }),
      ),
    );
  }
}



class ModuloFondoCassaPage extends StatefulWidget {
  const ModuloFondoCassaPage({super.key});

  @override
  State<ModuloFondoCassaPage> createState() => ModuloFondoCassaPageState();
}

class ModuloFondoCassaPageState extends State<ModuloFondoCassaPage> {
  String filiale = 'Palermo';
  final esattoreCtrl = TextEditingController();
  final controllerCtrl = TextEditingController();
  final teoricoCtrl = TextEditingController(text: '2000');
  final Map<double, TextEditingController> tagli = {
    50.0: TextEditingController(text: '0'),
    20.0: TextEditingController(text: '0'),
    10.0: TextEditingController(text: '0'),
    5.0: TextEditingController(text: '0'),
    2.0: TextEditingController(text: '0'),
    1.0: TextEditingController(text: '0'),
  };
  final scartiAthenaCtrl = TextEditingController(text: '0');
  final nonInAthenaCtrl = TextEditingController(text: '0');
  final noteCtrl = TextEditingController();
  bool salvataggio = false;
  final firmaEsattore = SignatureController(penStrokeWidth: 3, penColor: Colors.black);
  final firmaController = SignatureController(penStrokeWidth: 3, penColor: Colors.indigo);

  double get totaleContante {
    double sum = 0;
    tagli.forEach((valore, ctrl) {
      sum += valore * (int.tryParse(ctrl.text) ?? 0);
    });
    return sum +
        (double.tryParse(scartiAthenaCtrl.text) ?? 0) +
        (double.tryParse(nonInAthenaCtrl.text) ?? 0);
  }

  double get differenza => totaleContante - (double.tryParse(teoricoCtrl.text) ?? 0);

  Future<void> salvaFondoCassa() async {
    setState(() => salvataggio = true);
    try {
      final storage = Supabase.instance.client.storage.from('allegati');
      final ts = DateTime.now().millisecondsSinceEpoch;
      final dataOggi = DateTime.now().toIso8601String().split('T').first;
      String urlEsattore = '';
      String urlController = '';

      if (firmaEsattore.isNotEmpty) {
        final b1 = await firmaEsattore.toPngBytes();
        if (b1 != null) {
          final p1 = 'firme/cassa_${filiale}_${dataOggi}_esattore_$ts.png';
          await storage.uploadBinary(p1, b1);
          urlEsattore = storage.getPublicUrl(p1);
        }
      }
      if (firmaController.isNotEmpty) {
        final b2 = await firmaController.toPngBytes();
        if (b2 != null) {
          final p2 = 'firme/cassa_${filiale}_${dataOggi}_controller_$ts.png';
          await storage.uploadBinary(p2, b2);
          urlController = storage.getPublicUrl(p2);
        }
      }

      await Supabase.instance.client.from('verifica_fondo_cassa').insert({
        'filiale': filiale,
        'nome_esattore': esattoreCtrl.text.trim(),
        'nome_controller': controllerCtrl.text.trim(),
        'fondo_teorico': double.tryParse(teoricoCtrl.text) ?? 0,
        'banconote_50': int.tryParse(tagli[50.0]!.text) ?? 0,
        'banconote_20': int.tryParse(tagli[20.0]!.text) ?? 0,
        'banconote_10': int.tryParse(tagli[10.0]!.text) ?? 0,
        'banconote_5': int.tryParse(tagli[5.0]!.text) ?? 0,
        'monete_2': int.tryParse(tagli[2.0]!.text) ?? 0,
        'monete_1': int.tryParse(tagli[1.0]!.text) ?? 0,
        'scarti_athena': double.tryParse(scartiAthenaCtrl.text) ?? 0,
        'non_presenti_athena': double.tryParse(nonInAthenaCtrl.text) ?? 0,
        'totale_rilevato': totaleContante,
        'differenza': differenza,
        'note': noteCtrl.text.trim(),
        'firma_esattore_url': urlEsattore,
        'firma_controller_url': urlController,
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verifica Fondo Cassa e Firme salvate su Supabase!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore salvataggio: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => salvataggio = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verifica Fondo Cassa')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: List.of({
          DropdownButtonFormField<String>(
            value: filiale,
            decoration: const InputDecoration(labelText: 'Filiale', border: OutlineInputBorder()),
            items: List.of({'Palermo', 'Catania', 'Messina', 'Trapani', 'Agrigento'})
                .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                .toList(),
            onChanged: (v) => setState(() => filiale = v!),
          ),
          const SizedBox(height: 10),
          TextField(
              controller: esattoreCtrl,
              decoration:
                  const InputDecoration(labelText: 'Nome Esattore', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(
              controller: controllerCtrl,
              decoration: const InputDecoration(
                  labelText: 'Nome Controller', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(
            controller: teoricoCtrl,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
                labelText: 'Fondo Cassa Teorico (€)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 14),
          const Text('DISTINTA TAGLI (Quantità pezzi):',
              style: TextStyle(fontWeight: FontWeight.bold)),
          ...tagli.entries.map((e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: List.of({
                    SizedBox(width: 100, child: Text('Taglio € ${e.key.toStringAsFixed(0)}')),
                    Expanded(
                      child: TextField(
                        controller: e.value,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration:
                            const InputDecoration(isDense: true, border: OutlineInputBorder()),
                      ),
                    ),
                  }),
                ),
              )),
          const SizedBox(height: 10),
          TextField(
            controller: scartiAthenaCtrl,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
                labelText: 'Scarti Athena (€)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: nonInAthenaCtrl,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
                labelText: 'Importi non presenti su Athena (€)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Note', border: OutlineInputBorder())),
          const SizedBox(height: 14),
          Card(
            color: differenza == 0 ? Colors.green.shade50 : Colors.orange.shade50,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: List.of({
                  Text('Totale Rilevato: € ${totaleContante.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('Differenza: € ${differenza.toStringAsFixed(2)}',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: differenza == 0 ? Colors.green : Colors.red)),
                }),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('FIRMA ESATTORE:', style: TextStyle(fontWeight: FontWeight.bold)),
          Container(
            decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
            child: Signature(controller: firmaEsattore, height: 110, backgroundColor: Colors.grey.shade100),
          ),
          TextButton(onPressed: () => firmaEsattore.clear(), child: const Text('Pulisci')),
          const Text('FIRMA CONTROLLER:', style: TextStyle(fontWeight: FontWeight.bold)),
          Container(
            decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
            child: Signature(controller: firmaController, height: 110, backgroundColor: Colors.grey.shade100),
          ),
          TextButton(onPressed: () => firmaController.clear(), child: const Text('Pulisci')),
          salvataggio
              ? const Center(child: CircularProgressIndicator())
              : FilledButton.icon(
                  onPressed: salvaFondoCassa,
                  icon: const Icon(Icons.check_circle),
                  label: const Text('CHIUDI E SALVA VERIFICA CASSA'),
                ),
        }),
      ),
    );
  }
}



class DocumentiProtettiPage extends StatefulWidget {
  const DocumentiProtettiPage({super.key});

  @override
  State<DocumentiProtettiPage> createState() => DocumentiProtettiPageState();
}

class DocumentiProtettiPageState extends State<DocumentiProtettiPage> {
  final List<String> docs = List.of({
    'Contratto_Esercente.pdf (Solo lettura)',
    'Licenza_Questura.pdf (Solo lettura)',
    'Foto_Posizionamento_AWP.jpg',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Foto & Documenti Protetti')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: List.of({
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.amber.shade100,
              child: const Text(
                'Sicurezza attiva: download e condivisione disabilitati.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () async {
                final f = await ImagePicker().pickImage(source: ImageSource.camera);
                if (f != null) setState(() => docs.add('Foto_Punto_Vendita_${docs.length}.jpg'));
              },
              icon: const Icon(Icons.add_a_photo),
              label: const Text('SCATTA FOTO PUNTO VENDITA'),
            ),
             SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: docs.length,
                itemBuilder: (_, i) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.lock_outline, color: Colors.indigo),
                    title: Text(docs.elementAt(i)),
                    onTap: () => showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: Text(docs.elementAt(i)),
                        content: const Text('Anteprima protetta in-app (nessun salvataggio su telefono).'),
                        actions: List.of({
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CHIUDI'))
}),
),
),
),
),
),
),
}),
),
),
);
}
}
