import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';

/// Service pour exporter les produits en CSV et PDF
class ExportService {
  /// Exporte la liste des produits en CSV
  static Future<String> exportToCSV(List<Map<String, dynamic>> products) async {
    final StringBuffer csv = StringBuffer();
    
    // En-tête CSV avec BOM pour Excel
    csv.write('\uFEFF');
    csv.writeln('ID,Nom,Quantité,Prix (FCFA)');
    
    // Lignes de données
    for (var product in products) {
      final id = product['id']?.toString() ?? '';
      final name = _escapeCsvField(product['name']?.toString() ?? '');
      final quantity = product['quantity']?.toString() ?? '0';
      final price = product['price'] != null
          ? NumberFormat("#,##0.00", "fr_FR").format(product['price'])
          : '';
      
      csv.writeln('$id,$name,$quantity,$price');
    }
    
    return csv.toString();
  }

  /// Exporte la liste des produits en PDF
  static Future<pw.Document> exportToPDF(List<Map<String, dynamic>> products) async {
    final pdf = pw.Document();
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'fr_FR');
    final now = DateTime.now();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) {
          return [
            // En-tête
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Inventaire des produits',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    dateFormat.format(now),
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            
            // Tableau des produits
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                // En-tête du tableau
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _buildTableCell('ID', isHeader: true),
                    _buildTableCell('Nom du produit', isHeader: true),
                    _buildTableCell('Quantité', isHeader: true),
                    _buildTableCell('Prix (FCFA)', isHeader: true),
                  ],
                ),
                // Lignes de données
                ...products.map((product) {
                  return pw.TableRow(
                    children: [
                      _buildTableCell(product['id']?.toString() ?? ''),
                      _buildTableCell(product['name']?.toString() ?? ''),
                      _buildTableCell(product['quantity']?.toString() ?? '0'),
                      _buildTableCell(
                        product['price'] != null
                            ? NumberFormat("#,##0.00", "fr_FR").format(product['price'])
                            : '-',
                      ),
                    ],
                  );
                }),
              ],
            ),
            
            pw.SizedBox(height: 20),
            
            // Résumé
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Résumé',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text('Total de produits : ${products.length}'),
                  pw.Text(
                    'Quantité totale : ${products.fold<int>(0, (sum, p) => sum + (p['quantity'] as int? ?? 0))} unités',
                  ),
                  pw.Text(
                    'Valeur totale du stock : ${NumberFormat("#,##0.00", "fr_FR").format(
                      products.fold<double>(
                        0.0,
                        (sum, p) => sum + ((p['price'] as num? ?? 0.0) * (p['quantity'] as int? ?? 0)),
                      ),
                    )} FCFA',
                  ),
                ],
              ),
            ),
          ];
        },
      ),
    );

    return pdf;
  }

  /// Construit une cellule de tableau
  static pw.Widget _buildTableCell(String text, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          fontSize: isHeader ? 12 : 10,
        ),
      ),
    );
  }

  /// Échappe les champs CSV pour éviter les problèmes avec les virgules et guillemets
  static String _escapeCsvField(String field) {
    if (field.contains(',') || field.contains('"') || field.contains('\n')) {
      return '"${field.replaceAll('"', '""')}"';
    }
    return field;
  }

  /// Sauvegarde et partage un fichier CSV
  static Future<void> shareCSV(List<Map<String, dynamic>> products) async {
    try {
      final csvContent = await exportToCSV(products);
      final directory = await getTemporaryDirectory();
      final fileName = 'inventaire_${DateFormat('yyyyMMdd_HHmmss', 'fr_FR').format(DateTime.now())}.csv';
      final file = File('${directory.path}/$fileName');
      await file.writeAsString(csvContent);
      
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Export de l\'inventaire des produits',
        subject: 'Inventaire des produits',
      );
    } catch (e) {
      throw Exception('Erreur lors de l\'export CSV : $e');
    }
  }

  /// Sauvegarde et partage un fichier PDF
  static Future<void> sharePDF(List<Map<String, dynamic>> products) async {
    try {
      final pdf = await exportToPDF(products);
      final directory = await getTemporaryDirectory();
      final fileName = 'inventaire_${DateFormat('yyyyMMdd_HHmmss', 'fr_FR').format(DateTime.now())}.pdf';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(await pdf.save());
      
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Export PDF de l\'inventaire des produits',
        subject: 'Inventaire des produits',
      );
    } catch (e) {
      throw Exception('Erreur lors de l\'export PDF : $e');
    }
  }
}

