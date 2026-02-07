class DailyPoint {
  const DailyPoint({
    required this.date,
    required this.amount,
  });

  final DateTime date;
  final double amount;
}

class WeeklyTotal {
  const WeeklyTotal({
    required this.weekLabel,
    required this.total,
  });

  final String weekLabel;
  final double total;
}

class ContributorSlice {
  const ContributorSlice({
    required this.contributor,
    required this.amount,
  });

  final String contributor;
  final double amount;
}

class AnalyticsSummary {
  const AnalyticsSummary({
    required this.dailyTrend,
    required this.weeklyTotals,
    required this.contributionBreakdown,
  });

  final List<DailyPoint> dailyTrend;
  final List<WeeklyTotal> weeklyTotals;
  final List<ContributorSlice> contributionBreakdown;
}
