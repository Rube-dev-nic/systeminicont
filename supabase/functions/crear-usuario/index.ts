import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function text(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return jsonResponse(405, { error: "Método no permitido" });
  }

  const authorization = request.headers.get("Authorization");
  const accessToken = authorization?.match(/^Bearer\s+(.+)$/i)?.[1];
  if (!accessToken) {
    return jsonResponse(401, { error: "Inicia sesión para continuar" });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) {
    console.error("Falta configurar SUPABASE_URL o SUPABASE_SERVICE_ROLE_KEY");
    return jsonResponse(500, { error: "El servicio de usuarios no está configurado" });
  }

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { data: authData, error: authError } = await admin.auth.getUser(
    accessToken,
  );
  if (authError || !authData.user) {
    return jsonResponse(401, { error: "La sesión no es válida" });
  }

  let payload: Record<string, unknown>;
  try {
    const body: unknown = await request.json();
    if (typeof body !== "object" || body === null || Array.isArray(body)) {
      return jsonResponse(400, { error: "Solicitud no válida" });
    }
    payload = body as Record<string, unknown>;
  } catch {
    return jsonResponse(400, { error: "El cuerpo de la solicitud no es JSON válido" });
  }

  const nombre = text(payload.nombre);
  const correo = text(payload.correo).toLowerCase();
  const clave = typeof payload.clave === "string" ? payload.clave : "";
  const rolId = text(payload.rolId);
  const telefono = text(payload.telefono) || null;
  const sucursalId = text(payload.sucursalId) || null;

  if (!nombre || !correo || !rolId || clave.length < 8) {
    return jsonResponse(400, {
      error: "Completa nombre, correo, rol y una contraseña de al menos 8 caracteres",
    });
  }

  const { data: perfilAdmin, error: perfilAdminError } = await admin
    .from("perfiles")
    .select("organizacion_id, activo")
    .eq("id", authData.user.id)
    .maybeSingle();
  if (perfilAdminError) {
    console.error("No se pudo consultar el perfil del administrador", perfilAdminError);
    return jsonResponse(500, { error: "No se pudo validar la organización" });
  }
  if (!perfilAdmin || !perfilAdmin.activo) {
    return jsonResponse(403, { error: "No tienes acceso a esta organización" });
  }
  const organizacionId = text(perfilAdmin.organizacion_id);
  if (!organizacionId) {
    return jsonResponse(403, { error: "No tienes una organización activa" });
  }

  const { data: rolesAdmin, error: rolesAdminError } = await admin
    .from("usuario_roles")
    .select("rol_id")
    .eq("usuario_id", authData.user.id)
    .eq("organizacion_id", organizacionId);
  if (rolesAdminError) {
    console.error("No se pudieron consultar los roles del administrador", rolesAdminError);
    return jsonResponse(500, { error: "No se pudieron validar tus permisos" });
  }

  const roleIds = [...new Set((rolesAdmin ?? []).map((row) => row.rol_id as string))];
  if (roleIds.length === 0) {
    return jsonResponse(403, { error: "No tienes permiso para crear usuarios" });
  }

  const { data: rolePermissions, error: rolePermissionsError } = await admin
    .from("rol_permisos")
    .select("permiso_id")
    .eq("organizacion_id", organizacionId)
    .in("rol_id", roleIds);
  if (rolePermissionsError) {
    console.error("No se pudieron consultar los permisos del administrador", rolePermissionsError);
    return jsonResponse(500, { error: "No se pudieron validar tus permisos" });
  }

  const permissionIds = [
    ...new Set((rolePermissions ?? []).map((row) => row.permiso_id as string)),
  ];
  if (permissionIds.length === 0) {
    return jsonResponse(403, { error: "No tienes permiso para crear usuarios" });
  }
  const { data: createPermission, error: createPermissionError } = await admin
    .from("permisos")
    .select("id")
    .in("id", permissionIds)
    .eq("modulo", "usuarios")
    .eq("accion", "crear")
    .limit(1);
  if (createPermissionError) {
    console.error("No se pudo validar el permiso usuarios/crear", createPermissionError);
    return jsonResponse(500, { error: "No se pudieron validar tus permisos" });
  }
  if (!createPermission?.length) {
    return jsonResponse(403, { error: "No tienes permiso para crear usuarios" });
  }

  const { data: rol, error: rolError } = await admin
    .from("roles")
    .select("id")
    .eq("id", rolId)
    .eq("organizacion_id", organizacionId)
    .maybeSingle();
  if (rolError) {
    console.error("No se pudo validar el rol solicitado", rolError);
    return jsonResponse(500, { error: "No se pudo validar el rol seleccionado" });
  }
  if (!rol) {
    return jsonResponse(400, { error: "El rol no pertenece a tu organización" });
  }

  if (sucursalId) {
    const { data: sucursal, error: sucursalError } = await admin
      .from("sucursales")
      .select("id")
      .eq("id", sucursalId)
      .eq("organizacion_id", organizacionId)
      .maybeSingle();
    if (sucursalError || !sucursal) {
      if (sucursalError) console.error("No se pudo validar la sucursal", sucursalError);
      return jsonResponse(400, { error: "La sucursal no pertenece a tu organización" });
    }
  }

  const { data: created, error: createUserError } = await admin.auth.admin
    .createUser({
      email: correo,
      password: clave,
      email_confirm: true,
      user_metadata: { nombre },
      app_metadata: { organizacion_id: organizacionId },
    });
  if (createUserError || !created.user) {
    if (createUserError) console.error("No se pudo crear el usuario", createUserError);
    return jsonResponse(400, {
      error: createUserError?.message ?? "No se pudo crear la cuenta",
    });
  }

  try {
    const { data: perfilNuevo, error: perfilNuevoError } = await admin
      .from("perfiles")
      .select("id")
      .eq("id", created.user.id)
      .eq("organizacion_id", organizacionId)
      .maybeSingle();
    if (perfilNuevoError) throw perfilNuevoError;
    if (!perfilNuevo) {
      throw new Error("El trigger trg_nuevo_usuario no creó el perfil del usuario");
    }

    const { error: updateProfileError } = await admin
      .from("perfiles")
      .update({ telefono })
      .eq("id", created.user.id)
      .eq("organizacion_id", organizacionId);
    if (updateProfileError) throw updateProfileError;

    const { error: assignRoleError } = await admin.from("usuario_roles").insert({
      organizacion_id: organizacionId,
      usuario_id: created.user.id,
      rol_id: rolId,
      sucursal_id: sucursalId,
    });
    if (assignRoleError) throw assignRoleError;
  } catch (error) {
    const { error: deleteUserError } = await admin.auth.admin.deleteUser(
      created.user.id,
    );
    if (deleteUserError) {
      console.error("No se pudo limpiar la cuenta incompleta", deleteUserError);
    }
    console.error("No se pudo completar el alta del usuario", error);
    return jsonResponse(500, { error: "No se pudo asignar el perfil y rol del usuario" });
  }

  return jsonResponse(201, { userId: created.user.id });
});
