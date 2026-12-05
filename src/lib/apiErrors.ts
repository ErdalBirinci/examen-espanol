/**
 * Supabase hatalarını kullanıcıya gösterilecek metne çevirir.
 *
 * GoTrue, ağ kesintisini ve sunucu arızasını sıradan bir kimlik hatası gibi
 * döndürür; bu yüzden "Failed to fetch" ya da yanlış şifre mesajı, hizmet
 * kapalıyken kullanıcıyı yanlış yönlendiriyordu. Buradaki eşleme, kesintiyi
 * kimlik bilgisi hatasından ayırır.
 *
 * Aday ekranları İspanyolca konuştuğu için kimlik metinleri iki dilde tutulur;
 * yönetim paneli Türkçe varsayılanı kullanır.
 */

export type UiLanguage = "tr" | "es";

interface ErrorLike {
  message?: string | null;
  name?: string | null;
  code?: string | null;
  error_code?: string | null;
  status?: number | null;
}

const SERVICE_DOWN: Record<UiLanguage, string> = {
  tr: "Sunucuya şu anda ulaşılamıyor. İnternetin açık olsa bile hizmet kısa süreliğine yanıt vermiyor olabilir; birkaç dakika sonra yeniden dene. Yazdıkların kaybolmadı.",
  es: "Ahora mismo no podemos conectar con el servidor. Comprueba tu conexión y vuelve a intentarlo en unos minutos; lo que has escrito se conserva.",
};

const SERVICE_PATTERNS =
  /failed to fetch|network ?error|load failed|fetch failed|econnrefused|enotfound|etimedout|timed out|timeout|upstream|web server is down|service unavailable|bad gateway|gateway time-?out|\b5(?:02|03|04|21)\b/i;

const AUTH_RETRYABLE_NAMES = /^(?:AuthRetryableFetchError|TypeError|AbortError)$/;

/** Sunucuya hiç ulaşılamadığını ya da sunucunun 5xx döndürdüğünü söyler. */
export class ServiceUnavailableError extends Error {
  constructor(language: UiLanguage = "tr") {
    super(SERVICE_DOWN[language]);
    this.name = "ServiceUnavailableError";
  }
}

export function serviceDownMessage(language: UiLanguage = "tr"): string {
  return SERVICE_DOWN[language];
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

const AUTH_MESSAGES: Record<
  UiLanguage,
  {
    exists: string;
    credentials: string;
    unconfirmed: string;
    weak: string;
    rate: string;
    closed: string;
    invalidEmail: string;
    same: string;
    expired: string;
    unknown: string;
  }
> = {
  tr: {
    exists: "Bu e-posta ile zaten bir hesap var. “Iniciar sesión” sekmesinden giriş yapmayı dene.",
    credentials: "E-posta veya şifre hatalı.",
    unconfirmed:
      "E-posta adresi henüz doğrulanmadı. Gelen kutundaki onay bağlantısını aç; bağlantı gelmediyse yönetici hesabı doğrulayabilir.",
    weak: "Şifre çok zayıf. En az 8 karakter kullan ve harf ile rakamı karıştır.",
    rate: "Çok fazla deneme yapıldı. Birkaç dakika bekleyip yeniden dene.",
    closed: "Yeni kayıtlar şu anda kapalı. Yöneticiyle iletişime geç.",
    invalidEmail: "Bu e-posta adresi kabul edilmedi. Adresi kontrol edip yeniden dene.",
    same: "Yeni şifre bir öncekiyle aynı olamaz.",
    expired: "Bağlantının süresi dolmuş. Yeni bir bağlantı isteyip yeniden dene.",
    unknown: "bilinmeyen hata",
  },
  es: {
    exists: "Ya existe una cuenta con este correo. Prueba a iniciar sesión.",
    credentials: "El correo o la contraseña no son correctos.",
    unconfirmed:
      "Tu correo todavía no está confirmado. Abre el enlace del mensaje que te enviamos; si no llegó, tu centro puede confirmar la cuenta.",
    weak: "La contraseña es demasiado débil. Usa al menos 8 caracteres, combinando letras y números.",
    rate: "Se han hecho demasiados intentos. Espera unos minutos y vuelve a intentarlo.",
    closed: "El registro está cerrado en este momento. Ponte en contacto con tu centro.",
    invalidEmail: "Ese correo no es válido. Revísalo y vuelve a intentarlo.",
    same: "La nueva contraseña no puede ser igual que la anterior.",
    expired: "El enlace ha caducado. Solicita uno nuevo e inténtalo otra vez.",
    unknown: "error desconocido",
  },
};

/**
 * Kimlik doğrulama hatasını kullanıcıya gösterilecek metne çevirir.
 * `fallback` yalnız eşlenmeyen hatalarda kullanılır.
 */
export function authErrorMessage(
  error: unknown,
  fallback: string,
  language: UiLanguage = "tr",
): string {
  if (isServiceUnavailable(error)) return serviceDownMessage(language);

  const candidate = (error ?? {}) as ErrorLike;
  const code = codeOf(candidate);
  const text = AUTH_MESSAGES[language];

  switch (code) {
    case "user_already_exists":
    case "email_exists":
      return text.exists;
    case "invalid_credentials":
      return text.credentials;
    case "email_not_confirmed":
      return text.unconfirmed;
    case "weak_password":
      return text.weak;
    case "over_request_rate_limit":
    case "over_email_send_rate_limit":
      return text.rate;
    case "signup_disabled":
    case "email_provider_disabled":
      return text.closed;
    case "email_address_invalid":
      return text.invalidEmail;
    case "same_password":
      return text.same;
    case "otp_expired":
    case "session_not_found":
      return text.expired;
    default:
      return `${fallback}: ${messageOf(candidate) || text.unknown}`;
  }
}
