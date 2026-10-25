String displayValue(dynamic value, {String fallback = '—'}) {
  if (value == null || '$value'.trim().isEmpty) return fallback;
  return '$value';
}
