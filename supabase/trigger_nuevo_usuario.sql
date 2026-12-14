-- =====================================================================
-- TRIGGER DE ROLES / NUEVO USUARIO  (versión que funcionó en Supabase)
-- Se ejecuta en el SQL Editor de Supabase.
-- Hace 3 cosas al registrarse una cuenta:
--   1. Crea organización + licencia de prueba (30 días) + perfil.
--   2. Crea los roles Administrador, Cajero y Vendedor con sus permisos.
--   3. Asigna al usuario el rol elegido en el registro (metadata "rol").
-- =====================================================================

-- 1) Eliminar trigger y función anteriores si existen
drop trigger if exists trg_nuevo_usuario on auth.users;
drop function if exists app.nuevo_usuario();

-- 2) Crear la función
create or replace function app.nuevo_usuario() returns trigger
language plpgsql
security definer
set search_path = ''
as $func_body$
declare
  v_org uuid;
  v_admin uuid;
  v_cajero uuid;
  v_vendedor uuid;
  v_rol_asignado uuid;
  v_rol_nombre text;
begin
  -- Si el usuario viene invitado a una organización existente, solo crear perfil
  v_org := nullif(new.raw_app_meta_data->>'organizacion_id', '')::uuid;

  if v_org is not null then
    insert into public.perfiles (id, organizacion_id, nombre)
    values (new.id, v_org, coalesce(new.raw_user_meta_data->>'nombre', new.email));
    return new;
  end if;

  -- Registro normal: crear organización, licencia y perfil
  insert into public.organizaciones (nombre)
  values (coalesce(new.raw_user_meta_data->>'organizacion', 'Mi negocio'))
  returning id into v_org;

  insert into public.licencias (organizacion_id, clave_unica, plan, fecha_vencimiento)
  values (v_org, gen_random_uuid()::text, 'prueba', current_date + 30);

  insert into public.perfiles (id, organizacion_id, nombre)
  values (new.id, v_org, coalesce(new.raw_user_meta_data->>'nombre', new.email));

  -- Crear roles predeterminados
  insert into public.roles (organizacion_id, nombre) values (v_org, 'Administrador') returning id into v_admin;
  insert into public.roles (organizacion_id, nombre) values (v_org, 'Cajero') returning id into v_cajero;
  insert into public.roles (organizacion_id, nombre) values (v_org, 'Vendedor') returning id into v_vendedor;

  -- Permisos del Administrador: todos
  insert into public.rol_permisos (organizacion_id, rol_id, permiso_id)
  select v_org, v_admin, id from public.permisos;

  -- Permisos del Cajero
  insert into public.rol_permisos (organizacion_id, rol_id, permiso_id)
  select v_org, v_cajero, id from public.permisos
  where (modulo in ('ventas', 'clientes', 'caja', 'credito') and accion in ('ver', 'crear', 'editar'))
     or (modulo in ('productos', 'inventario') and accion = 'ver');

  -- Permisos del Vendedor: solo ventas
  insert into public.rol_permisos (organizacion_id, rol_id, permiso_id)
  select v_org, v_vendedor, id from public.permisos
  where modulo = 'ventas' and accion in ('ver', 'crear');

  -- Rol elegido en el registro (Administrador / Cajero / Vendedor)
  v_rol_nombre := nullif(new.raw_user_meta_data->>'rol', '')::text;

  if v_rol_nombre = 'Cajero' then
    v_rol_asignado := v_cajero;
  elsif v_rol_nombre = 'Vendedor' then
    v_rol_asignado := v_vendedor;
  else
    v_rol_asignado := v_admin;
  end if;

  -- Asignar el rol al usuario
  insert into public.usuario_roles (organizacion_id, usuario_id, rol_id)
  values (v_org, new.id, v_rol_asignado);

  return new;
end $func_body$;

-- 3) Crear el trigger sobre la tabla de usuarios de Supabase Auth
create trigger trg_nuevo_usuario
  after insert on auth.users
  for each row execute function app.nuevo_usuario();
