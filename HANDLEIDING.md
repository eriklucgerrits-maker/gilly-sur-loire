# Ons Huis in Frankrijk: installatie in 6 stappen

## Wat zit erin
| Bestand | Waarvoor |
|---|---|
| `index.html` | De app |
| `supabase.sql` | Database, beveiliging, opslag voor foto's en de startplanning voor 2027 |
| `manifest.json` + `sw.js` | Hiermee kun je de app installeren op een computer of telefoon |
| `icons/` | App-icoon |
| `images/` | Seizoensfoto's (lente, zomer, herfst, winter) |

---

## Stap 1: Nieuw Supabase-project
1. Ga naar supabase.com, kies **New project** en geef het de naam `ons-huis`.
2. Kies als regio **Central EU (Frankfurt)** en bewaar het databasewachtwoord.
3. Wacht ongeveer 2 minuten tot het project klaar is.

## Stap 2: Database aanmaken
1. Open in Supabase links **SQL Editor** en kies **New query**.
2. Plak de hele inhoud van `supabase.sql` en klik op **Run**.
3. Je moet "Success" zien. Je kunt het bestand later veilig opnieuw draaien.

## Stap 3: Vijf accounts aanmaken
Ga naar **Authentication → Users → Add user → Create new user**. Zet **Auto Confirm User** aan.

| E-mail (precies zo) | Wachtwoord |
|---|---|
| `ht@example.com` | zelf kiezen, voor Helen & Toon |
| `rp@example.com` | zelf kiezen, voor Rita & Paul |
| `ca@example.com` | zelf kiezen, voor Carla & Aad |
| `admin@example.com` | zelf kiezen, alleen voor jou |
| `gast@example.com` | `Gast-2027!` (of pas het aan in index.html, zie stap 4) |

Zet daarna onder **Authentication → Sign In / Providers** de optie **Allow new users to sign up** **UIT**. Dan kan niemand anders een account maken.

> Tip: kies voor de families een makkelijk wachtwoord, bijvoorbeeld `Zonnebloem-HT`. Ze hoeven het meestal maar één keer in te typen, want de app onthoudt de inlog.

## Stap 4: Gegevens invullen in index.html
1. Ga in Supabase naar **Project Settings → API Keys** (of **Data API**).
2. Kopieer de **Project URL** en de **publishable key** (of de *anon public* key).
3. Vul ze in bovenaan `index.html`:
```js
SUPABASE_URL: 'https://xxxxx.supabase.co',
SUPABASE_KEY: 'sb_publishable_xxxxx',
```
4. Heb je een ander gastwachtwoord gekozen? Pas dan `password:` bij `GAST` aan.

## Stap 5: Nieuwe GitHub-repository en GitHub Pages
1. Ga in GitHub naar **New repository**, met als naam bijvoorbeeld `ons-huis`, en zet hem op **Public**.
2. Kies **Add file → Upload files** en sleep **alle bestanden en de mappen `icons` en `images`** erin. Klik daarna op **Commit**.
3. Ga naar **Settings → Pages → Source: Deploy from a branch**, kies **main** en **/(root)**, en klik op **Save**.
4. Na 1 tot 2 minuten staat de app op `https://JOUWNAAM.github.io/ons-huis/`.

## Stap 6: Supabase de websiteadres laten kennen
Ga naar **Authentication → URL Configuration** en zet bij **Site URL** het adres uit stap 5.

---

## De app op een computer zetten
- **Edge of Chrome:** open de app en klik rechtsboven in de adresbalk op het icoon **"App installeren"** (⊕). De app krijgt een eigen venster en een icoon op het bureaublad.
- **iPhone/iPad (Safari):** tik op **Delen** en kies **Zet op beginscherm**.
- **Android (Chrome):** tik op het menu ⋮ en kies **App installeren**.

## Eerste keer gebruiken (als Beheer)
1. Log in met **Beheer**.
2. Ga naar **Huis** en vul de wifi, de sleutels en de andere onderwerpen in met ✏️ **Aanpassen**.
3. Ga naar **Beheer → Planning per jaar**. 2027 staat er al in, met Helen & Toon in januari. Controleer het en pas het aan als dat nodig is. Je kunt per periode de familie wijzigen.
4. Wil je december 2026 er ook in? Kies jaar 2026 en klik op **Planning maken**.

## Hoe het werkt
- **Eigen periode:** een boeking wordt meteen **bevestigd**.
- **(Deels) in de periode van een ander:** de boeking wordt een **optie**. De andere familie ziet bovenaan de agenda **"Te beslissen"** met de knoppen **Goedkeuren** en **Afwijzen**. Ze krijgen ook een 🔔-melding. Na het aanvragen kun je met één tik een WhatsApp sturen.
- **Rotatie:** elke periode begint op de 1e zaterdag van de maand. De volgorde is HT → RP → CA. Elk jaar schuift januari één familie op. Het Beheer-scherm doet hiervoor een voorstel.
- **Klussen:** hebben een prioriteit, een soort, een familie en eventueel een naam. Je kunt foto's toevoegen (wat moet er gebeuren en het resultaat) en bonnetjes of offertes (foto of PDF). Foto's worden automatisch verkleind.
- **Gast:** logt in met één tik en ziet alleen de huisinformatie en de checklists.

> Let op: omdat de gast zonder wachtwoord inlogt, kan iedereen met de link de huisinformatie zien, dus ook de wifi-code. Wil je dat niet? Haal dan `password:` bij GAST weg. De gast moet dan wel een wachtwoord intypen.
