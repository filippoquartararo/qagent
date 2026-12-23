// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class WebDocumentiPage extends StatefulWidget {
  const WebDocumentiPage({super.key});

  @override
  State<WebDocumentiPage> createState() => WebDocumentiPageState();
}

class WebDocumentiPageState extends State<WebDocumentiPage> {
  bool loading = true;
  bool caricamento = false;
  List<Map<String, dynamic>> documenti = [];
  List<Map<String, dynamic>> utenti = [];

  final titoloCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  String categoriaScelta = 'PROCEDURA';
  String? emailDestinatario; // null = visibile a tutti
  bool obbligatorio = false;
  String? nomeFileScelto;
  Uint8List? bytesFileScelto;

  static const List<String> categorie = [
    'PROCEDURA',
    'CODICE DISCIPLINARE',
    'MANSIONARIO',
    'SICUREZZA',
    'GENERALE',
  ];

  @override
  void initState() {
    super.initState();
    caricaDati();
  }

  @override
  void dispose() {
    titoloCtrl.dispose();
    descCtrl.dispose();
    super.dispose();
  }

  Future<void> caricaDati() async {
    setState(() => loading = true);
    try {
      final db = Supabase.instance.client;
      final resDoc = await db
          .from('documenti_aziendali')
          .select()
          .order('created_at', ascending: false);
      final resUtenti = await db
          .from('utenti_autorizzazioni')
          .select('nome_completo, email, email_aziendale')
          .order('nome_completo');

      final listaUtenti = List<Map<String, dynamic>>.from(resUtenti).where((u) {
        final em = emailDiUtente(u);
        return em.contains('@');
      }).toList();

      if (!mounted) return;
      setState(() {
        documenti = List<Map<String, dynamic>>.from(resDoc);
        utenti = listaUtenti;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore caricamento: $e'), backgroundColor: Colors.red),
      );
    }
  }

  String emailDiUtente(Map<String, dynamic> u) {
    final e1 = '${u['email'] ?? ''}'.trim().toLowerCase();
    if (e1.contains('@')) return e1;
    return '${u['email_aziendale'] ?? ''}'.trim().toLowerCase();
  }

  String nomeDaEmail(String email) {
    final pulita = email.trim().toLowerCase();
    if (pulita.isEmpty) return 'TUTTI I COLLABORATORI';
    for (final u in utenti) {
      if (emailDiUtente(u) == pulita) {
        return '${u['nome_completo'] ?? pulita}';
      }
    }
    return pulita;
  }

  void scegliPdfDaPc() {
    final input = html.FileUploadInputElement()
      ..accept = '.pdf,application/pdf'
      ..style.display = 'none';
    html.document.body?.append(input);

    input.onChange.listen((_) {
      final files = input.files;
      if (files == null || files.isEmpty) {
        input.remove();
        return;
      }
      final file = files.first;
      final reader = html.FileReader();
      reader.onLoadEnd.listen((_) {
        final result = reader.result;
        Uint8List? letti;
        if (result is Uint8List) {
          letti = result;
        } else if (result is ByteBuffer) {
          letti = result.asUint8List();
        } else if (result is List<int>) {
          letti = Uint8List.fromList(result);
        }
        input.remove();

        if (!mounted) return;
        if (letti == null || letti.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Impossibile leggere il file PDF selezionato'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
        setState(() {
          nomeFileScelto = file.name;
          bytesFileScelto = letti;
          if (titoloCtrl.text.trim().isEmpty) {
            titoloCtrl.text =
                file.name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
          }
        });
      });
      reader.readAsArrayBuffer(file);
    });

    input.click();
  }

  Future<void> pubblicaPdf() async {
    final titolo = titoloCtrl.text.trim();
    final bytes = bytesFileScelto;
    if (titolo.isEmpty || bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            titolo.isEmpty
                ? 'Inserisci prima il titolo del documento'
                : 'Clicca su "SCEGLI PDF DAL PC" e seleziona un file PDF',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => caricamento = true);
    try {
      final db = Supabase.instance.client;
      final ts = DateTime.now().millisecondsSinceEpoch;
      final nomePulito = (nomeFileScelto ?? 'documento.pdf')
          .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final path = 'documenti/${ts}_$nomePulito';

      await db.storage.from('allegati').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(contentType: 'application/pdf', upsert: true),
          );
      final publicUrl = db.storage.from('allegati').getPublicUrl(path);

      await db.from('documenti_aziendali').insert({
        'titolo': titolo,
        'categoria': categoriaScelta,
        'descrizione': descCtrl.text.trim(),
        'file_url': publicUrl,
        'obbligatorio': obbligatorio,
        'destinatario_email': emailDestinatario,
      });

      if (!mounted) return;
      setState(() {
        titoloCtrl.clear();
        descCtrl.clear();
        nomeFileScelto = null;
        bytesFileScelto = null;
        obbligatorio = false;
        emailDestinatario = null;
        caricamento = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF pubblicato correttamente!'),
          backgroundColor: Colors.green,
        ),
      );
      caricaDati();
    } catch (e) {
      if (!mounted) return;
      setState(() => caricamento = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore caricamento PDF: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> eliminaDocumento(Map<String, dynamic> d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Elimina Documento'),
        content: Text('Vuoi rimuovere "${d['titolo']}" dall\'elenco?'),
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
    if (ok != true) return;
    await Supabase.instance.client.from('documenti_aziendali').delete().eq('id', d['id']);
    caricaDati();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());

    final etichettaFile = nomeFileScelto == null
        ? 'SCEGLI PDF DAL PC'
        : '$nomeFileScelto (${((bytesFileScelto?.length ?? 0) / 1024).ceil()} KB)';

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Documenti Aziendali & Mansionari (PDF)',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(
                        width: 280,
                        child: TextField(
                          controller: titoloCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Titolo documento *',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: DropdownButtonFormField<String>(
                          value: categoriaScelta,
                          decoration: const InputDecoration(
                            labelText: 'Categoria',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: categorie
                              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (String? v) {
                            if (v != null) setState(() => categoriaScelta = v);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 300,
                        child: DropdownButtonFormField<String?>(
                          value: emailDestinatario,
                          decoration: const InputDecoration(
                            labelText: 'Visibilità destinatario',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
child: Text('Tutti i collaboratori'),
),
...utenti.map((u) {
final em = emailDiUtente(u);
return DropdownMenuItem<String?>(
value: em,
child: Text('${u['nome_completo'] ?? em}'),
);
}),
],
onChanged: (String? v) => setState(() => emailDestinatario = v),
),
),
SizedBox(
width: 280,
child: TextField(
controller: descCtrl,
decoration: const InputDecoration(
labelText: 'Breve descrizione (facoltativa)',
border: OutlineInputBorder(),
isDense: true,
),
),
),
],
),
const SizedBox(height: 12),
Wrap(
spacing: 12,
runSpacing: 8,
crossAxisAlignment: WrapCrossAlignment.center,
children: [
OutlinedButton.icon(
onPressed: caricamento ? null : scegliPdfDaPc,
icon: Icon(
bytesFileScelto != null ? Icons.check_circle : Icons.upload_file,
color: bytesFileScelto != null ? Colors.green : null,
),
label: Text(etichettaFile),
),
Row(
mainAxisSize: MainAxisSize.min,
children: [
Checkbox(
value: obbligatorio,
onChanged: (bool? v) => setState(() => obbligatorio = v == true),
),
const Text('Evidenzia come obbligatorio'),
],
),
FilledButton.icon(
style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
onPressed: caricamento ? null : pubblicaPdf,
icon: const Icon(Icons.publish),
label: Text(caricamento ? 'CARICAMENTO...' : 'PUBBLICA PDF'),
),
],
),
],
),
),
),
const SizedBox(height: 16),
Expanded(
child: documenti.isEmpty
? const Center(child: Text('Nessun documento pubblicato.'))
: SingleChildScrollView(
child: DataTable(
headingRowColor: WidgetStateProperty.all(Colors.indigo.shade50),
columns: const [
DataColumn(label: Text('Titolo')),
DataColumn(label: Text('Categoria')),
DataColumn(label: Text('Visibile a')),
DataColumn(label: Text('Azioni')),
],
rows: documenti.map((d) {
final dest = '${d['destinatario_email'] ?? ''}';
return DataRow(
cells: [
DataCell(
Text(
'${d['titolo'] ?? '-'}',
style: const TextStyle(fontWeight: FontWeight.bold),
),
),
DataCell(Text('${d['categoria'] ?? '-'}')),
DataCell(Text(nomeDaEmail(dest))),
DataCell(
Row(
mainAxisSize: MainAxisSize.min,
children: [
TextButton(
onPressed: () {
final uri = Uri.tryParse('${d['file_url'] ?? ''}');
if (uri != null) {
launchUrl(uri, mode: LaunchMode.externalApplication);
}
},
child: const Text('Apri PDF'),
),
IconButton(
tooltip: 'Elimina',
icon: const Icon(
Icons.delete_outline,
color: Colors.red,
size: 20,
),
onPressed: () => eliminaDocumento(d),
),
],
),
),
],
);
}).toList(),
),
),
),
],
),
);
}
}