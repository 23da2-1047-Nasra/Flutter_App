String normalizeImageUrl(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return '';

  Uri? uri;
  try {
    uri = Uri.parse(value);
  } catch (_) {
    return value;
  }

  if (!uri.hasScheme) return value;

  // Google image search/share links often wrap the real URL in query params.
  final wrapped = uri.queryParameters['imgurl'] ??
      uri.queryParameters['url'] ??
      uri.queryParameters['q'];
  if (wrapped != null && wrapped.trim().isNotEmpty) {
    final candidate = wrapped.trim();
    if (candidate.startsWith('http://') || candidate.startsWith('https://')) {
      return candidate;
    }
  }

  return value;
}

/// Returns false for empty, non-http, or non-raster URLs unsuitable for precache.
bool isPrecacheableImageUrl(String raw) {
  final value = normalizeImageUrl(raw);
  if (value.isEmpty) return false;
  if (!value.startsWith('http://') && !value.startsWith('https://')) {
    return false;
  }
  final lower = value.toLowerCase();
  const blocked = ['.svg', 'data:'];
  for (final token in blocked) {
    if (lower.contains(token)) return false;
  }
  return true;
}

