import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:js' as js;

class PrintService {
  static void printReceipt({
    required int billNo,
    required String patientName,
    required String patientPhone,
    required String doctorName,
    required DateTime time,
    required List<dynamic> lines,
    required double total,
    required String paymentMode,
  }) {
    final dateStr =
        '${time.day.toString().padLeft(2, '0')}/${time.month.toString().padLeft(2, '0')}/${time.year}';
    final timeStr =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

    final buffer = StringBuffer();
    buffer.write('''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>Invoice #${billNo} - Dr. Arun's Child Health Clinic</title>
  <style>
    @media print {
      body { margin: 0; padding: 10mm; font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; }
      @page { size: auto; margin: 8mm; }
      .no-print { display: none !important; }
    }
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      color: #111;
      background: #fff;
      padding: 24px;
      max-width: 680px;
      margin: 0 auto;
    }
    .bill-card {
      border: 1.5px solid #0D47A1;
      border-radius: 8px;
      padding: 20px;
    }
    .header-table {
      width: 100%;
      border-bottom: 2px solid #0D47A1;
      padding-bottom: 12px;
      margin-bottom: 14px;
    }
    .clinic-title {
      font-size: 20px;
      font-weight: 800;
      color: #0D47A1;
      margin: 0;
      letter-spacing: 0.5px;
    }
    .doctor-title {
      font-size: 14px;
      font-weight: 700;
      color: #0277BD;
      margin: 3px 0;
    }
    .clinic-sub {
      font-size: 11px;
      color: #333;
      margin: 2px 0;
    }
    .memo-tag {
      background: #E1F5FE;
      color: #01579B;
      font-size: 11px;
      font-weight: bold;
      padding: 4px 8px;
      border-radius: 4px;
      display: inline-block;
      text-align: right;
    }
    .meta-grid {
      display: table;
      width: 100%;
      margin-bottom: 16px;
      font-size: 12px;
    }
    .meta-row {
      display: table-row;
    }
    .meta-cell {
      display: table-cell;
      padding: 3px 6px;
    }
    .meta-label {
      font-weight: bold;
      color: #555;
      width: 100px;
    }
    .items-table {
      width: 100%;
      border-collapse: collapse;
      margin-top: 8px;
      margin-bottom: 14px;
      font-size: 12px;
    }
    .items-table th {
      background-color: #F1F5F9;
      color: #0D47A1;
      padding: 8px;
      border: 1px solid #CBD5E1;
      text-align: left;
    }
    .items-table td {
      padding: 8px;
      border: 1px solid #E2E8F0;
    }
    .text-right { text-align: right; }
    .text-center { text-align: center; }
    .summary-box {
      width: 250px;
      float: right;
      margin-top: 10px;
      font-size: 13px;
    }
    .summary-row {
      display: flex;
      justify-content: space-between;
      padding: 4px 0;
    }
    .grand-total {
      background: #E0F2F1;
      color: #004D40;
      font-weight: 800;
      font-size: 16px;
      padding: 6px 8px;
      border-radius: 4px;
      margin-top: 6px;
    }
    .clear { clear: both; }
    .footer-section {
      margin-top: 24px;
      border-top: 1px dashed #94A3B8;
      padding-top: 12px;
      font-size: 11px;
    }
    .seal-box {
      float: right;
      text-align: center;
      width: 170px;
    }
    .seal {
      border: 1px solid #0D47A1;
      color: #0D47A1;
      font-size: 9px;
      font-weight: bold;
      padding: 4px;
      border-radius: 4px;
      margin-bottom: 30px;
    }
    .print-btn-bar {
      margin-bottom: 16px;
      text-align: center;
    }
    .btn {
      background: #0D47A1;
      color: white;
      border: none;
      padding: 10px 24px;
      font-size: 14px;
      font-weight: bold;
      border-radius: 6px;
      cursor: pointer;
    }
  </style>
</head>
<body>
  <div class="no-print print-btn-bar">
    <button class="btn" onclick="window.print()">🖨️ Click Here to Print / Save as PDF</button>
  </div>
  <div class="bill-card">
    <table class="header-table">
      <tr>
        <td style="vertical-align: top;">
          <h1 class="clinic-title">Dr. ARUN'S CHILD HEALTH CLINIC</h1>
          <div class="doctor-title">${doctorName}</div>
          <div class="clinic-sub">Consultant Pediatrician & Neonatologist • Reg No: 117183</div>
          <div class="clinic-sub">3/26, Nesavalar Colony (West), 3rd Cross, Nawab Thottam, Woraiyur, Trichy - 620003</div>
          <div class="clinic-sub">Phone: 0431-3568559</div>
        </td>
        <td style="vertical-align: top; text-align: right; width: 180px;">
          <div class="memo-tag">PHARMACY CASH MEMO</div>
          <div style="font-size: 16px; font-weight: 800; color: #0D47A1; margin-top: 4px;">#INV-${billNo}</div>
          <div style="font-size: 11px; color: #555; margin-top: 2px;">Date: ${dateStr}</div>
          <div style="font-size: 11px; color: #555;">Time: ${timeStr}</div>
        </td>
      </tr>
    </table>

    <table style="width: 100%; margin-bottom: 12px; font-size: 12px;">
      <tr>
        <td><strong>Patient Name:</strong> ${patientName.isEmpty ? 'Walk-in Patient' : patientName}</td>
        <td><strong>Contact:</strong> ${patientPhone.isEmpty ? 'N/A' : patientPhone}</td>
        <td><strong>Payment Mode:</strong> ${paymentMode}</td>
      </tr>
    </table>

    <table class="items-table">
      <thead>
        <tr>
          <th style="width: 30px;">#</th>
          <th>Particulars / Medicine</th>
          <th class="text-right" style="width: 80px;">Rate (₹)</th>
          <th class="text-center" style="width: 60px;">Qty</th>
          <th class="text-right" style="width: 90px;">Total (₹)</th>
        </tr>
      </thead>
      <tbody>
''');

    for (int i = 0; i < lines.length; i++) {
      final l = lines[i];
      String name = '';
      double price = 0.0;
      int qty = 1;
      double rowTotal = 0.0;

      if (l is Map) {
        name = l['medName']?.toString() ?? l['name']?.toString() ?? '';
        price = (l['price'] as num?)?.toDouble() ?? 0.0;
        qty = (l['qty'] as num?)?.toInt() ?? 1;
        rowTotal = (l['total'] as num?)?.toDouble() ?? (price * qty);
      } else {
        try {
          name = (l as dynamic).med.name?.toString() ?? '';
          price = ((l as dynamic).med.price as num?)?.toDouble() ?? 0.0;
          qty = ((l as dynamic).qty as num?)?.toInt() ?? 1;
          rowTotal = ((l as dynamic).total as num?)?.toDouble() ?? (price * qty);
        } catch (_) {}
      }

      buffer.write('''
        <tr>
          <td>${i + 1}</td>
          <td><strong>$name</strong></td>
          <td class="text-right">₹${price.toStringAsFixed(2)}</td>
          <td class="text-center">$qty</td>
          <td class="text-right">₹${rowTotal.toStringAsFixed(2)}</td>
        </tr>
''');
    }

    buffer.write('''
      </tbody>
    </table>

    <div class="summary-box">
      <div class="summary-row">
        <span>Subtotal:</span>
        <strong>₹${total.toStringAsFixed(2)}</strong>
      </div>
      <div class="summary-row">
        <span>GST (0% Exempt):</span>
        <span>₹0.00</span>
      </div>
      <div class="summary-row grand-total">
        <span>NET PAYABLE:</span>
        <span>₹${total.toStringAsFixed(2)}</span>
      </div>
    </div>
    <div class="clear"></div>

    <div class="footer-section">
      <div style="float: left; width: 60%;">
        <strong>Notes:</strong><br>
        1. Essential medicines exempt from GST under prevailing healthcare norms.<br>
        2. Store medicines in cool, dry conditions away from sunlight.<br>
        3. Wishing you a speedy recovery!
      </div>
      <div class="seal-box">
        <div class="seal">Dr. ARUN'S CLINIC<br>DISPENSED & VERIFIED</div>
        <div style="border-top: 1px solid #777; padding-top: 4px;">Authorized Signatory</div>
      </div>
      <div class="clear"></div>
    </div>
  </div>
</body>
</html>
''');

    final html = buffer.toString();

    if (kIsWeb) {
      try {
        js.context.callMethod('printClinicalReceipt', [html]);
        return;
      } catch (e) {
        debugPrint('Print js error: $e');
      }
    }

    // Fallback: Copy clean text to clipboard
    Clipboard.setData(ClipboardData(text: 'Bill #$billNo: Total ₹${total.toStringAsFixed(2)}'));
  }
}
