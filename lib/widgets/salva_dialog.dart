import 'dart:io';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../models/risultato.dart';

Future<void> showSalvaDialog(BuildContext context, Risultato r) async {
  final scelta = await showDialog<String>(
    context: context,
    builder: (_) => SimpleDialog(
      title: const Text('Salva come'),
      children: [
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'png'),
          child: const Text('PNG (immagine lunga)'),
        ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, 'pdf'),
          child: const Text('PDF (testo selezionabile)'),
        ),
      ],
    ),
  );
  if (scelta == 'png') await _salvaPng(context, r);
  if (scelta == 'pdf') await _salvaPdf(context, r);
}

Future<void> _salvaPng(BuildContext context, Risultato r) async {
  final key = GlobalKey();
  final overlay = Overlay.of(context);
  final entry = OverlayEntry(builder: (_) => Positioned(
    left: -10000,
    top: 0,
    child: Material(
      child: RepaintBoundary(
        key: key,
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.all(24),
          width: 600,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Babbo Natale segreto di: ${r.usernameDestinatario}',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Text(r.listaDesideriDestinatario, style: const TextStyle(fontSize: 16)),
            ],
          ),
        ),
      ),
    ),
  ));
  overlay.insert(entry);
  await Future.delayed(const Duration(milliseconds: 100));
  final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 2.0);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  entry.remove();
  if (bytes == null) return;
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/risultato_${DateTime.now().millisecondsSinceEpoch}.png');
  await f.writeAsBytes(bytes.buffer.asUint8List());
  await SharePlus.instance.share(
      ShareParams(files: [XFile(f.path)], text: 'Il mio Babbo Natale segreto'));
}

Future<void> _salvaPdf(BuildContext context, Risultato r) async {
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    build: (ctx) => [
      pw.Header(level: 0, text: 'Babbo Natale segreto di: ${r.usernameDestinatario}'),
      pw.SizedBox(height: 16),
      pw.Text(r.listaDesideriDestinatario, style: const pw.TextStyle(fontSize: 14)),
    ],
  ));
  final bytes = await doc.save();
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/risultato_${DateTime.now().millisecondsSinceEpoch}.pdf');
  await f.writeAsBytes(bytes);
  await Share.shareXFiles([XFile(f.path)], text: 'Il mio Babbo Natale segreto');
}