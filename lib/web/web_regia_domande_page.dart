import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RegiaDomandeWeb extends StatefulWidget {
  const RegiaDomandeWeb({super.key});
  @override
  State<RegiaDomandeWeb> createState() => RegiaDomandeWebState();
}

class RegiaDomandeWebState extends State<RegiaDomandeWeb> {
  List<Map<String, dynamic>> domande = [];
  bool loading = true;
  String moduloFiltro = 'CONTROLLO_ESERCENTE';

  @override
  void initState() {
    super.initState();
    carica();
  }

  Future<void> carica() async {
    setState(() => loading = true);
    final res = await Supabase.instance.client
        .from('config_domande_controllo')
        .select()
        .order('ordine', ascending: true);
    if (!mounted) return;
    setState(() {
      domande = List<Map<String, dynamic>>.from(res);
      loading = false;
    });
  }

  Future<void> aggiornaCampo(dynamic id, Map<String, dynamic> campi) async {
    await Supabase.instance.client
        .from('config_domande_controllo')
        .update(campi)
        .eq('id', id);
    carica();
  }

  @override
  Widget build(BuildContext context) {
    final filtrate =
        domande.where((d) => '${d['modulo']}' == moduloFiltro).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Icon(Icons.tune, color: Colors.indigo, size: 26),
          const SizedBox(width: 8),
          const Text(
            'Regia Domande & Regole NC',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          IconButton(onPressed: carica, icon: const Icon(Icons.refresh)),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: [
          for (final m in const [
            ('CONTROLLO_ESERCENTE', 'Esercente'),
            ('CONTROLLO_AWP', 'AWP'),
            ('CONTROLLO_AUTOMEZZO', 'Automezzo'),
            ('VERIFICA_FONDO_CASSA', 'Fondo Cassa'),
          ])
            ChoiceChip(
              label: Text(m.$2),
              selected: moduloFiltro == m.$1,
              onSelected: (_) => setState(() => moduloFiltro = m.$1),
            ),
        ]),
        const SizedBox(height: 10),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  itemCount: filtrate.length,
                  itemBuilder: (context, i) {
                    final d = filtrate[i];
                    final genNc = d['genera_nc'] == true;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        title: Text(
                          '${d['testo_domanda']}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          genNc
                              ? 'Apre NC se = ${d['risposta_critica']} • Dest.: ${d['ruolo_destinatario']}'
                              : 'Solo informativa',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Wrap(
                          spacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (genNc)
                              DropdownButton<String>(
                                value:
                                    '${d['ruolo_destinatario'] ?? 'ESATTORE'}',
                                items: const [
                                  DropdownMenuItem(
                                    value: 'ESATTORE',
                                    child: Text('Esattore'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'DIRETTORE_FILIALE',
                                    child: Text('Dir. Filiale'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'ENTRAMBI',
                                    child: Text('Entrambi'),
                                  ),
                                ],
                                onChanged: (v) => aggiornaCampo(
                                  d['id'],
                                  {'ruolo_destinatario': v},
                                ),
                              ),
                            Switch(
                              value: genNc,
                              onChanged: (v) =>
                                  aggiornaCampo(d['id'], {'genera_nc': v}),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
