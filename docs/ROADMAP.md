# Roadmap en acceptatiecriteria
Status: ontwerp v0.1. Geen tijdsinschattingen; releases op basis van werkende tests.

## R0 — Voorbereiding
Private GitHub repo, lokale ontwikkelomgeving, gescheiden test/prod, synthetische fixtures. Bevestig categorie-mapping en originele ABN-export. Kies baseline van begroting 2027 en definieer opening balances. Verifieer hostingvoorwaarden.

## R1 — Fundament
Next.js shell, Supabase migraties/auth/RLS, categoriebeheer, responsive navigatie. Acceptatie: ingelogde gebruiker ziet alleen eigen huishouden; anonieme en vreemde gebruikers geweigerd; mobiele navigatie werkt; categorie archiveren behoudt historie.

## R2 — Transacties
Importpreview, historische XLSX, CSV-adapter, categorisatie en review, export. Acceptatie: herimport telt niets dubbel; overlappende exports behouden echte identieke betalingen; saldo sluit aan bij complete fixture; refund behoudt teken; onzekere regel vraagt review; eenmalige correctie verandert geen regel. Historische migratie rapport met aantallen, totalen en onopgeloste codes per maand; geen hardcoded begrotingspost als realisatie importeren.

## R3 — Budgetten en dashboard
Jaarplan, maandafwijkingen, historische voorstellen, carry, drill-down, meldingen 75/100 en herhaling. Acceptatie: voorbeelden F04 slagen; reset/opbouw/correctie/beide getest; negatieve effectieve ruimte zichtbaar; late import herberekent; original budget blijft onveranderd; categorieoverschrijding wordt niet door andere categorie gemaskeerd.

## R4 — Planning, potten en projecten
Recurring review, cashflow/lasten, reisproject, doelen en prognoses. Acceptatie: jaarlijkse betaling een keer in kasstroom en correct verdeeld in lasten; reservering verandert banksaldo niet; betaling uit pot vermindert reservering zonder dubbeltelling; gematchte betaling verdwijnt uit toekomstige verwachting; projecttotalen sluiten aan op transacties; negatieve vrije ruimte zichtbaar.

## R5 — Meldingen, mail en gebruiksklaar
Alle F08 meldingen, meldingencentrum, wekelijkse mail, back-up/herstel, toegankelijkheid, beveiligingscontrole. Acceptatie: verouderde gegevens geven waarschuwing; geen valse ontbrekende-betaling melding; dubbele jobs sturen maximaal één samenvatting per ontvanger/week (provider-idempotentie waar beschikbaar); herstel reproduceert rapportages; mobiel/desktop getest.

## R6 — Optioneel
Automatische bankkoppeling, PWA, uitgebreidere voorspellingen, andere huishoudmodules. Bankkoppeling pas na verificatie provider, kosten en toestemming; CSV blijft fallback.

## Teststrategie
Unit tests domeinrekenen; integratietests import/RLS/database; end-to-end import-review-dashboard. Gebruik synthetische bedragen en randgevallen, geen echte bankdata in repo. Go-live pas na reconciliatie met echte afschriften lokaal/beveiligd en geslaagde hersteltest.
