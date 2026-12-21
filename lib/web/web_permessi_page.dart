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
  bool loading = true;
  String filtroAccesso = 'tutti'; // tutti, web, app, driver

  final Map<String, String> sezioniWeb = {
    'perm_dashboard': 'Dashboard & Grafici',
    'perm_parco_mezzi': 'Parco Automezzi & Flotta',
    'perm_automezzi': 'Controllo Automezzi (Verbali)',
    'perm_controlli_locali': 'Controlli Esercenti & AWP',
    'perm_soddisfazione': 'Interviste DR 15',
    'perm_fondo_cassa': 'Verifica Fondo Cassa',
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
      if (!mounted) return;
      setState(() {
        utenti = List<Map<String, dynamic>>.from(resUtenti);
        mansioni = List<Map<String, dynamic>>.from(resMansioni);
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
  Future<void> gestisciMansioniDialog() async {
    final nuovaCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.work, color: Color(0xFF075E54)),
                SizedBox(width: 8),
                Text('Gestione Mansioni Aziendali'),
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
                          decoration: const InputDecoration(
                            labelText: 'Nuova Mansione (es. LOGISTICA)',
                            border: OutlineInputBorder(),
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
                                .from('mansioni_aziendali')
                                .insert({'nome': nome})
                                .select()
                                .single();
                            nuovaCtrl.clear();
                            setDialogState(() => mansioni.add(res));
                            setState(() {});
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(content: Text('Mansione già esistente o errore: $e')),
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
                      itemCount: mansioni.length,
                      itemBuilder: (_, i) {
                        final m = mansioni[i];
                        return ListTile(
                          dense: true,
                          title: Text(m['nome'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Rinomina',
                                icon: const Icon(Icons.edit, size: 18, color: Colors.teal),
                                onPressed: () async {
                                  final editCtrl = TextEditingController(text: m['nome']);
                                  final ok = await showDialog<bool>(
                                    context: ctx,
                                    builder: (c2) => AlertDialog(
                                      title: const Text('Rinomina Mansione'),
                                      content: TextField(controller: editCtrl, autofocus: true),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(c2, false), child: const Text('ANNULLA')),
                                        FilledButton(onPressed: () => Navigator.pop(c2, true), child: const Text('SALVA')),
                                      ],
                                    ),
                                  );
                                  final nuovoNome = editCtrl.text.trim().toUpperCase();
                                  if (ok == true && nuovoNome.isNotEmpty && nuovoNome != m['nome']) {
                                    await Supabase.instance.client
                                        .from('mansioni_aziendali')
                                        .update({'nome': nuovoNome}).eq('id', m['id']);
                                    await Supabase.instance.client
                                        .from('utenti_autorizzazioni')
                                        .update({'mansione': nuovoNome}).eq('mansione', m['nome']);
                                    setDialogState(() => m['nome'] = nuovoNome);
                                    caricaDati();
                                  }
                                },
                              ),
                              IconButton(
                                tooltip: 'Elimina',
                                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                onPressed: () async {
                                  await Supabase.instance.client
                                      .from('mansioni_aziendali')
                                      .delete()
                                      .eq('id', m['id']);
                                  setDialogState(() => mansioni.removeAt(i));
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
                        final res = await Supabase.instance.client.functions.invoke(
                          'crea-utente-web',
                          body: {
                            'email': email,
                            'password': pass,
                            'datiUtente': {
                              'id': utente['id'],
                              'nome_completo': utente['nome_completo'],
                              'mansione': utente['mansione'],
'telefono': utente['telefono'],
'email_aziendale': email,
'is_super_admin': utente['is_super_admin'] == true,
},
},
);
final data = res.data;
if (res.status != 200 || (data is Map && data['error'] != null)) {
throw Exception(data is Map ? data['error'] : 'Errore ${res.status}');
}
await Supabase.instance.client.from('utenti_autorizzazioni').update({
'email': email,
'email_aziendale': email,
tipoAccesso: true,
}).eq('id', utente['id']);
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
  void aggiungiCollegaDialog() {
    final nomeCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final telCtrl = TextEditingController();
    final listaNomiMansioni = mansioni.map((m) => m['nome'].toString()).toList();
    String mansioneSelezionata =
        listaNomiMansioni.contains('ESATTORE') ? 'ESATTORE' : (listaNomiMansioni.isNotEmpty ? listaNomiMansioni.first : '');
    bool accessoWeb = false;
    bool accessoApp = false;
    bool isDriver = false;
    bool isSuperAdmin = false;
    bool nascondiPassword = true;
    bool salvataggioInCorso = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final richiedeCredenziali = accessoWeb || accessoApp;
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.person_add, color: Color(0xFF075E54)),
                SizedBox(width: 10),
                Text('Nuovo Collaboratore / Utente'),
              ],
            ),
            content: SizedBox(
              width: 460,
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
                      value: mansioneSelezionata.isEmpty ? null : mansioneSelezionata,
                      decoration: const InputDecoration(
                        labelText: 'Mansione Aziendale *',
                        prefixIcon: Icon(Icons.work_outline),
                        border: OutlineInputBorder(),
                      ),
                      items: listaNomiMansioni
                          .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                          .toList(),
                      onChanged: salvataggioInCorso
                          ? null
                          : (val) => setDialogState(() => mansioneSelezionata = val ?? ''),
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
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Abilita accesso al Portale Web', style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text('Accesso da computer alle sezioni gestionali'),
                      value: accessoWeb,
                      activeTrackColor: const Color(0xFF128C7E),
                      onChanged: salvataggioInCorso ? null : (val) => setDialogState(() => accessoWeb = val),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Abilita accesso App Mobile', style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text('Accesso da smartphone (stesse credenziali del Web)'),
                      value: accessoApp,
                      activeTrackColor: const Color(0xFF128C7E),
                      onChanged: salvataggioInCorso ? null : (val) => setDialogState(() => accessoApp = val),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Driver (Assegnatario Automezzo)', style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text('Attiva solo se ha un veicolo aziendale assegnato'),
                      value: isDriver,
                      activeTrackColor: Colors.indigo,
                      onChanged: salvataggioInCorso ? null : (val) => setDialogState(() => isDriver = val),
                    ),
                    if (richiedeCredenziali) ...[
                      const Divider(),
                      const SizedBox(height: 8),
                      TextField(
                        controller: emailCtrl,
                        enabled: !salvataggioInCorso,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Aziendale (Accesso Unico Web/App) *',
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
                          labelText: 'Password Unica (min. 6 caratteri) *',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(nascondiPassword ? Icons.visibility : Icons.visibility_off),
                            onPressed: () => setDialogState(() => nascondiPassword = !nascondiPassword),
                          ),
                        ),
                      ),
                      if (accessoWeb) ...[
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Qualifica Super Admin Web', style: TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: const Text('Accesso totale a tutte le sezioni del portale'),
                          value: isSuperAdmin,
                          activeTrackColor: const Color(0xFF128C7E),
                          onChanged: salvataggioInCorso ? null : (val) => setDialogState(() => isSuperAdmin = val),
                        ),
                      ],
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
                            const SnackBar(content: Text('Inserisci Nome e Cognome.'), backgroundColor: Colors.orange),
                          );
                          return;
                        }
                        if (richiedeCredenziali && (!email.contains('@') || password.length < 6)) {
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
                          if (richiedeCredenziali) {
                            final response = await Supabase.instance.client.functions.invoke(
                              'crea-utente-web',
                              body: {
                                'email': email,
                                'password': password,
                                'datiUtente': {
                                  'nome_completo': nome,
                                  'mansione': mansioneSelezionata,
                                  'telefono': telefono,
                                  'email_aziendale': email,
                                  'is_super_admin': accessoWeb ? isSuperAdmin : false,
                                },
                              },
                            );
                            final data = response.data;
                            if (response.status != 200 || (data is Map && data['error'] != null)) {
                              throw Exception(data is Map ? data['error'] : 'Errore ${response.status}');
                            }
                            await Supabase.instance.client.from('utenti_autorizzazioni').update({
                              'accesso_web': accessoWeb,
'accesso_app': accessoApp,
'is_driver': isDriver,
'email_aziendale': email,
}).eq('email', email);
} else {
final cognome = nome.split(' ').last;
await Supabase.instance.client.from('utenti_autorizzazioni').insert({
'nome_completo': nome,
'username': cognome,
'ruolo_app': mansioneSelezionata,
'mansione': mansioneSelezionata,
'telefono': telefono,
'accesso_web': false,
'accesso_app': false,
'is_driver': isDriver,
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
caricaDati();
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
final listaNomiMansioni = mansioni.map((m) => m['nome'].toString()).toList();
final listaVisibile = utenti.where((u) {
if (filtroAccesso == 'web') return u['accesso_web'] == true;
if (filtroAccesso == 'app') return u['accesso_app'] == true;
if (filtroAccesso == 'driver') return u['is_driver'] == true;
return true;
}).toList();
return Padding(
padding: const EdgeInsets.all(20),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Wrap(
spacing: 10,
runSpacing: 10,
crossAxisAlignment: WrapCrossAlignment.center,
children: [
const Text(
'Gestione Collaboratori, Mansioni & Permessi',
style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
),
const SizedBox(width: 16),
              ChoiceChip(
                label: Text('Tutti (${utenti.length})'),
                selected: filtroAccesso == 'tutti',
                onSelected: (_) => setState(() => filtroAccesso = 'tutti'),
              ),
              ChoiceChip(
                label: const Text('Utenti Web'),
                selected: filtroAccesso == 'web',
                onSelected: (_) => setState(() => filtroAccesso = 'web'),
              ),
              ChoiceChip(
                label: const Text('Utenti App'),
                selected: filtroAccesso == 'app',
                onSelected: (_) => setState(() => filtroAccesso = 'app'),
              ),
              ChoiceChip(
                label: const Text('Driver'),
                selected: filtroAccesso == 'driver',
                onSelected: (_) => setState(() => filtroAccesso = 'driver'),
              ),

OutlinedButton.icon(
onPressed: gestisciMansioniDialog,
icon: const Icon(Icons.work_outline),
label: const Text('GESTISCI MANSIONI'),
),
FilledButton.icon(
style: FilledButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
onPressed: aggiungiCollegaDialog,
icon: const Icon(Icons.person_add),
label: const Text('NUOVO COLLABORATORE'),
),
],
),
const SizedBox(height: 14),
Expanded(
child: ListView.builder(
itemCount: listaVisibile.length,
itemBuilder: (_, i) {
final u = listaVisibile[i];
final bool superAdmin = u['is_super_admin'] == true;
final bool haCredenziali = (u['email'] ?? '').toString().trim().isNotEmpty;
final bool accessoWeb = u['accesso_web'] == true;
final bool accessoApp = u['accesso_app'] == true;
final bool isDriver = u['is_driver'] == true;
final String mansioneAttuale = (u['mansione'] ?? '').toString().trim();
final String telAttuale = (u['telefono'] ?? '').toString().trim();
final List tagRuoli = [
if (accessoWeb) 'WEB',
if (accessoApp) 'APP',
if (isDriver) 'DRIVER',
];
final String etichettaRuolo =
tagRuoli.isEmpty ? 'Solo Anagrafica' : tagRuoli.join(' • ');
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
'${u['nome_completo'] ?? 'Senza Nome'} • $etichettaRuolo${haCredenziali ? ' (${u['email']})' : ''}',
style: const TextStyle(fontWeight: FontWeight.bold),
),
subtitle: Text(
'Mansione: ${mansioneAttuale.isEmpty ? 'Non impostata' : mansioneAttuale} • Tel: ${telAttuale.isEmpty ? '-' : telAttuale}',
),
children: [
Padding(
padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
child: Wrap(
spacing: 24,
runSpacing: 8,
crossAxisAlignment: WrapCrossAlignment.center,
children: [
Row(
mainAxisSize: MainAxisSize.min,
children: [
const Text('Mansione:', style: TextStyle(fontWeight: FontWeight.bold)),
const SizedBox(width: 12),
DropdownButton(
value: listaNomiMansioni.contains(mansioneAttuale) ? mansioneAttuale : null,
hint: Text(mansioneAttuale.isEmpty ? 'Seleziona mansione' : mansioneAttuale),
items: listaNomiMansioni
.map((m) => DropdownMenuItem(value: m, child: Text(m)))
.toList(),
onChanged: (val) => aggiornaPermesso(u['id'], 'mansione', val),
),
],
),
Row(
mainAxisSize: MainAxisSize.min,
children: [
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
],
),
),
const Divider(height: 1),
SwitchListTile(
title: const Text('Abilita Accesso Portale Web', style: TextStyle(fontWeight: FontWeight.w600)),
subtitle: const Text('Consente il login sul portale desktop con Email e Password'),
value: accessoWeb,
activeTrackColor: const Color(0xFF128C7E),
onChanged: (val) {
if (val && !haCredenziali) {
attivaCredenzialiUtenteDialog(u, 'accesso_web');
} else {
aggiornaPermesso(u['id'], 'accesso_web', val);
}
},
),
SwitchListTile(
title: const Text('Abilita Accesso App Mobile', style: TextStyle(fontWeight: FontWeight.w600)),
subtitle: const Text('Consente il login su smartphone con le stesse credenziali del Web'),
value: accessoApp,
activeTrackColor: const Color(0xFF128C7E),
onChanged: (val) {
if (val && !haCredenziali) {
attivaCredenzialiUtenteDialog(u, 'accesso_app');
} else {
aggiornaPermesso(u['id'], 'accesso_app', val);
}
},
),
SwitchListTile(
title: const Text('Driver (Assegnatario Automezzo)', style: TextStyle(fontWeight: FontWeight.w600)),
subtitle: const Text('Attiva solo se il collaboratore guida un veicolo aziendale'),
value: isDriver,
activeTrackColor: Colors.indigo,
onChanged: (val) => aggiornaPermesso(u['id'], 'is_driver', val),
),
if (accessoApp) ...[
const Divider(height: 1),
Container(
width: double.infinity,
color: Colors.teal.withOpacity(0.05),
padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
child: const Text(
'PERMESSI MODULI APP MOBILE',
style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF075E54)),
),
),
...moduliApp.entries.map((m) {
final attivo = u[m.key] == true;
return SwitchListTile(
title: Text(m.value),
value: attivo,
activeTrackColor: const Color(0xFF128C7E),
onChanged: (val) => aggiornaPermesso(u['id'], m.key, val),
);
}),
],
if (accessoWeb) ...[
const Divider(height: 1),
Container(
width: double.infinity,
color: Colors.indigo.withOpacity(0.05),
padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
child: const Text(
'PERMESSI SEZIONI PORTALE WEB',
style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo),
),
),
SwitchListTile(
title: const Text('Super Admin Web', style: TextStyle(fontWeight: FontWeight.bold)),
subtitle: const Text('Abilita privilegi completi su tutto il portale desktop'),
value: superAdmin,
activeTrackColor: const Color(0xFF128C7E),
onChanged: (val) => aggiornaPermesso(u['id'], 'is_super_admin', val),
),
Padding(
padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
child: Wrap(
spacing: 8,
crossAxisAlignment: WrapCrossAlignment.center,
children: [
const Text('Imposta tutto Web in blocco:',
style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
OutlinedButton(
onPressed: () => impostaTuttiPermessiWeb(u['id'], 'nessuno'),
child: const Text('Tutto Nessuno'),
),
OutlinedButton(
onPressed: () => impostaTuttiPermessiWeb(u['id'], 'lettura'),
child: const Text('Tutto Lettura'),
),
OutlinedButton(
onPressed: () => impostaTuttiPermessiWeb(u['id'], 'scrittura'),
child: const Text('Tutto Lettura/Scrittura'),
),
],
),
),
...sezioniWeb.entries.map((s) {
final valoreAttuale = (u[s.key] ?? 'nessuno').toString();
return ListTile(
title: Text(s.value),
trailing: SegmentedButton(
segments: const <ButtonSegment>[
ButtonSegment(value: 'nessuno', label: Text('Nessuno')),
ButtonSegment(value: 'lettura', label: Text('Lettura')),
ButtonSegment(value: 'scrittura', label: Text('Lettura/Scrittura')),
],
selected: {valoreAttuale},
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