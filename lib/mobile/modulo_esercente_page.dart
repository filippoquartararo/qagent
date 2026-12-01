import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ModuloEsercentePage extends StatefulWidget {
  final Map<String, dynamic>? locale;
  const ModuloEsercentePage({super.key, this.locale});

  @override
  State<ModuloEsercentePage> createState() => ModuloEsercentePageState();
}

class ModuloEsercentePageState extends State<ModuloEsercentePage> {
  final codCtrl = TextEditingController();
  final nomeCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  String tabProibiti = 'SI', divMinori = 'SI', regolamenti = 'SI';
  String licenza = 'SI', vetrine = 'SI', decoro = 'Buono';
  List<XFile> foto = List.empty();
  bool salvataggio = false;

  @override
  void initState() {
    super.initState();
    if (widget.locale != null) {
      codCtrl.text = '${widget.locale!['id_locale'] ?? ''}';
      nomeCtrl.text = '${widget.locale!['nome'] ?? ''}';
    }
  }

  Future<void> scattaFoto() async {
    final img = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70);
    if (img != null) setState(() => foto = List.of({...foto, img}));
  }

  Widget chipSiNo(String titolo, String val, Function(String) onSet) {
    final opzioni = List.of({'SI', 'NO', 'N/A'});
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.of({
            Text(
              titolo,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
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
      final storage = Supabase.instance.client.storage.from('allegati');
      final cod = codCtrl.text.trim().isEmpty ? 'NO_COD' : codCtrl.text.trim().toUpperCase();
      final ts = DateTime.now().millisecondsSinceEpoch;
      final urls = List<String>.empty(growable: true);

      for (int i = 0; i < foto.length; i++) {
        final bytes = await File(foto[i].path).readAsBytes();
        final path = 'esercenti/${cod}_${ts}_$i.jpg';
        await storage.uploadBinary(path, bytes);
        urls.add(storage.getPublicUrl(path));
      }

      await Supabase.instance.client.from('controllo_esercente').insert({
        'codice_cliente': cod,
        'ragione_sociale': nomeCtrl.text.trim(),
        'tabella_giochi_proibiti': tabProibiti,
        'divieto_minori': divMinori,
        'regolamenti_esposti': regolamenti,
        'licenza_tulps': licenza,
        'vetrine_conformi': vetrine,
        'decoro_sala': decoro,
        'note': noteCtrl.text.trim(),
        'foto_urls': urls.join('\n'),
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Controllo Esercente salvato su Supabase!'),
            backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => salvataggio = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final livelliDecoro = List.of({'Ottimo', 'Buono', 'Discreto', 'Scarso'});
    return Scaffold(
      appBar: AppBar(title: const Text('Controllo Esercente')),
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
                decoration: const InputDecoration(
                    labelText: 'Ragione Sociale / Nome Bar', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            chipSiNo('Tabella Giochi Proibiti Esposta', tabProibiti,
                (v) => setState(() => tabProibiti = v)),
            chipSiNo('Cartello Divieto Minori 18 Esposto', divMinori,
                (v) => setState(() => divMinori = v)),
            chipSiNo('Regolamenti di Gioco Esposti', regolamenti,
                (v) => setState(() => regolamenti = v)),
            chipSiNo('Licenza TULPS Art. 86/88 Valida', licenza, (v) => setState(() => licenza = v)),
            chipSiNo('Vetrine e Oscuramento Conformi', vetrine, (v) => setState(() => vetrine = v)),
            const SizedBox(height: 10),
            Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: List.of({
                    const Text('Decoro e Pulizia Sala:',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: livelliDecoro
                          .map((d) => ChoiceChip(
                              label: Text(d),
                              selected: decoro == d,
                              onSelected: (_) => setState(() => decoro = d)))
                          .toList(),
                    ),
                  }),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration:
                    const InputDecoration(labelText: 'Note / Rilievi', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            OutlinedButton.icon(
                onPressed: scattaFoto,
                icon: const Icon(Icons.camera_alt),
                label: Text('Allega Foto Locale (${foto.length})')),
            const SizedBox(height: 16),
            salvataggio
                ? const Center(child: CircularProgressIndicator())
                : FilledButton.icon(
                    onPressed: salva,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                    icon: const Icon(Icons.save),
                    label: const Text('SALVA CONTROLLO ESERCENTE'),
                  ),
          }),
        ),
      ),
    );
  }
}
