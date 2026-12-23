import 'dart:convert';
import 'dart:typed_data';
import '../models/models.dart';
import 'platform_bridge.dart';

/// Generates official A4 PDF 1.4 documents for Job Card Tax Invoices and ERP Analytics Reports
/// on both iOS and Android via PlatformBridge.shareFile (zero external package dependencies).
class JobCardInvoicePdfGenerator {
  static String _esc(String s) {
    final clean = s.replaceAll('₹', 'Rs.');
    final buf = StringBuffer();
    for (final code in clean.codeUnits) {
      if (code < 32 || code > 126) continue;
      final ch = String.fromCharCode(code);
      if (ch == r'\' || ch == '(' || ch == ')') buf.write(r'\');
      buf.write(ch);
    }
    return buf.toString();
  }

  static Uint8List generateInvoicePdfBytes({
    required Invoice invoice,
    JobCard? jobCard,
    Workshop? workshop,
  }) {
    final wsName = workshop?.name.isNotEmpty == true
        ? workshop!.name
        : 'NANDHI AUTOMOTIVE WORKSHOP';
    final wsAddr = workshop?.address.isNotEmpty == true
        ? workshop!.address
        : 'Avinashi Road, Peelamedu, Coimbatore - 641004';
    final wsContact =
        'Phone: ${workshop?.phone.isNotEmpty == true ? workshop!.phone : "77080 44044"} | Email: ${workshop?.email.isNotEmpty == true ? workshop!.email : "support@nandhiapp.co.in"}';
    final wsGstin = invoice.workshopGstin.isNotEmpty &&
            invoice.workshopGstin != 'UNREGISTERED' &&
            invoice.workshopGstin != 'PENDING_VERIFICATION'
        ? 'Workshop GSTIN: ${invoice.workshopGstin}'
        : (workshop?.isGstUnregistered == true ||
                invoice.workshopGstin == 'UNREGISTERED'
            ? 'Workshop Status: Unregistered Dealer (Composition Scheme)'
            : 'Workshop GSTIN: ${workshop?.gstNumber.isNotEmpty == true ? workshop!.gstNumber : "Pending Verification"}');

    final stream = StringBuffer();

    // Header banner
    stream.writeln('0.06 0.09 0.16 rg 0 746 595 96 re f');
    stream.writeln('0.85 0.12 0.16 rg 0 742 595 6 re f');
    stream.writeln(
        'BT /F2 17 Tf 1 1 1 rg 1 0 0 1 32 802 Tm (${_esc(wsName.length > 34 ? wsName.substring(0, 34) : wsName)}) Tj ET');
    stream.writeln(
        'BT /F1 8.5 Tf 0.8 0.84 0.9 rg 1 0 0 1 32 785 Tm (${_esc(wsAddr.length > 62 ? wsAddr.substring(0, 62) : wsAddr)}) Tj ET');
    stream.writeln(
        'BT /F1 8.5 Tf 0.8 0.84 0.9 rg 1 0 0 1 32 770 Tm (${_esc(wsContact.length > 62 ? wsContact.substring(0, 62) : wsContact)}) Tj ET');
    stream.writeln(
        'BT /F2 8.5 Tf 1 0.85 0.86 rg 1 0 0 1 32 755 Tm (${_esc(wsGstin)}) Tj ET');

    // Top right Invoice Meta
    stream.writeln(
        'BT /F2 13 Tf 1 1 1 rg 1 0 0 1 405 802 Tm (TAX INVOICE) Tj ET');
    stream.writeln(
        'BT /F2 10.5 Tf 1 1 1 rg 1 0 0 1 405 785 Tm (${_esc(invoice.invoiceNumber)}) Tj ET');
    if (invoice.isPaid) {
      stream.writeln(
          'BT /F2 9 Tf 0.29 0.87 0.5 rg 1 0 0 1 405 770 Tm (STATUS: PAID) Tj ET');
    } else {
      stream.writeln(
          'BT /F2 9 Tf 0.98 0.75 0.14 rg 1 0 0 1 405 770 Tm (STATUS: PAYMENT PENDING) Tj ET');
    }
    stream.writeln(
        'BT /F1 8.5 Tf 0.8 0.84 0.9 rg 1 0 0 1 405 755 Tm (Date: ${_esc(invoice.date)} | JC: ${_esc(jobCard?.jobCardNumber ?? "N/A")}) Tj ET');

    // Customer & Vehicle 2-col card
    stream.writeln(
        '0.98 0.99 1.0 rg 32 630 258 96 re f 0.88 0.91 0.94 RG 32 630 258 96 re S');
    stream.writeln(
        '0.98 0.99 1.0 rg 305 630 258 96 re f 0.88 0.91 0.94 RG 305 630 258 96 re S');

    stream.writeln(
        'BT /F2 9 Tf 0.85 0.12 0.16 rg 1 0 0 1 42 710 Tm (BILLED TO / CUSTOMER) Tj ET');
    stream.writeln(
        'BT /F2 9.5 Tf 0.06 0.09 0.16 rg 1 0 0 1 42 692 Tm (Name: ${_esc(jobCard?.customerName ?? "Valued Customer")}) Tj ET');
    stream.writeln(
        'BT /F1 9 Tf 0.06 0.09 0.16 rg 1 0 0 1 42 675 Tm (Phone: ${_esc(jobCard?.customerPhone ?? "N/A")}) Tj ET');
    stream.writeln(
        'BT /F1 9 Tf 0.06 0.09 0.16 rg 1 0 0 1 42 658 Tm (${_esc(invoice.customerGstin.isNotEmpty ? "Customer GSTIN: ${invoice.customerGstin}" : "Type: Individual B2C")}) Tj ET');
    stream.writeln(
        'BT /F1 9 Tf 0.35 0.42 0.52 rg 1 0 0 1 42 642 Tm (Advisor: ${_esc(jobCard?.serviceAdvisorName ?? "Service Desk")}) Tj ET');

    stream.writeln(
        'BT /F2 9 Tf 0.85 0.12 0.16 rg 1 0 0 1 315 710 Tm (VEHICLE DETAILS) Tj ET');
    stream.writeln(
        'BT /F1 9.5 Tf 0.06 0.09 0.16 rg 1 0 0 1 315 692 Tm (Vehicle: ${_esc(jobCard?.vehicleMakeModel ?? "Passenger Vehicle")}) Tj ET');
    stream.writeln(
        'BT /F2 9.5 Tf 0.06 0.09 0.16 rg 1 0 0 1 315 675 Tm (Reg No: ${_esc(jobCard?.vehicleRegNumber ?? "N/A")}) Tj ET');
    stream.writeln(
        'BT /F1 9 Tf 0.06 0.09 0.16 rg 1 0 0 1 315 658 Tm (Odometer: ${jobCard?.odometerKm ?? 0} KM) Tj ET');
    stream.writeln(
        'BT /F1 9 Tf 0.35 0.42 0.52 rg 1 0 0 1 315 642 Tm (Mode: ${_esc(invoice.paymentMode)}) Tj ET');

    // Table Header
    stream.writeln('0.06 0.09 0.16 rg 32 592 531 24 re f');
    stream.writeln(
        'BT /F2 9 Tf 1 1 1 rg 1 0 0 1 42 600 Tm (#) Tj ET');
    stream.writeln(
        'BT /F2 9 Tf 1 1 1 rg 1 0 0 1 62 600 Tm (ITEM / DESCRIPTION) Tj ET');
    stream.writeln(
        'BT /F2 9 Tf 1 1 1 rg 1 0 0 1 285 600 Tm (HSN/SAC) Tj ET');
    stream.writeln(
        'BT /F2 9 Tf 1 1 1 rg 1 0 0 1 355 600 Tm (QTY) Tj ET');
    stream.writeln(
        'BT /F2 9 Tf 1 1 1 rg 1 0 0 1 415 600 Tm (RATE) Tj ET');
    stream.writeln(
        'BT /F2 9 Tf 1 1 1 rg 1 0 0 1 495 600 Tm (TOTAL) Tj ET');

    final rows = invoice.items.isNotEmpty
        ? invoice.items
        : <InvoiceItemDetail>[
            InvoiceItemDetail(
              description: 'Automotive General Service & Spares',
              quantity: 1.0,
              unitPrice: invoice.partsTotal + invoice.labourTotal,
              total: invoice.partsTotal + invoice.labourTotal,
              itemType: 'LABOUR',
              hsnSac: '9987',
            ),
          ];

    var y = 572;
    for (var i = 0; i < rows.length && i < 14; i++) {
      final item = rows[i];
      if (i.isOdd) {
        stream.writeln('0.97 0.98 0.99 rg 32 ${y - 6} 531 20 re f');
      }
      final desc = item.description.length > 34
          ? '${item.description.substring(0, 32)}..'
          : item.description;
      stream.writeln(
          'BT /F1 9 Tf 0.06 0.09 0.16 rg 1 0 0 1 42 $y Tm (${i + 1}) Tj ET');
      stream.writeln(
          'BT /F1 9 Tf 0.06 0.09 0.16 rg 1 0 0 1 62 $y Tm (${_esc(desc)}) Tj ET');
      stream.writeln(
          'BT /F1 9 Tf 0.35 0.42 0.52 rg 1 0 0 1 285 $y Tm (${_esc(item.hsnSac)}) Tj ET');
      stream.writeln(
          'BT /F1 9 Tf 0.06 0.09 0.16 rg 1 0 0 1 355 $y Tm (${item.quantity.toStringAsFixed(1)}) Tj ET');
      stream.writeln(
          'BT /F1 9 Tf 0.06 0.09 0.16 rg 1 0 0 1 415 $y Tm (Rs. ${item.unitPrice}) Tj ET');
      stream.writeln(
          'BT /F2 9 Tf 0.06 0.09 0.16 rg 1 0 0 1 495 $y Tm (Rs. ${item.total}) Tj ET');
      y -= 20;
    }

    // Tax & Summary Box
    final boxBottom = (y - 142).clamp(115, 420);
    stream.writeln(
        '0.97 0.98 0.99 rg 32 $boxBottom 531 130 re f 0.88 0.91 0.94 RG 32 $boxBottom 531 130 re S');

    stream.writeln(
        'BT /F2 9.5 Tf 0.06 0.09 0.16 rg 1 0 0 1 44 ${boxBottom + 110} Tm (PARTS & LABOUR SUMMARY) Tj ET');
    stream.writeln(
        'BT /F1 9 Tf 0.35 0.42 0.52 rg 1 0 0 1 44 ${boxBottom + 92} Tm (Parts Total: Rs. ${invoice.partsTotal}) Tj ET');
    stream.writeln(
        'BT /F1 9 Tf 0.35 0.42 0.52 rg 1 0 0 1 44 ${boxBottom + 76} Tm (Labour Total: Rs. ${invoice.labourTotal}) Tj ET');
    stream.writeln(
        'BT /F2 9.5 Tf 0.06 0.09 0.16 rg 1 0 0 1 44 ${boxBottom + 54} Tm (Amount Paid: Rs. ${invoice.paidAmount}) Tj ET');
    if (invoice.balanceAmount > 0) {
      stream.writeln(
          'BT /F2 10.5 Tf 0.85 0.12 0.16 rg 1 0 0 1 44 ${boxBottom + 32} Tm (Balance Due: Rs. ${invoice.balanceAmount}) Tj ET');
    } else {
      stream.writeln(
          'BT /F2 10.5 Tf 0.09 0.64 0.29 rg 1 0 0 1 44 ${boxBottom + 32} Tm (PAID IN FULL | Balance Due: Rs. 0) Tj ET');
    }

    stream.writeln(
        'BT /F2 9.5 Tf 0.06 0.09 0.16 rg 1 0 0 1 355 ${boxBottom + 110} Tm (Subtotal: Rs. ${invoice.subtotal}) Tj ET');
    var taxY = boxBottom + 92;
    if (invoice.discount > 0) {
      stream.writeln(
          'BT /F1 9 Tf 0.85 0.12 0.16 rg 1 0 0 1 355 $taxY Tm (Discount: -Rs. ${invoice.discount}) Tj ET');
      taxY -= 16;
    }
    if (invoice.igst > 0) {
      stream.writeln(
          'BT /F1 9 Tf 0.35 0.42 0.52 rg 1 0 0 1 355 $taxY Tm (IGST (18% Inter-state): Rs. ${invoice.igst}) Tj ET');
    } else {
      stream.writeln(
          'BT /F1 9 Tf 0.35 0.42 0.52 rg 1 0 0 1 355 $taxY Tm (CGST (9% Central): Rs. ${invoice.cgst}) Tj ET');
      stream.writeln(
          'BT /F1 9 Tf 0.35 0.42 0.52 rg 1 0 0 1 355 ${taxY - 16} Tm (SGST (9% State): Rs. ${invoice.sgst}) Tj ET');
    }
    stream.writeln(
        'BT /F2 13 Tf 0.85 0.12 0.16 rg 1 0 0 1 355 ${boxBottom + 24} Tm (GRAND TOTAL: Rs. ${invoice.grandTotal}) Tj ET');

    // Footer
    stream.writeln('0.85 0.88 0.92 RG 1 w 32 88 m 563 88 l S');
    stream.writeln(
        'BT /F1 8 Tf 0.45 0.5 0.58 rg 1 0 0 1 32 72 Tm (Note: Computer-generated bill generated via NandhiApp Workshop Suite. Verify tax calculations with your CA.) Tj ET');
    stream.writeln(
        'BT /F1 8 Tf 0.45 0.5 0.58 rg 1 0 0 1 32 58 Tm (Warranty: 6 Months / 5,000 KM on OEM replacement spare parts.) Tj ET');
    stream.writeln(
        'BT /F1 8.5 Tf 0.06 0.09 0.16 rg 1 0 0 1 32 30 Tm (Thank you for your business! NandhiApp Certified Network.) Tj ET');
    stream.writeln(
        'BT /F2 9 Tf 0.06 0.09 0.16 rg 1 0 0 1 405 30 Tm (Authorised Workshop Signatory) Tj ET');

    return _buildPdfBytes(stream.toString());
  }

  static Future<bool> generateAndShareInvoicePdf({
    required Invoice invoice,
    JobCard? jobCard,
    Workshop? workshop,
  }) async {
    final bytes = generateInvoicePdfBytes(
      invoice: invoice,
      jobCard: jobCard,
      workshop: workshop,
    );
    final safeNo = invoice.invoiceNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final wsName = workshop?.name.isNotEmpty == true ? workshop!.name : 'NandhiApp Workshop';
    final text =
        'Please find attached Tax Invoice #${invoice.invoiceNumber} from $wsName. Grand Total: Rs. ${invoice.grandTotal}. Balance Due: Rs. ${invoice.balanceAmount}.';
    final shared = await PlatformBridge.shareFile(
      filename: 'Invoice_$safeNo.pdf',
      bytes: bytes,
      text: text,
      preferWhatsApp: true,
    );
    if (!shared) {
      return PlatformBridge.shareText(text: text, subject: 'Tax Invoice #${invoice.invoiceNumber}');
    }
    return shared;
  }

  /// Generates a clean A4 Workshop ERP Business Analytics PDF report and shares it.
  static Future<bool> generateAndShareAnalyticsReportPdf({
    required String workshopName,
    required String rangeLabel,
    required List<MapEntry<String, String>> kpiRows,
  }) async {
    final stream = StringBuffer();
    stream.writeln('0.06 0.09 0.16 rg 0 760 595 82 re f');
    stream.writeln('0.85 0.12 0.16 rg 0 755 595 5 re f');
    stream.writeln(
        'BT /F2 16 Tf 1 1 1 rg 1 0 0 1 32 805 Tm (NANDHIAPP ERP ANALYTICS REPORT) Tj ET');
    stream.writeln(
        'BT /F1 10 Tf 0.8 0.84 0.9 rg 1 0 0 1 32 785 Tm (${_esc(workshopName)} | Range: ${_esc(rangeLabel)}) Tj ET');

    var y = 720;
    for (var i = 0; i < kpiRows.length && y > 60; i++) {
      final entry = kpiRows[i];
      if (i.isEven) {
        stream.writeln('0.97 0.98 0.99 rg 32 ${y - 6} 531 24 re f');
      }
      stream.writeln(
          'BT /F2 10 Tf 0.06 0.09 0.16 rg 1 0 0 1 44 $y Tm (${_esc(entry.key)}) Tj ET');
      stream.writeln(
          'BT /F2 10.5 Tf 0.85 0.12 0.16 rg 1 0 0 1 395 $y Tm (${_esc(entry.value)}) Tj ET');
      y -= 28;
    }

    stream.writeln(
        'BT /F1 8.5 Tf 0.45 0.5 0.58 rg 1 0 0 1 32 32 Tm (Generated by NandhiApp Workshop Operations Suite) Tj ET');

    final bytes = _buildPdfBytes(stream.toString());
    final safeRange = rangeLabel.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return PlatformBridge.shareFile(
      filename: 'Nandhi_ERP_Report_$safeRange.pdf',
      bytes: bytes,
      text: 'Workshop ERP Analytics Report ($workshopName • $rangeLabel)',
    );
  }

  static Future<bool> shareCsvFile({
    String? filename,
    String? fileName,
    String? csvContent,
    List<String>? headers,
    List<List<String>>? rows,
    String? text,
  }) async {
    final targetName = (fileName ?? filename ?? 'nandhi_export.csv').trim();
    String body = csvContent ?? '';
    if (body.isEmpty && (headers != null || rows != null)) {
      String esc(String v) => '"${v.replaceAll('"', '""')}"';
      final lines = <String>[
        if (headers != null && headers.isNotEmpty) headers.map(esc).join(','),
        if (rows != null) ...rows.map((r) => r.map(esc).join(',')),
      ];
      body = lines.join('\n');
    }
    final bytes = Uint8List.fromList(utf8.encode(body));
    final ok = await PlatformBridge.shareFile(
      filename: targetName,
      bytes: bytes,
      text: text ?? targetName,
    );
    if (!ok) {
      return PlatformBridge.copyToClipboard(body);
    }
    return ok;
  }

  static Uint8List _buildPdfBytes(String contentStr) {
    final contentBytes = ascii.encode(contentStr);
    const obj1 = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n';
    const obj2 = '2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n';
    const obj3 =
        '3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 4 0 R /Resources << /Font << /F1 5 0 R /F2 6 0 R >> >> >>\nendobj\n';
    final obj4 =
        '4 0 obj\n<< /Length ${contentBytes.length} >>\nstream\n$contentStr\nendstream\nendobj\n';
    const obj5 =
        '5 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n';
    const obj6 =
        '6 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>\nendobj\n';

    final out = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[];
    for (final obj in [obj1, obj2, obj3, obj4, obj5, obj6]) {
      offsets.add(ascii.encode(out.toString()).length);
      out.write(obj);
    }
    final xrefOffset = ascii.encode(out.toString()).length;
    out.write('xref\n0 7\n0000000000 65535 f \n');
    for (final off in offsets) {
      out.write('${off.toString().padLeft(10, '0')} 00000 n \n');
    }
    out.write(
        'trailer\n<< /Size 7 /Root 1 0 R >>\nstartxref\n$xrefOffset\n%%EOF\n');
    return Uint8List.fromList(ascii.encode(out.toString()));
  }
}
