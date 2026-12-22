import { repoUrl } from "../../src/lib/repo";
import { describe, expect, test } from "vitest";

describe("repoUrl", () => {
  test("turns an SSH remote into the repository page", () => {
    expect(repoUrl("git@github.com:grahamotte/Rolo.git")).toBe("https://github.com/grahamotte/Rolo");
  });

  test("keeps an HTTPS remote's owner and name", () => {
    expect(repoUrl("https://github.com/grahamotte/Rolo.git")).toBe("https://github.com/grahamotte/Rolo");
    expect(repoUrl("https://github.com/grahamotte/Rolo")).toBe("https://github.com/grahamotte/Rolo");
  });
});
