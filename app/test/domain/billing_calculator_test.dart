import 'package:flutter_test/flutter_test.dart';
import 'package:isubscribe/core/domain/billing_calculator.dart';
import 'package:isubscribe/core/domain/currency_converter.dart';

void main() {
  group('CurrencyConverter', () {
    test('converts via USD pivot and respects custom overrides', () {
      final converter = CurrencyConverter(
        usdRates: {'USD': 1.0, 'CNY': 7.20, 'HKD': 7.80},
        customRatesToBase: {'HKD': 0.95},
        baseCurrency: 'CNY',
      );

      expect(converter.rateToBase('CNY'), 1.0);
      expect(converter.convertToBase(10.0, 'USD'), closeTo(72.0, 0.001));
      // Custom override takes precedence over USD pivot
      expect(converter.convertToBase(100.0, 'HKD'), closeTo(95.0, 0.001));
    });
  });

  group('BillingCalculator', () {
    final converter = CurrencyConverter(
      usdRates: {'USD': 1.0, 'CNY': 7.25, 'HKD': 7.78},
      baseCurrency: 'CNY',
    );

    test('normalizes day/week/month/year cycles and excludes paused/one-time', () {
      final monthly = SubscriptionSnapshot(
        id: '1',
        name: 'ChatGPT',
        subscriptionType: 'recurring',
        renewalMode: 'auto',
        status: 'active',
        price: 20.0,
        currency: 'USD',
        billingCycleUnit: 'month',
        billingCycleCount: 1,
        startDate: DateTime(2026, 1, 1),
      );
      expect(
        BillingCalculator.monthlyEquivalentInBase(monthly, converter),
        closeTo(145.0, 0.01),
      );
      expect(
        BillingCalculator.annualEquivalentInBase(monthly, converter),
        closeTo(1740.0, 0.01),
      );

      final yearly = SubscriptionSnapshot(
        id: '2',
        name: '88VIP',
        subscriptionType: 'recurring',
        renewalMode: 'auto',
        status: 'active',
        price: 120.0,
        currency: 'CNY',
        billingCycleUnit: 'year',
        billingCycleCount: 1,
        startDate: DateTime(2026, 1, 1),
      );
      expect(
        BillingCalculator.monthlyEquivalentInBase(yearly, converter),
        closeTo(10.0, 0.001),
      );

      final paused = SubscriptionSnapshot(
        id: '3',
        name: 'Paused',
        subscriptionType: 'recurring',
        renewalMode: 'auto',
        status: 'paused',
        price: 100.0,
        currency: 'CNY',
        billingCycleUnit: 'month',
        billingCycleCount: 1,
        startDate: DateTime(2026, 1, 1),
      );
      expect(BillingCalculator.monthlyEquivalentInBase(paused, converter), 0.0);
    });

    test('computes even and custom AA carpool shares', () {
      final evenSplit = SubscriptionSnapshot(
        id: 'aa-1',
        name: 'Netflix',
        subscriptionType: 'recurring',
        renewalMode: 'auto',
        status: 'active',
        price: 100.0,
        currency: 'CNY',
        billingCycleUnit: 'month',
        billingCycleCount: 1,
        startDate: DateTime(2026, 1, 1),
        isShared: true,
        totalSeats: 4,
        mySeats: 1,
      );
      expect(BillingCalculator.effectiveAmount(evenSplit, useMyShare: true), 25.0);
      expect(BillingCalculator.effectiveAmount(evenSplit, useMyShare: false), 100.0);

      final customSplit = SubscriptionSnapshot(
        id: 'aa-2',
        name: 'iCloud+',
        subscriptionType: 'recurring',
        renewalMode: 'auto',
        status: 'active',
        price: 68.0,
        currency: 'CNY',
        billingCycleUnit: 'month',
        billingCycleCount: 1,
        startDate: DateTime(2026, 1, 1),
        isShared: true,
        totalSeats: 4,
        mySeats: 1,
        myShareAmount: 28.0,
      );
      expect(BillingCalculator.effectiveAmount(customSplit, useMyShare: true), 28.0);
    });

    test('computes one-time buyout daily amortization', () {
      final buyout = SubscriptionSnapshot(
        id: 'b-1',
        name: '10-Year Domain',
        subscriptionType: 'one_time',
        renewalMode: 'manual',
        status: 'active',
        price: 365.0,
        currency: 'CNY',
        billingCycleUnit: 'once',
        billingCycleCount: 1,
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2027, 1, 1),
      );
      expect(
        BillingCalculator.buyoutDailyAmortizationInBase(buyout, converter),
        closeTo(1.0, 0.001),
      );
      expect(BillingCalculator.monthlyEquivalentInBase(buyout, converter), 0.0);
    });

    test('clamps month-end billing dates accurately', () {
      final jan31 = DateTime(2026, 1, 31);
      final feb = BillingCalculator.advanceBillingDate(jan31, 'month', 1);
      expect(feb, DateTime(2026, 2, 28));

      final leapFeb =
          BillingCalculator.advanceBillingDate(DateTime(2024, 1, 31), 'month', 1);
      expect(leapFeb, DateTime(2024, 2, 29));
    });

    test('creates immutable billing snapshot preserving FX rate', () {
      final sub = SubscriptionSnapshot(
        id: 'sub-1',
        name: 'Cursor',
        subscriptionType: 'recurring',
        renewalMode: 'auto',
        status: 'active',
        price: 20.0,
        currency: 'USD',
        billingCycleUnit: 'month',
        billingCycleCount: 1,
        startDate: DateTime(2026, 1, 1),
        nextBillingDate: DateTime(2026, 12, 10),
      );
      final draft = BillingCalculator.createBillingSnapshot(sub, converter);
      expect(draft.amount, 20.0);
      expect(draft.myShareAmount, 20.0);
      expect(draft.rateToBase, closeTo(7.25, 0.001));
      expect(draft.billedDate, DateTime(2026, 12, 10));
    });
  });
}
