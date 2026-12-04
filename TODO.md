# FLIX AFRICA — Suivi Backend

## Module 1 — Fondation Next.js

- [x] Utiliser Next.js + TypeScript dans le dépôt séparé `flix_api`.
- [x] Mettre en place un scaffold strictement typé, exécutable et documenté, sans endpoint d’authentification, client Supabase, table, colonne, migration ou politique RLS.
- [x] Exécuter les contrôles TypeScript, lint et build.

### Résultats observés

- `pnpm typecheck` : réussi.
- `pnpm lint` : réussi.
- `pnpm build` : réussi ; `/` et `/_not-found` pré-rendus statiquement.
- Aucun déploiement, appel réseau applicatif ou changement Supabase effectué.

## Module 2 — Conception et migration initiale proposée

- [x] Inspecter le dépôt local en lecture seule ; aucune migration antérieure ou configuration Supabase locale n’a été trouvée.
- [x] Rédiger `DATABASE_SCHEMA.md` et le modèle physique provisoire.
- [x] Créer `supabase/migrations/20261204141636_initial_schema.sql` à la demande de l’utilisateur, sans l’exécuter.
- [x] Limiter le modèle aux comptes/profils, catalogue, genres, saisons/épisodes, références vidéo, liste et progression ; exclure facturation, territoires et fournisseur vidéo spécifique.
- [x] Analyser la syntaxe PostgreSQL : 79 instructions reconnues ; RLS activé sur les 10 tables publiques ; aucun `DROP` ni whitespace final.
- [ ] Exécuter et tester la migration sur une instance Supabase locale/staging propre ; CLI, Docker et psql ne sont pas disponibles dans l’environnement inspecté.
- [ ] Tester les politiques RLS avec des cas autorisés et interdits, puis vérifier les choix provisoires et l’état du projet distant avant tout déploiement séparément autorisé.

## Exigences permanentes pour les modules ultérieurs

- [ ] Utiliser Supabase PostgreSQL, Supabase Auth et Supabase Storage après vérification de l’existant.
- [ ] Employer des migrations Supabase pour toute évolution de la base.
- [ ] Garder les opérations sensibles côté serveur et ne jamais exposer les secrets ou clés privées.
- [ ] Ne pas inventer de tables, colonnes ou API sans conception explicitement validée.
- [ ] Maintenir une architecture modulaire, TypeScript et une validation stricte.
- [ ] Tester chaque fonctionnalité après implémentation et ne pas la déclarer terminée sans preuve de test.
