import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

class ReportExport {
  static String _date(Object? value) {
    if (value == null) return '';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    final d = parsed.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  static String _money(Object? paisa) =>
      '৳${(((paisa as num?)?.toDouble() ?? 0) / 100).toStringAsFixed(2)}';

  static Future<void> sharePdf({
    required String storeName,
    required String owner,
    required List<Map<String, Object?>> rows,
    required List<Map<String, Object?>> customers,
    required Map<String, Object?> stats,
    required bool bangla,
  }) async {
    final document = pw.Document();
    final fontData = await rootBundle.load('assets/fonts/NotoSansBengali.ttf');
    // TrueType fonts begin with the 0x00010000 signature. Fail clearly if
    // a placeholder or incomplete font was accidentally bundled.
    if (fontData.lengthInBytes < 10000 ||
        fontData.getUint8(0) != 0x00 ||
        fontData.getUint8(1) != 0x01 ||
        fontData.getUint8(2) != 0x00 ||
        fontData.getUint8(3) != 0x00) {
      throw StateError(
        'Bengali PDF font is missing or invalid. Please rebuild the app '
        'after downloading assets/fonts/NotoSansBengali.ttf.',
      );
    }
    final font = pw.Font.ttf(fontData);
    final theme = pw.ThemeData.withFont(base: font, bold: font);
    final totalDue = stats['total_due'] ?? 0;
    final collected = stats['total'] ?? 0;
    final remaining = stats['remaining_due'] ?? 0;
    final labels = bangla
        ? ['মোট ক্রেতা', 'মোট এলাকা', 'মোট বাকি', 'মোট জমা', 'অবশিষ্ট বাকি', 'পরিশোধিত ক্রেতা']
        : ['Customers', 'Areas', 'Total due', 'Collected', 'Remaining due', 'Fully paid'];

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: theme,
        margin: const pw.EdgeInsets.all(28),
        header: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(bottom: 8),
          child: pw.Text('$storeName  •  ${context.pageNumber}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        ),
        build: (context) => [
          pw.Text(storeName, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          if (owner.trim().isNotEmpty) pw.Text('${bangla ? 'মালিক' : 'Proprietor'}: $owner'),
          pw.SizedBox(height: 5),
          pw.Text(bangla ? 'সম্পূর্ণ হিসাব প্রতিবেদন' : 'Complete account report', style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
          pw.Text(_date(DateTime.now().toIso8601String()), style: const pw.TextStyle(fontSize: 9)),
          pw.SizedBox(height: 12),
          pw.Table.fromTextArray(
            headers: [bangla ? 'সারসংক্ষেপ' : 'Summary', bangla ? 'পরিমাণ' : 'Value'],
            data: [
              [labels[0], '${stats['customers'] ?? 0}'],
              [labels[1], '${stats['areas'] ?? 0}'],
              [labels[2], _money(totalDue)],
              [labels[3], _money(collected)],
              [labels[4], _money(remaining)],
              [labels[5], '${stats['paid_customers'] ?? 0}'],
            ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            cellStyle: const pw.TextStyle(fontSize: 9),
            border: pw.TableBorder.all(color: PdfColors.grey400),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          ),
          pw.SizedBox(height: 18),
          pw.Text(bangla ? 'গ্রাহকদের বকেয়ার তালিকা' : 'Customer due list', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.Table.fromTextArray(
            headers: bangla ? ['নাম', 'এলাকা', 'মোট বাকি', 'জমা', 'অবশিষ্ট'] : ['Customer', 'Area', 'Original due', 'Collected', 'Remaining'],
            data: customers.map((customer) => [
              '${customer['name'] ?? ''}',
              '${customer['area_name'] ?? ''}',
              _money(customer['total_due_paisa']),
              _money(customer['total_paisa']),
              _money(customer['remaining_paisa']),
            ]).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            cellStyle: const pw.TextStyle(fontSize: 8),
            border: pw.TableBorder.all(color: PdfColors.grey400),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          ),
          pw.SizedBox(height: 18),
          pw.Text(bangla ? 'জমার বিস্তারিত' : 'Deposit transactions', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.Table.fromTextArray(
            headers: bangla ? ['ক্রমিক', 'তারিখ', 'গ্রাহক', 'জমা', 'মন্তব্য'] : ['No.', 'Date', 'Customer', 'Deposit', 'Remarks'],
            data: [
              for (var i = 0; i < rows.length; i++) [
                '${i + 1}',
                _date(rows[i]['deposited_at']),
                '${rows[i]['customer_name'] ?? ''}',
                _money(rows[i]['amount_paisa']),
                '${rows[i]['remarks'] ?? ''}',
              ],
            ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            cellStyle: const pw.TextStyle(fontSize: 8),
            border: pw.TableBorder.all(color: PdfColors.grey400),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          ),
        ],
      ),
    );

    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/shop_account_report.pdf');
    await file.writeAsBytes(await document.save(), flush: true);
    await Share.shareXFiles([XFile(file.path, mimeType: 'application/pdf')], text: storeName);
  }

  static Future<void> shareExcel({
    required String storeName,
    required List<Map<String, Object?>> rows,
    required List<Map<String, Object?>> customers,
    required Map<String, Object?> stats,
  }) async {
    final book = Excel.createExcel();
    final summary = book['Summary'];
    summary.appendRow([TextCellValue(storeName)]);
    summary.appendRow([TextCellValue('Metric'), TextCellValue('Value')]);
    final summaryRows = <List<CellValue>>[
      [TextCellValue('Customers'), IntCellValue((stats['customers'] as num?)?.toInt() ?? 0)],
      [TextCellValue('Areas'), IntCellValue((stats['areas'] as num?)?.toInt() ?? 0)],
      [TextCellValue('Total due (BDT)'), DoubleCellValue(((stats['total_due'] as num?)?.toDouble() ?? 0) / 100)],
      [TextCellValue('Collected (BDT)'), DoubleCellValue(((stats['total'] as num?)?.toDouble() ?? 0) / 100)],
      [TextCellValue('Remaining due (BDT)'), DoubleCellValue(((stats['remaining_due'] as num?)?.toDouble() ?? 0) / 100)],
      [TextCellValue('Fully paid customers'), IntCellValue((stats['paid_customers'] as num?)?.toInt() ?? 0)],
    ];
    for (final row in summaryRows) {
      summary.appendRow(row);
    }

    final customerSheet = book['Customers'];
    customerSheet.appendRow([
      TextCellValue('Customer'), TextCellValue('Father'), TextCellValue('Village'),
      TextCellValue('Area'), TextCellValue('Phone'), TextCellValue('Original due (BDT)'),
      TextCellValue('Collected (BDT)'), TextCellValue('Remaining (BDT)'),
    ]);
    for (final customer in customers) {
      customerSheet.appendRow([
        TextCellValue('${customer['name'] ?? ''}'),
        TextCellValue('${customer['father_name'] ?? ''}'),
        TextCellValue('${customer['village'] ?? ''}'),
        TextCellValue('${customer['area_name'] ?? ''}'),
        TextCellValue('${customer['phone'] ?? ''}'),
        DoubleCellValue(((customer['total_due_paisa'] as num?)?.toDouble() ?? 0) / 100),
        DoubleCellValue(((customer['total_paisa'] as num?)?.toDouble() ?? 0) / 100),
        DoubleCellValue(((customer['remaining_paisa'] as num?)?.toDouble() ?? 0) / 100),
      ]);
    }

    final depositSheet = book['Deposits'];
    depositSheet.appendRow([
      TextCellValue('No.'), TextCellValue('Date'), TextCellValue('Customer'),
      TextCellValue('Father'), TextCellValue('Village'), TextCellValue('Amount (BDT)'),
      TextCellValue('Remarks'),
    ]);
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      depositSheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(_date(row['deposited_at'])),
        TextCellValue('${row['customer_name'] ?? ''}'),
        TextCellValue('${row['father_name'] ?? ''}'),
        TextCellValue('${row['village'] ?? ''}'),
        DoubleCellValue(((row['amount_paisa'] as num?)?.toDouble() ?? 0) / 100),
        TextCellValue('${row['remarks'] ?? ''}'),
      ]);
    }

    final bytes = book.encode();
    if (bytes == null) throw StateError('Could not create Excel workbook');
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/shop_account_report.xlsx');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([
      XFile(file.path, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'),
    ], text: storeName);
  }
}
