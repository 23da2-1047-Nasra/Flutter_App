import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../constants/payment_assets.dart';
import '../models/order.dart';

/// Builds a branded printable PDF receipt for a completed order.
class OrderReceiptService {
  static const String _logoAsset = 'assets/images/app_logo/lo.png';

  Future<Uint8List> buildReceiptPdf({
    required Order order,
    required String Function(double) formatMoney,
    String currencyCode = 'USD',
  }) async {
    final pdf = pw.Document();
    final dateFmt = DateFormat('EEEE, MMMM d, yyyy');
    final timeFmt = DateFormat('h:mm a');
    final createdDate = dateFmt.format(order.createdAt);
    final createdTime = timeFmt.format(order.createdAt);
    final logo = await _loadLogo();

    final itemCount = order.items.fold<int>(0, (sum, i) => sum + i.quantity);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 42, vertical: 40),
        build: (context) => [
          _header(logo, order, createdDate, createdTime),
          pw.SizedBox(height: 22),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(child: _sectionOrderDetails(order, currencyCode)),
              pw.SizedBox(width: 14),
              pw.Expanded(child: _sectionPaymentShipping(order)),
            ],
          ),
          pw.SizedBox(height: 22),
          _sectionItemsTable(order, formatMoney, itemCount),
          pw.SizedBox(height: 18),
          _sectionTotals(order, formatMoney),
          pw.SizedBox(height: 28),
          pw.Center(
            child: pw.Text(
              'Thank you for shopping with Luxe Loom!',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey700,
              ),
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Center(
            child: pw.Text(
              'Keep this receipt for your records.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  Future<pw.MemoryImage?> _loadLogo() async {
    try {
      final data = await rootBundle.load(_logoAsset);
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  pw.Widget _header(
    pw.MemoryImage? logo,
    Order order,
    String createdDate,
    String createdTime,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (logo != null)
            pw.Container(
              width: 56,
              height: 56,
              margin: const pw.EdgeInsets.only(right: 14),
              child: pw.ClipRRect(
                horizontalRadius: 12,
                verticalRadius: 12,
                child: pw.Image(logo, fit: pw.BoxFit.cover),
              ),
            )
          else
            pw.Container(
              width: 56,
              height: 56,
              margin: const pw.EdgeInsets.only(right: 14),
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(
                color: PdfColors.blue50,
                borderRadius: pw.BorderRadius.circular(12),
              ),
              child: pw.Text(
                'LL',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 20,
                  color: PdfColors.blue800,
                ),
              ),
            ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Luxe Loom',
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Official Order Receipt',
                  style: const pw.TextStyle(
                    fontSize: 12,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                order.displayOrderId,
                style: pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(createdDate, style: const pw.TextStyle(fontSize: 10)),
              pw.Text(createdTime, style: const pw.TextStyle(fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _sectionOrderDetails(Order order, String currencyCode) {
    return _boxedSection(
      title: 'Order Details',
      children: [
        _detailRow('Order ID', order.displayOrderId),
        _detailRow('Document ID', order.id),
        _detailRow('Status', order.status.toUpperCase()),
        _detailRow('Currency', currencyCode),
        _detailRow('Items', '${order.items.length} products'),
        if (order.promoCode.isNotEmpty)
          _detailRow('Promo code', order.promoCode),
        if (order.shippingDate != null)
          _detailRow(
            'Est. delivery',
            DateFormat('MMM d, yyyy').format(order.shippingDate!),
          ),
      ],
    );
  }

  pw.Widget _sectionPaymentShipping(Order order) {
    return _boxedSection(
      title: 'Payment & Delivery',
      children: [
        _detailRow(
          'Payment',
          PaymentAssets.labelForMethod(order.paymentMethod),
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'Shipping address',
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.grey700,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          order.shippingAddress,
          style: const pw.TextStyle(fontSize: 10, lineSpacing: 1.35),
        ),
      ],
    );
  }

  pw.Widget _sectionItemsTable(
    Order order,
    String Function(double) formatMoney,
    int itemCount,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Items ($itemCount total qty)',
          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        pw.TableHelper.fromTextArray(
          headers: ['Product', 'Qty', 'Unit', 'Line total'],
          headerStyle: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 10,
            color: PdfColors.white,
          ),
          headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF3D5AFE)),
          cellStyle: const pw.TextStyle(fontSize: 10),
          columnWidths: {
            0: const pw.FlexColumnWidth(3),
            1: const pw.FlexColumnWidth(0.7),
            2: const pw.FlexColumnWidth(1.1),
            3: const pw.FlexColumnWidth(1.1),
          },
          cellAlignments: {
            1: pw.Alignment.center,
            2: pw.Alignment.centerRight,
            3: pw.Alignment.centerRight,
          },
          data: [
            for (final item in order.items)
              [
                item.name,
                '${item.quantity}',
                formatMoney(item.price),
                formatMoney(item.price * item.quantity),
              ],
          ],
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
        ),
      ],
    );
  }

  pw.Widget _sectionTotals(
    Order order,
    String Function(double) formatMoney,
  ) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
        color: PdfColors.grey50,
      ),
      child: pw.Column(
        children: [
          _totalRow('Subtotal', formatMoney(order.subtotal)),
          pw.SizedBox(height: 6),
          _totalRow('Shipping fee', formatMoney(order.shippingFee)),
          pw.SizedBox(height: 6),
          _totalRow('Tax', formatMoney(order.taxAmount)),
          pw.SizedBox(height: 10),
          pw.Divider(color: PdfColors.grey400, thickness: 0.8),
          pw.SizedBox(height: 8),
          _totalRow(
            'Amount paid',
            formatMoney(order.totalAmount),
            bold: true,
            highlight: true,
          ),
        ],
      ),
    );
  }

  pw.Widget _boxedSection({
    required String title,
    required List<pw.Widget> children,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromInt(0xFF3D5AFE),
            ),
          ),
          pw.SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  pw.Widget _detailRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 78,
            child: pw.Text(
              label,
              style: const pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey700,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(value, style: const pw.TextStyle(fontSize: 9)),
          ),
        ],
      ),
    );
  }

  pw.Widget _totalRow(
    String label,
    String value, {
    bool bold = false,
    bool highlight = false,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: highlight ? 13 : 11,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: highlight ? 15 : 11,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: highlight ? PdfColor.fromInt(0xFF3D5AFE) : PdfColors.black,
          ),
        ),
      ],
    );
  }
}
