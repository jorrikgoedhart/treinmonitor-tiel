# Ons huishouden v0.4.4

**Volg eerst de [release- en migratiehandleiding](RELEASE-0.4.4.md).** De instructies van eerdere releases hieronder zijn historische context; voer oude SQL-scripts niet opnieuw uit.

# Update v0.4.3 – Transactieoverzicht en leren zonder AI

Upgrade vanaf v0.4.2: sla wijzigingen op, exporteer een back-up, sluit andere sessies en vervang de broncode in dezelfde GitHub-repository. Geen SQL-migratie, nieuwe configuratie of herimport nodig. Controleer Vercel Ready.

Transacties: wissel tussen Groepen, Te beoordelen en Alle transacties. Zoek op tegenpartij, categorie of omschrijving; filter op maand of categorie. Per pagina staan maximaal 25 regels. Open een regel voor de originele omschrijving, categorie en vaste-lastkeuze. Groepsfilters selecteren passende volledige groepen, niet individuele regels; controleer en sluit uitzonderingen uit. Handmatige bevestiging onthoudt standaard de herkenbare tegenpartij en past de regel toe op nog open matches met hoge zekerheid. Zet de optie uit voor een eenmalige keuze. Bij conflicten, onbekende tegenpartijen of algemene betaalplatformen wordt geen nieuwe regel geleerd. Bestaande andere boekingen blijven intact. Bulkgoedkeuring van voorstellen maakt geen expliciete regels aan. Regels en boekingen worden pas gedeeld na Opslaan in cloud. Geen externe AI of API.

Test: controleer 1194 transacties, kies een herkenbare open transactie, bevestig met onthouden, controleer de melding en andere open matches, sla op en vernieuw. Test een eenmalige keuze en een tegenstrijdige categorie. Controleer mobiel en zoeken. 20 unit-tests geslaagd; JSX syntactisch gecontroleerd, volledige Next.js-build en browserweergave niet getest. Live RLS-isolatie blijft een openstaand beveiligingspunt. Geen echte bankgegevens in de release.

---

# Ons huishouden v0.4 — historische import

## Upgrade vanaf v0.3
1. Sla wijzigingen op en exporteer een lokale JSON-back-up via Instellingen. Sluit andere sessies.
2. Vervang de applicatiebestanden in dezelfde private GitHub-repository door deze release. Voeg ook de nieuwe lib-bestanden en tests toe. Vercel bouwt automatisch. **Geen SQL-migratie nodig**; voer 001 en 002 niet opnieuw uit. Bestaande omgevingsvariabelen en account blijven behouden.
3. Wacht op Ready. Log in, controleer het testbudget. Gebruik eerst fictieve gegevens en voer de beveiligingscontrole hieronder uit.
4. Transacties > Historisch huishoudboekje importeren. Selecteer de oorspronkelijke .xlsx. De maandtabbladen worden lokaal in de browser gelezen; begrotingstabbladen worden overgeslagen. Controleer de importtelling en de codevertaling in lib/legacy-map.mjs. Bevestig en controleer de transacties; pas daarna Opslaan in cloud. Bestanden zelf worden niet naar Supabase geupload; de verwerkte records wel.
5. Importeer daarna het ABN AMRO TAB-bestand. Controleer alle automatische voorstellen via Alle transacties, en onbekende via Te beoordelen. Kies een categorie/subcategorie en Vast indien passend; Onthoud regel alleen voor een herhaalbare keuze. Sla op en herlaad. Controleer tweede apparaat. Herimport moet nul nieuwe transacties geven.

## Beveiliging voor echte data
RLS=true alleen is onvoldoende. Gebruik een tweede tijdelijk Supabase-testaccount (publieke registratie blijft uit) en fictieve data. Controleer dat beide accounts uitsluitend eigen administratie zien; test ook een save-conflict op twee apparaten. Controleer via de API met een ingelogde testgebruiker dat finance_transactions en household_state geen rijen van het andere account tonen, en dat anonieme SELECT en RPC-aanroepen worden geweigerd. Gebruik nooit service-role voor deze tests. Verwijder testaccount na afloop. Zie supabase/check_access.sql voor read-only inspectie van policies en grants; dit vervangt geen echte API-test. Laat echte gegevens buiten GitHub.

## Reikwijdte en beperkingen
- ExcelJS 4.4.0 toegevoegd voor browserimport. De exacte ExcelJS-integratie en volledige Next.js-build zijn hier niet getest (npm-afhankelijkheden niet beschikbaar); de kern is getest met uit het echte workbook uitgelezen rijen en echte TAB-export.
- Ondersteunt de historische structuur met maandtabbladen jan t/m dec, B:I bankvelden en J oude code. Ook headerloze bankregels in juni. Geen algemeen Excel-importformaat. Onbekende codes, ontbrekende codes, onduidelijke inkomsten en overboekingen vragen review. Controleer oude vaste-lastmarkeringen. Sommige administratieve posten hebben nog geen subcategorie in UI.
- Automatisch leren: minimaal drie consistente oude voorbeelden met gelijke genormaliseerde tegenpartij en teken; conflicten en generieke betaalintermediairs worden overgeslagen. Handmatig bevestigde regels hebben voorrang. Geen AI, geen statistische zekerheid; controleer suggesties. Historische regels worden bij laden opnieuw afgeleid, handmatige regels worden opgeslagen. Reden van automatische toewijzing is in huidige sessie zichtbaar; v0.3 RPC bewaart het veld reason nog niet. Oude code en bronrij blijven wel opgeslagen.
- Bij exact dezelfde transactie-ID wordt overgeslagen; dezelfde financiële velden met afwijkende omschrijving blokkeren de import voor controle. Geen automatische fuzzy samenvoeging. Ondersteunt één rekening. Als fictieve demo-transacties al zijn opgeslagen, gebruik een afzonderlijk schoon account voor echte gegevens; verwijder geen rijen via SQL. Een nieuw account heeft een eigen administratie en eigen budgetten.
- Historische gegevens eindigen in juli; augustus tot half november ontbreekt. Een onderbroken saldoketen is geen volledige administratie. Budgethistorie en automatische budgetvoorstellen volgen later; pas het fictieve budget aan en gebruik deze cijfers nog niet als definitief financieel overzicht.
- Geen echte gegevens in release. Geen nieuwe database-tabellen. Geen herstelimport of volledige terugdraaiing van opgeslagen transacties; controleer vóór bevestiging en vóór cloudsave.

## Lokaal
Node 22: `npm install`, `npm test`, `npm run build`, `npm run dev`. Gebruik `.env.example` voor `.env.local`; nooit geheimen committen.

## Update 0.4.1
Maak eerst een JSON-back-up, sluit andere sessies, vervang de broncode in GitHub en wacht op Vercel Ready. Geen SQL-migratie of nieuwe variabelen nodig. Importeer het volledige TAB-bestand opnieuw, controleer de preview, bevestig en sla op. Bestaande transacties blijven intact; unieke overlap op alle zeven financiële velden wordt overgeslagen, ambiguïteit blokkeert de import. Gegroepeerde beoordeling toont omschrijvingen en laat uitzonderingen uitsluiten. Onthoud een regel uitsluitend als die ook voor toekomstige transacties van dezelfde tegenpartij geldt. Via Instellingen kan een handmatige regel worden verwijderd; historische regels kunnen actief blijven. Pas actieve regels alleen toe op nog ongecategoriseerde transacties. De webbuild en live RLS-isolatie zijn niet in deze omgeving getest.

## Update 0.4.2 (vanaf 0.4.1)
Maak een back-up, sluit andere sessies, vervang de bestanden in GitHub en wacht op Ready. Geen SQL-migratie. Niet opnieuw importeren. Transacties > Gegroepeerd beoordelen: sorteer op aantal, bedrag of zekerheid. Open groepen voor individuele omschrijvingen. Selecteer hoge zekerheid of afzonderlijke voorstellen en bevestig alleen volledig gecontroleerde groepen. Voor uitzonderingen gebruik de individuele selectie binnen een groep (niet de knop voor volledige groepen). Bevestigde groepsregels kunnen meteen op overige open matches worden toegepast na bevestiging. Gebruik Instellingen om regels te wijzigen of verwijderen. Bestaande boekingen worden niet automatisch overschreven. Zekerheid is heuristisch, niet statistisch; historische voorbeelden kunnen onjuist zijn. Redenen worden nog niet permanent opgeslagen. De nieuwe heuristiek is getest met fictieve cases, niet met de live database. Volledige Next-build en RLS-isolatie moeten nog worden getest. Geen echte bankgegevens in deze release.
