import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml_events.dart';

import 'document_ingestion_service.dart' show DocumentParseError;

/// A part of a document under one heading. [headingPath] is empty before the
/// first heading, else for example `Contract > Notice period`.
class DocumentSection {
  const DocumentSection({required this.headingPath, required this.paragraphs});

  final String headingPath;
  final List<String> paragraphs;
}

/// Why a Word file could not be read, in words for the user.
const _passwordProtected = DocumentParseError(
  'This Word file is protected with a password. Remove the password in Word, '
  'then add the file again.',
);
const oldWordFormatError = DocumentParseError(
  'This is the old Word format (.doc), which Blorple cannot read. Save it as '
  '.docx in Word or Google Docs, then add that file.',
);
const _notWord = DocumentParseError(
  'This is not a Word document, or the file is damaged.',
);
const _damaged = DocumentParseError('This Word file is damaged.');
const _tooLarge = DocumentParseError(
  'This Word file holds too much text to read on a phone. Split it into '
  'smaller files.',
);

/// Reads the text of a .docx file, a zip with XML inside.
///
/// The file comes from anywhere, so nothing in it is trusted: only the few
/// text parts are unpacked, up to [maxUnpackedBytes], XML entities other than
/// the five built-in ones do not exist, and links are never followed.
///
/// Pictures, comments, headers and footers are not read. Text that the user
/// does not see in Word is left out: deleted, moved away or hidden.
class DocxTextReader {
  const DocxTextReader({
    this.maxUnpackedBytes = 40 * 1024 * 1024,
    this.maxEntries = 10000,
  });

  final int maxUnpackedBytes;
  final int maxEntries;

  List<DocumentSection> read(Uint8List bytes) {
    _refuseOldFormats(bytes);
    try {
      return _read(bytes);
    } on DocumentParseError {
      rethrow;
    } on ArchivePasswordException {
      throw _passwordProtected;
    } on FormatException {
      // Also ArchiveException and XmlException.
      throw _damaged;
    } on RangeError {
      // Offsets in a damaged zip can point outside the file.
      throw _damaged;
    }
  }

  List<DocumentSection> _read(Uint8List bytes) {
    final package = _Package.open(bytes, maxUnpackedBytes, maxEntries);
    final main = package.related('')['officeDocument'] ?? 'word/document.xml';
    final document = package.text(main);
    if (document == null) throw _notWord;
    final related = package.related(main);
    String? part(String type) {
      final name = related[type];
      return name == null ? null : package.text(name);
    }

    final styles = _Styles.parse(part('styles'));
    final numbering = _Numbering.parse(part('numbering'));
    final notes = {
      ..._readNotes(part('footnotes'), 'footnote', styles),
      ..._readNotes(part('endnotes'), 'endnote', styles),
    };
    final body = _BodyReader(document, styles, numbering, notes);
    if (!body.readRoot('document')) throw _notWord;
    return body.sections();
  }

  static Map<String, String> _readNotes(
    String? xml,
    String kind,
    _Styles styles,
  ) {
    if (xml == null) return const {};
    final reader = _BodyReader(xml, styles, _Numbering.empty, const {})
      ..noteKind = kind
      ..readRoot('${kind}s');
    return reader.noteTexts;
  }

  /// A .doc file and a password-protected .docx share the same container.
  static void _refuseOldFormats(Uint8List bytes) {
    const container = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
    if (bytes.length < container.length) throw _notWord;
    for (var i = 0; i < container.length; i++) {
      if (bytes[i] != container[i]) return;
    }
    // Stream names are stored as UTF-16.
    final name = [
      for (final c in 'EncryptedPackage'.codeUnits) ...[c, 0]
    ];
    outer:
    for (var i = 0; i <= bytes.length - name.length; i++) {
      for (var j = 0; j < name.length; j++) {
        if (bytes[i + j] != name[j]) continue outer;
      }
      throw _passwordProtected;
    }
    throw oldWordFormatError;
  }
}

/// The zip around the document. Unpacks a part only when asked for it.
class _Package {
  _Package._(this._entries, this._bytesLeft);

  factory _Package.open(Uint8List bytes, int maxBytes, int maxEntries) {
    final entries = <String, ZipFileHeader>{};
    var count = 0;
    // Not ZipDecoder: it unpacks symbolic links while it lists the entries.
    for (final header in ZipDirectory().headers(InputMemoryStream(bytes))) {
      if (++count > maxEntries) throw _damaged;
      entries[header.filename.toLowerCase()] = header;
    }
    if (entries.isEmpty) throw _notWord;
    return _Package._(entries, maxBytes);
  }

  final Map<String, ZipFileHeader> _entries;
  int _bytesLeft;

  String? text(String name) {
    final header = _entries[name.toLowerCase()];
    if (header == null) return null;
    if (header.generalPurposeBitFlag & 1 != 0) {
      throw _passwordProtected;
    }
    final file = header.file;
    if (file == null) throw _damaged;
    // The declared size is only a claim, but the zip library stops there.
    final size = file.uncompressedSize;
    if (size < 0 || size > _bytesLeft) throw _tooLarge;
    _bytesLeft -= size;
    file
      ..verify = true
      ..throwOnError = true;
    final output = OutputMemoryStream();
    file.decompress(output);
    return _decode(output.getBytes());
  }

  static String _decode(Uint8List bytes) {
    // XML may be UTF-16; it then starts with a byte order mark.
    if (bytes.length >= 2 && bytes[0] + bytes[1] == 0xFE + 0xFF) {
      final data = ByteData.sublistView(bytes);
      final endian = bytes[0] == 0xFE ? Endian.big : Endian.little;
      return String.fromCharCodes([
        for (var i = 2; i + 1 < bytes.length; i += 2) data.getUint16(i, endian),
      ]);
    }
    return utf8.decode(bytes);
  }

  /// The parts that [from] points to, by type, because their names are not
  /// fixed. An empty [from] is the package itself.
  Map<String, String> related(String from) {
    final folder = from.isEmpty ? '' : p.posix.dirname(from);
    final rels = text(
      p.posix.join(folder, '_rels', '${p.posix.basename(from)}.rels'),
    );
    final targets = <String, String>{};
    if (rels == null) return targets;
    for (final event in _events(rels)) {
      if (event is! XmlStartElementEvent) continue;
      final type = _attribute(event, 'Type')?.split('/').last;
      final target = _attribute(event, 'Target');
      if (type == null ||
          target == null ||
          _attribute(event, 'TargetMode') == 'External') {
        continue;
      }
      targets[type] ??= target.startsWith('/')
          ? target.substring(1)
          : p.posix.normalize(p.posix.join(folder, target));
    }
    return targets;
  }
}

/// The parsed XML, piece by piece. A document type is refused: Word never
/// writes one, and it is the only place where entities can be declared.
Iterable<XmlEvent> _events(String xml) =>
    parseEvents(xml, validateNesting: true).map((event) {
      if (event is XmlDoctypeEvent) throw _damaged;
      return event;
    });

/// Attributes and elements are compared without their prefix, because the
/// prefix is free to choose.
String? _attribute(XmlStartElementEvent event, String name) {
  for (final attribute in event.attributes) {
    if (attribute.localName == name) return attribute.value;
  }
  return null;
}

/// `<w:vanish/>` is on, `<w:vanish w:val="0"/>` is off.
bool _isOn(XmlStartElementEvent event) =>
    !const {'0', 'false', 'off'}.contains(_attribute(event, 'val'));

int? _number(XmlStartElementEvent event) =>
    int.tryParse(_attribute(event, 'val') ?? '');

/// What a paragraph or its style says about headings and lists.
class _ParagraphFormat {
  int? outlineLevel;
  String? listId;
  int? listLevel;

  /// Takes over what this format leaves open.
  void inherit(_ParagraphFormat parent) {
    outlineLevel ??= parent.outlineLevel;
    listId ??= parent.listId;
    listLevel ??= parent.listLevel;
  }

  void apply(XmlStartElementEvent event) {
    switch (event.localName) {
      case 'outlineLvl':
        outlineLevel = _number(event);
      case 'numId':
        listId = _attribute(event, 'val');
      case 'ilvl':
        listLevel = _number(event);
    }
  }
}

class _Style {
  final format = _ParagraphFormat();
  String name = '';
  String? basedOn;
  bool hidden = false;
  bool _resolved = false;
}

class _Styles {
  const _Styles(this._byId);

  factory _Styles.parse(String? xml) {
    final byId = <String, _Style>{};
    if (xml == null) return _Styles(byId);
    _Style? current;
    for (final event in _events(xml)) {
      if (event is! XmlStartElementEvent) continue;
      switch (event.localName) {
        case 'style':
          current = byId[_attribute(event, 'styleId') ?? ''] = _Style();
        case 'name':
          current?.name = (_attribute(event, 'val') ?? '').toLowerCase();
        case 'basedOn':
          current?.basedOn = _attribute(event, 'val');
        case 'vanish':
          current?.hidden = _isOn(event);
        default:
          current?.format.apply(event);
      }
    }
    return _Styles(byId);
  }

  static final RegExp _headingName = RegExp(r'^heading ([1-9])$');
  static final RegExp _contentsName = RegExp(r'^toc \d$');

  final Map<String, _Style> _byId;

  bool isContents(String? id) => _contentsName.hasMatch(_byId[id]?.name ?? '');

  bool isHidden(String? id) => _byId[id]?.hidden ?? false;

  /// The format of a style with everything it inherits.
  _ParagraphFormat? format(String? id) {
    final chain = <_Style>[];
    var style = _byId[id];
    // Marked before its parents are read, so a circle of styles ends.
    while (style != null && !style._resolved) {
      style._resolved = true;
      // The names are the same in every language of Word, the ids are not.
      final heading = _headingName.firstMatch(style.name);
      if (heading != null) {
        style.format.outlineLevel ??= int.parse(heading.group(1)!) - 1;
      } else if (style.name == 'title') {
        style.format.outlineLevel = _BodyReader.titleLevel;
      }
      chain.add(style);
      style = _byId[style.basedOn];
    }
    var parent = style;
    for (final child in chain.reversed) {
      if (parent != null) child.format.inherit(parent.format);
      parent = child;
    }
    return _byId[id]?.format;
  }
}

class _ListLevel {
  String format = 'decimal';
  String label = '';
  int start = 1;
}

/// Counts list items the way Word does, because the numbers are not in the
/// text of the file.
class _Numbering {
  _Numbering(this._definitionOf, this._levels, this._restarts);

  static final empty = _Numbering({}, {}, {});

  factory _Numbering.parse(String? xml) {
    if (xml == null) return empty;
    final definitionOf = <String, String>{};
    final levels = <String, Map<int, _ListLevel>>{};
    final restarts = <String, Map<int, int>>{};
    Map<int, _ListLevel>? definition;
    _ListLevel? level;
    String? list;
    int? restartLevel;
    for (final event in _events(xml)) {
      if (event is! XmlStartElementEvent) continue;
      switch (event.localName) {
        case 'abstractNum':
          list = null;
          definition = levels[_attribute(event, 'abstractNumId') ?? ''] = {};
        case 'num':
          definition = null;
          level = null;
          list = _attribute(event, 'numId');
        case 'abstractNumId' when list != null:
          definitionOf[list] = _attribute(event, 'val') ?? '';
        case 'lvlOverride':
          restartLevel = int.tryParse(_attribute(event, 'ilvl') ?? '');
        case 'startOverride' when list != null && restartLevel != null:
          (restarts[list] ??= {})[restartLevel] = _number(event) ?? 1;
        case 'lvl' when definition != null:
          final index = int.tryParse(_attribute(event, 'ilvl') ?? '') ?? 0;
          level = definition[index] = _ListLevel();
        case 'numFmt':
          level?.format = _attribute(event, 'val') ?? 'decimal';
        case 'lvlText':
          level?.label = _attribute(event, 'val') ?? '';
        case 'start':
          level?.start = _number(event) ?? 1;
      }
    }
    return _Numbering(definitionOf, levels, restarts);
  }

  static const _maxLabelLength = 40;
  static final RegExp _placeholder = RegExp('%([1-9])');

  final Map<String, String> _definitionOf;
  final Map<String, Map<int, _ListLevel>> _levels;
  final Map<String, Map<int, int>> _restarts;
  final Map<String, Map<int, int>> _counters = {};

  /// The label of the next item, or null when the paragraph is no list item.
  String? next(String? listId, int depth) {
    final definition = _definitionOf[listId];
    final levels = _levels[definition];
    final level = levels?[depth];
    if (level == null) return null;
    final counters = _counters[definition!] ??= {};
    _restarts.remove(listId)?.forEach((at, start) {
      counters[at] = start - 1;
    });
    counters[depth] = (counters[depth] ?? level.start - 1) + 1;
    counters.removeWhere((other, _) => other > depth);
    if (level.format == 'bullet') return '-';
    if (level.format == 'none') return null;
    final label = level.label.replaceAllMapped(_placeholder, (match) {
      final other = int.parse(match.group(1)!) - 1;
      final source = levels![other];
      return _written(
        counters[other] ?? source?.start ?? 1,
        source?.format ?? 'decimal',
      );
    }).trim();
    if (label.isEmpty) return null;
    return label.length <= _maxLabelLength ? label : '-';
  }

  static String _written(int value, String format) {
    if (value < 1 || value > 3999) return '$value';
    switch (format) {
      case 'lowerLetter' || 'upperLetter':
        // Word goes on after z with aa, bb, cc.
        final letter = String.fromCharCode(0x61 + (value - 1) % 26);
        final text = letter * ((value - 1) ~/ 26 + 1);
        return format == 'upperLetter' ? text.toUpperCase() : text;
      case 'lowerRoman' || 'upperRoman':
        const signs = {
          1000: 'm', 900: 'cm', 500: 'd', 400: 'cd', 100: 'c', 90: 'xc', //
          50: 'l', 40: 'xl', 10: 'x', 9: 'ix', 5: 'v', 4: 'iv', 1: 'i',
        };
        var rest = value;
        final text = StringBuffer();
        signs.forEach((worth, sign) {
          while (rest >= worth) {
            text.write(sign);
            rest -= worth;
          }
        });
        return format == 'upperRoman' ? '$text'.toUpperCase() : '$text';
      case 'decimalZero':
        return '$value'.padLeft(2, '0');
      default:
        return '$value';
    }
  }
}

class _Block {
  const _Block(this.text, [this.headingLevel]);

  final String text;
  final int? headingLevel;
}

/// One paragraph while it is read.
class _Paragraph {
  final text = StringBuffer();
  final format = _ParagraphFormat();
  final notes = <String>[];
  String? styleId;
}

/// Walks through the text of a part once, from start to end.
class _BodyReader {
  _BodyReader(String xml, this._styles, this._numbering, this._notes)
      : _iterator = _events(xml).iterator;

  static const titleLevel = -1;
  static const _maxDepth = 400;
  static final RegExp _spaces = RegExp(r'\s+');

  /// Deleted, moved away, field codes, settings, and the older copy of a text
  /// box that is already in `Choice`.
  static const _skipped = {
    'del', 'moveFrom', 'delText', 'instrText', 'delInstrText', //
    'Fallback', 'sdtPr', 'sectPr', 'tblPr', 'tblGrid', 'tcPr', 'pPrChange',
    'rPrChange',
  };

  final Iterator<XmlEvent> _iterator;
  final _Styles _styles;
  final _Numbering _numbering;
  final Map<String, String> _notes;
  final Set<String> _notesShown = {};
  final List<_Block> _blocks = [];
  int _depth = 0;

  /// Set when the part holds foot- or endnotes instead of a document.
  String? noteKind;
  final Map<String, String> noteTexts = {};

  /// False when the part does not start with [root].
  bool readRoot(String root) {
    while (_iterator.moveNext()) {
      final event = _iterator.current;
      if (event is! XmlStartElementEvent) continue;
      if (event.localName != root) return false;
      _children(event, _block);
      return true;
    }
    return false;
  }

  /// Calls [visit] for each element directly inside [parent]. [visit] has to
  /// read the element to its end, with [_children] or [_skip].
  void _children(
    XmlStartElementEvent parent,
    void Function(XmlStartElementEvent child) visit, {
    void Function(String text)? onText,
  }) {
    if (parent.isSelfClosing) return;
    if (++_depth > _maxDepth) throw _damaged;
    while (_iterator.moveNext()) {
      final event = _iterator.current;
      if (event is XmlEndElementEvent) {
        _depth--;
        return;
      }
      if (event is XmlStartElementEvent) {
        visit(event);
      } else if (event is XmlTextEvent) {
        onText?.call(event.value);
      } else if (event is XmlCDATAEvent) {
        onText?.call(event.value);
      }
    }
    throw _damaged;
  }

  void _skip(XmlStartElementEvent element) {
    var open = element.isSelfClosing ? 0 : 1;
    while (open > 0) {
      if (!_iterator.moveNext()) throw _damaged;
      final event = _iterator.current;
      if (event is XmlStartElementEvent && !event.isSelfClosing) open++;
      if (event is XmlEndElementEvent) open--;
    }
  }

  void _block(XmlStartElementEvent element) {
    final name = element.localName;
    if (name == 'p') {
      _paragraph(element);
    } else if (name == 'tbl') {
      _table(element);
    } else if (name == noteKind) {
      _note(element);
    } else if (_skipped.contains(name)) {
      _skip(element);
    } else {
      _children(element, _block);
    }
  }

  void _note(XmlStartElementEvent element) {
    // Separator lines have a type, real notes do not.
    final id = _attribute(element, 'id');
    final type = _attribute(element, 'type');
    if (id == null || (type != null && type != 'normal')) {
      _skip(element);
      return;
    }
    final text = _textOf(() => _children(element, _block));
    if (text.isNotEmpty) noteTexts['$noteKind $id'] = text;
  }

  /// What [read] adds to the document, as one line and without adding it.
  String _textOf(void Function() read) {
    final from = _blocks.length;
    read();
    final text = _blocks.skip(from).map((block) => block.text).join(' ');
    _blocks.length = from;
    return text;
  }

  void _paragraph(XmlStartElementEvent element) {
    final paragraph = _Paragraph();
    final before = _blocks.length;
    _children(element, (child) => _inline(child, paragraph));
    // Text boxes in this paragraph were added while it was read.
    final boxes = _blocks.sublist(before);
    _blocks.length = before;

    final text = '${paragraph.text}'.replaceAll(_spaces, ' ').trim();
    if (text.isNotEmpty && !_styles.isContents(paragraph.styleId)) {
      final format = paragraph.format;
      final inherited = _styles.format(paragraph.styleId);
      if (inherited != null) format.inherit(inherited);
      final label = _numbering.next(format.listId, format.listLevel ?? 0);
      final level = format.outlineLevel;
      _blocks.add(
        _Block(
          label == null ? text : '$label $text',
          level != null && level < 9 ? level : null,
        ),
      );
    }
    _blocks.addAll(boxes);
    for (final note in paragraph.notes) {
      _blocks.add(_Block(note));
    }
  }

  void _inline(XmlStartElementEvent element, _Paragraph paragraph) {
    void into(XmlStartElementEvent child) => _inline(child, paragraph);
    final text = paragraph.text;
    final name = element.localName;
    switch (name) {
      case 't':
        _children(element, _skip, onText: text.write);
      case 'tab' || 'br' || 'cr' || 'ptab':
        text.write(' ');
        _skip(element);
      case 'noBreakHyphen':
        text.write('-');
        _skip(element);
      case 'pPr':
        _children(element, (child) => _property(child, paragraph));
      case 'r':
        _run(element, paragraph);
      case 'footnoteReference' || 'endnoteReference':
        _noteReference(element, paragraph);
        _skip(element);
      case 'txbxContent':
        _children(element, _block);
      case _ when _skipped.contains(name):
        _skip(element);
      default:
        _children(element, into);
    }
  }

  void _property(XmlStartElementEvent element, _Paragraph paragraph) {
    switch (element.localName) {
      case 'pStyle':
        paragraph.styleId = _attribute(element, 'val');
        _skip(element);
      case 'numPr':
        _children(element, (child) {
          paragraph.format.apply(child);
          _skip(child);
        });
      default:
        paragraph.format.apply(element);
        _skip(element);
    }
  }

  void _run(XmlStartElementEvent element, _Paragraph paragraph) {
    var hidden = false;
    _children(element, (child) {
      if (child.localName == 'rPr') {
        _children(child, (property) {
          if (property.localName == 'vanish') hidden = _isOn(property);
          if (property.localName == 'rStyle') {
            hidden = _styles.isHidden(_attribute(property, 'val'));
          }
          _skip(property);
        });
      } else if (hidden) {
        _skip(child);
      } else {
        _inline(child, paragraph);
      }
    });
  }

  void _noteReference(XmlStartElementEvent element, _Paragraph paragraph) {
    final kind =
        element.localName == 'footnoteReference' ? 'footnote' : 'endnote';
    final key = '$kind ${_attribute(element, 'id')}';
    final note = _notes[key];
    // Each note once: many references to a long note would blow up the text.
    if (note == null || !_notesShown.add(key)) return;
    final number = _notesShown.length;
    paragraph.text.write(' [$number]');
    paragraph.notes.add('[$number] $note');
  }

  /// One line per row, with the cells in order: `Name | City | Age`.
  void _table(XmlStartElementEvent table) {
    void row(XmlStartElementEvent element) {
      if (_skipped.contains(element.localName)) return _skip(element);
      if (element.localName != 'tr') return _children(element, row);
      final cells = <String>[];
      var deleted = false;
      void cell(XmlStartElementEvent child) {
        final name = child.localName;
        if (name == 'trPr') {
          _children(child, (property) {
            if (property.localName == 'del') deleted = true;
            _skip(property);
          });
        } else if (name == 'tc') {
          cells.add(_textOf(() => _children(child, _block)));
        } else if (_skipped.contains(name)) {
          _skip(child);
        } else {
          _children(child, cell);
        }
      }

      _children(element, cell);
      if (!deleted && cells.any((text) => text.isNotEmpty)) {
        _blocks.add(_Block(cells.join(' | ')));
      }
    }

    _children(table, row);
  }

  /// Groups the text under its headings. A heading starts its own section, so
  /// it can be found; one that only introduces a deeper heading does not.
  List<DocumentSection> sections() {
    final sections = <DocumentSection>[];
    final path = <_Block>[];
    var paragraphs = <String>[];
    void close() {
      if (paragraphs.isEmpty) return;
      sections.add(
        DocumentSection(
          headingPath: path.map((heading) => heading.text).join(' > '),
          paragraphs: paragraphs,
        ),
      );
      paragraphs = [];
    }

    for (final block in _blocks) {
      final level = block.headingLevel;
      if (level != null) {
        final introducesDeeper = paragraphs.length == 1 &&
            path.isNotEmpty &&
            identical(paragraphs.single, path.last.text) &&
            level > path.last.headingLevel!;
        if (introducesDeeper) paragraphs = [];
        close();
        path
          ..removeWhere((heading) => heading.headingLevel! >= level)
          ..add(block);
      }
      paragraphs.add(block.text);
    }
    close();
    return sections;
  }
}
