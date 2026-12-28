import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WebMaturatoUploadPage extends StatefulWidget {
  const WebMaturatoUploadPage({super.key});

  @override
  State<WebMaturatoUploadPage> createState() => _WebMaturatoUploadPageState();
}

class _WebMaturatoUploadPageState extends State<WebMaturatoUploadPage> {
  final _supabase = Supabase.instance.client;

  bool _caricamento = false;
  String? _nomeFile;
  String? _messaggioStato;
  bool _errore = false;

  List<Map<String, dynamic>> _righePronte = [];
  List<String> _nonAbbinati = [];
  int _abbinatiCount = 0;

  String _normalizzaTesto(String valore) {
    return valore
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  String _chiaveParoleOrdinate(String valore) {
    final parole = _normalizzaTesto(valore)
        .split(' ')
        .where((p) => p.isNotEmpty)
        .toList()
      ..sort();
    return parole.join(' ');
  }

  String _normalizzaHeader(String valore) {
    return valore
        .replaceAll('\uFEFF', '')
        .trim()
        .toLowerCase()
        .replaceAll('.', '')
        .replaceAll('à', 'a')
        .replaceAll('è', 'e')
        .replaceAll('é', 'e')
        .replaceAll('ì', 'i')
        .replaceAll('ò', 'o')
        .replaceAll('ù', 'u')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  double _parseNumero(String? raw) {
    if (raw == null) return 0;
    var s = raw.trim().replaceAll('€', '').replaceAll(' ', '');
    if (s.isEmpty) return 0;
    if (s.contains(',') && s.contains('.')) {
      if (s.lastIndexOf(',') > s.lastIndexOf('.')) {
        s = s.replaceAll('.', '').replaceAll(',', '.');
      } else {
        s = s.replaceAll(',', '');
      }
    } else if (s.contains(',')) {
      s = s.replaceAll(',', '.');
    }
    return double.tryParse(s) ?? 0;
  }

  int _parseIntero(String? raw) {
    return _parseNumero(raw).round();
  }

  String _rilevaSeparatore(String primaRiga) {
    final puntiVirgola = ';'.allMatches(primaRiga).length;
    final virgole = ','.allMatches(primaRiga).length;
    return puntiVirgola >= virgole ? ';' : ',';
  }

  List<List<String>> _parseCsv(String contenuto, String separatore) {
    final righe = <List<String>>[];
    var rigaCorrente = <String>[];
    final campo = StringBuffer();
    var traVirgolette = false;

    for (var i = 0; i < contenuto.length; i++) {
      final c = contenuto[i];
      if (c == '"') {
        if (traVirgolette && i + 1 < contenuto.length && contenuto[i + 1] == '"') {
          campo.write('"');
          i++;
        } else {
          traVirgolette = !traVirgolette;
        }
      } else if (c == separatore && !traVirgolette) {
        rigaCorrente.add(campo.toString());
        campo.clear();
      } else if ((c == '\n' || c == '\r') && !traVirgolette) {
        if (c == '\r' && i + 1 < contenuto.length && contenuto[i + 1] == '\n') {
          i++;
        }
        rigaCorrente.add(campo.toString());
        campo.clear();
        if (rigaCorrente.any((e) => e.trim().isNotEmpty)) {
          righe.add(rigaCorrente);
        }
        rigaCorrente = <String>[];
      } else {
        campo.write(c);
      }
    }

    if (campo.isNotEmpty || rigaCorrente.isNotEmpty) {
      rigaCorrente.add(campo.toString());
      if (rigaCorrente.any((e) => e.trim().isNotEmpty)) {
        righe.add(rigaCorrente);
      }
    }
    return righe;
  }

  String _decodificaBytes(List<int> bytes) {
    try {
      return utf8.decode(bytes);
    } catch (_) {
      return latin1.decode(bytes);
    }
  }

  Future<void> _scegliELeggiCsv() async {
    setState(() {
      _caricamento = true;
      _messaggioStato = null;
      _errore = false;
      _righePronte = [];
      _nonAbbinati = [];
      _abbinatiCount = 0;
    });

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'txt'],
      );

      if (files.isEmpty) {
        setState(() => _caricamento = false);
        return;
      }

      final file = files.first;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        throw Exception('Impossibile leggere il contenuto del file selezionato.');
      }

      final testo = _decodificaBytes(bytes);
      final primaRiga = testo.split(RegExp(r'\r?\n')).firstWhere(
            (r) => r.trim().isNotEmpty,
            orElse: () => '',
          );
      final separatore = _rilevaSeparatore(primaRiga);
      final tabella = _parseCsv(testo, separatore);

      if (tabella.length < 2) {
        throw Exception('Il file CSV non contiene righe di dati oltre all\'intestazione.');
      }

      final utentiRes = await _supabase
          .from('utenti_autorizzazioni')
          .select('nome_completo, email');

      final mappaEsatta = <String, String>{};
      final mappaParoleOrdinate = <String, String>{};
      for (final u in List<Map<String, dynamic>>.from(utentiRes)) {
        final nome = (u['nome_completo'] ?? '').toString();
        final email = (u['email'] ?? '').toString().trim();
        if (nome.trim().isNotEmpty && email.isNotEmpty) {
          mappaEsatta[_normalizzaTesto(nome)] = email;
          mappaParoleOrdinate[_chiaveParoleOrdinate(nome)] = email;
        }
      }

      final headers = tabella.first.map(_normalizzaHeader).toList();
      final indiceColonna = <String, int>{};
      for (var i = 0; i < headers.length; i++) {
        indiceColonna[headers[i]] = i;
      }

      String leggi(List<String> riga, List<String> possibiliNomi) {
        for (final nome in possibiliNomi) {
          final idx = indiceColonna[nome];
          if (idx != null && idx < riga.length) {
            return riga[idx].trim();
          }
        }
        return '';
      }

      final adessoIso = DateTime.now().toUtc().toIso8601String();
      final righeElaborate = <Map<String, dynamic>>[];
      final nomiSenzaEmail = <String>{};
      var abbinati = 0;

      for (var i = 1; i < tabella.length; i++) {
        final riga = tabella[i];
        final locale = leggi(riga, ['locale']);
        if (locale.isEmpty) continue;

        final esattoreRif = leggi(riga, [
          'esattore di rif',
          'esattore di riferimento',
          'esattore_rif',
        ]);

        final emailAbbinata = esattoreRif.isEmpty
            ? null
            : (mappaEsatta[_normalizzaTesto(esattoreRif)] ??
                mappaParoleOrdinate[_chiaveParoleOrdinate(esattoreRif)]);

        if (emailAbbinata != null && emailAbbinata.isNotEmpty) {
          abbinati++;
        } else if (esattoreRif.isNotEmpty) {
          nomiSenzaEmail.add(esattoreRif);
        }

        righeElaborate.add({
          'codice': leggi(riga, ['codice']),
          'locale': locale,
          'indirizzo': leggi(riga, ['indirizzo']),
          'localita': leggi(riga, ['localita']),
          'provincia': leggi(riga, ['provincia']),
          'zona': leggi(riga, ['zona']),
          'ultimo_incasso': leggi(riga, ['ultimo incasso']),
          'min_data_lettura': leggi(riga, ['min data lettura']),
          'max_data_lettura': leggi(riga, ['max data lettura']),
          'delta_in': _parseNumero(leggi(riga, ['delta in'])),
          'delta_out': _parseNumero(leggi(riga, ['delta out'])),
          'maturato': _parseNumero(leggi(riga, ['maturato'])),
          'acconto': _parseNumero(leggi(riga, ['acconto'])),
          'refill_da_recuperare': _parseNumero(leggi(riga, ['refill da recuperare'])),
          'totale_preu': _parseNumero(leggi(riga, ['totale preu'])),
          'totale_rete': _parseNumero(leggi(riga, ['totale rete'])),
          'totale_aams': _parseNumero(leggi(riga, ['totale aams'])),
          'parte_locale': _parseNumero(leggi(riga, ['parte locale'])),
          'parte_societa': _parseNumero(leggi(riga, ['parte societa'])),
          'maturato_effettivo': _parseNumero(leggi(riga, ['maturato effettivo'])),
          'tasse': _parseNumero(leggi(riga, ['tasse'])),
          'esazione': leggi(riga, ['esazione']),
          'esattore': leggi(riga, ['esattore']),
          'esattore_rif': esattoreRif,
          'agente': leggi(riga, ['agente']),
          'num_apparecchi': _parseIntero(leggi(riga, ['num apparecchi'])),
          'esattore_email': emailAbbinata,
          'caricato_il': adessoIso,
        });
      }

      final listaNonAbbinati = nomiSenzaEmail.toList()..sort();

      setState(() {
        _nomeFile = file.name;
        _righePronte = righeElaborate;
        _abbinatiCount = abbinati;
        _nonAbbinati = listaNonAbbinati;
        _messaggioStato =
            'File letto: ${righeElaborate.length} locali pronti ($abbinati abbinati a un utente QAgent).';
        _caricamento = false;
      });
    } catch (e) {
      setState(() {
        _errore = true;
        _messaggioStato = 'Errore durante la lettura del CSV: $e';
        _caricamento = false;
      });
    }
  }

  Future<void> _salvaSuSupabase() async {
    if (_righePronte.isEmpty) return;

    setState(() {
      _caricamento = true;
      _messaggioStato = null;
      _errore = false;
    });

    try {
      await _supabase.from('maturato_locali').delete().neq('id', 0);

      const dimensioneBlocco = 200;
      for (var i = 0; i < _righePronte.length; i += dimensioneBlocco) {
        final fine = (i + dimensioneBlocco < _righePronte.length)
            ? i + dimensioneBlocco
            : _righePronte.length;
        final blocco = _righePronte.sublist(i, fine);
        await _supabase.from('maturato_locali').insert(blocco);
      }

      setState(() {
        _errore = false;
        _messaggioStato =
            'Caricamento completato: ${_righePronte.length} locali aggiornati su Supabase.';
        _caricamento = false;
      });
    } catch (e) {
      setState(() {
        _errore = true;
_messaggioStato = 'Errore durante il salvataggio su Supabase: $e';
_caricamento = false;
});
}
}
String _formatEuro(num valore) {
final negativo = valore < 0;
final parti = valore.abs().toStringAsFixed(2).split('.');
final intero = parti[0].replaceAllMapped(
RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
(m) => '${m[1]}.',
);
return '${negativo ? '-' : ''}€ $intero,${parti[1]}';
}
@override
Widget build(BuildContext context) {
final anteprima = _righePronte.take(25).toList();
return Scaffold(
appBar: AppBar(
title: const Text('Caricamento CSV Maturato'),
),
body: Padding(
padding: const EdgeInsets.all(20),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Esporta il foglio Excel come "CSV UTF-8" e caricalo qui. '
'La colonna "Esattore di Rif." viene abbinata automaticamente a '
'utenti_autorizzazioni.nome_completo (anche con Nome e Cognome invertiti).',
style: TextStyle(fontSize: 14),
),
const SizedBox(height: 16),
Wrap(
spacing: 12,
runSpacing: 12,
crossAxisAlignment: WrapCrossAlignment.center,
children: [
ElevatedButton.icon(
onPressed: _caricamento ? null : _scegliELeggiCsv,
icon: const Icon(Icons.upload_file),
label: const Text('Seleziona file CSV'),
),
ElevatedButton.icon(
onPressed: (_caricamento || _righePronte.isEmpty)
? null
: _salvaSuSupabase,
icon: const Icon(Icons.cloud_upload),
label: const Text('Sostituisci dati su Supabase'),
),
if (_nomeFile != null)
Text(
'File: $_nomeFile',
style: const TextStyle(fontWeight: FontWeight.w600),
),
],
),
if (_caricamento) ...[
const SizedBox(height: 16),
const LinearProgressIndicator(),
],
if (_messaggioStato != null) ...[
const SizedBox(height: 16),
Container(
width: double.infinity,
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: _errore ? Colors.red.shade50 : Colors.green.shade50,
borderRadius: BorderRadius.circular(8),
border: Border.all(
color: _errore ? Colors.red.shade300 : Colors.green.shade300,
),
),
child: Text(
_messaggioStato!,
style: TextStyle(
color: _errore ? Colors.red.shade900 : Colors.green.shade900,
fontWeight: FontWeight.w600,
),
),
),
],
if (_nonAbbinati.isNotEmpty) ...[
const SizedBox(height: 12),
Container(
width: double.infinity,
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: Colors.amber.shade50,
borderRadius: BorderRadius.circular(8),
border: Border.all(color: Colors.amber.shade400),
),
child: Text(
'Esattori di Rif. non trovati in utenti_autorizzazioni '
'(salvati comunque senza email): ${_nonAbbinati.join(', ')}',
style: TextStyle(color: Colors.amber.shade900),
),
),
],
const SizedBox(height: 16),
if (_righePronte.isNotEmpty)
Text(
'Anteprima (prime ${anteprima.length} di ${_righePronte.length} righe — '
'abbinate: $_abbinatiCount)',
style: const TextStyle(fontWeight: FontWeight.bold),
),
const SizedBox(height: 8),
Expanded(
child: anteprima.isEmpty
? const Center(
child: Text('Nessun file CSV caricato al momento.'),
)
: SingleChildScrollView(
scrollDirection: Axis.horizontal,
child: SingleChildScrollView(
child: DataTable(
columns: const [
DataColumn(label: Text('Locale')),
DataColumn(label: Text('Zona')),
DataColumn(label: Text('Localita')),
DataColumn(label: Text('Indirizzo')),
DataColumn(label: Text('Esattore di Rif.')),
DataColumn(label: Text('Email abbinata')),
DataColumn(label: Text('Maturato Eff.')),
],
rows: anteprima.map((r) {
final email = (r['esattore_email'] ?? '').toString();
return DataRow(
cells: [
DataCell(Text((r['locale'] ?? '').toString())),
DataCell(Text((r['zona'] ?? '').toString())),
DataCell(Text((r['localita'] ?? '').toString())),
DataCell(Text((r['indirizzo'] ?? '').toString())),
DataCell(Text((r['esattore_rif'] ?? '').toString())),
DataCell(
Text(
email.isEmpty ? 'Non abbinato' : email,
style: TextStyle(
color: email.isEmpty
? Colors.orange.shade800
: Colors.green.shade800,
),
),
),
DataCell(
Text(
_formatEuro((r['maturato_effettivo'] as num?) ?? 0),
),
),
],
);
}).toList(),
),
),
),
),
],
),
),
);
}
}