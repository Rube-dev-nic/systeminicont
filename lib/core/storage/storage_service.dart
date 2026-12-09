import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Servicio para manejar archivos en Supabase Storage.
///
/// Soporta: imágenes de productos, comprobantes, PDF, Excel y cualquier otro
/// tipo de archivo que se quiera subir, descargar y guardar en el teléfono.
class StorageService {
  final SupabaseClient _client = Supabase.instance.client;

  /// Nombre del bucket configurado en Supabase.
  static const bucket = 'inicont';

  /// Sube un archivo desde una ruta local al bucket.
  ///
  /// [filePath] es la ruta local del archivo en el dispositivo.
  /// [fileName] es el nombre con el que se guardará en el bucket.
  /// Devuelve la ruta del archivo subido en el bucket.
  Future<String> uploadFile({
    required String filePath,
    required String fileName,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('No se encuentra el archivo', filePath);
    }

    final bytes = await file.readAsBytes();
    return _uploadBytes(bytes: bytes, fileName: fileName);
  }

  /// Sube bytes directamente al bucket (útil para archivos generados en memoria).
  Future<String> uploadBytes({
    required Uint8List bytes,
    required String fileName,
  }) async {
    return _uploadBytes(bytes: bytes, fileName: fileName);
  }

  Future<String> _uploadBytes({
    required Uint8List bytes,
    required String fileName,
  }) async {
    await _client.storage.from(bucket).uploadBinary(
      fileName,
      bytes,
      fileOptions: const FileOptions(
        cacheControl: '3600',
        upsert: true, // permite sobrescribir si ya existe
      ),
    );
    return fileName;
  }

  /// Descarga un archivo del bucket y lo guarda en el almacenamiento local
  /// del dispositivo (carpeta de documentos de la app).
  ///
  /// Devuelve la ruta local donde quedó guardado el archivo.
  Future<String> downloadToDevice({
    required String remotePath,
    String? localFileName,
  }) async {
    final bytes = await _client.storage.from(bucket).download(remotePath);

    final dir = await getApplicationDocumentsDirectory();
    final name = localFileName ?? remotePath.split('/').last;
    final localFile = File('${dir.path}/$name');
    await localFile.writeAsBytes(bytes);

    return localFile.path;
  }

  /// Obtiene la URL pública de un archivo.
  ///
  /// Útil solo si el bucket o la carpeta está configurada como pública en Supabase.
  String getPublicUrl({
    required String path,
  }) {
    return _client.storage.from(bucket).getPublicUrl(path);
  }

  /// Obtiene una URL firmada temporal para descargar un archivo privado.
  ///
  /// [expiresIn] es el tiempo de expiración en segundos (por defecto 1 hora).
  Future<String> getDownloadUrl({
    required String path,
    int expiresIn = 3600,
  }) async {
    final url = await _client.storage.from(bucket).createSignedUrl(
      path,
      expiresIn,
    );
    return url;
  }

  /// Lista los archivos dentro de una carpeta del bucket.
  ///
  /// [path] es la carpeta dentro del bucket (ej: 'productos/' o 'comprobantes/').
  Future<List<FileObject>> listFiles({
    String path = '',
  }) async {
    return _client.storage.from(bucket).list(path: path);
  }

  /// Elimina un archivo del bucket.
  Future<void> deleteFile({
    required String path,
  }) async {
    await _client.storage.from(bucket).remove([path]);
  }
}

/// Provider de Riverpod para el servicio de almacenamiento.
final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});
