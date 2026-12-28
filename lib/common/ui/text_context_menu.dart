import 'package:flutter/material.dart';

/// TextField's default menu: on iOS the native one, whose paste needs no "Allow Paste" prompt.
Widget textFieldContextMenu(BuildContext context, EditableTextState editableTextState) =>
    SystemContextMenu.isSupportedByField(editableTextState)
    ? SystemContextMenu.editableText(editableTextState: editableTextState)
    : AdaptiveTextSelectionToolbar.editableText(editableTextState: editableTextState);
