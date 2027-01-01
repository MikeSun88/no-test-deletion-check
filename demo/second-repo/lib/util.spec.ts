import { clamp } from "./util";

describe("clamp", () => {
  it("caps values above the max", () => {
    if (clamp(10, 0, 5) !== 5) throw new Error("should cap at max");
  });

  it("floors values below the min", () => {
    if (clamp(-1, 0, 5) !== 0) throw new Error("should floor at min");
  });
});
