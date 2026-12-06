import 'package:flutter/widgets.dart';

import '../../models/wrapped.dart';
import 'share_card.dart';
import 'slides/spend_slides.dart';
import 'slides/story_slides.dart';
import 'slides/top_slides.dart';

export 'share_card.dart';
export 'slides/spend_slides.dart';
export 'slides/story_slides.dart';
export 'slides/top_slides.dart';
export 'wrapped_art.dart';

/// Top 5 needs at least this many subscriptions with spending.
const _minRanked = 2;

/// The slides in story order. Slides with nothing to say are left out.
List<Widget> wrappedSlides(WrappedStats s, String symbol) => [
  IntroSlide(stats: s, symbol: symbol),
  TotalSlide(stats: s, symbol: symbol),
  if (s.subTotals.length >= _minRanked) TopSubsSlide(stats: s, symbol: symbol),
  TopSubSlide(stats: s, symbol: symbol),
  TopCategorySlide(stats: s, symbol: symbol),
  PeakMonthSlide(stats: s, symbol: symbol),
  if (s.newSubs.isNotEmpty) NewSubsSlide(stats: s, symbol: symbol),
  if (s.priceHikes.isNotEmpty) PriceHikesSlide(stats: s, symbol: symbol),
  if (s.cancelled.isNotEmpty) CutSavedSlide(stats: s, symbol: symbol),
  PersonaSlide(stats: s, symbol: symbol),
  ShareSlide(stats: s, symbol: symbol),
];
