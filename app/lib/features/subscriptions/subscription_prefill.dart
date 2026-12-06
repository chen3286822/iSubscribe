class SubscriptionPrefill {
  const SubscriptionPrefill({
    this.name,
    this.price,
    this.renewalPrice,
    this.voucherAmount,
    this.currency,
    this.subscriptionType,
    this.renewalMode,
    this.billingCycleUnit,
    this.billingCycleCount,
    this.startDate,
    this.nextBillingDate,
    this.trialEndDate,
    this.url,
    this.notes,
    this.providerKey,
    this.iconName,
    this.brandColor,
    this.categoryId,
    this.sourceDraftId,
  });

  final String? name;
  final double? price;
  final double? renewalPrice;
  final double? voucherAmount;
  final String? currency;
  final String? subscriptionType;
  final String? renewalMode;
  final String? billingCycleUnit;
  final int? billingCycleCount;
  final DateTime? startDate;
  final DateTime? nextBillingDate;
  final DateTime? trialEndDate;
  final String? url;
  final String? notes;
  final String? providerKey;
  final String? iconName;
  final String? brandColor;
  final String? categoryId;
  final String? sourceDraftId;
}
