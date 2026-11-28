# Caja La 53 · Comidas Rápidas

Aplicación web para llevar las cuentas del negocio: ventas por día, facturas y gastos por semana, ganancia calculada contra ganancia real, obligaciones, inventario con precio de compra y cierre de mes. Abre jueves a domingo y festivos de Colombia (calculados automáticamente).

- **Base de datos:** Supabase (PostgreSQL), con actualización en tiempo real entre dispositivos.
- **Publicación:** GitHub Pages (gratis). No necesita servidor ni instalar nada.
- **Acceso:** con correo y contraseña. Solo entran las cuentas que tú crees.

## Archivos

| Archivo | Para qué sirve |
|---|---|
| `index.html` | La aplicación completa |
| `config.js` | Aquí van la URL y la clave pública de tu proyecto de Supabase |
| `schema.sql` | Crea las tablas, la seguridad y el tiempo real en Supabase |
| `manifest.webmanifest`, `icon-192.png`, `icon-512.png`, `logo.webp` | Logo e íconos para instalarla como app en el celular |

---

## Paso 1 · Crear la base de datos en Supabase

1. Entra a [supabase.com](https://supabase.com), crea una cuenta y luego **New project**. Ponle un nombre (por ejemplo `caja-la-53`), una contraseña de base de datos (guárdala) y la región más cercana (por ejemplo *South America (São Paulo)*).
2. Cuando el proyecto esté listo, abre **SQL Editor → New query**.
3. Copia todo el contenido de `schema.sql`, pégalo y presiona **Run**. Debe decir *Success*.
4. En **Table Editor** verás las tablas: `ventas`, `facturas`, `gastos`, `obligaciones`, `productos`, `movimientos`, `semanas`, `dias_cerrados` y `ajustes`.

## Paso 2 · Crear tu usuario y cerrar el registro público

1. Ve a **Authentication → Sign In / Providers** (o *Authentication → Settings*) y **desactiva "Allow new users to sign up"**. Así nadie más puede crearse una cuenta aunque encuentre la página.
2. Ve a **Authentication → Users → Add user → Create new user**. Escribe tu correo y una contraseña, y marca **Auto Confirm User**.
3. Repite el punto 2 para cada persona que vaya a usar la app (por ejemplo, quien maneja la caja).

## Paso 3 · Conectar la app con Supabase

1. En Supabase abre **Project Settings → API** (puede aparecer como *Data API* o *API Keys*).
2. Copia el **Project URL** y la clave **anon public** (o **publishable key**).
3. Abre `config.js` y pégalos:

```js
window.APP_CONFIG = {
  SUPABASE_URL: 'https://TU-PROYECTO.supabase.co',
  SUPABASE_ANON_KEY: 'eyJhbGciOi...'
};
```

> La clave *anon/publishable* es pública por diseño y puede quedar en GitHub. Los datos están protegidos porque hay que iniciar sesión y por las reglas de seguridad (RLS) del esquema. **Nunca** pongas la clave `service_role` ni la *secret key*.

## Paso 4 · Publicar en GitHub Pages

1. En [github.com](https://github.com) crea un repositorio nuevo, por ejemplo `caja-la-53`.
2. Sube los 8 archivos de esta carpeta (botón **Add file → Upload files**, selecciónalos todos) y presiona **Commit changes**. No hay subcarpetas.
3. Ve a **Settings → Pages**. En *Build and deployment* elige **Deploy from a branch**, rama **main** y carpeta **/ (root)**. Guarda.
4. En uno o dos minutos la app queda en `https://TU-USUARIO.github.io/caja-la-53/`.
5. De vuelta en Supabase, en **Authentication → URL Configuration**, pon esa dirección en **Site URL** y agrégala en **Redirect URLs**. Así funciona el enlace de "Olvidé mi contraseña".

## Paso 5 · Pasar los datos que ya tenías

Si ya registraste información en la versión anterior:

1. Abre la versión anterior → **Ajustes → Copiar respaldo**.
2. Abre la nueva app, inicia sesión → **Ajustes → Restaurar respaldo**, pega el texto y confirma.

## Usarla en el celular

Abre la dirección de GitHub Pages en el celular, inicia sesión y elige **Agregar a pantalla de inicio** (en iPhone, desde el botón de compartir de Safari; en Android, desde el menú ⋮ de Chrome). Queda con el ícono de La 53 y abre a pantalla completa.

El indicador junto al nombre del negocio muestra el estado: **● En vivo** (sincronizando), **● Reconectando…** (sin internet por un momento) o **● Solo este equipo** (falta configurar `config.js`).

---

## Cómo calcula la app

- Cada **semana** va de lunes a domingo y cuenta en el mes en que cae su jueves.
- **Ganancia calculada** = ventas de la semana − facturas de la semana − gastos de la semana.
- **Ganancia real** = la que cuentas al cerrar la semana (caja + Nequi/banco − lo que había al empezar).
- **Desviación** = real − calculada, como porcentaje de las ventas: hasta 2 % es control preciso, hasta 5 % moderada y más de 5 % hay que revisar.
- Al pagar una **obligación** se registra el gasto automáticamente y, si es mensual, se crea la del mes siguiente.

En Supabase también puedes consultar la vista **`resumen_semanal`** (Table Editor o SQL Editor) con ventas, facturas, gastos, ganancia calculada, real y desviación de cada semana:

```sql
select * from resumen_semanal where anio = 2026 and mes = 11;
```

## Buenas prácticas

- El plan gratuito de Supabase puede pausar proyectos que pasan muchos días sin uso. Si usas la app cada semana no debería pasar; si pasa, se reactiva desde el panel de Supabase.
- Cada mes, haz **Ajustes → Copiar respaldo** y guárdalo en tu correo como copia extra.
- Si cambias algo en `index.html`, súbelo de nuevo a GitHub y GitHub Pages se actualiza solo en un par de minutos.
