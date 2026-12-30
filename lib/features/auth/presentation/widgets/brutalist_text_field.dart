// From Uiverse.io by mi-series - https://uiverse.io/mi-series/spotty-goose-56
// Brutalism input, adapted from the NEONPLAY website to Flutter: 2px
// neon-blue border, hard offset pink shadow, and on focus the field
// presses down (translateY + smaller shadow) like the CSS original.
// Icons are Lucide (lucide.dev), not Material icons.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_theme.dart';

class BrutalistTextField extends StatefulWidget {
  const BrutalistTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.isPassword = false,
    this.autofillHints,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool isPassword;
  final List<String>? autofillHints;
  final void Function(String)? onFieldSubmitted;

  @override
  State<BrutalistTextField> createState() => _BrutalistTextFieldState();
}

class _BrutalistTextFieldState extends State<BrutalistTextField> {
  final _focusNode = FocusNode();
  bool _obscureText = true;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() => _focused = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          transform: Matrix4.translationValues(0, _focused ? 3 : 0, 0),
          decoration: BoxDecoration(
            color: AppColors.field,
            border: Border.all(color: AppColors.accent, width: 2),
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: AppColors.accent2,
                offset: _focused ? const Offset(1, 2) : const Offset(3, 4),
                blurRadius: 0,
              ),
            ],
          ),
          child: TextFormField(
            controller: widget.controller,
            focusNode: _focusNode,
            validator: widget.validator,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            autofillHints: widget.autofillHints,
            onFieldSubmitted: widget.onFieldSubmitted,
            obscureText: widget.isPassword && _obscureText,
            style: const TextStyle(color: AppColors.text, fontSize: 15),
            cursorColor: AppColors.accent,
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: TextStyle(
                color: AppColors.muted.withValues(alpha: 0.7),
              ),
              prefixIcon: Icon(widget.icon, color: AppColors.accent),
              suffixIcon: widget.isPassword
                  ? IconButton(
                      tooltip: _obscureText ? 'Show password' : 'Hide password',
                      icon: Icon(
                        _obscureText ? LucideIcons.eyeOff : LucideIcons.eye,
                        color: AppColors.muted,
                      ),
                      onPressed: () =>
                          setState(() => _obscureText = !_obscureText),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 14,
              ),
              errorStyle: const TextStyle(color: AppColors.accent2),
            ),
          ),
        ),
      ],
    );
  }
}
