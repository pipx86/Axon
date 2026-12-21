import 'package:flutter/widgets.dart';

Future<void> firstVisibleFrame() => WidgetsBinding.instance.endOfFrame;
