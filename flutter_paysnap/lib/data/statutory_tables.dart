/// Official Malaysia PERKESO SOCSO (Act 4) & EIS / SIP (Act 800)
/// monthly wage-bracket contribution table reflecting the RM6,000 ceiling
/// effective 1 October 2024.
class WageBracket {
  /// Inclusive upper wage bound for this bracket (`double.infinity` for >RM6,000).
  final double maxWage;

  /// SOCSO Category 1 (<60 yrs, Employment Injury + Invalidity) employee share.
  final double socsoCat1Employee;

  /// SOCSO Category 1 (<60 yrs) employer share.
  final double socsoCat1Employer;

  /// SOCSO Category 2 (>=60 yrs, Employment Injury only) employer share.
  final double socsoCat2Employer;

  /// EIS / SIP (Act 800) employee share (~0.2% of midpoint).
  final double eisEmployee;

  /// EIS / SIP (Act 800) employer share (~0.2% of midpoint).
  final double eisEmployer;

  const WageBracket({
    required this.maxWage,
    required this.socsoCat1Employee,
    required this.socsoCat1Employer,
    required this.socsoCat2Employer,
    required this.eisEmployee,
    required this.eisEmployer,
  });
}

class StatutoryTables {
  /// Wage ceiling in RM effective Oct 2024.
  static const double perkesoWageCeiling = 6000.0;

  static const List<WageBracket> _lowerBrackets = [
    WageBracket(
      maxWage: 30.0,
      socsoCat1Employee: 0.10,
      socsoCat1Employer: 0.40,
      socsoCat2Employer: 0.30,
      eisEmployee: 0.05,
      eisEmployer: 0.05,
    ),
    WageBracket(
      maxWage: 50.0,
      socsoCat1Employee: 0.20,
      socsoCat1Employer: 0.70,
      socsoCat2Employer: 0.50,
      eisEmployee: 0.10,
      eisEmployer: 0.10,
    ),
    WageBracket(
      maxWage: 70.0,
      socsoCat1Employee: 0.30,
      socsoCat1Employer: 1.10,
      socsoCat2Employer: 0.80,
      eisEmployee: 0.15,
      eisEmployer: 0.15,
    ),
    WageBracket(
      maxWage: 100.0,
      socsoCat1Employee: 0.40,
      socsoCat1Employer: 1.50,
      socsoCat2Employer: 1.10,
      eisEmployee: 0.20,
      eisEmployer: 0.20,
    ),
    WageBracket(
      maxWage: 140.0,
      socsoCat1Employee: 0.60,
      socsoCat1Employer: 2.10,
      socsoCat2Employer: 1.50,
      eisEmployee: 0.25,
      eisEmployer: 0.25,
    ),
    WageBracket(
      maxWage: 200.0,
      socsoCat1Employee: 0.85,
      socsoCat1Employer: 2.95,
      socsoCat2Employer: 2.10,
      eisEmployee: 0.35,
      eisEmployer: 0.35,
    ),
  ];

  /// Complete bracket schedule built once from the gazetted RM100 step rules
  /// (RM200.01–RM6,000.00, capped at RM5,900.01–RM6,000.00 & above).
  static final List<WageBracket> brackets = _buildBrackets();

  static List<WageBracket> _buildBrackets() {
    final list = <WageBracket>[..._lowerBrackets];
    // Official PERKESO RM100 wage bands from RM200.01-300.00 (k=0)
    // up to RM5,900.01-6,000.00 (k=57).
    // Verified checkpoints:
    // - k=0 (200-300):   SOCSO 1.25 / 4.35,  Cat2 3.15, EIS 0.50
    // - k=1 (300-400):   SOCSO 1.75 / 6.15,  Cat2 4.40, EIS 0.70
    // - k=2 (400-500):   SOCSO 2.25 / 7.85,  Cat2 5.65, EIS 0.90
    // - k=3 (500-600):   SOCSO 2.75 / 9.65,  Cat2 6.90, EIS 1.10
    // - k=7 (900-1000):  SOCSO 4.75 / 16.65, Cat2 11.90, EIS 1.90
    // - k=17 (1900-2000): SOCSO 9.75 / 34.15, Cat2 24.40, EIS 3.90
    // - k=47 (4900-5000): SOCSO 24.75 / 86.65, Cat2 61.90, EIS 9.90
    // - k=57 (5900-6000): SOCSO 29.75 / 104.15, Cat2 74.40, EIS 11.90
    int socsoErSen = 435; // RM4.35 at k=0
    int socsoCat2Sen = 315; // RM3.15 at k=0
    for (int k = 0; k <= 57; k++) {
      final upper = 300.0 + k * 100.0;
      if (k > 0) {
        socsoErSen += k.isOdd ? 180 : 170;
        socsoCat2Sen += 125;
      }
      final socsoEeSen = 125 + k * 50;
      final eisSen = 50 + k * 20;
      list.add(
        WageBracket(
          maxWage: k == 57 ? double.infinity : upper,
          socsoCat1Employee: socsoEeSen / 100.0,
          socsoCat1Employer: socsoErSen / 100.0,
          socsoCat2Employer: socsoCat2Sen / 100.0,
          eisEmployee: eisSen / 100.0,
          eisEmployer: eisSen / 100.0,
        ),
      );
    }
    return List.unmodifiable(list);
  }

  /// Looks up the exact official PERKESO bracket for a given monthly gross wage.
  static WageBracket lookup(double monthlyWage) {
    if (monthlyWage.isNaN || monthlyWage <= 0) {
      return const WageBracket(
        maxWage: 0,
        socsoCat1Employee: 0,
        socsoCat1Employer: 0,
        socsoCat2Employer: 0,
        eisEmployee: 0,
        eisEmployer: 0,
      );
    }
    for (final b in brackets) {
      if (monthlyWage <= b.maxWage) {
        return b;
      }
    }
    return brackets.last;
  }
}
