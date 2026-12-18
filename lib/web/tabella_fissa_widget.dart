import 'package:flutter/material.dart';

class ColonnaTabella {
  final String titolo;
  final double larghezza;
  final String chiaveSort;
  final bool numerica;

  const ColonnaTabella({
    required this.titolo,
    required this.larghezza,
    required this.chiaveSort,
    this.numerica = false,
  });
}

class TabellaFissaWeb extends StatefulWidget {
  final List<ColonnaTabella> colonne;
  final List<Map<String, dynamic>> dati;
  final List<Widget> Function(Map<String, dynamic> riga) buildCelle;
  final Color coloreHeader;

  const TabellaFissaWeb({
    super.key,
    required this.colonne,
    required this.dati,
    required this.buildCelle,
    this.coloreHeader = const Color(0xFFE0F2F1),
  });

  @override
  State<TabellaFissaWeb> createState() => TabellaFissaWebState();
}

class TabellaFissaWebState extends State<TabellaFissaWeb> {
  String? sortKey;
  bool ascending = true;
  final ScrollController hCtrl = ScrollController();

  @override
  void dispose() {
    hCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get datiOrdinati {
    final lista = List<Map<String, dynamic>>.from(widget.dati);
    if (sortKey == null) return lista;
    final col = widget.colonne.firstWhere(
      (c) => c.chiaveSort == sortKey,
      orElse: () => widget.colonne.first,
    );

    lista.sort((a, b) {
      final va = a[sortKey];
      final vb = b[sortKey];
      int cmp;
      if (col.numerica) {
        final na = double.tryParse('${va ?? 0}'.replaceAll(',', '.')) ?? 0;
        final nb = double.tryParse('${vb ?? 0}'.replaceAll(',', '.')) ?? 0;
        cmp = na.compareTo(nb);
      } else {
        cmp = '${va ?? ''}'.toLowerCase().compareTo('${vb ?? ''}'.toLowerCase());
      }
      return ascending ? cmp : -cmp;
    });
    return lista;
  }

  @override
  Widget build(BuildContext context) {
    final righe = datiOrdinati;
    final larghezzaTotale = widget.colonne.fold<double>(24, (s, c) => s + c.larghezza);

    return Scrollbar(
      controller: hCtrl,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: hCtrl,
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: larghezzaTotale,
          child: Column(
            children: [
              Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: widget.coloreHeader,
                  border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
                ),
                child: Row(
                  children: widget.colonne.map((c) {
                    final attiva = sortKey == c.chiaveSort;
                    return SizedBox(
                      width: c.larghezza,
                      child: InkWell(
                        onTap: c.chiaveSort.isEmpty
                            ? null
                            : () {
                                setState(() {
                                  if (sortKey == c.chiaveSort) {
                                    ascending = !ascending;
                                  } else {
                                    sortKey = c.chiaveSort;
                                    ascending = true;
                                  }
                                });
                              },
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                c.titolo,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (c.chiaveSort.isNotEmpty)
                              Icon(
                                attiva
                                    ? (ascending ? Icons.arrow_upward : Icons.arrow_downward)
                                    : Icons.unfold_more,
                                size: 15,
                                color: attiva ? const Color(0xFF075E54) : Colors.black38,
                              ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: righe.length,
                  separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade200),
                  itemBuilder: (_, i) {
                    final celle = widget.buildCelle(righe[i]);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      color: i.isEven ? Colors.white : Colors.grey.shade50,
                      child: Row(
                        children: List.generate(widget.colonne.length, (idx) {
                          return SizedBox(
                            width: widget.colonne[idx].larghezza,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: idx < celle.length ? celle[idx] : const SizedBox(),
                            ),
                          );
                        }),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
