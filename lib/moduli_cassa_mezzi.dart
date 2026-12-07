import 'package:flutter/material.dart';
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
  final kmCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  String carrozzeria = 'SI', gomme = 'SI', tagliando = 'SI', pulizia = 'SI';
  bool salvataggio = false;

  Widget chipSiNo(String titolo, String val, Function(String) onSet) {
    final opzioni = List.of({'SI', 'NO'});
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.of({
            Expanded(child: Text(titolo, style: const TextStyle(fontSize: 14))),
            Wrap(
              spacing: 6,
              children: opzioni
                  .map((o) => ChoiceChip(
                      label: Text(o), selected: val == o, onSelected: (_) => onSet(o)))
                  .toList(),
            ),
          }),
        ),
      ),
    );
  }

  Future<void> salva() async {
    setState(() => salvataggio = true);
    try {
      await Supabase.instance.client.from('controllo_automezzo').insert({
        'operatore': widget.operatore,
        'targa': targaCtrl.text.trim().toUpperCase(),
        'km_attuali': int.tryParse(kmCtrl.text.trim()) ?? 0,
        'carrozzeria_ok': carrozzeria,
        'pneumatici_ok': gomme,
        'documenti_tagliando_ok': tagliando,
        'pulizia_interna_ok': pulizia,
        'note': noteCtrl.text.trim(),
        'stato_invio': 'bozza',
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
        SnackBar(content: Text('Errore Automezzo: $e'), backgroundColor: Colors.red),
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
          children: List.of({
            TextField(
                controller: targaCtrl,
                decoration:
                    const InputDecoration(labelText: 'Targa Veicolo', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(
                controller: kmCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Km Attuali', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            chipSiNo('Carrozzeria Integra (No Danni)', carrozzeria,
                (v) => setState(() => carrozzeria = v)),
            chipSiNo('Stato Pneumatici Conforme', gomme, (v) => setState(() => gomme = v)),
            chipSiNo(
                'Documenti / Tagliando / Assic.', tagliando, (v) => setState(() => tagliando = v)),
            chipSiNo('Pulizia Interna Cabina OK', pulizia, (v) => setState(() => pulizia = v)),
            const SizedBox(height: 10),
            TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Segnalazioni / Anomalie Mezzo', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            salvataggio
                ? const Center(child: CircularProgressIndicator())
                : FilledButton.icon(
                    onPressed: salva,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                    icon: const Icon(Icons.save),
                    label: const Text('SALVA SCHEDA AUTOMEZZO'),
                  ),
          }),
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
  final esattoreCtrl = TextEditingController();
  final teoricoCtrl = TextEditingController();
  final contatoCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  final firmaCtrl = SignatureController(penStrokeWidth: 3, penColor: Colors.black);
  double differenza = 0.0;
  bool salvataggio = false;

  void calcolaDiff() {
    final t = double.tryParse(teoricoCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final c = double.tryParse(contatoCtrl.text.replaceAll(',', '.')) ?? 0.0;
    setState(() => differenza = c - t);
  }

  Future<void> salva() async {
    setState(() => salvataggio = true);
    try {
      final storage = Supabase.instance.client.storage.from('allegati');
      final ts = DateTime.now().millisecondsSinceEpoch;
      final esattoreSlug =
          esattoreCtrl.text.trim().isEmpty ? 'ESATTORE' : esattoreCtrl.text.trim().toUpperCase();
      String firmaUrl = '';

      if (firmaCtrl.isNotEmpty) {
        final bytes = await firmaCtrl.toPngBytes();
        if (bytes != null) {
          final path = 'firme/cassa_${esattoreSlug}_$ts.png';
          await storage.uploadBinary(path, bytes);
          firmaUrl = storage.getPublicUrl(path);
        }
      }

      await Supabase.instance.client.from('verifica_fondo_cassa').insert({
        'operatore': widget.operatore,
        'esattore': esattoreCtrl.text.trim(),
        'importo_teorico': double.tryParse(teoricoCtrl.text.replaceAll(',', '.')) ?? 0.0,
        'importo_contato': double.tryParse(contatoCtrl.text.replaceAll(',', '.')) ?? 0.0,
        'differenza': differenza,
        'note': noteCtrl.text.trim(),
        'firma_esattore_url': firmaUrl,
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
          children: List.of({
            TextField(
                controller: esattoreCtrl,
                decoration:
                    const InputDecoration(labelText: 'Nome Esattore', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(
              controller: teoricoCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => calcolaDiff(),
              decoration: const InputDecoration(
                  labelText: 'Importo Teorico a Sistema (€)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: contatoCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => calcolaDiff(),
              decoration: const InputDecoration(
                  labelText: 'Importo Effettivo Contato (€)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isZero ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Differenza Cassa: € ${differenza.toStringAsFixed(2)}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isZero ? Colors.green.shade800 : Colors.red.shade800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Note Giustificative', border: OutlineInputBorder())),
            const SizedBox(height: 14),
            const Text("FIRMA DELL'ESATTORE:", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
              child:
                  Signature(controller: firmaCtrl, height: 130, backgroundColor: Colors.grey.shade100),
            ),
            TextButton(onPressed: () => firmaCtrl.clear(), child: const Text('Cancella Firma')),
            const SizedBox(height: 10),
            salvataggio
                ? const Center(child: CircularProgressIndicator())
                : FilledButton.icon(
                    onPressed: salva,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                    icon: const Icon(Icons.save),
                    label: const Text('SALVA VERIFICA CASSA'),
                  ),
          }),
        ),
      ),
    );
  }
}
