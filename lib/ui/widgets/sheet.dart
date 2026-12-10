import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/models.dart';
import '../theme.dart';
import 'pressable.dart';

Future<T?> showLumoSheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: LumoColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => child,
    );

/// Padded sheet body with a grab handle and a title; respects the keyboard.
class SheetBody extends StatelessWidget {
  const SheetBody({super.key, required this.title, this.subtitle, required this.children});
  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(22, 12, 22, 28 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: LumoColors.line, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 18),
            Text(title, style: LumoText.title),
            if (subtitle != null) ...[const SizedBox(height: 4), Text(subtitle!, style: LumoText.label)],
            const SizedBox(height: 18),
            ...children,
          ],
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, this.onTap, this.color = LumoColors.lime});
  final String label;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: on ? color : LumoColors.surfaceHi, borderRadius: BorderRadius.circular(28)),
        child: Text(label, style: TextStyle(color: on ? LumoColors.bg : LumoColors.mute, fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class LumoField extends StatelessWidget {
  const LumoField({super.key, required this.controller, required this.hint, this.number = false, this.onChanged, this.big = false});
  final TextEditingController controller;
  final String hint;
  final bool number;
  final bool big;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      textCapitalization: TextCapitalization.sentences,
      inputFormatters: number ? [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)] : null,
      style: TextStyle(fontSize: big ? 22 : 16),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: LumoColors.mute),
        prefixText: number ? 'Rp ' : null,
        filled: true,
        fillColor: LumoColors.bg,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
    );
  }
}

/// Back button + centered title + optional trailing action, used by pushed screens.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.onAdd});
  final String title;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Pressable(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: LumoColors.surface, shape: BoxShape.circle, border: Border.all(color: LumoColors.line)),
            child: const Icon(Icons.arrow_back_rounded, size: 20),
          ),
        ),
        const Spacer(),
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const Spacer(),
        if (onAdd != null)
          Pressable(
            onTap: onAdd,
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(color: LumoColors.lime, shape: BoxShape.circle),
              child: const Icon(Icons.add_rounded, color: LumoColors.bg),
            ),
          )
        else
          const SizedBox(width: 44),
      ],
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.initials, required this.color, this.size = 40, this.badge});
  final String initials;
  final Color color;
  final double size;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.2)),
            alignment: Alignment.center,
            child: Text(initials, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: size * 0.34)),
          ),
          if (badge != null) Positioned(right: -2, bottom: -2, child: badge!),
        ],
      ),
    );
  }
}

void lumoToast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(22, 0, 22, 24),
      backgroundColor: LumoColors.surfaceHi,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ));
}

String shortDate(DateTime d) {
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${m[d.month - 1]}';
}

/// Horizontal chips to tag a payment with a spending category.
class CategoryChips extends StatelessWidget {
  const CategoryChips({super.key, required this.value, required this.onChanged, this.padding = EdgeInsets.zero});
  final Category value;
  final ValueChanged<Category> onChanged;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        physics: const BouncingScrollPhysics(),
        itemCount: Categories.spending.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final c = Categories.spending[i];
          final on = c == value;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(c);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: on ? c.color.withValues(alpha: 0.18) : Colors.transparent,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: on ? c.color : LumoColors.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(c.icon, size: 15, color: on ? c.color : LumoColors.mute),
                  const SizedBox(width: 6),
                  Text(c.name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: on ? LumoColors.ink : LumoColors.mute)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
