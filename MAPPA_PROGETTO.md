# Mappa File QAgent

## App Mobile (`lib/mobile/`)
- `lib/main.dart` -> Avvio Supabase, login unico (PC -> Portale Web, iPhone/Android -> App Mobile)
- `lib/controller_page.dart` -> Schermata iniziale App Mobile e popup automatico Km (finestra 30 -> 2)
- `lib/mobile/mio_automezzo_page.dart` -> Scheda mezzo (anche multi-veicolo), invio Km e storico interventi con tabella di dettaglio
- `lib/mobile/dr31_cambio_mezzo_page.dart` -> Verbale DR 31 con 6 foto obbligatorie e doppia firma
- `lib/mobile/documenti_aziendali_page.dart` -> Elenco PDF per tutti e mansionari personali
- `lib/mobile/notifiche_km_service.dart` -> Notifica locale Android il 1° del mese alle 09:00

## Portale Web (`lib/web/`)
- `lib/web/web_portal_page.dart` -> Menu laterale e collegamento tra tutte le sezioni web
- `lib/web/web_parco_mezzi_page.dart` -> Anagrafica automezzi (`MARCA`, `MODELLO`, scadenze) e schede flotta
- `lib/web/web_parco_manutenzioni_tab.dart` -> Inserimento ed elenco manutenzioni e fatture
- `lib/web/web_dr31_archivio_page.dart` -> Archivio web verbali DR 31 con foto, modifica ed elimina
- `lib/web/web_documenti_page.dart` -> Caricamento PDF aziendali e mansionari personali
- `lib/web/web_permessi_page.dart` -> Utenti, credenziali e permessi
