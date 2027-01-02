import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:paysnap_my/core/config.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Border? border;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.card,
        borderRadius: BorderRadius.circular(18),
        border: border ?? Border.all(color: p.border),
        boxShadow: AppShadows.card,
      ),
      child: child,
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const SectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: p.textDark,
              letterSpacing: -0.2,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class MoneyInputField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final ValueChanged<double> onChanged;
  final String? prefixText;
  final String? suffixText;
  final String? helperText;
  final bool allowDecimal;

  const MoneyInputField({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
    this.prefixText = 'RM ',
    this.suffixText,
    this.helperText,
    this.allowDecimal = true,
  });

  static String? _groupedPreview(String raw) {
    final cleaned = raw.replaceAll(',', '').trim();
    if (cleaned.isEmpty) return null;
    final parts = cleaned.split('.');
    final intPart = parts.first;
    if (intPart.length < 4) return null;
    final buf = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) buf.write(',');
      buf.write(intPart[i]);
    }
    if (parts.length > 1 && parts[1].isNotEmpty) {
      buf.write('.${parts[1]}');
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.textMuted,
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (_, val, _) {
                final preview = _groupedPreview(val.text);
                if (preview == null) return const SizedBox.shrink();
                return Text(
                  preview,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
          inputFormatters: [
            TextInputFormatter.withFunction((oldValue, newValue) {
              final stripped = newValue.text.replaceAll(',', '');
              final pattern = allowDecimal
                  ? RegExp(r'^\d{0,12}(\.\d{0,4})?$')
                  : RegExp(r'^\d{0,12}$');
              if (pattern.hasMatch(stripped)) {
                if (stripped == newValue.text) return newValue;
                return TextEditingValue(
                  text: stripped,
                  selection: TextSelection.collapsed(offset: stripped.length),
                );
              }
              return oldValue;
            }),
          ],
          onChanged: (raw) {
            final cleaned = raw.replaceAll(',', '').trim();
            final parsed = double.tryParse(cleaned);
            final val = (parsed != null && parsed.isFinite) ? parsed : 0.0;
            onChanged(val);
          },
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: p.textDark,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: p.surfaceInput,
            prefixText: prefixText,
            suffixText: suffixText,
            prefixStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: p.textMuted,
            ),
            suffixStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: p.textMuted,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: p.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: p.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
        if (helperText != null) ...[
          const SizedBox(height: 4),
          Text(
            helperText!,
            style: TextStyle(
              fontSize: 10.5,
              color: p.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

/// Compact pill segmented switcher for Malaysia tax years (YA 2026 / YA 2027).
/// Designed so long Malay labels stay on a single line at 360px.
class TaxYearSegmentedToggle extends StatelessWidget {
  final String label;
  final String label2026;
  final String label2027;
  final int selectedYear;
  final ValueChanged<int> onChanged;

  const TaxYearSegmentedToggle({
    super.key,
    required this.label,
    required this.label2026,
    required this.label2027,
    required this.selectedYear,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    Widget seg(int yr, String text) {
      final selected = selectedYear >= 2027 ? yr == 2027 : yr == 2026;
      return InkWell(
        key: ValueKey('tax_year_$yr'),
        borderRadius: BorderRadius.circular(999),
        onTap: () => onChanged(yr),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            text,
            maxLines: 1,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : p.textDark,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.textDark,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: p.surfaceInput,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: p.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                seg(2026, label2026),
                seg(2027, label2027),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class KeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? dotColor;
  final Color? valueColor;
  final bool bold;

  const KeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.dotColor,
    this.valueColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          if (dotColor != null) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            flex: 6,
            child: Text(
              label,
              style: TextStyle(
                fontSize: bold ? 13 : 12.5,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                color: bold ? p.textDark : p.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 4,
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: bold ? 13.5 : 12.5,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
                    color: valueColor ?? p.textDark,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable title prompt dialog that safely owns and disposes its TextEditingController.
Future<String?> showScenarioTitleDialog(
  BuildContext context, {
  required String title,
  required String hint,
  required String initialValue,
  required String cancelLabel,
  required String saveLabel,
}) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => _ScenarioTitleDialog(
      title: title,
      hint: hint,
      initialValue: initialValue,
      cancelLabel: cancelLabel,
      saveLabel: saveLabel,
    ),
  );
}

class _ScenarioTitleDialog extends StatefulWidget {
  final String title;
  final String hint;
  final String initialValue;
  final String cancelLabel;
  final String saveLabel;

  const _ScenarioTitleDialog({
    required this.title,
    required this.hint,
    required this.initialValue,
    required this.cancelLabel,
    required this.saveLabel,
  });

  @override
  State<_ScenarioTitleDialog> createState() => _ScenarioTitleDialogState();
}

class _ScenarioTitleDialogState extends State<_ScenarioTitleDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        decoration: InputDecoration(hintText: widget.hint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.cancelLabel),
        ),
        ElevatedButton(
          onPressed: () {
            final text = _ctrl.text.trim();
            Navigator.pop(
              context,
              text.isEmpty ? widget.initialValue : text,
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: Text(widget.saveLabel),
        ),
      ],
    );
  }
}

class QuickJumpItem {
  final String label;
  final GlobalKey targetKey;

  const QuickJumpItem(this.label, this.targetKey);
}

/// Compact horizontal pill strip that smoothly scrolls to a collapsible tool card.
class QuickJumpBar extends StatelessWidget {
  final List<QuickJumpItem> items;

  const QuickJumpBar({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final item = items[index];
          return InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () {
              final ctx = item.targetKey.currentContext;
              if (ctx != null) {
                Scrollable.ensureVisible(
                  ctx,
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  alignment: 0.06,
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.border),
              ),
              child: Center(
                child: Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: p.textDark,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
