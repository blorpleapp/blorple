import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/rag/domain/document.dart';
import 'package:pocketllm_lite/services/document_ingestion_service.dart';
import 'package:pocketllm_lite/services/docx_text_reader.dart';

const _ns = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/'
    'main" xmlns:mc="http://schemas.openxmlformats.org/markup-compatibility/'
    '2006" xmlns:m="http://schemas.openxmlformats.org/officeDocument/2006/math"';
const _rel =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';

String _p(String text, {String style = '', String props = ''}) =>
    '<w:p><w:pPr>${style.isEmpty ? '' : '<w:pStyle w:val="$style"/>'}$props'
    '</w:pPr><w:r><w:t xml:space="preserve">$text</w:t></w:r></w:p>';

String _item(String text, String list, [int level = 0]) => _p(
      text,
      props: '<w:numPr><w:ilvl w:val="$level"/><w:numId w:val="$list"/>'
          '</w:numPr>',
    );

/// German Word: the ids are translated, the names are not.
const _styles = '<w:styles $_ns>'
    '<w:style w:styleId="berschrift1"><w:name w:val="heading 1"/></w:style>'
    '<w:style w:styleId="berschrift2"><w:name w:val="heading 2"/></w:style>'
    '<w:style w:styleId="Eigene"><w:name w:val="Eigene"/>'
    '<w:basedOn w:val="berschrift2"/></w:style>'
    '<w:style w:styleId="Titel"><w:name w:val="Title"/></w:style>'
    '<w:style w:styleId="Verzeichnis1"><w:name w:val="toc 1"/></w:style>'
    '<w:style w:styleId="KreisA"><w:name w:val="a"/><w:basedOn w:val="KreisB"/>'
    '</w:style>'
    '<w:style w:styleId="KreisB"><w:name w:val="b"/><w:basedOn w:val="KreisA"/>'
    '</w:style></w:styles>';

const _numbering = '<w:numbering $_ns>'
    '<w:abstractNum w:abstractNumId="0"><w:lvl w:ilvl="0"><w:start w:val="1"/>'
    '<w:numFmt w:val="decimal"/><w:lvlText w:val="%1."/></w:lvl>'
    '<w:lvl w:ilvl="1"><w:start w:val="1"/><w:numFmt w:val="lowerLetter"/>'
    '<w:lvlText w:val="%1.%2)"/></w:lvl></w:abstractNum>'
    '<w:abstractNum w:abstractNumId="1"><w:lvl w:ilvl="0">'
    '<w:numFmt w:val="bullet"/><w:lvlText w:val="&#xF0B7;"/></w:lvl>'
    '</w:abstractNum>'
    '<w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num>'
    '<w:num w:numId="2"><w:abstractNumId w:val="1"/></w:num>'
    '<w:num w:numId="3"><w:abstractNumId w:val="0"/><w:lvlOverride w:ilvl="0">'
    '<w:startOverride w:val="1"/></w:lvlOverride></w:num></w:numbering>';

Uint8List _zip(Map<String, List<int>> files) {
  final archive = Archive();
  files.forEach((name, bytes) => archive.add(ArchiveFile.bytes(name, bytes)));
  return ZipEncoder().encodeBytes(archive);
}

Map<String, List<int>> _parts(
  String body, {
  String footnotes = '',
  String prolog = '',
}) =>
    {
      '_rels/.rels': utf8.encode('<Relationships><Relationship Id="r1" '
          'Type="$_rel/officeDocument" Target="word/document2.xml"/>'
          '</Relationships>'),
      'word/_rels/document2.xml.rels': utf8.encode('<Relationships>'
          '<Relationship Id="1" Type="$_rel/styles" Target="styles.xml"/>'
          '<Relationship Id="2" Type="$_rel/numbering" '
          'Target="/word/numbering.xml"/>'
          '<Relationship Id="3" Type="$_rel/footnotes" '
          'Target="footnotes.xml"/>'
          '<Relationship Id="4" Type="$_rel/hyperlink" '
          'Target="https://example.test/" TargetMode="External"/>'
          '</Relationships>'),
      'word/document2.xml': utf8.encode(
        '<?xml version="1.0" encoding="UTF-8"?>$prolog'
        '<w:document $_ns><w:body>$body</w:body></w:document>',
      ),
      'word/styles.xml': utf8.encode(_styles),
      'word/numbering.xml': utf8.encode(_numbering),
      'word/footnotes.xml':
          utf8.encode('<w:footnotes $_ns>$footnotes</w:footnotes>'),
    };

Uint8List _docx(String body, {String footnotes = '', String prolog = ''}) =>
    _zip(_parts(body, footnotes: footnotes, prolog: prolog));

List<String> _read(Uint8List bytes) => [
      for (final section in const DocxTextReader().read(bytes))
        ...section.paragraphs,
    ];

Matcher _refusedWith(String text) => throwsA(
      isA<DocumentParseError>()
          .having((error) => '$error', 'message', contains(text)),
    );

void main() {
  group('reads', () {
    test('headings of a German Word file as a path', () {
      final sections = const DocxTextReader().read(_docx(
        '${_p('Mietvertrag', style: 'Titel')}'
        '${_p('Parteien', style: 'berschrift1')}'
        '${_p('Zwischen Jörg Müßig und Änne Öz.')}'
        '${_p('Kündigung', style: 'berschrift1')}'
        '${_p('Frist', style: 'Eigene')}'
        '${_p('Drei Monate.')}',
      ));
      expect(sections.map((s) => s.headingPath), [
        'Mietvertrag > Parteien',
        'Mietvertrag > Kündigung > Frist',
      ]);
      expect(sections.first.paragraphs,
          ['Parteien', 'Zwischen Jörg Müßig und Änne Öz.']);
      expect(sections.last.paragraphs, ['Frist', 'Drei Monate.']);
    });

    test('a file with nothing but headings', () {
      expect(
        _read(_docx('${_p('One', style: 'berschrift1')}'
            '${_p('Two', style: 'berschrift1')}')),
        ['One', 'Two'],
      );
    });

    test('Hindi, Chinese and characters outside the first plane', () {
      expect(
        _read(_docx(
            '${_p('नमस्ते दुनिया')}${_p('你好，世界')}${_p('&#x1F600; &amp; 𠮷')}')),
        ['नमस्ते दुनिया', '你好，世界', '😀 & 𠮷'],
      );
    });

    test('a part saved as UTF-16', () {
      final parts = _parts('');
      final xml = '<w:document $_ns>${_p('Grüße')}</w:document>';
      parts['word/document2.xml'] = [
        0xFF,
        0xFE,
        for (final unit in xml.codeUnits) ...[unit & 0xFF, unit >> 8],
      ];
      expect(_read(_zip(parts)), ['Grüße']);
    });

    test('lists with the numbers Word shows', () {
      expect(
        _read(_docx('${_item('First', '1')}${_item('Sub', '1', 1)}'
            '${_item('Sub', '1', 1)}${_item('Second', '1')}'
            '${_item('Sub', '1', 1)}${_item('Point', '2')}'
            '${_item('Third', '1')}${_item('New list', '3')}'
            '${_item('Goes on', '3')}${_item('No list', '0')}')),
        [
          '1. First', '1.a) Sub', '1.b) Sub', '2. Second', '2.a) Sub', //
          '- Point', '3. Third', '1. New list', '2. Goes on', 'No list',
        ],
      );
    });

    test('tables row by row, also a table inside a cell', () {
      String cell(String content) => '<w:tc><w:tcPr/>$content</w:tc>';
      expect(
        _read(_docx('<w:tbl><w:tblPr/>'
            '<w:tr>${cell(_p('Name'))}${cell(_p('City'))}</w:tr>'
            '<w:tr>${cell(_p('Anna'))}${cell('${_p('Trier')}${_p('Köln')}')}'
            '</w:tr><w:tr>${cell('<w:p/>')}${cell('<w:p/>')}</w:tr>'
            '<w:tr>${cell('<w:tbl><w:tr>${cell(_p('a'))}${cell(_p('b'))}'
                '</w:tr></w:tbl>')}${cell(_p('c'))}</w:tr></w:tbl>')),
        ['Name | City', 'Anna | Trier Köln', 'a | b | c'],
      );
    });

    test('words split into runs, links, tabs, breaks and formulas', () {
      expect(
        _read(_docx('<w:p><w:r><w:t>Do</w:t></w:r><w:r><w:t>nau</w:t></w:r>'
            '<w:r><w:tab/><w:t>on</w:t><w:br/><w:t>the</w:t></w:r>'
            '<w:hyperlink><w:r><w:t xml:space="preserve"> map</w:t></w:r>'
            '</w:hyperlink><m:oMath><m:r><m:t> E=mc</m:t></m:r></m:oMath>'
            '</w:p>')),
        ['Donau on the map E=mc'],
      );
    });

    test('a text box once, although Word stores it twice', () {
      const box = '<w:txbxContent><w:p><w:r><w:t>Box</w:t></w:r></w:p>'
          '</w:txbxContent>';
      expect(
        _read(_docx('<w:p><w:r><mc:AlternateContent><mc:Choice>$box'
            '</mc:Choice><mc:Fallback>$box</mc:Fallback>'
            '</mc:AlternateContent><w:t>Around</w:t></w:r></w:p>')),
        ['Around', 'Box'],
      );
    });

    test('a footnote right after its paragraph, and only once', () {
      const reference = '<w:r><w:footnoteReference w:id="2"/></w:r>';
      expect(
        _read(_docx(
          '<w:p><w:r><w:t>Claim</w:t></w:r>$reference$reference</w:p>'
          '${_p('Next')}',
          footnotes: '<w:footnote w:type="separator" w:id="0">${_p('-')}'
              '</w:footnote><w:footnote w:id="2">${_p('Source: a book')}'
              '</w:footnote>',
        )),
        ['Claim [1]', '[1] Source: a book', 'Next'],
      );
    });
  });

  test('leaves out what the user does not see in Word', () {
    String run(String text, [String props = '']) =>
        '<w:r><w:rPr>$props</w:rPr><w:t>$text</w:t></w:r>';
    final text = _read(_docx(
      '<w:p>${run('Rent')}<w:del><w:r><w:delText>SECRET1</w:delText>'
      '</w:r></w:del><w:ins>${run(' 500')}</w:ins>'
      '<w:moveFrom>${run('SECRET2')}</w:moveFrom>'
      '<w:moveTo>${run(' euros')}</w:moveTo>'
      '${run('SECRET3', '<w:vanish/>')}'
      '${run(' cold', '<w:vanish w:val="0"/>')}'
      '<w:r><w:instrText>SECRET4</w:instrText></w:r></w:p>'
      '<w:tbl><w:tr><w:trPr><w:del/></w:trPr><w:tc>${_p('SECRET5')}</w:tc>'
      '</w:tr></w:tbl>'
      '${_p('SECRET6 7', style: 'Verzeichnis1')}',
    ));
    expect(text, ['Rent 500 euros cold']);
  });

  group('refuses', () {
    test('a small file that unpacks to something huge', () {
      final bomb = _docx(_p(' ' * (60 * 1024 * 1024)));
      expect(bomb.length, lessThan(500 * 1024));
      expect(() => _read(bomb), _refusedWith('too much text'));
    });

    test('a huge part that claims to be small', () {
      const size = 60 * 1024 * 1024;
      final bomb = _docx(_p(' ' * size));
      final data = ByteData.sublistView(bomb);
      var patched = 0;
      for (var i = 0; i + 30 < bomb.length; i++) {
        final signature = data.getUint32(i, Endian.little);
        final at = switch (signature) {
          0x04034b50 => i + 22,
          0x02014b50 => i + 24,
          _ => null,
        };
        if (at != null && data.getUint32(at, Endian.little) > size) {
          data.setUint32(at, 1000, Endian.little);
          patched++;
        }
      }
      expect(patched, 2);
      expect(() => _read(bomb), _refusedWith('damaged'));
    });

    test('huge parts that are not text are never unpacked', () {
      final parts = _parts(_p('Fine'))
        ..['word/media/image1.png'] = Uint8List(60 * 1024 * 1024);
      expect(_read(_zip(parts)), ['Fine']);
    });

    test('too many entries', () {
      final parts = _parts(_p('x'));
      for (var i = 0; i < 50; i++) {
        parts['x$i'] = const [];
      }
      expect(
        () => const DocxTextReader(maxEntries: 40).read(_zip(parts)),
        _refusedWith('damaged'),
      );
    });

    test('external and nested entities', () {
      for (final entity in [
        '<!ENTITY x SYSTEM "file:///etc/passwd">',
        '<!ENTITY a "lol"><!ENTITY x "&a;&a;&a;&a;&a;&a;">',
      ]) {
        expect(
          () => _read(
              _docx(_p('&x;'), prolog: '<!DOCTYPE w:document [$entity]>')),
          _refusedWith('damaged'),
        );
      }
    });

    test('elements nested without end', () {
      expect(
        () => _read(_docx('${'<w:x>' * 100000}${'</w:x>' * 100000}')),
        _refusedWith('damaged'),
      );
    });

    test('password protection, .doc and other files with clear words', () {
      const container = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];
      final protected = Uint8List.fromList([
        ...container,
        ...List.filled(500, 0),
        for (final unit in 'EncryptedPackage'.codeUnits) ...[unit, 0],
      ]);
      final old = Uint8List.fromList([...container, ...List.filled(500, 0)]);
      expect(() => _read(protected), _refusedWith('password'));
      expect(() => _read(old), _refusedWith('old Word format'));
      expect(() => _read(Uint8List(0)), _refusedWith('not a Word document'));
      expect(() => _read(Uint8List.fromList(utf8.encode('Just some text.'))),
          _refusedWith('not a Word document'));
      expect(
        () => _read(_zip({'xl/workbook.xml': utf8.encode('<workbook/>')})),
        _refusedWith('not a Word document'),
      );
    });

    test('a circle of styles does not hang', () {
      expect(_read(_docx(_p('Fine', style: 'KreisA'))), ['Fine']);
    });

    test('damaged files never crash the reader', () {
      final good = _docx(
        '${_p('Kopf', style: 'berschrift1')}${_item('First', '1')}'
        '<w:tbl><w:tr><w:tc>${_p('Cell')}</w:tc></w:tr></w:tbl>',
        footnotes: '<w:footnote w:id="2">${_p('Note')}</w:footnote>',
      );
      final random = Random(7);
      void attempt(Uint8List bytes, String what) {
        try {
          _read(bytes);
        } on DocumentParseError {
          // The user gets a message.
        } catch (error) {
          fail('$what: ${error.runtimeType} $error');
        }
      }

      for (var length = 0; length < good.length; length += 13) {
        attempt(Uint8List.sublistView(good, 0, length), 'cut at $length');
      }
      for (var round = 0; round < 3000; round++) {
        final bytes = Uint8List.fromList(good);
        for (var i = 0; i <= random.nextInt(4); i++) {
          bytes[random.nextInt(bytes.length)] = random.nextInt(256);
        }
        attempt(bytes, 'round $round');
      }
    });
  });

  group('in the knowledge base', () {
    late Directory folder;
    setUp(() async => folder = await Directory.systemTemp.createTemp('docx_'));
    tearDown(() => folder.delete(recursive: true));

    test('passages are cited by their headings', () async {
      final file = File('${folder.path}/Vertrag.DOCX');
      await file.writeAsBytes(_docx(
        '${_p('Frist', style: 'berschrift1')}${_item('Drei Monate. Zum Ende.', '1')}'
        '${_p('Miete', style: 'berschrift1')}'
        '${_p('Satz mit etwas Inhalt darin. ' * 200)}',
      ));
      final result = await DocumentIngestionService().ingestFile(file);
      final chunks = result['chunks'] as List<DocumentChunk>;
      expect(chunks.first.metadata['citation'], 'Frist');
      expect(chunks.first.content, 'Frist\n\n1. Drei Monate. Zum Ende.');
      expect(chunks.length, greaterThan(3), reason: 'long paragraphs are cut');
      expect(
          (result['document'] as IngestedDocument).metadata['format'], 'docx');
    });

    test('.doc says what to do', () async {
      final file = File('${folder.path}/old.doc');
      await file.writeAsBytes([1]);
      await expectLater(
        DocumentIngestionService().ingestFile(file),
        _refusedWith('Save it as .docx'),
      );
    });

    test('a Word file without text says so', () async {
      final file = File('${folder.path}/empty.docx');
      await file.writeAsBytes(_docx('<w:p/>'));
      await expectLater(
        DocumentIngestionService().ingestFile(file),
        _refusedWith('No selectable text'),
      );
    });
  });
}
