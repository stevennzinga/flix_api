# FLIX AFRICA — backend et interfaces web

Fondation Next.js App Router avec TypeScript strict, isolée dans le dépôt `flix_api`.

## Démarrage

```bash
pnpm install
pnpm dev
```

Contrôles :

```bash
pnpm typecheck
pnpm lint
pnpm build
```

## Module 1

Le dépôt contient une page statique d’état et les bases de layout/métadonnées. Il ne contient aucune route d’authentification, aucun client Supabase, aucun schéma ou migration de base de données, et ne traite aucune donnée personnelle. Le module est vérifié par typecheck, lint et build Next.js.

L’utilisateur a demandé une conception de schéma Supabase pour un module ultérieur. Les exigences permanentes et limites de ce module sont consignées dans [`plan.md`](./plan.md) et [`TODO.md`](./TODO.md). Aucune table ou migration n’a été créée ; l’inventaire existant et le design restent à valider avant implémentation.

Le client mobile Expo est développé séparément dans `Flix_africa`.
