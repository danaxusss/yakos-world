/// The four age bands from the plan. A parent picks one per child.
enum AgeBand {
  /// 2–3: tap only, no wrong answers, no timers.
  littleExplorers(minAge: 2, maxAge: 3),

  /// 3–4: tap and drag, 2–4 choices, spoken hints.
  curiousMinds(minAge: 3, maxAge: 4),

  /// 4–6: tracing, simple puzzles, short stories.
  youngLearners(minAge: 4, maxAge: 6),

  /// 6–8: reading, light challenges, timers allowed.
  brightStars(minAge: 6, maxAge: 8);

  const AgeBand({required this.minAge, required this.maxAge});

  final int minAge;
  final int maxAge;

  /// Toddler mode: every tap is a good tap. No "try again", no scoring.
  bool get errorless => this == AgeBand.littleExplorers;

  /// Timers and light challenges are allowed only for the oldest band.
  bool get allowsTimers => this == AgeBand.brightStars;

  static AgeBand fromName(String? name) => AgeBand.values.firstWhere(
    (b) => b.name == name,
    orElse: () => AgeBand.curiousMinds,
  );
}
