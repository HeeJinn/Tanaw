import 'package:flutter/material.dart';
import 'package:b_risk/core/theme/app_theme.dart';

/// "TANAW" in the logo's green-to-blue sweep.
class TanawWordmark extends StatelessWidget {
  final double fontSize;

  const TanawWordmark({super.key, this.fontSize = 32});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Tanaw',
      child: ExcludeSemantics(
        child: ShaderMask(
          shaderCallback: Brand.gradient.createShader,
          // The mask paints the gradient over white text
          child: Text(
            'TANAW',
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  letterSpacing: fontSize * 0.08,
                  color: Colors.white,
                ),
          ),
        ),
      ),
    );
  }
}

/// The logo on a white tile, so its white background reads as intentional
/// in dark mode too.
class LogoBadge extends StatelessWidget {
  final double size;
  final bool full; // full logo with wordmark, or just the emblem

  const LogoBadge({super.key, this.size = 44, this.full = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Image.asset(
        full ? Brand.logo : Brand.emblem,
        fit: BoxFit.contain,
        semanticLabel: 'Tanaw logo',
      ),
    );
  }
}
