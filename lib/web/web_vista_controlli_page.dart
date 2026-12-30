import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const List<String> kColonneVistaControlli = [
  'Filiale',
  'EsattoreNome',
  'IdApparecchio',
  'Identificativo',
  'PKA',
  'Codice',
  'Nome',
  'ConcessionarioNome',
  'TipoText',
  'Categoria',
  'DataInstallazione',
  'HopperCarica',
  'HopperRefillSoc',
  'Acconti',
  'MatParteLocale',
  'MatImportoIncasso',
  'DATALETTURALASTCONT',
  'locale',
  'IdLocale',
  'Indirizzo',
  'Localita',
  'Provincia',
  'RagioneSociale',
  'MaturatoLocaleEffettivo',
  'MaturatoLocale',
];

class WebVistaControlliPage extends StatefulWidget {
  final bool isSuperAdmin;
  const WebVistaControlliPage({super.key, this.isSuperAdmin = false});

  @override
  State<WebVistaControlliPage> createState() => _WebVistaControlliPageState();
}

class _WebVistaControlliPageState extends State<WebVistaControlliPage> {
  List<Map<String, dynamic>> righe = [];
  bool loading = true;
  bool uploading = false;
  String ricerca = '';
  String stato = '';
    final ScrollController _scrollOrizzontale = ScrollController();

  @override
  void dispose() {
    _scrollOrizzontale.dispose();
    super.dispose();
  }


  @override
  void initState() {
    super.initState();
    carica();
  }

  Future<void> carica() async {
    setState(() => loading = true);
    final sb = Supabase.instance.client;
    final tutte = <Map<String, dynamic>>[];
    for (int off = 0; ; off += 1000) {
      final b = List<Map<String, dynamic>>.from(
        await sb.from('vista_locali_apparecchi').select().range(off, off + 999),
      );
      tutte.addAll(b);
      if (b.length < 1000) break;
    }
    if (!mounted) return;
    setState(() {
      righe = tutte;
      loading = false;
    });
  }

  List<String> _splitCsv(String riga, String sep) {
    final out = <String>[];
    final buf = StringBuffer();
    bool inQuotes = false;
    for (int i = 0; i < riga.length; i++) {
      final c = riga[i];
      if (c == '"') {
        if (inQuotes && i + 1 < riga.length && riga[i + 1] == '"') {
          buf.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (c == sep && !inQuotes) {
        out.add(buf.toString().trim());
        buf.clear();
      } else {
        buf.write(c);
      }
    }
    out.add(buf.toString().trim());
    return out;
  }
  Future<void> caricaCsv() async {
        final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt'],
    );
    if (files == null || files.isEmpty) {
      return;
    }
    final bytes = await files.first.readAsBytes();
    setState(() {
      uploading = true;
      stato = 'Lettura file in corso...';
    });
    try {
      var testo = utf8.decode(bytes, allowMalformed: true);
      if (testo.startsWith('\uFEFF')) testo = testo.substring(1);
      final linee = const LineSplitter()
          .convert(testo)
          .where((l) => l.trim().isNotEmpty)
          .toList();
      if (linee.length < 2) {
        setState(() {
          uploading = false;
          stato = 'File vuoto o senza righe dati.';
        });
        return;
      }
      final prima = linee.first;
      final sep = ';'.allMatches(prima).length >= ','.allMatches(prima).length
          ? ';'
          : ',';
      final headers = _splitCsv(prima, sep);
      final mappaCol = <String, int>{};
      for (int i = 0; i < headers.length; i++) {
        mappaCol[headers[i].toLowerCase()] = i;
      }
      final pronte = <Map<String, dynamic>>[];
      for (int r = 1; r < linee.length; r++) {
        final celle = _splitCsv(linee[r], sep);
        final row = <String, dynamic>{};
        for (final col in kColonneVistaControlli) {
          final idx = mappaCol[col.toLowerCase()];
          row[col] = (idx != null && idx < celle.length) ? celle[idx] : '';
        }
        pronte.add(row);
      }
      final sb = Supabase.instance.client;
      await sb.from('vista_locali_apparecchi').delete().neq('IdLocale', '__none__');
      for (int i = 0; i < pronte.length; i += 200) {
        final fine = (i + 200 < pronte.length) ? i + 200 : pronte.length;
        await sb.from('vista_locali_apparecchi').insert(pronte.sublist(i, fine));
      }
      if (!mounted) return;
      setState(() {
        uploading = false;
        stato = 'Caricate ${pronte.length} righe.';
      });
      carica();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        uploading = false;
        stato = 'Errore upload: $e';
      });
    }
  }

  @override
   Widget _cella(String testo, {bool header = false}) {
    return Container(
      width: 160,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(color: Colors.grey.shade300, width: 0.6),
        ),
      ),
      child: Text(
        testo,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: header ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = ricerca.trim().toLowerCase();
    final filtrate = q.isEmpty
        ? righe
        : righe
            .where((r) => kColonneVistaControlli
                .any((c) => '${r[c] ?? ''}'.toLowerCase().contains(q)))
            .toList();
    final larghezzaTotale = kColonneVistaControlli.length * 160.0;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('Vista Controlli',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(width: 12),
          Text('${filtrate.length} righe',
              style: const TextStyle(color: Colors.black54)),
          const Spacer(),
          if (widget.isSuperAdmin)
            FilledButton.icon(
              onPressed: uploading ? null : caricaCsv,
              icon: const Icon(Icons.upload_file),
              label: Text(uploading ? 'Caricamento...' : 'Upload CSV'),
            ),
        ]),
        if (stato.isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 6), child: Text(stato)),
        const SizedBox(height: 10),
        TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Cerca per locale, codice, esattore, filiale...',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => setState(() => ricerca = v),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
                              : Scrollbar(
                  controller: _scrollOrizzontale,
                  thumbVisibility: true,
                  interactive: true,
                  child: SingleChildScrollView(
                    controller: _scrollOrizzontale,
                    scrollDirection: Axis.horizontal,

                    child: SizedBox(
                      width: larghezzaTotale,
                      child: Column(children: [
                        Container(
                          color: Colors.grey.shade200,
                          child: Row(children: [
                            for (final c in kColonneVistaControlli)
                              _cella(c, header: true),
                          ]),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: ListView.builder(
                            itemCount: filtrate.length,
                            itemBuilder: (_, idx) {
                              final r = filtrate[idx];
                              return Container(
                                color: idx.isEven
                                    ? Colors.white
                                    : Colors.grey.shade50,
                                decoration: null,
                                child: Row(children: [
                                  for (final c in kColonneVistaControlli)
                                    _cella('${r[c] ?? ''}'),
                                ]),
                              );
                            },
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
        ),
      ]),
    );
  }
}

