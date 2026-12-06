import 'package:flutter/widgets.dart';

import '../services/remote_files_client.dart';
import '../utils/media_tags.dart';
import '../widgets/media_artifact_card.dart';
import 'surface_renderer.dart';

/// A [SurfaceFileRefBuilder] that shows a surface's file reference as the
/// chat's own file card ([MediaArtifactCard]), which fetches the file through
/// the session's gateway and opens or shares it as a `MEDIA:` reference in a
/// reply would. The path is only ever resolved by the gateway.
SurfaceFileRefBuilder mediaFileRefBuilder(
  RemoteFilesDataSource Function() filesClient,
) =>
    (context, path, kind, label) => path.trim().isEmpty
    ? null
    : MediaArtifactCard(
        key: ValueKey<String>('surface-file:$path'),
        ref: MediaTagRef(path: path.trim()),
        filesClient: filesClient,
        allowPreview: kind == 'artifact' || kind == 'image',
      );
