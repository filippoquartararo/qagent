import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'modulo_awp_page.dart';
import 'modulo_esercente_page.dart';

class RiepilogoGiornataPage extends StatefulWidget {
  final String operatore;
  const RiepilogoGiornataPage({super.key, required this.operatore});

  @override
  State<RiepilogoGiornataPage> createState() => RiepilogoGiornataPageState();
}

class RiepilogoGiornataPageState extends State<RiepilogoGiornataPage> {
  bool caricamento = true;
  bool invioInCorso = false;
  List<Map<String, dynamic>> bozzeAwp = List.empty();
  List<Map<String, dynamic>> bozzeEsercenti = List.empty();
  List<Map<String, dynamic>> bozzeDr15 = List.empty();
  List<Map<String, dynamic>> bozzeMezzi = List.empty();
  List<Map<String, dynamic>> bozzeCassa = List.empty();

  @override
  void initState() {
    super.initState();
    caricaBozze();
  }

  Future<void> caricaBozze() async {
    setState(() => caricamento = true);
    final sb = Supabase.instance.client;
    final resAwp = await sb
        .from('controllo_awp')
        .select()
        .eq('operatore', widget.operatore)
        .eq('stato_invio', 'bozza')
        .order('id', ascending: false);
    final resEse = await sb
        .from('controllo_esercente')
        .select()
        .eq('operatore', widget.operatore)
        .eq('stato_invio', 'bozza')
        .order('id', ascending: false);
    final resDr = await sb
        .from('intervista_soddisfazione')
        .select()
        .eq('operatore', widget.operatore)
        .eq('stato_invio', 'bozza')
        .order('id', ascending: false);
    final resMezzi = await sb
        .from('controllo_automezzo')
        .select()
        .eq('operatore', widget.operatore)
        .eq('stato_invio', 'bozza')
        .order('id', ascending: false);
    final resCassa = await sb
        .from('verifica_fondo_cassa')
        .select()
        .eq('operatore', widget.operatore)
        .eq('stato_invio', 'bozza')
        .order('id', ascending: false);

    if (!mounted) return;
    setState(() {
      bozzeAwp = List<Map<String, dynamic>>.from(resAwp);
      bozzeEsercenti = List<Map<String, dynamic>>.from(resEse);
      bozzeDr15 = List<Map<String, dynamic>>.from(resDr);
      bozzeMezzi = List<Map<String, dynamic>>.from(resMezzi);
      bozzeCassa = List<Map<String, dynamic>>.from(resCassa);
      caricamento = false;
    });
  }

  Future<void> eliminaBozza(String tabella, dynamic idRecord, String descrizione) async {
    final conferma = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Elimina Bozza'),
        content: Text('Vuoi eliminare definitivamente questo report?\n\n$descrizione'),
        actions: List.of({
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ELIMINA'),
          ),
        }),
      ),
    );
    if (conferma != true) return;

    try {
      await Supabase.instance.client.from(tabella).delete().eq('id', idRecord);
      await caricaBozze();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report eliminato!'), backgroundColor: Colors.orange),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore eliminazione: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> sincronizzaTutto() async {
    final conferma = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Conferma Sincronizzazione'),
        content: const Text(
            'Vuoi inviare definitivamente tutti i controlli in bozza? Dopo la sincronizzazione non saranno più modificabili dal telefono.'),
        actions: List.of({
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('SINCRONIZZA')),
        }),
      ),
    );
    if (conferma != true) return;

    setState(() => invioInCorso = true);
    try {
      final sb = Supabase.instance.client;
      for (final tabella in List.of({
        'controllo_awp',
        'controllo_esercente',
        'intervista_soddisfazione',
        'controllo_automezzo',
        'verifica_fondo_cassa',
      })) {
        await sb
            .from(tabella)
            .update({'stato_invio': 'inviato'})
            .eq('operatore', widget.operatore)
            .eq('stato_invio', 'bozza');
      }

      await caricaBozze();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Tutti i dati sono stati sincronizzati!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore sincronizzazione: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => invioInCorso = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    final totale = bozzeAwp.length +
        bozzeEsercenti.length +
        bozzeDr15.length +
        bozzeMezzi.length +
        bozzeCassa.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Riepilogo Giornata')),
      body: SafeArea(
        child: caricamento
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
                children: List.of({
                  Card(
                    color: Colors.indigo.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: List.of({
                          Text('Controlli pronti da sincronizzare: $totale',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 10),
                          invioInCorso
                              ? const Center(child: CircularProgressIndicator())
                              : FilledButton.icon(
                                  onPressed: totale == 0 ? null : sincronizzaTutto,
                                  style: FilledButton.styleFrom(padding: const EdgeInsets.all(14)),
                                  icon: const Icon(Icons.sync),
                                  label: const Text('SINCRONIZZA'),
                                ),
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (totale == 0)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text('Nessuna bozza in sospeso. Tutti i controlli sono sincronizzati!',
                            textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                      ),
                    ),
                  if (bozzeEsercenti.isNotEmpty) ...List.of({
                    Text('CONTROLLI ESERCENTE (${bozzeEsercenti.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                    ...bozzeEsercenti.map((e) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.storefront, color: Colors.blue),
                            title: Text('${e['codice_cliente']} - ${e['ragione_sociale']}',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('Data: ${e['data_controllo']} • Tocca per modificare'),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => eliminaBozza(
                                  'controllo_esercente',
                                  e['id'],
                                  'Controllo Esercente: ${e['codice_cliente']} - ${e['ragione_sociale']}'),
                            ),
                            onTap: () async {
                              await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => ModuloEsercentePage(
                                          operatore: widget.operatore, recordIniziale: e)));
                              caricaBozze();
                            },
                          ),
                        )),
                    const SizedBox(height: 12),
                  }),
                  if (bozzeAwp.isNotEmpty) ...List.of({
                    Text('CONTROLLI AWP (${bozzeAwp.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.purple)),
                    ...bozzeAwp.map((a) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.casino, color: Colors.purple),
                            title: Text('${a['matricola_awp']} (${a['nome_locale']})',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('Locale: ${a['codice_cliente']} • Tocca per modificare'),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => eliminaBozza(
                                  'controllo_awp',
                                  a['id'],
                                  'Controllo AWP: ${a['matricola_awp']} (${a['nome_locale']})'),
                            ),
                            onTap: () async {
                              await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => ModuloAwpPage(
                                          operatore: widget.operatore, recordIniziale: a)));
                              caricaBozze();
                            },
                          ),
                        )),
                    const SizedBox(height: 12),
                  }),
                  if (bozzeDr15.isNotEmpty) ...List.of({
                    Text('INTERVISTE DR 15 (${bozzeDr15.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                    ...bozzeDr15.map((d) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.star_rate, color: Colors.orange),
                            title: Text('${d['codice_cliente']} - ${d['nome_locale']}',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: const Text('Intervista salvata in bozza'),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => eliminaBozza(
                                  'intervista_soddisfazione',
                                  d['id'],
                                  'Intervista DR 15: ${d['codice_cliente']} - ${d['nome_locale']}'),
                            ),
                          ),
                        )),
                    const SizedBox(height: 12),
                  }),
                  if (bozzeMezzi.isNotEmpty) ...List.of({
                    Text('CONTROLLI AUTOMEZZO (${bozzeMezzi.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
                    ...bozzeMezzi.map((m) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.directions_car, color: Colors.teal),
                            title: Text('Targa: ${m['targa'] ?? '-'} • Km: ${m['km_attuali'] ?? '-'}',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: const Text('Scheda mezzo in bozza'),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => eliminaBozza(
                                  'controllo_automezzo',
                                  m['id'],
                                  'Controllo Automezzo: ${m['targa'] ?? '-'}'),
                            ),
                          ),
                        )),
                    const SizedBox(height: 12),
                  }),
                  if (bozzeCassa.isNotEmpty) ...List.of({
                    Text('VERIFICHE FONDO CASSA (${bozzeCassa.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                    ...bozzeCassa.map((c) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.euro, color: Colors.green),
                            title: Text('Esattore: ${c['esattore'] ?? '-'} • Diff: € ${c['differenza'] ?? '0'}',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: const Text('Verifica cassa in bozza'),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => eliminaBozza(
                                  'verifica_fondo_cassa',
                                  c['id'],
                                  'Verifica Fondo Cassa: ${c['esattore'] ?? '-'}'),
                            ),
                          ),
                        )),
                  }),
                }),
              ),
      ),
    );
  }
}
