-- =====================================================================
--  Caja del Negocio · Comidas Rápidas La 53
--  Esquema de base de datos para Supabase (PostgreSQL)
--
--  Cómo usarlo: en Supabase abre "SQL Editor" → "New query",
--  pega TODO este archivo y presiona "Run". Se puede correr más de
--  una vez sin dañar los datos que ya existan.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Tablas
-- ---------------------------------------------------------------------

-- Datos generales del negocio (una sola fila)
create table if not exists public.ajustes (
  id          smallint primary key default 1 check (id = 1),
  nombre      text,
  actualizado timestamptz not null default now()
);
insert into public.ajustes (id, nombre) values (1, 'Comidas Rápidas La 53')
on conflict (id) do nothing;

-- Días de apertura (jueves a domingo o festivo) en que no se abrió
create table if not exists public.dias_cerrados (
  fecha       date primary key,
  actualizado timestamptz not null default now()
);

-- Ventas: una fila por día, separadas por medio de pago
create table if not exists public.ventas (
  fecha         date primary key,
  efectivo      numeric(14,2) not null default 0 check (efectivo >= 0),
  transferencia numeric(14,2) not null default 0 check (transferencia >= 0),
  tarjeta       numeric(14,2) not null default 0 check (tarjeta >= 0),
  otros         numeric(14,2) not null default 0 check (otros >= 0),
  pedidos       numeric(10,2) not null default 0 check (pedidos >= 0),
  nota          text,
  actualizado   timestamptz not null default now()
);

-- Facturas de proveedores (se registran por semana; la fecha exacta es opcional)
create table if not exists public.facturas (
  id          text primary key default gen_random_uuid()::text,
  semana      date not null,                -- lunes de la semana
  fecha       date,
  proveedor   text not null,
  numero      text,
  concepto    text,
  total       numeric(14,2) not null check (total >= 0),
  estado      text not null default 'pendiente' check (estado in ('pendiente','pagada')),
  vence       date,
  fecha_pago  date,
  medio_pago  text,
  actualizado timestamptz not null default now()
);

-- Gastos del negocio (por semana; la fecha exacta es opcional)
create table if not exists public.gastos (
  id             text primary key default gen_random_uuid()::text,
  semana         date not null,             -- lunes de la semana
  fecha          date,
  categoria      text not null default 'Otros',
  concepto       text,
  valor          numeric(14,2) not null check (valor >= 0),
  medio          text,
  obligacion_id  text,                      -- si el gasto vino de pagar una obligación
  actualizado    timestamptz not null default now()
);

-- Obligaciones: pagos con fecha (arriendo, servicios, créditos, impuestos)
create table if not exists public.obligaciones (
  id            text primary key default gen_random_uuid()::text,
  nombre        text not null,
  categoria     text,
  valor         numeric(14,2) not null check (valor >= 0),
  vence         date,
  estado        text not null default 'pendiente' check (estado in ('pendiente','pagada')),
  recurrente    text not null default 'mensual' check (recurrente in ('mensual','no')),
  fecha_pago    date,
  valor_pagado  numeric(14,2),
  gasto_id      text,
  actualizado   timestamptz not null default now()
);

-- Productos e insumos del inventario
create table if not exists public.productos (
  id          text primary key default gen_random_uuid()::text,
  nombre      text not null,
  categoria   text,
  unidad      text not null default 'unidad',
  stock       numeric(14,3) not null default 0,
  minimo      numeric(14,3) not null default 0,
  costo       numeric(14,2) not null default 0,   -- precio de compra por unidad
  proveedor   text,
  actualizado timestamptz not null default now()
);

-- Movimientos de inventario (historial: entradas, salidas y conteos)
create table if not exists public.movimientos (
  id           text primary key default gen_random_uuid()::text,
  producto_id  text not null,
  producto     text,                          -- nombre al momento del movimiento
  tipo         text not null check (tipo in ('entrada','salida','ajuste')),
  cantidad     numeric(14,3) not null default 0,
  fecha        date not null default current_date,
  antes        numeric(14,3),
  despues      numeric(14,3),
  costo        numeric(14,2),                 -- precio de compra por unidad (entradas)
  proveedor    text,
  nota         text,
  factura_id   text,
  actualizado  timestamptz not null default now()
);

-- Cierre semanal: la ganancia real que se contó en caja y banco
create table if not exists public.semanas (
  semana         date primary key,            -- lunes de la semana
  ganancia_real  numeric(14,2),
  nota           text,
  actualizado    timestamptz not null default now()
);

-- Índices para consultas por semana y fecha
create index if not exists facturas_semana_idx     on public.facturas (semana);
create index if not exists facturas_estado_idx     on public.facturas (estado);
create index if not exists gastos_semana_idx       on public.gastos (semana);
create index if not exists obligaciones_estado_idx on public.obligaciones (estado, vence);
create index if not exists movimientos_prod_idx    on public.movimientos (producto_id, fecha desc);

-- ---------------------------------------------------------------------
-- 2. Seguridad (Row Level Security)
--    Solo las personas que hayan iniciado sesión pueden leer y escribir.
--    Desactiva el registro público en Authentication para que solo
--    entren las cuentas que tú crees (ver README).
-- ---------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['ajustes','dias_cerrados','ventas','facturas','gastos','obligaciones','productos','movimientos','semanas']
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists "acceso_usuarios_autenticados" on public.%I', t);
    execute format('create policy "acceso_usuarios_autenticados" on public.%I for all to authenticated using (true) with check (true)', t);
    execute format('revoke all on public.%I from anon', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- 3. Tiempo real: que los cambios lleguen al instante a todos los
--    dispositivos abiertos.
-- ---------------------------------------------------------------------
do $$
declare t text;
begin
  foreach t in array array['ajustes','dias_cerrados','ventas','facturas','gastos','obligaciones','productos','movimientos','semanas']
  loop
    execute format('alter table public.%I replica identity full', t);
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- 4. Vista de reporte: balance por semana (para consultar en Supabase)
--    Ganancia calculada = ventas − facturas − gastos
--    Desviación = ganancia real − ganancia calculada
-- ---------------------------------------------------------------------
create or replace view public.resumen_semanal
with (security_invoker = true) as
with sem as (
  select date_trunc('week', fecha)::date as semana from public.ventas
  union select semana from public.facturas
  union select semana from public.gastos
  union select semana from public.semanas
),
v as (
  select date_trunc('week', fecha)::date as semana,
         sum(efectivo + transferencia + tarjeta + otros) as ventas,
         sum(pedidos) as pedidos,
         count(*) filter (where efectivo + transferencia + tarjeta + otros > 0) as dias_con_venta
  from public.ventas group by 1
),
f as (select semana, sum(total) as facturas from public.facturas group by 1),
g as (select semana, sum(valor) as gastos from public.gastos group by 1)
select
  sem.semana,
  (sem.semana + 6) as domingo,
  coalesce(v.ventas, 0)    as ventas,
  coalesce(v.pedidos, 0)   as pedidos,
  coalesce(v.dias_con_venta, 0) as dias_con_venta,
  coalesce(f.facturas, 0)  as facturas,
  coalesce(g.gastos, 0)    as gastos,
  coalesce(v.ventas, 0) - coalesce(f.facturas, 0) - coalesce(g.gastos, 0) as ganancia_calculada,
  s.ganancia_real,
  s.ganancia_real - (coalesce(v.ventas, 0) - coalesce(f.facturas, 0) - coalesce(g.gastos, 0)) as desviacion,
  case when coalesce(v.ventas, 0) > 0 and s.ganancia_real is not null
       then round(100 * (s.ganancia_real - (coalesce(v.ventas, 0) - coalesce(f.facturas, 0) - coalesce(g.gastos, 0))) / v.ventas, 2)
  end as desviacion_pct_ventas,
  extract(month from sem.semana + 3)::int as mes,      -- la semana cuenta en el mes de su jueves
  extract(year  from sem.semana + 3)::int as anio
from sem
left join v on v.semana = sem.semana
left join f on f.semana = sem.semana
left join g on g.semana = sem.semana
left join public.semanas s on s.semana = sem.semana
order by sem.semana desc;

grant select on public.resumen_semanal to authenticated;
revoke all on public.resumen_semanal from anon;
