import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/print_service.dart';
import '../widgets/app_logo.dart';

/// Comprehensive and professional Clinical Billing Statement / Tax Invoice widget.
class BillingStatement extends StatelessWidget {
  final int billNo;
  final String customer;
  final DateTime time;
  final double total;
  final List<dynamic> lines;
  final bool isDialogMode;

  const BillingStatement({
    super.key,
    required this.billNo,
    required this.customer,
    required this.time,
    required this.total,
    required this.lines,
    this.isDialogMode = true,
  });

  @override
  Widget build(BuildContext context) {
    final formattedDate =
        '${time.day.toString().padLeft(2, '0')}/${time.month.toString().padLeft(2, '0')}/${time.year}';
    final formattedTime =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    final amountInWords = _numberToWords(total.toInt());

    return Container(
      constraints: const BoxConstraints(maxWidth: 620),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top accent banner
            Container(
              height: 6,
              color: const Color(0xFF006A6A),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Clinic Letterhead Header (matching Dr. Arun's Visiting Card)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppLogo(size: 64, borderRadius: 12),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Dr. ARUN'S CHILD HEALTH CLINIC",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0D47A1),
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              "Dr. D. ARUN PRASANTH  M.B.B.S., M.D (PAED).,",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0277BD),
                              ),
                            ),
                            Text(
                              "Consultant Pediatrician & Neonatologist • Reg No: 117183",
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              "3/26, Nesavalar Colony (West), 3rd Cross, Nawab Thottam, Woraiyur - Post, Trichy - 620003",
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            Text(
                              "Phone: 0431-3568559 • Dispensary & Pharmacy Cash Memo",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.teal.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  const Divider(height: 1, thickness: 1.2),
                  const SizedBox(height: 14),

                  // 2. Document Title and PAID Badge
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "PATIENT BILLING STATEMENT",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF006A6A),
                              letterSpacing: 1,
                            ),
                          ),
                          Text(
                            "Official Outpatient Cash / Tax Invoice",
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.green.shade600, width: 1.2),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle,
                                size: 14, color: Colors.green.shade700),
                            const SizedBox(width: 4),
                            Text(
                              "PAID",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade800,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // 3. Metadata Information Card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F8F8),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.teal.shade100),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Column
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _metaRow("Invoice No:", "INV-${time.year}-${billNo.toString().padLeft(4, '0')}"),
                              const SizedBox(height: 4),
                              _metaRow("Patient Name:", customer.isEmpty ? "Walk-in Patient" : customer),
                              const SizedBox(height: 4),
                              _metaRow("Doctor:", "Dr. Arun, M.B.B.S., M.D."),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Right Column
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _metaRow("Date:", formattedDate),
                              const SizedBox(height: 4),
                              _metaRow("Time:", formattedTime),
                              const SizedBox(height: 4),
                              _metaRow("Payment Mode:", "Cash / Immediate UPI"),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 4. Itemized Statement Table
                  const Text(
                    "ITEMIZED CHARGES & MEDICINES",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Table Header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF004D40),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 24,
                          child: Text(
                            "#",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 5,
                          child: Text(
                            "Medicine / Description",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            "Rate (₹)",
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Text(
                            "Qty",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            "Total (₹)",
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Table Body
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: const ClampingScrollPhysics(),
                      itemCount: lines.length,
                      itemBuilder: (context, index) {
                        final line = lines[index];
                        String name = '';
                        double price = 0.0;
                        int qty = 1;
                        double rowTotal = 0.0;

                        if (line is Map) {
                          name = line['medName']?.toString() ?? line['name']?.toString() ?? '';
                          price = (line['price'] as num?)?.toDouble() ?? 0.0;
                          qty = (line['qty'] as num?)?.toInt() ?? 1;
                          rowTotal = (line['total'] as num?)?.toDouble() ?? (price * qty);
                        } else {
                          try {
                            name = (line as dynamic).med.name?.toString() ?? '';
                            price = ((line as dynamic).med.price as num?)?.toDouble() ?? 0.0;
                            qty = ((line as dynamic).qty as num?)?.toInt() ?? 1;
                            rowTotal = ((line as dynamic).total as num?)?.toDouble() ?? (price * qty);
                          } catch (_) {
                            try {
                              name = (line as dynamic).name?.toString() ?? '';
                              price = ((line as dynamic).price as num?)?.toDouble() ?? 0.0;
                              qty = ((line as dynamic).qty as num?)?.toInt() ?? 1;
                              rowTotal = (price * qty);
                            } catch (_) {}
                          }
                        }
                        final isEven = index % 2 == 0;

                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: isEven
                                ? Colors.grey.shade50
                                : Colors.white,
                            border: Border(
                              bottom: BorderSide(
                                color: Colors.grey.shade200,
                                width: 0.8,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 24,
                                child: Text(
                                  "${index + 1}",
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 5,
                                child: Text(
                                  name,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  price.toStringAsFixed(2),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Text(
                                  "$qty",
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  rowTotal.toStringAsFixed(2),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 5. Financial Summary Breakdown
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Amount in words on the left
                      Expanded(
                        flex: 3,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Amount in Words:",
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black54,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                "Rupees $amountInWords Only",
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF004D40),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "• All healthcare consultations & essential medicines are exempt from GST under prevailing norms.",
                                style: TextStyle(
                                  fontSize: 9.5,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Grand Total Card on the right
                      Expanded(
                        flex: 2,
                        child: Column(
                          children: [
                            _summaryRow("Subtotal", "₹${total.toStringAsFixed(2)}"),
                            const SizedBox(height: 4),
                            _summaryRow("Discount", "₹0.00"),
                            const SizedBox(height: 4),
                            _summaryRow("Tax (GST 0%)", "₹0.00"),
                            const Divider(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F2F1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                    color: const Color(0xFF00796B), width: 1.2),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    "NET PAID:",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12,
                                      color: Color(0xFF004D40),
                                    ),
                                  ),
                                  Text(
                                    "₹${total.toStringAsFixed(2)}",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                      color: Color(0xFF004D40),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 12),

                  // 6. Clinic Disclaimer, Stamp & Signature
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Disclaimer & instructions
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Important Notes:",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            Text(
                              "1. Store medicines in a dry, cool place away from sunlight.\n"
                              "2. Goods once dispensed cannot be returned.\n"
                              "3. For emergency queries, reach out at +91 98765 43210.",
                              style: TextStyle(
                                fontSize: 9.5,
                                color: Colors.grey.shade600,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Authorized Signatory Seal
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              shape: BoxShape.rectangle,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: const Color(0xFF0D47A1).withAlpha(120),
                                style: BorderStyle.solid,
                              ),
                            ),
                            child: const Text(
                              "Dr. ARUN'S CHILD HEALTH CLINIC\nVERIFIED & DISPENSED",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0D47A1),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 140,
                            height: 1,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            "Dr. D. Arun Prasanth\nAuthorized Signatory",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      "Thank you for trusting Dr. Arun's Clinic. Wishing you good health and a quick recovery!",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        fontStyle: FontStyle.italic,
                        color: Colors.teal.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaRow(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 86,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade700,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  /// Converts positive integer amount to Indian/English words.
  static String _numberToWords(int number) {
    if (number == 0) return "Zero";
    final ones = [
      "", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine",
      "Ten", "Eleven", "Twelve", "Thirteen", "Fourteen", "Fifteen", "Sixteen",
      "Seventeen", "Eighteen", "Nineteen"
    ];
    final tens = [
      "", "", "Twenty", "Thirty", "Forty", "Fifty", "Sixty", "Seventy", "Eighty", "Ninety"
    ];

    String helper(int n) {
      if (n < 20) return ones[n];
      if (n < 100) return "${tens[n ~/ 10]} ${ones[n % 10]}".trim();
      if (n < 1000) {
        return "${ones[n ~/ 100]} Hundred ${helper(n % 100)}".trim();
      }
      if (n < 100000) {
        return "${helper(n ~/ 1000)} Thousand ${helper(n % 1000)}".trim();
      }
      if (n < 10000000) {
        return "${helper(n ~/ 100000)} Lakh ${helper(n % 100000)}".trim();
      }
      return "${helper(n ~/ 10000000)} Crore ${helper(n % 10000000)}".trim();
    }

    return helper(number);
  }
}

/// Helper method to open the Billing Statement in a professional dialog
void showBillingStatementDialog({
  required BuildContext context,
  required int billNo,
  required String customer,
  required DateTime time,
  required double total,
  required List<dynamic> lines,
  VoidCallback? onDone,
}) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      contentPadding: EdgeInsets.zero,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      content: SingleChildScrollView(
        child: BillingStatement(
          billNo: billNo,
          customer: customer,
          time: time,
          total: total,
          lines: lines,
        ),
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actionsPadding: const EdgeInsets.only(top: 12),
      actions: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF0277BD),
            foregroundColor: Colors.white,
          ),
          icon: const Icon(Icons.print, size: 16),
          label: const Text("Print Bill"),
          onPressed: () {
            PrintService.printReceipt(
              billNo: billNo,
              patientName: customer,
              patientPhone: '',
              doctorName: "Dr. D. ARUN PRASANTH  M.B.B.S., M.D (PAED).,",
              time: time,
              lines: lines,
              total: total,
              paymentMode: 'Cash / Verified',
            );
          },
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(color: Colors.white70),
            backgroundColor: Colors.black54,
          ),
          icon: const Icon(Icons.copy, size: 16),
          label: const Text("Copy Text"),
          onPressed: () {
            Clipboard.setData(ClipboardData(text: _formatBillText(time, billNo, customer, lines, total)));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Billing Statement copied to clipboard!"),
                backgroundColor: Color(0xFF006A6A),
              ),
            );
          },
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF006A6A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          icon: const Icon(Icons.check, size: 18),
          label: const Text("Done"),
          onPressed: () {
            Navigator.pop(ctx);
            onDone?.call();
          },
        ),
      ],
    ),
  );
}

String _formatBillText(DateTime time, int billNo, String customer, List<dynamic> lines, double total) {
  final buffer = StringBuffer();
  buffer.writeln("--- Dr. ARUN'S CHILD HEALTH CLINIC ---");
  buffer.writeln("Dr. D. ARUN PRASANTH  M.B.B.S., M.D (PAED).,");
  buffer.writeln("Consultant Pediatrician & Neonatologist • Reg No: 117183");
  buffer.writeln("3/26, Nesavalar Colony (West), 3rd Cross, Nawab Thottam, Woraiyur - Post, Trichy - 620003");
  buffer.writeln("Phone: 0431-3568559");
  buffer.writeln("--------------------------------------------------");
  buffer.writeln("INVOICE NO: INV-${time.year}-${billNo.toString().padLeft(4, '0')}");
  buffer.writeln("PATIENT: ${customer.isEmpty ? 'Walk-in' : customer}");
  buffer.writeln("DATE: ${time.day}/${time.month}/${time.year} ${time.hour}:${time.minute}");
  buffer.writeln("--------------------------------------------------");
  for (int i = 0; i < lines.length; i++) {
    final l = lines[i];
    String name = '';
    int qty = 1;
    double rowTotal = 0.0;
    if (l is Map) {
      name = l['medName']?.toString() ?? l['name']?.toString() ?? '';
      qty = (l['qty'] as num?)?.toInt() ?? 1;
      rowTotal = (l['total'] as num?)?.toDouble() ?? 0.0;
    } else {
      try {
        name = (l as dynamic).med.name?.toString() ?? '';
        qty = ((l as dynamic).qty as num?)?.toInt() ?? 1;
        rowTotal = ((l as dynamic).total as num?)?.toDouble() ?? 0.0;
      } catch (_) {
        try {
          name = (l as dynamic).name?.toString() ?? '';
          qty = ((l as dynamic).qty as num?)?.toInt() ?? 1;
          rowTotal = ((l as dynamic).total as num?)?.toDouble() ?? 0.0;
        } catch (_) {}
      }
    }
    buffer.writeln("${i + 1}. $name x$qty = ₹${rowTotal.toStringAsFixed(2)}");
  }
  buffer.writeln("--------------------------------------------------");
  buffer.writeln("TOTAL PAID: ₹${total.toStringAsFixed(2)}");
  buffer.writeln("Verified & Dispensed: Dr. D. Arun Prasanth");
  return buffer.toString();
}
