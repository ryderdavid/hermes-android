import 'connection_manager.dart';

/// One directory on the gateway host, as the dashboard files router lists it.
class ServerFolderEntry {
  final String name;
  final String path;

  const ServerFolderEntry({required this.name, required this.path});
}

/// The directories inside one server folder, plus where "up" leads.
class ServerFolderListing {
  /// Absolute path of the listed directory, as the server resolved it.
  final String path;

  /// The directory above [path], or `null` when there is nowhere to go: the
  /// filesystem root, or the dashboard's locked root.
  final String? parent;

  /// Set when the dashboard is confined to one directory tree. Nothing above
  /// it can be browsed or chosen.
  final String? lockedRoot;

  /// Sub-directories only, sorted by name with hidden ones last. Files are never listed here.
  final List<ServerFolderEntry> directories;

  const ServerFolderListing({
    required this.path,
    required this.directories,
    this.parent,
    this.lockedRoot,
  });
}

/// Reads directories on the gateway host so the user can pick one.
abstract class ServerFolderSource {
  /// Lists [path], or the server's starting directory when [path] is null.
  Future<ServerFolderListing> list([String? path]);
}

/// [ServerFolderSource] over the dashboard files router (`GET /api/files`),
/// the same endpoint the Projects folder provisioner probes.
class DashboardFolderSource implements ServerFolderSource {
  final DashboardClient dashboard;

  const DashboardFolderSource(this.dashboard);

  @override
  Future<ServerFolderListing> list([String? path]) async {
    final requested = path?.trim() ?? '';
    final res = await dashboard.apiGet(
      'files',
      queryParameters: requested.isEmpty ? null : {'path': requested},
    );

    final lockedRoot = _text(res['locked_root']);
    final resolved =
        _text(res['path']) ?? (requested.isEmpty ? '/' : requested);

    final directories = <ServerFolderEntry>[];
    final entries = res['entries'];
    if (entries is List) {
      for (final entry in entries) {
        if (entry is! Map || entry['is_directory'] != true) continue;
        final entryPath = _text(entry['path']);
        if (entryPath == null) continue;
        directories.add(
          ServerFolderEntry(
            name: _text(entry['name']) ?? serverFolderName(entryPath),
            path: entryPath,
          ),
        );
      }
    }
    // Hidden (dot) folders go last: a home directory has dozens of them and
    // they would otherwise bury the folders people pick.
    directories.sort((left, right) {
      final leftHidden = left.name.startsWith('.');
      final rightHidden = right.name.startsWith('.');
      if (leftHidden != rightHidden) return leftHidden ? 1 : -1;
      return left.name.toLowerCase().compareTo(right.name.toLowerCase());
    });

    // Never trust a parent that would step above the locked root, whatever
    // the server answered.
    var parent = _text(res['parent']);
    if (lockedRoot != null &&
        (_same(resolved, lockedRoot) ||
            (parent != null && !isWithinServerFolder(parent, lockedRoot)))) {
      parent = null;
    }

    return ServerFolderListing(
      path: resolved,
      parent: parent,
      lockedRoot: lockedRoot,
      directories: directories,
    );
  }

  static String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static bool _same(String left, String right) =>
      _trimSeparators(left) == _trimSeparators(right);
}

String _trimSeparators(String path) {
  var end = path.length;
  while (end > 1 && (path[end - 1] == '/' || path[end - 1] == r'\')) {
    end--;
  }
  return path.substring(0, end);
}

/// The last segment of a server path: `/srv/code/app/` gives `app`.
///
/// Returns an empty string for a bare root such as `/`.
String serverFolderName(String path) {
  final trimmed = _trimSeparators(path.trim());
  final cut = trimmed.lastIndexOf(RegExp(r'[/\\]'));
  return cut < 0 ? trimmed : trimmed.substring(cut + 1);
}

/// Whether [path] is [root] itself or lies somewhere beneath it.
bool isWithinServerFolder(String path, String root) {
  final cleanPath = _trimSeparators(path);
  final cleanRoot = _trimSeparators(root);
  if (cleanPath == cleanRoot) return true;
  final prefix = cleanRoot.endsWith('/') || cleanRoot.endsWith(r'\')
      ? cleanRoot
      : '$cleanRoot/';
  return cleanPath.startsWith(prefix) || cleanPath.startsWith('$cleanRoot\\');
}
