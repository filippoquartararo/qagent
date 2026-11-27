import 'package:flutter/material.dart';
import 'foto_zoom_dialog.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SezioneGenericaWeb extends StatefulWidget {
  final String titolo;
  final String tabella;
  final List<String> colonne;
  final bool isSuperAdmin;
  final bool puoScrivere;

  const SezioneGenericaWeb({
    super.key,
    required this.titolo,
    required this.tabella,
    required this.colonne,
    required this.isSuperAdmin,
    required this.puoScrivere,
  });

  @override
  State<SezioneGenericaWeb> createState() => SezioneGenericaWebState();
}

class SezioneGenericaWebState extends State<SezioneGenericaWeb> {
  List<Map<String, dynamic>> righe = List.empty();
  String filtro = '';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    carica();
  }

  @override
  void didUpdateWidget(covariant SezioneGenericaWeb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabella != widget.tabella) carica();
  }

  Future<void> carica() async {
    setState(() => loading = true);
    final res = await Supabase.instance.client
        .from(widget.tabella)
        .select()
        .order('id', ascending: false);
    setState(() {
      righe = List<Map<String, dynamic>>.from(res);
      loading = false;
    });
  }

  List<Map<String, dynamic>> get filtrate {
    if (filtro.trim().isEmpty) return righe;
    final q = filtro.toLowerCase();
    return righe.where((r) => r.values.any((v) => v.toString().toLowerCase().contains(q))).toList();
  }

  void esportaCsv() {
    final buf = StringBuffer('${widget.colonne.join(';')}\n');
    for (var r in filtrate) {
      buf.writeln(widget.colonne.map((c) => '${r[c] ?? ''}').join(';'));
    }
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Dati copiati in CSV per Excel!'), backgroundColor: Colors.green),
    );
  }

  void apriDettaglio(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${widget.titolo} • Record #${item['id']}'),
        content: SizedBox(
          width: 600,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: item.entries.map((e) {
                final val = '${e.value ?? '-'}';
                if (e.key.contains('url') && val.contains('http')) {
                  final links = val.split('\n').where((u) => u.startsWith('http'));
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: List.of({
                      Text('${e.key}:', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ...links.map((u) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: InkWell(
  onTap: () => apriFotoIngrandita(context, u.trim(), '${widget.titolo} #${item['id']}'),
  child: Tooltip(
    message: 'Clicca per ingrandire',
    child: Image.network(u.trim(), height: 140),
  ),
),

                          )),
                    }),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text('${e.key}: $val'),
                );
              }).toList(),
            ),
          ),
        ),
        actions: List.of({
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CHIUDI'))
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: List.of({
          Row(
            children: List.of({
              Text('${widget.titolo} (${filtrate.length})',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Cerca nella tabella...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => filtro = v),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: esportaCsv,
                icon: const Icon(Icons.download),
                label: const Text('ESPORTA EXCEL (CSV)'),
              ),
              IconButton(icon: const Icon(Icons.refresh), onPressed: carica),
            }),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(Colors.indigo.shade50),
                        columns: List.of({
                          ...widget.colonne.map((c) => DataColumn(label: Text(c.toUpperCase()))),
                          const DataColumn(label: Text('AZIONI')),
                        }),
                        rows: filtrate.map((r) {
                          return DataRow(
                            cells: List.of({
                              ...widget.colonne.map((c) => DataCell(Text('${r[c] ?? '-'}'))),
                              DataCell(Row(
                                children: List.of({
                                  TextButton(
                                      onPressed: () => apriDettaglio(r),
                                      child: const Text('Dettagli & Foto/Firme')),
                                  if (widget.isSuperAdmin)
                                    IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                      onPressed: () async {
                                        await Supabase.instance.client
                                            .from(widget.tabella)
                                            .delete()
                                            .eq('id', r['id']);
                                        carica();
                                      },
                                    ),
                                }),
                              )),
                            }),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
          ),
        }),
      ),
    );
  }
}
