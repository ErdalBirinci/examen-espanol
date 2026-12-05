import { describe, expect, it } from "vitest";
import {
  ServiceUnavailableError,
  authErrorMessage,
  isServiceUnavailable,
  serviceDownMessage,
} from "./apiErrors";

describe("isServiceUnavailable", () => {
  it("treats a rejected fetch as an outage, not a credentials problem", () => {
    expect(isServiceUnavailable(new TypeError("Failed to fetch"))).toBe(true);
    expect(
      isServiceUnavailable(Object.assign(new Error("fetch failed"), { name: "AuthRetryableFetchError" })),
    ).toBe(true);
  });

  it("treats 5xx responses as an outage", () => {
    expect(isServiceUnavailable({ status: 521, message: "Web server is down" })).toBe(true);
    expect(isServiceUnavailable({ status: 503, message: "Service Unavailable" })).toBe(true);
  });

  it("does not mistake real auth errors for an outage", () => {
    expect(isServiceUnavailable({ status: 400, code: "invalid_credentials", message: "Invalid login credentials" })).toBe(false);
    expect(isServiceUnavailable({ status: 422, code: "user_already_exists" })).toBe(false);
    expect(isServiceUnavailable(new ServiceUnavailableError())).toBe(true);
    expect(isServiceUnavailable(null)).toBe(false);
  });

  it("carries the message of the language it was raised in", () => {
    expect(new ServiceUnavailableError("tr").message).toBe(serviceDownMessage("tr"));
    expect(new ServiceUnavailableError("es").message).toBe(serviceDownMessage("es"));
  });
});

describe("authErrorMessage", () => {
  it("explains an outage instead of blaming the password", () => {
    expect(authErrorMessage(new TypeError("Failed to fetch"), "Giriş yapılamadı")).toBe(
      serviceDownMessage("tr"),
    );
  });

  it("points a duplicate registration at the login tab", () => {
    expect(
      authErrorMessage({ status: 422, error_code: "user_already_exists", message: "User already registered" }, "Kayıt tamamlanamadı"),
    ).toContain("zaten bir hesap var");
  });

  it("keeps the classic wrong-password message", () => {
    expect(authErrorMessage({ code: "invalid_credentials" }, "Giriş yapılamadı")).toBe(
      "E-posta veya şifre hatalı.",
    );
  });

  it("detects the codes of older GoTrue versions from the message text", () => {
    expect(authErrorMessage({ message: "Email not confirmed" }, "Giriş yapılamadı")).toContain(
      "doğrulanmadı",
    );
    expect(authErrorMessage({ message: "Password should be at least 6 characters" }, "Kayıt")).toContain(
      "Şifre çok zayıf",
    );
    expect(authErrorMessage({ message: "email rate limit exceeded" }, "Kayıt")).toContain(
      "Çok fazla deneme",
    );
  });

  it("asks the user to wait when the project disables sign-ups", () => {
    expect(authErrorMessage({ code: "signup_disabled" }, "Kayıt")).toContain("kapalı");
  });

  it("falls back to the caller's prefix for unmapped failures", () => {
    expect(authErrorMessage({ message: "unexpected_failure" }, "Kayıt tamamlanamadı")).toBe(
      "Kayıt tamamlanamadı: unexpected_failure",
    );
  });
});

describe("authErrorMessage in Spanish", () => {
  it("translates the same codes the candidate can hit", () => {
    expect(authErrorMessage({ code: "invalid_credentials" }, "fallo", "es")).toBe(
      "El correo o la contraseña no son correctos.",
    );
    expect(
      authErrorMessage({ code: "user_already_exists" }, "fallo", "es"),
    ).toContain("Ya existe una cuenta");
    expect(authErrorMessage({ code: "weak_password" }, "fallo", "es")).toContain(
      "demasiado débil",
    );
    expect(authErrorMessage({ code: "over_request_rate_limit" }, "fallo", "es")).toContain(
      "demasiados intentos",
    );
    expect(authErrorMessage({ code: "email_not_confirmed" }, "fallo", "es")).toContain(
      "no está confirmado",
    );
    expect(authErrorMessage({ code: "signup_disabled" }, "fallo", "es")).toContain("cerrado");
  });

  it("explains an outage in Spanish", () => {
    expect(authErrorMessage(new TypeError("Failed to fetch"), "fallo", "es")).toBe(
      serviceDownMessage("es"),
    );
  });

  it("keeps the Spanish prefix for unmapped failures", () => {
    expect(authErrorMessage({ message: "unexpected_failure" }, "No hemos podido crear la cuenta", "es")).toBe(
      "No hemos podido crear la cuenta: unexpected_failure",
    );
  });
});
