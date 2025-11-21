# Guide de test pour l'écran de gestion du stock

Ce guide vous aide à tester toutes les fonctionnalités de l'écran de gestion du stock (`stock_screen.dart`).

## Prérequis

1. Assurez-vous que Flutter est installé et configuré
2. Lancez l'application avec `flutter run`
3. Naviguez vers l'écran "Stock" via la barre de navigation en bas

## Tests de fonctionnalités de base

### 1. Ajout d'un produit

**Étapes :**
1. Cliquez sur le bouton flottant "+" en bas à droite
2. Remplissez le formulaire :
   - Nom du produit : "Produit Test 1"
   - Quantité : 10
   - Prix (optionnel) : 1000
3. Cliquez sur "Ajouter"

**Résultat attendu :**
- Une boîte de dialogue de confirmation apparaît avec un message de succès
- Le nouveau produit apparaît dans la liste
- Les champs du formulaire sont réinitialisés

**Tests de validation :**
- Essayez d'ajouter un produit sans nom → doit afficher une erreur
- Essayez d'ajouter un produit sans quantité → doit afficher une erreur
- Essayez d'ajouter un produit avec une quantité négative → doit afficher une erreur

### 2. Modification d'un produit

**Étapes (méthode 1 - dialogue) :**
1. Cliquez sur l'icône "Modifier" (crayon bleu) à côté d'un produit
2. Modifiez les champs souhaités dans le dialogue
3. Cliquez sur "Sauvegarder"

**Étapes (méthode 2 - édition inline) :**
1. Cliquez sur l'icône "Modifier" (crayon bleu) à côté d'un produit
2. Les champs deviennent éditables directement dans la carte
3. Modifiez les valeurs
4. Cliquez sur "Sauvegarder" ou sur "✕" pour annuler

**Résultat attendu :**
- Une confirmation de succès s'affiche
- Les modifications sont visibles immédiatement dans la liste

### 3. Suppression d'un produit

**Étapes :**
1. Cliquez sur l'icône "Supprimer" (poubelle rouge) à côté d'un produit
2. Confirmez la suppression dans la boîte de dialogue
3. Cliquez sur "Supprimer"

**Résultat attendu :**
- Une notification verte confirme la suppression
- Le produit disparaît de la liste

**Test de sécurité :**
- Cliquez sur "Annuler" dans la boîte de dialogue → le produit ne doit pas être supprimé

### 4. Recherche de produits

**Étapes :**
1. Saisissez du texte dans le champ de recherche en haut
2. Observez la liste se filtrer en temps réel

**Résultat attendu :**
- Seuls les produits dont le nom correspond à la recherche sont affichés
- La recherche est insensible à la casse
- Si aucun produit ne correspond, la liste est vide

**Tests supplémentaires :**
- Recherchez un nom partiel
- Recherchez un nom en majuscules/minuscules
- Effacez la recherche → tous les produits doivent réapparaître

## Tests de cas limites

### 1. Gestion des erreurs

**Test de connexion expirée :**
- Simulez une timeout (désactivez temporairement la base de données)
- Essayez d'ajouter/modifier/supprimer un produit
- Vérifiez qu'un message d'erreur approprié s'affiche

**Test de format invalide :**
- Essayez de saisir du texte dans le champ quantité
- Essayez de saisir des caractères spéciaux dans le champ prix
- Vérifiez que les erreurs sont affichées correctement

### 2. Performance avec beaucoup de produits

**Étapes :**
1. Ajoutez plusieurs produits (50+) pour tester la pagination
2. Faites défiler la liste
3. Testez la recherche avec beaucoup de produits

**Résultat attendu :**
- L'application reste fluide
- Le défilement est smooth
- La recherche fonctionne rapidement

## Tests d'accessibilité

### 1. Support des lecteurs d'écran

**Étapes :**
1. Activez le lecteur d'écran sur votre appareil
2. Naviguez dans l'écran de stock
3. Testez toutes les actions (ajout, modification, suppression)

**Résultat attendu :**
- Tous les éléments sont correctement annoncés
- Les labels et hints sont pertinents

## Checklist complète

- [ ] Ajout d'un produit avec tous les champs
- [ ] Ajout d'un produit sans prix
- [ ] Validation du formulaire d'ajout
- [ ] Modification via dialogue
- [ ] Modification inline
- [ ] Suppression avec confirmation
- [ ] Annulation de la suppression
- [ ] Recherche par nom exact
- [ ] Recherche par nom partiel
- [ ] Recherche insensible à la casse
- [ ] Affichage de la liste vide
- [ ] Affichage avec beaucoup de produits
- [ ] Gestion des erreurs réseau/BDD
- [ ] Accessibilité (lecteur d'écran)

## Notes pour les développeurs

Si vous rencontrez des problèmes :
1. Vérifiez les logs de la console pour les erreurs
2. Assurez-vous que la base de données est correctement initialisée
3. Vérifiez que tous les tests unitaires passent avec `flutter test`

