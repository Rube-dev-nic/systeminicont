create or replace function public.actualizar_compra(
  p_compra_id uuid,
  p_proveedor_id uuid,
  p_bodega_id uuid,
  p_detalles jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_organizacion_id uuid;
  v_bodega_anterior uuid;
  v_total numeric(14, 2) := 0;
  v_line record;
  v_stock record;
  v_variante_id uuid;
  v_cantidad numeric(14, 3);
  v_costo numeric(14, 4);
  v_constraint text;
  v_detail text;
begin
  if auth.uid() is null then
    raise exception 'Debes iniciar sesión para editar una compra';
  end if;

  v_organizacion_id := app.org_id();
  if v_organizacion_id is null or not app.licencia_activa() then
    raise exception 'La organización o la licencia no permite editar compras';
  end if;
  if not app.tiene_permiso('inventario', 'editar') then
    raise exception 'No tienes permiso para editar compras';
  end if;

  select c.bodega_id
    into v_bodega_anterior
  from public.compras c
  where c.id = p_compra_id
    and c.organizacion_id = v_organizacion_id
  for update;
  if not found then
    raise exception 'No se encontró la compra';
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

  perform s.variante_id
  from public.stock s
  where s.organizacion_id = v_organizacion_id
    and s.bodega_id = v_bodega_anterior
    and s.variante_id in (
      select d.variante_id
      from public.compra_detalle d
      where d.compra_id = p_compra_id
        and d.organizacion_id = v_organizacion_id
    )
  for update;

  for v_stock in
    select d.variante_id,
           sum(d.cantidad) as cantidad,
           coalesce(s.cantidad, 0) as disponible
    from public.compra_detalle d
    left join public.stock s
      on s.variante_id = d.variante_id
     and s.bodega_id = v_bodega_anterior
     and s.organizacion_id = v_organizacion_id
    where d.compra_id = p_compra_id
      and d.organizacion_id = v_organizacion_id
    group by d.variante_id, s.cantidad
  loop
    if v_stock.disponible < v_stock.cantidad then
      raise exception
        'No se puede editar: parte del stock de esta compra ya no está disponible';
    end if;
  end loop;

  for v_line in
    select d.variante_id, d.cantidad, d.costo_unitario
    from public.compra_detalle d
    where d.compra_id = p_compra_id
      and d.organizacion_id = v_organizacion_id
  loop
    insert into public.movimientos_inventario (
      organizacion_id,
      variante_id,
      bodega_id,
      tipo,
      cantidad,
      costo_unitario,
      referencia_tipo,
      referencia_id
    )
    values (
      v_organizacion_id,
      v_line.variante_id,
      v_bodega_anterior,
      'ajuste',
      -v_line.cantidad,
      v_line.costo_unitario,
      'reversion_edicion_compra',
      p_compra_id
    );
  end loop;

  update public.compras
  set proveedor_id = p_proveedor_id,
      bodega_id = p_bodega_id,
      total = v_total
  where id = p_compra_id
    and organizacion_id = v_organizacion_id;

  delete from public.compra_detalle
  where compra_id = p_compra_id
    and organizacion_id = v_organizacion_id;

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
      p_compra_id,
      (v_line.value->>'variante_id')::uuid,
      (v_line.value->>'cantidad')::numeric,
      (v_line.value->>'costo_unitario')::numeric
    );
  end loop;
exception
  when check_violation then
    get stacked diagnostics
      v_constraint = constraint_name,
      v_detail = pg_exception_detail;
    if v_constraint = 'stock_cantidad_check' then
      raise exception
        'No se puede editar la compra porque la reversa dejaría el stock negativo. Detalle: %',
        coalesce(v_detail, 'sin detalle');
    end if;
    raise;
end;
$function$;

create or replace function public.anular_compra(p_compra_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_organizacion_id uuid;
  v_bodega_id uuid;
  v_line record;
  v_stock record;
  v_constraint text;
  v_detail text;
begin
  if auth.uid() is null then
    raise exception 'Debes iniciar sesión para eliminar una compra';
  end if;

  v_organizacion_id := app.org_id();
  if v_organizacion_id is null or not app.licencia_activa() then
    raise exception 'La organización o la licencia no permite eliminar compras';
  end if;
  if not app.tiene_permiso('inventario', 'anular') then
    raise exception 'No tienes permiso para eliminar compras';
  end if;

  select c.bodega_id
    into v_bodega_id
  from public.compras c
  where c.id = p_compra_id
    and c.organizacion_id = v_organizacion_id
  for update;
  if not found then
    raise exception 'No se encontró la compra';
  end if;

  perform s.variante_id
  from public.stock s
  where s.organizacion_id = v_organizacion_id
    and s.bodega_id = v_bodega_id
    and s.variante_id in (
      select d.variante_id
      from public.compra_detalle d
      where d.compra_id = p_compra_id
        and d.organizacion_id = v_organizacion_id
    )
  for update;

  for v_stock in
    select d.variante_id,
           sum(d.cantidad) as cantidad,
           coalesce(s.cantidad, 0) as disponible
    from public.compra_detalle d
    left join public.stock s
      on s.variante_id = d.variante_id
     and s.bodega_id = v_bodega_id
     and s.organizacion_id = v_organizacion_id
    where d.compra_id = p_compra_id
      and d.organizacion_id = v_organizacion_id
    group by d.variante_id, s.cantidad
  loop
    if v_stock.disponible < v_stock.cantidad then
      raise exception
        'No se puede eliminar: parte del stock de esta compra ya se vendió o trasladó';
    end if;
  end loop;

  for v_line in
    select d.variante_id, d.cantidad, d.costo_unitario
    from public.compra_detalle d
    where d.compra_id = p_compra_id
      and d.organizacion_id = v_organizacion_id
  loop
    insert into public.movimientos_inventario (
      organizacion_id,
      variante_id,
      bodega_id,
      tipo,
      cantidad,
      costo_unitario,
      referencia_tipo,
      referencia_id
    )
    values (
      v_organizacion_id,
      v_line.variante_id,
      v_bodega_id,
      'ajuste',
      -v_line.cantidad,
      v_line.costo_unitario,
      'anulacion_compra',
      p_compra_id
    );
  end loop;

  delete from public.compras
  where id = p_compra_id
    and organizacion_id = v_organizacion_id;
exception
  when check_violation then
    get stacked diagnostics
      v_constraint = constraint_name,
      v_detail = pg_exception_detail;
    if v_constraint = 'stock_cantidad_check' then
      raise exception
        'No se puede eliminar la compra porque la reversa dejaría el stock negativo. Detalle: %',
        coalesce(v_detail, 'sin detalle');
    end if;
    raise;
end;
$function$;

revoke all on function public.actualizar_compra(uuid, uuid, uuid, jsonb)
  from public, anon;
revoke all on function public.anular_compra(uuid)
  from public, anon;
grant execute on function public.actualizar_compra(uuid, uuid, uuid, jsonb)
  to authenticated;
grant execute on function public.anular_compra(uuid)
  to authenticated;
