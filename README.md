# Karhabti

**Karhabti** (« ma voiture » en tunisien) est une application mobile de suivi
d'entretien automobile, pensée pour les conducteurs en Tunisie. Elle estime le
kilométrage actuel du véhicule, calcule les prochaines échéances d'entretien
(vidange, filtres, freins, distribution…) et envoie un rappel avant chaque
échéance.

## Téléchargement

**[Télécharger Karhabti v1.0 pour Android](https://github.com/mohamedayoubayadi-ui/karhabti/releases/tag/v1.0)**
(fichier `app-release.apk`, 52 Mo). Ouvrez l'APK sur le téléphone et autorisez
l'installation depuis cette source.

## Fonctionnalités

- **Compte utilisateur** : inscription et connexion par e-mail et mot de passe,
  déconnexion.
- **Véhicules** : ajout de plusieurs véhicules (marque, modèle, année,
  motorisation, kilométrage). Chaque utilisateur ne voit que ses propres véhicules.
- **Kilométrage estimé** : à partir du dernier relevé et du rythme habituel
  (km/jour), recalculé et lissé à chaque nouveau relevé.
- **Plan d'entretien** : pour chaque opération du catalogue, l'échéance est
  calculée en km **et** en mois ; le premier seuil atteint l'emporte. Statuts :
  *OK*, *Bientôt* (moins de 10 % de l'intervalle restant), *En retard*,
  *Inconnu* (aucun entretien enregistré). Le plan est trié par urgence.
- **Ajustements par modèle** : un modèle peut avoir ses propres intervalles
  pour une opération (table `model_adjustments`).
- **Journal** : historique des entretiens effectués (date, km, notes).
- **Rappels** : notification locale programmée 7 jours avant l'échéance, à 9 h.

## Architecture

```
┌──────────────────────────┐        HTTPS (REST + JWT)        ┌───────────────────────────┐
│  Application Flutter     │  ─────────────────────────────►  │  Supabase                 │
│  (Android)               │                                  │  • Auth   (/auth/v1)      │
│  • screens/  (UI)        │  ◄─────────────────────────────  │  • PostgREST (/rest/v1)   │
│  • services/ (métier)    │                                  │  • PostgreSQL + RLS       │
│  • models/               │                                  └───────────────────────────┘
│  • notifications locales │
└──────────────────────────┘
```

- **Frontend : Flutter** (Dart), paquet `supabase_flutter` pour l'authentification
  et l'accès aux données, `flutter_local_notifications` + `timezone` pour les rappels.
  - `lib/core/` : configuration (`config.dart`), thème, formatage.
  - `lib/models/` : `Vehicle`, `Operation`, `MaintenanceRecord`, `Echeance`.
  - `lib/services/` :
    - `rules_engine.dart` : moteur de règles en Dart pur (calcul des échéances,
      estimation du km, rappels), testable sans émulateur ;
    - `vehicle_repository.dart` : accès aux tables Supabase ;
    - `maintenance_service.dart` : orchestre base, moteur de règles et notifications ;
    - `notification_service.dart` : programmation des rappels.
  - `lib/screens/` et `lib/widgets/` : interface (connexion, véhicules, accueil,
    plan, journal…).
- **Backend : Supabase** (PostgreSQL managé). Pas de serveur applicatif :
  l'application parle directement aux API Auth et REST de Supabase. La sécurité
  repose sur la **Row Level Security** (RLS) : chaque requête porte le JWT de
  l'utilisateur, et les politiques limitent l'accès à ses propres lignes.
  - `vehicles` : véhicules (le `user_id` est rempli par la base via `auth.uid()`).
  - `maintenance_records` : entretiens réalisés.
  - `operations` : catalogue partagé, en lecture seule.
  - `model_adjustments` : intervalles spécifiques à un modèle, en lecture seule.

## Prérequis

- Flutter SDK (Dart ≥ 3.3) : `flutter doctor` doit être au vert pour Android.
- Android SDK et un appareil ou un émulateur Android.
- Un compte [Supabase](https://supabase.com) (l'offre gratuite suffit).

## Mise en place du backend Supabase

1. **Créer un projet** sur le tableau de bord Supabase.
2. **Créer le schéma** : ouvrir *SQL Editor*, coller le contenu de
   [`supabase/schema.sql`](supabase/schema.sql) et l'exécuter. Le script crée
   les tables, active la RLS, crée les politiques d'accès et insère le
   catalogue initial des opérations.
3. **Désactiver la confirmation par e-mail** (pour pouvoir se connecter dès
   l'inscription) : *Authentication → Sign In / Providers → Email*, décocher
   **Confirm email**, puis enregistrer.
4. **Récupérer l'URL et la clé** : *Project Settings → API* (ou *Data API*) :
   - **Project URL** → `SUPABASE_URL` (ex. `https://xxxx.supabase.co`) ;
   - clé **anon / public** → `SUPABASE_ANON_KEY`.

   ⚠️ N'utilisez jamais la clé `service_role` dans l'application. La clé `anon`
   peut être embarquée dans l'APK, car la RLS protège les données ; elle ne doit
   pas pour autant être versionnée dans le dépôt.

## Installation et exécution du frontend

```bash
git clone https://github.com/mohamedayoubayadi-ui/karhabti.git
cd karhabti
flutter pub get
```

Les clés Supabase ne sont **pas** dans le code : elles sont injectées à la
compilation avec `--dart-define` et lues dans `lib/core/config.dart` via
`String.fromEnvironment`.

### Lancement en développement

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=votre_cle_anon
```

Sous PowerShell, remplacer les `\` de fin de ligne par des accents graves (`` ` ``)
ou tout écrire sur une seule ligne.

### APK de release

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=votre_cle_anon
```

L'APK est produit dans `build/app/outputs/flutter-apk/app-release.apk`.

Astuce : pour ne pas retaper les clés, placez-les dans un fichier `.env`
(ignoré par git) au format JSON et utilisez
`--dart-define-from-file=.env`.

## Tests et analyse

```bash
flutter analyze   # analyse statique (règles flutter_lints)
flutter test      # tests unitaires
```

Les tests (`test/rules_engine_test.dart`) couvrent le moteur de règles :
estimation du km, statuts OK / Bientôt / En retard / Inconnu, priorité du temps
sur le km, fins de mois, tri du plan, lissage du rythme et programmation des
rappels.

## Endpoints principaux

Toutes les requêtes partent de `SUPABASE_URL` et portent l'en-tête
`apikey: <SUPABASE_ANON_KEY>`. Une fois connecté, elles portent aussi
`Authorization: Bearer <access_token>`, ce qui active la RLS pour l'utilisateur.

### Authentification — `/auth/v1`

| Méthode | Endpoint | Rôle |
|---|---|---|
| `POST` | `/auth/v1/signup` | Inscription (e-mail + mot de passe) |
| `POST` | `/auth/v1/token?grant_type=password` | Connexion, renvoie `access_token` et `refresh_token` |
| `POST` | `/auth/v1/token?grant_type=refresh_token` | Renouvellement de la session |
| `GET`  | `/auth/v1/user` | Utilisateur courant |
| `POST` | `/auth/v1/logout` | Déconnexion |

### Données — `/rest/v1` (PostgREST)

| Méthode | Endpoint | Rôle |
|---|---|---|
| `GET`   | `/rest/v1/vehicles?select=*&order=created_at` | Lister mes véhicules |
| `GET`   | `/rest/v1/vehicles?id=eq.<id>` | Détail d'un véhicule |
| `POST`  | `/rest/v1/vehicles` | Ajouter un véhicule |
| `PATCH` | `/rest/v1/vehicles?id=eq.<id>` | Mettre à jour le kilométrage (`last_km`, `last_km_date`, `km_per_day`) |
| `GET`   | `/rest/v1/operations?select=*&order=name` | Catalogue des opérations |
| `GET`   | `/rest/v1/model_adjustments?brand=ilike.<marque>&model=ilike.<modèle>` | Ajustements du modèle |
| `GET`   | `/rest/v1/maintenance_records?vehicle_id=eq.<id>&order=done_on` | Journal d'un véhicule |
| `POST`  | `/rest/v1/maintenance_records` | Enregistrer un entretien |

Exemple :

```bash
curl "$SUPABASE_URL/rest/v1/vehicles?select=*" \
  -H "apikey: $SUPABASE_ANON_KEY" \
  -H "Authorization: Bearer $ACCESS_TOKEN"
```

## Sécurité

- Aucune clé n'est versionnée : `.gitignore` exclut `.env`, `key.properties`,
  `*.jks` et `*.keystore`.
- Les données sont isolées par utilisateur grâce à la RLS PostgreSQL.
- `android:allowBackup="false"` : la session n'est pas copiée dans les
  sauvegardes Android.
