import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WebAnagraficaFornitoriPage extends StatefulWidget {
  const WebAnagraficaFornitoriPage({super.key});

  @override
  State<WebAnagraficaFornitoriPage> createState() =>
      WebAnagraficaFornitoriPageState();
}

class WebAnagraficaFornitoriPageState
    extends State<WebAnagraficaFornitoriPage> {
  bool loading = true;
  String filtro = '';
  List<Map<String, dynamic>> fornitori = [];

  @override
  void initState() {
    super.initState();
    caricaFornitori();
  }

  Future<void> caricaFornitori() async {
    setState(() => loading = true);
    try {
      final res = await Supabase.instance.client
          .from('automezzi_fornitori')
          .select('id, nome')
          .order('nome');
      if (!mounted) return;
      setState(() {
        fornitori = List<Map<String, dynamic>>.from(res);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore caricamento fornitori: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> apriDialogFornitore({Map<String, dynamic>? esistente}) async {
    final isEdit = esistente != null;
    final ctrl = TextEditingController(text: '${esistente?['nome'] ?? ''}');

    final salva = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(isEdit ? 'Modifica Fornitore' : 'Nuovo Fornitore'),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: ctrl,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nome fornitore *',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => Navigator.pop(ctx, true),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('ANNULLA'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF075E54),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('SALVA'),
          ),
        ],
      ),
    );

    if (salva != true) return;
    final nomePulito = ctrl.text.trim().toUpperCase();
    if (nomePulito.isEmpty) return;

    try {
      final db = Supabase.instance.client;
      if (isEdit) {
        final vecchio = '${esistente['nome'] ?? ''}'.trim();
        await db
            .from('automezzi_fornitori')
            .update({'nome': nomePulito})
            .eq('id', esistente['id']);
        if (vecchio.isNotEmpty && vecchio != nomePulito) {
          await db
              .from('automezzi_manutenzioni')
              .update({'fornitore': nomePulito})
              .eq('fornitore', vecchio);
        }
      } else {
        await db.from('automezzi_fornitori').insert({'nome': nomePulito});
      }
      caricaFornitori();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore salvataggio fornitore: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> eliminaFornitore(Map<String, dynamic> r) async {
    final nome = '${r['nome'] ?? ''}';
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Elimina Fornitore'),
        content: Text('Vuoi eliminare "$nome"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('ANNULLA'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ELIMINA'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await Supabase.instance.client
        .from('automezzi_fornitori')
        .delete()
        .eq('id', r['id']);
    caricaFornitori();
  }

  @override
  Widget build(BuildContext context) {
    final q = filtro.trim().toUpperCase();
    final filtrati = q.isEmpty
        ? fornitori
        : fornitori
            .where((r) => '${r['nome'] ?? ''}'.toUpperCase().contains(q))
            .toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Anagrafica Fornitori',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Elenco utilizzato nelle manutenzioni automezzi (${fornitori.length})',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Cerca fornitore...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (String v) => setState(() => filtro = v),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF075E54),
                ),
                onPressed: () => apriDialogFornitore(),
                icon: const Icon(Icons.add),
                label: const Text('NUOVO FORNITORE'),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: caricaFornitori,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : filtrati.isEmpty
                    ? const Center(child: Text('Nessun fornitore presente.'))
                    : SingleChildScrollView(
                        child: DataTable(
                          headingRowColor:
                              WidgetStateProperty.all(Colors.teal.shade50),
                          columns: const [
                            DataColumn(label: Text('Fornitore')),
                            DataColumn(label: Text('Azioni')),
                          ],
                          rows: filtrati
                              .map(
                                (r) => DataRow(
                                  cells: [
                                    DataCell(
                                      Text(
                                        '${r['nome'] ?? '-'}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            tooltip: 'Modifica',
                                            icon: const Icon(
                                              Icons.edit,
                                              color: Colors.teal,
                                              size: 20,
                                            ),
                                            onPressed: () => apriDialogFornitore(
                                              esistente: r,
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Elimina',
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              color: Colors.red,
                                              size: 20,
                                            ),
                                            onPressed: () =>
                                                eliminaFornitore(r),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
