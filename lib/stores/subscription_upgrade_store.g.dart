// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscription_upgrade_store.dart';

// **************************************************************************
// StoreGenerator
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, unnecessary_brace_in_string_interps, unnecessary_lambdas, prefer_expression_function_bodies, lines_longer_than_80_chars, avoid_as, avoid_annotating_with_dynamic, no_leading_underscores_for_local_identifiers

mixin _$SubscriptionUpgradeStore on _SubscriptionUpgradeStore, Store {
  Computed<List<PurchasableProduct>>? _$purchasableProductsComputed;

  @override
  List<PurchasableProduct> get purchasableProducts =>
      (_$purchasableProductsComputed ??= Computed<List<PurchasableProduct>>(
        () => super.purchasableProducts,
        name: '_SubscriptionUpgradeStore.purchasableProducts',
      )).value;
  Computed<PurchasableProduct?>? _$currentProductComputed;

  @override
  PurchasableProduct? get currentProduct =>
      (_$currentProductComputed ??= Computed<PurchasableProduct?>(
        () => super.currentProduct,
        name: '_SubscriptionUpgradeStore.currentProduct',
      )).value;

  @override
  String toString() {
    return '''
purchasableProducts: ${purchasableProducts},
currentProduct: ${currentProduct}
    ''';
  }
}
