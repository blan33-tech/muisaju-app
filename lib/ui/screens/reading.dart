import 'package:material_ui/material_ui.dart';

import '../../content/reading.dart';
import '../../engine/saju.dart';
import '../widgets.dart';

ReadingBuilder builderFor(BuildContext context, String profileId) {
  final s = AppScope.of(context);
  final p = s.store.byId(profileId)!;
  return ReadingBuilder(s.copy, calculateSaju(p.birth),
      name: p.name, year: targetYearOf(DateTime.now()), variant: s.store.variantOf(profileId), picks: s.store.choicesOf(profileId));
}
