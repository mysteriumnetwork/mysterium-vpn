import 'package:reactive_forms/reactive_forms.dart';

FormGroup signIn() => FormGroup({
  'email': FormControl<String>(validators: [Validators.required, Validators.email]),
});
