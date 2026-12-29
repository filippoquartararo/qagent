import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'foto_zoom_dialog.dart';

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
  List<Map<String, dynamic>> righe = List<Map<String, dynamic>>.empty();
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

  bool isColonnaData(String col) {
    final c = col.toLowerCase();
    return c == 'created_at' ||
        c == 'data_controllo' ||
        c == 'informazioni_cronologiche';
  }

  String formattaValore(String col, dynamic valore) {
    if (valore == null) return '-';
    final testo = valore.toString().trim();
    if (testo.isEmpty) return '-';
    if (isColonnaData(col)) {
      final parsed = DateTime.tryParse(testo);
      if (parsed != null) {
        final loc = parsed.toLocal();
        final g = loc.day.toString().padLeft(2, '0');
        final m = loc.month.toString().padLeft(2, '0');
        final a = loc.year.toString();
        final h = loc.hour.toString().padLeft(2, '0');
        final min = loc.minute.toString().padLeft(2, '0');
        return '$g/$m/$a $h.$min';
      }
    }
    return testo;
  }

  String titoloColonna(String col) {
    if (col == 'created_at') return 'DATA / ORA';
    return col.replaceAll('_', ' ').toUpperCase();
  }

  double larghezzaColonna(String col) {
    if (col == 'id') return 54.0;
    if (isColonnaData(col)) return 118.0;
    if (col.contains('note') ||
        col.contains('ragione_sociale') ||
        col.contains('nome_locale')) {
      return 165.0;
    }
    return 112.0;
  }

  List<Map<String, dynamic>> get filtrate {
    if (filtro.trim().isEmpty) return righe;
    final q = filtro.toLowerCase();
    return righe
        .where(
          (Map<String, dynamic> r) => r.values.any(
            (dynamic v) => v.toString().toLowerCase().contains(q),
          ),
        )
        .toList();
  }

  void esportaCsv() {
    final buf = StringBuffer('${widget.colonne.join(';')}\n');
    for (final r in filtrate) {
      buf.writeln(
        widget.colonne
            .map((String c) => formattaValore(c, r[c]))
            .join(';'),
      );
    }
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Dati copiati in CSV per Excel!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void spostaOrizzontale(double delta) {
    if (!scrollOrizzontale.hasClients) return;
    final target = (scrollOrizzontale.offset + delta)
        .clamp(0.0, scrollOrizzontale.position.maxScrollExtent);
    scrollOrizzontale.animateTo(
      target,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void apriDettaglio(Map<String, dynamic> item) {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogCtx) => AlertDialog(
        title: Text('${widget.titolo} • Record #${item['id']}'),
        content: SizedBox(
          width: 600,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: item.entries.map<Widget>((MapEntry<String, dynamic> e) {
                final val = formattaValore(e.key, e.value);
                if (e.key.contains('url') && val.contains('http')) {
                  final links = val
                      .split(RegExp(r'[\n,]'))
                      .where((String u) => u.trim().startsWith('http'));
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${e.key}:',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      ...links.map<Widget>(
                        (String u) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: InkWell(
                            onTap: () => apriFotoIngrandita(
                              context,
                              u.trim(),
                              '${widget.titolo} #${item['id']}',
                            ),
                            child: Tooltip(
                              message: 'Clicca per ingrandire',
                              child: Image.network(u.trim(), height: 140),
                            ),
                          ),
                        ),
                      ),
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
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('CHIUDI'),
          ),
        ],
      ),
    );
  }

  Future<void> confermaElimina(dynamic id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Conferma Eliminazione'),
        content: Text('Vuoi eliminare definitivamente il record #$id?'),
        actions: <Widget>[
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
    if (ok == true) {
      await Supabase.instance.client.from(widget.tabella).delete().eq('id', id);
      carica();
    }
  }

  @override
  Widget build(BuildContext context) {
    const double larghezzaAzioni = 148.0;
    final double larghezzaColonne = widget.colonne.fold<double>(
      0.0,
      (double somma, String col) => somma + larghezzaColonna(col),
    );
    final double larghezzaTotale = larghezzaColonne + larghezzaAzioni;

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                '${widget.titolo} (${filtrate.length})',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Cerca nella tabella...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (String v) => setState(() => filtro = v),
                ),
              ),
              const SizedBox(width: 6),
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
              const SizedBox(width: 6),
              OutlinedButton.icon(
                onPressed: esportaCsv,
                icon: const Icon(Icons.download),
                label: const Text('ESPORTA EXCEL (CSV)'),
              ),
              IconButton(icon: const Icon(Icons.refresh), onPressed: carica),
            ],
          ),
          const SizedBox(height: 12),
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
                      child: SizedBox(
                        width: larghezzaTotale,
                        child: Column(
                          children: <Widget>[
                            Container(
                              color: Colors.indigo.shade50,
                              padding: const EdgeInsets.symmetric(vertical: 7),
child: Row(
children: [
...widget.colonne.map(
(String c) => SizedBox(
width: larghezzaColonna(c),
child: Padding(
padding: const EdgeInsets.symmetric(
horizontal: 5,
),
child: Text(
titoloColonna(c),
maxLines: 2,
overflow: TextOverflow.ellipsis,
style: const TextStyle(
fontSize: 11,
fontWeight: FontWeight.bold,
),
),
),
),
),
const SizedBox(
width: larghezzaAzioni,
child: Padding(
padding: EdgeInsets.symmetric(
horizontal: 5,
),
child: Text(
'AZIONI',
style: TextStyle(
fontSize: 11,
fontWeight: FontWeight.bold,
),
),
),
),
],
),
),
const Divider(height: 1),
Expanded(
child: Scrollbar(
controller: scrollVerticale,
thumbVisibility: true,
child: ListView.separated(
controller: scrollVerticale,
itemCount: filtrate.length,
separatorBuilder:
(BuildContext context, int index) =>
const Divider(height: 1),
itemBuilder: (BuildContext context, int i) {
final r = filtrate.elementAt(i);
return Padding(
padding: const EdgeInsets.symmetric(
vertical: 5,
),
child: Row(
children: [
...widget.colonne.map(
(String c) => SizedBox(
width: larghezzaColonna(c),
child: Padding(
padding:
const EdgeInsets.symmetric(
horizontal: 5,
),
child: Text(
formattaValore(c, r[c]),
maxLines: 2,
overflow:
TextOverflow.ellipsis,
style: const TextStyle(
fontSize: 11,
),
),
),
),
),
SizedBox(
width: larghezzaAzioni,
child: Row(
children: [
TextButton.icon(
style: TextButton.styleFrom(
padding: const EdgeInsets
.symmetric(
horizontal: 5,
vertical: 4,
),
minimumSize: Size.zero,
tapTargetSize:
MaterialTapTargetSize
.shrinkWrap,
),
onPressed: () =>
apriDettaglio(r),
icon: const Icon(
Icons.visibility,
size: 16,
),
label: const Text(
'Dettagli',
style: TextStyle(
fontSize: 11,
),
),
),
if (widget.isSuperAdmin)
IconButton(
padding: EdgeInsets.zero,
constraints:
const BoxConstraints(),
tooltip: 'Elimina record',
icon: const Icon(
Icons.delete,
color: Colors.red,
size: 18,
),
onPressed: () =>
confermaElimina(
r['id'],
),
),
],
),
),
],
),
);
},
),
),
),
],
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