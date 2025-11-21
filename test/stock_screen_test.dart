import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:boutiq_plus/screens/stock_screen.dart';
import 'package:mockito/mockito.dart';
import 'idatabase_service_mock.mocks.dart';
import 'package:boutiq_plus/services/idatabase_service.dart';
import 'package:mockito/mockito.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:boutiq_plus/services/database_service.dart' as db;
import 'package:flutter/widgets.dart';

class MockDatabaseService extends Mock implements db.DatabaseService {}

void main() {
  late MockIDatabaseService mockDb;
  setUp(() {
    mockDb = MockIDatabaseService();
    // Stub par défaut pour éviter les erreurs de chargement
    when(mockDb.getProducts()).thenAnswer((_) async => []);
    when(mockDb.addProduct(any, any, any)).thenAnswer((_) async => null);
    when(mockDb.updateProduct(any, any, any, any)).thenAnswer((_) async => null);
    when(mockDb.deleteProduct(any)).thenAnswer((_) async => null);
  });

  group('StockScreen Widget', () {
        testWidgets('Modifie un produit avec le mock', (WidgetTester tester) async {
          when(mockDb.getProducts()).thenAnswer((_) async => [
            {"id": 1, "name": "Test", "quantity": 10, "price": 1000.0},
          ]);
          when(mockDb.updateProduct(any, any, any, any)).thenAnswer((_) async => null);
          await tester.pumpWidget(MaterialApp(home: StockScreen(dbService: mockDb)));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Modifier'));
          await tester.pumpAndSettle();
          await tester.enterText(find.widgetWithText(TextField, 'Nom'), 'TestModifié');
          await tester.enterText(find.widgetWithText(TextField, 'Qté'), '15');
          await tester.enterText(find.widgetWithText(TextField, 'Prix'), '2000');
          await tester.tap(find.text('Sauvegarder'));
          await tester.pump();
          verify(mockDb.updateProduct(1, 'TestModifié', 15, 2000.0)).called(1);
        });

        testWidgets('Supprime un produit avec le mock', (WidgetTester tester) async {
          when(mockDb.getProducts()).thenAnswer((_) async => [
            {"id": 1, "name": "Test", "quantity": 10, "price": 1000.0},
          ]);
          when(mockDb.deleteProduct(any)).thenAnswer((_) async => null);
          await tester.pumpWidget(MaterialApp(home: StockScreen(dbService: mockDb)));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Supprimer'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Supprimer'));
          await tester.pump();
          verify(mockDb.deleteProduct(1)).called(1);
        });
    testWidgets('Affiche le titre et le bouton d\'ajout', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(home: StockScreen(dbService: mockDb)));
      expect(find.text('Gestion du stock'), findsOneWidget);
      expect(find.byTooltip('Ajouter un produit'), findsOneWidget);
    });

    testWidgets('Affiche le champ de recherche', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(home: StockScreen(dbService: mockDb)));
      expect(find.byType(TextField), findsWidgets);
      expect(find.widgetWithText(TextField, 'Recherche'), findsOneWidget);
    });

    testWidgets('Ouvre le formulaire d\'ajout de produit', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(home: StockScreen(dbService: mockDb)));
      await tester.tap(find.byTooltip('Ajouter un produit'));
      await tester.pumpAndSettle();
      expect(find.text('Ajouter un produit'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Nom du produit'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Quantité'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Prix (FCFA) - optionnel'), findsOneWidget);
    });

    testWidgets('Affiche le message d\'erreur si ajout invalide', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(home: StockScreen(dbService: mockDb)));
      await tester.tap(find.byTooltip('Ajouter un produit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajouter'));
      await tester.pump();
      // Récupère le champ Nom du produit dans la boîte de dialogue
      final dialog = find.byType(AlertDialog);
      final nameField = find.descendant(
        of: dialog,
        matching: find.widgetWithText(TextField, 'Nom du produit'),
      );
      final qtyField = find.descendant(
        of: dialog,
        matching: find.widgetWithText(TextField, 'Quantité'),
      );
      final nameTextField = tester.widget<TextField>(nameField);
      final qtyTextField = tester.widget<TextField>(qtyField);
      expect(nameTextField.decoration?.errorText?.contains('obligatoire'), isTrue);
      expect(qtyTextField.decoration?.errorText?.contains('obligatoire'), isTrue);
    });

    testWidgets('Filtre la liste des produits', (WidgetTester tester) async {
      // Exemple d'utilisation du mock pour simuler des produits
      when(mockDb.getProducts()).thenAnswer((_) async => [
        {"id": 1, "name": "Test", "quantity": 10, "price": 1000.0},
        {"id": 2, "name": "Autre", "quantity": 5, "price": 500.0},
      ]);
      await tester.pumpWidget(MaterialApp(home: StockScreen(dbService: mockDb)));
      await tester.enterText(find.widgetWithText(TextField, 'Recherche'), 'Test');
      await tester.pump();
      // Vérifie que seul le ListTile du produit "Test" est affiché
      final productTiles = find.descendant(
        of: find.byType(ListView),
        matching: find.widgetWithText(ListTile, 'Test'),
      );
      expect(productTiles, findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Autre'), findsNothing);
    });

    testWidgets('Ajoute un produit avec le mock', (WidgetTester tester) async {
      when(mockDb.addProduct(any, any, any)).thenAnswer((_) async => null);
      await tester.pumpWidget(MaterialApp(home: StockScreen(dbService: mockDb)));
      await tester.tap(find.byTooltip('Ajouter un produit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Nom du produit'), 'ProduitMock');
      await tester.enterText(find.widgetWithText(TextField, 'Quantité'), '5');
      await tester.enterText(find.widgetWithText(TextField, 'Prix (FCFA) - optionnel'), '100');
      await tester.tap(find.text('Ajouter'));
      await tester.pump();
      verify(mockDb.addProduct('ProduitMock', 5, 100.0)).called(1);
    });
  });
}
