import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/allocation_bucket.dart';
import '../providers/finance_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class BucketFormDialog extends StatefulWidget {
  final AllocationBucket? existing;

  const BucketFormDialog({super.key, this.existing});

  @override
  State<BucketFormDialog> createState() => _BucketFormDialogState();
}

class _BucketFormDialogState extends State<BucketFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late double _percentage;
  late int _colorValue;
  late int _iconCodePoint;
  late bool _isSaving;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<FinanceProvider>();
    final ex = widget.existing;
    final maxAllowed = _computeMaxAllowed(provider);
    _nameCtrl = TextEditingController(text: ex?.name ?? '');
    _percentage = (ex?.percentage ?? (maxAllowed >= 10 ? 10.0 : maxAllowed))
        .clamp(0.0, maxAllowed);
    _colorValue =
        ex?.colorValue ?? AppFormatters.paletteColors.first.toARGB32();
    _iconCodePoint =
        ex?.iconCodePoint ?? AppFormatters.bucketIcons.first.codePoint;
    _isSaving = ex?.isSaving ?? false;
  }

  double _computeMaxAllowed(FinanceProvider provider) {
    final otherPct = provider.totalAllocatedPercentage -
        (widget.existing?.percentage ?? 0.0);
    return (100.0 - otherPct).clamp(0.0, 100.0);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final provider = context.read<FinanceProvider>();
      final maxAllowed = _computeMaxAllowed(provider);
      final clampedPct = _percentage.clamp(0.0, maxAllowed);
      final bucket = AllocationBucket(
        id: widget.existing?.id,
        name: _nameCtrl.text.trim(),
        percentage: double.parse(clampedPct.toStringAsFixed(1)),
        colorValue: _colorValue,
        iconCodePoint: _iconCodePoint,
        sortOrder: widget.existing?.sortOrder ?? provider.buckets.length,
        archived: widget.existing?.archived ?? false,
        isSaving: _isSaving,
      );

      if (widget.existing != null) {
        await provider.editBucket(bucket);
      } else {
        await provider.addBucket(bucket);
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existing;
    if (existing?.id == null) return;
    final s = context.read<FinanceProvider>().strings;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.archiveBucketTitle(existing!.name)),
        content: Text(
          s.archiveBucketBody,
          style: const TextStyle(fontSize: 13.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: ctx.palette.expense,
              foregroundColor: AppTheme.cream,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.archiveBtn),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<FinanceProvider>().removeBucket(existing!.id!);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final s = provider.strings;
    final pal = context.palette;
    final maxAllowed = _computeMaxAllowed(provider);
    final effectivePct = _percentage.clamp(0.0, maxAllowed);
    final previewAmount = provider.effectiveCapital * (effectivePct / 100.0);
    final divisions = maxAllowed.round().clamp(1, 100);

    return AlertDialog(
      title: Text(
        widget.existing != null ? s.editBucketTitle : s.addBucketTitle,
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: s.bucketFormNameLabel,
                  hintText: s.bucketFormNameHint,
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? s.requiredField : null,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    s.capitalPctLabel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    AppFormatters.percent(effectivePct),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: pal.oliveDark,
                    ),
                  ),
                ],
              ),
              if (maxAllowed > 0) ...[
                Slider(
                  value: effectivePct,
                  min: 0,
                  max: maxAllowed,
                  divisions: divisions,
                  activeColor: pal.olive,
                  onChanged: (v) => setState(() => _percentage = v),
                ),
                Text(
                  s.maxAvailableDesc(
                    AppFormatters.percent(maxAllowed),
                    provider.selectedPeriodLabel,
                  ),
                  style: TextStyle(
                    fontSize: 11,
                    color: pal.textMuted,
                  ),
                ),
              ] else ...[
                const SizedBox(height: 6),
                Text(
                  s.allocFullWarning,
                  style: TextStyle(
                    fontSize: 12,
                    color: pal.warning,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              if (provider.effectiveCapital > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: pal.oliveTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    s.estimatedAlloc(AppFormatters.rupiah(previewAmount)),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: pal.oliveDark,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                s.barColorTone,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppFormatters.paletteColors.map((c) {
                  final selected = c.toARGB32() == _colorValue;
                  return Semantics(
                    button: true,
                    selected: selected,
                    child: GestureDetector(
                      onTap: () => setState(() => _colorValue = c.toARGB32()),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(color: pal.textPrimary, width: 3)
                              : null,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text(
                s.iconLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppFormatters.bucketIcons.map((icon) {
                  final selected = icon.codePoint == _iconCodePoint;
                  return Semantics(
                    button: true,
                    selected: selected,
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _iconCodePoint = icon.codePoint),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: selected ? pal.oliveTint : pal.oatmeal,
                          borderRadius: BorderRadius.circular(10),
                          border: selected
                              ? Border.all(color: pal.olive, width: 1.5)
                              : null,
                        ),
                        child: Icon(
                          icon,
                          size: 20,
                          color: selected ? pal.oliveDark : pal.textPrimary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.savingBucketSwitchTitle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  s.savingBucketSwitchSub,
                  style: const TextStyle(fontSize: 11.5),
                ),
                value: _isSaving,
                onChanged: (v) => setState(() => _isSaving = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (widget.existing != null)
          TextButton(
            onPressed: _saving ? null : _confirmDelete,
            style: TextButton.styleFrom(foregroundColor: pal.expense),
            child: Text(s.delete),
          ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: Text(s.save),
        ),
      ],
    );
  }
}
