import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import 'animations.dart';

/// Modal tanlov oynasidagi bitta band.
class PickerItem<T> {
  final T value;
  final String label;
  final String? subtitle;

  /// O'ng tomondagi kichik nishon (masalan talon prefiksi `P-001`).
  final String? trailing;
  final IconData icon;
  final bool selected;

  /// Chegarasi ajratib ko'rsatiladi (masalan «Boshqa masala»).
  final bool dashed;

  const PickerItem({
    required this.value,
    required this.label,
    required this.icon,
    this.subtitle,
    this.trailing,
    this.selected = false,
    this.dashed = false,
  });
}

/// Umumiy modal tanlov oynasi — navbat olish va ariza yuborishда bir xil
/// tajriba beradi. Ekranда uzun ro'yxatlar yoyilmaydi, dizayn siqilmaydi.
class PickerSheet<T> extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<PickerItem<T>> items;

  const PickerSheet({
    super.key,
    required this.title,
    required this.items,
    this.subtitle,
  });

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    String? subtitle,
    required List<PickerItem<T>> items,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          PickerSheet<T>(title: title, subtitle: subtitle, items: items),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: scheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: scheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
              itemCount: items.length,
              itemBuilder: (context, i) => _row(context, items[i]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, PickerItem<T> item) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.pop(context, item.value),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            decoration: BoxDecoration(
              // Chegarasiz — tanlangani to'ldirish rangi bilan ajraladi.
              color: item.selected
                  ? scheme.primary.withValues(alpha: 0.12)
                  : scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(
                      alpha: item.selected ? 0.18 : 0.09,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(item.icon, size: 21, color: scheme.primary),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.25,
                          fontWeight: item.selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                      if (item.subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          item.subtitle!,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (item.trailing != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.trailing!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ],
                if (item.selected) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.check_circle, size: 20, color: scheme.primary),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bosilganda modal tanlov ochadigan qadam kartasi (1 → 2 → 3 oqimi uchun).
class StepCard extends StatelessWidget {
  final int step;
  final String label;
  final String? value;
  final String hint;
  final IconData icon;

  /// O'ng tomondagi kichik nishon (masalan `P-001`).
  final String? badge;
  final bool enabled;
  final VoidCallback onTap;

  const StepCard({
    super.key,
    required this.step,
    required this.label,
    required this.value,
    required this.hint,
    required this.icon,
    required this.onTap,
    this.badge,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = context.watch<AppState>().t;
    final done = value != null;

    // Chap chetdagi rangli tasma qadam holatini bildiradi:
    // to'ldirilgan — brend ko'k, kutilayotgan — sariq (ogohlantirish).
    final accent = done ? AppColors.blue : AppColors.warning;

    return Pressable(
      pressedScale: enabled ? 0.97 : 1,
      // ⚠️ Soya **Material'dan tashqarida** — ichkarida berilsa `clipBehavior`
      // uni karta ichiga qirqib, oq fonni kulrang qilib yuboradi.
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withValues(alpha: 0.10),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: IntrinsicHeight(
              child: Row(
                children: [
                  // Qadam holatining rangli tasmasi (raqamli kvadrat o'rniga).
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: done
                            ? AppGradients.action
                            : [accent, accent.withValues(alpha: 0.55)],
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Icon(icon, size: 13, color: scheme.onSurface.withValues(alpha: 0.50)),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: scheme.onSurface.withValues(alpha: 0.55),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  value ?? t.notSelected,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    height: 1.25,
                                    fontWeight: FontWeight.w700,
                                    color: done
                                        ? scheme.onSurface
                                        : scheme.onSurface.withValues(alpha: 0.45),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          if (badge != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: scheme.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                badge!,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          // Holat: to'ldirilgan — yashil chek; kutilayotgan —
                          // sariq «Tanlang» beji (chevron o'rniga).
                          if (done)
                            Container(
                              width: 26,
                              height: 26,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.success.withValues(alpha: 0.14),
                              ),
                              child: const Icon(Icons.check_rounded, size: 16, color: AppColors.success),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: enabled ? 0.16 : 0.08),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                hint,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: accent.withValues(alpha: enabled ? 1 : 0.55),
                                ),
                              ),
                            ),
                          const SizedBox(width: 14),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

