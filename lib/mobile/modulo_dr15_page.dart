import 'package:flutter/material.dart';
import 'package:signature/signature.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ModuloDr15Page extends StatefulWidget {
  final Map<String, dynamic>? locale;
  const ModuloDr15Page({super.key, this.locale});

  @override
  State<ModuloDr15Page> createState() => ModuloDr15PageState();
}

class ModuloDr15PageState extends State<ModuloDr15Page> {
  final codCtrl = TextEditingController();
  final nomeCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  int vAssistenza = 5, vPuntualita = 5, vCommerciale = 5, vGenerale = 5;
  bool salvataggio = false;
  final firmaCtrl = SignatureController(penStrokeWidth: 3, penColor: Colors.black);

  @override
  void initState() {
    super.initState();
    if (widget.locale != null) {
      codCtrl.text = '${widget.locale!['id_locale'] ?? ''}';
      nomeCtrl.text = '${widget.locale!['nome'] ?? ''}';
    }
  }

  Widget votoCard(String titolo, int val, Function(int) onSet) {
    final scala = List.generate(5, (i) => i + 1);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.of({
            Text(titolo, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: scala
                  .map((n) => ChoiceChip(
                      label: Text('$n'), selected: val == n, onSelected: (_) => onSet(n)))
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
      final storage = Supabase.instance.client.storage.from('allegati');
      final cod = codCtrl.text.trim().isEmpty ? 'NO_COD' : codCtrl.text.trim().toUpperCase();
      final ts = DateTime.now().millisecondsSinceEpoch;
      String firmaUrl = '';

      if (firmaCtrl.isNotEmpty) {
        final bytes = await firmaCtrl.toPngBytes();
        if (bytes != null) {
          final path = 'firme/dr15_${cod}_$ts.png';
          await storage.uploadBinary(path, bytes);
          firmaUrl = storage.getPublicUrl(path);
        }
      }

      await Supabase.instance.client.from('intervista_soddisfazione').insert({
        'codice_cliente': cod,
        'nome_locale': nomeCtrl.text.trim(),
        'voto_assistenza_tecnica': vAssistenza,
        'voto_puntualita_esazione': vPuntualita,
        'voto_rapporto_commerciale': vCommerciale,
        'voto_soddisfazione_generale': vGenerale,
        'suggerimenti_note': noteCtrl.text.trim(),
        'firma_esercente_url': firmaUrl,
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Intervista DR 15 e Firma salvate su Supabase!'),
            backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore DR 15: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => salvataggio = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Intervista DR 15')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
          children: List.of({
            TextField(
                controller: codCtrl,
                decoration:
                    const InputDecoration(labelText: 'Codice Cliente', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(
                controller: nomeCtrl,
                decoration:
                    const InputDecoration(labelText: 'Nome Locale', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            votoCard('Qualità Assistenza Tecnica (1-5)', vAssistenza,
                (v) => setState(() => vAssistenza = v)),
            votoCard('Puntualità Giro Esazione (1-5)', vPuntualita,
                (v) => setState(() => vPuntualita = v)),
            votoCard('Rapporto Commerciale (1-5)', vCommerciale,
                (v) => setState(() => vCommerciale = v)),
            votoCard(
                'Soddisfazione Generale (1-5)', vGenerale, (v) => setState(() => vGenerale = v)),
            const SizedBox(height: 10),
            TextField(
                controller: noteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                    labelText: 'Suggerimenti / Note Esercente', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            const Text('FIRMA DELL\'ESERCENTE:', style: TextStyle(fontWeight: FontWeight.bold)),
            Container(
              decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
              child:
                  Signature(controller: firmaCtrl, height: 120, backgroundColor: Colors.grey.shade100),
            ),
            TextButton(onPressed: () => firmaCtrl.clear(), child: const Text('Cancella Firma')),
            const SizedBox(height: 8),
            salvataggio
                ? const Center(child: CircularProgressIndicator())
                : FilledButton.icon(
                    onPressed: salva,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                    icon: const Icon(Icons.save),
                    label: const Text('SALVA INTERVISTA DR 15'),
                  ),
          }),
        ),
      ),
    );
  }
}
