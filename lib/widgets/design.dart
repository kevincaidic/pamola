import 'dart:io';
import 'package:flutter/material.dart';

class Palette {
  static const ivory = Color(0xFFEBD0EE),
      forest = Color(0xFF492959),
      green = Color(0xFF79448C);
  static const sage = Color(0xFFF5E9F7),
      ink = Color(0xFF35243E),
      muted = Color(0xFF685170);
  static const border = Color(0xFFD7B9DF),
      amber = Color(0xFF8B6327),
      amberBg = Color(0xFFFAF1DD);
}

ThemeData palomaTheme() => ThemeData(
  fontFamily: 'PalomaSans',
  useMaterial3: true,
  scaffoldBackgroundColor: Palette.ivory,
  colorScheme: ColorScheme.fromSeed(
    seedColor: Palette.green,
    brightness: Brightness.light,
    primary: Palette.green,
    onPrimary: Colors.white,
    primaryContainer: Palette.sage,
    onPrimaryContainer: Palette.forest,
    secondary: Palette.green,
    surface: Palette.ivory,
    onSurface: Palette.ink,
    onSurfaceVariant: Palette.muted,
    outline: Palette.muted,
    outlineVariant: Palette.border,
  ),
  textTheme: const TextTheme(
    headlineLarge: TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.w700,
      color: Palette.forest,
      height: 1.15,
    ),
    headlineMedium: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      color: Palette.forest,
      height: 1.2,
    ),
    titleLarge: TextStyle(
      fontSize: 21,
      fontWeight: FontWeight.w700,
      color: Palette.forest,
    ),
    titleMedium: TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: Palette.forest,
    ),
    bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: Palette.ink),
    bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: Palette.muted),
    bodySmall: TextStyle(fontSize: 12, height: 1.45, color: Palette.muted),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Palette.ivory,
    foregroundColor: Palette.forest,
    centerTitle: false,
    elevation: 0,
    scrolledUnderElevation: 0,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.all(16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Palette.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Palette.border),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 52),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
  navigationBarTheme: const NavigationBarThemeData(
    backgroundColor: Palette.ivory,
    indicatorColor: Palette.sage,
    surfaceTintColor: Colors.transparent,
    height: 76,
  ),
);

class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: child,
    ),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.eco_outlined, color: Palette.green, size: 30),
      SizedBox(width: 10),
      Flexible(
        child: Text(
          'PAMOLA',
          style: TextStyle(
            fontSize: 17,
            letterSpacing: 3,
            color: Palette.forest,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.4,
      color: Palette.green,
    ),
  );
}

class BotanicalCard extends StatelessWidget {
  const BotanicalCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = 20,
  });
  final Widget child;
  final Color color;
  final double padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
      border: color == Colors.white ? Border.all(color: Palette.border) : null,
    ),
    child: child,
  );
}

class Notice extends StatelessWidget {
  const Notice(this.text, {super.key, this.caution = false});
  final String text;
  final bool caution;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: caution ? Palette.amberBg : Palette.sage,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        height: 1.5,
        color: caution ? Palette.amber : Palette.muted,
      ),
    ),
  );
}

class PlantBadge extends StatelessWidget {
  const PlantBadge(this.text, {super.key, this.caution = false});
  final String text;
  final bool caution;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: caution ? Palette.amberBg : Palette.sage,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 12,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: caution ? Palette.amber : Palette.green,
      ),
    ),
  );
}

class ActionButton extends StatelessWidget {
  const ActionButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.icon,
    this.secondary = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool secondary;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: onPressed,
      style: secondary
          ? FilledButton.styleFrom(
              backgroundColor: Palette.sage,
              foregroundColor: Palette.forest,
            )
          : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 21),
            const SizedBox(width: 10),
          ],
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    ),
  );
}

class PlantPhoto extends StatelessWidget {
  const PlantPhoto(
    this.path, {
    super.key,
    this.height = 180,
    this.fit = BoxFit.cover,
    this.label = 'Plant reference photograph',
    this.local = false,
  });
  final String? path;
  final double height;
  final BoxFit fit;
  final String label;
  final bool local;
  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Icon(Icons.eco_outlined, size: 48, color: Palette.green),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        color: Palette.sage,
        height: height,
        width: double.infinity,
        child: Semantics(
          label: label,
          image: true,
          child: path == null
              ? fallback
              : local
              ? Image.file(
                  File(path!),
                  fit: fit,
                  errorBuilder: (_, _, _) => fallback,
                )
              : Image.asset(
                  path!,
                  fit: fit,
                  errorBuilder: (_, _, _) => fallback,
                ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.eco_outlined,
    this.action,
    this.onAction,
  });
  final String title, message;
  final IconData icon;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => BotanicalCard(
    color: Palette.sage,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 40, color: Palette.green),
        const SizedBox(height: 16),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(message),
        if (action != null) ...[
          const SizedBox(height: 20),
          ActionButton(action!, onPressed: onAction),
        ],
      ],
    ),
  );
}

Future<void> showMessage(BuildContext context, String message) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
Future<bool> confirmDelete(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ) ??
    false;
