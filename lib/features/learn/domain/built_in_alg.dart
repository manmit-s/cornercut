/// One curated built-in algorithm option for a Learn case.
///
/// The primary algorithm keeps [id] as `null` for backward compatibility with
/// existing `alg_case_progress.selected_alg_id` values. Alternative built-ins
/// use stable `builtin:<caseId>:<n>` IDs so selections persist with zero
/// schema migration.
class BuiltInAlg {
  final String? id;
  final String algorithm;
  final String tag;

  const BuiltInAlg({
    required this.id,
    required this.algorithm,
    required this.tag,
  });

  bool get isPrimary => id == null;
}

/// Returns true when [algId] matches the `builtin:` namespace.
bool isBuiltInAlgId(String algId) => algId.startsWith('builtin:');
