import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/analytics_snapshot.dart';
import 'date_utils.dart';
import 'lead_source_utils.dart';
import 'lead_stage_utils.dart';

class ReportExporter {
  static final _moneyFmt = NumberFormat('#,##0.00');

  /// Ensures a single clean branch name is displayed (never a comma-separated user branch list).
  static String cleanBranch(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return '-';
    if (!text.contains(',')) return text;
    final parts = text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return parts.isNotEmpty ? parts.first : text;
  }

  /// Replaces non-Latin1 punctuation so standard PDF Helvetica fonts render cleanly.
  static String _pdfSafe(String? input) {
    if (input == null || input.isEmpty) return '-';
    final s = input
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('•', '-')
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('\u00A0', ' ')
        .trim();
    if (s.isEmpty) return '-';
    final buf = StringBuffer();
    for (final code in s.runes) {
      if (code >= 32 && code <= 255) {
        buf.writeCharCode(code);
      } else if (code == 10 || code == 13 || code == 9) {
        buf.write(' ');
      }
    }
    final out = buf.toString().trim();
    return out.isEmpty ? '-' : out;
  }

  static String _periodLabel(DateTime? from, DateTime? to) {
    if (from == null && to == null) return 'All Time';
    final f = from != null ? AppDateUtils.formatFormDate(from) : 'Start';
    final t = to != null ? AppDateUtils.formatFormDate(to) : 'Present';
    return '$f to $t';
  }

  /// Generates a native multi-sheet Excel (`.xlsx`) workbook containing:
  /// 1. `Deals` — all leads/deals with single branch name & totals
  /// 2. `Quotations` — all quotations & totals
  /// 3. `Summary` — executive KPI overview
  static Uint8List buildExcel(
    AnalyticsSnapshot s, {
    String? branchLabel,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    excel.rename(defaultSheet, 'Deals');

    final titleStyle = CellStyle(
      bold: true,
      fontSize: 13,
      fontColorHex: ExcelColor.fromHexString('#0F766E'),
    );
    final metaStyle = CellStyle(
      italic: true,
      fontSize: 10,
      fontColorHex: ExcelColor.fromHexString('#475569'),
    );
    final headerStyle = CellStyle(
      bold: true,
      fontSize: 11,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#0F766E'),
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
    );
    final totalStyle = CellStyle(
      bold: true,
      fontSize: 11,
      backgroundColorHex: ExcelColor.fromHexString('#F1F5F9'),
    );

    final period = _periodLabel(dateFrom, dateTo);
    final branchInfo = (branchLabel ?? '').trim().isEmpty
        ? 'All Branches'
        : branchLabel!.trim();
    final generatedOn = AppDateUtils.formatFormDate(DateTime.now());

    // ---- Sheet 1: Deals ----
    final dealsSheet = excel['Deals'];
    dealsSheet.appendRow([TextCellValue('InfoCare CRM - Deals & Leads Report')]);
    dealsSheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
        .cellStyle = titleStyle;
    dealsSheet.appendRow([
      TextCellValue(
        'Branch: $branchInfo  |  Period: $period  |  Generated: $generatedOn',
      ),
    ]);
    dealsSheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1))
        .cellStyle = metaStyle;
    dealsSheet.appendRow([TextCellValue('')]);

    const dealHeaders = [
      'Created',
      'Company',
      'Customer',
      'Requirement',
      'Source',
      'Stage',
      'Branch',
      'Owner',
      'Value (AED)',
    ];
    dealsSheet.appendRow(dealHeaders.map((h) => TextCellValue(h)).toList());
    for (int col = 0; col < dealHeaders.length; col++) {
      dealsSheet
          .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 3))
          .cellStyle = headerStyle;
    }

    double totalDealValue = 0;
    for (final d in s.deals) {
      final val = d.estimatedValue.toDouble();
      totalDealValue += val;
      dealsSheet.appendRow([
        TextCellValue(AppDateUtils.formatFormDate(d.createdAt)),
        TextCellValue(
          (d.companyName ?? '').trim().isNotEmpty ? d.companyName!.trim() : '-',
        ),
        TextCellValue(d.customerName.isNotEmpty ? d.customerName : '-'),
        TextCellValue(d.requirement.isNotEmpty ? d.requirement : '-'),
        TextCellValue(LeadSourceUtils.getLabel(d.source)),
        TextCellValue(LeadStageUtils.getLabel(d.stage)),
        TextCellValue(cleanBranch(d.branch)),
        TextCellValue(d.ownerName.isNotEmpty ? d.ownerName : 'Unassigned'),
        DoubleCellValue(val),
      ]);
    }

    final dealTotalRowIdx = 4 + s.deals.length;
    dealsSheet.appendRow([
      TextCellValue('Total (${s.deals.length} deals)'),
      TextCellValue(''),
      TextCellValue(''),
      TextCellValue(''),
      TextCellValue(''),
      TextCellValue(''),
      TextCellValue(''),
      TextCellValue(''),
      DoubleCellValue(totalDealValue),
    ]);
    for (int col = 0; col < dealHeaders.length; col++) {
      dealsSheet
          .cell(
            CellIndex.indexByColumnRow(
              columnIndex: col,
              rowIndex: dealTotalRowIdx,
            ),
          )
          .cellStyle = totalStyle;
    }

    const dealColWidths = [14.0, 26.0, 22.0, 36.0, 16.0, 16.0, 18.0, 18.0, 16.0];
    for (int i = 0; i < dealColWidths.length; i++) {
      dealsSheet.setColumnWidth(i, dealColWidths[i]);
    }

    // ---- Sheet 2: Quotations ----
    final quotesSheet = excel['Quotations'];
    quotesSheet.appendRow([TextCellValue('InfoCare CRM - Quotations Report')]);
    quotesSheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
        .cellStyle = titleStyle;
    quotesSheet.appendRow([
      TextCellValue(
        'Branch: $branchInfo  |  Period: $period  |  Generated: $generatedOn',
      ),
    ]);
    quotesSheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1))
        .cellStyle = metaStyle;
    quotesSheet.appendRow([TextCellValue('')]);

    const quoteHeaders = [
      'Created',
      'Number',
      'Customer',
      'Status',
      'Prepared By',
      'Total (AED)',
    ];
    quotesSheet.appendRow(quoteHeaders.map((h) => TextCellValue(h)).toList());
    for (int col = 0; col < quoteHeaders.length; col++) {
      quotesSheet
          .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 3))
          .cellStyle = headerStyle;
    }

    double totalQuoteValue = 0;
    for (final q in s.quotes) {
      final val = q.totalAmount.toDouble();
      totalQuoteValue += val;
      quotesSheet.appendRow([
        TextCellValue(AppDateUtils.formatFormDate(q.createdAt)),
        TextCellValue(q.quotationNumber),
        TextCellValue(q.customerName),
        TextCellValue(q.status.replaceAll('_', ' ').toUpperCase()),
        TextCellValue(q.preparedBy),
        DoubleCellValue(val),
      ]);
    }

    final quoteTotalRowIdx = 4 + s.quotes.length;
    quotesSheet.appendRow([
      TextCellValue('Total (${s.quotes.length} quotations)'),
      TextCellValue(''),
      TextCellValue(''),
      TextCellValue(''),
      TextCellValue(''),
      DoubleCellValue(totalQuoteValue),
    ]);
    for (int col = 0; col < quoteHeaders.length; col++) {
      quotesSheet
          .cell(
            CellIndex.indexByColumnRow(
              columnIndex: col,
              rowIndex: quoteTotalRowIdx,
            ),
          )
          .cellStyle = totalStyle;
    }

    const quoteColWidths = [14.0, 20.0, 26.0, 18.0, 20.0, 16.0];
    for (int i = 0; i < quoteColWidths.length; i++) {
      quotesSheet.setColumnWidth(i, quoteColWidths[i]);
    }

    // ---- Sheet 3: Summary ----
    final summarySheet = excel['Summary'];
    summarySheet.appendRow([TextCellValue('InfoCare CRM - Executive Summary')]);
    summarySheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
        .cellStyle = titleStyle;
    summarySheet.appendRow([
      TextCellValue(
        'Branch: $branchInfo  |  Period: $period  |  Generated: $generatedOn',
      ),
    ]);
    summarySheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1))
        .cellStyle = metaStyle;
    summarySheet.appendRow([TextCellValue('')]);

    summarySheet.appendRow([TextCellValue('Metric'), TextCellValue('Value')]);
    summarySheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 3))
        .cellStyle = headerStyle;
    summarySheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 3))
        .cellStyle = headerStyle;

    final metrics = <(String, CellValue)>[
      ('Total Deals', IntCellValue(s.deals.length)),
      ('Open Deals', IntCellValue(s.openDeals.length)),
      ('Open Pipeline Value (AED)', DoubleCellValue(s.openValue.toDouble())),
      ('Won Deals', IntCellValue(s.wonDeals.length)),
      ('Won Revenue (AED)', DoubleCellValue(s.wonValue.toDouble())),
      ('Lost Deals', IntCellValue(s.lostCount)),
      ('Win Rate (%)', DoubleCellValue(double.parse(s.winRate.toStringAsFixed(1)))),
      ('Average Deal Size (AED)', DoubleCellValue(double.parse(s.avgDealSize.toStringAsFixed(2)))),
      ('Total Quotations', IntCellValue(s.quotes.length)),
      ('Quotes Sent', IntCellValue(s.quotesSent)),
      ('Total Quotes Value (AED)', DoubleCellValue(s.quotesValue.toDouble())),
      ('Quote Approval Rate (%)', DoubleCellValue(double.parse(s.approvalRate.toStringAsFixed(1)))),
    ];
    for (final (label, value) in metrics) {
      summarySheet.appendRow([TextCellValue(label), value]);
    }
    summarySheet.setColumnWidth(0, 30);
    summarySheet.setColumnWidth(1, 20);

    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? const <int>[]);
  }

  /// Generates a formatted landscape A4 PDF report containing executive KPIs,
  /// the Deals / Leads table (with single branch per lead), and Quotations table.
  static Future<Uint8List> buildPdf(
    AnalyticsSnapshot s, {
    String? branchLabel,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    final doc = pw.Document(
      title: 'InfoCare CRM Report',
      author: 'InfoCare CRM',
    );

    final teal = PdfColor.fromHex('#0F766E');
    final lightTeal = PdfColor.fromHex('#F0FDFA');
    final borderGrey = PdfColor.fromHex('#CBD5E1');
    final stripeGrey = PdfColor.fromHex('#F8FAFC');
    final textDark = PdfColor.fromHex('#0F172A');
    final textMuted = PdfColor.fromHex('#475569');

    final period = _periodLabel(dateFrom, dateTo);
    final branchInfo = _pdfSafe(
      (branchLabel ?? '').trim().isEmpty ? 'All Branches' : branchLabel!.trim(),
    );
    final generatedOn = AppDateUtils.formatFormDate(DateTime.now());

    final totalDealVal = s.deals.fold<double>(
      0,
      (sum, d) => sum + d.estimatedValue.toDouble(),
    );
    final totalQuoteVal = s.quotes.fold<double>(
      0,
      (sum, q) => sum + q.totalAmount.toDouble(),
    );

    pw.Widget kpiBox(String label, String value) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: pw.BoxDecoration(
            color: lightTeal,
            border: pw.Border.all(color: borderGrey, width: 0.6),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                label,
                style: pw.TextStyle(fontSize: 7.5, color: textMuted),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                value,
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: teal,
                ),
              ),
            ],
          ),
        ),
      );
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        header: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 12),
          padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: pw.BoxDecoration(
            color: teal,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'InfoCare CRM - Business Report',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'Branch: $branchInfo   |   Period: $period',
                    style: const pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
              pw.Text(
                'Generated: $generatedOn',
                style: const pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: borderGrey, width: 0.6),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'InfoCare CRM',
                style: pw.TextStyle(fontSize: 8, color: textMuted),
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: pw.TextStyle(fontSize: 8, color: textMuted),
              ),
            ],
          ),
        ),
        build: (context) => [
          // KPI Row
          pw.Row(
            children: [
              kpiBox('Total Deals', '${s.deals.length} (${s.openDeals.length} open)'),
              pw.SizedBox(width: 8),
              kpiBox('Open Pipeline', 'AED ${_moneyFmt.format(s.openValue)}'),
              pw.SizedBox(width: 8),
              kpiBox('Won Revenue', 'AED ${_moneyFmt.format(s.wonValue)}'),
              pw.SizedBox(width: 8),
              kpiBox('Win Rate', '${s.winRate.toStringAsFixed(1)}%'),
              pw.SizedBox(width: 8),
              kpiBox('Quotations', '${s.quotes.length} (AED ${_moneyFmt.format(s.quotesValue)})'),
            ],
          ),
          pw.SizedBox(height: 16),

          // Deals / Leads Table
          pw.Text(
            'Deals & Leads (${s.deals.length})',
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: textDark,
            ),
          ),
          pw.SizedBox(height: 6),
          if (s.deals.isEmpty)
            pw.Text(
              'No deals or leads recorded for the selected filters.',
              style: pw.TextStyle(fontSize: 9, color: textMuted),
            )
          else
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: borderGrey, width: 0.5),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
              ),
              headerDecoration: pw.BoxDecoration(color: teal),
              cellStyle: pw.TextStyle(fontSize: 7.5, color: textDark),
              oddRowDecoration: pw.BoxDecoration(color: stripeGrey),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 5,
                vertical: 4,
              ),
              columnWidths: {
                0: const pw.FixedColumnWidth(56),
                1: const pw.FlexColumnWidth(1.5),
                2: const pw.FlexColumnWidth(1.2),
                3: const pw.FlexColumnWidth(2.1),
                4: const pw.FixedColumnWidth(66),
                5: const pw.FixedColumnWidth(66),
                6: const pw.FixedColumnWidth(76),
                7: const pw.FixedColumnWidth(66),
                8: const pw.FixedColumnWidth(64),
              },
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerLeft,
                3: pw.Alignment.centerLeft,
                4: pw.Alignment.centerLeft,
                5: pw.Alignment.centerLeft,
                6: pw.Alignment.centerLeft,
                7: pw.Alignment.centerLeft,
                8: pw.Alignment.centerRight,
              },
              headers: const [
                'Created',
                'Company',
                'Customer',
                'Requirement',
                'Source',
                'Stage',
                'Branch',
                'Owner',
                'Value (AED)',
              ],
              data: [
                ...s.deals.map(
                  (d) => [
                    AppDateUtils.formatFormDate(d.createdAt),
                    _pdfSafe(d.companyName),
                    _pdfSafe(d.customerName),
                    _pdfSafe(d.requirement),
                    _pdfSafe(LeadSourceUtils.getLabel(d.source)),
                    _pdfSafe(LeadStageUtils.getLabel(d.stage)),
                    _pdfSafe(cleanBranch(d.branch)),
                    _pdfSafe(d.ownerName.isEmpty ? 'Unassigned' : d.ownerName),
                    _moneyFmt.format(d.estimatedValue),
                  ],
                ),
                [
                  'Total',
                  '${s.deals.length} deals',
                  '',
                  '',
                  '',
                  '',
                  '',
                  '',
                  _moneyFmt.format(totalDealVal),
                ],
              ],
            ),

          pw.SizedBox(height: 18),

          // Quotations Table
          pw.Text(
            'Quotations (${s.quotes.length})',
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: textDark,
            ),
          ),
          pw.SizedBox(height: 6),
          if (s.quotes.isEmpty)
            pw.Text(
              'No quotations recorded for the selected filters.',
              style: pw.TextStyle(fontSize: 9, color: textMuted),
            )
          else
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(color: borderGrey, width: 0.5),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
              ),
              headerDecoration: pw.BoxDecoration(color: teal),
              cellStyle: pw.TextStyle(fontSize: 8, color: textDark),
              oddRowDecoration: pw.BoxDecoration(color: stripeGrey),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 4,
              ),
              cellAlignments: {
                5: pw.Alignment.centerRight,
              },
              headers: const [
                'Created',
                'Number',
                'Customer',
                'Status',
                'Prepared By',
                'Total (AED)',
              ],
              data: [
                ...s.quotes.map(
                  (q) => [
                    AppDateUtils.formatFormDate(q.createdAt),
                    _pdfSafe(q.quotationNumber),
                    _pdfSafe(q.customerName),
                    _pdfSafe(q.status.replaceAll('_', ' ').toUpperCase()),
                    _pdfSafe(q.preparedBy),
                    _moneyFmt.format(q.totalAmount),
                  ],
                ),
                [
                  'Total',
                  '${s.quotes.length} quotations',
                  '',
                  '',
                  '',
                  _moneyFmt.format(totalQuoteVal),
                ],
              ],
            ),
        ],
      ),
    );

    return doc.save();
  }
}
