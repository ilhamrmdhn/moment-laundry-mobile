import 'dart:io';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/constants/app_config.dart';
import '../core/utils/currency_helper.dart';
import '../core/utils/whatsapp_helper.dart';
import '../models/expense_model.dart';
import '../models/transaction_model.dart';

class ExcelExportService {
  /// Generate and share Excel workbook (.xlsx) with 3 sheets:
  /// 1. Ringkasan Laba Rugi
  /// 2. Pemasukan
  /// 3. Pengeluaran
  static Future<void> exportFinancialReport({
    required String periodLabel,
    required String selectedPeriod,
    required List<TransactionModel> incomeTransactions,
    required List<ExpenseModel> expenses,
    required num totalIncome,
    required num cashIncome,
    required num nonCashIncome,
    required num totalExpense,
    required num netProfit,
    required bool isProfitable,
  }) async {
    final excel = Excel.createExcel();
    final sheetSummary = excel['Ringkasan Laba Rugi'];
    excel.delete('Sheet1');

    // Palette & Styling
    final primaryColor = ExcelColor.fromHexString('FF0284C7');
    final tableHeaderBg = ExcelColor.fromHexString('FF0284C7');
    final zebraBg = ExcelColor.fromHexString('FFF8FAFC');
    final totalBg = ExcelColor.fromHexString('FFE0F2FE');
    final borderGray = ExcelColor.fromHexString('FFCBD5E1');
    final profitBg = ExcelColor.fromHexString('FFDCFCE7');
    final profitText = ExcelColor.fromHexString('FF15803D');
    final deficitBg = ExcelColor.fromHexString('FFFEE2E2');
    final deficitText = ExcelColor.fromHexString('FFB91C1C');

    final thinBorder = Border(
      borderStyle: BorderStyle.Thin,
      borderColorHex: borderGray,
    );

    final titleStyle = CellStyle(
      fontColorHex: primaryColor,
      bold: true,
      fontSize: 14,
      verticalAlign: VerticalAlign.Center,
    );

    final metaStyle = CellStyle(
      fontColorHex: ExcelColor.fromHexString('FF64748B'),
      fontSize: 10,
      verticalAlign: VerticalAlign.Center,
    );

    final tableHeaderCenter = CellStyle(
      backgroundColorHex: tableHeaderBg,
      fontColorHex: ExcelColor.white,
      bold: true,
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
    );

    final tableHeaderLeft = CellStyle(
      backgroundColorHex: tableHeaderBg,
      fontColorHex: ExcelColor.white,
      bold: true,
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
    );

    final tableHeaderRight = CellStyle(
      backgroundColorHex: tableHeaderBg,
      fontColorHex: ExcelColor.white,
      bold: true,
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Right,
      verticalAlign: VerticalAlign.Center,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
    );

    final cellLeft = CellStyle(
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
    );

    final cellLeftZebra = CellStyle(
      backgroundColorHex: zebraBg,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
    );

    final cellCenter = CellStyle(
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
    );

    final cellCenterZebra = CellStyle(
      backgroundColorHex: zebraBg,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
    );

    final cellRight = CellStyle(
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Right,
      verticalAlign: VerticalAlign.Center,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
    );

    final cellRightZebra = CellStyle(
      backgroundColorHex: zebraBg,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Right,
      verticalAlign: VerticalAlign.Center,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
    );

    final totalRowLeft = CellStyle(
      backgroundColorHex: totalBg,
      bold: true,
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
    );

    final totalRowRight = CellStyle(
      backgroundColorHex: totalBg,
      bold: true,
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Right,
      verticalAlign: VerticalAlign.Center,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
    );

    String exportDateStr;
    try {
      exportDateStr = DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(DateTime.now());
    } catch (_) {
      exportDateStr = DateFormat('dd MMMM yyyy, HH:mm').format(DateTime.now());
    }

    // --- SHEET 1: RINGKASAN LABA RUGI ---
    sheetSummary.setColumnWidth(0, 38.0);
    sheetSummary.setColumnWidth(1, 26.0);

    sheetSummary.setRowHeight(0, 26.0);
    sheetSummary.updateCell(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      TextCellValue('LAPORAN KEUANGAN - ${AppConfig.appName.toUpperCase()}'),
      cellStyle: titleStyle,
    );
    sheetSummary.setRowHeight(1, 18.0);
    sheetSummary.updateCell(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1),
      TextCellValue('Periode: $periodLabel'),
      cellStyle: metaStyle,
    );
    sheetSummary.setRowHeight(2, 18.0);
    sheetSummary.updateCell(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 2),
      TextCellValue('Tanggal Ekspor: $exportDateStr'),
      cellStyle: metaStyle,
    );

    sheetSummary.setRowHeight(4, 26.0);
    sheetSummary.updateCell(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 4),
      TextCellValue('INDIKATOR KEUANGAN'),
      cellStyle: tableHeaderLeft,
    );
    sheetSummary.updateCell(
      CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 4),
      TextCellValue('NOMINAL (RP)'),
      cellStyle: tableHeaderRight,
    );

    final summaryItems = [
      {'label': 'Total Pemasukan', 'val': CurrencyHelper.formatRupiah(totalIncome), 'isBold': true, 'isHighlight': false},
      {'label': '  • Kas Tunai', 'val': CurrencyHelper.formatRupiah(cashIncome), 'isBold': false, 'isHighlight': false},
      {'label': '  • Non-Tunai (QRIS / Transfer)', 'val': CurrencyHelper.formatRupiah(nonCashIncome), 'isBold': false, 'isHighlight': false},
      {'label': 'Total Pengeluaran', 'val': CurrencyHelper.formatRupiah(totalExpense), 'isBold': true, 'isHighlight': false},
      {
        'label': 'Laba Bersih (Net Profit)',
        'val': CurrencyHelper.formatRupiah(netProfit),
        'isBold': true,
        'isHighlight': true,
      },
      {
        'label': 'Status Finansial',
        'val': netProfit > 0
            ? 'SURPLUS'
            : netProfit < 0
                ? 'DEFISIT'
                : 'IMPAS',
        'isBold': true,
        'isHighlight': true,
      },
    ];

    for (int i = 0; i < summaryItems.length; i++) {
      final r = 5 + i;
      sheetSummary.setRowHeight(r, 22.0);
      final item = summaryItems[i];
      final isHighlight = item['isHighlight'] as bool;
      final isBold = item['isBold'] as bool;
      final isZebra = i % 2 == 1;

      CellStyle lStyle;
      CellStyle rStyle;

      if (isHighlight) {
        final bg = netProfit < 0 ? deficitBg : profitBg;
        final fg = netProfit < 0 ? deficitText : profitText;
        lStyle = CellStyle(
          backgroundColorHex: bg,
          bold: true,
          fontSize: 10,
          horizontalAlign: HorizontalAlign.Left,
          verticalAlign: VerticalAlign.Center,
          leftBorder: thinBorder,
          rightBorder: thinBorder,
          topBorder: thinBorder,
          bottomBorder: thinBorder,
        );
        rStyle = CellStyle(
          backgroundColorHex: bg,
          fontColorHex: fg,
          bold: true,
          fontSize: 10,
          horizontalAlign: HorizontalAlign.Right,
          verticalAlign: VerticalAlign.Center,
          leftBorder: thinBorder,
          rightBorder: thinBorder,
          topBorder: thinBorder,
          bottomBorder: thinBorder,
        );
      } else {
        lStyle = CellStyle(
          backgroundColorHex: isZebra ? zebraBg : ExcelColor.white,
          bold: isBold,
          fontSize: 10,
          horizontalAlign: HorizontalAlign.Left,
          verticalAlign: VerticalAlign.Center,
          leftBorder: thinBorder,
          rightBorder: thinBorder,
          topBorder: thinBorder,
          bottomBorder: thinBorder,
        );
        rStyle = CellStyle(
          backgroundColorHex: isZebra ? zebraBg : ExcelColor.white,
          bold: isBold,
          fontSize: 10,
          horizontalAlign: HorizontalAlign.Right,
          verticalAlign: VerticalAlign.Center,
          leftBorder: thinBorder,
          rightBorder: thinBorder,
          topBorder: thinBorder,
          bottomBorder: thinBorder,
        );
      }

      sheetSummary.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: r),
        TextCellValue(item['label'] as String),
        cellStyle: lStyle,
      );
      sheetSummary.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: r),
        TextCellValue(item['val'] as String),
        cellStyle: rStyle,
      );
    }

    // --- SHEET 2: PEMASUKAN ---
    final sheetIncome = excel['Pemasukan'];
    sheetIncome.setColumnWidth(0, 7.0);   // No
    sheetIncome.setColumnWidth(1, 22.0);  // No. Invoice
    sheetIncome.setColumnWidth(2, 20.0);  // Tanggal & Waktu
    sheetIncome.setColumnWidth(3, 24.0);  // Nama Pelanggan
    sheetIncome.setColumnWidth(4, 18.0);  // No. Telepon / WA
    sheetIncome.setColumnWidth(5, 42.0);  // Rincian Layanan
    sheetIncome.setColumnWidth(6, 16.0);  // Metode Bayar
    sheetIncome.setColumnWidth(7, 22.0);  // Nominal Tagihan

    sheetIncome.setRowHeight(0, 26.0);
    sheetIncome.updateCell(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      TextCellValue('RINCIAN PEMASUKAN - ${AppConfig.appName.toUpperCase()}'),
      cellStyle: titleStyle,
    );
    sheetIncome.setRowHeight(1, 18.0);
    sheetIncome.updateCell(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1),
      TextCellValue('Periode: $periodLabel'),
      cellStyle: metaStyle,
    );

    sheetIncome.setRowHeight(3, 26.0);
    final incomeHeaders = [
      'No',
      'No. Invoice',
      'Tanggal & Waktu',
      'Nama Pelanggan',
      'No. Telepon / WA',
      'Rincian Layanan',
      'Metode Bayar',
      'Nominal Tagihan (Rp)',
    ];
    for (int c = 0; c < incomeHeaders.length; c++) {
      final style = (c == 0 || c == 1 || c == 2 || c == 4 || c == 6)
          ? tableHeaderCenter
          : (c == 7 ? tableHeaderRight : tableHeaderLeft);
      sheetIncome.updateCell(
        CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 3),
        TextCellValue(incomeHeaders[c]),
        cellStyle: style,
      );
    }

    for (int i = 0; i < incomeTransactions.length; i++) {
      final tx = incomeTransactions[i];
      final r = 4 + i;
      sheetIncome.setRowHeight(r, 22.0);
      final isZebra = i % 2 == 1;

      final dateStr = tx.createdAt != null
          ? DateFormat('dd-MM-yyyy HH:mm').format(tx.createdAt!.toLocal())
          : '-';
      final itemsStr = tx.items != null && tx.items!.isNotEmpty
          ? tx.items!
              .map((it) =>
                  '${it.service?.name ?? "Layanan"} (${it.formattedQuantity} ${it.service?.unitDisplayName ?? ""})')
              .join(', ')
          : 'Layanan Laundry';
      final method =
          tx.paymentMethod?.isNotEmpty == true ? tx.paymentMethod! : 'Tunai';

      sheetIncome.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: r),
        IntCellValue(i + 1),
        cellStyle: isZebra ? cellCenterZebra : cellCenter,
      );
      sheetIncome.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: r),
        TextCellValue(tx.invoiceNumber),
        cellStyle: isZebra ? cellCenterZebra : cellCenter,
      );
      sheetIncome.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: r),
        TextCellValue(dateStr),
        cellStyle: isZebra ? cellCenterZebra : cellCenter,
      );
      sheetIncome.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: r),
        TextCellValue(tx.customer?.name ?? 'Pelanggan Umum'),
        cellStyle: isZebra ? cellLeftZebra : cellLeft,
      );
      sheetIncome.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: r),
        TextCellValue(tx.customer?.phone != null
            ? WhatsAppHelper.formatDisplayPhone(tx.customer!.phone)
            : '-'),
        cellStyle: isZebra ? cellCenterZebra : cellCenter,
      );
      sheetIncome.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: r),
        TextCellValue(itemsStr),
        cellStyle: isZebra ? cellLeftZebra : cellLeft,
      );
      sheetIncome.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: r),
        TextCellValue(method),
        cellStyle: isZebra ? cellCenterZebra : cellCenter,
      );
      sheetIncome.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: r),
        TextCellValue(CurrencyHelper.formatRupiah(tx.totalAmount)),
        cellStyle: isZebra ? cellRightZebra : cellRight,
      );
    }

    final totalIncomeRow = 4 + incomeTransactions.length;
    sheetIncome.setRowHeight(totalIncomeRow, 26.0);
    final incomeMergeStart = CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalIncomeRow);
    final incomeMergeEnd = CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: totalIncomeRow);
    sheetIncome.merge(incomeMergeStart, incomeMergeEnd, customValue: TextCellValue('TOTAL PEMASUKAN'));
    sheetIncome.setMergedCellStyle(incomeMergeStart, totalRowLeft);
    sheetIncome.updateCell(
      CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: totalIncomeRow),
      TextCellValue(CurrencyHelper.formatRupiah(totalIncome)),
      cellStyle: totalRowRight,
    );

    // --- SHEET 3: PENGELUARAN ---
    final sheetExpense = excel['Pengeluaran'];
    sheetExpense.setColumnWidth(0, 7.0);   // No
    sheetExpense.setColumnWidth(1, 18.0);  // Tanggal Biaya
    sheetExpense.setColumnWidth(2, 42.0);  // Deskripsi / Catatan
    sheetExpense.setColumnWidth(3, 22.0);  // Nominal Biaya

    sheetExpense.setRowHeight(0, 26.0);
    sheetExpense.updateCell(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      TextCellValue('RINCIAN PENGELUARAN OPERASIONAL - ${AppConfig.appName.toUpperCase()}'),
      cellStyle: titleStyle,
    );
    sheetExpense.setRowHeight(1, 18.0);
    sheetExpense.updateCell(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1),
      TextCellValue('Periode: $periodLabel'),
      cellStyle: metaStyle,
    );

    sheetExpense.setRowHeight(3, 26.0);
    final expenseHeaders = [
      'No',
      'Tanggal Biaya',
      'Deskripsi / Catatan Biaya',
      'Nominal Biaya (Rp)',
    ];
    for (int c = 0; c < expenseHeaders.length; c++) {
      final style = (c == 0 || c == 1)
          ? tableHeaderCenter
          : (c == 3 ? tableHeaderRight : tableHeaderLeft);
      sheetExpense.updateCell(
        CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 3),
        TextCellValue(expenseHeaders[c]),
        cellStyle: style,
      );
    }

    for (int i = 0; i < expenses.length; i++) {
      final exp = expenses[i];
      final r = 4 + i;
      sheetExpense.setRowHeight(r, 22.0);
      final isZebra = i % 2 == 1;

      final dateStr =
          DateFormat('dd-MM-yyyy').format(exp.expenseDate.toLocal());

      sheetExpense.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: r),
        IntCellValue(i + 1),
        cellStyle: isZebra ? cellCenterZebra : cellCenter,
      );
      sheetExpense.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: r),
        TextCellValue(dateStr),
        cellStyle: isZebra ? cellCenterZebra : cellCenter,
      );
      sheetExpense.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: r),
        TextCellValue(exp.description),
        cellStyle: isZebra ? cellLeftZebra : cellLeft,
      );
      sheetExpense.updateCell(
        CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: r),
        TextCellValue(CurrencyHelper.formatRupiah(exp.amount)),
        cellStyle: isZebra ? cellRightZebra : cellRight,
      );
    }

    final totalExpenseRow = 4 + expenses.length;
    sheetExpense.setRowHeight(totalExpenseRow, 26.0);
    final expMergeStart = CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalExpenseRow);
    final expMergeEnd = CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: totalExpenseRow);
    sheetExpense.merge(expMergeStart, expMergeEnd, customValue: TextCellValue('TOTAL PENGELUARAN'));
    sheetExpense.setMergedCellStyle(expMergeStart, totalRowLeft);
    sheetExpense.updateCell(
      CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: totalExpenseRow),
      TextCellValue(CurrencyHelper.formatRupiah(totalExpense)),
      cellStyle: totalRowRight,
    );

    final fileBytes = excel.save();
    if (fileBytes == null) {
      throw Exception('Gagal membuat berkas Excel.');
    }

    final tempDir = await getTemporaryDirectory();
    final sanitizedTag = selectedPeriod.toLowerCase();
    final dateTag = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'Laporan_Keuangan_${sanitizedTag}_$dateTag.xlsx';
    final file = File('${tempDir.path}/$fileName');
    await file.writeAsBytes(fileBytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Laporan Keuangan ${AppConfig.appName} ($periodLabel)',
        text: 'Laporan Keuangan ${AppConfig.appName} periode $periodLabel terlampir.',
      ),
    );
  }
}
