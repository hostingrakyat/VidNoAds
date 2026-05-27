import 'package:flutter/foundation.dart';

/// App-wide selected language ('en' or 'id'). Toggled from the home globe icon.
final ValueNotifier<String> appLang = ValueNotifier<String>('en');
