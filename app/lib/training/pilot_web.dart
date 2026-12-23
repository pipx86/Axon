import 'dart:js_interop';

@JS('window.axonSignal')
external JSFunction? get _signal;
@JS('window.axonChoices')
external JSFunction? get _choices;

// The Worker installs these hooks only on the personal, opted-in /read page.
final void Function(String, List<Object>)? send = _signal == null
    ? null
    : (name, values) =>
          _signal?.callAsFunction(null, name.toJS, values.jsify());
final void Function()? changeChoice = _choices == null
    ? null
    : () => _choices?.callAsFunction();
