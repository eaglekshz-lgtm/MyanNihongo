import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_surface.dart';

class QuestionCountSelector extends StatefulWidget {
  const QuestionCountSelector({
    super.key,
    required this.initialValue,
    required this.maxQuestions,
    required this.onValueChanged,
  });

  final int initialValue;
  final int maxQuestions;
  final ValueChanged<int> onValueChanged;

  @override
  State<QuestionCountSelector> createState() => _QuestionCountSelectorState();
}

class _QuestionCountSelectorState extends State<QuestionCountSelector> {
  late double _currentValue;
  late int _displayValue;

  @override
  void initState() {
    super.initState();
    final initialValue = _clampQuestionCount(widget.initialValue).toDouble();
    _currentValue = initialValue;
    _displayValue = _calculateDisplayValue(initialValue);
  }

  @override
  void didUpdateWidget(QuestionCountSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.maxQuestions != oldWidget.maxQuestions ||
        widget.initialValue != oldWidget.initialValue) {
      final nextValue = _clampQuestionCount(widget.initialValue).toDouble();
      if (nextValue != _currentValue) {
        setState(() {
          _currentValue = nextValue;
          _displayValue = _calculateDisplayValue(nextValue);
        });
      }
    }
  }

  int _clampQuestionCount(int value) {
    if (widget.maxQuestions <= 0) return 0;
    return value.clamp(1, widget.maxQuestions);
  }

  int _calculateDisplayValue(double value) {
    if (widget.maxQuestions <= 10) return widget.maxQuestions;
    if (value >= widget.maxQuestions - 5) return widget.maxQuestions;

    final rounded = (value / 10).round() * 10;
    return rounded < 10 ? 10 : rounded;
  }

  void _setQuestionCount(int value, {required bool notify}) {
    final safeValue = _clampQuestionCount(value);
    setState(() {
      _displayValue = safeValue;
      _currentValue = safeValue.toDouble();
    });

    if (notify) {
      widget.onValueChanged(safeValue);
    }
  }

  @override
  Widget build(BuildContext context) {
    const sliderMin = 1.0;
    final sliderMax = widget.maxQuestions.toDouble().clamp(
      sliderMin,
      double.infinity,
    );
    final sliderValue = _currentValue.clamp(sliderMin, sliderMax);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: PremiumColors.panel.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PremiumColors.border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Question Count',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: PremiumColors.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.maxQuestions} words available',
                      style: AppTheme.bodySmall.copyWith(
                        color: PremiumColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 80,
                height: 44,
                decoration: BoxDecoration(
                  color: PremiumColors.panelElevated,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: Text(
                          _displayValue.toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleMedium.copyWith(
                            color: AppColors.textPrimaryInv,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: 26,
                      decoration: const BoxDecoration(
                        border: Border(
                          left: BorderSide(
                            color: PremiumColors.border,
                            width: 0.5,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: _CountArrowButton(
                              icon: Icons.keyboard_arrow_up_rounded,
                              isEnabled: _displayValue < widget.maxQuestions,
                              onTap: () => _setQuestionCount(
                                _displayValue + 1,
                                notify: true,
                              ),
                            ),
                          ),
                          const Divider(
                            height: 0.5,
                            thickness: 0.5,
                            color: AppColors.borderDark,
                          ),
                          Expanded(
                            child: _CountArrowButton(
                              icon: Icons.keyboard_arrow_down_rounded,
                              isEnabled: _displayValue > 1,
                              onTap: () => _setQuestionCount(
                                _displayValue - 1,
                                notify: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.green,
              inactiveTrackColor: PremiumColors.panelSoft,
              thumbColor: Colors.white,
              overlayColor: AppColors.green.withValues(alpha: 0.12),
              valueIndicatorColor: PremiumColors.panelElevated,
              valueIndicatorTextStyle: AppTheme.bodySmall.copyWith(
                color: AppColors.textPrimaryInv,
                fontWeight: FontWeight.w700,
              ),
              trackHeight: 5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
            ),
            child: Slider(
              value: sliderValue,
              min: sliderMin,
              max: sliderMax,
              divisions: widget.maxQuestions > 10
                  ? ((widget.maxQuestions - 10) / 10).ceil().clamp(1, 100)
                  : 1,
              label: _displayValue.toString(),
              onChanged: widget.maxQuestions > 1
                  ? (value) {
                      setState(() {
                        _currentValue = value;
                        _displayValue = _calculateDisplayValue(value);
                      });
                    }
                  : null,
              onChangeEnd: (value) {
                final finalValue = _calculateDisplayValue(value);
                _setQuestionCount(finalValue, notify: true);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CountArrowButton extends StatelessWidget {
  const _CountArrowButton({
    required this.icon,
    required this.isEnabled,
    required this.onTap,
  });

  final IconData icon;
  final bool isEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isEnabled ? onTap : null,
        child: Center(
          child: Icon(
            icon,
            size: 16,
            color: isEnabled
                ? AppColors.textPrimaryInv
                : PremiumColors.textMuted,
          ),
        ),
      ),
    );
  }
}
