import { describe, expect, it } from "vitest";
import { serviceDownMessage } from "./apiErrors";
import { errorMessage } from "./utils";

describe("errorMessage", () => {
  it("replaces a raw fetch failure with the shared outage notice", () => {
    expect(errorMessage(new Error("Sınavlar yüklenemedi: Failed to fetch"))).toBe(
      serviceDownMessage("tr"),
    );
    expect(errorMessage("Failed to fetch")).toBe(serviceDownMessage("tr"));
  });

  it("replaces a 5xx answer even when the prefix is unrelated", () => {
    expect(errorMessage(new Error("Atamalar yüklenemedi: 503 Service Unavailable"))).toBe(
      serviceDownMessage("tr"),
    );
  });

  it("keeps ordinary messages untouched", () => {
    expect(errorMessage(new Error("Oturumun sona ermiş."))).toBe("Oturumun sona ermiş.");
    expect(errorMessage("düz metin")).toBe("düz metin");
    expect(errorMessage(undefined)).toBe("Beklenmeyen bir hata oluştu.");
  });
});
