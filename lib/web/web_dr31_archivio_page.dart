import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'foto_zoom_dialog.dart';

class WebDr31ArchivioPage extends StatefulWidget {
  const WebDr31ArchivioPage({super.key});

  @override
  State<WebDr31ArchivioPage> createState() => WebDr31ArchivioPageState();
}

class WebDr31ArchivioPageState extends State<WebDr31ArchivioPage> {
  static const Map<String, String> etichetteFoto = {
    'frontale': 'Frontale',
    'lato_destro': 'Lato destro',
    'lato_sinistro': 'Lato sinistro',
    'posteriore': 'Posteriore',
    'vano_carico': 'Vano carico',
    'cabina': 'Cabina',
  };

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

  Future<void> modificaVerbaleDialog(Map<String, dynamic> v) async {
    final kmCtrl = TextEditingController(text: '${v['km'] ?? ''}');
    final usuraCtrl = TextEditingController(text: '${v['usura_pneumatici'] ?? ''}');
    final noteCtrl = TextEditingController(text: '${v['note'] ?? ''}');
    bool doc = v['documenti_presenti'] != false;
    bool dot = v['dotazioni_presenti'] != false;

    final salva = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Modifica DR 31 • ${v['targa']}'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: kmCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Km alla consegna',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: usuraCtrl,
                  decoration: const InputDecoration(
                    labelText: '% Usura pneumatici',
                    border: OutlineInputBorder(),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Carta circolazione e assicurazione'),
                  value: doc,
                  onChanged: (val) => setDialogState(() => doc = val),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Dotazioni (triangolo / gilet)'),
                  value: dot,
                  onChanged: (val) => setDialogState(() => dot = val),
                ),
                TextField(
                  controller: noteCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Note',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ANNULLA')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('SALVA')),
          ],
        ),
      ),
    );

    if (salva != true) return;
    final km = int.tryParse(kmCtrl.text.trim().replaceAll('.', ''));
    await Supabase.instance.client.from('automezzi_dr31').update({
      if (km != null && km > 0) 'km': km,
      'usura_pneumatici': usuraCtrl.text.trim(),
      'documenti_presenti': doc,
      'dotazioni_presenti': dot,
      'note': noteCtrl.text.trim(),
    }).eq('id', v['id']);
    caricaVerbali();
  }

  Future<void> eliminaVerbale(Map<String, dynamic> v) async {
    final conferma = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Elimina Verbale DR 31'),
        content: Text('Vuoi eliminare definitivamente il DR 31 di ${v['targa']}?'),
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
    if (conferma != true) return;
    await Supabase.instance.client.from('automezzi_dr31').delete().eq('id', v['id']);
    caricaVerbali();
  }

  void apriDettaglio(Map<String, dynamic> v) {
    final danni = (v['danni_json'] is List) ? List<dynamic>.from(v['danni_json']) : <dynamic>[];
    final fotoMap = (v['foto_mezzo_json'] is Map)
        ? Map<String, dynamic>.from(v['foto_mezzo_json'])
        : <String, dynamic>{};
    final firmaUsc = '${v['firma_uscente_url'] ?? ''}';
    final firmaSub = '${v['firma_subentrante_url'] ?? ''}';

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Verbale DR 31 • ${v['targa']}'),
        content: SizedBox(
          width: 680,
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
                if (fotoMap.isNotEmpty) ...[
                  const Divider(height: 20),
                  const Text('Foto del mezzo:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: fotoMap.entries.map((e) {
                      final url = '${e.value}';
                      final lbl = etichetteFoto[e.key] ?? e.key;
                      return Column(
                        children: [
                          Text(lbl, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          InkWell(
                            onTap: () => apriFotoIngrandita(context, url, '$lbl • ${v['targa']}'),
                            child: Image.network(url, width: 160, height: 110, fit: BoxFit.cover),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ],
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
DataColumn(label: Text('Azioni')),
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
Row(
mainAxisSize: MainAxisSize.min,
children: [
TextButton(
onPressed: () => apriDettaglio(v),
child: const Text('Apri'),
),
IconButton(
tooltip: 'Modifica DR 31',
icon: const Icon(Icons.edit, color: Colors.teal, size: 20),
onPressed: () => modificaVerbaleDialog(v),
),
IconButton(
tooltip: 'Elimina DR 31',
icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
onPressed: () => eliminaVerbale(v),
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