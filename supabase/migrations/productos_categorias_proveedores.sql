-- =====================================================================
-- Migración: Tablas de Productos, Categorías y Proveedores
-- Ejecutar en el SQL Editor de Supabase
-- =====================================================================

-- Categorías
create table if not exists public.categorias (
  id uuid default gen_random_uuid() primary key,
  organizacion_id uuid not null,
  nombre text not null,
  descripcion text,
  activo boolean default true,
  creado_en timestamptz default now()
);

-- Índice para búsquedas por organización
create index if not exists idx_categorias_organizacion on public.categorias(organizacion_id);
create index if not exists idx_categorias_activo on public.categorias(activo);

-- Proveedores
create table if not exists public.proveedores (
  id uuid default gen_random_uuid() primary key,
  organizacion_id uuid not null,
  nombre text not null,
  telefono text,
  correo text,
  direccion text,
  activo boolean default true,
  creado_en timestamptz default now()
);

-- Índices para proveedores
create index if not exists idx_proveedores_organizacion on public.proveedores(organizacion_id);
create index if not exists idx_proveedores_activo on public.proveedores(activo);

-- Productos
create table if not exists public.productos (
  id uuid default gen_random_uuid() primary key,
  organizacion_id uuid not null,
  categoria_id uuid references public.categorias(id),
  proveedor_id uuid references public.proveedores(id),
  nombre text not null,
  descripcion text,
  codigo_barras text,
  precio_compra numeric default 0,
  precio_venta numeric default 0,
  stock numeric default 0,
  stock_minimo numeric default 0,
  activo boolean default true,
  creado_en timestamptz default now()
);

-- Índices para productos
create index if not exists idx_productos_organizacion on public.productos(organizacion_id);
create index if not exists idx_productos_categoria on public.productos(categoria_id);
create index if not exists idx_productos_proveedor on public.productos(proveedor_id);
create index if not exists idx_productos_activo on public.productos(activo);
create index if not exists idx_productos_stock_bajo on public.productos(stock, stock_minimo) where activo = true;

-- Habilitar RLS (Row Level Security) en todas las tablas
alter table public.categorias enable row level security;
alter table public.proveedores enable row level security;
alter table public.productos enable row level security;

-- Políticas RLS: cada organización solo ve sus propios datos
-- Categorías
create policy "Usuarios ven categorías de su organización" on public.categorias
  for all using (
    organizacion_id = (
      select organizacion_id from public.perfiles where id = auth.uid()
    )
  );

-- Proveedores
create policy "Usuarios ven proveedores de su organización" on public.proveedores
  for all using (
    organizacion_id = (
      select organizacion_id from public.perfiles where id = auth.uid()
    )
  );

-- Productos
create policy "Usuarios ven productos de su organización" on public.productos
  for all using (
    organizacion_id = (
      select organizacion_id from public.perfiles where id = auth.uid()
    )
  );
