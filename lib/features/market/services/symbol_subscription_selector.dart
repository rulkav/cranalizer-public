import '../models/trading_pair_comparison.dart';

List<String> selectSubscriptionSymbols(
  List<TradingPairComparison> pairs,
  Set<String> favoriteSymbols,
) {
  final sortedPairs = List<TradingPairComparison>.from(pairs)
    ..sort((a, b) => b.totalVolume.compareTo(a.totalVolume));

  final selected = <String>{};
  final topPairs = sortedPairs.take(10);
  for (final pair in topPairs) {
    selected.add(pair.symbol);
  }

  final maxVolume = sortedPairs.isEmpty ? 0.0 : sortedPairs.first.totalVolume;
  final threshold = maxVolume * 0.05;

  final closestToThreshold = List<TradingPairComparison>.from(sortedPairs)
    ..sort(
      (a, b) => (a.totalVolume - threshold)
          .abs()
          .compareTo((b.totalVolume - threshold).abs()),
    );

  for (final pair in closestToThreshold) {
    if (selected.length >= 20) {
      break;
    }
    selected.add(pair.symbol);
  }

  selected.addAll(favoriteSymbols);

  return selected.toList()..sort();
}
