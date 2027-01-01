const { shout, whisper } = require("./strings");

describe("shout", () => {
  it("uppercases the text", () => {
    if (shout("hey") !== "HEY!") throw new Error("shout should uppercase");
  });

  it("adds an exclamation mark", () => {
    if (!shout("hey").endsWith("!")) throw new Error("shout should end with !");
  });
});

describe("whisper", () => {
  it("lowercases the text", () => {
    if (whisper("HEY") !== "hey...") throw new Error("whisper should lowercase");
  });
});
