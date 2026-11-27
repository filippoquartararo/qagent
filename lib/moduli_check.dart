import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:signature/signature.dart';

class ModuloCheckPage extends StatefulWidget {
  final String titolo;
  final Map<String, String>? cliente;
  final String? campoExtra;
  final List<String> domande;

  const ModuloCheckPage({
    super.key,
    required this.titolo,
    this.cliente,
    this.campoExtra,
    required this.domande,
  });

  @override
  State<ModuloCheckPage> createState() => ModuloCheckPageState();
}

class ModuloCheckPageState extends State<ModuloCheckPage> {
  final Map<String, String> risposte = {};
  final extraCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  int fotoScattate = 0;

  @override
  void initState() {
    super.initState();
    for (var d in widget.domande) {
      risposte[d] = 'Sì';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.titolo)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: List.of({
          if (widget.cliente != null)
            Card(
              color: Colors.indigo.shade50,
              child: ListTile(
                leading: const Icon(Icons.store),
                title: Text('${widget.cliente!['codice']} - ${widget.cliente!['nome']}'),
              ),
            ),
          if (widget.campoExtra != null) ...List.of({
            const SizedBox(height: 10),
            TextField(
                controller: extraCtrl,
                decoration: InputDecoration(
                    labelText: widget.campoExtra, border: const OutlineInputBorder())),
          }),
          const SizedBox(height: 14),
          ...widget.domande.map((d) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: List.of({
                      Text(d, style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      SegmentedButton<String>(
                        segments: const <ButtonSegment<String>>{
                          ButtonSegment(value: 'Sì', label: Text('Sì')),
                          ButtonSegment(value: 'No', label: Text('No')),
                          ButtonSegment(value: 'N.A.', label: Text('N.A.')),
                        }.toList(),
                        selected: <String>{risposte[d] ?? 'Sì'},
                        onSelectionChanged: (val) => setState(() => risposte[d] = val.first),
                      ),
                    }),
                  ),
                ),
              )),
          const SizedBox(height: 10),
          TextField(
              controller: noteCtrl,
              maxLines: 3,
              decoration:
                  const InputDecoration(labelText: 'Note', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final img = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70);
              if (img != null) setState(() => fotoScattate++);
            },
            icon: const Icon(Icons.camera_alt),
            label: Text('ALLEGA FOTO ($fotoScattate scattate)'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${widget.titolo} salvato con successo!')));
            },
            icon: const Icon(Icons.save),
            label: const Text('SALVA SCHEDA'),
          ),
        }),
      ),
    );
  }
}

class ModuloSoddisfazionePage extends StatefulWidget {
  const ModuloSoddisfazionePage({super.key});

  @override
  State<ModuloSoddisfazionePage> createState() => ModuloSoddisfazionePageState();
}

class ModuloSoddisfazionePageState extends State<ModuloSoddisfazionePage> {
  final Map<String, int> voti = {
    'Tempi risposta ai guasti': 5,
    'Tempi risposta ricarica change': 5,
    'Professionalità Esattore': 5,
    'Cortesia e dialogo Esattore': 5,
    'Professionalità Tecnico': 5,
    'Cortesia e dialogo Tecnico': 5,
    'Soddisfatto delle AWP': 5,
    'Consiglierebbe R.G.I.': 5,
  };
  final firmaCtrl = SignatureController(penStrokeWidth: 3, penColor: Colors.black);

  @override
  Widget build(BuildContext context) {
    final scala = List.generate(5, (i) => i + 1);
    return Scaffold(
      appBar: AppBar(title: const Text('DR 15 - Soddisfazione Cliente')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: List.of({
          ...voti.keys.map((voce) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: List.of({
                      Text(voce, style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: scala
                            .map((n) => ChoiceChip(
                                  label: Text('$n'),
                                  selected: voti[voce] == n,
                                  onSelected: (_) => setState(() => voti[voce] = n),
                                ))
                            .toList(),
                      ),
                    }),
                  ),
                ),
              )),
          const SizedBox(height: 16),
          const Text('FIRMA DEL CLIENTE:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
            child: Signature(controller: firmaCtrl, height: 150, backgroundColor: Colors.grey.shade100),
          ),
          TextButton(onPressed: () => firmaCtrl.clear(), child: const Text('Cancella Firma')),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Intervista DR 15 salvata!')));
            },
            icon: const Icon(Icons.check),
            label: const Text('SALVA INTERVISTA'),
          ),
        }),
      ),
    );
  }
}
