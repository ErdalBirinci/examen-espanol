import { describe, expect, it } from "vitest";
import {
  SERVICE_DOWN_MESSAGE,
  ServiceUnavailableError,
  authErrorMessage,
  isServiceUnavailable,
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
});

describe("authErrorMessage", () => {
  it("explains an outage instead of blaming the password", () => {
    expect(authErrorMessage(new TypeError("Failed to fetch"), "Giriş yapılamadı")).toBe(
      SERVICE_DOWN_MESSAGE,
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
