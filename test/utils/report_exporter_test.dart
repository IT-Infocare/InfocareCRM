import 'dart:convert';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infocare_crm/models/analytics_snapshot.dart';
import 'package:infocare_crm/models/deal_model.dart';
import 'package:infocare_crm/models/quotation_model.dart';
import 'package:infocare_crm/utils/report_exporter.dart';

void main() {
  final sampleSnapshot = AnalyticsSnapshot(
    [
      DealModel(
        id: 'd1',
        customerName: 'Haroon',
        companyName: 'Sunday Mangrove',
        requirement: '137 CAM AND GRA',
        source: 'direct_visit',
        estimatedValue: 98000,
        stage: 'lost',
        daysInStage: 2,
        branch: 'Dubai, INFOCARE FZC, INFOCARE DXB, INFOCARE RAK',
        ownerName: 'Soniya',
        createdAt: DateTime(2026, 12, 11),
      ),
      DealModel(
        id: 'd2',
        customerName: 'Mr. Alex',
        companyName: 'Test Automation',
        requirement: '40 IP Camera',
        source: 'website',
        estimatedValue: 25000,
        stage: 'new',
        daysInStage: 1,
        branch: 'INFOCARE FZC',
        ownerName: 'System Administrator',
        createdAt: DateTime(2026, 12, 14),
      ),
    ],
    [
      QuotationModel(
        id: 'q1',
        quotationNumber: 'QT-2026-001',
        leadId: 'd2',
        customerId: 'c1',
        customerName: 'Test Automation',
        preparedBy: 'System Administrator',
        createdAt: DateTime(2026, 12, 15),
        validUntil: DateTime(2026, 12, 30),
        status: 'sent',
        items: const [],
        subtotal: 25000,
        vatAmount: 1250,
        totalAmount: 26250,
      ),
    ],
  );

  test(
    'ReportExporter.cleanBranch strips legacy multi-branch lists to single branch',
    () {
      expect(
        ReportExporter.cleanBranch(
          'Dubai, INFOCARE FZC, INFOCARE DXB, INFOCARE RAK',
        ),
        'Dubai',
      );
      expect(ReportExporter.cleanBranch('INFOCARE FZC'), 'INFOCARE FZC');
      expect(ReportExporter.cleanBranch(''), '-');
    },
  );

  test(
    'ReportExporter.buildExcel produces a valid multi-sheet .xlsx workbook',
    () {
      final bytes = ReportExporter.buildExcel(
        sampleSnapshot,
        branchLabel: 'All Branches',
      );
      expect(bytes.length, greaterThan(1000));
      // ZIP/XLSX magic header: "PK"
      expect(bytes[0], 0x50);
      expect(bytes[1], 0x4B);

      final decoded = Excel.decodeBytes(bytes);
      expect(
        decoded.tables.keys,
        containsAll(['Deals', 'Quotations', 'Summary']),
      );

      final dealsRows = decoded.tables['Deals']!.rows;
      // Row 3 is header, row 4 is Sunday Mangrove, row 5 is Test Automation
      expect(dealsRows[3][6]?.value.toString(), 'Branch');
      final branchCell0 = dealsRows[4][6]?.value.toString() ?? '';
      expect(branchCell0, 'Dubai');
      expect(branchCell0.contains(','), isFalse);
      expect(dealsRows[5][6]?.value.toString(), 'INFOCARE FZC');
    },
  );

  test('ReportExporter.buildPdf produces a valid %PDF document', () async {
    final bytes = await ReportExporter.buildPdf(
      sampleSnapshot,
      branchLabel: 'All Branches',
    );
    expect(bytes.length, greaterThan(500));
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });
}
