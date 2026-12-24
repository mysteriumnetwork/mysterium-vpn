import 'package:flutter/material.dart';
import 'package:mysterium_vpn/components/components.dart';
import 'package:mysterium_vpn/views/verify_email_view.dart';
import 'package:mysterium_vpn_design/styles/styles.dart';

class VerifyEmailPage extends StatelessWidget {
  const VerifyEmailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ColoredScaffold(
      backgroundColor: theme.palette.bgSidePanel,
      body: const SafeArea(child: VerifyEmailView()),
    );
  }
}
