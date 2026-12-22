import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'foto_zoom_dialog.dart';

class WebDr31ArchivioPage extends StatefulWidget {
  const WebDr31ArchivioPage({super.key});

  @override
  State<WebDr31ArchivioPage> createState() => WebDr31ArchivioPageState();
}

class WebDr31ArchivioPageState extends State<WebDr31ArchivioPage> {
  bool loading = true;
  String filtro = '';
  List<Map<String, dynamic>> verbali = [];

  @override
  void initState() {
    super.initState();
    caricaVerbali();
  }

  Future<void> caricaVerbali() async {
    setState(() => loading = true);
    try {
      final res = await Supabase.instance.client
          .from('automezzi_dr31')
          .select()
          .order('data_verbale', ascending: false);
      if (!mounted) return;
      setState(() {
        verbali = List<Map<String, dynamic>>.from(res);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore caricamento verbali DR 31: $e'), backgroundColor: Colors.red),
      );
    }
  }

  List<Map<String, dynamic>> get filtrati {
    if (filtro.trim().isEmpty) return verbali;
    final q = filtro.toLowerCase();
    return verbali.where((v) {
      final targa = '${v['targa'] ?? ''}'.toLowerCase();
      final usc = '${v['driver_uscente'] ?? ''}'.toLowerCase();
      final sub = '${v['driver_subentrante'] ?? ''}'.toLowerCase();
      return targa.contains(q) || usc.contains(q) || sub.contains(q);
    }).toList();
  }

  String formattaData(dynamic raw) {
    final dt = DateTime.tryParse('${raw ?? ''}')?.toLocal();
    if (dt == null) return '-';
    final g = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$g/$m/${dt.year} $h:$min';
  }

  void apriDettaglio(Map<String, dynamic> v) {
    final danni = (v['danni_json'] is List) ? List<dynamic>.from(v['danni_json']) : <dynamic>[];
    final firmaUsc = '${v['firma_uscente_url'] ?? ''}';
    final firmaSub = '${v['firma_subentrante_url'] ?? ''}';

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Verbale DR 31 • ${v['targa']}'),
        content: SizedBox(
          width: 620,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Data: ${formattaData(v['data_verbale'])}'),
                Text('Conducente uscente: ${v['driver_uscente'] ?? '-'}'),
                Text('Conducente subentrante: ${v['driver_subentrante'] ?? '-'}'),
                Text('Km alla consegna: ${v['km'] ?? '-'}'),
                Text('Usura pneumatici: ${v['usura_pneumatici'] ?? '-'}'),
                Text(
                  'Carta circolazione e assicurazione: ${v['documenti_presenti'] == true ? 'Presenti' : 'Mancanti'}',
                ),
                Text(
                  'Dotazioni (triangolo / gilet): ${v['dotazioni_presenti'] == true ? 'Presenti' : 'Mancanti'}',
                ),
                const Divider(height: 20),
                const Text('Danni segnalati:', style: TextStyle(fontWeight: FontWeight.bold)),
                if (danni.isEmpty)
                  const Text('Nessun danno segnalato.')
                else
                  ...danni.map((d) => Text('• N° ${d['numero']}: ${d['stato']}')),
                if ('${v['note'] ?? ''}'.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('Note: ${v['note']}'),
                ],
                const Divider(height: 24),
                Wrap(
                  spacing: 24,
                  runSpacing: 16,
                  children: [
                    if (firmaUsc.startsWith('http'))
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Firma uscente:', style: TextStyle(fontWeight: FontWeight.bold)),
                          InkWell(
                            onTap: () => apriFotoIngrandita(
                              context,
                              firmaUsc,
                              'Firma Uscente • ${v['targa']}',
                            ),
                            child: Image.network(firmaUsc, height: 90),
                          ),
                        ],
                      ),
                    if (firmaSub.startsWith('http'))
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Firma subentrante:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          InkWell(
                            onTap: () => apriFotoIngrandita(
                              context,
                              firmaSub,
                              'Firma Subentrante • ${v['targa']}',
                            ),
                            child: Image.network(firmaSub, height: 90),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CHIUDI')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                'Archivio Verbali Cambio Mezzo (DR 31)',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              SizedBox(
                width: 300,
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Cerca targa o driver...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => filtro = v),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(onPressed: caricaVerbali, icon: const Icon(Icons.refresh)),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: filtrati.isEmpty
                ? const Center(child: Text('Nessun verbale DR 31 registrato.'))
                : SingleChildScrollView(
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(Colors.teal.shade50),
                      columns: const [
                        DataColumn(label: Text('Data')),
                        DataColumn(label: Text('Targa')),
                        DataColumn(label: Text('Uscente')),
                        DataColumn(label: Text('Subentrante')),
                        DataColumn(label: Text('Km')),
                        DataColumn(label: Text('Dettaglio')),
                      ],
                      rows: filtrati
                          .map(
                            (v) => DataRow(
                              cells: [
                                DataCell(Text(formattaData(v['data_verbale']))),
                                DataCell(
                                  Text(
                                    '${v['targa'] ?? '-'}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                DataCell(Text('${v['driver_uscente'] ?? '-'}')),
                                DataCell(Text('${v['driver_subentrante'] ?? '-'}')),
                                DataCell(Text('${v['km'] ?? '-'}')),
                                DataCell(
                                  TextButton(
                                    onPressed: () => apriDettaglio(v),
                                    child: const Text('Apri DR 31'),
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