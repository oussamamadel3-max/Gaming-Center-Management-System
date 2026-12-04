import 'package:flutter/material.dart';

/// Locales shipped with app_core ARB files.
const List<Locale> kSupportedLocales = [
  Locale('en'),
  Locale('ar'),
];

// Arabic-market product (DEF-16): a fresh install with no saved locale
// preference must default to Arabic/RTL, not English/LTR.
const Locale kDefaultLocale = Locale('ar');
