// Tiny string helpers used as the demo project under test.

function shout(text) {
  return text.toUpperCase() + "!";
}

function whisper(text) {
  return text.toLowerCase() + "...";
}

module.exports = { shout, whisper };
