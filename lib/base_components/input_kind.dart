import 'package:flutter/services.dart';

/// What a text field holds, which sets how the system keyboard helps with
/// it: autocorrect, suggestions and smart punctuation for prose, the text
/// as typed for anything a machine reads.
enum InputKind {
  /// Prose, such as a commit message or a chat: autocorrect, suggestions
  /// and smart quotes and dashes on.
  text,

  /// A query, such as a search, Quick Open or a filter: typed as is, with
  /// the keyboard's suggestions and its Search key.
  search,

  /// Code or a name a machine reads, such as a glob, a file or folder name
  /// or a branch: typed as is.
  code;

  /// Whether the keyboard corrects words as they're typed.
  bool get autocorrects => this == InputKind.text;

  /// Whether the keyboard suggests words above its keys.
  ///
  /// On for [search] too: without suggestions, Android's keyboards don't
  /// put letters together, so a search in Vietnamese (Telex), or in
  /// Japanese, can't be typed.
  bool get suggests => switch (this) {
    InputKind.text || InputKind.search => true,
    InputKind.code => false,
  };

  /// Straight quotes for [search] and [code]; the platform's default, by
  /// whether the text is obscured, for [text].
  SmartQuotesType? get smartQuotesType => switch (this) {
    InputKind.text => null,
    InputKind.search || InputKind.code => SmartQuotesType.disabled,
  };

  /// Plain hyphens for [search] and [code]; the platform's default for
  /// [text].
  SmartDashesType? get smartDashesType => switch (this) {
    InputKind.text => null,
    InputKind.search || InputKind.code => SmartDashesType.disabled,
  };

  /// The keyboard's action key when the field asks for none of its own:
  /// Search for [search].
  TextInputAction? get inputAction => switch (this) {
    InputKind.search => TextInputAction.search,
    InputKind.text || InputKind.code => null,
  };
}
