# v0.4.4 – Schone financiële start

## Installatie
1. Sla wijzigingen op in v0.4.3, exporteer JSON-back-up en sluit andere apparaten. Bewaar de export privé (niet in GitHub).
2. Voer uitsluitend `supabase/003_transaction_types.sql` uit in Supabase SQL Editor. De migratie is transactioneel. De waarschuwing voor DELETE is verwacht: alleen de nieuwe, expliciete resetfunctie wist actieve gegevens voor auth.uid(). RLS wordt expliciet ingeschakeld op beide nieuwe tabellen. Voer 001/002 niet opnieuw uit.
3. Vervang de applicatiebestanden in dezelfde GitHub-repository. Vercel-variabelen en account blijven ongewijzigd. Controleer Ready, log in, controleer oude transacties en categorieën. Voer geen reset uit als migratie/deployment mislukt.
4. Test eerst RLS met een tweede testaccount: geen gegevens van het eerste account zichtbaar, ook niet via de API. Verwijder testaccount na afloop. Controleer via onderstaande SQL de RLS-status. Dit is geen vervanging voor de isolatietest.
5. Instellingen > Administratie opnieuw beginnen: download actuele back-up, kies of budgetbedragen worden gewist (aanbevolen voor testbudget), typ RESET, klik reset en bevestig. Reset is direct server-side; hoeft niet apart opgeslagen. Controleer 0 transacties en 0 regels. Categorieën, budgettypen, account en tegenrekeningen blijven. Historie en volledige momentopname staan in een eigenaar-afgeschermde `finance_reset_backup`. Herstel vereist beheerder/SQL, geen automatische herstelknop. De oude v0.2 migratiekopie blijft eveneens bestaan. Wis geen tabellen handmatig.
6. Registreer eigen IBANs in Instellingen (privé en sparen), sla op. De herkende tegenrekening wordt als naam weergegeven; spaargeld krijgt een voorstel, privédoel blijft te beoordelen. Alleen IBANs die in de omschrijving staan worden herkend. Geen privéafschriften importeren.
7. Importeer uitsluitend het originele volledige ABN AMRO TAB-afschrift. Verwacht 1194 transacties, 0 automatisch geboekt bij lege regels. Bevestig en sla op. Controleer na vernieuwen totaal, saldoketen, tweede import 0 nieuw. Gebruik geen Excel-import meer (uit UI verwijderd).
8. Verwerk eerst spaarrekening, privé, overige bijschrijvingen en overige afschrijvingen. Groepen zijn filtergebonden. Controleer uitzonderingen. Gewone externe uitgaven leren; overige typen worden bewust niet automatisch op tegenpartij aangeleerd. Meerdere groepen tegelijk goedkeuren is tijdelijk vervangen door één groep per bevestiging om typen expliciet te kiezen.

## Financiële regels
- Alle mutaties tellen mee voor kasstroom/saldo. Alleen uitgave, voorgeschoten uitgave en terugbetaling tellen mee voor netto kosten. Terugbetalingen verlagen kosten in de boekmaand van ontvangst, ook indien gekoppeld aan een eerdere maand; periodetoerekening volgt later.
- Reguliere inleg, extra inleg, overige inkomsten, spaaropnames en stortingen afzonderlijk; spaargeld geen inkomen.
- Terugbetalingslink optioneel, één eerdere uitgave, maximaal het oorspronkelijke bedrag, dezelfde categorie en vaste-laststatus. Eerst link losmaken voordat gekoppelde uitgave wordt aangepast. Een uitgave vergoed vanuit spaargeld blijft volledig als kosten staan.
- Oude transacties zonder type worden als open behandeld. De reset is aanbevolen om oude categorieën en regels niet door elkaar te gebruiken. Nog open transacties ontbreken in netto kosten: dashboard is voorlopig.
- Geen AI. Budgetten en prognoses blijven prototype; geen automatische spaarrekeningsaldi.

## SQL-controle (alle rijen true)
```sql
select tablename, rowsecurity from pg_tables where schemaname='public' and (tablename like 'finance_%' or tablename='household_state') order by tablename;
```

## Teststatus
27 Node-tests geslaagd; JSX syntactisch gecontroleerd. Volledig jaarafschrift in rekenkern: 1194 regels, sluitende saldoketen, 0 nieuwe regels bij herimport. Geen bankgegevens in broncode. SQL en volledige Next.js-build niet live getest; gebruik eerst testaccount met fictieve gegevens. Controleer reset, revisieconflict en RLS-isolatie voordat je echte administratie reset. Herstel via databasebeheerder is niet getest.
