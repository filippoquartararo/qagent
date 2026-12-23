import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class DocumentiAziendaliPage extends StatefulWidget {
  const DocumentiAziendaliPage({super.key});

  @override
  State<DocumentiAziendaliPage> createState() => DocumentiAziendaliPageState();
}

class DocumentiAziendaliPageState extends State<DocumentiAziendaliPage> {
  List<Map<String, dynamic>> documenti = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    caricaDocumenti();
  }

  Future<void> caricaDocumenti() async {
    setState(() => loading = true);
    try {
      final db = Supabase.instance.client;
      final emailUtente = (db.auth.currentUser?.email ?? '').trim().toLowerCase();

      final res = await db
          .from('documenti_aziendali')
          .select()
          .order('obbligatorio', ascending: false)
          .order('titolo');

      final tutti = List<Map<String, dynamic>>.from(res);
      final visibili = tutti.where((d) {
        final dest = '${d['destinatario_email'] ?? ''}'.trim().toLowerCase();
        return dest.isEmpty || (emailUtente.isNotEmpty && dest == emailUtente);
      }).toList();

      if (!mounted) return;
      setState(() {
        documenti = visibili;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore caricamento documenti: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> apriDocumento(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return;
    final aperto = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!aperto && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossibile aprire il file PDF'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Documenti & Procedure')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : documenti.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Nessun documento aziendale pubblicato al momento.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: caricaDocumenti,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: documenti.length,
                    itemBuilder: (BuildContext ctx, int i) {
                      final d = documenti[i];
                      final bool obb = d['obbligatorio'] == true;
                      final bool personale =
                          '${d['destinatario_email'] ?? ''}'.trim().isNotEmpty;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: personale
                                ? Colors.teal.withOpacity(0.14)
                                : obb
                                    ? Colors.red.withOpacity(0.12)
                                    : Colors.indigo.withOpacity(0.12),
                            child: Icon(
                              personale ? Icons.badge_outlined : Icons.picture_as_pdf,
                              color: personale
                                  ? Colors.teal
                                  : obb
                                      ? Colors.red
                                      : Colors.indigo,
                            ),
                          ),
                          title: Text(
                            '${d['titolo'] ?? 'Documento PDF'}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${d['categoria'] ?? 'GENERALE'} • ${personale ? 'PERSONALE' : 'TUTTI'}',
                              ),
                              if ('${d['descrizione'] ?? ''}'.trim().isNotEmpty)
                                Text(
                                  '${d['descrizione']}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                            ],
                          ),
                          trailing: const Icon(Icons.open_in_new, color: Colors.indigo),
                          onTap: () => apriDocumento('${d['file_url'] ?? ''}'),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
