import 'package:flutter/widgets.dart';

bool checkMediaWidth(BuildContext context, double width) =>
    MediaQuery.sizeOf(context).width < width;
