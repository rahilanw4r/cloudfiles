import '../core_models/models.dart';

/// In-memory node index. Drift persistence is a follow-up unit.
/// Tombstoned nodes are hidden from children and search results.
class CloudFilesIndex {
  final Map<String, CloudFilesNode> _byId = {};

  void addNode(CloudFilesNode node) {
    _byId[node.id] = node;
  }

  List<CloudFilesNode> childrenOf(String? parentId) {
    final children = _byId.values
        .where((n) => !n.isDeleted && n.parentId == parentId)
        .toList()
      ..sort(_byNameThenId);
    return children;
  }

  List<CloudFilesNode> searchByNamePrefix(String prefix) {
    final needle = prefix.toLowerCase();
    final hits = _byId.values
        .where((n) => !n.isDeleted && n.name.toLowerCase().startsWith(needle))
        .toList()
      ..sort(_byNameThenId);
    return hits;
  }

  int _byNameThenId(CloudFilesNode a, CloudFilesNode b) {
    final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return byName != 0 ? byName : a.id.compareTo(b.id);
  }
}
