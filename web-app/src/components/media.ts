export function resolveMediaUrl(raw?: string): string {
  if (!raw) return "";

  // --- 1. Absolute URL (http or https): keep as-is ---
  if (/^https?:\/\//i.test(raw)) {
    // We do NOT upgrade http→https to allow direct HTTP usage
    return raw;
  }

  // --- 2. Relative path: prefix with configured base ---
  const FILE_BASE =
    (import.meta as any).env?.VITE_FILE_BASE_URL ||
    (import.meta as any).env?.VITE_API_BASE_URL ||
    "";

  if (FILE_BASE) {
    return FILE_BASE.replace(/\/+$/, "") + "/" + raw.replace(/^\/+/, "");
  }

  // --- 3. Fallback: return the raw string ---
  return raw;
}