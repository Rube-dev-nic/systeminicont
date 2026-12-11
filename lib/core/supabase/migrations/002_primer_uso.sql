-- =====================================================================
-- 002 · PRIMER USO DEL NEGOCIO
-- Crea la sucursal, la bodega y la caja iniciales en una sola operación.
-- Se llama desde la app (no desde el SQL Editor, porque necesita al usuario con sesión).
-- =====================================================================
create or replace function public.crear_negocio_inicial(
  p_sucursal text default 'Sucursal principal',
  p_bodega   text default 'Bodega principal',
  p_caja     text default 'Caja 1'
) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_org  uuid := app.org_id();
  v_suc  uuid;
  v_bod  uuid;
  v_caja uuid;
begin
  if v_org is null then
    raise exception 'No hay una organización para este usuario';
  end if;
  if not app.tiene_permiso('configuracion', 'crear') then
    raise exception 'No tienes permiso para configurar el negocio' using errcode = '42501';
  end if;
  if exists (select 1 from public.sucursales where organizacion_id = v_org) then
    raise exception 'El negocio ya tiene una sucursal configurada';
  end if;
  if length(trim(coalesce(p_sucursal, ''))) = 0
     or length(trim(coalesce(p_bodega, ''))) = 0
     or length(trim(coalesce(p_caja, ''))) = 0 then
    raise exception 'Escribe el nombre de la sucursal, la bodega y la caja';
  end if;

  insert into public.sucursales (organizacion_id, nombre)
  values (v_org, trim(p_sucursal)) returning id into v_suc;

  insert into public.bodegas (organizacion_id, sucursal_id, nombre)
  values (v_org, v_suc, trim(p_bodega)) returning id into v_bod;

  insert into public.cajas (organizacion_id, sucursal_id, nombre)
  values (v_org, v_suc, trim(p_caja)) returning id into v_caja;

  return jsonb_build_object('sucursal_id', v_suc, 'bodega_id', v_bod, 'caja_id', v_caja);
end $$;

-- Solo usuarios con sesión pueden llamarla
revoke execute on function public.crear_negocio_inicial(text, text, text) from public, anon;
grant  execute on function public.crear_negocio_inicial(text, text, text) to authenticated;
