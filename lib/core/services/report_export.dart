import 'dart:io';
import 'package:excel/excel.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

class ReportExport {
  static Future<void> sharePdf({required String storeName, required String owner, required List<Map<String,Object?>> rows, required bool bangla}) async {
    final doc = pw.Document();
    pw.Font? bengali;
    try { final data = await rootBundle.load('assets/fonts/NotoSansBengali.ttf'); bengali = pw.Font.ttf(data); } catch (_) {}
    final base = bengali ?? pw.Font.helvetica();
    final bold = bengali ?? pw.Font.helveticaBold();
    doc.addPage(pw.MultiPage(pageFormat: PdfPageFormat.a4, theme: pw.ThemeData.withFont(base:base,bold:bold), build:(context)=>[
      pw.Text(storeName,style:pw.TextStyle(fontSize:20,fontWeight:pw.FontWeight.bold)),
      if(owner.isNotEmpty) pw.Text('${bangla?'মালিক':'Proprietor'}: $owner'),
      pw.SizedBox(height:8), pw.Text(bangla?'জমার প্রতিবেদন':'Deposit report',style:pw.TextStyle(fontSize:16,fontWeight:pw.FontWeight.bold)),
      pw.SizedBox(height:12),
      pw.Table.fromTextArray(headers:[bangla?'ক্রমিক':'No.',bangla?'তারিখ':'Date',bangla?'নাম':'Customer',bangla?'জমা':'Deposit',bangla?'মন্তব্য':'Remarks'],
        data:[for(var i=0;i<rows.length;i++) [ '${i+1}', (rows[i]['deposited_at'] as String).substring(0,10), rows[i]['customer_name']??'', '৳${((rows[i]['amount_paisa'] as num)/100).toStringAsFixed(2)}', rows[i]['remarks']??'']],
        headerStyle:pw.TextStyle(fontWeight:pw.FontWeight.bold), cellStyle:const pw.TextStyle(fontSize:8), border:pw.TableBorder.all(color:PdfColors.grey400), headerDecoration:const pw.BoxDecoration(color:PdfColors.grey300)),
    ]));
    final dir=await getTemporaryDirectory(); final file=File('${dir.path}/shop_deposit_report.pdf'); await file.writeAsBytes(await doc.save());
    await Share.shareXFiles([XFile(file.path)],text:storeName);
  }
  static Future<void> shareExcel({required String storeName, required List<Map<String,Object?>> rows}) async {
    final book=Excel.createExcel(); final sheet=book['Deposits'];
    sheet.appendRow(['No.','Date','Customer','Father','Village','Amount (BDT)','Remarks'].map((e)=>TextCellValue(e)).toList());
    for(var i=0;i<rows.length;i++){final r=rows[i];sheet.appendRow([IntCellValue(i+1),TextCellValue((r['deposited_at'] as String).substring(0,10)),TextCellValue('${r['customer_name']??''}'),TextCellValue('${r['father_name']??''}'),TextCellValue('${r['village']??''}'),DoubleCellValue((r['amount_paisa'] as num)/100),TextCellValue('${r['remarks']??''}')]);}
    final bytes=book.encode(); if(bytes==null) throw StateError('Could not create Excel workbook');
    final dir=await getTemporaryDirectory(); final file=File('${dir.path}/shop_deposit_report.xlsx'); await file.writeAsBytes(bytes,flush:true); await Share.shareXFiles([XFile(file.path)],text:storeName);
  }
}
