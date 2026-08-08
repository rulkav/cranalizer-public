enum ChartPeriod {
  hour1,
  hour4,
  day1,
  day7,
  day30,
}

extension ChartPeriodX on ChartPeriod {
  String get label {
    switch (this) {
      case ChartPeriod.hour1:
        return '1H';
      case ChartPeriod.hour4:
        return '4H';
      case ChartPeriod.day1:
        return '24H';
      case ChartPeriod.day7:
        return '7D';
      case ChartPeriod.day30:
        return '30D';
    }
  }

  String get binanceInterval {
    switch (this) {
      case ChartPeriod.hour1:
        return '1m';
      case ChartPeriod.hour4:
        return '5m';
      case ChartPeriod.day1:
        return '15m';
      case ChartPeriod.day7:
        return '1h';
      case ChartPeriod.day30:
        return '4h';
    }
  }

  String get bybitInterval {
    switch (this) {
      case ChartPeriod.hour1:
        return '1';
      case ChartPeriod.hour4:
        return '5';
      case ChartPeriod.day1:
        return '15';
      case ChartPeriod.day7:
        return '60';
      case ChartPeriod.day30:
        return '240';
    }
  }

  int get limit {
    switch (this) {
      case ChartPeriod.hour1:
        return 60;
      case ChartPeriod.hour4:
        return 48;
      case ChartPeriod.day1:
        return 96;
      case ChartPeriod.day7:
        return 168;
      case ChartPeriod.day30:
        return 180;
    }
  }
}
