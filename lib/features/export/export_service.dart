import 'dart:io';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../core/money.dart';
import '../../data/database.dart';

/// CSV + PDF export and share (spec 4.9). No network involved.
class ExportService {
  final AppDatabase db;
  ExportService(this.db);

  Future<File> _tmp(String name) async {
    final dir = await getTemporaryDirectory();
    return File(p.join(dir.path, name));
  }

  /// Export all transactions as CSV.
  Future<File> exportCsv() async {
    final txns = await (db.select(db.transactions)
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .get();
    final cats = {for (final c in await db.getCategories()) c.id: c.name};
    final accts = {for (final a in await db.getAccounts()) a.id: a.name};

    final rows = <List<dynamic>>[
      ['Datum', 'Typ', 'Betrag', 'Kategorie', 'Konto', 'Notiz', 'Tags'],
      for (final t in txns)
        [
          DateFormat('yyyy-MM-dd').format(t.date),
          t.type,
          (t.amountCents / 100).toStringAsFixed(2),
          cats[t.categoryId] ?? '',
          accts[t.accountId] ?? '',
          t.note ?? '',
          t.tags ?? '',
        ],
    ];
    final csv = const ListToCsvConverter(fieldDelimiter: ';').convert(rows);
    final file = await _tmp('sparky_export.csv');
    await file.writeAsString(csv);
    return file;
  }

  /// Export a month report as PDF.
  Future<File> exportMonthPdf(int year, int month) async {
    final txns = await db.transactionsForMonth(year, month);
    final cats = {for (final c in await db.getCategories()) c.id: c};

    int income = 0, expense = 0;
    final byCat = <String, int>{};
    for (final t in txns) {
      if (t.type == 'income') income += t.amountCents;
      if (t.type == 'expense') {
        expense += t.amountCents;
        final name = cats[t.categoryId]?.name ?? 'Sonstiges';
        byCat[name] = (byCat[name] ?? 0) + t.amountCents;
      }
    }
    final topCats = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final monthLabel = DateFormat('MMMM yyyy', 'de').format(DateTime(year, month));

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text('Sparky · Monatsauswertung $monthLabel',
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Einnahmen: ${Money.format(income)}'),
              pw.Text('Ausgaben: ${Money.format(expense)}'),
              pw.Text('Saldo: ${Money.format(income - expense)}'),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text('Top-Kategorien',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.Table(
            border: pw.TableBorder.all(width: 0.5, color: PdfColors.grey400),
            children: [
              for (final e in topCats.take(8))
                pw.TableRow(children: [
                  pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(e.key)),
                  pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(Money.format(e.value),
                          textAlign: pw.TextAlign.right)),
                ]),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text('Transaktionen',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.Table(
            border: pw.TableBorder.all(width: 0.5, color: PdfColors.grey400),
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  for (final h in ['Datum', 'Typ', 'Kategorie', 'Betrag'])
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Text(h,
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                ],
              ),
              for (final t in txns)
                pw.TableRow(children: [
                  pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(DateFormat('dd.MM.yyyy').format(t.date))),
                  pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(t.type)),
                  pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(cats[t.categoryId]?.name ?? '')),
                  pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(Money.format(t.amountCents),
                          textAlign: pw.TextAlign.right)),
                ]),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Text('Erstellt mit Sparky · getcarby.app',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey)),
        ],
      ),
    );

    final file = await _tmp('sparky_$year-$month.pdf');
    await file.writeAsBytes(await doc.save());
    return file;
  }

  Future<void> share(File file, {String? text}) async {
    await Share.shareXFiles([XFile(file.path)], text: text);
  }
}
