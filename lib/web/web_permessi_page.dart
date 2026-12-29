import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GestionePermessiPage extends StatefulWidget {
  const GestionePermessiPage({super.key});

  @override
  State<GestionePermessiPage> createState() => GestionePermessiPageState();
}

class GestionePermessiPageState extends State<GestionePermessiPage> {
  List<Map<String, dynamic>> utenti = [];
  List<Map<String, dynamic>> mansioni = [];
  List<Map<String, dynamic>> comparti = [];
  bool loading = true;
  String filtroAccesso = 'tutti'; // tutti, web, app
  String testoRicerca = '';

  final Map<String, String> sezioniWeb = {
    'perm_dashboard': 'Dashboard & Grafici',
    'perm_dash_maturato': 'Dashboard • Riepilogo Maturato',
    'perm_dash_parco_mezzi': 'Dashboard • Parco Mezzi & Manutenzioni',
    'perm_dash_controlli': 'Dashboard • Controlli Operativi',
    'perm_parco_mezzi': 'Automezzi • Parco, Assegnazioni, Km & Manutenzioni',
    'perm_automezzi': 'Automezzi • Verbali Controllo App',
    'perm_controlli_locali': 'Controlli • Esercenti & AWP',
    'perm_soddisfazione': 'Controlli • Interviste DR 15',
    'perm_fondo_cassa': 'Controlli • Verifica Fondo Cassa',
    'perm_non_conformita': 'Controlli • Non Conformità',
    'perm_copertura_2026': 'Controlli • Copertura Controlli 2026',
    'perm_regia_domande': 'Controlli • Regia Domande & NC',
    'perm_ricambi': 'Magazzino & Ricambi',
    'perm_guasti': 'Segnalazioni Guasti',
    'perm_documenti': 'Contratti & Documenti',
  };

  final Map<String, String> moduliApp = {
    'app_controlli': 'Controlli & Verbali (App Controller)',
    'app_automezzo': 'Il Mio Automezzo (Scheda, Tagliandi & Km Mensili)',
    'app_documenti': 'Documenti & Procedure Aziendali (PDF)',
  };

  @override
  void initState() {
    super.initState();
    caricaDati();
  }

  Future<void> caricaDati() async {
    setState(() => loading = true);
    try {
      final db = Supabase.instance.client;
      final resUtenti = await db.from('utenti_autorizzazioni').select().order('nome_completo');
      final resMansioni = await db.from('mansioni_aziendali').select().order('nome');
      final resComparti = await db.from('comparti').select().order('nome');
      if (!mounted) return;
      setState(() {
        utenti = List<Map<String, dynamic>>.from(resUtenti);
        mansioni = List<Map<String, dynamic>>.from(resMansioni);
        comparti = List<Map<String, dynamic>>.from(resComparti);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore caricamento dati: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> aggiornaPermesso(dynamic id, String colonna, dynamic nuovoValore) async {
    final idx = utenti.indexWhere((u) => u['id'] == id);
    final vecchioValore = idx != -1 ? utenti[idx][colonna] : null;

    if (idx != -1) {
      setState(() => utenti[idx][colonna] = nuovoValore);
    }

    try {
      await Supabase.instance.client
          .from('utenti_autorizzazioni')
          .update({colonna: nuovoValore}).eq('id', id);
    } catch (e) {
      if (idx != -1 && mounted) {
        setState(() => utenti[idx][colonna] = vecchioValore);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore aggiornamento: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> impostaTuttiPermessiWeb(dynamic id, String livello) async {
    final idx = utenti.indexWhere((u) => u['id'] == id);
    final Map<String, dynamic> aggiornamenti = {
      for (final key in sezioniWeb.keys) key: livello,
    };

    if (idx != -1) {
      setState(() => utenti[idx].addAll(aggiornamenti));
    }

    try {
      await Supabase.instance.client
          .from('utenti_autorizzazioni')
          .update(aggiornamenti)
          .eq('id', id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Permessi Web impostati su "${livello.toUpperCase()}"'),
          duration: const Duration(seconds: 2),
          backgroundColor: const Color(0xFF075E54),
        ),
      );
    } catch (e) {
      caricaDati();
    }
  }
  Future<void> gestisciAnagraficaSempliceDialog({
    required String titolo,
    required String tabella,
    required String colonnaUtenti,
    required String labelNuovo,
    required List<Map<String, dynamic>> listaLocale,
    required IconData icona,
  }) async {
    final nuovaCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Row(
              children: [
                Icon(icona, color: const Color(0xFF075E54)),
                const SizedBox(width: 8),
                Text(titolo),
              ],
            ),
            content: SizedBox(
              width: 420,
              height: 400,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: nuovaCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            labelText: labelNuovo,
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
                        onPressed: () async {
                          final nome = nuovaCtrl.text.trim().toUpperCase();
                          if (nome.isEmpty) return;
                          try {
                            final res = await Supabase.instance.client
                                .from(tabella)
                                .insert({'nome': nome})
                                .select()
                                .single();
                            nuovaCtrl.clear();
                            setDialogState(() => listaLocale.add(res));
                            setState(() {});
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(content: Text('Voce già esistente o errore: $e')),
                            );
                          }
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('AGGIUNGI'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  Expanded(
                    child: ListView.builder(
                      itemCount: listaLocale.length,
                      itemBuilder: (_, i) {
                        final item = listaLocale[i];
                        return ListTile(
                          dense: true,
                          title: Text(item['nome'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Rinomina',
                                icon: const Icon(Icons.edit, size: 18, color: Colors.teal),
                                onPressed: () async {
                                  final editCtrl = TextEditingController(text: item['nome']);
                                  final ok = await showDialog<bool>(
                                    context: ctx,
                                    builder: (c2) => AlertDialog(
                                      title: const Text('Rinomina'),
                                      content: TextField(controller: editCtrl, autofocus: true),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(c2, false), child: const Text('ANNULLA')),
                                        FilledButton(onPressed: () => Navigator.pop(c2, true), child: const Text('SALVA')),
                                      ],
                                    ),
                                  );
                                  final nuovoNome = editCtrl.text.trim().toUpperCase();
                                  if (ok == true && nuovoNome.isNotEmpty && nuovoNome != item['nome']) {
                                    await Supabase.instance.client
                                        .from(tabella)
                                        .update({'nome': nuovoNome}).eq('id', item['id']);
                                    await Supabase.instance.client
                                        .from('utenti_autorizzazioni')
                                        .update({colonnaUtenti: nuovoNome}).eq(colonnaUtenti, item['nome']);
                                    setDialogState(() => item['nome'] = nuovoNome);
                                    caricaDati();
                                  }
                                },
                              ),
                              IconButton(
                                tooltip: 'Elimina',
                                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                onPressed: () async {
                                  await Supabase.instance.client
                                      .from(tabella)
                                      .delete()
                                      .eq('id', item['id']);
                                  setDialogState(() => listaLocale.removeAt(i));
                                  setState(() {});
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('CHIUDI')),
            ],
          );
        },
      ),
    );
  }

  Future<void> attivaCredenzialiUtenteDialog(Map<String, dynamic> utente, String tipoAccesso) async {
    final emailIniziale = (utente['email'] ?? utente['email_aziendale'] ?? '').toString().trim();
    final emailCtrl = TextEditingController(text: emailIniziale);
    final passCtrl = TextEditingController();
    bool nascondiPass = true;
    bool salvataggio = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Attiva Credenziali • ${utente['nome_completo']}'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Verrà creata una coppia unica Email + Password valida sia per il Portale Web che per l\'App Mobile.',
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: emailCtrl,
                  enabled: !salvataggio,
                  decoration: const InputDecoration(
                    labelText: 'Email Aziendale *',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  enabled: !salvataggio,
                  obscureText: nascondiPass,
                  decoration: InputDecoration(
                    labelText: 'Password Unica (min. 6 caratteri) *',
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(nascondiPass ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setDialogState(() => nascondiPass = !nascondiPass),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: salvataggio ? null : () => Navigator.pop(ctx),
              child: const Text('ANNULLA'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
              onPressed: salvataggio
                  ? null
                  : () async {
                      final email = emailCtrl.text.trim().toLowerCase();
                      final pass = passCtrl.text.trim();
                      if (!email.contains('@') || pass.length < 6) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text('Inserisci Email valida e Password di almeno 6 caratteri.'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                        return;
                      }
                      setDialogState(() => salvataggio = true);
                      try {
                        final db = Supabase.instance.client;
                        final vecchioId = utente['id'];
                        final datiSalvati = {
                          'nome_completo': utente['nome_completo'],
                          'mansione': utente['mansione'],
                          'comparto': utente['comparto'],
                          'telefono': utente['telefono'],
                          'email_aziendale': email,
                          'is_super_admin': utente['is_super_admin'] == true,
                        };

                        // Rimuove la riga solo-anagrafica per evitare id duplicati
                        await db.from('utenti_autorizzazioni').delete().eq('id', vecchioId);

                        final res = await db.functions.invoke(
                          'crea-utente-web',
                          body: {
                            'email': email,
                            'password': pass,
                            'datiUtente': datiSalvati,
                          },
                        );
                        final data = res.data;
                        if (res.status != 200 || (data is Map && data['error'] != null)) {
                          // Se qualcosa va storto, ripristina la riga anagrafica
                          await db.from('utenti_autorizzazioni').insert({
                            'id': vecchioId,
                            ...datiSalvati,
                          });
                          throw Exception(data is Map ? data['error'] : 'Errore ${res.status}');
                        }
                        await db.from('utenti_autorizzazioni').update({
                          'email': email,
                          'email_aziendale': email,
                          'comparto': utente['comparto'],
                          'mansione': utente['mansione'],
                          'telefono': utente['telefono'],
                          tipoAccesso: true,
                        }).eq('email', email);

                        if (!mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text('Credenziali attivate con successo!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                        caricaDati();
                      } catch (e) {

setDialogState(() => salvataggio = false);
if (!mounted) return;
ScaffoldMessenger.of(this.context).showSnackBar(
SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red),
);
}
},
icon: const Icon(Icons.key),
label: Text(salvataggio ? 'ATTIVAZIONE...' : 'CREA ACCESSO'),
),
],
),
),
);
}
Future modificaTelefonoDialog(Map<String, dynamic> utente) async {
final telCtrl = TextEditingController(text: '${utente['telefono'] ?? ''}');
final ok = await showDialog(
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
Future confermaEliminaUtente(Map<String, dynamic> utente) async {
final nome = (utente['nome_completo'] ?? utente['email'] ?? 'Utente').toString();
final email = (utente['email'] ?? '').toString().trim();
final conferma = await showDialog(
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
SnackBar(content: Text('Errore eliminazione: $e'), backgroundColor: Colors.red),
);
}
}
  Future<void> nuovoUtenteDialog() async {
    final nomeCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final telCtrl = TextEditingController();
    String? mansioneScelta = mansioni.isNotEmpty ? mansioni.first['nome'] : null;
    String? compartoScelto = comparti.isNotEmpty ? comparti.first['nome'] : null;
    bool accessoWeb = true;
    bool accessoApp = false;
    bool isSuperAdmin = false;
    bool nascondiPass = true;
    bool salvataggio = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.person_add, color: Color(0xFF075E54)),
              SizedBox(width: 8),
              Text('Nuovo Collaboratore'),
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
                    enabled: !salvataggio,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nome e Cognome *',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: mansioneScelta,
                    decoration: const InputDecoration(
                      labelText: 'Mansione',
                      prefixIcon: Icon(Icons.work_outline),
                      border: OutlineInputBorder(),
                    ),
                    items: mansioni
                        .map((m) => DropdownMenuItem<String>(
                              value: m['nome'],
                              child: Text(m['nome']),
                            ))
                        .toList(),
                    onChanged: salvataggio ? null : (v) => setDialogState(() => mansioneScelta = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: compartoScelto,
                    decoration: const InputDecoration(
                      labelText: 'Comparto Aziendale',
                      prefixIcon: Icon(Icons.business_center_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: comparti
                        .map((c) => DropdownMenuItem<String>(
                              value: c['nome'],
                              child: Text(c['nome']),
                            ))
                        .toList(),
                    onChanged: salvataggio ? null : (v) => setDialogState(() => compartoScelto = v),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: telCtrl,
                    enabled: !salvataggio,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Recapito Telefonico',
                      prefixIcon: Icon(Icons.phone_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Abilita Accesso Portale Web'),
                    value: accessoWeb,
                    activeColor: const Color(0xFF075E54),
                    onChanged: salvataggio ? null : (v) => setDialogState(() => accessoWeb = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Abilita Accesso App Mobile'),
                    value: accessoApp,
                    activeColor: const Color(0xFF075E54),
                    onChanged: salvataggio ? null : (v) => setDialogState(() => accessoApp = v),
                  ),
                  if (accessoWeb || accessoApp) ...[
                    const Divider(),
                    TextField(
                      controller: emailCtrl,
                      enabled: !salvataggio,
                      decoration: const InputDecoration(
                        labelText: 'Email Aziendale *',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: passCtrl,
                      enabled: !salvataggio,
                      obscureText: nascondiPass,
                      decoration: InputDecoration(
                        labelText: 'Password Unica (min. 6 caratteri) *',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(nascondiPass ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setDialogState(() => nascondiPass = !nascondiPass),
                        ),
                      ),
                    ),
                    if (accessoWeb)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Super Admin Web'),
                        value: isSuperAdmin,
                        activeColor: Colors.red,
                        onChanged: salvataggio ? null : (v) => setDialogState(() => isSuperAdmin = v),
                      ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: salvataggio ? null : () => Navigator.pop(ctx),
              child: const Text('ANNULLA'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
              onPressed: salvataggio
                  ? null
                  : () async {
                      final nome = nomeCtrl.text.trim();
                      final email = emailCtrl.text.trim().toLowerCase();
                      final pass = passCtrl.text.trim();
                      if (nome.isEmpty) return;
                      if ((accessoWeb || accessoApp) && (!email.contains('@') || pass.length < 6)) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text('Inserisci Email valida e Password di almeno 6 caratteri.'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                        return;
                      }
                      setDialogState(() => salvataggio = true);
                      try {
                        if (accessoWeb || accessoApp) {
                          final res = await Supabase.instance.client.functions.invoke(
                            'crea-utente-web',
                            body: {
                              'email': email,
                              'password': pass,
                              'datiUtente': {
                                'nome_completo': nome,
                                'mansione': mansioneScelta,
                                'comparto': compartoScelto,
                                'telefono': telCtrl.text.trim(),
                                'email_aziendale': email,
                                'is_super_admin': accessoWeb ? isSuperAdmin : false,
                              },
                            },
                          );
                          final data = res.data;
                          if (res.status != 200 || (data is Map && data['error'] != null)) {
                            throw Exception(data is Map ? data['error'] : 'Errore ${res.status}');
                          }
                          await Supabase.instance.client.from('utenti_autorizzazioni').update({
                            'accesso_web': accessoWeb,
                            'accesso_app': accessoApp,
                            'comparto': compartoScelto,
                          }).eq('email', email);
                        } else {
                          await Supabase.instance.client.from('utenti_autorizzazioni').insert({
                            'nome_completo': nome,
                            'mansione': mansioneScelta,
                            'comparto': compartoScelto,
                            'telefono': telCtrl.text.trim(),
                            'accesso_web': false,
                            'accesso_app': false,
                          });
                        }

                        if (!mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text('Collaboratore $nome creato!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                        caricaDati();
                      } catch (e) {
                        setDialogState(() => salvataggio = false);
                        if (!mounted) return;
                        ScaffoldMessenger.of(this.context).showSnackBar(
SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red),
);
}
},
icon: const Icon(Icons.save),
label: Text(salvataggio ? 'SALVATAGGIO...' : 'CREA'),
),
],
),
),
);
}
List<Map<String, dynamic>> get utentiFiltrati {
return utenti.where((u) {
if (filtroAccesso == 'web' && u['accesso_web'] != true) return false;
if (filtroAccesso == 'app' && u['accesso_app'] != true) return false;
if (testoRicerca.trim().isNotEmpty) {
final q = testoRicerca.toLowerCase();
final nome = (u['nome_completo'] ?? '').toString().toLowerCase();
final mansione = (u['mansione'] ?? '').toString().toLowerCase();
final comparto = (u['comparto'] ?? '').toString().toLowerCase();
final email = (u['email'] ?? '').toString().toLowerCase();
if (!nome.contains(q) && !mansione.contains(q) && !comparto.contains(q) && !email.contains(q)) {
return false;
}
}
return true;
}).toList();
}
  Future<void> modificaUtente(Map<String, dynamic> utente) async {
    final vecchiaEmail = '${utente['email'] ?? ''}'.trim();
    final nomeCtrl =
        TextEditingController(text: '${utente['nome_completo'] ?? ''}'.trim());
    final emailCtrl = TextEditingController(text: vecchiaEmail);
    final passwordCtrl = TextEditingController();

    final salva = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Modifica anagrafica utente'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nomeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nome completo',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(
                  labelText: 'Email di accesso',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Nuova password (lascia vuoto per non cambiarla)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('ANNULLA'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.save),
            label: const Text('SALVA'),
          ),
        ],
      ),
    );

    final nuovoNome = nomeCtrl.text.trim();
    final nuovaEmail = emailCtrl.text.trim().toLowerCase();
    final nuovaPassword = passwordCtrl.text;
    nomeCtrl.dispose();
    emailCtrl.dispose();
    passwordCtrl.dispose();

    if (salva != true) return;
    if (nuovoNome.isEmpty || nuovaEmail.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nome completo ed email sono obbligatori.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'swift-processor',
        body: {
          'vecchia_email': vecchiaEmail,
          'nuova_email': nuovaEmail,
          'nome_completo': nuovoNome,
          'nuova_password': nuovaPassword,
        },
      );
      final data = response.data;
      if (response.status != 200 || (data is Map && data['error'] != null)) {
        throw Exception(
          data is Map ? data['error'] : 'Errore ${response.status}',
        );
      }

      if (!mounted) return;
      setState(() {
        final idx = utenti.indexWhere((u) => u['id'] == utente['id']);
        if (idx != -1) {
          utenti[idx] = {
            ...utenti[idx],
            'nome_completo': nuovoNome,
            'email': nuovaEmail,
          };
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Anagrafica di $nuovoNome aggiornata.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Errore modifica utente: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

@override
Widget build(BuildContext context) {
if (loading) return const Center(child: CircularProgressIndicator());
final listaVisibile = utentiFiltrati;
final nomiMansioni = mansioni.map((m) => m['nome'].toString()).toList();
final nomiComparti = comparti.map((c) => c['nome'].toString()).toList();
return Padding(
padding: const EdgeInsets.all(20),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
Wrap(
spacing: 12,
runSpacing: 12,
alignment: WrapAlignment.spaceBetween,
crossAxisAlignment: WrapCrossAlignment.center,
children: [
const Text(
'Gestione Utenti & Permessi',
style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
),
Wrap(
spacing: 8,
runSpacing: 8,
children: [
OutlinedButton.icon(
onPressed: () => gestisciAnagraficaSempliceDialog(
titolo: 'Gestione Mansioni',
tabella: 'mansioni_aziendali',
colonnaUtenti: 'mansione',
labelNuovo: 'Nuova Mansione',
listaLocale: mansioni,
icona: Icons.work,
),
icon: const Icon(Icons.work_outline),
label: const Text('GESTISCI MANSIONI'),
),
OutlinedButton.icon(
onPressed: () => gestisciAnagraficaSempliceDialog(
titolo: 'Gestione Comparti',
tabella: 'comparti',
colonnaUtenti: 'comparto',
labelNuovo: 'Nuovo Comparto',
listaLocale: comparti,
icona: Icons.business_center,
),
icon: const Icon(Icons.business_center_outlined),
label: const Text('GESTISCI COMPARTI'),
),
FilledButton.icon(
style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
onPressed: nuovoUtenteDialog,
icon: const Icon(Icons.person_add),
label: const Text('NUOVO COLLABORATORE'),
),
],
),
],
),
const SizedBox(height: 14),
Row(
children: [
Expanded(
child: TextField(
decoration: const InputDecoration(
hintText: 'Cerca collaboratore per nome, mansione, comparto o email...',
prefixIcon: Icon(Icons.search),
border: OutlineInputBorder(),
isDense: true,
),
onChanged: (v) => setState(() => testoRicerca = v),
),
),
const SizedBox(width: 12),
ChoiceChip(
label: Text('Tutti (${utenti.length})'),
selected: filtroAccesso == 'tutti',
onSelected: (_) => setState(() => filtroAccesso = 'tutti'),
),
const SizedBox(width: 8),
ChoiceChip(
label: const Text('Utenti Web'),
selected: filtroAccesso == 'web',
onSelected: (_) => setState(() => filtroAccesso = 'web'),
),
const SizedBox(width: 8),
ChoiceChip(
label: const Text('Utenti App'),
selected: filtroAccesso == 'app',
onSelected: (_) => setState(() => filtroAccesso = 'app'),
),
],
),
const SizedBox(height: 16),
Expanded(
child: ListView.builder(
itemCount: listaVisibile.length,
itemBuilder: (_, i) {
final u = listaVisibile[i];
final bool haAccessoWeb = u['accesso_web'] == true;
final bool haAccessoApp = u['accesso_app'] == true;
final bool haCredenziali = (u['email'] ?? '').toString().trim().isNotEmpty;
final bool isSuperAdmin = u['is_super_admin'] == true;
final String mansioneCorr = (u['mansione'] ?? '').toString();
final String compartoCorr = (u['comparto'] ?? '').toString();
return Card(
margin: const EdgeInsets.only(bottom: 10),
child: ExpansionTile(
leading: CircleAvatar(
backgroundColor: isSuperAdmin
? Colors.red.shade100
: (haAccessoWeb || haAccessoApp)
? Colors.teal.shade100
: Colors.grey.shade200,
child: Icon(
isSuperAdmin ? Icons.security : Icons.person,
color: isSuperAdmin
? Colors.red
: (haAccessoWeb || haAccessoApp)
? const Color(0xFF075E54)
: Colors.grey.shade700,
),
),
title: Row(
children: [
Expanded(
child: Text(
u['nome_completo'] ?? 'Senza nome',
style: const TextStyle(fontWeight: FontWeight.bold),
),
),
if (compartoCorr.isNotEmpty)
Padding(
padding: const EdgeInsets.only(right: 6),
child: Chip(
label: Text(compartoCorr, style: const TextStyle(fontSize: 11)),
backgroundColor: Colors.indigo.shade50,
visualDensity: VisualDensity.compact,
),
),
if (haAccessoWeb)
Padding(
padding: const EdgeInsets.only(right: 6),
child: Chip(
label: const Text('WEB', style: TextStyle(fontSize: 11, color: Colors.white)),
backgroundColor: const Color(0xFF075E54),
visualDensity: VisualDensity.compact,
),
),
if (haAccessoApp)
Chip(
label: const Text('APP', style: TextStyle(fontSize: 11, color: Colors.white)),
backgroundColor: Colors.blue.shade700,
visualDensity: VisualDensity.compact,
),
],
),
subtitle: Text(
'${mansioneCorr.isEmpty ? 'Nessuna mansione' : mansioneCorr} • ${haCredenziali ? u['email'] : 'Nessun accesso attivo'} • Tel: ${u['telefono'] ?? '-'}',
style: const TextStyle(fontSize: 12),
),
children: [
Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Wrap(
spacing: 16,
runSpacing: 12,
crossAxisAlignment: WrapCrossAlignment.center,
children: [
SizedBox(
width: 240,
child: DropdownButtonFormField(
value: nomiMansioni.contains(mansioneCorr) ? mansioneCorr : null,
decoration: const InputDecoration(
labelText: 'Mansione',
border: OutlineInputBorder(),
isDense: true,
),
items: nomiMansioni
.map((m) => DropdownMenuItem(value: m, child: Text(m)))
.toList(),
onChanged: (v) => aggiornaPermesso(u['id'], 'mansione', v),
),
),
SizedBox(
width: 240,
child: DropdownButtonFormField(
value: nomiComparti.contains(compartoCorr) ? compartoCorr : null,
decoration: const InputDecoration(
labelText: 'Comparto Aziendale',
border: OutlineInputBorder(),
isDense: true,
),
items: nomiComparti
.map((c) => DropdownMenuItem(value: c, child: Text(c)))
.toList(),
onChanged: (v) => aggiornaPermesso(u['id'], 'comparto', v),
),
),
OutlinedButton.icon(
onPressed: () => modificaTelefonoDialog(u),
icon: const Icon(Icons.phone, size: 18),
label: Text('Tel: ${u['telefono'] ?? 'Aggiungi'}'),
),
OutlinedButton.icon(
  style: OutlinedButton.styleFrom(foregroundColor: Colors.indigo),
  onPressed: () => modificaUtente(u),
  icon: const Icon(Icons.edit, size: 18),
  label: const Text('Modifica'),
),

OutlinedButton.icon(
style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
onPressed: () => confermaEliminaUtente(u),
icon: const Icon(Icons.delete_outline, size: 18),
label: const Text('Elimina'),
),
],
),
const Divider(height: 24),
SwitchListTile(
  dense: true,
  title: const Text('Visualizza Maturato'),
  subtitle: const Text('Permette di aprire la pagina Maturato e vedere gli esattori'),
  value: u['puo_vedere_maturato'] == true,
  activeColor: Colors.teal,
  onChanged: (v) => aggiornaPermesso(u['id'], 'puo_vedere_maturato', v),
),
SwitchListTile(
  dense: true,
  title: const Text('Upload CSV Maturato'),
  subtitle: const Text('Abilita anche il caricamento del file CSV su App e Web'),
  value: u['puo_caricare_maturato'] == true,
  activeColor: Colors.teal,
  onChanged: (v) => aggiornaPermesso(u['id'], 'puo_caricare_maturato', v),
),


Row(
children: [
Expanded(
child: SwitchListTile(
title: const Text('Accesso Portale Web'),
subtitle: const Text('Abilita login da PC'),
value: haAccessoWeb,
activeColor: const Color(0xFF075E54),
onChanged: (val) {
if (val && !haCredenziali) {
attivaCredenzialiUtenteDialog(u, 'accesso_web');
} else {
aggiornaPermesso(u['id'], 'accesso_web', val);
}
},
),
),
Expanded(
child: SwitchListTile(
title: const Text('Accesso App Mobile'),
subtitle: const Text('Abilita login da Smartphone'),
value: haAccessoApp,
activeColor: Colors.blue.shade700,
onChanged: (val) {
if (val && !haCredenziali) {
attivaCredenzialiUtenteDialog(u, 'accesso_app');
} else {
aggiornaPermesso(u['id'], 'accesso_app', val);
}
},
),
),
],
),
if (haAccessoApp) ...[
const Divider(),
const Text(
'Moduli Visibili su App Mobile:',
style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
),
...moduliApp.entries.map((entry) => SwitchListTile(
dense: true,
title: Text(entry.value),
value: u[entry.key] == true,
activeColor: Colors.blue.shade700,
onChanged: (v) => aggiornaPermesso(u['id'], entry.key, v),
)),
],
if (haAccessoWeb) ...[
const Divider(),
Row(
children: [
const Text(
'Permessi Sezioni Portale Web:',
style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF075E54)),
),
const Spacer(),
TextButton(
onPressed: () => impostaTuttiPermessiWeb(u['id'], 'nessuno'),
child: const Text('Tutto Nessuno'),
),
TextButton(
onPressed: () => impostaTuttiPermessiWeb(u['id'], 'lettura'),
child: const Text('Tutto Lettura'),
),
TextButton(
onPressed: () => impostaTuttiPermessiWeb(u['id'], 'scrittura'),
child: const Text('Tutto Scrittura'),
),
],
),
SwitchListTile(
dense: true,
title: const Text(
'Qualifica Super Admin (Accesso Completo)',
style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
),
value: isSuperAdmin,
activeColor: Colors.red,
onChanged: (v) => aggiornaPermesso(u['id'], 'is_super_admin', v),
),
...sezioniWeb.entries.map((entry) {
final val = (u[entry.key] ?? 'nessuno').toString();
return Padding(
padding: const EdgeInsets.symmetric(vertical: 4),
child: Row(
children: [
Expanded(child: Text(entry.value)),
SegmentedButton(
segments: const [
ButtonSegment(value: 'nessuno', label: Text('Nessuno')),
ButtonSegment(value: 'lettura', label: Text('Lettura')),
ButtonSegment(value: 'scrittura', label: Text('Scrittura')),
],
selected: {val},
onSelectionChanged: (sel) =>
aggiornaPermesso(u['id'], entry.key, sel.first),
),
],
),
);
}),
],
],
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