import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.onDark = false});

  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset('assets/images/app_logo.png', width: 40, height: 40, fit: BoxFit.cover),
        ),
        const SizedBox(width: 10),
        Text(
          'FixNear',
          style: AppText.display(20, color: onDark ? Colors.white : AppColors.ink),
        ),
      ],
    );
  }
}

class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed ?? () => Navigator.of(context).maybePop(),
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Icon(Icons.arrow_back_rounded, size: 20, color: AppColors.ink),
        ),
      ),
    );
  }
}

class SubPageBar extends StatelessWidget {
  const SubPageBar({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const AppBackButton(),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: AppText.display(20, weight: FontWeight.w700, spacing: -0.3),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.color = Colors.white,
    this.borderColor = AppColors.line,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final Color borderColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.background = AppColors.teal,
    this.foreground = Colors.white,
    this.height = 48,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color background;
  final Color foreground;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final btn = SizedBox(
      height: height,
      width: expand ? double.infinity : null,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: AppText.body(14, weight: FontWeight.w700),
        ),
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
    return btn;
  }
}

class OutlineAppButton extends StatelessWidget {
  const OutlineAppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.foreground = AppColors.tealDark,
    this.height = 48,
    this.expand = true,
    this.leading,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color foreground;
  final double height;
  final bool expand;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: expand ? double.infinity : null,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: foreground,
          side: const BorderSide(color: AppColors.lineStrong),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: AppText.body(14, weight: FontWeight.w700),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 8)],
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

class FixedBottomBar extends StatelessWidget {
  const FixedBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: child,
        ),
      ),
    );
  }
}

class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.icon,
    this.prefixLabel,
    this.helper,
    this.lines = 1,
    this.maxLength,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData? icon;
  final String? prefixLabel;
  final String? helper;
  final int lines;
  final int? maxLength;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: AppText.body(12, weight: FontWeight.w700)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: obscure ? 1 : lines,
          maxLength: maxLength,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          validator: validator,
          style: AppText.body(14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppText.body(14, color: AppColors.mute),
            filled: true,
            fillColor: Colors.white,
            prefixIcon: icon == null ? null : Icon(icon, size: 20, color: AppColors.mute),
            prefixText: prefixLabel == null ? null : '$prefixLabel ',
            prefixStyle: AppText.body(14, weight: FontWeight.w700),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.lineStrong, width: 1.2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.teal, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.danger, width: 1.2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.danger, width: 2),
            ),
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 4),
          Text(helper!, style: AppText.body(12, color: AppColors.mute)),
        ],
      ],
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: AppText.display(18, weight: FontWeight.w700, spacing: -0.2)),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.tealDark,
              minimumSize: const Size(44, 44),
              textStyle: AppText.body(13, weight: FontWeight.w700),
            ),
            child: Text(action!),
          ),
      ],
    );
  }
}

class DarkCallout extends StatelessWidget {
  const DarkCallout({
    super.key,
    required this.title,
    required this.message,
    required this.button,
    required this.onPressed,
  });

  final String title;
  final String message;
  final String button;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.tealDark,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.display(16, color: Colors.white)),
                const SizedBox(height: 4),
                Text(message, style: AppText.body(12, color: AppColors.onDarkMute, height: 1.4)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          PrimaryButton(
            label: button,
            height: 40,
            expand: false,
            background: AppColors.orange,
            foreground: AppColors.ink,
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}

class UnderlineTabs extends StatelessWidget {
  const UnderlineTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            InkWell(
              onTap: () => onChanged(i),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: i == index ? AppColors.teal : AppColors.line,
                      width: i == index ? 2.5 : 1,
                    ),
                  ),
                ),
                child: Text(
                  labels[i],
                  style: AppText.body(
                    13,
                    weight: i == index ? FontWeight.w700 : FontWeight.w500,
                    color: i == index ? AppColors.tealDark : AppColors.mute,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Gambar layanan dari server; ikon abu-abu bila belum ada atau gagal dimuat.
class ServiceImage extends StatelessWidget {
  const ServiceImage({super.key, required this.url, this.width, required this.height, this.radius = 10});

  final String? url;
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final placeholder = ImageSlot(width: width, height: height, radius: radius);
    if (url == null) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        url!,
        width: width ?? double.infinity,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      ),
    );
  }
}

class ImageSlot extends StatelessWidget {
  const ImageSlot({super.key, this.width, required this.height, this.radius = 10});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.slot,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: const Icon(Icons.image_outlined, color: AppColors.mute),
    );
  }
}

class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: AppColors.tealDark),
          ),
        ),
      ),
    );
  }
}

class NavItemData {
  const NavItemData(this.label, this.icon, this.activeIcon);

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.index,
    required this.onChanged,
    this.items = defaultItems,
  });

  static const defaultItems = [
    NavItemData('Beranda', Icons.home_outlined, Icons.home_rounded),
    NavItemData('Pesanan', Icons.receipt_long_outlined, Icons.receipt_long_rounded),
    NavItemData('Chat', Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded),
    NavItemData('Akun', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  final int index;
  final ValueChanged<int> onChanged;
  final List<NavItemData> items;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: index,
      onDestinationSelected: onChanged,
      backgroundColor: Colors.white,
      indicatorColor: AppColors.tealSoft,
      destinations: [
        for (final item in items)
          NavigationDestination(
            icon: Icon(item.icon),
            selectedIcon: Icon(item.activeIcon, color: AppColors.tealDark),
            label: item.label,
          ),
      ],
    );
  }
}
