begin;

alter table public.world_progress
  drop constraint world_progress_world_id_check,
  drop constraint world_progress_best_score_check,
  add constraint world_progress_world_id_check
    check (world_id in ('volcanic', 'rainbow', 'glacial', 'cosmic', 'neon', 'core')),
  add constraint world_progress_best_score_check
    check (best_score between 0 and (case when world_id = 'core' then 2000 else 1000 end)
           and best_score % 100 = 0);

-- Conserva la política RLS de 004 y reserva las escrituras para la RPC.
revoke all on public.world_progress from public, anon, authenticated;
grant select on public.world_progress to authenticated;

create function public.complete_world(p_world_id text, p_score integer)
returns table (
  user_id uuid, world_id text, best_score integer, completed boolean,
  previous_best_score integer
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_previous_world text;
  v_required_points integer;
  v_playable boolean;
  v_previous_best integer;
begin
  if v_user_id is null then
    raise exception 'Se requiere una sesión autenticada.' using errcode = '28000';
  end if;

  select rules.previous_world, rules.required_points, rules.playable
    into v_previous_world, v_required_points, v_playable
  from (values
    ('volcanic', null::text, 0, true),
    ('rainbow', 'volcanic', 700, true),
    ('glacial', 'rainbow', 1500, false),
    ('cosmic', 'glacial', 2300, false),
    ('neon', 'cosmic', 3200, false),
    ('core', 'neon', 4200, false)
  ) as rules(id, previous_world, required_points, playable)
  where rules.id = p_world_id;

  if not found then
    raise exception 'Mundo desconocido.' using errcode = '22023';
  end if;
  if not v_playable then
    raise exception 'El cuestionario aún no está disponible.' using errcode = '22023';
  end if;
  if p_score is null then
    raise exception 'Se requiere una puntuación.' using errcode = '22023';
  end if;

  -- Serializa las comprobaciones y los guardados de una misma cuenta.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('retroquiz:progress:' || v_user_id::text, 0)
  );

  if v_previous_world is not null and (
    not exists (
      select 1 from public.world_progress as progress
      where progress.user_id = v_user_id and progress.world_id = v_previous_world
        and progress.completed
    ) or v_required_points > (
      select coalesce(sum(progress.best_score), 0)
      from public.world_progress as progress where progress.user_id = v_user_id
    )
  ) then
    raise exception 'El mundo está bloqueado.' using errcode = '42501';
  end if;

  select progress.best_score into v_previous_best
  from public.world_progress as progress
  where progress.user_id = v_user_id and progress.world_id = p_world_id;

  -- El CHECK valida el rango y los múltiplos. Los aciertos se calculan en Flutter.
  return query
  insert into public.world_progress as progress (user_id, world_id, best_score, completed)
  values (v_user_id, p_world_id, p_score, true)
  on conflict on constraint world_progress_pkey do update
    set best_score = greatest(progress.best_score, excluded.best_score),
        completed = true
  returning progress.user_id, progress.world_id, progress.best_score,
    progress.completed, v_previous_best;
end;
$$;

create or replace function public.complete_volcanic_world(p_score integer)
returns setof public.world_progress
language sql
security definer
set search_path = ''
as $$
  select result.user_id, result.world_id, result.best_score, result.completed
  from public.complete_world('volcanic', p_score) as result;
$$;

revoke all on function public.complete_world(text, integer) from public, anon, authenticated;
grant execute on function public.complete_world(text, integer) to authenticated;
revoke all on function public.complete_volcanic_world(integer) from public, anon, authenticated;
grant execute on function public.complete_volcanic_world(integer) to authenticated;

commit;
