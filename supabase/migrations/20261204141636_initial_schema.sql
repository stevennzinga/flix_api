-- FLIX AFRICA — migration initiale de schéma (proposition physique v1)
--
-- Cette migration est un modèle applicatif pour un service de streaming.
-- Elle ne reproduit pas le schéma propriétaire de Netflix.
-- Elle n'a pas été appliquée à une base Supabase distante.
-- À valider et tester d'abord sur un projet Supabase local/staging propre.
--
-- Choix de cette première version :
--   * Auth Supabase reste la source d'identité ; aucune donnée de mot de passe ici.
--   * Les profils, catalogue, saisons/épisodes, genres, liste et progression sont inclus.
--   * Les assets vidéo ne contiennent que des références fournisseur, jamais les médias,
--     clés privées, jetons ou URL de lecture.
--   * Le catalogue est lisible par anon/authenticated seulement quand publié.
--   * Les écritures éditoriales et les références vidéo ne sont pas accordées aux clients.
--   * Abonnements, paiements, territoires, recommandations et règles de disponibilité
--     ne sont pas modélisés, faute de règles produit confirmées.

-- -----------------------------------------------------------------------------
-- Profils de compte et profils de visionnage
-- -----------------------------------------------------------------------------

create table public.account_profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now(),
  constraint account_profiles_display_name_length
    check (display_name is null or char_length(display_name) <= 100)
);

comment on table public.account_profiles is
  'Données applicatives minimales liées à un utilisateur Supabase Auth.';

create table public.viewing_profiles (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references public.account_profiles (id) on delete cascade,
  display_name text not null,
  avatar_storage_path text,
  is_kids_profile boolean not null default false,
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now(),
  constraint viewing_profiles_display_name_length
    check (char_length(display_name) between 1 and 100),
  constraint viewing_profiles_avatar_path_length
    check (avatar_storage_path is null or char_length(avatar_storage_path) <= 1024),
  constraint viewing_profiles_id_account_unique unique (id, account_id)
);

create index viewing_profiles_account_id_idx
  on public.viewing_profiles (account_id);

comment on table public.viewing_profiles is
  'Profil de visionnage appartenant à un compte ; le nombre maximal reste une règle produit à définir.';
comment on column public.viewing_profiles.avatar_storage_path is
  'Chemin d’objet Storage éventuel, pas une URL signée ni un secret.';

-- -----------------------------------------------------------------------------
-- Catalogue éditorial
-- -----------------------------------------------------------------------------

create table public.catalog_titles (
  id uuid primary key default gen_random_uuid(),
  content_type text not null,
  slug text not null,
  title text not null,
  original_title text,
  synopsis text,
  release_year smallint,
  maturity_rating text,
  poster_storage_path text,
  backdrop_storage_path text,
  runtime_seconds integer,
  publication_status text not null default 'draft',
  published_at timestamptz,
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now(),
  constraint catalog_titles_content_type_check
    check (content_type in ('movie', 'series')),
  constraint catalog_titles_slug_nonempty_check
    check (char_length(btrim(slug)) between 1 and 200),
  constraint catalog_titles_title_nonempty_check
    check (char_length(btrim(title)) between 1 and 300),
  constraint catalog_titles_publication_status_check
    check (publication_status in ('draft', 'published', 'archived')),
  constraint catalog_titles_runtime_check
    check (
      (content_type = 'movie' and (runtime_seconds is null or runtime_seconds > 0))
      or (content_type = 'series' and runtime_seconds is null)
    ),
  constraint catalog_titles_asset_paths_check
    check (
      (poster_storage_path is null or char_length(poster_storage_path) <= 1024)
      and (backdrop_storage_path is null or char_length(backdrop_storage_path) <= 1024)
    ),
  constraint catalog_titles_maturity_rating_length
    check (maturity_rating is null or char_length(maturity_rating) <= 32),
  constraint catalog_titles_published_at_check
    check (publication_status <> 'published' or published_at is not null),
  constraint catalog_titles_slug_unique unique (slug),
  -- Clé composite candidate pour les références qui doivent cibler une série.
  constraint catalog_titles_id_content_type_unique unique (id, content_type)
);

create index catalog_titles_publication_idx
  on public.catalog_titles (publication_status, content_type, published_at desc);

create table public.genres (
  id uuid primary key default gen_random_uuid(),
  slug text not null,
  name text not null,
  created_at timestamptz not null default pg_catalog.now(),
  constraint genres_slug_nonempty_check check (char_length(btrim(slug)) between 1 and 100),
  constraint genres_name_nonempty_check check (char_length(btrim(name)) between 1 and 100),
  constraint genres_slug_unique unique (slug)
);

create table public.title_genres (
  title_id uuid not null references public.catalog_titles (id) on delete cascade,
  genre_id uuid not null references public.genres (id) on delete restrict,
  created_at timestamptz not null default pg_catalog.now(),
  primary key (title_id, genre_id)
);

create index title_genres_genre_id_idx on public.title_genres (genre_id, title_id);

create table public.seasons (
  id uuid primary key default gen_random_uuid(),
  series_id uuid not null,
  parent_content_type text not null default 'series',
  season_number integer not null,
  title text,
  synopsis text,
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now(),
  constraint seasons_parent_type_check check (parent_content_type = 'series'),
  constraint seasons_series_type_fk
    foreign key (series_id, parent_content_type)
    references public.catalog_titles (id, content_type)
    on delete cascade,
  constraint seasons_number_positive_check check (season_number > 0),
  constraint seasons_series_number_unique unique (series_id, season_number),
  constraint seasons_id_series_unique unique (id, series_id)
);

create index seasons_series_order_idx on public.seasons (series_id, season_number);

create table public.episodes (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null,
  series_id uuid not null,
  episode_number integer not null,
  title text not null,
  synopsis text,
  runtime_seconds integer,
  publication_status text not null default 'draft',
  published_at timestamptz,
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now(),
  constraint episodes_season_series_fk
    foreign key (season_id, series_id)
    references public.seasons (id, series_id)
    on delete cascade,
  constraint episodes_number_positive_check check (episode_number > 0),
  constraint episodes_title_nonempty_check check (char_length(btrim(title)) between 1 and 300),
  constraint episodes_runtime_check check (runtime_seconds is null or runtime_seconds > 0),
  constraint episodes_publication_status_check
    check (publication_status in ('draft', 'published', 'archived')),
  constraint episodes_published_at_check
    check (publication_status <> 'published' or published_at is not null),
  constraint episodes_season_number_unique unique (season_id, episode_number),
  constraint episodes_id_series_unique unique (id, series_id)
);

create index episodes_series_season_order_idx
  on public.episodes (series_id, season_id, episode_number);

-- -----------------------------------------------------------------------------
-- Références fournisseur vidéo
-- -----------------------------------------------------------------------------

create table public.video_assets (
  id uuid primary key default gen_random_uuid(),
  catalog_title_id uuid,
  episode_id uuid,
  provider_name text not null,
  provider_asset_id text not null,
  asset_role text not null default 'main',
  language_code text,
  created_at timestamptz not null default pg_catalog.now(),
  constraint video_assets_target_xor_check
    check ((catalog_title_id is not null) <> (episode_id is not null)),
  constraint video_assets_title_fk
    foreign key (catalog_title_id) references public.catalog_titles (id) on delete cascade,
  constraint video_assets_episode_fk
    foreign key (episode_id) references public.episodes (id) on delete cascade,
  constraint video_assets_provider_nonempty_check
    check (char_length(btrim(provider_name)) between 1 and 100),
  constraint video_assets_external_id_nonempty_check
    check (char_length(btrim(provider_asset_id)) between 1 and 500),
  constraint video_assets_role_check
    check (asset_role in ('main', 'trailer', 'preview', 'bonus')),
  constraint video_assets_language_code_check
    check (language_code is null or char_length(language_code) between 2 and 35),
  constraint video_assets_provider_asset_unique unique (provider_name, provider_asset_id)
);

create index video_assets_title_idx on public.video_assets (catalog_title_id) where catalog_title_id is not null;
create index video_assets_episode_idx on public.video_assets (episode_id) where episode_id is not null;

comment on table public.video_assets is
  'Références non secrètes vers des assets chez le fournisseur vidéo ; ne contient ni média ni URL de lecture.';

-- -----------------------------------------------------------------------------
-- Liste personnelle et progression
-- -----------------------------------------------------------------------------

create table public.watchlist_entries (
  id uuid primary key default gen_random_uuid(),
  viewing_profile_id uuid not null references public.viewing_profiles (id) on delete cascade,
  catalog_title_id uuid not null references public.catalog_titles (id) on delete cascade,
  created_at timestamptz not null default pg_catalog.now(),
  constraint watchlist_entries_profile_title_unique unique (viewing_profile_id, catalog_title_id)
);

create index watchlist_entries_title_idx on public.watchlist_entries (catalog_title_id);

create table public.playback_progress (
  id uuid primary key default gen_random_uuid(),
  viewing_profile_id uuid not null references public.viewing_profiles (id) on delete cascade,
  catalog_title_id uuid references public.catalog_titles (id) on delete cascade,
  episode_id uuid references public.episodes (id) on delete cascade,
  position_seconds bigint not null default 0,
  is_completed boolean not null default false,
  last_played_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now(),
  constraint playback_progress_target_xor_check
    check ((catalog_title_id is not null) <> (episode_id is not null)),
  constraint playback_progress_position_check check (position_seconds >= 0)
);

create unique index playback_progress_profile_title_unique
  on public.playback_progress (viewing_profile_id, catalog_title_id)
  where catalog_title_id is not null;
create unique index playback_progress_profile_episode_unique
  on public.playback_progress (viewing_profile_id, episode_id)
  where episode_id is not null;
create index playback_progress_profile_recent_idx
  on public.playback_progress (viewing_profile_id, last_played_at desc);

comment on table public.playback_progress is
  'Dernière position de reprise par profil et œuvre ou épisode ; ce n’est pas un historique complet de visionnage.';

-- -----------------------------------------------------------------------------
-- updated_at cohérent sur les lignes modifiables
-- -----------------------------------------------------------------------------

create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := pg_catalog.now();
  return new;
end;
$$;

revoke all on function public.set_updated_at() from public, anon, authenticated;

create trigger account_profiles_set_updated_at
  before update on public.account_profiles
  for each row execute function public.set_updated_at();
create trigger viewing_profiles_set_updated_at
  before update on public.viewing_profiles
  for each row execute function public.set_updated_at();
create trigger catalog_titles_set_updated_at
  before update on public.catalog_titles
  for each row execute function public.set_updated_at();
create trigger seasons_set_updated_at
  before update on public.seasons
  for each row execute function public.set_updated_at();
create trigger episodes_set_updated_at
  before update on public.episodes
  for each row execute function public.set_updated_at();
create trigger playback_progress_set_updated_at
  before update on public.playback_progress
  for each row execute function public.set_updated_at();

-- -----------------------------------------------------------------------------
-- RLS et privilèges : RLS s'applique à toutes les tables publiques de cette migration
-- -----------------------------------------------------------------------------

alter table public.account_profiles enable row level security;
alter table public.viewing_profiles enable row level security;
alter table public.catalog_titles enable row level security;
alter table public.genres enable row level security;
alter table public.title_genres enable row level security;
alter table public.seasons enable row level security;
alter table public.episodes enable row level security;
alter table public.video_assets enable row level security;
alter table public.watchlist_entries enable row level security;
alter table public.playback_progress enable row level security;

-- Ne pas hériter de privilèges plus larges sur les tables ajoutées par cette migration.
revoke all on table
  public.account_profiles,
  public.viewing_profiles,
  public.catalog_titles,
  public.genres,
  public.title_genres,
  public.seasons,
  public.episodes,
  public.video_assets,
  public.watchlist_entries,
  public.playback_progress
from anon, authenticated;

-- Profils du propriétaire authentifié.
grant select, insert, update on table public.account_profiles to authenticated;
grant select, insert, update, delete on table public.viewing_profiles to authenticated;

create policy account_profiles_select_own
  on public.account_profiles for select to authenticated
  using (id = (select auth.uid()));
create policy account_profiles_insert_own
  on public.account_profiles for insert to authenticated
  with check (id = (select auth.uid()));
create policy account_profiles_update_own
  on public.account_profiles for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

create policy viewing_profiles_select_own
  on public.viewing_profiles for select to authenticated
  using (
    exists (
      select 1
      from public.account_profiles ap
      where ap.id = viewing_profiles.account_id
        and ap.id = (select auth.uid())
    )
  );
create policy viewing_profiles_insert_own
  on public.viewing_profiles for insert to authenticated
  with check (
    exists (
      select 1
      from public.account_profiles ap
      where ap.id = viewing_profiles.account_id
        and ap.id = (select auth.uid())
    )
  );
create policy viewing_profiles_update_own
  on public.viewing_profiles for update to authenticated
  using (
    exists (
      select 1
      from public.account_profiles ap
      where ap.id = viewing_profiles.account_id
        and ap.id = (select auth.uid())
    )
  )
  with check (
    exists (
      select 1
      from public.account_profiles ap
      where ap.id = viewing_profiles.account_id
        and ap.id = (select auth.uid())
    )
  );
create policy viewing_profiles_delete_own
  on public.viewing_profiles for delete to authenticated
  using (
    exists (
      select 1
      from public.account_profiles ap
      where ap.id = viewing_profiles.account_id
        and ap.id = (select auth.uid())
    )
  );

-- Catalogue publié en lecture seule pour le client ; les écritures restent serveur uniquement.
grant select on table
  public.catalog_titles,
  public.genres,
  public.title_genres,
  public.seasons,
  public.episodes
 to anon, authenticated;

create policy catalog_titles_read_published
  on public.catalog_titles for select to anon, authenticated
  using (publication_status = 'published');
create policy genres_read_when_used_by_published_title
  on public.genres for select to anon, authenticated
  using (
    exists (
      select 1
      from public.title_genres tg
      join public.catalog_titles ct on ct.id = tg.title_id
      where tg.genre_id = genres.id
        and ct.publication_status = 'published'
    )
  );
create policy title_genres_read_published
  on public.title_genres for select to anon, authenticated
  using (
    exists (
      select 1 from public.catalog_titles ct
      where ct.id = title_genres.title_id
        and ct.publication_status = 'published'
    )
  );
create policy seasons_read_published_series
  on public.seasons for select to anon, authenticated
  using (
    exists (
      select 1 from public.catalog_titles ct
      where ct.id = seasons.series_id
        and ct.content_type = 'series'
        and ct.publication_status = 'published'
    )
  );
create policy episodes_read_published
  on public.episodes for select to anon, authenticated
  using (
    episodes.publication_status = 'published'
    and exists (
      select 1
      from public.seasons s
      join public.catalog_titles ct on ct.id = s.series_id
      where s.id = episodes.season_id
        and ct.content_type = 'series'
        and ct.publication_status = 'published'
    )
  );

-- Les lignes de liste et de reprise ne sont visibles que par le compte propriétaire du profil.
grant select, insert, update, delete on table
  public.watchlist_entries,
  public.playback_progress
 to authenticated;

create policy watchlist_entries_select_own
  on public.watchlist_entries for select to authenticated
  using (
    exists (
      select 1 from public.viewing_profiles vp
      where vp.id = watchlist_entries.viewing_profile_id
        and vp.account_id = (select auth.uid())
    )
  );
create policy watchlist_entries_insert_own
  on public.watchlist_entries for insert to authenticated
  with check (
    exists (
      select 1 from public.viewing_profiles vp
      where vp.id = watchlist_entries.viewing_profile_id
        and vp.account_id = (select auth.uid())
    )
  );
create policy watchlist_entries_update_own
  on public.watchlist_entries for update to authenticated
  using (
    exists (
      select 1 from public.viewing_profiles vp
      where vp.id = watchlist_entries.viewing_profile_id
        and vp.account_id = (select auth.uid())
    )
  )
  with check (
    exists (
      select 1 from public.viewing_profiles vp
      where vp.id = watchlist_entries.viewing_profile_id
        and vp.account_id = (select auth.uid())
    )
  );
create policy watchlist_entries_delete_own
  on public.watchlist_entries for delete to authenticated
  using (
    exists (
      select 1 from public.viewing_profiles vp
      where vp.id = watchlist_entries.viewing_profile_id
        and vp.account_id = (select auth.uid())
    )
  );

create policy playback_progress_select_own
  on public.playback_progress for select to authenticated
  using (
    exists (
      select 1 from public.viewing_profiles vp
      where vp.id = playback_progress.viewing_profile_id
        and vp.account_id = (select auth.uid())
    )
  );
create policy playback_progress_insert_own
  on public.playback_progress for insert to authenticated
  with check (
    exists (
      select 1 from public.viewing_profiles vp
      where vp.id = playback_progress.viewing_profile_id
        and vp.account_id = (select auth.uid())
    )
  );
create policy playback_progress_update_own
  on public.playback_progress for update to authenticated
  using (
    exists (
      select 1 from public.viewing_profiles vp
      where vp.id = playback_progress.viewing_profile_id
        and vp.account_id = (select auth.uid())
    )
  )
  with check (
    exists (
      select 1 from public.viewing_profiles vp
      where vp.id = playback_progress.viewing_profile_id
        and vp.account_id = (select auth.uid())
    )
  );
create policy playback_progress_delete_own
  on public.playback_progress for delete to authenticated
  using (
    exists (
      select 1 from public.viewing_profiles vp
      where vp.id = playback_progress.viewing_profile_id
        and vp.account_id = (select auth.uid())
    )
  );

-- Aucune concession anon/authenticated sur video_assets : les IDs fournisseur sont
-- consultés uniquement par les traitements serveur autorisés, pas par le client direct.


-- Vérifications d'intégrité des cibles visionnées. Ces fonctions ne créent aucun
-- endpoint RPC public ; elles sont invoquées uniquement par les triggers ci-dessous.
create function public.validate_watchlist_title()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not exists (
    select 1
    from public.catalog_titles ct
    where ct.id = new.catalog_title_id
      and ct.publication_status = 'published'
  ) then
    raise exception 'Watchlist target must be a published catalog title'
      using errcode = '23514';
  end if;
  return new;
end;
$$;

create function public.validate_playback_target()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.catalog_title_id is not null then
    if not exists (
      select 1
      from public.catalog_titles ct
      where ct.id = new.catalog_title_id
        and ct.content_type = 'movie'
        and ct.publication_status = 'published'
    ) then
      raise exception 'Playback title target must be a published movie'
        using errcode = '23514';
    end if;
  elsif not exists (
    select 1
    from public.episodes e
    join public.seasons s on s.id = e.season_id
    join public.catalog_titles ct on ct.id = s.series_id
    where e.id = new.episode_id
      and e.publication_status = 'published'
      and ct.publication_status = 'published'
  ) then
    raise exception 'Playback episode target and parent series must be published'
      using errcode = '23514';
  end if;
  return new;
end;
$$;

create function public.validate_video_asset_target()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.catalog_title_id is not null and not exists (
    select 1
    from public.catalog_titles ct
    where ct.id = new.catalog_title_id
      and ct.content_type = 'movie'
  ) then
    raise exception 'Video asset title target must be a movie'
      using errcode = '23514';
  end if;
  return new;
end;
$$;

revoke all on function public.validate_watchlist_title() from public, anon, authenticated;
revoke all on function public.validate_playback_target() from public, anon, authenticated;
revoke all on function public.validate_video_asset_target() from public, anon, authenticated;

create trigger watchlist_entries_validate_published_title
  before insert or update on public.watchlist_entries
  for each row execute function public.validate_watchlist_title();
create trigger playback_progress_validate_target
  before insert or update on public.playback_progress
  for each row execute function public.validate_playback_target();
create trigger video_assets_validate_target
  before insert or update on public.video_assets
  for each row execute function public.validate_video_asset_target();

-- Droit explicite pour les traitements serveur de confiance. Le rôle Supabase
-- service_role contourne RLS et ne doit jamais être utilisé dans le client.
grant all on table
  public.account_profiles,
  public.viewing_profiles,
  public.catalog_titles,
  public.genres,
  public.title_genres,
  public.seasons,
  public.episodes,
  public.video_assets,
  public.watchlist_entries,
  public.playback_progress
to service_role;
