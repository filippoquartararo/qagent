import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GestionePermessiPage extends StatefulWidget {
  const GestionePermessiPage({super.key});

  @override
  State<GestionePermessiPage> createState() => GestionePermessiPageState();
}

class GestionePermessiPageState extends State<GestionePermessiPage> {
  List<Map<String, dynamic>> utenti = List.empty();
  bool loading = true;

  final Map<String, String> sezioni = {
    'perm_dashboard': 'Dashboard & Grafici',
    'perm_automezzi': 'Controllo Automezzi',
    'perm_controlli_locali': 'Controlli Esercenti & AWP',
    'perm_soddisfazione': 'Interviste DR 15',
    'perm_fondo_cassa': 'Verifica Fondo Cassa',
    'perm_ricambi': 'Magazzino & Ricambi',
    'perm_guasti': 'Segnalazioni Guasti',
    'perm_documenti': 'Contratti & Documenti',
  };

  @override
  void initState() {
    super.initState();
    caricaUtenti();
  }

  Future<void> caricaUtenti() async {
    setState(() => loading = true);
    final res = await Supabase.instance.client
        .from('utenti_autorizzazioni')
        .select()
        .order('nome_completo');
    setState(() {
      utenti = List<Map<String, dynamic>>.from(res);
      loading = false;
    });
  }

  Future<void> aggiornaPermesso(String id, String colonna, String nuovoValore) async {
    await Supabase.instance.client
        .from('utenti_autorizzazioni')
        .update({colonna: nuovoValore}).eq('id', id);
    caricaUtenti();
  }

  void aggiungiCollegaDialog() {
    final nomeCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Abilita Nuovo Collega'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: List.of({
            TextField(controller: nomeCtrl, decoration: const InputDecoration(labelText: 'Nome e Cognome')),
            const SizedBox(height: 10),
            TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email Aziendale')),
          }),
        ),
        actions: List.of({
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('ANNULLA')),
          FilledButton(
            onPressed: () async {
              await Supabase.instance.client.from('utenti_autorizzazioni').insert({
                'nome_completo': nomeCtrl.text.trim(),
                'email': emailCtrl.text.trim().toLowerCase(),
              });
              if (!mounted) return;
              Navigator.pop(context);
              caricaUtenti();
            },
            child: const Text('SALVA'),
          ),
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.of({
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.of({
              const Text('Gestione Utenti e Autorizzazioni',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              FilledButton.icon(
                onPressed: aggiungiCollegaDialog,
                icon: const Icon(Icons.person_add),
                label: const Text('NUOVO COLLEGA'),
              ),
            }),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: utenti.length,
              itemBuilder: (_, i) {
                final u = utenti.elementAt(i);
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    leading: Icon(
                      u['is_super_admin'] == true ? Icons.admin_panel_settings : Icons.person,
                      color: Colors.indigo,
                    ),
                    title: Text('${u['nome_completo']} (${u['email']})',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(u['is_super_admin'] == true
                        ? 'Ruolo: SUPER-ADMIN (Accesso totale + Eliminazione)'
                        : 'Ruolo: Operatore Ufficio'),
                    children: sezioni.entries.map((s) {
                      final valoreAttuale = (u[s.key] ?? 'nessuno').toString();
                      return ListTile(
                        title: Text(s.value),
                        trailing: SegmentedButton<String>(
                          segments: const <ButtonSegment<String>>[
                            ButtonSegment(value: 'nessuno', label: Text('Nessuno')),
                            ButtonSegment(value: 'lettura', label: Text('Lettura')),
                            ButtonSegment(value: 'scrittura', label: Text('Lettura/Scrittura')),
                          ],
                          selected: <String>{valoreAttuale},
                          onSelectionChanged: (val) => aggiornaPermesso(u['id'], s.key, val.first),
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        }),
      ),
    );
  }
}
