import 'package:hive_ce/hive.dart';

import '../core/constants/app_constants.dart';
import '../features/rag/domain/document.dart';
import 'document_connections_graph.dart';

/// Hive-backed persistence wrapper around [DocumentConnectionsGraph].
///
/// Stores nodes (`n:<id>`), edges (`e:<id>`), and processed chunk markers
/// (`c:<chunkId>`) in one compact box (`rag_connections_v1`) so incremental
/// updates only touch affected keys.
class DocumentConnectionsStore {
  static const String _nodePrefix = 'n:';
  static const String _edgePrefix = 'e:';
  static const String _chunkPrefix = 'c:';

  final String boxName;
  final DocumentConnectionsGraph _graph;
  Box<Map>? _box;
  bool _initialized = false;

  DocumentConnectionsStore({
    this.boxName = AppConstants.ragConnectionsBoxName,
    int maxEdges = DocumentConnectionsGraph.defaultMaxEdges,
  }) : _graph = DocumentConnectionsGraph(maxEdges: maxEdges);

  DocumentConnectionsGraph get graph => _graph;
  int get edgeCount => _graph.edgeCount;
  int get nodeCount => _graph.nodeCount;
  bool get isFull => _graph.isFull;

  Future<void> init() async {
    if (_initialized) return;
    _box = await Hive.openBox<Map>(boxName);
    _hydrateFromBox();
    _initialized = true;
  }

  void _hydrateFromBox() {
    final box = _box;
    if (box == null) return;
    final nodes = <ConnectionNode>[];
    final edges = <ConnectionEdge>[];
    final processed = <String, String>{};

    for (final key in box.keys) {
      final raw = box.get(key);
      if (raw == null) continue;
      final map = Map<String, dynamic>.from(raw);
      final keyStr = key.toString();
      try {
        if (keyStr.startsWith(_nodePrefix)) {
          nodes.add(ConnectionNode.fromJson(map));
        } else if (keyStr.startsWith(_edgePrefix)) {
          edges.add(ConnectionEdge.fromJson(map));
        } else if (keyStr.startsWith(_chunkPrefix)) {
          final chunkId = keyStr.substring(_chunkPrefix.length);
          final docId = map['documentId'] as String?;
          if (chunkId.isNotEmpty && docId != null && docId.isNotEmpty) {
            processed[chunkId] = docId;
          }
        }
      } catch (_) {
        // Ignore malformed entries rather than breaking document search.
      }
    }
    _graph.loadFromRaw(
      nodes: nodes,
      edges: edges,
      processedChunks: processed,
    );
  }

  Future<bool> isChunkProcessed(String chunkId) async {
    await init();
    return _graph.isChunkProcessed(chunkId);
  }

  Future<AddChunkTriplesResult> addChunkTriples({
    required String documentId,
    required String chunkId,
    required List<ExtractedTriple> triples,
    DateTime? timestamp,
  }) async {
    await init();
    final result = _graph.addChunkTriples(
      documentId: documentId,
      chunkId: chunkId,
      triples: triples,
      timestamp: timestamp,
    );
    final writes = <String, Map>{
      '$_chunkPrefix$chunkId': {'documentId': documentId},
      for (final nodeId in result.touchedNodeIds)
        if (_graph.nodes[nodeId] case final node?)
          '$_nodePrefix$nodeId': node.toJson(),
      for (final edgeId in result.touchedEdgeIds)
        if (_graph.edges[edgeId] case final edge?)
          '$_edgePrefix$edgeId': edge.toJson(),
    };
    await _box!.putAll(writes);
    return result;
  }

  Future<RemoveSupportResult> removeDocument(String documentId) async {
    await init();
    final result = _graph.removeDocument(documentId);
    await _persistRemoval(result);
    return result;
  }

  Future<RemoveSupportResult> removeChunks(Iterable<String> chunkIds) async {
    await init();
    final result = _graph.removeChunks(chunkIds);
    await _persistRemoval(result);
    return result;
  }

  Future<void> _persistRemoval(RemoveSupportResult result) async {
    final deletes = <String>[
      for (final cid in result.removedChunkIds) '$_chunkPrefix$cid',
      for (final eid in result.deletedEdgeIds) '$_edgePrefix$eid',
      for (final nid in result.deletedNodeIds) '$_nodePrefix$nid',
    ];
    final updates = <String, Map>{
      for (final eid in result.updatedEdgeIds)
        if (_graph.edges[eid] case final edge?)
          '$_edgePrefix$eid': edge.toJson(),
      for (final nid in result.updatedNodeIds)
        if (_graph.nodes[nid] case final node?)
          '$_nodePrefix$nid': node.toJson(),
    };
    if (updates.isNotEmpty) await _box!.putAll(updates);
    if (deletes.isNotEmpty) await _box!.deleteAll(deletes);
  }

  Future<List<ExtractedTriple>> triplesForChunk(String chunkId) async {
    await init();
    return _graph.triplesForChunk(chunkId);
  }

  Future<GraphQueryResult> query({
    required String question,
    required List<DocumentChunk> topHits,
    Set<String>? allowedDocumentIds,
  }) async {
    await init();
    return _graph.query(
      question: question,
      topHits: topHits,
      allowedDocumentIds: allowedDocumentIds,
    );
  }

  Future<Map<String, dynamic>> exportArchive() async {
    await init();
    return _graph.toArchiveJson();
  }

  /// Restores the connections graph from [archive]. If [archive] is null or
  /// empty (for example an older backup created before connections existed),
  /// clears the store so it can be rebuilt cleanly from nothing.
  Future<void> restoreArchive(Map<String, dynamic>? archive) async {
    await init();
    final snapshot = Map<dynamic, Map>.from(_box!.toMap());
    try {
      _graph.loadFromArchiveJson(archive);
      await _box!.clear();
      final writes = <String, Map>{
        for (final entry in _graph.nodes.entries)
          '$_nodePrefix${entry.key}': entry.value.toJson(),
        for (final entry in _graph.edges.entries)
          '$_edgePrefix${entry.key}': entry.value.toJson(),
        for (final entry in _graph.chunkDocumentIds.entries)
          '$_chunkPrefix${entry.key}': {'documentId': entry.value},
      };
      if (writes.isNotEmpty) {
        await _box!.putAll(writes);
      }
    } catch (error) {
      await _box!.clear();
      await _box!.putAll(snapshot);
      _hydrateFromBox();
      throw StateError(
        'Document connections restore failed and previous state was kept: '
        '$error',
      );
    }
  }

  Future<void> clear() async {
    await init();
    _graph.clear();
    await _box!.clear();
  }
}
