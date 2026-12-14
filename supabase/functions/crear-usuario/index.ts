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

  const accion = text(payload.accion) || "crear";
  if (!["crear", "obtener", "actualizar"].includes(accion)) {
    return jsonResponse(400, { error: "Acción no válida" });
  }

  const usuarioId = text(payload.usuarioId);
  const nombre = text(payload.nombre);
  const correo = text(payload.correo).toLowerCase();
  const clave = typeof payload.clave === "string" ? payload.clave : "";
  const rolId = text(payload.rolId);
  const telefono = text(payload.telefono) || null;
  const sucursalId = text(payload.sucursalId) || null;

  if (accion === "crear" && (!nombre || !correo || !rolId || clave.length < 8)) {
    return jsonResponse(400, {
      error: "Completa nombre, correo, rol y una contraseña de al menos 8 caracteres",
    });
  }
  if (accion !== "crear" && !usuarioId) {
    return jsonResponse(400, { error: "Falta el identificador del usuario" });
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
    return jsonResponse(403, { error: "No tienes permisos para gestionar usuarios" });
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
    return jsonResponse(403, { error: "No tienes permisos para gestionar usuarios" });
  }
  const accionPermiso = accion === "crear" ? "crear" : "editar";
  const { data: createPermission, error: createPermissionError } = await admin
    .from("permisos")
    .select("id")
    .in("id", permissionIds)
    .eq("modulo", "usuarios")
    .eq("accion", accionPermiso)
    .limit(1);
  if (createPermissionError) {
    console.error(
      `No se pudo validar el permiso usuarios/${accionPermiso}`,
      createPermissionError,
    );
    return jsonResponse(500, { error: "No se pudieron validar tus permisos" });
  }
  if (!createPermission?.length) {
    return jsonResponse(403, {
      error: `No tienes permiso para ${accionPermiso} usuarios`,
    });
  }

  if (accion === "obtener") {
    const { data: perfilObjetivo, error: perfilObjetivoError } = await admin
      .from("perfiles")
      .select("id")
      .eq("id", usuarioId)
      .eq("organizacion_id", organizacionId)
      .maybeSingle();
    if (perfilObjetivoError) {
      console.error("No se pudo validar el usuario solicitado", perfilObjetivoError);
      return jsonResponse(500, { error: "No se pudo consultar el usuario" });
    }
    if (!perfilObjetivo) {
      return jsonResponse(404, {
        error: "Usuario no encontrado en esta organización",
      });
    }

    const { data: authUser, error: authUserError } = await admin.auth.admin
      .getUserById(usuarioId);
    if (authUserError || !authUser.user) {
      console.error("No se pudo consultar el correo del usuario", authUserError);
      return jsonResponse(500, {
        error: "No se pudo consultar el correo del usuario",
      });
    }

    return jsonResponse(200, { correo: authUser.user.email ?? "" });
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

  if (accion === "actualizar") {
    if (!nombre || !correo || !rolId) {
      return jsonResponse(400, {
        error: "Completa nombre, correo y rol",
      });
    }

    const { data: perfilObjetivo, error: perfilObjetivoError } = await admin
      .from("perfiles")
      .select("id")
      .eq("id", usuarioId)
      .eq("organizacion_id", organizacionId)
      .maybeSingle();
    if (perfilObjetivoError) {
      console.error("No se pudo validar el usuario solicitado", perfilObjetivoError);
      return jsonResponse(500, { error: "No se pudo validar el usuario" });
    }
    if (!perfilObjetivo) {
      return jsonResponse(404, {
        error: "Usuario no encontrado en esta organización",
      });
    }

    const { data: authUser, error: authUserError } = await admin.auth.admin
      .getUserById(usuarioId);
    if (authUserError || !authUser.user) {
      console.error("No se pudo consultar el usuario de Auth", authUserError);
      return jsonResponse(500, { error: "No se pudo actualizar el correo" });
    }

    const { error: updateAuthError } = await admin.auth.admin.updateUserById(
      usuarioId,
      {
        email: correo,
        email_confirm: true,
        user_metadata: {
          ...authUser.user.user_metadata,
          nombre,
        },
      },
    );
    if (updateAuthError) {
      console.error("No se pudo actualizar el correo en Auth", updateAuthError);
      return jsonResponse(400, { error: updateAuthError.message });
    }

    const { error: profileUpdateError } = await admin
      .from("perfiles")
      .update({ nombre, telefono })
      .eq("id", usuarioId)
      .eq("organizacion_id", organizacionId);
    if (profileUpdateError) {
      console.error("No se pudo actualizar el perfil", profileUpdateError);
      return jsonResponse(500, {
        error: "No se pudo actualizar el perfil del usuario",
      });
    }

    const { error: deleteRolesError } = await admin
      .from("usuario_roles")
      .delete()
      .eq("usuario_id", usuarioId)
      .eq("organizacion_id", organizacionId);
    if (deleteRolesError) {
      console.error("No se pudo actualizar el rol del usuario", deleteRolesError);
      return jsonResponse(500, { error: "No se pudo actualizar el rol del usuario" });
    }

    const { error: assignRoleError } = await admin.from("usuario_roles").insert({
      organizacion_id: organizacionId,
      usuario_id: usuarioId,
      rol_id: rolId,
      sucursal_id: sucursalId,
    });
    if (assignRoleError) {
      console.error("No se pudo asignar el nuevo rol", assignRoleError);
      return jsonResponse(500, { error: "No se pudo asignar el nuevo rol" });
    }

    return jsonResponse(200, { userId: usuarioId });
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
      .select("id, organizacion_id")
      .eq("id", created.user.id)
      .maybeSingle();
    if (perfilNuevoError) throw perfilNuevoError;
    if (perfilNuevo && perfilNuevo.organizacion_id !== organizacionId) {
      const organizacionAnterior = text(perfilNuevo.organizacion_id);
      if (!organizacionAnterior) {
        throw new Error("El perfil nuevo no tiene una organización válida");
      }

      const { error: deleteRolesError } = await admin
        .from("usuario_roles")
        .delete()
        .eq("usuario_id", created.user.id)
        .eq("organizacion_id", organizacionAnterior);
      if (deleteRolesError) throw deleteRolesError;

      const { data: perfilReasignado, error: moveProfileError } = await admin
        .from("perfiles")
        .update({
          organizacion_id: organizacionId,
          nombre,
          telefono,
        })
        .eq("id", created.user.id)
        .eq("organizacion_id", organizacionAnterior)
        .select("id")
        .maybeSingle();
      if (moveProfileError) throw moveProfileError;
      if (!perfilReasignado) {
        throw new Error("No se pudo mover el perfil a la organización correcta");
      }

      const { error: metadataError } = await admin.auth.admin.updateUserById(
        created.user.id,
        {
          app_metadata: {
            ...created.user.app_metadata,
            organizacion_id: organizacionId,
          },
        },
      );
      if (metadataError) throw metadataError;
      console.warn(
        "El perfil del usuario fue corregido a la organización del administrador",
      );
    } else if (perfilNuevo) {
      const { error: updateProfileError } = await admin
        .from("perfiles")
        .update({ telefono })
        .eq("id", created.user.id)
        .eq("organizacion_id", organizacionId);
      if (updateProfileError) throw updateProfileError;
    } else {
      console.warn("El trigger no creó el perfil; se insertará desde la función");
      const { error: insertProfileError } = await admin.from("perfiles").insert({
        id: created.user.id,
        organizacion_id: organizacionId,
        nombre,
        telefono,
      });
      if (insertProfileError) throw insertProfileError;
    }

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
