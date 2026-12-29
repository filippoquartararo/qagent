import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _ColonnaExtra {
  const _ColonnaExtra({
    required this.chiave,
    required this.etichetta,
    this.isEuro = false,
  });

  final String chiave;
  final String etichetta;
  final bool isEuro;
}

const List<_ColonnaExtra> _colonneExtraDisponibili = [
  _ColonnaExtra(chiave: 'codice', etichetta: 'Codice'),
  _ColonnaExtra(chiave: 'zona', etichetta: 'Zona'),
  _ColonnaExtra(chiave: 'localita', etichetta: 'Località'),
  _ColonnaExtra(chiave: 'provincia', etichetta: 'Provincia'),
  _ColonnaExtra(chiave: 'indirizzo', etichetta: 'Indirizzo'),
  _ColonnaExtra(chiave: 'num_apparecchi', etichetta: 'N. Apparecchi'),
  _ColonnaExtra(chiave: 'maturato', etichetta: 'Maturato Lordo', isEuro: true),
  _ColonnaExtra(chiave: 'acconto', etichetta: 'Acconto', isEuro: true),
  _ColonnaExtra(chiave: 'parte_societa', etichetta: 'Quota Società', isEuro: true),
  _ColonnaExtra(
    chiave: 'refill_da_recuperare',
    etichetta: 'Refill da recuperare',
    isEuro: true,
  ),
  _ColonnaExtra(chiave: 'tasse', etichetta: 'Tasse', isEuro: true),
  _ColonnaExtra(chiave: 'ultimo_incasso', etichetta: 'Ultimo Incasso'),
  _ColonnaExtra(chiave: 'agente', etichetta: 'Agente'),
];

String _formatEuroGlobal(num valore) {
  final negativo = valore < 0;
  final parti = valore.abs().toStringAsFixed(2).split('.');
  final intero = parti[0].replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]}.',
  );
  return '${negativo ? '-' : ''}€ $intero,${parti[1]}';
}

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

  bool _caricamentoRiepilogo = false;
  String? _erroreRiepilogo;
  List<Map<String, dynamic>> _datiSalvati = [];
  String? _esattoreSelezionato;
  final Set<String> _colonneExtraScelte = {};

  @override
  void initState() {
    super.initState();
    _caricaDatiSalvati();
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

  List<String> _elencoEsattori() {
    final nomi = <String>{};
    for (final r in _datiSalvati) {
      final nome = (r['esattore_rif'] ?? '').toString().trim();
      if (nome.isNotEmpty) nomi.add(nome);
    }
    final lista = nomi.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return lista;
  }

  Future<void> _caricaDatiSalvati() async {
    setState(() {
      _caricamentoRiepilogo = true;
      _erroreRiepilogo = null;
    });

    try {
      final tutteLeRighe = <Map<String, dynamic>>[];
      const passo = 1000;
      var inizio = 0;

      while (true) {
        final blocco = await _supabase
            .from('maturato_locali')
            .select()
            .range(inizio, inizio + passo - 1);
        final lista = List<Map<String, dynamic>>.from(blocco);
        tutteLeRighe.addAll(lista);
        if (lista.length < passo) break;
        inizio += passo;
      }

      if (!mounted) return;
      final esattori = <String>{};
      for (final r in tutteLeRighe) {
        final nome = (r['esattore_rif'] ?? '').toString().trim();
        if (nome.isNotEmpty) esattori.add(nome);
      }
      final ordinati = esattori.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

      setState(() {
        _datiSalvati = tutteLeRighe;
        if (_esattoreSelezionato == null ||
            !ordinati.contains(_esattoreSelezionato)) {
          _esattoreSelezionato = ordinati.isNotEmpty ? ordinati.first : null;
        }
        _caricamentoRiepilogo = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erroreRiepilogo = 'Errore nel caricamento dei dati: $e';
        _caricamentoRiepilogo = false;
      });
    }
  }

  Future<void> _scegliELeggiCsv() async {
    setState(() {
      _caricamento = true;
      _messaggioStato = null;
      _errore = false;
      _righePronte = [];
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

      for (var i = 1; i < tabella.length; i++) {
        final riga = tabella[i];
        final locale = leggi(riga, ['locale']);
        if (locale.isEmpty) continue;

        final esattoreRif = leggi(riga, [
          'esattore di rif',
          'esattore di riferimento',
          'esattore_rif',
        ]);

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
'caricato_il': adessoIso,
});
}
setState(() {
_nomeFile = file.name;
_righePronte = righeElaborate;
_messaggioStato =
'File letto: ${righeElaborate.length} locali pronti per il salvataggio.';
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
Future _salvaSuSupabase() async {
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
await _caricaDatiSalvati();
} catch (e) {
setState(() {
_errore = true;
_messaggioStato = 'Errore durante il salvataggio su Supabase: $e';
_caricamento = false;
});
}
}
void _apriVistaEsattore() {
final scelto = _esattoreSelezionato;
if (scelto == null || scelto.isEmpty) return;
final righeEsattore = _datiSalvati
.where((r) => (r['esattore_rif'] ?? '').toString().trim() == scelto)
.toList()
..sort((a, b) {
final matA = ((a['maturato_effettivo'] as num?) ?? 0).toDouble();
final matB = ((b['maturato_effettivo'] as num?) ?? 0).toDouble();
return matB.compareTo(matA);
});
final colonneExtra = _colonneExtraDisponibili
.where((c) => _colonneExtraScelte.contains(c.chiave))
.toList();
Navigator.push(
context,
MaterialPageRoute(
builder: (_) => _DettaglioMaturatoEsattorePage(
esattore: scelto,
righe: righeEsattore,
colonneExtra: colonneExtra,
),
),
);
}
Widget _costruisciTabSelezione() {
final esattori = _elencoEsattori();
final valoreDropdown =
esattori.contains(_esattoreSelezionato) ? _esattoreSelezionato : null;
return Padding(
padding: const EdgeInsets.all(20),
child: _caricamentoRiepilogo
? const Center(child: CircularProgressIndicator())
: _erroreRiepilogo != null
? Center(child: Text(_erroreRiepilogo!))
: SingleChildScrollView(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Seleziona l\'esattore di riferimento e scegli le eventuali colonne '
'aggiuntive. Locale, Maturato Effettivo e Quota Cliente restano '
'sempre bloccate nelle prime tre posizioni.',
style: TextStyle(fontSize: 14),
),
const SizedBox(height: 16),
Wrap(
spacing: 12,
runSpacing: 12,
crossAxisAlignment: WrapCrossAlignment.center,
children: [
SizedBox(
width: 340,
child: DropdownButtonFormField(
initialValue: valoreDropdown,
decoration: const InputDecoration(
labelText: 'Esattore di riferimento',
border: OutlineInputBorder(),
),
items: esattori
.map(
(nome) => DropdownMenuItem(
value: nome,
child: Text(nome),
),
)
.toList(),
onChanged: (v) =>
setState(() => _esattoreSelezionato = v),
),
),
OutlinedButton.icon(
onPressed: _caricaDatiSalvati,
icon: const Icon(Icons.refresh),
label: const Text('Aggiorna elenco'),
),
],
),
const SizedBox(height: 20),
const Text(
'Colonne fisse (sempre visibili per prime):',
style: TextStyle(fontWeight: FontWeight.bold),
),
const SizedBox(height: 8),
const Wrap(
spacing: 8,
runSpacing: 8,
children: [
Chip(
avatar: Icon(Icons.lock, size: 16),
label: Text('1. Locale'),
),
Chip(
avatar: Icon(Icons.lock, size: 16),
label: Text('2. Maturato Effettivo'),
),
Chip(
avatar: Icon(Icons.lock, size: 16),
label: Text('3. Quota Cliente'),
),
],
),
const SizedBox(height: 20),
const Text(
'Colonne aggiuntive (facoltative):',
style: TextStyle(fontWeight: FontWeight.bold),
),
const SizedBox(height: 8),
Wrap(
spacing: 8,
runSpacing: 8,
children: _colonneExtraDisponibili.map((col) {
final attiva = _colonneExtraScelte.contains(col.chiave);
return FilterChip(
label: Text(col.etichetta),
selected: attiva,
onSelected: (selezionata) {
setState(() {
if (selezionata) {
_colonneExtraScelte.add(col.chiave);
} else {
_colonneExtraScelte.remove(col.chiave);
}
});
},
);
}).toList(),
),
const SizedBox(height: 24),
FilledButton.icon(
onPressed:
valoreDropdown == null ? null : _apriVistaEsattore,
icon: const Icon(Icons.visibility),
label: const Text('Visualizza'),
),
],
),
),
);
}
Widget _costruisciTabCaricamento() {
final anteprima = _righePronte.take(25).toList();
return Padding(
padding: const EdgeInsets.all(20),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Esporta il foglio Excel come "CSV UTF-8" e caricalo qui.',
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
const SizedBox(height: 16),
if (_righePronte.isNotEmpty)
Text(
'Anteprima (prime ${anteprima.length} di ${_righePronte.length} righe)',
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
DataColumn(label: Text('Esattore di Rif.')),
DataColumn(label: Text('Maturato Effettivo'), numeric: true),
DataColumn(label: Text('Quota Cliente'), numeric: true),
],
rows: anteprima.map((r) {
return DataRow(
cells: [
DataCell(Text((r['locale'] ?? '').toString())),
DataCell(Text((r['esattore_rif'] ?? '').toString())),
DataCell(
Text(
_formatEuroGlobal(
(r['maturato_effettivo'] as num?) ?? 0,
),
),
),
DataCell(
Text(
_formatEuroGlobal(
(r['parte_locale'] as num?) ?? 0,
),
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
);
}
@override
Widget build(BuildContext context) {
return DefaultTabController(
length: 2,
child: Scaffold(
appBar: AppBar(
title: const Text('Maturato'),
bottom: const TabBar(
tabs: [
Tab(icon: Icon(Icons.list_alt), text: 'Esattori'),
Tab(icon: Icon(Icons.upload_file), text: 'Caricamento CSV'),
],
),
),
body: TabBarView(
children: [
_costruisciTabSelezione(),
_costruisciTabCaricamento(),
],
),
),
);
}
}
class _DettaglioMaturatoEsattorePage extends StatelessWidget {
  const _DettaglioMaturatoEsattorePage({
    required this.esattore,
    required this.righe,
    required this.colonneExtra,
  });

  final String esattore;
  final List<Map<String, dynamic>> righe;
  final List<_ColonnaExtra> colonneExtra;

  bool _isUltimoIncassoMeseCorrente(dynamic raw) {
    final testo = (raw ?? '').toString().trim();
    if (testo.isEmpty) return false;

    final soloData = testo.split(RegExp(r'[\sT]')).first;
    int? anno;
    int? mese;

    final matchIt = RegExp(r'^(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})$')
        .firstMatch(soloData);
    if (matchIt != null) {
      mese = int.tryParse(matchIt.group(2)!);
      final annoRaw = int.tryParse(matchIt.group(3)!);
      if (annoRaw != null) {
        anno = annoRaw < 100 ? 2000 + annoRaw : annoRaw;
      }
    } else {
      final matchIso = RegExp(r'^(\d{4})[/\-.](\d{1,2})[/\-.](\d{1,2})$')
          .firstMatch(soloData);
      if (matchIso != null) {
        anno = int.tryParse(matchIso.group(1)!);
        mese = int.tryParse(matchIso.group(2)!);
      }
    }

    if (anno == null || mese == null) return false;
    final oggi = DateTime.now();
    return anno == oggi.year && mese == oggi.month;
  }

  @override
  Widget build(BuildContext context) {
    final totaleEffettivo = righe.fold<double>(
      0,
      (s, r) => s + ((r['maturato_effettivo'] as num?) ?? 0).toDouble(),
    );
    final totaleQuotaCliente = righe.fold<double>(
      0,
      (s, r) => s + ((r['parte_locale'] as num?) ?? 0).toDouble(),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(esattore),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Wrap(
                spacing: 24,
                runSpacing: 8,
                children: [
                  Text(
                    'Locali: ${righe.length}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Totale Maturato Effettivo: ${_formatEuroGlobal(totaleEffettivo)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade900,
                    ),
                  ),
                  Text(
                    'Totale Quota Cliente: ${_formatEuroGlobal(totaleQuotaCliente)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  child: DataTable(
                    columns: [
                      const DataColumn(label: Text('Locale')),
                      const DataColumn(
                        label: Text('Maturato Effettivo'),
                        numeric: true,
                      ),
                      const DataColumn(
                        label: Text('Quota Cliente'),
                        numeric: true,
                      ),
                      ...colonneExtra.map(
                        (c) => DataColumn(
                          label: Text(c.etichetta),
                          numeric: c.isEuro || c.chiave == 'num_apparecchi',
                        ),
                      ),
                    ],
                    rows: righe.map((r) {
                      final incassatoNelMese =
                          _isUltimoIncassoMeseCorrente(r['ultimo_incasso']);
                      return DataRow(
                        color: incassatoNelMese
                            ? WidgetStateProperty.all(Colors.green.shade50)
                            : null,
                        cells: [
                          DataCell(
                            Text(
                              (r['locale'] ?? '').toString(),
                              style: incassatoNelMese
                                  ? TextStyle(
                                      color: Colors.green.shade900,
                                      fontWeight: FontWeight.bold,
                                    )
                                  : null,
                            ),
                          ),
                          DataCell(
                            Text(
                              _formatEuroGlobal(
                                (r['maturato_effettivo'] as num?) ?? 0,
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              _formatEuroGlobal(
                                (r['parte_locale'] as num?) ?? 0,
                              ),
                            ),
                          ),
                          ...colonneExtra.map((c) {
                            final val = r[c.chiave];
                            final testo = c.isEuro
                                ? _formatEuroGlobal((val as num?) ?? 0)
                                : (val ?? '-').toString();
                            return DataCell(Text(testo));
                          }),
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
