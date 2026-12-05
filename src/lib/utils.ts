import { isServiceUnavailable, serviceDownMessage } from "./apiErrors";

export function cn(...values: Array<string | false | null | undefined>): string {
  return values.filter(Boolean).join(" ");
}

export function formatDate(value: string): string {
  return new Date(value).toLocaleString("tr-TR", {
    day: "2-digit",
    month: "short",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit",
  });
}

export function formatSeconds(total: number): string {
  const safe = Math.max(0, Math.floor(total));
  const minutes = Math.floor(safe / 60);
  const seconds = safe % 60;
  return `${minutes}:${seconds.toString().padStart(2, "0")}`;
}

export function formatBytes(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(0)} KB`;
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
}

export function wordCount(text: string): number {
  return text.trim() ? text.trim().split(/\s+/).length : 0;
}

export function initials(fullName: string): string {
  return fullName
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((part) => part[0]?.toUpperCase() ?? "")
    .join("");
}

export function errorMessage(error: unknown): string {
  // Kesinti her ekranda aynı dili konuşsun: ham "Failed to fetch" yerine
  // sunucunun yanıt vermediğini söyleyen ortak metin gösterilir.
  if (isServiceUnavailable(error)) return serviceDownMessage("tr");

  if (error instanceof Error) {
    if (isServiceUnavailable({ message: error.message })) return serviceDownMessage("tr");
    return error.message;
  }
  if (typeof error === "string") {
    if (isServiceUnavailable({ message: error })) return serviceDownMessage("tr");
    return error;
  }
  return "Beklenmeyen bir hata oluştu.";
}

export function safeAudioExtension(mime: string): string {
  if (mime.includes("wav")) return "wav";
  if (mime.includes("mpeg") || mime.includes("mp3")) return "mp3";
  if (mime.includes("ogg")) return "ogg";
  if (mime.includes("mp4") || mime.includes("m4a")) return "m4a";
  return "webm";
}
