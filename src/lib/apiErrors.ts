/**
 * Supabase hatalarını adayın anlayacağı mesaja çevirir.
 *
 * GoTrue, ağ kesintisini ve sunucu arızasını da sıradan bir kimlik hatası gibi
 * döndürür; bu yüzden "Failed to fetch" ya da yanlış şifre mesajı, hizmet
 * kapalıyken kullanıcıyı yanlış yönlendiriyordu. Buradaki eşleme, kesintiyi
 * kimlik bilgisi hatasından ayırır.
 */

interface ErrorLike {
  message?: string | null;
  name?: string | null;
  code?: string | null;
  error_code?: string | null;
  status?: number | null;
}

export const SERVICE_DOWN_MESSAGE =
  "Sunucuya şu anda ulaşılamıyor. İnternetin açık olsa bile hizmet kısa süreliğine yanıt vermiyor olabilir; birkaç dakika sonra yeniden dene. Yazdıkların kaybolmadı.";

const SERVICE_PATTERNS =
  /failed to fetch|network ?error|load failed|fetch failed|econnrefused|enotfound|etimedout|timed out|timeout|upstream|web server is down|service unavailable|bad gateway|gateway time-?out|\b5(?:02|03|04|21)\b/i;

const AUTH_RETRYABLE_NAMES = /^(?:AuthRetryableFetchError|TypeError|AbortError)$/;

/** Sunucuya hiç ulaşılamadığını ya da sunucunun 5xx döndürdüğünü söyler. */
export class ServiceUnavailableError extends Error {
  constructor(message = SERVICE_DOWN_MESSAGE) {
    super(message);
    this.name = "ServiceUnavailableError";
  }
}

export function isServiceUnavailable(error: unknown): boolean {
  if (error instanceof ServiceUnavailableError) return true;
  if (!error || typeof error !== "object") return false;

  const candidate = error as ErrorLike;
  if (typeof candidate.status === "number" && candidate.status >= 500) return true;
  if (candidate.name && AUTH_RETRYABLE_NAMES.test(candidate.name)) return true;
  return SERVICE_PATTERNS.test(candidate.message ?? "");
}

function messageOf(error: ErrorLike): string {
  return (error.message ?? "").trim();
}

/** GoTrue sürümleri ya `code` ya `error_code` döndürür; eskileri yalnız metindir. */
function codeOf(error: ErrorLike): string {
  const explicit = (error.code || error.error_code || "").toLowerCase();
  if (explicit) return explicit;

  const message = messageOf(error);
  if (/already registered|already exists|user already/i.test(message)) return "user_already_exists";
  if (/invalid login credentials|invalid credentials|invalid_grant/i.test(message)) {
    return "invalid_credentials";
  }
  if (/email not confirmed|not confirmed/i.test(message)) return "email_not_confirmed";
  if (/rate limit|too many requests|too many attempts/i.test(message)) return "over_request_rate_limit";
  if (/weak password|password should be at least|password is too short/i.test(message)) {
    return "weak_password";
  }
  if (/signups? not allowed|signup is disabled|signups are disabled/i.test(message)) {
    return "signup_disabled";
  }
  if (/invalid email|email address .*invalid/i.test(message)) return "email_address_invalid";
  if (/same password/i.test(message)) return "same_password";
  if (/expired|invalid token|invalid or has expired/i.test(message)) return "otp_expired";
  return "";
}

/**
 * Kimlik doğrulama hatasını kullanıcıya gösterilecek metne çevirir.
 * `fallback` yalnız eşlenmeyen hatalarda kullanılır.
 */
export function authErrorMessage(error: unknown, fallback: string): string {
  if (isServiceUnavailable(error)) return SERVICE_DOWN_MESSAGE;

  const candidate = (error ?? {}) as ErrorLike;
  const code = codeOf(candidate);

  switch (code) {
    case "user_already_exists":
    case "email_exists":
      return "Bu e-posta ile zaten bir hesap var. “Iniciar sesión” sekmesinden giriş yapmayı dene.";
    case "invalid_credentials":
      return "E-posta veya şifre hatalı.";
    case "email_not_confirmed":
      return "E-posta adresi henüz doğrulanmadı. Gelen kutundaki onay bağlantısını aç; bağlantı gelmediyse yönetici hesabı doğrulayabilir.";
    case "weak_password":
      return "Şifre çok zayıf. En az 8 karakter kullan ve harf ile rakamı karıştır.";
    case "over_request_rate_limit":
    case "over_email_send_rate_limit":
      return "Çok fazla deneme yapıldı. Birkaç dakika bekleyip yeniden dene.";
    case "signup_disabled":
    case "email_provider_disabled":
      return "Yeni kayıtlar şu anda kapalı. Yöneticiyle iletişime geç.";
    case "email_address_invalid":
      return "Bu e-posta adresi kabul edilmedi. Adresi kontrol edip yeniden dene.";
    case "same_password":
      return "Yeni şifre bir öncekiyle aynı olamaz.";
    case "otp_expired":
    case "session_not_found":
      return "Bağlantının süresi dolmuş. Yeni bir bağlantı isteyip yeniden dene.";
    default: {
      const message = messageOf(candidate) || "bilinmeyen hata";
      return `${fallback}: ${message}`;
    }
  }
}
