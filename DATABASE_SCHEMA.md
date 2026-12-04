# Conception du schéma de données — FLIX AFRICA

**Version de conception :** 0.2 — 4 décembre 2026

**Statut :** proposition conceptuelle et physique provisoire ; script SQL créé, non exécuté

Ce document décrit le modèle proposé pour FLIX AFRICA. Les noms d’entités et relations ne décrivent pas un schéma déjà déployé. Le script initial est [`supabase/migrations/20261204141636_initial_schema.sql`](./supabase/migrations/20261204141636_initial_schema.sql). Il n’a pas été exécuté ; aucune base distante n’a été modifiée.

## État observé et exigences établies

Le dépôt `flix_api` porte le backend Next.js/TypeScript ; l’application Expo/React Native est maintenue dans `Flix_africa`. Le projet vise Supabase PostgreSQL, Supabase Auth et Supabase Storage. Le streaming et l’encodage HLS doivent relever d’un fournisseur spécialisé, qui n’est pas encore choisi. Les fichiers vidéo eux-mêmes ne sont pas destinés à Supabase Storage.

L’inventaire local n’a relevé aucune migration antérieure ni configuration Supabase, et aucun accès à un projet distant n’a été vérifié. Le dépôt ne contient pas de schéma déployé que cette proposition puisse prétendre décrire. Le script de migration initiale mentionné plus haut est un brouillon versionné, pas une preuve de l’état d’une base.

Les domaines ci-dessous sont des candidats déduits du besoin d’une plateforme de films et séries : identité liée à Auth, profils de visionnage, catalogue, saisons et épisodes, genres, références d’assets vidéo, liste à regarder et progression. Le périmètre de chacun doit encore être confirmé.

## Modèle conceptuel candidat

### Identité et profils

- **`auth.users` — source d’identité.** Supabase Auth reste la source de vérité pour l’identifiant de connexion. Il n’est pas proposé de recopier les mots de passe ni de maintenir une seconde table d’identifiants.
- **`account_profiles` — extension de compte proposée.** Une relation un-à-un avec l’utilisateur Auth pourrait contenir les seules données applicatives de compte retenues. La clé candidate serait le même UUID que `auth.users.id`, avec une suppression en cascade à évaluer selon la politique de suppression et de conservation du produit. Supabase recommande de créer une table applicative séparée pour les données de profil accessibles par l’API, de référencer la clé primaire Auth et de protéger la table par RLS. [1]
- **`viewing_profiles` — profils de visionnage proposés.** Une relation un-à-plusieurs entre un compte et ses profils de visionnage permettrait de séparer les préférences et l’activité de chaque spectateur. L’existence de plusieurs profils par compte, leur nombre maximal, leur visibilité et les contrôles parentaux ne sont pas décidés.

La création automatique d’un profil lors de l’inscription n’est pas spécifiée. Un déclencheur de base et une création côté serveur sont deux options à comparer. La documentation Supabase signale qu’un déclencheur de création de profil mal géré peut faire échouer l’inscription ; tout mécanisme de ce type devra donc être testé avant adoption. [1]

### Catalogue et éléments visionnables

- **`catalog_titles` — œuvres éditoriales proposées.** Une entité représenterait un film ou une série, avec les métadonnées nécessaires à la découverte. Les champs exacts, langues, titres traduits, classification d’âge, état de publication et durées ne sont pas confirmés.
- **`seasons` et `episodes` — structure des séries proposée.** Une série pourrait avoir plusieurs saisons et chaque saison plusieurs épisodes. L’ordre éditorial devra être défini explicitement ; les règles de numérotation, les contenus spéciaux et les épisodes sans saison sont à clarifier.
- **`genres` et une association titre–genre — catégorisation candidate.** Cette relation plusieurs-à-plusieurs évite de figer le catalogue à un genre unique si cette capacité est retenue.
- **`playable_units` — unité visionnable proposée.** Une entité commune pour un film ou un épisode fournirait un identifiant stable auquel rattacher progression et ressources vidéo. C’est une option de conception à confirmer, notamment pour décider si les épisodes doivent être des unités visionnables distinctes et comment garantir les liens avec le catalogue.
- **`video_assets` — références externes candidates.** Une unité visionnable pourrait référencer un ou plusieurs assets gérés chez le futur fournisseur vidéo. Seuls des identifiants et métadonnées techniques nécessaires à l’intégration seraient conservés. Le fournisseur, ses identifiants, les variantes linguistiques et les règles d’émission d’URL ou de jetons de lecture restent inconnus. Les fichiers vidéo et les secrets du fournisseur ne seraient pas placés dans Supabase Storage ni exposés au client.

### Liste et progression

- **`watchlist_entries` — entrées de liste proposées.** Chaque entrée relierait un profil de visionnage à un titre de catalogue. Une unicité par paire profil–titre empêcherait les doublons si cette règle convient au produit. Il reste à décider si la liste est par profil ou par compte et si elle peut inclure des séries, des films ou les deux.
- **`playback_progress` — progression proposée.** Chaque ligne relierait un profil à une unité visionnable et conserverait au minimum une position et une date de mise à jour, si ces données sont nécessaires. Une unicité profil–unité permettrait de maintenir la progression courante. L’historique complet des lectures, la reprise multi-appareil, les règles de mise à jour et la suppression des données d’activité ne sont pas définis ; il ne faut pas confondre progression courante et historique d’événements.

## Modèle physique provisoire de la migration initiale

À la demande de créer une migration complète de plateforme de streaming, le script propose les tables `account_profiles`, `viewing_profiles`, `catalog_titles`, `genres`, `title_genres`, `seasons`, `episodes`, `video_assets`, `watchlist_entries` et `playback_progress`. Il inclut des contraintes, index, champs `created_at`/`updated_at`, références vers `auth.users` et des politiques RLS.

Pour rendre le script exécutable, cette version fixe des valeurs provisoires : titre de catalogue `movie` ou `series`, statuts `draft`/`published`/`archived`, un chemin Storage texte pour les images, et des assets rattachés à un film ou un épisode. La liste est rattachée à un profil de visionnage ; la progression stocke une seule position courante par profil et cible. Ces choix ne sont pas des caractéristiques de Netflix et peuvent être révisés avant application.

La migration ne modélise ni abonnements, paiements, droits territoriaux, recommandations ni fournisseur vidéo particulier. Elle ne crée aucun bucket Storage et ne donne pas au client l’accès direct aux identifiants fournisseur. Ces domaines demandent des décisions et contrats distincts.

## Contraintes, suppressions et index à étudier

Les clés étrangères devraient exprimer les relations retenues plutôt que reposer uniquement sur des identifiants stockés sans intégrité référentielle. Les cardinalités un-à-un et les unicités métier, notamment pour un profil de compte, une entrée de liste ou une progression, devront être traduites en contraintes uniquement après validation des règles produit.

Les types de média, statuts et autres valeurs fermées devraient être limités à un vocabulaire contrôlé si le produit les confirme. Toute règle sur la présence obligatoire d’un asset, l’ordre des épisodes ou les relations exclusives entre une unité visionnable et un contenu parent doit être définie avant d’ajouter une contrainte correspondante.

La suppression d’un utilisateur Auth, d’un profil de visionnage ou d’un titre peut entraîner la suppression de données dépendantes, mais les cascades ne doivent pas être appliquées indistinctement. La conservation légale ou opérationnelle, les demandes de suppression et les éventuels actifs appartenant à Supabase Storage nécessitent une décision produit. La clé primaire d’un utilisateur Auth est une référence stable ; d’autres objets internes à Auth ne doivent pas être utilisés comme dépendances applicatives non validées. [1]

Les index candidats devraient suivre les requêtes réelles : clés étrangères parcourues, filtres fréquents de catalogue, ordre d’affichage et recherches de progression ou de liste par profil. Aucun index de recherche plein texte, de recommandation ou de disponibilité territoriale n’est prescrit à ce stade. Les index accélèrent certaines lectures, mais entraînent aussi un coût d’écriture et de stockage ; ils devront être confirmés à partir des requêtes et mesures réelles. [3]

## Principes de sécurité et RLS

1. Toute table d’un schéma exposé à l’API devra avoir une politique d’accès définie avant exposition. Les privilèges SQL et les politiques RLS sont deux contrôles distincts : accorder une opération sans la limiter par une politique appropriée peut laisser une voie d’accès involontaire. Les grants devront être minimaux pour chaque rôle. [2]
2. Les lignes de compte, de profil de visionnage, de liste et de progression devront être limitées au propriétaire authentifié, directement ou au travers de la relation vers son compte. Les règles exactes dépendront des cardinalités retenues et devront couvrir aussi bien les lectures que les écritures.
3. Le catalogue pourra éventuellement être lisible par les visiteurs non connectés, mais seulement pour les contenus que le produit décide de publier. Les écritures de catalogue et de références d’assets devront rester réservées à une voie de confiance côté serveur ; aucune politique publique d’écriture n’est proposée.
4. Les références d’assets vidéo ne sont pas des autorisations de lecture. Les clés privées, jetons fournisseur et décisions sensibles d’accès ne devront pas être envoyés au client. Les règles de lecture protégée dépendront du fournisseur vidéo et du modèle d’accès commercial, encore inconnus.
5. Les métadonnées utilisateur modifiables par l’utilisateur ne devront pas servir de preuve d’un rôle privilégié ou d’un droit d’accès. Supabase précise que `user_metadata` est modifiable par l’utilisateur ; toute donnée d’autorisation doit venir d’une source de confiance. [1]
6. Les vues, fonctions privilégiées et traitements serveur devront être vérifiés séparément : ils peuvent modifier la frontière de sécurité attendue autour des politiques RLS. La clé `service_role`, qui contourne RLS, doit rester côté serveur. [2]
7. Avant toute mise en production, les politiques devront être testées avec des cas autorisés et interdits pour les rôles concernés. La documentation Supabase recommande de tester les politiques de chaque table. [2]

## Supabase Storage et fournisseur vidéo

Supabase Storage pourra être envisagé pour les images, documents et autres fichiers autorisés, après décision sur les catégories de fichiers, les buckets, la visibilité et les règles d’accès. Aucun bucket ni chemin de stockage n’est défini ici. Les images de profil et les affiches de catalogue peuvent avoir des exigences différentes de visibilité et de conservation ; elles doivent être clarifiées avant configuration.

Les vidéos, transcodages et segments HLS resteront chez un fournisseur spécialisé. Le schéma Supabase ne conserverait que les références nécessaires à l’intégration. Le contrat fournisseur, l’authentification des lectures, les URLs signées, les webhooks, la gestion des sous-titres et les garanties territoriales ne peuvent pas être conçus sans le choix du fournisseur et des règles produit.

## Décisions à obtenir avant une conception physique

1. Un compte peut-il posséder plusieurs profils de visionnage ? Quel est le nombre maximal et quelles fonctions de contrôle parental ou de verrouillage sont requises ?
2. Quelles données personnelles de compte et de profil sont réellement nécessaires ? Quelles sont les règles de suppression, d’export et de conservation ?
3. Le catalogue doit-il gérer plusieurs langues pour les métadonnées, l’audio et les sous-titres ? Quels formats et états de publication sont attendus ?
4. La liste à regarder et la progression sont-elles rattachées au profil ou au compte ? Faut-il une progression multi-appareil, un historique, ou seulement le dernier point de reprise ?
5. Comment les films, séries, saisons, épisodes et contenus spéciaux doivent-ils être ordonnés et représentés ?
6. Quel fournisseur vidéo sera retenu et quel identifiant représente un asset, une variante linguistique ou une session de lecture ?
7. Les catalogues varient-ils par pays ou territoire ? Existe-t-il des abonnements, paiements, fenêtres de disponibilité ou droits d’accès ? Ces éléments ne sont pas modélisés ici, car aucune règle commerciale ou territoriale n’a été confirmée.
8. Qui pourra créer, publier, corriger et retirer des contenus ? Quel parcours d’administration et quel audit des changements sont nécessaires ?
9. Quelles images et quels documents iront dans Supabase Storage, et lesquels doivent être publics ou privés ?

## Étapes suivantes, sous réserve d’approbation

Le script initial est maintenant rédigé, mais n’a pas été appliqué. Avant tout déploiement, il reste à valider les choix provisoires, à vérifier l’état réel du projet Supabase et à tester localement la migration ainsi que les politiques RLS. La migration est versionnée dans le dépôt ; Supabase recommande de suivre les évolutions du schéma par des migrations enregistrées dans le contrôle de version. [4]

## Références

[1]: https://supabase.com/docs/guides/auth/managing-user-data "User Management"
[2]: https://supabase.com/docs/guides/database/postgres/row-level-security "Row Level Security"
[3]: https://supabase.com/docs/guides/database/postgres/indexes "Managing Indexes in Postgres"
[4]: https://supabase.com/docs/guides/local-development/database-migrations "Local database migrations"
