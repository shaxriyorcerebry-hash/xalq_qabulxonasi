import 'package:flutter/material.dart';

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
    final done = value != null;

    return Pressable(
      pressedScale: enabled ? 0.97 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: enabled ? onTap : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              // Chegarasiz: tanlanmagan — yumshoq to'ldirish, tanlangan —
              // urg'u rangi. Zamonaviy, tinch ko'rinish.
              color: done
                  ? Color.alphaBlend(
                      scheme.primary.withValues(alpha: 0.09),
                      scheme.surface,
                    )
                  : scheme.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0E3A6B).withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                // Qadam raqami → bajarilgach belgiga aylanadi.
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutBack,
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Container(
                    key: ValueKey(done),
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: done
                          ? scheme.primary
                          : scheme.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: done
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 22,
                          )
                        : Text(
                            '$step',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: scheme.primary,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            icon,
                            size: 13,
                            color: scheme.primary.withValues(alpha: 0.72),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: scheme.onSurface.withValues(alpha: 0.72),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        value ?? hint,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.25,
                          fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                          color: done
                              ? scheme.onSurface
                              : scheme.onSurface.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge != null) ...[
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
                      badge!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right,
                  color: scheme.onSurface.withValues(
                    alpha: enabled ? 0.52 : 0.30,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
