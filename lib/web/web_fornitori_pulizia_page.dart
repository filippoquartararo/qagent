import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WebFornitoriPuliziaPage extends StatefulWidget {
  const WebFornitoriPuliziaPage({super.key});

  @override
  State<WebFornitoriPuliziaPage> createState() => WebFornitoriPuliziaPageState();
}

class WebFornitoriPuliziaPageState extends State<WebFornitoriPuliziaPage> {
  bool loading = true;
  bool salvataggio = false;
  String filtro = '';
  List<MapEntry<String, int>> fornitori = [];
  final Set<String> selezionati = {};
  final nomeUfficialeCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    caricaFornitori();
  }

  @override
  void dispose() {
    nomeUfficialeCtrl.dispose();
    super.dispose();
  }

  Future<void> caricaFornitori() async {
    setState(() => loading = true);
    try {
      final res = await Supabase.instance.client
          .from('automezzi_manutenzioni')
          .select('fornitore');

      final Map<String, int> conteggi = {};
      for (final r in List<Map<String, dynamic>>.from(res)) {
        final nome = '${r['fornitore'] ?? ''}'.trim();
        if (nome.isEmpty) continue;
        conteggi[nome] = (conteggi[nome] ?? 0) + 1;
      }

      final ordinati = conteggi.entries.toList()
        ..sort((a, b) => a.key.toUpperCase().compareTo(b.key.toUpperCase()));

      if (!mounted) return;
      setState(() {
        fornitori = ordinati;
        selezionati.clear();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore caricamento fornitori: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> unisciSelezionati() async {
    final ufficiale = nomeUfficialeCtrl.text.trim().toUpperCase();
    if (selezionati.isEmpty || ufficiale.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Spunta almeno un fornitore e scrivi il nome ufficiale'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => salvataggio = true);
    try {
      final db = Supabase.instance.client;
      for (final vecchio in selezionati) {
        await db
            .from('automezzi_manutenzioni')
            .update({'fornitore': ufficiale})
            .eq('fornitore', vecchio);
        if (vecchio.toUpperCase() != ufficiale) {
          await db.from('automezzi_fornitori').delete().eq('nome', vecchio.toUpperCase());
        }
      }
      await db
          .from('automezzi_fornitori')
          .upsert({'nome': ufficiale}, onConflict: 'nome');

      if (!mounted) return;
      final quanti = selezionati.length;
      nomeUfficialeCtrl.clear();
      setState(() => salvataggio = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unite $quanti varianti in "$ufficiale"'),
          backgroundColor: Colors.green,
        ),
      );
      caricaFornitori();
    } catch (e) {
      if (!mounted) return;
      setState(() => salvataggio = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore unione fornitori: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = filtro.trim().toUpperCase();
    final filtrati = q.isEmpty
        ? fornitori
        : fornitori.where((e) => e.key.toUpperCase().contains(q)).toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                'Pulizia & Unione Fornitori',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 12),
              Text(
                '(${fornitori.length} nomi distinti)',
                style: const TextStyle(color: Colors.grey),
              ),
              const Spacer(),
              IconButton(onPressed: caricaFornitori, icon: const Icon(Icons.refresh)),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 260,
                    child: TextField(
                      decoration: const InputDecoration(
                        labelText: 'Cerca (es. GEMA o GE.MA)',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (String v) => setState(() => filtro = v),
                    ),
                  ),
                  SizedBox(
                    width: 320,
                    child: TextField(
                      controller: nomeUfficialeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nome ufficiale unico *',
                        hintText: 'Es. GE.MA. S.R.L. AUTOSPAZIO',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
                    onPressed: salvataggio ? null : unisciSelezionati,
                    icon: const Icon(Icons.merge_type),
                    label: Text(
                      salvataggio
                          ? 'AGGIORNAMENTO...'
                          : 'UNISCI SELEZIONATI (${selezionati.length})',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: filtrati.length,
                    itemBuilder: (BuildContext ctx, int i) {
                      final voce = filtrati[i];
                      final attivo = selezionati.contains(voce.key);
                      return CheckboxListTile(
                        dense: true,
                        value: attivo,
                        title: Text(
                          voce.key,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text('${voce.value} interventi collegati'),
                        onChanged: (bool? spunta) {
                          setState(() {
                            if (spunta == true) {
                              selezionati.add(voce.key);
                              if (nomeUfficialeCtrl.text.trim().isEmpty) {
                                nomeUfficialeCtrl.text = voce.key.toUpperCase();
                              }
                            } else {
                              selezionati.remove(voce.key);
                            }
                          });
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
