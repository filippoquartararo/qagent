import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WebAnagraficaClientiPage extends StatefulWidget {
  const WebAnagraficaClientiPage({super.key});

  @override
  State<WebAnagraficaClientiPage> createState() =>
      WebAnagraficaClientiPageState();
}

class WebAnagraficaClientiPageState extends State<WebAnagraficaClientiPage> {
  bool loading = true;
  String filtro = '';
  List<Map<String, dynamic>> clienti = [];

  @override
  void initState() {
    super.initState();
    caricaClienti();
  }

  Future<void> caricaClienti() async {
    setState(() => loading = true);
    try {
      final res = await Supabase.instance.client
          .from('anagrafica_clienti')
          .select('id, ragione_sociale')
          .order('ragione_sociale');
      if (!mounted) return;
      setState(() {
        clienti = List<Map<String, dynamic>>.from(res);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore caricamento clienti: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> apriDialogCliente({Map<String, dynamic>? esistente}) async {
    final isEdit = esistente != null;
    final ctrl =
        TextEditingController(text: '${esistente?['ragione_sociale'] ?? ''}');

    final salva = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(isEdit ? 'Modifica Cliente' : 'Nuovo Cliente'),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: ctrl,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nome cliente / esercente *',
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
        await db
            .from('anagrafica_clienti')
            .update({'ragione_sociale': nomePulito})
            .eq('id', esistente['id']);
      } else {
        await db
            .from('anagrafica_clienti')
            .insert({'ragione_sociale': nomePulito});
      }
      caricaClienti();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore salvataggio cliente: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> eliminaCliente(Map<String, dynamic> r) async {
    final nome = '${r['ragione_sociale'] ?? ''}';
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Elimina Cliente'),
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
        .from('anagrafica_clienti')
        .delete()
        .eq('id', r['id']);
    caricaClienti();
  }

  @override
  Widget build(BuildContext context) {
    final q = filtro.trim().toUpperCase();
    final filtrati = q.isEmpty
        ? clienti
        : clienti
            .where((r) => '${r['ragione_sociale'] ?? ''}'.toUpperCase().contains(q))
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
                      'Anagrafica Clienti',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Elenco per controlli AWP, interviste DR 15 e controlli esercente (${clienti.length})',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Cerca cliente...',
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
                onPressed: () => apriDialogCliente(),
                icon: const Icon(Icons.add),
                label: const Text('NUOVO CLIENTE'),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: caricaClienti,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : filtrati.isEmpty
                    ? const Center(child: Text('Nessun cliente presente.'))
                    : SingleChildScrollView(
                        child: DataTable(
                          headingRowColor:
                              WidgetStateProperty.all(Colors.teal.shade50),
                          columns: const [
                            DataColumn(label: Text('Cliente / Esercente')),
                            DataColumn(label: Text('Azioni')),
                          ],
                          rows: filtrati
                              .map(
                                (r) => DataRow(
                                  cells: [
                                    DataCell(
                                      Text(
                                        '${r['ragione_sociale'] ?? '-'}',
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
                                            onPressed: () =>
                                                apriDialogCliente(esistente: r),
                                          ),
                                          IconButton(
                                            tooltip: 'Elimina',
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              color: Colors.red,
                                              size: 20,
                                            ),
                                            onPressed: () => eliminaCliente(r),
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
