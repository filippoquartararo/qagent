# Mappa File QAgent

## Regole di lavoro
- Utente NON programmatore: fornire SEMPRE file completi pronti per Ctrl+A -> Ctrl+V -> Ctrl+S (oppure riga esatta da cercare con Ctrl+F indicando "subito prima" o "subito dopo", mai riferimenti a parentesi chiuse). Comandi terminale uno per riga.
- Stack: Flutter (App Android + Portale Web in /docs su GitHub Pages, repo filippoquartararo/qagent, branch main) + Supabase (progetto xuykbpjsvlcidqfoymuy, bucket Storage "allegati").

## App Mobile (`lib/mobile/`)
- `lib/main.dart` -> Avvio Supabase, login unico con AutofillGroup/salvataggio password (PC >= 700px -> grafica verde Portale R.G.I. e WebPortalPage, smartphone/solo accesso_app -> App Mobile)
- `lib/controller_page.dart` -> Schermata iniziale App Mobile e popup automatico Km su tutti i veicoli assegnati (finestra 30 -> 2)
- `lib/mobile/mio_automezzo_page.dart` -> Scheda mezzo (anche multi-veicolo), invio Km e storico interventi con tabella di dettaglio
- `lib/mobile/dr31_cambio_mezzo_page.dart` -> Verbale DR 31 con 6 foto obbligatorie (`foto_mezzo_json`) e doppia firma
- `lib/mobile/documenti_aziendali_page.dart` -> Elenco PDF per tutti e mansionari personali (`destinatario_email`)
- `lib/mobile/notifiche_km_service.dart` -> Notifica locale Android il 1° del mese alle 09:00

## Portale Web (`lib/web/`)
- `lib/web/web_portal_page.dart` -> Menu laterale e collegamento tra tutte le sezioni web
- `lib/web/web_dashboard_widgets.dart` -> Contenitore Dashboard con due tendine apribili/chiudibili
- `lib/web/dash_parco_mezzi_section.dart` -> Riepilogo flotta, elettriche/termiche, spesa anno/mese, budget annuale (`automezzi_budget_annuale`), budget mensile diviso 12 e delta €/%
- `lib/web/dash_controlli_section.dart` -> Confronto anno corrente vs precedente su Controlli Esercente, AWP, Interviste (`intervista_soddisfazione`), Fondi Cassa e NC (rilevate, chiuse, aperte)
- `lib/web/web_parco_mezzi_page.dart` -> Anagrafica automezzi (`MARCA`, `MODELLO`, scadenze assicurazione/bollo/revisione) e Assegnazioni & Storico
- `lib/web/web_parco_manutenzioni_tab.dart` -> Inserimento ed elenco manutenzioni con fornitore vincolato ad `automezzi_fornitori`
- `lib/web/web_dr31_archivio_page.dart` -> Archivio web verbali DR 31 con 6 foto, modifica ed elimina
- `lib/web/web_documenti_page.dart` -> Caricamento PDF aziendali e mansionari personali
- `lib/web/web_anagrafica_clienti_page.dart` -> Anagrafica Clienti essenziale (`anagrafica_clienti.ragione_sociale`)
- `lib/web/web_anagrafica_fornitori_page.dart` -> Anagrafica Fornitori essenziale (`automezzi_fornitori.nome`)
- `lib/web/web_permessi_page.dart` -> Utenti, credenziali e permessi
