import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GestionePermessiPage extends StatefulWidget {
  const GestionePermessiPage({super.key});

  @override
  State<GestionePermessiPage> createState() => GestionePermessiPageState();
}

class GestionePermessiPageState extends State<GestionePermessiPage> {
  List<Map<String, dynamic>> utenti = [];
  bool loading = true;
  bool mostraSoloWeb = false;

  final List<String> mansioniDisponibili = const [
    'ESATTORE',
    'DIRETTORE',
    'CONSEGNE',
    'TECNICO',
    'AMMINISTRAZIONE',
    'A.D.',
    'GENERALE',
  ];

  final Map<String, String> sezioni = {
    'perm_dashboard': 'Dashboard & Grafici',
    'perm_parco_mezzi': 'Parco Automezzi & Flotta',
    'perm_automezzi': 'Controllo Automezzi (App)',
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
    try {
      final res = await Supabase.instance.client
          .from('utenti_autorizzazioni')
          .select()
          .order('nome_completo');
      if (!mounted) return;
      setState(() {
        utenti = List<Map<String, dynamic>>.from(res);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore caricamento utenti: $e'), backgroundColor: Colors.red),
      );
    }
  }
  Future<void> aggiornaPermesso(dynamic id, String colonna, dynamic nuovoValore) async {
    final idx = utenti.indexWhere((u) => u['id'] == id);
    final vecchioValore = idx != -1 ? utenti[idx][colonna] : null;

    if (idx != -1) {
      setState(() {
        utenti[idx][colonna] = nuovoValore;
      });
    }

    try {
      await Supabase.instance.client
          .from('utenti_autorizzazioni')
          .update({colonna: nuovoValore}).eq('id', id);
    } catch (e) {
      if (idx != -1 && mounted) {
        setState(() {
          utenti[idx][colonna] = vecchioValore;
        });
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore aggiornamento: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> impostaTuttiPermessi(dynamic id, String livello) async {
    final idx = utenti.indexWhere((u) => u['id'] == id);
    final Map<String, dynamic> aggiornamenti = {
      for (final key in sezioni.keys) key: livello,
    };

    if (idx != -1) {
      setState(() {
        utenti[idx].addAll(aggiornamenti);
      });
    }

    try {
      await Supabase.instance.client
          .from('utenti_autorizzazioni')
          .update(aggiornamenti)
          .eq('id', id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tutti i permessi impostati su "${livello.toUpperCase()}"'),
          duration: const Duration(seconds: 2),
          backgroundColor: const Color(0xFF075E54),
        ),
      );
    } catch (e) {
      caricaUtenti();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore aggiornamento massivo: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> modificaTelefonoDialog(Map<String, dynamic> utente) async {
    final telCtrl = TextEditingController(text: '${utente['telefono'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Telefono • ${utente['nome_completo'] ?? ''}'),
        content: TextField(
          controller: telCtrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Recapito Telefonico / Cellulare',
            prefixIcon: Icon(Icons.phone),
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ANNULLA')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('SALVA')),
        ],
      ),
    );
    if (ok == true) {
      await aggiornaPermesso(utente['id'], 'telefono', telCtrl.text.trim());
    }
  }
  Future<void> confermaEliminaUtente(Map<String, dynamic> utente) async {
    final nome = (utente['nome_completo'] ?? utente['email'] ?? 'Utente').toString();
    final email = (utente['email'] ?? '').toString().trim();

    final conferma = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Elimina Utente'),
          ],
        ),
        content: Text('Sei sicuro di voler eliminare definitivamente "$nome"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ANNULLA')),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.delete_forever),
            label: const Text('ELIMINA'),
          ),
        ],
      ),
    );

    if (conferma != true) return;

    try {
      if (email.isNotEmpty) {
        final response = await Supabase.instance.client.functions.invoke(
          'elimina-utente-web',
          body: {'id': utente['id'], 'email': email},
        );
        final data = response.data;
        if (response.status != 200 || (data is Map && data['error'] != null)) {
          throw Exception(data is Map ? data['error'] : 'Errore ${response.status}');
        }
      } else {
        await Supabase.instance.client
            .from('utenti_autorizzazioni')
            .delete()
            .eq('id', utente['id']);
      }

      if (!mounted) return;
      setState(() => utenti.removeWhere((u) => u['id'] == utente['id']));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Utente $nome eliminato con successo.'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore eliminazione: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void aggiungiCollegaDialog() {
    final nomeCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final telCtrl = TextEditingController();
    String mansioneSelezionata = 'ESATTORE';
    bool accessoWeb = true;
    bool nascondiPassword = true;
    bool isSuperAdmin = false;
    bool salvataggioInCorso = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.person_add, color: Color(0xFF075E54)),
                SizedBox(width: 10),
                Text('Nuovo Collaboratore / Utente'),
              ],
            ),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nomeCtrl,
                      enabled: !salvataggioInCorso,
                      decoration: const InputDecoration(
                        labelText: 'Nome e Cognome *',
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: mansioneSelezionata,
                      decoration: const InputDecoration(
                        labelText: 'Mansione Aziendale *',
                        prefixIcon: Icon(Icons.work_outline),
                        border: OutlineInputBorder(),
                      ),
                      items: mansioniDisponibili
                          .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                          .toList(),
                      onChanged: salvataggioInCorso
                          ? null
                          : (val) => setDialogState(() => mansioneSelezionata = val ?? 'ESATTORE'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: telCtrl,
                      enabled: !salvataggioInCorso,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Recapito Telefonico / Cellulare',
                        prefixIcon: Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Abilita accesso al Portale Web',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text('Disattiva se è solo Esattore/Driver senza PC'),
                      value: accessoWeb,
                      activeColor: const Color(0xFF128C7E),
                      onChanged: salvataggioInCorso
                          ? null
                          : (val) => setDialogState(() => accessoWeb = val),
                    ),
                    if (accessoWeb) ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: emailCtrl,
                        enabled: !salvataggioInCorso,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Aziendale *',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: passCtrl,
                        enabled: !salvataggioInCorso,
                        obscureText: nascondiPassword,
                        decoration: InputDecoration(
                          labelText: 'Password di accesso (min. 6 caratteri) *',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(nascondiPassword ? Icons.visibility : Icons.visibility_off),
                            onPressed: () =>
                                setDialogState(() => nascondiPassword = !nascondiPassword),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Qualifica Super Admin',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: const Text('Accesso totale a tutte le sezioni'),
                        value: isSuperAdmin,
                        activeColor: const Color(0xFF128C7E),
                        onChanged: salvataggioInCorso
                            ? null
                            : (val) => setDialogState(() => isSuperAdmin = val),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: salvataggioInCorso ? null : () => Navigator.pop(dialogCtx),
                child: const Text('ANNULLA'),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
                onPressed: salvataggioInCorso
                    ? null
                    : () async {
                        final nome = nomeCtrl.text.trim().toUpperCase();
                        final email = emailCtrl.text.trim().toLowerCase();
                        final password = passCtrl.text.trim();
                        final telefono = telCtrl.text.trim();

                        if (nome.isEmpty) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text('Inserisci Nome e Cognome.'),
                              backgroundColor: Colors.orange,
                            ),
                          );
                          return;
                        }

                        if (accessoWeb && (!email.contains('@') || password.length < 6)) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text('Inserisci Email valida e Password di almeno 6 caratteri.'),
                              backgroundColor: Colors.orange,
                            ),
                          );
                          return;
                        }

                        setDialogState(() => salvataggioInCorso = true);
                        try {
                          if (accessoWeb) {
                            final response = await Supabase.instance.client.functions.invoke(
                              'crea-utente-web',
                              body: {
                                'email': email,
                                'password': password,
                                'datiUtente': {
                                  'nome_completo': nome,
                                  'mansione': mansioneSelezionata,
                                  'telefono': telefono,
                                  'is_super_admin': isSuperAdmin,
                                },
                              },
                            );
                            final data = response.data;
                            if (response.status != 200 || (data is Map && data['error'] != null)) {
                              throw Exception(
                                  data is Map ? data['error'] : 'Errore ${response.status}');
                            }
                          } else {
                            final cognome = nome.split(' ').last;
                            await Supabase.instance.client.from('utenti_autorizzazioni').insert({
                              'nome_completo': nome,
                              'username': cognome,
                              'ruolo_app': mansioneSelezionata,
                              'mansione': mansioneSelezionata,
                              'telefono': telefono,
                              'attivo': true,
                            });
                          }

                          if (!mounted) return;
                          Navigator.pop(dialogCtx);
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text('Collaboratore $nome salvato con successo!'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          caricaUtenti();
                        } catch (e) {
                          setDialogState(() => salvataggioInCorso = false);
                          if (!mounted) return;
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text('Errore: ${e.toString().replaceAll('Exception: ', '')}'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      },
                icon: salvataggioInCorso
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check),
                label: Text(salvataggioInCorso ? 'SALVATAGGIO...' : 'SALVA'),
              ),
            ],
          );
        },
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());

    final listaVisibile = mostraSoloWeb
        ? utenti.where((u) => (u['email'] ?? '').toString().trim().isNotEmpty).toList()
        : utenti;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Gestione Collaboratori, Mansioni & Permessi',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              FilterChip(
                label: const Text('Solo Utenti Web'),
                selected: mostraSoloWeb,
                onSelected: (v) => setState(() => mostraSoloWeb = v),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
                onPressed: aggiungiCollegaDialog,
                icon: const Icon(Icons.person_add),
                label: const Text('NUOVO COLLABORATORE'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: listaVisibile.length,
              itemBuilder: (_, i) {
                final u = listaVisibile[i];
                final bool superAdmin = u['is_super_admin'] == true;
                final bool haEmail = (u['email'] ?? '').toString().trim().isNotEmpty;
                final String mansioneAttuale = (u['mansione'] ?? '').toString().trim();
                final String telAttuale = (u['telefono'] ?? '').toString().trim();

                return Card(
                  key: ValueKey(u['id']),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    key: PageStorageKey(u['id']),
                    leading: Icon(
                      superAdmin ? Icons.admin_panel_settings : Icons.person,
                      color: superAdmin ? const Color(0xFF075E54) : Colors.indigo,
                    ),
                    title: Text(
                      '${u['nome_completo'] ?? 'Senza Nome'}${haEmail ? ' (${u['email']})' : ' • Solo App / Driver'}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Mansione: ${mansioneAttuale.isEmpty ? 'Non impostata' : mansioneAttuale} • Tel: ${telAttuale.isEmpty ? '-' : telAttuale}',
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          children: [
                            const Text('Mansione:', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(width: 12),
                            DropdownButton<String>(
                              value: mansioniDisponibili.contains(mansioneAttuale)
                                  ? mansioneAttuale
                                  : null,
                              hint: const Text('Seleziona mansione'),
                              items: mansioniDisponibili
                                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                                  .toList(),
                              onChanged: (val) => aggiornaPermesso(u['id'], 'mansione', val),
                            ),
                            const SizedBox(width: 24),
                            const Text('Telefono:', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(width: 8),
                            Text(telAttuale.isEmpty ? 'Nessuno' : telAttuale),
                            IconButton(
                              tooltip: 'Modifica telefono',
                              icon: const Icon(Icons.edit, size: 18, color: Colors.teal),
                              onPressed: () => modificaTelefonoDialog(u),
                            ),
                          ],
                        ),
                      ),
                      if (haEmail) ...[
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text('Super Admin',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: const Text('Abilita privilegi completi su tutto il portale'),
                          value: superAdmin,
                          activeColor: const Color(0xFF128C7E),
                          onChanged: (val) => aggiornaPermesso(u['id'], 'is_super_admin', val),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Row(
                            children: [
                              const Text('Imposta tutto in blocco:',
                                  style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                              const SizedBox(width: 12),
                              OutlinedButton(
                                onPressed: () => impostaTuttiPermessi(u['id'], 'nessuno'),
                                child: const Text('Tutto Nessuno'),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: () => impostaTuttiPermessi(u['id'], 'lettura'),
                                child: const Text('Tutto Lettura'),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: () => impostaTuttiPermessi(u['id'], 'scrittura'),
                                child: const Text('Tutto Lettura/Scrittura'),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        ...sezioni.entries.map((s) {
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
                        }),
                      ],
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: const BorderSide(color: Colors.red),
                            ),
                            onPressed: () => confermaEliminaUtente(u),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('ELIMINA COLLABORATORE'),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
