import '../features/rag/domain/document.dart';

/// One triple parsed from a chunk and verified against the chunk text.
class ExtractedTriple {
  final String subject;
  final String relation;
  final String object;

  const ExtractedTriple({
    required this.subject,
    required this.relation,
    required this.object,
  });

  @override
  bool operator ==(Object other) =>
      other is ExtractedTriple &&
      other.subject == subject &&
      other.relation == relation &&
      other.object == object;

  @override
  int get hashCode => Object.hash(subject, relation, object);

  @override
  String toString() => '$subject | $relation | $object';
}

/// A normalised entity node in [DocumentConnectionsGraph].
class ConnectionNode {
  final String id;
  final String label;
  final Set<String> aliases;
  final Set<String> chunkIds;

  ConnectionNode({
    required this.id,
    required this.label,
    Set<String>? aliases,
    Set<String>? chunkIds,
  })  : aliases = aliases ?? {label},
        chunkIds = chunkIds ?? <String>{};

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'aliases': aliases.toList(growable: false)..sort(),
        'chunkIds': chunkIds.toList(growable: false)..sort(),
      };

  factory ConnectionNode.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final label = json['label'] as String? ?? id;
    final aliases = (json['aliases'] as List? ?? const [])
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .toSet();
    if (aliases.isEmpty) aliases.add(label);
    final chunkIds = (json['chunkIds'] as List? ?? const [])
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .toSet();
    return ConnectionNode(
      id: id,
      label: label,
      aliases: aliases,
      chunkIds: chunkIds,
    );
  }
}

/// A directed relation edge backed by one or more source chunk IDs.
class ConnectionEdge {
  final String id;
  final String sourceId;
  final String targetId;
  final String relation;
  final Set<String> chunkIds;
  final DateTime createdAt;

  ConnectionEdge({
    required this.id,
    required this.sourceId,
    required this.targetId,
    required this.relation,
    Set<String>? chunkIds,
    DateTime? createdAt,
  })  : chunkIds = chunkIds ?? <String>{},
        createdAt = (createdAt ?? DateTime.now()).toUtc();

  String otherEnd(String nodeId) => nodeId == sourceId ? targetId : sourceId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceId': sourceId,
        'targetId': targetId,
        'relation': relation,
        'chunkIds': chunkIds.toList(growable: false)..sort(),
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory ConnectionEdge.fromJson(Map<String, dynamic> json) => ConnectionEdge(
        id: json['id'] as String,
        sourceId: json['sourceId'] as String,
        targetId: json['targetId'] as String,
        relation: json['relation'] as String,
        chunkIds: (json['chunkIds'] as List? ?? const [])
            .whereType<String>()
            .where((s) => s.isNotEmpty)
            .toSet(),
        createdAt: json['createdAt'] is String
            ? DateTime.tryParse(json['createdAt'] as String)
            : null,
      );
}

/// A human-readable connection fact selected at query time.
class ConnectionFact {
  final String subject;
  final String relation;
  final String object;
  final Set<String> chunkIds;

  const ConnectionFact({
    required this.subject,
    required this.relation,
    required this.object,
    required this.chunkIds,
  });

  String get displayText => '$subject — $relation — $object';

  @override
  String toString() => displayText;
}

/// Result of adding extracted triples for one chunk.
class AddChunkTriplesResult {
  final int addedEdges;
  final int reinforcedEdges;
  final bool hitLimit;
  final Set<String> touchedNodeIds;
  final Set<String> touchedEdgeIds;

  const AddChunkTriplesResult({
    required this.addedEdges,
    required this.reinforcedEdges,
    required this.hitLimit,
    required this.touchedNodeIds,
    required this.touchedEdgeIds,
  });
}

/// Result of removing chunks or a document from the graph.
class RemoveSupportResult {
  final Set<String> removedChunkIds;
  final Set<String> updatedEdgeIds;
  final Set<String> deletedEdgeIds;
  final Set<String> updatedNodeIds;
  final Set<String> deletedNodeIds;

  const RemoveSupportResult({
    required this.removedChunkIds,
    required this.updatedEdgeIds,
    required this.deletedEdgeIds,
    required this.updatedNodeIds,
    required this.deletedNodeIds,
  });
}

/// Query-time graph walk result. Contains no model calls.
class GraphQueryResult {
  final List<ConnectionFact> facts;
  final List<String> supportingChunkIds;

  const GraphQueryResult({
    required this.facts,
    required this.supportingChunkIds,
  });

  static const empty = GraphQueryResult(
    facts: [],
    supportingChunkIds: [],
  );

  bool get isEmpty => facts.isEmpty;
  bool get isNotEmpty => facts.isNotEmpty;
}

/// Pure-Dart document connections graph inspired by LightRAG's chunk-backed
/// provenance model.
///
/// Every node and edge keeps the IDs of the chunks that support it, so adding
/// a document never rebuilds the graph and deleting or re-indexing a document
/// removes only what no other chunk supports. Performs zero model calls.
class DocumentConnectionsGraph {
  static const int defaultMaxEdges = 20000;
  static const int maxHubEdges = 50;
  static const int maxFactsPerQuery = 6;
  static const int maxWalkHops = 2;
  static const int maxTriplesPerChunk = 8;
  static const int minEntityLength = 2;
  static const int maxEntityLength = 80;

  final int maxEdges;
  final Map<String, ConnectionNode> _nodes = {};
  final Map<String, ConnectionEdge> _edges = {};
  final Set<String> _processedChunkIds = {};
  final Map<String, String> _chunkDocumentIds = {};

  DocumentConnectionsGraph({this.maxEdges = defaultMaxEdges});

  int get nodeCount => _nodes.length;
  int get edgeCount => _edges.length;
  bool get isFull => _edges.length >= maxEdges;

  Map<String, ConnectionNode> get nodes => Map.unmodifiable(_nodes);
  Map<String, ConnectionEdge> get edges => Map.unmodifiable(_edges);
  Set<String> get processedChunkIds => Set.unmodifiable(_processedChunkIds);
  Map<String, String> get chunkDocumentIds =>
      Map.unmodifiable(_chunkDocumentIds);

  bool isChunkProcessed(String chunkId) => _processedChunkIds.contains(chunkId);

  /// Normalises an entity name for node keying:
  /// lowercases, collapses whitespace, trims leading English articles
  /// (`the`, `a`, `an`), and strips simple English plural suffixes.
  static String normalizeEntityName(String raw) {
    var text = raw.trim().toLowerCase();
    text = text.replaceAll(
        RegExp(r'^[\s"\x27`(\[{.,;:]+|[\s"\x27`)\]}.,;:]+$'), '');
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    text = text.replaceFirst(RegExp(r'^(?:the|a|an)\s+'), '');
    text = text.trim();
    if (text.isEmpty) return '';

    final words = text.split(' ');
    words[words.length - 1] = _singularizeWord(words.last);
    return words.where((w) => w.isNotEmpty).join(' ').trim();
  }

  static String _singularizeWord(String word) {
    if (word.length <= 3) return word;
    if (word.endsWith('ies') && word.length > 4) {
      return '${word.substring(0, word.length - 3)}y';
    }
    if (word.length > 4 &&
        (word.endsWith('ches') ||
            word.endsWith('shes') ||
            word.endsWith('xes') ||
            word.endsWith('zes') ||
            word.endsWith('sses'))) {
      return word.substring(0, word.length - 2);
    }
    if (word.endsWith('s') &&
        !word.endsWith('ss') &&
        !word.endsWith('us') &&
        !word.endsWith('is')) {
      return word.substring(0, word.length - 1);
    }
    return word;
  }

  static String _normalizeRelation(String raw) =>
      raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static String edgeKey(String sourceId, String relation, String targetId) =>
      '$sourceId|${_normalizeRelation(relation)}|$targetId';

  static String _cleanField(String raw) {
    var cleaned = raw.trim();
    // Strip markdown bold/code wrappers or quotes around fields.
    cleaned =
        cleaned.replaceAll(RegExp(r'^[*_`"\x27]+|[*_`"\x27]+$'), '').trim();
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ');
    return cleaned;
  }

  /// Chinese and Japanese have no spaces between words, and Korean attaches
  /// particles to them, so a whole-word match would never succeed.
  static final RegExp _noWordSpaces = RegExp(
    r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Hangul}]',
    unicode: true,
  );

  /// Checks whether [entity] appears in [chunkText] (case-insensitive, whole
  /// words) and has length 2..80 characters.
  static bool entityOccursInText(String entity, String chunkText) {
    final trimmed = entity.trim();
    if (trimmed.length < minEntityLength || trimmed.length > maxEntityLength) {
      return false;
    }
    if (chunkText.isEmpty) return false;
    if (_noWordSpaces.hasMatch(trimmed)) {
      return chunkText.toLowerCase().contains(trimmed.toLowerCase());
    }
    final parts = trimmed.split(RegExp(r'\s+')).map(RegExp.escape).join(r'\s+');
    final pattern = RegExp(
      '(?<![\\p{L}\\p{N}_])$parts(?![\\p{L}\\p{N}_])',
      caseSensitive: false,
      unicode: true,
    );
    return pattern.hasMatch(chunkText);
  }

  /// Leniently parses up to [maxTriplesPerChunk] `subject | relation | object`
  /// lines from model output, keeping ONLY triples whose subject and object
  /// are 2..80 chars and occur as whole words (case-insensitive) in [chunkText].
  static List<ExtractedTriple> parseTriples(
    String rawOutput, {
    required String chunkText,
    int maxLines = maxTriplesPerChunk,
  }) {
    if (rawOutput.trim().isEmpty || chunkText.trim().isEmpty) {
      return const [];
    }
    final stripped = rawOutput
        .replaceAll(
          RegExp(
            r'<(think|thought|thinking)>[\s\S]*?(?:</\1>|$)',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'```[^\n]*\n?'), '');

    final results = <ExtractedTriple>[];
    final seenKeys = <String>{};

    for (final rawLine in stripped.split(RegExp(r'\r?\n'))) {
      if (results.length >= maxLines) break;
      var line = rawLine.trim();
      if (line.isEmpty || !line.contains('|')) continue;

      // Strip leading list markers like "- ", "* ", "• ", "1. ", "1) ".
      line = line.replaceFirst(RegExp(r'^(?:[-*•]+|\d+[.)])\s*'), '').trim();
      if (line.startsWith('|')) line = line.substring(1);
      if (line.endsWith('|')) line = line.substring(0, line.length - 1);

      final parts = line.split('|');
      if (parts.length < 3) continue;

      final subject = _cleanField(parts[0]);
      final relation = _cleanField(parts[1]);
      final object = _cleanField(
        parts.length == 3 ? parts[2] : parts.sublist(2).join(' '),
      );

      if (subject.length < minEntityLength ||
          subject.length > maxEntityLength ||
          object.length < minEntityLength ||
          object.length > maxEntityLength ||
          relation.isEmpty ||
          relation.length > maxEntityLength) {
        continue;
      }

      // Skip markdown table headers / dividers.
      if (subject.toLowerCase() == 'subject' &&
          relation.toLowerCase() == 'relation' &&
          object.toLowerCase() == 'object') {
        continue;
      }
      if (RegExp(r'^[-:]+$').hasMatch(subject) ||
          RegExp(r'^[-:]+$').hasMatch(relation)) {
        continue;
      }

      final srcId = normalizeEntityName(subject);
      final tgtId = normalizeEntityName(object);
      if (srcId.isEmpty || tgtId.isEmpty || srcId == tgtId) continue;

      if (!entityOccursInText(subject, chunkText) ||
          !entityOccursInText(object, chunkText)) {
        continue;
      }

      final key = edgeKey(srcId, relation, tgtId);
      if (seenKeys.add(key)) {
        results.add(
          ExtractedTriple(
            subject: subject,
            relation: relation,
            object: object,
          ),
        );
      }
    }
    return results;
  }

  /// Adds extracted [triples] for [chunkId] belonging to [documentId].
  /// Marks [chunkId] processed even when [triples] is empty so resumable
  /// extraction does not re-process it.
  AddChunkTriplesResult addChunkTriples({
    required String documentId,
    required String chunkId,
    required List<ExtractedTriple> triples,
    DateTime? timestamp,
  }) {
    _chunkDocumentIds[chunkId] = documentId;
    _processedChunkIds.add(chunkId);

    var added = 0;
    var reinforced = 0;
    var hitLimit = false;
    final touchedNodes = <String>{};
    final touchedEdges = <String>{};
    final now = (timestamp ?? DateTime.now()).toUtc();

    for (final triple in triples) {
      final srcId = normalizeEntityName(triple.subject);
      final tgtId = normalizeEntityName(triple.object);
      if (srcId.isEmpty || tgtId.isEmpty || srcId == tgtId) continue;

      final key = edgeKey(srcId, triple.relation, tgtId);
      final existingEdge = _edges[key];
      if (existingEdge != null) {
        existingEdge.chunkIds.add(chunkId);
        _touchNode(srcId, triple.subject, chunkId);
        _touchNode(tgtId, triple.object, chunkId);
        touchedNodes
          ..add(srcId)
          ..add(tgtId);
        touchedEdges.add(key);
        reinforced++;
        continue;
      }

      if (_edges.length >= maxEdges) {
        // Limit reached: oldest documents keep their edges.
        hitLimit = true;
        continue;
      }

      _touchNode(srcId, triple.subject, chunkId);
      _touchNode(tgtId, triple.object, chunkId);
      _edges[key] = ConnectionEdge(
        id: key,
        sourceId: srcId,
        targetId: tgtId,
        relation: triple.relation.trim(),
        chunkIds: {chunkId},
        createdAt: now,
      );
      touchedNodes
        ..add(srcId)
        ..add(tgtId);
      touchedEdges.add(key);
      added++;
    }

    return AddChunkTriplesResult(
      addedEdges: added,
      reinforcedEdges: reinforced,
      hitLimit: hitLimit || isFull,
      touchedNodeIds: touchedNodes,
      touchedEdgeIds: touchedEdges,
    );
  }

  void _touchNode(String id, String surface, String chunkId) {
    final existing = _nodes[id];
    if (existing != null) {
      existing.aliases.add(surface.trim());
      existing.chunkIds.add(chunkId);
    } else {
      _nodes[id] = ConnectionNode(
        id: id,
        label: surface.trim(),
        aliases: {surface.trim()},
        chunkIds: {chunkId},
      );
    }
  }

  /// Removes all support from [documentId] and prunes edges and nodes with no
  /// remaining support.
  RemoveSupportResult removeDocument(String documentId) {
    final chunkIds = <String>{
      for (final entry in _chunkDocumentIds.entries)
        if (entry.value == documentId) entry.key,
    };
    return removeChunks(chunkIds);
  }

  /// Removes support from [chunkIds] and prunes edges and nodes with no
  /// remaining support.
  RemoveSupportResult removeChunks(Iterable<String> chunkIds) {
    final target = chunkIds.toSet();
    if (target.isEmpty) {
      return const RemoveSupportResult(
        removedChunkIds: {},
        updatedEdgeIds: {},
        deletedEdgeIds: {},
        updatedNodeIds: {},
        deletedNodeIds: {},
      );
    }

    for (final cid in target) {
      _processedChunkIds.remove(cid);
      _chunkDocumentIds.remove(cid);
    }

    final deletedEdges = <String>{};
    final updatedEdges = <String>{};
    final affectedNodeIds = <String>{};

    for (final edge in _edges.values.toList(growable: false)) {
      final before = edge.chunkIds.length;
      edge.chunkIds.removeAll(target);
      if (edge.chunkIds.length != before) {
        affectedNodeIds
          ..add(edge.sourceId)
          ..add(edge.targetId);
        if (edge.chunkIds.isEmpty) {
          _edges.remove(edge.id);
          deletedEdges.add(edge.id);
        } else {
          updatedEdges.add(edge.id);
        }
      }
    }

    // Track which nodes still have at least one incident edge.
    final nodesWithEdges = <String>{};
    for (final edge in _edges.values) {
      nodesWithEdges
        ..add(edge.sourceId)
        ..add(edge.targetId);
    }

    final deletedNodes = <String>{};
    final updatedNodes = <String>{};

    for (final node in _nodes.values.toList(growable: false)) {
      final before = node.chunkIds.length;
      node.chunkIds.removeAll(target);
      final lostChunk = node.chunkIds.length != before;
      final hasEdge = nodesWithEdges.contains(node.id);
      if (node.chunkIds.isEmpty || !hasEdge) {
        _nodes.remove(node.id);
        deletedNodes.add(node.id);
      } else if (lostChunk || affectedNodeIds.contains(node.id)) {
        updatedNodes.add(node.id);
      }
    }

    return RemoveSupportResult(
      removedChunkIds: target,
      updatedEdgeIds: updatedEdges,
      deletedEdgeIds: deletedEdges,
      updatedNodeIds: updatedNodes,
      deletedNodeIds: deletedNodes,
    );
  }

  /// Returns all triples supported by [chunkId] (used for per-document cloud
  /// backup serialization).
  List<ExtractedTriple> triplesForChunk(String chunkId) {
    final triples = <ExtractedTriple>[];
    for (final edge in _edges.values) {
      if (!edge.chunkIds.contains(chunkId)) continue;
      final src = _nodes[edge.sourceId]?.label ?? edge.sourceId;
      final tgt = _nodes[edge.targetId]?.label ?? edge.targetId;
      triples.add(
        ExtractedTriple(
          subject: src,
          relation: edge.relation,
          object: tgt,
        ),
      );
    }
    return triples;
  }

  /// Queries the graph with ZERO model calls:
  /// - Matches node names in [question] and [topHits] (and nodes supported by
  ///   [topHits] chunk IDs).
  /// - Walks at most 2 steps, skipping hubs with more than [maxHubEdges] (50)
  ///   edges.
  /// - Prefers paths that join two different matches or two documents.
  /// - Returns at most [maxFactsPerQuery] (6) facts and their supporting chunk
  ///   IDs (new-document chunks prioritized first).
  GraphQueryResult query({
    required String question,
    required List<DocumentChunk> topHits,
    Set<String>? allowedDocumentIds,
    int maxHops = maxWalkHops,
    int maxFacts = maxFactsPerQuery,
    int hubEdgeLimit = maxHubEdges,
  }) {
    if (_edges.isEmpty || _nodes.isEmpty || maxFacts <= 0) {
      return GraphQueryResult.empty;
    }

    // Build adjacency over in-scope edges.
    final adjacency = <String, List<ConnectionEdge>>{};
    final inScopeChunksByEdge = <String, Set<String>>{};
    final inScopeDocsByEdge = <String, Set<String>>{};

    for (final edge in _edges.values) {
      final chunks = <String>{};
      final docs = <String>{};
      for (final cid in edge.chunkIds) {
        final docId = _chunkDocumentIds[cid];
        if (allowedDocumentIds != null) {
          if (docId == null || !allowedDocumentIds.contains(docId)) continue;
        }
        chunks.add(cid);
        if (docId != null) docs.add(docId);
      }
      if (chunks.isEmpty) continue;
      inScopeChunksByEdge[edge.id] = chunks;
      inScopeDocsByEdge[edge.id] = docs;
      adjacency.putIfAbsent(edge.sourceId, () => []).add(edge);
      adjacency.putIfAbsent(edge.targetId, () => []).add(edge);
    }

    if (adjacency.isEmpty) return GraphQueryResult.empty;

    bool isHub(String nodeId) =>
        (adjacency[nodeId]?.length ?? 0) > hubEdgeLimit;

    // Build first-token lookup for fast node name matching.
    final nodesByFirstToken = <String, List<String>>{};
    final nodeTokenSeqs = <String, List<List<String>>>{};
    final unspacedNodeIds = <String>[];
    for (final node in _nodes.values) {
      if (!adjacency.containsKey(node.id)) continue;
      if (_noWordSpaces.hasMatch(node.id)) {
        unspacedNodeIds.add(node.id);
        continue;
      }
      final sequences = <List<String>>[];
      final seenSeq = <String>{};
      void addSurface(String text) {
        final seq = _normalizedTokens(text);
        if (seq.isEmpty) return;
        final sig = seq.join(' ');
        if (seenSeq.add(sig)) {
          sequences.add(seq);
          nodesByFirstToken.putIfAbsent(seq.first, () => []).add(node.id);
        }
      }

      addSurface(node.id);
      addSurface(node.label);
      for (final alias in node.aliases) {
        addSurface(alias);
      }
      nodeTokenSeqs[node.id] = sequences;
    }

    Set<String> matchNodesInText(String text) {
      final tokens = _normalizedTokens(text);
      if (tokens.isEmpty) return const {};
      final lower = text.toLowerCase();
      final matched = <String>{
        for (final id in unspacedNodeIds)
          if (lower.contains(id)) id,
      };
      for (var i = 0; i < tokens.length; i++) {
        final candidates = nodesByFirstToken[tokens[i]];
        if (candidates == null) continue;
        for (final nodeId in candidates) {
          if (matched.contains(nodeId)) continue;
          final seqs = nodeTokenSeqs[nodeId];
          if (seqs == null) continue;
          for (final seq in seqs) {
            if (i + seq.length > tokens.length) continue;
            var ok = true;
            for (var j = 1; j < seq.length; j++) {
              if (tokens[i + j] != seq[j]) {
                ok = false;
                break;
              }
            }
            if (ok) {
              matched.add(nodeId);
              break;
            }
          }
        }
      }
      return matched;
    }

    final questionSeeds = matchNodesInText(question);
    final hitChunkIds = {for (final hit in topHits) hit.id};
    final hitDocIds = {for (final hit in topHits) hit.documentId};
    final hitSeeds = <String>{};
    for (final hit in topHits) {
      hitSeeds.addAll(matchNodesInText(hit.content));
    }
    for (final node in _nodes.values) {
      if (!adjacency.containsKey(node.id)) continue;
      if (node.chunkIds.any(hitChunkIds.contains)) {
        hitSeeds.add(node.id);
      }
    }

    final allSeeds = <String>{...questionSeeds, ...hitSeeds};
    if (allSeeds.isEmpty) return GraphQueryResult.empty;

    final candidates = <_ScoredPath>[];
    final seenPathKeys = <String>{};

    void recordPath({
      required String start,
      required String end,
      required List<ConnectionEdge> pathEdges,
    }) {
      final key = pathEdges.map((e) => e.id).join('->');
      if (!seenPathKeys.add(key)) return;

      final docs = <String>{};
      for (final edge in pathEdges) {
        docs.addAll(inScopeDocsByEdge[edge.id] ?? const <String>{});
      }
      final joinsTwoSeeds =
          allSeeds.contains(start) && allSeeds.contains(end) && start != end;
      final joinsQuestionAndHit =
          (questionSeeds.contains(start) && hitSeeds.contains(end)) ||
              (hitSeeds.contains(start) && questionSeeds.contains(end));
      final joinsTwoDocs = docs.length >= 2;
      final bringsNewDoc = docs.any((docId) => !hitDocIds.contains(docId));
      final startsAtQuestion = questionSeeds.contains(start);

      var score = 0;
      if (joinsTwoSeeds) score += 100;
      if (joinsQuestionAndHit && start != end) score += 20;
      if (joinsTwoDocs) score += 90;
      if (bringsNewDoc) score += 80;
      if (startsAtQuestion) score += 25;
      if (pathEdges.length == 1) score += 10;

      candidates.add(_ScoredPath(
        edges: pathEdges,
        score: score,
        key: key,
      ));
    }

    for (final seed in allSeeds) {
      if (isHub(seed)) continue;
      final firstEdges = adjacency[seed];
      if (firstEdges == null) continue;

      for (final e1 in firstEdges) {
        final mid = e1.otherEnd(seed);
        if (isHub(mid)) continue;
        recordPath(start: seed, end: mid, pathEdges: [e1]);

        if (maxHops < 2) continue;
        final secondEdges = adjacency[mid];
        if (secondEdges == null) continue;
        for (final e2 in secondEdges) {
          if (e2.id == e1.id) continue;
          final target = e2.otherEnd(mid);
          if (target == seed || isHub(target)) continue;
          recordPath(start: seed, end: target, pathEdges: [e1, e2]);
        }
      }
    }

    if (candidates.isEmpty) return GraphQueryResult.empty;

    candidates.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final byLen = a.edges.length.compareTo(b.edges.length);
      if (byLen != 0) return byLen;
      return a.key.compareTo(b.key);
    });

    final selectedEdges = <ConnectionEdge>[];
    final selectedEdgeIds = <String>{};
    for (final candidate in candidates) {
      if (selectedEdges.length >= maxFacts) break;
      for (final edge in candidate.edges) {
        if (selectedEdges.length >= maxFacts) break;
        if (selectedEdgeIds.add(edge.id)) {
          selectedEdges.add(edge);
        }
      }
    }

    final facts = <ConnectionFact>[];
    final newDocChunkIds = <String>[];
    final existingDocChunkIds = <String>[];
    final seenChunks = <String>{};

    for (final edge in selectedEdges) {
      final chunks = inScopeChunksByEdge[edge.id] ?? const <String>{};
      final srcLabel = _nodes[edge.sourceId]?.label ?? edge.sourceId;
      final tgtLabel = _nodes[edge.targetId]?.label ?? edge.targetId;
      facts.add(
        ConnectionFact(
          subject: srcLabel,
          relation: edge.relation,
          object: tgtLabel,
          chunkIds: Set.unmodifiable(chunks),
        ),
      );
      for (final cid in chunks) {
        if (!seenChunks.add(cid)) continue;
        final docId = _chunkDocumentIds[cid];
        if (docId != null && !hitDocIds.contains(docId)) {
          newDocChunkIds.add(cid);
        } else {
          existingDocChunkIds.add(cid);
        }
      }
    }

    return GraphQueryResult(
      facts: List.unmodifiable(facts),
      supportingChunkIds: List.unmodifiable([
        ...newDocChunkIds,
        ...existingDocChunkIds,
      ]),
    );
  }

  static List<String> _normalizedTokens(String text) {
    final matches = RegExp(r'[\p{L}\p{N}]+', unicode: true)
        .allMatches(text.toLowerCase())
        .map((m) => _singularizeWord(m.group(0)!))
        .where((w) => w.isNotEmpty)
        .toList(growable: false);
    return matches;
  }

  /// Restores in-memory state from persisted raw maps.
  void loadFromRaw({
    required Iterable<ConnectionNode> nodes,
    required Iterable<ConnectionEdge> edges,
    required Map<String, String> processedChunks,
  }) {
    clear();
    for (final node in nodes) {
      _nodes[node.id] = node;
    }
    for (final edge in edges) {
      if (_edges.length >= maxEdges) break;
      _edges[edge.id] = edge;
    }
    for (final entry in processedChunks.entries) {
      _processedChunkIds.add(entry.key);
      _chunkDocumentIds[entry.key] = entry.value;
    }
  }

  void clear() {
    _nodes.clear();
    _edges.clear();
    _processedChunkIds.clear();
    _chunkDocumentIds.clear();
  }

  Map<String, dynamic> toArchiveJson() => {
        'schemaVersion': 1,
        'nodes': {
          for (final entry in _nodes.entries) entry.key: entry.value.toJson(),
        },
        'edges': {
          for (final entry in _edges.entries) entry.key: entry.value.toJson(),
        },
        'processedChunks': Map<String, String>.from(_chunkDocumentIds),
      };

  void loadFromArchiveJson(Map<String, dynamic>? archive) {
    if (archive == null || archive.isEmpty) {
      clear();
      return;
    }
    if (archive['schemaVersion'] != 1) {
      clear();
      return;
    }
    final rawNodes = archive['nodes'];
    final rawEdges = archive['edges'];
    final rawChunks = archive['processedChunks'];

    final parsedNodes = <ConnectionNode>[];
    if (rawNodes is Map) {
      for (final value in rawNodes.values) {
        if (value is Map) {
          parsedNodes.add(
            ConnectionNode.fromJson(Map<String, dynamic>.from(value)),
          );
        }
      }
    }
    final parsedEdges = <ConnectionEdge>[];
    if (rawEdges is Map) {
      for (final value in rawEdges.values) {
        if (value is Map) {
          parsedEdges.add(
            ConnectionEdge.fromJson(Map<String, dynamic>.from(value)),
          );
        }
      }
    }
    final parsedChunks = <String, String>{};
    if (rawChunks is Map) {
      for (final entry in rawChunks.entries) {
        if (entry.value is String) {
          parsedChunks[entry.key.toString()] = entry.value as String;
        }
      }
    }
    loadFromRaw(
      nodes: parsedNodes,
      edges: parsedEdges,
      processedChunks: parsedChunks,
    );
  }
}

class _ScoredPath {
  final List<ConnectionEdge> edges;
  final int score;
  final String key;

  const _ScoredPath({
    required this.edges,
    required this.score,
    required this.key,
  });
}
