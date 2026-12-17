create or replace function public.registrar_compra(
  p_proveedor_id uuid,
  p_bodega_id uuid,
  p_detalles jsonb
)
returns uuid
language plpgsql
security invoker
set search_path = ''
as $function$
declare
  v_organizacion_id uuid;
  v_compra_id uuid;
  v_total numeric(14, 2) := 0;
  v_line record;
  v_variante_id uuid;
  v_cantidad numeric(14, 3);
  v_costo numeric(14, 4);
begin
  if auth.uid() is null then
    raise exception 'Debes iniciar sesión para registrar una compra';
  end if;

  v_organizacion_id := app.org_id();
  if v_organizacion_id is null then
    raise exception 'No se encontró la organización del usuario';
  end if;
  if not app.licencia_activa() then
    raise exception 'La licencia no permite registrar compras';
  end if;
  if not app.tiene_permiso('inventario', 'crear') then
    raise exception 'No tienes permiso para registrar compras';
  end if;

  if not exists (
    select 1
    from public.bodegas b
    where b.id = p_bodega_id
      and b.organizacion_id = v_organizacion_id
  ) then
    raise exception 'La bodega no pertenece a tu organización';
  end if;

  if p_proveedor_id is not null and not exists (
    select 1
    from public.proveedores p
    where p.id = p_proveedor_id
      and p.organizacion_id = v_organizacion_id
  ) then
    raise exception 'El proveedor no pertenece a tu organización';
  end if;

  if jsonb_typeof(p_detalles) is distinct from 'array' then
    raise exception 'Los detalles de la compra deben ser una lista';
  end if;
  if jsonb_array_length(p_detalles) = 0 then
    raise exception 'Agrega al menos un producto a la compra';
  end if;

  for v_line in
    select value from jsonb_array_elements(p_detalles)
  loop
    if jsonb_typeof(v_line.value) is distinct from 'object' then
      raise exception 'Cada detalle de compra debe ser un objeto';
    end if;

    v_variante_id := nullif(v_line.value->>'variante_id', '')::uuid;
    v_cantidad := nullif(v_line.value->>'cantidad', '')::numeric;
    v_costo := nullif(v_line.value->>'costo_unitario', '')::numeric;

    if v_variante_id is null then
      raise exception 'Cada detalle debe indicar una variante';
    end if;
    if v_cantidad is null or v_cantidad <= 0 then
      raise exception 'La cantidad debe ser mayor que cero';
    end if;
    if v_costo is null or v_costo < 0 then
      raise exception 'El costo unitario no puede ser negativo';
    end if;
    if not exists (
      select 1
      from public.variantes x
      where x.id = v_variante_id
        and x.organizacion_id = v_organizacion_id
        and x.activo
    ) then
      raise exception 'La variante no está activa en tu organización';
    end if;

    v_total := v_total + (v_cantidad * v_costo);
  end loop;

  insert into public.compras (
    organizacion_id,
    proveedor_id,
    bodega_id,
    total,
    usuario_id
  )
  values (
    v_organizacion_id,
    p_proveedor_id,
    p_bodega_id,
    v_total,
    auth.uid()
  )
  returning id into v_compra_id;

  for v_line in
    select value from jsonb_array_elements(p_detalles)
  loop
    insert into public.compra_detalle (
      organizacion_id,
      compra_id,
      variante_id,
      cantidad,
      costo_unitario
    )
    values (
      v_organizacion_id,
      v_compra_id,
      (v_line.value->>'variante_id')::uuid,
      (v_line.value->>'cantidad')::numeric,
      (v_line.value->>'costo_unitario')::numeric
    );
  end loop;

  return v_compra_id;
end;
$function$;

revoke all on function public.registrar_compra(uuid, uuid, jsonb) from public, anon;
grant execute on function public.registrar_compra(uuid, uuid, jsonb) to authenticated;
