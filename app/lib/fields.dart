/// Fields to type numbers and texts into. They calculate while typing.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'texts.dart';
import 'ui.dart';

class NumberField extends StatefulWidget {
  const NumberField({super.key, required this.label, required this.value, required this.onChanged, this.unit, this.high = 1e8, this.whole = false, this.plain = false, this.emptyIsZero = true, this.helper, this.dense = false});

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final String? unit, helper;
  final double high;
  final bool whole;

  /// A year: no dots between the digits.
  final bool plain;

  /// Shows an empty field instead of a zero.
  final bool emptyIsZero;

  /// One of three next to each other, with the label above the row.
  final bool dense;

  @override
  State<NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<NumberField> {
  final _focus = FocusNode();
  late final TextEditingController _text;
  bool _ready = false, _wrong = false;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController();
    _focus.addListener(() {
      if (!_focus.hasFocus) setState(_show);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_ready || !_focus.hasFocus) _show();
    _ready = true;
  }

  @override
  void didUpdateWidget(NumberField old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && old.value != widget.value) _show();
  }

  void _show() {
    final v = widget.value;
    _wrong = false;
    _text.text = v == 0 && widget.emptyIsZero ? '' : (widget.plain ? '${v.round()}' : Texts.of(context).short(v));
  }

  void _typed(String text) {
    final value = text.trim().isEmpty ? 0.0 : Texts.of(context).parse(text);
    setState(() => _wrong = value == null || value < 0 || value > widget.high);
    if (_wrong) return;
    widget.onChanged(widget.whole || widget.plain ? value!.roundToDouble() : value!);
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    final field = TextField(
      controller: _text,
      focusNode: _focus,
      onChanged: _typed,
      textAlign: widget.dense ? TextAlign.center : TextAlign.start,
      keyboardType: TextInputType.numberWithOptions(decimal: !widget.whole && !widget.plain),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')), LengthLimitingTextInputFormatter(14)],
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]),
      decoration: InputDecoration(
        labelText: widget.dense ? null : widget.label,
        hintText: '0',
        hintStyle: const TextStyle(color: Palette.muted, fontWeight: FontWeight.w400),
        suffixText: widget.dense ? null : widget.unit,
        helperText: widget.helper,
        errorText: _wrong ? (widget.dense ? '' : t('Bitte eine Zahl bis ${t.short(widget.high)}', 'Please enter a number up to ${t.short(widget.high)}')) : null,
        isDense: widget.dense,
        contentPadding: widget.dense ? const EdgeInsets.symmetric(horizontal: 6, vertical: 12) : null,
      ),
    );
    return widget.dense ? Semantics(label: widget.label, child: field) : field;
  }
}

class WordField extends StatefulWidget {
  const WordField({super.key, required this.label, required this.value, required this.onChanged, this.lines = 1, this.most = 120, this.hint, this.url = false});

  final String label, value;
  final String? hint;
  final ValueChanged<String> onChanged;
  final int lines, most;
  final bool url;

  @override
  State<WordField> createState() => _WordFieldState();
}

class _WordFieldState extends State<WordField> {
  late final _text = TextEditingController(text: widget.value);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _text,
    onChanged: widget.onChanged,
    minLines: widget.lines,
    maxLines: widget.lines == 1 ? 1 : widget.lines + 4,
    keyboardType: widget.url ? TextInputType.url : (widget.lines > 1 ? TextInputType.multiline : TextInputType.text),
    autocorrect: !widget.url,
    textCapitalization: widget.url ? TextCapitalization.none : TextCapitalization.sentences,
    inputFormatters: [LengthLimitingTextInputFormatter(widget.most)],
    decoration: InputDecoration(labelText: widget.label, hintText: widget.hint, alignLabelWithHint: widget.lines > 1),
  );
}

/// One of a few values, chosen from a list.
class PickField<T> extends StatelessWidget {
  const PickField({super.key, required this.label, required this.value, required this.options, required this.onChanged});

  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    key: ValueKey(value),
    initialValue: value,
    isExpanded: true,
    dropdownColor: Palette.raised,
    decoration: InputDecoration(labelText: label),
    items: [for (final MapEntry(key: v, value: name) in options.entries) DropdownMenuItem(value: v, child: Text(name, overflow: TextOverflow.ellipsis))],
    onChanged: (v) => onChanged(v as T),
  );
}

/// Names of the three levels of risk, and of the family's own instalment.
String riskName(int risk, Texts t) => [t('niedrig', 'low'), t('mittel', 'medium'), t('hoch', 'high'), t('eure Rate', 'your rate')][risk];

/// A row of three small fields, one for each level of risk.
class RiskFields extends StatelessWidget {
  const RiskFields({super.key, required this.label, required this.values, required this.onChanged, this.high = 1e7, this.names = false});

  final String label;
  final List<double> values;
  final void Function(int risk, double value) onChanged;
  final double high;

  /// Shows "niedrig, mittel, hoch" above the fields, where no table does.
  final bool names;

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, height: 1.35, color: Palette.muted)),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var k = 0; k < values.length; k++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: k == 0 ? 0 : 8),
                    child: Column(
                      children: [
                        if (names) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(riskName(k, t), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Palette.riskText[k]))),
                        NumberField(dense: true, emptyIsZero: false, label: '$label, ${riskName(k, t)}', value: values[k], high: high, onChanged: (v) => onChanged(k, v)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class YesNo extends StatelessWidget {
  const YesNo({super.key, required this.text, required this.value, required this.onChanged, this.note});

  final String text;
  final String? note;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(text, style: const TextStyle(fontSize: 15, height: 1.35)),
    subtitle: note == null ? null : Text(note!, style: const TextStyle(fontSize: 13, color: Palette.muted)),
    value: value,
    onChanged: onChanged,
  );
}
