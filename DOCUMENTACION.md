# Documentación de cambios — System Inicont

**Última actualización:** 13 de diciembre de 2026
**Proyecto:** `system_inicont` (Flutter + Supabase)
**Supabase:** `https://kmucgfgrzqnklhyfjmpp.supabase.co`

---

## 1. Qué es el sistema

Aplicación de inventario y punto de venta (POS) con varios usuarios por negocio.
Cada negocio es una **organización** independiente y tiene:

- Su propio dueño/administrador.
- Sus propios roles (Administrador, Cajero, Vendedor y los que se creen).
- Sus propios permisos por rol.
- Sus sucursales, bodegas, cajas, productos y ventas.

---

## 2. Flujo jerárquico implementado

```
1. Registro
   └─ El usuario elige su rol: Administrador / Cajero / Vendedor
      └─ El trigger de la base de datos crea:
         - Organización
         - Licencia de prueba (30 días)
         - Perfil
         - Roles Administrador, Cajero y Vendedor
         - Permisos de cada rol
         - Asignación del rol elegido

2. Onboarding (solo la primera vez)
   └─ Sucursal principal + Bodega principal + Caja 1

3. Panel del Administrador (menú de 3 puntos del POS)
   ├─ Usuarios del negocio → crear / editar / activar / desactivar
   └─ Roles y permisos → crear rol y marcar qué puede hacer

4. Ingreso del colaborador
   └─ Inicia sesión con el correo y contraseña que le creó el administrador
      y ve el sistema según el rol y permisos asignados
```

---

## 3. Cambios realizados (13/12/2026)

### 3.1 Registro con selección de rol
**Archivo:** `lib/features/auth/presentacion/pages/registro_page.dart`

- Se agregó un desplegable **“Rol en el negocio”** con:
  - Administrador — acceso total
  - Cajero — ventas y caja
  - Vendedor — solo ventas
- El rol seleccionado se envía a Supabase en los metadatos del registro.

### 3.2 Registro envía el rol a Supabase
**Archivo:** `lib/features/auth/data/auth_repository.dart`

- `registrar()` ahora recibe `rolSeleccionado` y lo envía como:
  ```dart
  data: {
    'nombre': nombre,
    'organizacion': negocio,
    'rol': rolSeleccionado,
  }
  ```
- Se agregaron mensajes de diagnóstico en consola para ver la respuesta de Supabase.

### 3.3 Trigger de base de datos actualizado
**Archivo de referencia:** `supabase/trigger_nuevo_usuario.sql`

- El trigger `trg_nuevo_usuario` → función `app.nuevo_usuario()` ahora:
  1. Crea organización, licencia y perfil.
  2. Crea los roles **Administrador**, **Cajero** y **Vendedor**.
  3. Asigna permisos a cada rol.
  4. Lee el rol elegido en el registro y lo asigna al usuario.
  5. Si no se elige rol, asigna **Administrador** por defecto.
- Se usó el delimitador `$func_body$` para evitar el error de SQL Editor
  `unterminated dollar-quoted string`.
- **Estado:** ejecutado y funcionando en Supabase.

### 3.4 Corrección de imports incorrectos
**Archivos corregidos:**

- `lib/features/usuarios/presentacion/pages/roles_page.dart`
- `lib/features/usuarios/presentacion/pages/usuarios_page.dart`
- `lib/features/usuarios/presentacion/pages/usuario_form_page.dart`
- `lib/features/usuarios/presentacion/pages/matriz_permisos_page.dart`

Se reemplazó el paquete inexistente:

```dart
import 'package:material_ui/material_ui.dart';   // ❌ no existe
```

por el correcto:

```dart
import 'package:flutter/material.dart';          // ✅
```

### 3.5 Botón atrás de Android
**Archivo:** `lib/core/widgets/pop_scope_wrapper.dart`

- Se creó `PopScopeWrapper` para que el botón atrás de Android navegue dentro
  de la app y no la cierre.
- Se aplicó en: login, registro, onboarding, POS, usuarios, roles,
  formulario de usuario y matriz de permisos.
- Se agregaron flechas **←** (`BackButton`) en las barras superiores de las
  pantallas secundarias.

### 3.6 Pantalla de usuarios
**Archivo:** `lib/features/usuarios/presentacion/pages/usuarios_page.dart`

- Se corrigió el método `_abrirFormulario`, que estaba fuera de la clase.
- Lista de usuarios con nombre, rol y estado (Activo/Inactivo).
- Botones para:
  - Agregar usuario (abre `/usuarios/nuevo`).
  - Editar usuario (abre `/usuarios/:id/editar`).
  - Activar / desactivar.

### 3.7 Pantalla de roles
**Archivo:** `lib/features/usuarios/presentacion/pages/roles_page.dart`

- Lista los roles de la organización con la cantidad de permisos.
- Botón **+** para crear un rol escribiendo su nombre.
- Botón para abrir la matriz de permisos de cada rol
  (`/usuarios/roles/:id/permisos`).
- Botón para eliminar roles que no sean “Administrador”.

### 3.8 Navegación
**Archivo:** `lib/core/router/app_router.dart`

- Rutas activas:
  - `/login`, `/registro`, `/onboarding`, `/pos`
  - `/usuarios`, `/usuarios/nuevo`, `/usuarios/:id/editar`
  - `/usuarios/roles`, `/usuarios/roles/:id/permisos`
- Se corrigió el uso de `state.uri.queryParameters` (GoRouter 18).

### 3.9 Creación de usuarios mediante Edge Function
**Archivo:** `lib/features/usuarios/data/usuarios_repository.dart`

- La creación de usuarios se hace invocando la función de Supabase
  `crear-usuario` (archivo local: `supabase/functions/crear-usuario/index.ts`).
- Motivo: crear cuentas en Auth requiere permisos de administrador que no
  deben estar en la app.
- **Requisito:** la función debe estar desplegada en Supabase para que
  “Agregar usuario” funcione.

### 3.10 Onboarding sin RPC
**Archivo de referencia:** `lib/features/sistema/presentacion/pages/onboarding_page.dart`

- Debido a errores de permisos (`42501`) al crear políticas/funciones, el
  onboarding inserta directamente en `sucursales`, `bodegas` y `cajas`.
- **Estado:** funciona.

---

## 4. Tablas de la base de datos usadas

| Tabla | Uso |
|-------|-----|
| `organizaciones` | Un registro por negocio |
| `perfiles` | Datos del usuario dentro de la organización |
| `licencias` | Licencia de prueba / plan |
| `roles` | Roles del negocio |
| `permisos` | Catálogo de acciones por módulo |
| `rol_permisos` | Permisos que tiene cada rol |
| `usuario_roles` | Rol asignado a cada usuario |
| `sucursales`, `bodegas`, `cajas` | Configuración del negocio |
| `productos`, `ventas`, etc. | Inventario y punto de venta |

---

## 5. Pendientes

1. **Columna `descripcion` en roles** (si aún no se ejecutó):
   ```sql
   ALTER TABLE public.roles ADD COLUMN IF NOT EXISTS descripcion text;
   ```
   Sin esto, la pantalla de roles muestra:
   `column roles.descripcion does not exist`.

2. **Desplegar la Edge Function `crear-usuario`** en Supabase
   (con `SUPABASE_URL` y `SUPABASE_SERVICE_ROLE_KEY` configurados).

3. **Probar el flujo completo:**
   - Registrar administrador → onboarding.
   - Crear rol personalizado (ej. “Supervisor”) con permisos.
   - Crear colaborador con ese rol.
   - Cerrar sesión, entrar como colaborador y verificar restricciones.

4. **Pendiente de otro alcance:**
   - Descarga de PDF/Excel al teléfono.
   - Revisión de `storage_service.dart` (bucket `inicont`).

---

## 6. Cómo ejecutar la app

```bash
flutter clean
flutter pub get
flutter run --dart-define-from-file=env.json
```

---

## 7. Archivos clave

```
lib/
├─ core/
│  ├─ router/app_router.dart
│  ├─ router/rutas.dart
│  ├─ widgets/pop_scope_wrapper.dart
│  └─ errors/manejo_errores.dart
├─ features/
│  ├─ auth/
│  │  ├─ data/auth_repository.dart
│  │  └─ presentacion/pages/registro_page.dart
│  ├─ sistema/
│  │  ├─ presentacion/pages/onboarding_page.dart
│  │  └─ widgets/puerta_negocio.dart
│  ├─ usuarios/
│  │  ├─ data/usuarios_repository.dart
│  │  ├─ data/roles_repository.dart
│  │  └─ presentacion/pages/
│  │     ├─ usuarios_page.dart
│  │     ├─ usuario_form_page.dart
│  │     ├─ roles_page.dart
│  │     └─ matriz_permisos_page.dart
│  └─ ventas/presentacion/pages/pos_page.dart
└─ supabase/
   ├─ trigger_nuevo_usuario.sql
   └─ functions/crear-usuario/index.ts
```
