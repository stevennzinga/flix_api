# Plan d’implémentation — FLIX AFRICA Backend

## Contexte et dépendances

Le dépôt `flix_api` porte le backend et les interfaces web en Next.js/TypeScript. Le dépôt séparé `Flix_africa` porte l’application Expo/React Native. Les services de données visés sont Supabase PostgreSQL, Supabase Auth et Supabase Storage ; le streaming et l’encodage HLS relèveront d’un fournisseur spécialisé, qui reste à choisir.

## Module 1 — Fondation Next.js (livré)

Le module 1 établit uniquement la base Next.js App Router, TypeScript strict, page d’état et documentation. Il n’ajoute aucune route d’authentification, table, colonne, migration, politique RLS ni intégration Supabase. Aucune clé privée n’est ajoutée au dépôt.

La fondation est validée par `pnpm typecheck`, `pnpm lint` et `pnpm build`. La page `/` et la route `/_not-found` sont pré-rendues statiquement. Aucun déploiement externe n’a été effectué.

## Module 2 — Conception et migration initiale proposée

À la demande de l’utilisateur, un modèle conceptuel et un premier script SQL ont été préparés. Le script versionné est `supabase/migrations/20261204141636_initial_schema.sql`, et sa conception est décrite dans `DATABASE_SCHEMA.md`. Il vise les fonctionnalités génériques d’une plateforme de streaming ; il ne prétend ni copier le schéma interne ni les éléments propriétaires de Netflix.

Le modèle provisoire couvre l’identité Supabase Auth, les profils de visionnage, le catalogue films/séries, les saisons/épisodes, les genres, les références vidéo externes, la liste et la progression. Les valeurs commerciales et territoriales, l’abonnement/paiement, les recommandations et le fournisseur vidéo restent hors périmètre faute de règles confirmées.

Le fichier SQL est créé mais n’a pas été exécuté. L’inventaire local n’a trouvé ni migration antérieure ni configuration Supabase ; aucun projet distant n’a été inspecté. La migration doit être validée et testée sur une instance locale/staging et l’état distant doit être vérifié avant toute application, qui nécessitera une autorisation distincte.

### Limites et impacts

La conception et la migration concernent le dépôt `flix_api` et conditionneront les futurs contrats utilisés par l’application `Flix_africa`. Aucune migration n’a été appliquée à Supabase. Les médias vidéo ne sont pas stockés dans Supabase Storage ; seul un identifiant externe d’asset est prévu, dans l’attente du fournisseur spécialisé.

## Structure cible

- `app/` : App Router Next.js et interfaces web.
- `lib/` : intégrations serveur modulaires, notamment Supabase lorsqu’elles auront été spécifiées.
- `tests/` : tests unitaires et d’intégration adaptés aux contrats validés.
- `supabase/migrations/` : uniquement des migrations versionnées après conception et validation.
- `.env.example` : seulement les noms de variables nécessaires, sans valeur réelle.
- `README.md` : démarrage, contrôles et périmètre.

## Exigences permanentes

Les opérations sensibles restent côté serveur ; aucun secret ou clé privée n’est commité ou exposé au client. Toute évolution de schéma passe par des migrations Supabase après vérification de l’existant et validation de la conception. Le starter mobile Express/tRPC + Drizzle/MySQL n’est pas réutilisé.
