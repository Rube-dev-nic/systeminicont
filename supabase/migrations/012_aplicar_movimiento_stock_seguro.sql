create or replace function app.aplicar_movimiento()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_saldo numeric;
begin
  update public.stock s
  set cantidad = s.cantidad + new.cantidad
  where s.organizacion_id = new.organizacion_id
    and s.variante_id = new.variante_id
    and s.bodega_id = new.bodega_id
  returning s.cantidad into v_saldo;

  if not found then
    if new.cantidad < 0 then
      raise exception 'No hay existencias suficientes para aplicar la salida'
        using errcode = '23514',
              constraint = 'stock_cantidad_check';
    end if;

    insert into public.stock (
      organizacion_id,
      variante_id,
      bodega_id,
      cantidad
    )
    values (
      new.organizacion_id,
      new.variante_id,
      new.bodega_id,
      new.cantidad
    )
    on conflict (variante_id, bodega_id)
    do update
      set cantidad = public.stock.cantidad + excluded.cantidad
    returning cantidad into v_saldo;
  end if;

  new.saldo_resultante := v_saldo;
  return new;
end
$function$;
