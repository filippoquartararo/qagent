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
  List<Map<String, dynamic>> righe = [];
  String filtro = '';
  bool loading = true;
  final ScrollController scrollOrizzontale = ScrollController();
  final ScrollController scrollVerticale = ScrollController();

  @override
  void initState() {
    super.initState();
    carica();
  }

  @override
  void dispose() {
    scrollOrizzontale.dispose();
    scrollVerticale.dispose();
    super.dispose();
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
    if (!mounted) return;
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

  void spostaOrizzontale(double delta) {
    if (!scrollOrizzontale.hasClients) return;
    final target = (scrollOrizzontale.offset + delta)
        .clamp(0.0, scrollOrizzontale.position.maxScrollExtent);
    scrollOrizzontale.animateTo(target,
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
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
                  final links = val.split(RegExp(r'[\n,]')).where((u) => u.trim().startsWith('http'));
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${e.key}:', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ...links.map((u) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: InkWell(
                              onTap: () => apriFotoIngrandita(
                                  context, u.trim(), '${widget.titolo} #${item['id']}'),
                              child: Tooltip(
                                message: 'Clicca per ingrandire',
                                child: Image.network(u.trim(), height: 140),
                              ),
                            ),
                          )),
                    ],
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
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CHIUDI'))
        ],
      ),
    );
  }
  Future<void> confermaElimina(dynamic id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Conferma Eliminazione'),
        content: Text('Vuoi eliminare definitivamente il record #$id?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ANNULLA')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ELIMINA'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await Supabase.instance.client.from(widget.tabella).delete().eq('id', id);
      carica();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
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
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Scorri tabella a sinistra',
                icon: const Icon(Icons.arrow_back),
                onPressed: () => spostaOrizzontale(-350),
              ),
              IconButton(
                tooltip: 'Scorri tabella a destra',
                icon: const Icon(Icons.arrow_forward),
                onPressed: () => spostaOrizzontale(350),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: esportaCsv,
                icon: const Icon(Icons.download),
                label: const Text('ESPORTA EXCEL (CSV)'),
              ),
              IconButton(icon: const Icon(Icons.refresh), onPressed: carica),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : Scrollbar(
                    controller: scrollOrizzontale,
                    thumbVisibility: true,
                    trackVisibility: true,
                    child: SingleChildScrollView(
                      controller: scrollOrizzontale,
                      scrollDirection: Axis.horizontal,
                      child: Scrollbar(
                        controller: scrollVerticale,
                        thumbVisibility: true,
                        child: SingleChildScrollView(
                          controller: scrollVerticale,
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(Colors.indigo.shade50),
                            columns: [
                              ...widget.colonne.map((c) => DataColumn(label: Text(c.toUpperCase()))),
                              const DataColumn(label: Text('AZIONI')),
                            ],
                            rows: filtrate.map((r) {
                              return DataRow(
                                cells: [
                                  ...widget.colonne.map((c) => DataCell(Text('${r[c] ?? '-'}'))),
                                  DataCell(Row(
                                    children: [
                                      TextButton.icon(
                                        onPressed: () => apriDettaglio(r),
                                        icon: const Icon(Icons.visibility, size: 18),
                                        label: const Text('Dettagli & Foto/Firme'),
                                      ),
                                      if (widget.isSuperAdmin)
                                        IconButton(
                                          tooltip: 'Elimina record',
                                          icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                          onPressed: () => confermaElimina(r['id']),
                                        ),
                                    ],
                                  )),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
