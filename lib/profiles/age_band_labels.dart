import '../l10n/generated/app_localizations.dart';
import 'age_band.dart';

extension AgeBandLabel on AgeBand {
  String label(AppLocalizations l10n) => switch (this) {
    AgeBand.littleExplorers => l10n.ageBandLittleExplorers,
    AgeBand.curiousMinds => l10n.ageBandCuriousMinds,
    AgeBand.youngLearners => l10n.ageBandYoungLearners,
    AgeBand.brightStars => l10n.ageBandBrightStars,
  };
}
