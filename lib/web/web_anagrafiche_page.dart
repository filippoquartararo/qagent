import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WebAnagrafichePage extends StatefulWidget {
  final int schedaIniziale;
  const WebAnagrafichePage({super.key, this.schedaIniziale = 0});

  @override
  State<WebAnagrafichePage> createState() => WebAnagrafichePageState();
}

class WebAnagrafichePageState extends State<WebAnagrafichePage>
    with SingleTickerProviderStateMixin {
  late TabController tabCtrl;
  bool loading = true;
  String filtro = '';
  List<Map<String, dynamic>> fornitori = [];
  List<Map<String, dynamic>> clienti = [];

  @override
  void initState() {
    super.initState();
    tabCtrl = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.schedaIniziale.clamp(0, 1),
    );
    caricaTutto();
  }

  @override
  void dispose() {
    tabCtrl.dispose();
    super.dispose();
  }

  Future<void> caricaTutto() async {
    setState(() => loading = true);
    try {
      final db = Supabase.instance.client;
      final resForn = await db.from('automezzi_fornitori').select().order('nome');
      final resCli = await db
          .from('anagrafica_clienti')
          .select()
          .order('ragione_sociale');

      if (!mounted) return;
      setState(() {
        fornitori = List<Map<String, dynamic>>.from(resForn);
        clienti = List<Map<String, dynamic>>.from(resCli);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore caricamento anagrafiche: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> apriDialogAnagrafica({
    required bool isFornitore,
    Map<String, dynamic>? esistente,
  }) async {
    final isEdit = esistente != null;
    final campoNome = isFornitore ? 'nome' : 'ragione_sociale';

    final nomeCtrl = TextEditingController(text: '${esistente?[campoNome] ?? ''}');
    final pivaCtrl = TextEditingController(text: '${esistente?['partita_iva'] ?? ''}');
    final telCtrl = TextEditingController(text: '${esistente?['telefono'] ?? ''}');
    final emailCtrl = TextEditingController(text: '${esistente?['email'] ?? ''}');
    final indCtrl = TextEditingController(text: '${esistente?['indirizzo'] ?? ''}');
    final cittaCtrl = TextEditingController(text: '${esistente?['citta'] ?? ''}');
    final refCtrl = TextEditingController(text: '${esistente?['referente'] ?? ''}');
    final noteCtrl = TextEditingController(text: '${esistente?['note'] ?? ''}');

    final salva = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(
          isFornitore
              ? (isEdit ? 'Modifica Fornitore' : 'Nuovo Fornitore')
              : (isEdit ? 'Modifica Cliente' : 'Nuovo Cliente'),
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nomeCtrl,
                  decoration: InputDecoration(
                    labelText: isFornitore ? 'Nome ufficiale fornitore *' : 'Ragione sociale *',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: pivaCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Partita IVA / C.F.',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: telCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Telefono',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: emailCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Email / PEC',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: cittaCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Città',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: indCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Indirizzo',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (!isFornitore) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: refCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Referente',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Note',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('ANNULLA'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('SALVA'),
          ),
        ],
      ),
    );

    if (salva != true) return;
    final nomePulito = nomeCtrl.text.trim().toUpperCase();
    if (nomePulito.isEmpty) return;

    final tabella = isFornitore ? 'automezzi_fornitori' : 'anagrafica_clienti';
    final payload = <String, dynamic>{
      campoNome: nomePulito,
      'partita_iva': pivaCtrl.text.trim().toUpperCase(),
      'telefono': telCtrl.text.trim(),
      'email': emailCtrl.text.trim().toLowerCase(),
      'indirizzo': indCtrl.text.trim().toUpperCase(),
      'citta': cittaCtrl.text.trim().toUpperCase(),
      if (!isFornitore) 'referente': refCtrl.text.trim().toUpperCase(),
      'note': noteCtrl.text.trim(),
    };

    try {
      final db = Supabase.instance.client;
      if (isEdit) {
        final vecchioNome = '${esistente[campoNome] ?? ''}'.trim();
        await db.from(tabella).update(payload).eq('id', esistente['id']);
        if (isFornitore && vecchioNome.isNotEmpty && vecchioNome != nomePulito) {
          await db
              .from('automezzi_manutenzioni')
              .update({'fornitore': nomePulito})
              .eq('fornitore', vecchioNome);
        }
      } else {
        await db.from(tabella).insert(payload);
      }
      caricaTutto();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore salvataggio: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> eliminaVoce({
    required bool isFornitore,
    required Map<String, dynamic> riga,
  }) async {
    final nome = '${riga[isFornitore ? 'nome' : 'ragione_sociale'] ?? ''}';
    final conferma = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(isFornitore ? 'Elimina Fornitore' : 'Elimina Cliente'),
        content: Text('Vuoi eliminare "$nome" dall\'anagrafica?'),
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
    if (conferma != true) return;
    final tabella = isFornitore ? 'automezzi_fornitori' : 'anagrafica_clienti';
    await Supabase.instance.client.from(tabella).delete().eq('id', riga['id']);
    caricaTutto();
  }

  Widget buildTabella({
    required bool isFornitore,
    required List<Map<String, dynamic>> righe,
  }) {
    final campoNome = isFornitore ? 'nome' : 'ragione_sociale';
    final q = filtro.trim().toLowerCase();
    final filtrate = q.isEmpty
        ? righe
        : righe.where((r) {
            final testo =
                '${r[campoNome] ?? ''} ${r['partita_iva'] ?? ''} ${r['citta'] ?? ''} ${r['telefono'] ?? ''}'
                    .toLowerCase();
            return testo.contains(q);
          }).toList();

    if (filtrate.isEmpty) {
      return Center(
        child: Text(
          isFornitore ? 'Nessun fornitore trovato.' : 'Nessun cliente registrato.',
        ),
      );
    }

    return SingleChildScrollView(
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(Colors.teal.shade50),
        columns: [
DataColumn(label: Text(isFornitore ? 'Fornitore' : 'Ragione Sociale')),
const DataColumn(label: Text('P.IVA / C.F.')),
const DataColumn(label: Text('Città')),
const DataColumn(label: Text('Telefono')),
const DataColumn(label: Text('Email')),
const DataColumn(label: Text('Azioni')),
],
rows: filtrate
.map(
(r) => DataRow(
cells: [
DataCell(
Text(
'${r[campoNome] ?? '-'}',
style: const TextStyle(fontWeight: FontWeight.bold),
),
),
DataCell(Text('${r['partita_iva'] ?? '-'}')),
DataCell(Text('${r['citta'] ?? '-'}')),
DataCell(Text('${r['telefono'] ?? '-'}')),
DataCell(Text('${r['email'] ?? '-'}')),
DataCell(
Row(
mainAxisSize: MainAxisSize.min,
children: [
IconButton(
tooltip: 'Modifica',
icon: const Icon(Icons.edit, color: Colors.teal, size: 20),
onPressed: () => apriDialogAnagrafica(
isFornitore: isFornitore,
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
onPressed: () => eliminaVoce(
isFornitore: isFornitore,
riga: r,
),
),
],
),
),
],
),
)
.toList(),
),
);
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
const Text(
'Anagrafiche Aziendali',
style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
),
const Spacer(),
SizedBox(
width: 280,
child: TextField(
decoration: const InputDecoration(
hintText: 'Cerca nome, P.IVA o città...',
prefixIcon: Icon(Icons.search),
border: OutlineInputBorder(),
isDense: true,
),
onChanged: (String v) => setState(() => filtro = v),
),
),
const SizedBox(width: 10),
FilledButton.icon(
style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
onPressed: () => apriDialogAnagrafica(
isFornitore: tabCtrl.index == 0,
),
icon: const Icon(Icons.add),
label: Text(tabCtrl.index == 0 ? 'NUOVO FORNITORE' : 'NUOVO CLIENTE'),
),
const SizedBox(width: 6),
IconButton(onPressed: caricaTutto, icon: const Icon(Icons.refresh)),
],
),
const SizedBox(height: 12),
TabBar(
controller: tabCtrl,
onTap: (_) => setState(() {}),
tabs: [
Tab(text: 'Fornitori (${fornitori.length})'),
Tab(text: 'Clienti (${clienti.length})'),
],
),
const SizedBox(height: 12),
Expanded(
child: loading
? const Center(child: CircularProgressIndicator())
: TabBarView(
controller: tabCtrl,
children: [
buildTabella(isFornitore: true, righe: fornitori),
buildTabella(isFornitore: false, righe: clienti),
],
),
),
],
),
);
}
}