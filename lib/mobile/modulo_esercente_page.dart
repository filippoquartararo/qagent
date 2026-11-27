import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ModuloEsercentePage extends StatefulWidget {
  const ModuloEsercentePage({super.key});

  @override
  State<ModuloEsercentePage> createState() => ModuloEsercentePageState();
}

class ModuloEsercentePageState extends State<ModuloEsercentePage> {
  final codCtrl = TextEditingController();
  final nomeCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  final Map<String, String> check = {
    'Tabella giochi proibiti esposta': 'Sì',
    'Divieto minori 18 anni visibile': 'Sì',
    'Decreto direttoriale e regolamenti': 'Sì',
    'Copia licenza TULPS presente': 'Sì',
    'Vetrine oscurate / conformi': 'Sì',
    'Pulizia e decoro sala': 'Sì',
  };
  final List<XFile> foto = List.empty(growable: true);
  bool salvataggio = false;

  Future<void> salva() async {
    setState(() => salvataggio = true);
    try {
      final storage = Supabase.instance.client.storage.from('allegati');
      final codPulito = codCtrl.text.trim().isEmpty ? 'NO_COD' : codCtrl.text.trim().toUpperCase();
      final ts = DateTime.now().millisecondsSinceEpoch;
      final List<String> urls = List.empty(growable: true);

      for (int i = 0; i < foto.length; i++) {
        final path = 'esercenti/${codPulito}_foto_${i}_$ts.jpg';
        await storage.upload(path, File(foto.elementAt(i).path));
        urls.add(storage.getPublicUrl(path));
      }

      await Supabase.instance.client.from('controllo_esercente').insert({
        'codice_cliente': codPulito,
        'ragione_sociale': nomeCtrl.text.trim(),
        'tabella_giochi_proibiti': check['Tabella giochi proibiti esposta'],
        'divieto_minori': check['Divieto minori 18 anni visibile'],
        'regolamenti_esposti': check['Decreto direttoriale e regolamenti'],
        'licenza_tulps': check['Copia licenza TULPS presente'],
        'vetrine_conformi': check['Vetrine oscurate / conformi'],
        'decoro_sala': check['Pulizia e decoro sala'],
        'note': noteCtrl.text.trim(),
        'foto_urls': urls.join('\n'),
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Controllo Esercente salvato su Supabase!'), backgroundColor: Colors.green),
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
    return Scaffold(
      appBar: AppBar(title: const Text('Controllo Esercente')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: List.of({
          TextField(controller: codCtrl, decoration: const InputDecoration(labelText: 'Codice Cliente', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: nomeCtrl, decoration: const InputDecoration(labelText: 'Nome Locale / Insegna', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          ...check.keys.map((k) => SwitchListTile(
                title: Text(k),
                value: check[k] == 'Sì',
                onChanged: (v) => setState(() => check[k] = v ? 'Sì' : 'No'),
              )),
          TextField(controller: noteCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Note', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final img = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70);
              if (img != null) setState(() => foto.add(img));
            },
            icon: const Icon(Icons.camera_alt),
            label: Text('SCATTA FOTO LOCALE (${foto.length} allegate)'),
          ),
          const SizedBox(height: 16),
          salvataggio
              ? const Center(child: CircularProgressIndicator())
              : FilledButton.icon(onPressed: salva, icon: const Icon(Icons.save), label: const Text('SALVA CONTROLLO ESERCENTE')),
        }),
      ),
    );
  }
}
