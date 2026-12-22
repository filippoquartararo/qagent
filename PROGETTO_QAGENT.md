# PASSAPORTO DI PROGETTO - QAGENT (Aggiornato)

## REGOLE DI COMUNICAZIONE CON ME (IMPORTANTE)
- Non sono un programmatore: spiegami ogni passaggio in modo semplice, chiaro e passo dopo passo (dove cliccare, quale file aprire, cosa cancellare e cosa incollare).
- Non dare per scontato che io conosca termini tecnici o comandi da terminale senza spiegarmi esattamente dove e come eseguirli.

## 1. Architettura & Deploy Attuale
- **Stack Tecnologico:** Unico codebase Flutter (Dart) con routing automatico tramite `kIsWeb` in `lib/main.dart`:
  - **Android (`kIsWeb == false`):** App Mobile operativa (`LoginUnicoPage` -> `ControllerPage`), compilata in APK Release con icona personalizzata (`assets/icona_qagent.png`, "Q" stilizzata verde pisello `#25D366` / smeraldo `#128C7E` su bianco) e permesso `INTERNET` in `AndroidManifest.xml`.
  - **Web (`kIsWeb == true`):** Portale Backoffice (`WebLoginPage` -> `WebPortalPage`) pubblicato su GitHub Pages (`https://github.io`) tramite compilazione `flutter build web --base-href "/qagent/"` nella cartella `docs/` del repository pubblico `filippoquartararo/qagent`.
- **Backend & Cloud:** Supabase (`https://supabase.co`), utilizzato per Database PostgreSQL, Storage (allegati per foto e firme PNG) e Authentication (login email/password per il Portale Web).

## 2. Struttura File Principali del Codice (`lib/`)
- `lib/main.dart`: Inizializza Supabase e indirizza su `WebLoginPage()` (browser PC) o `LoginUnicoPage()` (smartphone).
- **Moduli App Mobile:**
  - `lib/controller_page.dart`: Login rapido tramite cognome (`username` su `utenti_autorizzazioni`), dashboard operativa con scelta moduli, Bozze da Sincronizzare, Cestino (ripristino/eliminazione definitiva) e pulsante SINCRONIZZA (che porta `stato_invio` da `'bozza'` a `'inviato'` attivando i trigger delle Non Conformità).
  - `lib/moduli_cassa_mezzi.dart`: Contiene `ModuloAutomezzoPage` e `ModuloFondoCassaPage` (con calcolo automatico differenza cassa e pad firma dell'Esattore salvata su Storage).
  - `lib/mobile/aree_esterne_page.dart`: Area Esattore & Direttore di Filiale su App Mobile già operativa (ricezione Non Conformità assegnate filtrate per `nome_completo` o `filiale` e chiusura con note e foto di risoluzione).
- **Moduli Portale Web (`lib/web/`):**
  - `web_login_page.dart`: Schermata di accesso con tema verde (`#075E54` / `#128C7E`), logo Q stilizzato, titolo "QAgent • Portale R.G.I." e firma d'autore in basso a sinistra.
  - `web_portal_page.dart`: Layout principale con menu laterale basato sui permessi (`perm_*` e `is_super_admin`), Dashboard & Grafici, Tabella Automezzi (con export CSV e zoom foto/firme), Controlli Esercenti, Controlli AWP, Interviste DR 15, Verifica Fondo Cassa e Gestione Permessi.
  - `web_controlli_nc_page.dart`: Contiene 3 viste direzionali:
    1. `GestioneNonConformitaWeb`: Elenco Non Conformità diviso in 4 schede per modulo (Esercente, AWP, Automezzo, Fondo Cassa), filtri per stato/filiale e chiusura manuale.
    2. `CoperturaControlli2026Web`: Incrocio tra `vista_locali_apparecchi` e i controlli effettuati nel 2026 per individuare Locali e Macchine non ancora controllati.
    3. `RegiaDomandeWeb`: Pannello Super Admin per decidere quali domande aprono una Non Conformità (`genera_nc`), la risposta critica, il destinatario (`ESATTORE` vs `DIRETTORE_FILIALE`) e aggiungere nuove domande extra senza ricompilare l'app.
  - `web_permessi_page.dart` / `web_dashboard_widgets.dart` / `web_sezioni_extra.dart` / `foto_zoom_dialog.dart`: Componenti di supporto per permessi, grafici, tabelle generiche e ingrandimento allegati.

## 3. Database & Automazioni su Supabase
- **Anagrafica & Controlli:**
  - `vista_locali_apparecchi`: Vista master di locali, filiali, esattori e apparecchi AWP.
  - `controllo_esercente`, `controllo_awp`, `controllo_automezzo`, `verifica_fondo_cassa`, `intervista_soddisfazione`: Tabelle operative con workflow `bozza` -> `inviato` e supporto `risposte_extra` (JSONB).
- **Utenti & Permessi (`utenti_autorizzazioni`):**
  - Unica tabella centrale: usa `username` + `ruolo_app` + `moduli_abilitati` per l'accesso rapido su App Mobile, ed `email` + `perm_*` + `is_super_admin` per il Portale Web (abbinata a Supabase Authentication).
- **Motore Dinamico Non Conformità:**
  - `config_domande_controllo`: Tabella di regia con i flag `genera_nc`, `risposta_critica` e `ruolo_destinatario`.
  - `non_conformita` + Trigger SQL `valuta_nc_dinamico()`: Al passaggio a `'inviato'` di qualsiasi dei 4 moduli, valuta le regole attive in `config_domande_controllo` e apre automaticamente le Non Conformità assegnandole all'Esattore (per Esercente/AWP) o al Direttore di Filiale (per Automezzo/Fondo Cassa).

## 4. Funzionalità già completate di recente
- **Area Esattore & Direttore di Filiale su App Mobile (`lib/mobile/aree_esterne_page.dart`):** Completata la gestione e chiusura delle Non Conformità direttamente dal telefono con note e foto.
- **Creazione Utenti Web completa dal Portale (`lib/web/web_permessi_page.dart` + Edge Function `crea-utente-web`):** Completata la gestione utenti Web con creazione diretta credenziali Auth e matrice permessi dal Backoffice.

## 5. Prossimi Passi in Coda (Da fare)
1. **Allineamento Moduli App Mobile con il Database Supabase (In corso):** Verificare tutte le colonne delle 5 tabelle operative (`controllo_esercente`, `controllo_awp`, `controllo_automezzo`, `verifica_fondo_cassa`, `intervista_soddisfazione`) e aggiornare i rispettivi moduli Flutter (`lib/moduli_check.dart` e `lib/moduli_cassa_mezzi.dart`) affinché tutti i campi vengano raccolti e salvati correttamente.
2. **Notifiche Email Automatiche:** Invio automatico di un'email all'indirizzo dell'Esattore o del Direttore di Filiale non appena il trigger inserisce una riga in `non_conformita`.
