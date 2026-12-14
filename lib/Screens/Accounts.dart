import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:movcheck/providers/theme_provider.dart';
import 'package:movcheck/theme/app_theme.dart';
import 'package:movcheck/widgets/glass_card.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final user = FirebaseAuth.instance.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = themeProvider.accent;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── Glass App Bar ────────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 100.0,
            pinned: true,
            backgroundColor: Colors.transparent,
            flexibleSpace: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF0E0F1A).withValues(alpha: 0.88)
                        : Colors.white.withValues(alpha: 0.88),
                  ),
                  child: FlexibleSpaceBar(
                    titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
                    title: Text(
                      'Account',
                      style: TextStyle(
                        fontFamily: 'ClashDisplay',
                        fontWeight: FontWeight.w700,
                        fontSize: 34,
                        color: isDark ? const Color(0xFFECECF8) : const Color(0xFF1A1A2E),
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Profile Card ───────────────────────────────────────────────
                if (user != null) ...[
                  _SectionLabel('Profile'),
                  const SizedBox(height: 10),
                  GlassCard(
                    accentColor: accent.primary,
                    child: Row(
                      children: [
                        // Avatar ring
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [accent.primary, accent.secondary],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: accent.glow.withValues(alpha: 0.35),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              (user.displayName?.isNotEmpty == true
                                      ? user.displayName![0]
                                      : user.email?[0] ?? '?')
                                  .toUpperCase(),
                              style: const TextStyle(
                                fontFamily: 'ClashDisplay',
                                fontSize: 24,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.displayName ?? 'No username',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(fontSize: 17),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                user.email ?? 'No email',
                                style: Theme.of(context).textTheme.bodySmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                ],

                // ── Preferences ─────────────────────────────────────────────────
                _SectionLabel('Preferences'),
                const SizedBox(height: 10),

                // Dark mode toggle
                GlassCard(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent.primary.withValues(alpha: 0.15),
                        ),
                        child: Icon(
                          isDark
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          color: accent.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Dark Mode',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
                      Switch.adaptive(
                        value: themeProvider.themeMode == ThemeMode.dark,
                        onChanged: (value) {
                          context.read<ThemeProvider>().toggleTheme(value);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Accent colour picker
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: accent.primary.withValues(alpha: 0.15),
                            ),
                            child: Icon(
                              Icons.palette_outlined,
                              color: accent.primary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Text(
                            'Accent Colour',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: AppAccents.all.map((palette) {
                          final isActive = themeProvider.accent == palette;
                          return GestureDetector(
                            onTap: () {
                              context
                                  .read<ThemeProvider>()
                                  .setAccent(palette);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: isActive ? 50 : 44,
                              height: isActive ? 50 : 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    palette.primary,
                                    palette.secondary,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                border: Border.all(
                                  color: isActive
                                      ? Colors.white.withValues(alpha: 0.85)
                                      : Colors.transparent,
                                  width: isActive ? 2.5 : 0,
                                ),
                                boxShadow: isActive
                                    ? [
                                        BoxShadow(
                                          color: palette.glow
                                              .withValues(alpha: 0.55),
                                          blurRadius: 16,
                                          spreadRadius: 2,
                                        ),
                                      ]
                                    : [],
                              ),
                              child: isActive
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    )
                                  : null,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: AppAccents.all.map((palette) {
                          return Text(
                            palette.name,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontSize: 11),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // ── Log Out ────────────────────────────────────────────────────
                GlassButton(
                  label: 'LOG OUT',
                  accent: accent,
                  errorColor: Theme.of(context).colorScheme.error,
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  onTap: () async {
                    await FirebaseAuth.instance.signOut();
                  },
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              letterSpacing: 2,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
      ),
    );
  }
}
