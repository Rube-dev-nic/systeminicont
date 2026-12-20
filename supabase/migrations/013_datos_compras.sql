alter table public.compras
  add column if not exists metodo_pago text;

do $migration$
begin
  if not exists (
    select 1
    from pg_constraint c
    where c.conrelid = 'public.compras'::regclass
      and c.conname = 'compras_metodo_pago_check'
  ) then
    alter table public.compras
      add constraint compras_metodo_pago_check
      check (
        metodo_pago is null
        or metodo_pago in ('efectivo', 'transferencia')
      );
  end if;
end
$migration$;

create or replace function public.registrar_compra_con_metodo(
  p_proveedor_id uuid,
  p_bodega_id uuid,
  p_detalles jsonb,
  p_metodo_pago text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_compra_id uuid;
  v_organizacion_id uuid;
begin
  if p_metodo_pago is null
    or p_metodo_pago not in ('efectivo', 'transferencia') then
    raise exception 'Selecciona efectivo o transferencia como método de pago';
  end if;

  v_organizacion_id := app.org_id();
  v_compra_id := public.registrar_compra(
    p_proveedor_id,
    p_bodega_id,
    p_detalles
  );

  update public.compras
  set metodo_pago = p_metodo_pago
  where id = v_compra_id
    and organizacion_id = v_organizacion_id;

  if not found then
    raise exception 'No se pudo guardar el método de pago de la compra';
  end if;

  return v_compra_id;
end
$function$;

create or replace function public.actualizar_compra_con_metodo(
  p_compra_id uuid,
  p_proveedor_id uuid,
  p_bodega_id uuid,
  p_detalles jsonb,
  p_metodo_pago text
)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_organizacion_id uuid;
begin
  if p_metodo_pago is null
    or p_metodo_pago not in ('efectivo', 'transferencia') then
    raise exception 'Selecciona efectivo o transferencia como método de pago';
  end if;

  v_organizacion_id := app.org_id();
  perform public.actualizar_compra(
    p_compra_id,
    p_proveedor_id,
    p_bodega_id,
    p_detalles
  );

  update public.compras
  set metodo_pago = p_metodo_pago
  where id = p_compra_id
    and organizacion_id = v_organizacion_id;

  if not found then
    raise exception 'No se pudo guardar el método de pago de la compra';
  end if;
end
$function$;

revoke all on function public.registrar_compra(uuid, uuid, jsonb)
  from public, anon, authenticated;
revoke all on function public.actualizar_compra(uuid, uuid, uuid, jsonb)
  from public, anon, authenticated;
revoke all on function public.registrar_compra_con_metodo(uuid, uuid, jsonb, text)
  from public, anon;
revoke all on function public.actualizar_compra_con_metodo(uuid, uuid, uuid, jsonb, text)
  from public, anon;
grant execute on function public.registrar_compra_con_metodo(uuid, uuid, jsonb, text)
  to authenticated;
grant execute on function public.actualizar_compra_con_metodo(uuid, uuid, uuid, jsonb, text)
  to authenticated;
