# Technische architectuur
Status: voorstel v0.1; versies en gratis limieten controleren vóór implementatie.

## Stack
Next.js App Router + TypeScript, Tailwind en shadcn/ui, Recharts, Supabase PostgreSQL/Auth, GitHub private repo, Vercel. Responsive web eerst, PWA-installatie later zonder offline caching van financiële data. Monolithische modulaire app, geen microservices. EU-databaseregio indien beschikbaar. Cloudkosten aanvankelijk nul als haalbaar; bankprovider, mail, back-up en scheduler nog niet bevestigd.

## Modules
identity, ledger, imports, classification, budgets, planning, pots, projects, notifications, reporting. Pure domeinfuncties voor rekenregels; server-side transacties bij import/reserveringsmutaties; UI uitsluitend presentatie en invoer. SQL migraties versiebeheer; gegenereerde types. Geld als integer eurocenten (bigint in DB, veilige serialisatie), datum als date, timestamps UTC, presentatie Europe/Amsterdam. Geen floating-point geldberekeningen.

## Conceptueel model
Alle huishoudgebonden tabellen hebben household_id; FK-relaties bewaken tenantgrens. UUID primaire sleutels; created_at, updated_at waar relevant.

| Entiteit | Essentiële velden/relaties |
|---|---|
| households, memberships | huishouden, auth user, rol |
| accounts | huishouden, valuta EUR, gemaskeerde referentie |
| balance_snapshots | rekening, datum, saldo, bron, dekking |
| import_batches, import_rows | bron, hash, status, dekking, validatiefouten, originele data |
| transactions | rekening, datum, bedrag, bronreferentie, fingerprint, originele omschrijving, bronrij |
| categories | parent_id, naam, type, archived_at; maximaal twee niveaus in v1 |
| classifications, rules | transactie/categorie, reden, status, rule_id, versie, vast/variabel |
| budget_plans, budget_lines | jaar, versie, categorie, maand, bedrag, budgetgedrag |
| recurring_items, expected_occurrences | frequentie, datum, bedrag, matchingstatus, gekoppelde transactie |
| allocations | transactie, dekkingsperiode, maandbedragen; som gelijk aan oorspronkelijke uitgave |
| pots, pot_movements | doel, deadline, project, getekende reserveringsmutatie |
| projects, project_budget_lines, project_transactions | projectplan, kostenrubriek, transactieverbinding |
| alerts, notification_preferences, delivery_log | type, object, periode, status, ontvanger, verzendstatus |
| audit_events | actor, actie, object, minimale wijzigingsmetadata |

Budgetcarry, prognoses en dashboardwaarden afgeleid; alleen cache indien nodig. Geen los bewerkbaar saldo. Staging en bronbestanden toegang beperkt; bewaartermijn instelbaar; export omvat gegevens, regels en plannen.

## Beveiliging
RLS op alle tenanttabellen inclusief staging; policy via membership, standaard deny. Server-side autorisatie ook bij API/routes; service role uitsluitend server waar strikt noodzakelijk. Geen publieke signup na initiële inrichting. Eén gedeeld account toegestaan, afzonderlijke accounts later aanbevolen voor audit/MFA en intrekking toegang. Geen credentials in repo, logs, e-mails of client. HTTPS, veilige sessies, rate limits, validatie bestanden/omvang, CSV-formule-injectie bij export voorkomen. Geen financiële inhoud in analytics. Back-up versleuteld buiten repo; herstel op testomgeving met synthetische gegevens. Test toegang met tweede huishouden.

## Integraties
Importadapter levert canoniek transactieformaat; ABN-export parser pas na inspectie echte export (delimiter, encodering, velden, datum, saldo, bedrag). Bankkoppeling aparte adapter met consent lifecycle, beperkte rechten en idempotente synchronisatie. E-mail via transactionele provider en geplande servertaak; authenticatie scheduler, idempotency key huishouden/week/ontvanger, retries. Geen keuze voor provider voordat prijs, privacy, ABN-ondersteuning en beschikbaarheid zijn geverifieerd.

## Implementatiestatus v0.2
Tijdelijke opslag in `household_state` met eigenaar-RLS en optimistische revisiecontrole. Handmatig opslaan en vernieuwen; geen realtime of automatische merge. Het relationele doelmodel hierboven blijft een volgende migratiestap. Geen lokale fallback zonder configuratie. Integratie en RLS moeten nog in een echt Supabase-project worden getest.

## v0.3 implementatiestatus
Proefrelease: `002_relational.sql` introduceert owner-scoped tabellen en RPC's met vaste search_path, auth.uid en een revisieslot. Directe schrijftoegang is ingetrokken. De oude JSON blijft als migratiekopie. Categorieinstellingen blijven deels JSON; het volledig genormaliseerde doelmodel in dit document is nog niet gerealiseerd. Zie README voor beperkingen en acceptatietest.
